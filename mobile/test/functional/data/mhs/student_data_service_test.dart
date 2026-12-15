import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/mhs/dummy_student_auth_repository.dart';
import 'package:mobile/data/mhs/student_attendance.dart';
import 'package:mobile/data/mhs/student_data_service.dart';

void main() {
  test('attendance history reads lecturer, class and full date', () async {
    studentAuthRepository.currentAccessToken = 'test-token';
    addTearDown(() => studentAuthRepository.currentAccessToken = null);

    final service = StudentDataService(
      httpClient: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer test-token');
        if (request.url.path == '/mahasiswa/presensi/riwayat') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'tanggal': '2026-12-10',
                  'matkul_nama': 'Basis Data',
                  'jam_masuk': '10:02',
                  'status': 'izin',
                  'dosen': {'nama': 'R. Ardinawati, M.Kom.'},
                  'kelas': {'nama': 'TI-3A'},
                },
                {
                  'tanggal': '2026-12-11',
                  'matkul_nama': 'Basis Data',
                  'status': 'belum absen',
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/mahasiswa/pengajuan') {
          return http.Response(jsonEncode({'data': []}), 200);
        }
        return http.Response('Not found', 404);
      }),
    );

    final records = await service.loadAttendanceHistory();

    expect(records, hasLength(2));
    expect(records.first.date, '2026-12-10');
    expect(records.first.lecturerName, 'R. Ardinawati, M.Kom.');
    expect(records.first.className, 'TI-3A');
    expect(records.last.status, AttendanceStatus.belumAbsen);
  });

  test('synthetic Alfa row without a stored attendance id is parsed', () async {
    studentAuthRepository.currentAccessToken = 'test-token';
    addTearDown(() => studentAuthRepository.currentAccessToken = null);

    final service = StudentDataService(
      httpClient: MockClient((request) async {
        if (request.url.path == '/mahasiswa/presensi/riwayat') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'kehadiran_id': null,
                  'sesi_presensi_id': 'sesi-1',
                  'tanggal': '2026-12-14',
                  'matkul_nama': 'Basis Data',
                  'status': 'alfa',
                  'dosen_nama': 'R. Ardinawati, M.Kom.',
                  'kelas_nama': 'TI-3A',
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/mahasiswa/pengajuan') {
          return http.Response(jsonEncode({'data': []}), 200);
        }
        return http.Response('Not found', 404);
      }),
    );

    final records = await service.loadAttendanceHistory();

    expect(records, hasLength(1));
    expect(records.first.status, AttendanceStatus.alfa);
    expect(records.first.kehadiranId, isNull);
    expect(records.first.courseName, 'Basis Data');
  });

  test('attendance summary uses the backend Alfa aggregate', () async {
    studentAuthRepository.currentAccessToken = 'test-token';
    addTearDown(() => studentAuthRepository.currentAccessToken = null);

    var requestedHistory = false;
    final service = StudentDataService(
      httpClient: MockClient((request) async {
        if (request.url.path == '/mahasiswa/presensi/summary') {
          return http.Response(
            jsonEncode({
              'nim': '333',
              'total_pertemuan': 2,
              'hadir': 0,
              'izin': 0,
              'sakit': 0,
              'alfa': 2,
              'persentase_kehadiran': 0,
            }),
            200,
          );
        }
        if (request.url.path == '/mahasiswa/presensi/riwayat') {
          requestedHistory = true;
        }
        return http.Response('Not found', 404);
      }),
    );

    final summary = await service.loadAttendanceSummary();

    expect(requestedHistory, isFalse);
    expect(summary.alfa, 2);
  });

  test('schedule options keep the day, lecturer, and schedule ID', () async {
    studentAuthRepository.currentAccessToken = 'test-token';
    addTearDown(() => studentAuthRepository.currentAccessToken = null);

    final service = StudentDataService(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/mahasiswa/jadwal');
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 'jadwal-rabu',
                'courseName': 'Basis Data',
                'day_of_week': 3,
                'dosen_nama': 'R. Ardinawati, M.Kom.',
                'tanggal_mulai': '2026-09-01',
                'tanggal_selesai': '2027-03-01',
              },
            ],
          }),
          200,
        );
      }),
    );

    final schedules = await service.loadSchedules();

    expect(schedules, hasLength(1));
    expect(schedules.single.scheduleId, 'jadwal-rabu');
    expect(schedules.single.dayOfWeek, DateTime.wednesday);
    expect(schedules.single.lecturerName, 'R. Ardinawati, M.Kom.');
    expect(schedules.single.occursOn(DateTime(2026, 12, 16)), isTrue);
    expect(schedules.single.occursOn(DateTime(2027, 3, 3)), isFalse);
  });

  test('pengajuan submits the selected schedule ID with its date', () async {
    studentAuthRepository.currentAccessToken = 'test-token';
    addTearDown(() => studentAuthRepository.currentAccessToken = null);

    final service = StudentDataService(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/mahasiswa/pengajuan');
        expect(request.method, 'POST');
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        expect(payload['matakuliah'], 'Basis Data');
        expect(payload['tanggal'], '2026-12-16');
        expect(payload['jadwal_id'], 'jadwal-rabu');
        return http.Response('{}', 201);
      }),
    );

    await service.submitPengajuan(
      jenis: 'izin',
      alasan: 'Surat dokter',
      matakuliah: 'Basis Data',
      tanggal: '2026-12-16',
      jadwalId: 'jadwal-rabu',
    );
  });

  test('document upload submits the selected schedule ID', () async {
    studentAuthRepository.currentAccessToken = 'test-token';
    addTearDown(() => studentAuthRepository.currentAccessToken = null);

    final service = StudentDataService(
      httpClient: MockClient((request) async {
        expect(request, isA<http.Request>());
        final multipart = request;
        expect(
          multipart.headers['content-type'],
          contains('multipart/form-data'),
        );
        final body = utf8.decode(multipart.bodyBytes);
        expect(body, contains('Basis Data'));
        expect(body, contains('2026-12-16'));
        expect(body, contains('jadwal-rabu'));
        return http.Response('{}', 201);
      }),
    );

    await service.submitPengajuan(
      jenis: 'izin',
      alasan: 'Surat dokter',
      matakuliah: 'Basis Data',
      tanggal: '2026-12-16',
      jadwalId: 'jadwal-rabu',
      fileBytes: Uint8List.fromList([1, 2, 3]),
      fileName: 'surat.pdf',
    );
  });
}

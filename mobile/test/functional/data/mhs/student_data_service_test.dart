import 'dart:convert';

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
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/mhs/dummy_student_auth_repository.dart';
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
    expect(records.single.date, '2026-12-10');
    expect(records.single.lecturerName, 'R. Ardinawati, M.Kom.');
    expect(records.single.className, 'TI-3A');
  });
}

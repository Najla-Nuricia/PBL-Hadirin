import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/dosen/dosen_data_service.dart';
import 'package:mobile/data/dosen/dummy_lecturer_auth_repository.dart';

void main() {
  test('dashboard with no schedule keeps the real lecturer profile', () async {
    final service = DosenDataService(
      httpClient: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'dosen': {
              'nip': '12345',
              'fullName': 'Dosen guwa',
              'email': 'dosenaq@email.com',
              'role': 'Dosen',
            },
            'tanggal': '2026-12-10',
            'ringkasan_kehadiran': {},
            'jadwal': [],
            'kelas': [],
          }),
          200,
          headers: {'Content-Type': 'application/json'},
        );
      }),
    );

    lecturerAuthRepository.currentAccessToken = 'test-token';
    addTearDown(lecturerAuthRepository.logout);

    final dashboard = await service.loadDashboard();

    expect(dashboard.dosen.fullName, 'Dosen guwa');
    expect(dashboard.dosen.email, 'dosenaq@email.com');
    expect(dashboard.jadwal, isEmpty);
    expect(dashboard.isDemo, isFalse);
  });

  test('empty attendance details do not retain a previous summary', () async {
    final service = DosenDataService(
      httpClient: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'jadwal_id': 'schedule-1',
            'className': 'TI-3A',
            'date': '2026-12-11',
            'students': [],
            'summary': {
              'hadir': 1,
              'izin': 0,
              'sakit': 0,
              'alfa': 15,
              'total': 16,
              'persentase_kehadiran': 6,
            },
          }),
          200,
          headers: {'Content-Type': 'application/json'},
        );
      }),
    );

    lecturerAuthRepository.currentAccessToken = 'test-token';
    addTearDown(lecturerAuthRepository.logout);

    final session = await service.loadKehadiran(
      'schedule-1',
      tanggal: DateTime(2026, 12, 11),
    );

    expect(session.date, DateTime(2026, 12, 11));
    expect(session.students, isEmpty);
    expect(session.ringkasan.hadir, 0);
    expect(session.ringkasan.alfa, 0);
    expect(session.ringkasan.total, 0);
  });

  test(
    'all-alfa attendance details are summarized for the selected date',
    () async {
      final service = DosenDataService(
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'jadwal_id': 'schedule-1',
              'className': 'TI-3A',
              'date': '2026-12-11',
              'students': [
                {'nim': '001', 'name': 'Mahasiswa 1', 'status': 'alfa'},
                {'nim': '002', 'name': 'Mahasiswa 2', 'status': 'alfa'},
              ],
              'summary': {
                'hadir': 1,
                'izin': 0,
                'sakit': 0,
                'alfa': 15,
                'total': 16,
                'persentase_kehadiran': 6,
              },
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }),
      );

      lecturerAuthRepository.currentAccessToken = 'test-token';
      addTearDown(lecturerAuthRepository.logout);

      final session = await service.loadKehadiran(
        'schedule-1',
        tanggal: DateTime(2026, 12, 11),
      );

      expect(session.students, isEmpty);
      expect(session.ringkasan.hadir, 0);
      expect(session.ringkasan.alfa, 2);
      expect(session.ringkasan.total, 2);
    },
  );
}

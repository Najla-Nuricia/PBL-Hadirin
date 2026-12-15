import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/api_config.dart';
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

  test('keputusan dosen dikirim ke endpoint pengajuan yang benar', () async {
    http.Request? captured;
    final service = DosenDataService(
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response('{"status_pengajuan":"ditolak"}', 200);
      }),
    );

    lecturerAuthRepository.currentAccessToken = 'test-token';
    addTearDown(lecturerAuthRepository.logout);

    await service.decidePengajuan(
      pengajuanId: 'pengajuan-1',
      accepted: false,
      catatan: '  Surat tidak sesuai  ',
    );

    expect(captured, isNotNull);
    expect(captured!.method, 'POST');
    expect(
      captured!.url.toString(),
      '${ApiConfig.baseUrl}/dosen/pengajuan/pengajuan-1/keputusan',
    );
    expect(captured!.headers['Authorization'], 'Bearer test-token');
    expect(jsonDecode(captured!.body), {
      'keputusan': 'ditolak',
      'catatan': 'Surat tidak sesuai',
    });
  });

  test('keputusan yang sudah diputuskan menampilkan pesan backend', () async {
    final service = DosenDataService(
      httpClient: MockClient((_) async {
        return http.Response(
          jsonEncode({'detail': 'Pengajuan ini sudah diputuskan.'}),
          409,
          headers: {'Content-Type': 'application/json'},
        );
      }),
    );

    lecturerAuthRepository.currentAccessToken = 'test-token';
    addTearDown(lecturerAuthRepository.logout);

    expect(
      () => service.decidePengajuan(
        pengajuanId: 'pengajuan-1',
        accepted: true,
      ),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('sudah diputuskan'),
        ),
      ),
    );
  });

  test('tanpa sesi remote keputusan tidak dikirim', () async {
    var called = false;
    final service = DosenDataService(
      httpClient: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );
    await lecturerAuthRepository.logout();

    await expectLater(
      () => service.decidePengajuan(
        pengajuanId: 'pengajuan-1',
        accepted: true,
      ),
      throwsA(isA<Exception>()),
    );
    expect(called, isFalse);
  });

  test('all-alfa students remain visible after the session ends', () async {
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

    expect(session.students, hasLength(2));
    expect(session.ringkasan.hadir, 0);
    expect(session.ringkasan.alfa, 2);
    expect(session.ringkasan.total, 2);
  });
}

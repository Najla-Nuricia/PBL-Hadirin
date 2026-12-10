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
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/admin/admin_master_data_service.dart';
import 'package:mobile/data/admin/mahasiswa.dart';
import 'package:mobile/pages/admin/edit_mahasiswa_page.dart';

void main() {
  testWidgets('pilihan kelas hanya berasal dari tahun aktif', (tester) async {
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      if (request.url.path.endsWith('/tahun-ajaran')) {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 'old', 'tahun': '2024/2025', 'status': 'non_aktif'},
              {'id': 'new', 'tahun': '2025/2026', 'status': 'aktif'},
            ],
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 'new-class',
              'nama': 'TI-2A',
              'tingkat': 2,
              'tahun_ajaran_id': 'new',
              'tahun_ajaran_tahun': '2025/2026',
            },
          ],
        }),
        200,
      );
    });
    final service = AdminMasterDataService(
      httpClient: client,
      tokenProvider: () => 'token',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EditMahasiswaPage(
          initialItem: const AdminMahasiswa(
            nim: '123',
            nama: 'Mahasiswa',
            kelasId: 'old-class',
            kelas: 'TI-1A',
          ),
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(requests.last.queryParameters['tahun_ajaran_id'], 'new');
    expect(find.textContaining('Kelas saat ini: TI-1A'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('TI-2A (2025/2026)'), findsOneWidget);
    expect(find.text('TI-1A'), findsNothing);
  });
}

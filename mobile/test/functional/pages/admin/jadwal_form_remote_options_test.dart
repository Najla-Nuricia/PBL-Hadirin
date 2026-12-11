import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/admin/admin_auth_repository.dart';
import 'package:mobile/data/admin/admin_jadwal_options_service.dart';
import 'package:mobile/data/admin/admin_master_data_service.dart';
import 'package:mobile/pages/admin/tambah_jadwal_page.dart';

/// Regresi: saat sebagian opsi form gagal dimuat, picker tidak boleh diganti
/// data master demo. Data demo memakai kode yang sama dengan produksi, jadi
/// mata kuliah yang baru dibuat tampak "hilang" tanpa sebab.
void main() {
  http.Response jsonResponse(Map<String, dynamic> body, [int status = 200]) =>
      http.Response(
        jsonEncode(body),
        status,
        headers: {'Content-Type': 'application/json'},
      );

  http.Response listResponse(List<Map<String, dynamic>> data) =>
      jsonResponse({'data': data, 'total': data.length});

  MockClient buildClient({required bool Function() failSesi}) {
    return MockClient((request) async {
      return switch (request.url.path) {
        '/admin/tahun-ajaran' => listResponse([
          {
            'id': 'ta-1',
            'tahun': '2026/2027',
            'status': 'aktif',
            'semester_ganjil': true,
            'semester_genap': true,
          },
        ]),
        '/admin/mata-kuliah' => listResponse([
          // Kode dan nama di luar data demo, seperti mata kuliah baru.
          {
            'kode': 'TI701',
            'nama': 'Pemrograman Baru',
            'semester': 7,
            'sks': 3,
          },
        ]),
        '/admin/dosen' => listResponse([
          {
            'nip': '199002202015041003',
            'nama': 'Rizky Pratama, S.Kom., M.T.',
            'email': 'rizky@polinema.ac.id',
          },
        ]),
        '/admin/program-studi' => listResponse([
          {'kode': 'D4-TI', 'nama': 'D4 Teknik Informatika'},
        ]),
        '/admin/ruangan' => listResponse([
          {'kode': 'J302', 'nama': 'Ruang J302'},
        ]),
        '/admin/sesi-kuliah' when failSesi() => jsonResponse({
          'detail': 'Gagal memuat sesi kuliah.',
        }, 500),
        '/admin/sesi-kuliah' => listResponse([
          {'nomor': 1, 'jam_mulai': '07:00', 'jam_selesai': '07:50'},
        ]),
        '/kelas' => listResponse([
          {
            'id': 'kelas-2',
            'nama': 'TI-1B',
            'tingkat': 1,
            'program_studi_kode': 'D4-TI',
            'tahun_ajaran_id': 'ta-1',
          },
        ]),
        _ => fail('Endpoint tak terduga: ${request.url.path}'),
      };
    });
  }

  Future<void> pumpForm(WidgetTester tester, MockClient client) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    adminAuthRepository.currentAccessToken = 'jwt-admin';
    addTearDown(adminAuthRepository.logout);

    await tester.pumpWidget(
      MaterialApp(
        home: TambahJadwalPage(
          optionsService: AdminJadwalOptionsService(
            masterData: AdminMasterDataService(
              tokenProvider: () => 'jwt-admin',
              httpClient: client,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openMataKuliahPicker(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Cari & Pilih Mata Kuliah...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cari & Pilih Mata Kuliah...'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'picker mata kuliah tidak menampilkan data demo saat opsi gagal dimuat',
    (tester) async {
      var failSesi = true;
      await pumpForm(tester, buildClient(failSesi: () => failSesi));

      expect(find.text('Gagal memuat sesi kuliah.'), findsOneWidget);

      // Selama opsi form belum termuat, picker tidak boleh terbuka dengan
      // daftar lama/data demo: mata kuliah baru akan tampak "hilang".
      await openMataKuliahPicker(tester);
      expect(find.text('Pilih Mata Kuliah'), findsNothing);
      expect(find.text('Matematika Dasar'), findsNothing);
      expect(find.text('Struktur Data'), findsNothing);

      failSesi = false;
      await tester.ensureVisible(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      await openMataKuliahPicker(tester);
      expect(find.text('Pemrograman Baru'), findsOneWidget);
      expect(find.text('Matematika Dasar'), findsNothing);
    },
  );
}

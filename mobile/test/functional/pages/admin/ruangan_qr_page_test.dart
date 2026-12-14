import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/admin/admin_master_data_service.dart';
import 'package:mobile/pages/admin/ruangan_qr_page.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  testWidgets('RuanganQrPage displays room static QR cards and search filter', (
    tester,
  ) async {
    final service = AdminMasterDataService(
      tokenProvider: () => 'token',
      httpClient: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'data': [
              {'kode': 'J301', 'nama': 'Ruang J301'},
              {'kode': 'RPL1', 'nama': 'Ruang RPL 1'},
            ],
          }),
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RuanganQrPage(service: service),
      ),
    );
    await tester.pumpAndSettle();

    // Verify title and notice
    expect(find.text('QR Statis Pintu Ruangan'), findsOneWidget);
    expect(find.textContaining('QR Statis bersifat permanen'), findsOneWidget);

    // Verify initial visible room items
    expect(find.text('J301'), findsWidgets);

    // Test search filter for RPL 1
    await tester.enterText(find.byType(TextField), 'RPL 1');
    await tester.pumpAndSettle();

    expect(find.text('Ruang RPL 1'), findsOneWidget);
    expect(find.text('HADIRIN:ROOM:RPL1'), findsOneWidget);
    expect(find.text('J301'), findsNothing);

    // Clear search
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(find.text('J301'), findsWidgets);

    // Open door poster dialog
    await tester.tap(find.text('Cetak Poster Pintu').first);
    await tester.pumpAndSettle();

    expect(find.text('Pratinjau Poster Pintu Kelas'), findsOneWidget);
    expect(find.text('HADIRIN • PRESENSI PINTU KELAS'), findsOneWidget);
    expect(find.text('PETUNJUK MAHASISWA:'), findsOneWidget);
    expect(find.text('Cetak Poster'), findsOneWidget);

    // Close dialog
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau Poster Pintu Kelas'), findsNothing);

    // Open batch print dialog
    await tester.tap(find.byTooltip('Cetak Semua QR Pintu'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cetak Kolektif QR Pintu'), findsOneWidget);
    expect(find.text('Cetak Semua Kartu Pintu'), findsOneWidget);

    // Close batch print
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Cetak Kolektif QR Pintu'), findsNothing);
  });

  testWidgets('room created from QR page appears and remains searchable', (
    tester,
  ) async {
    final rooms = <Map<String, dynamic>>[];
    var reads = 0;
    final service = AdminMasterDataService(
      tokenProvider: () => 'admin-token',
      httpClient: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer admin-token');
        if (request.method == 'POST') {
          expect(request.url.path, '/admin/ruangan');
          final room = jsonDecode(request.body) as Map<String, dynamic>;
          rooms.add(room);
          return http.Response(jsonEncode({'data': room}), 201);
        }
        expect(request.url.path, '/admin/ruangan/qr-statis');
        reads++;
        return http.Response(jsonEncode({'data': rooms}), 200);
      }),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => RuanganQrPage(service: service),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada ruangan yang cocok.'), findsOneWidget);

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'LAB99');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Laboratorium Baru',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(reads, 2);
    expect(find.text('Laboratorium Baru'), findsOneWidget);
    expect(find.text('HADIRIN:ROOM:LAB99'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'lab99');
    await tester.pumpAndSettle();
    expect(find.text('Laboratorium Baru'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'tidak ada');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada ruangan yang cocok.'), findsOneWidget);
  });

  testWidgets('failed room list shows error and retries without demo data', (
    tester,
  ) async {
    var fail = true;
    final service = AdminMasterDataService(
      tokenProvider: () => 'token',
      httpClient: MockClient((request) async {
        if (fail) {
          return http.Response(jsonEncode({'detail': 'Sesi berakhir'}), 401);
        }
        return http.Response(jsonEncode({'data': []}), 200);
      }),
    );
    await tester.pumpWidget(MaterialApp(home: RuanganQrPage(service: service)));
    await tester.pumpAndSettle();
    expect(find.text('Sesi berakhir'), findsOneWidget);
    expect(find.text('J301'), findsNothing);
    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada ruangan yang cocok.'), findsOneWidget);
    expect(find.text('J301'), findsNothing);
  });
}

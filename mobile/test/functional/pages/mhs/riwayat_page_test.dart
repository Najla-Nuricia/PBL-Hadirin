import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/pages/mhs/riwayat_page.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  testWidgets('izin record displays full date, lecturer and class', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const RiwayatPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tanggal: 13 November 2026 · 10:02'), findsOneWidget);
    expect(find.text('Dosen: R. Ardinawati, M.Kom.'), findsOneWidget);
    expect(find.text('Kelas: TI-3A'), findsWidgets);
    expect(find.text('Izin'), findsWidgets);
  });

  testWidgets('sakit record displays its supporting letter', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const RiwayatPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Surat: surat_sakit_12_nov_2026.pdf'), findsOneWidget);
    expect(find.text('Disetujui'), findsOneWidget);
  });

  testWidgets('status filter omits Belum Absen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const RiwayatPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum Absen'), findsNothing);
    expect(find.text('Hadir'), findsWidgets);
    expect(find.text('Izin'), findsWidgets);
    expect(find.text('Sakit'), findsWidgets);
    expect(find.text('Alfa'), findsWidgets);
  });
}

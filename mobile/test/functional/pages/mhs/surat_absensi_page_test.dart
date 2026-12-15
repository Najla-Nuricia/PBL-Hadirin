import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/mhs/dummy_student_auth_repository.dart';
import 'package:mobile/data/mhs/student_data_service.dart';
import 'package:mobile/data/mhs/student_schedule.dart';
import 'package:mobile/pages/mhs/absensi_page.dart';
import 'package:mobile/pages/mhs/surat_page.dart';
import 'package:mobile/theme/app_theme.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

Future<void> _selectDate(WidgetTester tester, DateTime date) async {
  await tester.ensureVisible(find.byKey(const ValueKey('surat-date-field')));
  await tester.tap(find.byKey(const ValueKey('surat-date-field')));
  await tester.pumpAndSettle();

  final monthLabel = '${_months[date.month - 1]} ${date.year}';
  while (find.text(monthLabel).evaluate().isEmpty) {
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
  }

  await tester.tap(find.text('${date.day}').last);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    await studentAuthRepository.logout();
  });

  testWidgets('SuratPage requires a date before choosing a course', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SuratPage()),
    );
    await tester.pumpAndSettle();

    final courseDropdown = tester
        .widget<DropdownButtonFormField<StudentSchedule>>(
          find.byType(DropdownButtonFormField<StudentSchedule>),
        );
    expect(courseDropdown.onChanged, isNull);

    expect(find.text('Izin/Sakit'), findsOneWidget);
    expect(find.text('Upload Surat Kompensasi'), findsOneWidget);
    expect(find.text('Sakit'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget);

    await tester.tap(find.text('Sakit'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload Surat Kompensasi'));
    await tester.pumpAndSettle();
    expect(find.text('Sakit'), findsNothing);
    expect(find.text('Izin'), findsNothing);
    expect(find.text('Tanggal'), findsOneWidget);
    expect(find.text('Mata Kuliah'), findsOneWidget);
    expect(find.text('Pilih tanggal terlebih dahulu'), findsOneWidget);

    await tester.ensureVisible(find.text('Kirim Surat'));
    await tester.tap(find.text('Kirim Surat'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih tanggal terlebih dahulu.'), findsOneWidget);
  });

  testWidgets('course choices follow the selected date and show lecturer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SuratPage()),
    );
    await tester.pumpAndSettle();

    final today = DateTime.now();
    final tuesday = today.add(
      Duration(days: (DateTime.tuesday - today.weekday + 7) % 7),
    );
    final wednesday = today.add(
      Duration(days: (DateTime.wednesday - today.weekday + 7) % 7),
    );

    await _selectDate(tester, tuesday);
    expect(find.text('Tidak ada mata kuliah pada tanggal ini'), findsOneWidget);

    await _selectDate(tester, wednesday);
    final enabledDropdown = tester
        .widget<DropdownButtonFormField<StudentSchedule>>(
          find.byType(DropdownButtonFormField<StudentSchedule>),
        );
    expect(enabledDropdown.onChanged, isNotNull);
    await tester.ensureVisible(
      find.byType(DropdownButtonFormField<StudentSchedule>),
    );
    await tester.tap(find.byType(DropdownButtonFormField<StudentSchedule>));
    await tester.pumpAndSettle();

    expect(find.text('Pemrograman Web'), findsOneWidget);
    expect(find.text('Dosen: Budi Santoso, S.T., M.T.'), findsOneWidget);
    expect(find.text('Basis Data'), findsOneWidget);
    expect(find.text('Dosen: R. Ardinawati, M.Kom.'), findsOneWidget);

    await tester.tap(find.text('Basis Data'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Basis Data · Dosen: R. Ardinawati, M.Kom.'),
      findsOneWidget,
    );

    await _selectDate(tester, tuesday);
    expect(find.text('Tidak ada mata kuliah pada tanggal ini'), findsOneWidget);
    expect(find.text('Basis Data'), findsNothing);
  });

  testWidgets('surat dan kompensasi mengikuti periode tanggal yang dipilih', (
    tester,
  ) async {
    studentAuthRepository.currentAccessToken = 'test-token';
    addTearDown(() => studentAuthRepository.currentAccessToken = null);
    final now = DateTime.now();
    final first = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(Duration(days: (DateTime.wednesday - now.weekday + 7) % 7));
    final nextWeek = first.add(const Duration(days: 7));
    final date = first.toIso8601String().substring(0, 10);
    final service = StudentDataService(
      httpClient: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'data': [
              {
                'id': 'j1',
                'courseName': 'Matkul Berlaku',
                'day_of_week': DateTime.wednesday,
                'tanggal_mulai': date,
                'tanggal_selesai': date,
              },
            ],
          }),
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SuratPage(service: service),
      ),
    );
    await tester.pumpAndSettle();
    await _selectDate(tester, first);
    expect(
      tester
          .widget<DropdownButtonFormField<StudentSchedule>>(
            find.byType(DropdownButtonFormField<StudentSchedule>),
          )
          .onChanged,
      isNotNull,
    );
    await _selectDate(tester, nextWeek);
    expect(find.text('Tidak ada mata kuliah pada tanggal ini'), findsOneWidget);
    await tester.ensureVisible(find.text('Upload Surat Kompensasi'));
    await tester.tap(find.text('Upload Surat Kompensasi'));
    await tester.pumpAndSettle();
    expect(find.text('Sakit'), findsNothing);
    expect(find.text('Tidak ada mata kuliah pada tanggal ini'), findsOneWidget);
  });

  testWidgets(
    'AbsensiPage enters camera step gracefully when camera plugin unavailable',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const AbsensiPage()),
      );
      await tester.pumpAndSettle();

      // Kartu lokasi memakai GPS asli; statusnya async sehingga tidak di-assert
      // di sini. Fokus test: halaman tetap masuk ke step kamera.
      await tester.ensureVisible(find.text('Lanjutkan ke Scan Wajah'));
      await tester.tap(find.text('Lanjutkan ke Scan Wajah'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Kirim Verifikasi Wajah'), findsOneWidget);
      expect(find.text('Coba Buka Kamera Lagi'), findsOneWidget);
    },
  );
}

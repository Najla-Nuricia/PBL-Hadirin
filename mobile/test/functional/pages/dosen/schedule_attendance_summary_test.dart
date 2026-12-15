import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/data/dosen/lecturer_providers.dart';
import 'package:mobile/models/dosen/attendance_session.dart';
import 'package:mobile/models/dosen/attendance_summary.dart';
import 'package:mobile/models/dosen/dosen_dashboard.dart';
import 'package:mobile/models/dosen/lecturer_profile.dart';
import 'package:mobile/pages/dosen/cek_presensi_page.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  testWidgets('schedule recap reloads for the selected week', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final today = DateTime.now();
    const weekdays = [
      'senin',
      'selasa',
      'rabu',
      'kamis',
      'jumat',
      'sabtu',
      'minggu',
    ];
    final requestedQueries = <({String jadwalId, DateTime tanggal})>[];
    final dashboard = DosenDashboard(
      dosen: const LecturerProfile(
        fullName: 'Dosen',
        staffId: '',
        email: '',
        phoneNumber: '',
        role: 'Dosen',
      ),
      tanggal: '',
      summary: const AttendanceSummary(),
      jadwal: [
        DosenJadwalItem(
          jadwalId: 'schedule-1',
          courseName: 'Basis Data',
          kelas: 'TI-3A',
          hari: weekdays[today.weekday - 1],
          startTime: '08:00',
          endTime: '09:40',
          periodStart: DateTime(today.year, today.month, today.day - 7),
          periodEnd: DateTime(today.year, today.month, today.day + 7),
          summary: const AttendanceSummary(hadir: 1, alfa: 15, total: 16),
        ),
      ],
      kelas: const [],
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const CekPresensiPage(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dosenDashboardProvider.overrideWith((ref) async => dashboard),
          scheduleAttendanceProvider.overrideWith((ref, query) async {
            requestedQueries.add(query);
            final queryDate = query.tanggal;
            final isToday =
                queryDate.year == today.year &&
                queryDate.month == today.month &&
                queryDate.day == today.day;
            return AttendanceSession(
              jadwalId: query.jadwalId,
              className: 'TI-3A',
              date: query.tanggal,
              students: const [],
              summary: isToday
                  ? const AttendanceSummary(hadir: 1, alfa: 15, total: 16)
                  : const AttendanceSummary(),
            );
          }),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 hadir • 15 alfa'), findsOneWidget);

    await tester.tap(find.byTooltip('Minggu berikutnya'));
    await tester.pumpAndSettle();

    expect(requestedQueries, hasLength(2));
    expect(requestedQueries.last.jadwalId, 'schedule-1');
    expect(
      DateTime(
        requestedQueries.last.tanggal.year,
        requestedQueries.last.tanggal.month,
        requestedQueries.last.tanggal.day,
      ),
      DateTime(today.year, today.month, today.day + 7),
    );
    expect(find.text('0 hadir • 0 alfa'), findsOneWidget);
    expect(find.text('1 hadir • 15 alfa'), findsNothing);

    await tester.tap(find.byTooltip('Minggu berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada jadwal tanggal ini'), findsOneWidget);
    expect(find.text('Basis Data'), findsNothing);
    expect(requestedQueries, hasLength(2));

    await tester.tap(find.byTooltip('Minggu sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Basis Data'), findsOneWidget);
  });

  testWidgets('schedule time and recap error fit on a phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = DateTime.now();
    const weekdays = [
      'senin',
      'selasa',
      'rabu',
      'kamis',
      'jumat',
      'sabtu',
      'minggu',
    ];
    final dashboard = DosenDashboard(
      dosen: const LecturerProfile(
        fullName: 'Dosen',
        staffId: '',
        email: '',
        phoneNumber: '',
        role: 'Dosen',
      ),
      tanggal: '',
      summary: const AttendanceSummary(),
      jadwal: [
        DosenJadwalItem(
          jadwalId: 'schedule-1',
          courseName: 'Basis Data',
          hari: weekdays[today.weekday - 1],
          periodStart: DateTime(today.year, today.month, today.day),
          periodEnd: DateTime(today.year, today.month, today.day),
          startTime: '08:00',
          endTime: '09:40',
        ),
      ],
      kelas: const [],
    );
    final recap = Completer<AttendanceSession>();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const CekPresensiPage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dosenDashboardProvider.overrideWith((ref) async => dashboard),
          scheduleAttendanceProvider.overrideWith((ref, query) => recap.future),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('08:00 - 09:40'), findsOneWidget);
    expect(find.text('Memuat rekap...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    recap.completeError(Exception('Tidak tersedia'));
    await tester.pumpAndSettle();
    expect(find.text('08:00 - 09:40'), findsOneWidget);
    expect(find.text('Rekap tidak dapat dimuat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

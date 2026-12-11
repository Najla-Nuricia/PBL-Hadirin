import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/location_service.dart';
import 'package:mobile/data/mhs/dummy_student_auth_repository.dart';
import 'package:mobile/pages/mhs/absensi_page.dart';
import 'package:mobile/theme/app_theme.dart';

class _HangingLocationService extends LocationService {
  int calls = 0;

  @override
  Future<DeviceLocation> currentPosition({
    Duration timeout = const Duration(seconds: 15),
  }) {
    calls++;
    return Completer<DeviceLocation>().future;
  }
}

void main() {
  setUp(() async {
    await studentAuthRepository.logout();
  });

  testWidgets('location retry stays pressable while a request is stuck', (
    tester,
  ) async {
    final service = _HangingLocationService();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AbsensiPage(locationServiceOverride: service),
      ),
    );
    await tester.pumpAndSettle();

    final retry = find.byKey(const ValueKey('location-retry'));
    expect(tester.widget<IconButton>(retry).onPressed, isNotNull);

    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pump();

    expect(service.calls, 2);
  });

  testWidgets('stuck location request stops locating after the timeout', (
    tester,
  ) async {
    final service = _HangingLocationService();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AbsensiPage(locationServiceOverride: service),
      ),
    );
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 21));

    expect(find.text('Lokasi belum terdeteksi'), findsOneWidget);
    final retry = find.byKey(const ValueKey('location-retry'));
    expect(tester.widget<IconButton>(retry).onPressed, isNotNull);
  });
}

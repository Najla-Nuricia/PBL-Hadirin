import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/widgets/app_status.dart';

void main() {
  testWidgets(
    'attendance recap only shows pending when there are pending students',
    (tester) async {
      Widget buildAttendanceBar({required int belumAbsen}) {
        return MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AttendanceBar(
              hadir: 1,
              izin: 0,
              sakit: 0,
              belumAbsen: belumAbsen,
              alfa: 2,
            ),
          ),
        );
      }

      await tester.pumpWidget(buildAttendanceBar(belumAbsen: 0));
      expect(find.text('Belum Absen'), findsNothing);
      expect(find.text('2'), findsOneWidget);

      await tester.pumpWidget(buildAttendanceBar(belumAbsen: 3));
      expect(find.text('Belum Absen'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    },
  );
}

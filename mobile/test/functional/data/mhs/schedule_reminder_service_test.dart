import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/mhs/schedule_reminder_service.dart';
import 'package:mobile/data/mhs/student_schedule.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const alarmChannel = MethodChannel('hadirin/alarm');
  const notificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );

  const schedule = StudentSchedule(
    courseName: 'Pemrograman Web',
    startTime: '08:00',
    endTime: '09:40',
    room: 'Ruang J301',
    lecturerName: 'Budi Santoso',
    dayOfWeek: 3, // Rabu
  );

  group('nextReminderTime', () {
    test('menjadwalkan 30 menit sebelum kelas minggu ini', () {
      final result = ScheduleReminderService.nextReminderTime(
        schedule,
        now: DateTime(2026, 11, 23, 7), // Senin
      );
      expect(result, DateTime(2026, 11, 25, 7, 30)); // Rabu
    });

    test('lempar ke minggu depan jika jendela hari ini sudah lewat', () {
      final result = ScheduleReminderService.nextReminderTime(
        schedule,
        now: DateTime(2026, 11, 25, 7, 31), // Rabu, lewat 07:30
      );
      expect(result, DateTime(2026, 12, 2, 7, 30));
    });

    test('null untuk jam di luar rentang', () {
      const invalid = StudentSchedule(
        courseName: 'Pemrograman Web',
        startTime: '25:99',
        endTime: '09:40',
        room: 'Ruang J301',
        lecturerName: 'Budi Santoso',
        dayOfWeek: 3,
      );
      expect(
        ScheduleReminderService.nextReminderTime(
          invalid,
          now: DateTime(2026, 11, 23, 7),
        ),
        isNull,
      );
    });
  });

  group('idFor', () {
    test('stabil untuk jadwal yang sama', () {
      expect(
        ScheduleReminderService.idFor(schedule),
        ScheduleReminderService.idFor(schedule),
      );
    });

    test('berbeda untuk jam atau matkul berbeda', () {
      final otherTime = StudentSchedule(
        courseName: schedule.courseName,
        startTime: '09:00',
        endTime: schedule.endTime,
        room: schedule.room,
        lecturerName: schedule.lecturerName,
        dayOfWeek: schedule.dayOfWeek,
      );
      final otherCourse = StudentSchedule(
        courseName: 'Basis Data',
        startTime: schedule.startTime,
        endTime: schedule.endTime,
        room: schedule.room,
        lecturerName: schedule.lecturerName,
        dayOfWeek: schedule.dayOfWeek,
      );
      expect(
        ScheduleReminderService.idFor(schedule),
        isNot(ScheduleReminderService.idFor(otherTime)),
      );
      expect(
        ScheduleReminderService.idFor(schedule),
        isNot(ScheduleReminderService.idFor(otherCourse)),
      );
      expect(ScheduleReminderService.idFor(schedule), greaterThan(0));
    });
  });

  group('Android exact alarm channel', () {
    late List<MethodCall> alarmCalls;
    late bool exactGranted;

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      SharedPreferences.setMockInitialValues({});
      alarmCalls = [];
      exactGranted = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(alarmChannel, (call) async {
            alarmCalls.add(call);
            if (call.method == 'canScheduleExactAlarms') {
              return exactGranted;
            }
            return null;
          });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(notificationsChannel, (call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'requestNotificationsPermission') return true;
            return null;
          });
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(alarmChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(notificationsChannel, null);
    });

    test('requestExactAlarmPermission tidak membuka Settings bila izin sudah aktif', () async {
      final service = ScheduleReminderService(
        isAndroidOverride: true,
        notificationsEnabledCheck: () async => true,
      );

      final granted = await service.requestExactAlarmPermission();

      expect(granted, isTrue);
      expect(alarmCalls.map((c) => c.method), ['canScheduleExactAlarms']);
    });

    test('requestExactAlarmPermission membuka pengaturan saat izin belum diberikan', () async {
      exactGranted = false;
      final service = ScheduleReminderService(
        isAndroidOverride: true,
        notificationsEnabledCheck: () async => true,
      );

      final granted = await service.requestExactAlarmPermission();

      expect(granted, isFalse);
      expect(alarmCalls.map((c) => c.method), [
        'canScheduleExactAlarms',
        'openExactAlarmSettings',
        'canScheduleExactAlarms',
      ]);
    });

    test('sync menjadwalkan alarm lewat channel native saat izin notifikasi dan exact aktif', () async {
      final service = ScheduleReminderService(
        isAndroidOverride: true,
        notificationsEnabledCheck: () async => true,
      );
      final id = ScheduleReminderService.idFor(schedule);

      await service.sync([schedule], {id});

      final scheduleCalls = alarmCalls
          .where((call) => call.method == 'schedule')
          .toList();
      expect(scheduleCalls, hasLength(1));
      final args = Map<String, dynamic>.from(
        scheduleCalls.single.arguments as Map,
      );
      expect(args['id'], id);
      expect(args['body'], contains('Pemrograman Web'));
      expect(args['at'], isA<int>());
    });

    test(
      'sync melempar error izin alarm presisi saat native melaporkan false',
      () async {
        exactGranted = false;
        final service = ScheduleReminderService(
          isAndroidOverride: true,
          notificationsEnabledCheck: () async => true,
        );
        final id = ScheduleReminderService.idFor(schedule);

        await expectLater(
          service.sync([schedule], {id}),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('alarm presisi'),
            ),
          ),
        );
      },
    );
  });
}

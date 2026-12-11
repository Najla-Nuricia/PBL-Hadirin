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

    test('mendukung format HH:MM:SS dan batas tepat 1 detik sebelum alarm', () {
      const withSeconds = StudentSchedule(
        courseName: 'Pemrograman Web',
        startTime: '08:00:00',
        endTime: '09:40:00',
        room: 'Ruang J301',
        lecturerName: 'Budi Santoso',
        dayOfWeek: 3,
      );
      expect(
        ScheduleReminderService.nextReminderTime(
          withSeconds,
          now: DateTime(2026, 11, 25, 7, 29, 59),
        ),
        DateTime(2026, 11, 25, 7, 30),
      );
      // Tepat di menit alarm dianggap sudah terlewat -> minggu depan.
      expect(
        ScheduleReminderService.nextReminderTime(
          withSeconds,
          now: DateTime(2026, 11, 25, 7, 30),
        ),
        DateTime(2026, 12, 2, 7, 30),
      );
    });

    test('edge case kelas lewat tengah malam mundur ke hari sebelumnya', () {
      const earlyMorning = StudentSchedule(
        courseName: 'Kuliah Dini Hari',
        startTime: '00:15',
        endTime: '01:45',
        room: 'Lab 1',
        lecturerName: 'Budi Santoso',
        dayOfWeek: 3, // Rabu
      );
      final result = ScheduleReminderService.nextReminderTime(
        earlyMorning,
        now: DateTime(2026, 11, 24, 23, 40), // Selasa 23:40
      );
      expect(result, DateTime(2026, 11, 24, 23, 45));
    });

    test('null untuk format jam kosong atau tidak valid', () {
      for (final badTime in ['', 'abc', '08:60', '24:00', '-1:00']) {
        final invalid = StudentSchedule(
          courseName: 'Pemrograman Web',
          startTime: badTime,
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
          reason: 'Expected null for startTime="$badTime"',
        );
      }
    });
  });

  group('idFor', () {
    test('stabil untuk jadwal yang sama', () {
      expect(
        ScheduleReminderService.idFor(schedule),
        ScheduleReminderService.idFor(schedule),
      );
    });

    test(
      'menormalisasi huruf besar/kecil dan spasi di sekitar nama matkul',
      () {
        const variant = StudentSchedule(
          courseName: '  pemrograman WEB  ',
          startTime: '08:00',
          endTime: '09:40',
          room: 'Ruang J301',
          lecturerName: 'Budi Santoso',
          dayOfWeek: 3,
        );
        expect(
          ScheduleReminderService.idFor(variant),
          ScheduleReminderService.idFor(schedule),
        );
      },
    );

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
        expect(alarmCalls.where((c) => c.method == 'schedule'), isEmpty);
      },
    );

    test(
      'sync melempar error izin notifikasi saat notifikasi nonaktif',
      () async {
        final service = ScheduleReminderService(
          isAndroidOverride: true,
          notificationsEnabledCheck: () async => false,
        );
        final id = ScheduleReminderService.idFor(schedule);

        await expectLater(
          service.sync([schedule], {id}),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('notifikasi'),
            ),
          ),
        );
        expect(alarmCalls.where((c) => c.method == 'schedule'), isEmpty);
      },
    );

    test(
      'sync membatalkan alarm lama saat dinonaktifkan meski izin sudah dicabut',
      () async {
        const secondSchedule = StudentSchedule(
          courseName: 'Basis Data',
          startTime: '10:00',
          endTime: '11:40',
          room: 'Ruang J302',
          lecturerName: 'Siti Aminah',
          dayOfWeek: 4,
        );
        final service = ScheduleReminderService(
          isAndroidOverride: true,
          notificationsEnabledCheck: () async => true,
        );
        final id1 = ScheduleReminderService.idFor(schedule);
        final id2 = ScheduleReminderService.idFor(secondSchedule);

        await service.sync([schedule, secondSchedule], {id1, id2});
        alarmCalls.clear();

        // Matikan hanya schedule pertama -> hanya id1 yang dibatalkan.
        await service.sync([schedule, secondSchedule], {id2});
        final canceledPartial = alarmCalls
            .where((c) => c.method == 'cancel')
            .map((c) => (c.arguments as Map)['id'])
            .toList();
        expect(canceledPartial, [id1]);

        // Cabut kedua izin lalu matikan semua alarm -> tetap bisa membatalkan id2.
        exactGranted = false;
        alarmCalls.clear();
        final revokedService = ScheduleReminderService(
          isAndroidOverride: true,
          notificationsEnabledCheck: () async => false,
        );
        await revokedService.sync([schedule, secondSchedule], <int>{});
        final canceledAll = alarmCalls
            .where((c) => c.method == 'cancel')
            .map((c) => (c.arguments as Map)['id'])
            .toList();
        expect(canceledAll, [id2]);
      },
    );

    test(
      'showTestReminder membunyikan alarm native dan stopAlarm menghentikannya',
      () async {
        final service = ScheduleReminderService(
          isAndroidOverride: true,
          notificationsEnabledCheck: () async => true,
        );

        await service.showTestReminder(schedule);
        await service.stopAlarm();

        final fireCall = alarmCalls.firstWhere((c) => c.method == 'fire');
        expect(
          (fireCall.arguments as Map)['body'],
          contains('Pemrograman Web'),
        );
        expect((fireCall.arguments as Map)['body'], contains('Ruang J301'));
        expect(alarmCalls.any((c) => c.method == 'stop'), isTrue);
      },
    );

    test('showTestReminder gagal dengan error notifikasi saat izin notifikasi mati', () async {
      final service = ScheduleReminderService(
        isAndroidOverride: true,
        notificationsEnabledCheck: () async => false,
      );

      await expectLater(
        service.showTestReminder(schedule),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('notifikasi'),
          ),
        ),
      );
      expect(alarmCalls.where((c) => c.method == 'fire'), isEmpty);
    });

    test(
      'PlatformException dari channel native saat schedule tidak ditelan',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(alarmChannel, (call) async {
              alarmCalls.add(call);
              if (call.method == 'canScheduleExactAlarms') return true;
              if (call.method == 'schedule') {
                throw PlatformException(
                  code: 'alarm_error',
                  message: 'Izin alarm presisi belum diberikan',
                );
              }
              return null;
            });

        final service = ScheduleReminderService(
          isAndroidOverride: true,
          notificationsEnabledCheck: () async => true,
        );
        final id = ScheduleReminderService.idFor(schedule);

        await expectLater(
          service.sync([schedule], {id}),
          throwsA(isA<PlatformException>()),
        );
      },
    );

    test('canScheduleExactAlarms fallback ke plugin saat native MissingPluginException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(alarmChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(notificationsChannel, (call) async {
            if (call.method == 'canScheduleExactNotifications') return true;
            return null;
          });

      final service = ScheduleReminderService(
        isAndroidOverride: true,
        notificationsEnabledCheck: () async => true,
      );

      expect(await service.canScheduleExactAlarms(), isTrue);
    });

    test('non-Android langsung mengizinkan exact alarm tanpa memanggil channel native', () async {
      final service = ScheduleReminderService(
        isAndroidOverride: false,
        notificationsEnabledCheck: () async => true,
      );

      expect(await service.canScheduleExactAlarms(), isTrue);
      expect(await service.requestExactAlarmPermission(), isTrue);
      expect(alarmCalls, isEmpty);
    });
  });

  group('persistensi toggle alarm (SharedPreferences)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('saveEnabledState pada instalasi baru (SharedPreferences kosong) menyimpan dan memperbarui state', () async {
      final service = ScheduleReminderService(isAndroidOverride: false);
      final id = ScheduleReminderService.idFor(schedule);

      await service.saveEnabledState(id, true);
      expect(await service.loadEnabledStates(), {id.toString(): true});

      await service.saveEnabledState(id, false);
      expect(await service.loadEnabledStates(), {id.toString(): false});
    });

    test('loadEnabledStates dan saveEnabledState pulih dari data corrupt di SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        'schedule_reminder.enabled.v2': '{not-valid-json',
      });
      final service = ScheduleReminderService(isAndroidOverride: false);
      final id = ScheduleReminderService.idFor(schedule);

      expect(await service.loadEnabledStates(), isEmpty);
      await service.saveEnabledState(id, true);
      expect(await service.loadEnabledStates(), {id.toString(): true});
    });

    test(
      'loadEnabledStates menyaring nilai non-boolean dari map tersimpan',
      () async {
        SharedPreferences.setMockInitialValues({
          'schedule_reminder.enabled.v2': '{"1": true, "2": "invalid", "3": 1}',
        });
        final service = ScheduleReminderService(isAndroidOverride: false);

        expect(await service.loadEnabledStates(), {'1': true});
      },
    );
  });
}

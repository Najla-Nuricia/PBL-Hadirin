import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/mhs/schedule_reminder_service.dart';
import 'package:mobile/data/mhs/student_schedule.dart';

void main() {
  test('jadwal berlaku pada hari dan tanggal semester yang dipilih', () {
    final jadwal = StudentSchedule(
      courseName: 'Matematika',
      startTime: '09:00',
      endTime: '10:00',
      room: 'A',
      lecturerName: 'Dosen',
      dayOfWeek: DateTime.monday,
      periodStart: DateTime(2026, 9, 7),
      periodEnd: DateTime(2027, 3, 1),
    );

    expect(jadwal.occursOn(DateTime(2026, 8, 31)), isFalse);
    expect(jadwal.occursOn(DateTime(2026, 9, 7)), isTrue);
    expect(jadwal.occursOn(DateTime(2027, 3, 1, 23, 59)), isTrue);
    expect(jadwal.occursOn(DateTime(2027, 3, 8)), isFalse);
    expect(jadwal.occursOn(DateTime(2028, 3, 6)), isFalse);
    expect(jadwal.occursOn(DateTime(2026, 9, 8)), isFalse);
    expect(
      ScheduleReminderService.nextReminderTime(
        jadwal,
        now: DateTime(2027, 3, 2),
      ),
      isNull,
    );
  });
}

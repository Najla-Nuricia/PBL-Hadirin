/// Model untuk jadwal kelas mahasiswa.
class StudentSchedule {
  const StudentSchedule({
    this.scheduleId,
    required this.courseName,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.lecturerName,
    required this.dayOfWeek,
    this.periodStart,
    this.periodEnd,
    this.hasAlarm = false,
  });

  final String? scheduleId;
  final String courseName;
  final String startTime;
  final String endTime;
  final String room;
  final String lecturerName;

  /// 1 = Senin, 2 = Selasa, ... 7 = Minggu
  final int dayOfWeek;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final bool hasAlarm;

  bool occursOn(DateTime value) {
    final day = DateTime(value.year, value.month, value.day);
    return day.weekday == dayOfWeek &&
        (periodStart == null || !day.isBefore(periodStart!)) &&
        (periodEnd == null || !day.isAfter(periodEnd!));
  }

  StudentSchedule copyWith({bool? hasAlarm}) => StudentSchedule(
    scheduleId: scheduleId,
    courseName: courseName,
    startTime: startTime,
    endTime: endTime,
    room: room,
    lecturerName: lecturerName,
    dayOfWeek: dayOfWeek,
    periodStart: periodStart,
    periodEnd: periodEnd,
    hasAlarm: hasAlarm ?? this.hasAlarm,
  );
}

/// Data dummy jadwal kelas untuk demo.
const dummySchedules = [
  StudentSchedule(
    courseName: 'Pemrograman Web',
    startTime: '08:00',
    endTime: '09:40',
    room: 'Ruang J301',
    lecturerName: 'Budi Santoso, S.T., M.T.',
    dayOfWeek: 3, // Rabu
    hasAlarm: true,
  ),
  StudentSchedule(
    courseName: 'Basis Data',
    startTime: '10:00',
    endTime: '11:40',
    room: 'Ruang J302',
    lecturerName: 'R. Ardinawati, M.Kom.',
    dayOfWeek: 3,
    hasAlarm: false,
  ),
  StudentSchedule(
    courseName: 'Interaksi Manusia Komputer',
    startTime: '13:00',
    endTime: '14:40',
    room: 'Ruang J201',
    lecturerName: 'Rizky Putra, M.T.',
    dayOfWeek: 3,
    hasAlarm: false,
  ),
  StudentSchedule(
    courseName: 'Proyek Akhir',
    startTime: '15:00',
    endTime: '16:40',
    room: 'Ruang J301',
    lecturerName: 'Dewi Canyono, S.T., M.Eng.',
    dayOfWeek: 3,
    hasAlarm: false,
  ),
];

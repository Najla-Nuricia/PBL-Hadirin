// lib/models/dosen/attendance_status.dart
enum AttendanceStatus {
  hadir('Hadir'),
  izin('Izin'),
  sakit('Sakit'),
  belumAbsen('Belum Absen'),
  alfa('Alfa');

  const AttendanceStatus(this.label);
  final String label;

  /// Izin & sakit perlu ditinjau dosen (Terima / Tolak).
  bool get needsReview => this == izin || this == sakit;
}

/// Status dari API backend (snake_case/lowercase) ke enum Flutter.
AttendanceStatus attendanceStatusFromApi(String raw) => switch (raw
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[\s-]+'), '_')) {
  'hadir' => AttendanceStatus.hadir,
  'izin' => AttendanceStatus.izin,
  'sakit' => AttendanceStatus.sakit,
  'alfa' => AttendanceStatus.alfa,
  'belum_absen' || 'belum_hadir' || 'pending' => AttendanceStatus.belumAbsen,
  _ => AttendanceStatus.belumAbsen,
};

import '../../models/pengajuan_status.dart';

/// Model untuk rekap kehadiran mahasiswa.
class StudentAttendanceSummary {
  const StudentAttendanceSummary({
    required this.hadir,
    required this.izin,
    required this.sakit,
    required this.alfa,
  });

  final int hadir;
  final int izin;
  final int sakit;
  final int alfa;
}

/// Dummy data rekap kehadiran.
const dummyAttendanceSummary = StudentAttendanceSummary(
  hadir: 12,
  izin: 2,
  sakit: 1,
  alfa: 1,
);

enum AttendanceStatus { hadir, izin, sakit, belumAbsen, alfa }

class StudentAttendanceRecord {
  const StudentAttendanceRecord({
    required this.date,
    required this.courseName,
    required this.time,
    required this.status,
    this.lecturerName,
    this.className,
    this.kehadiranId,
    this.dokumenUrl,
    this.dokumenPath,
    this.jenisPengajuan,
    this.statusPengajuan,
  });

  final String date;
  final String courseName;
  final String time;
  final AttendanceStatus status;
  final String? lecturerName;
  final String? className;
  final String? kehadiranId;

  /// Signed URL surat yang diunggah mahasiswa lewat pengajuan.
  final String? dokumenUrl;
  final String? dokumenPath;
  final String? jenisPengajuan;
  final PengajuanStatus? statusPengajuan;

  bool get hasDocument => dokumenUrl != null && dokumenUrl!.trim().isNotEmpty;

  String get documentName {
    final raw = dokumenPath ?? '';
    final name = raw.split(RegExp(r'[/\\]')).last;
    return name.isEmpty ? 'Surat keterangan' : name;
  }
}

const dummyAttendanceRecords = [
  StudentAttendanceRecord(
    date: '2026-11-14',
    courseName: 'Pemrograman Web',
    time: '10:05',
    status: AttendanceStatus.hadir,
    lecturerName: 'Budi Santoso, S.T., M.T.',
    className: 'TI-3A',
  ),
  StudentAttendanceRecord(
    date: '2026-11-13',
    courseName: 'Basis Data',
    time: '10:02',
    status: AttendanceStatus.izin,
    lecturerName: 'R. Ardinawati, M.Kom.',
    className: 'TI-3A',
  ),
  StudentAttendanceRecord(
    date: '2026-11-12',
    courseName: 'Interaksi Manusia Komputer',
    time: '13:10',
    status: AttendanceStatus.sakit,
    lecturerName: 'Rizky Putra, M.T.',
    className: 'TI-3A',
    kehadiranId: 'demo-sakit-1',
    dokumenUrl: 'https://example.com/surat_sakit_12_nov_2026.pdf',
    dokumenPath: 'demo/surat_sakit_12_nov_2026.pdf',
    jenisPengajuan: 'sakit',
    statusPengajuan: PengajuanStatus.diterima,
  ),
  StudentAttendanceRecord(
    date: '2026-11-08',
    courseName: 'Pemrograman Web',
    time: '10:07',
    status: AttendanceStatus.hadir,
    lecturerName: 'Budi Santoso, S.T., M.T.',
    className: 'TI-3A',
  ),
  StudentAttendanceRecord(
    date: '2026-11-06',
    courseName: 'Proyek Akhir',
    time: '15:12',
    status: AttendanceStatus.alfa,
    lecturerName: 'Dewi Canyono, S.T., M.Eng.',
    className: 'TI-3A',
  ),
];

/// Model untuk notifikasi/pengingat kelas.
class ClassReminder {
  const ClassReminder({
    required this.message,
    required this.courseName,
    required this.time,
    required this.room,
  });

  final String message;
  final String courseName;
  final String time;
  final String room;
}

/// Dummy pengingat kelas aktif.
const dummyClassReminder = ClassReminder(
  message: '30 menit lagi!',
  courseName: 'Pemrograman Web',
  time: '08:00',
  room: 'Ruang J301',
);

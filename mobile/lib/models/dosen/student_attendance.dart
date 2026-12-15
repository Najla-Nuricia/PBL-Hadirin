// lib/models/dosen/student_attendance.dart
import '../pengajuan_status.dart';
import 'attendance_status.dart';

class SupportingDocument {
  const SupportingDocument({
    required this.fileName,
    this.sizeLabel = '',
    this.previewUrl,
    this.path,
  });

  factory SupportingDocument.fromJson(Map<String, dynamic> json) {
    final path = _firstDocumentString(json, const [
      'path',
      'dokumen_path',
      'dokumenPath',
      'file_path',
    ]);
    final previewUrl = _firstDocumentString(json, const [
      'previewUrl',
      'preview_url',
      'dokumen_url',
      'dokumenUrl',
      'signed_url',
      'download_url',
      'url',
    ]);
    return SupportingDocument(
      fileName:
          _firstDocumentString(json, const [
            'fileName',
            'file_name',
            'filename',
            'nama_file',
            'original_filename',
            'name',
          ]) ??
          _documentBasename(path ?? previewUrl ?? ''),
      sizeLabel:
          _firstDocumentString(json, const ['sizeLabel', 'size_label']) ?? '',
      previewUrl:
          previewUrl ??
          (Uri.tryParse(path ?? '')?.hasScheme == true ? path : null),
      path: path,
    );
  }

  static SupportingDocument? fromAttendanceJson(
    Map<String, dynamic> attendance,
  ) {
    final rawDocument =
        attendance['document'] ??
        attendance['dokumen'] ??
        attendance['supporting_document'] ??
        attendance['pengajuan'];
    if (rawDocument is Map<String, dynamic>) {
      return SupportingDocument.fromJson(rawDocument);
    }
    if (rawDocument is String && rawDocument.trim().isNotEmpty) {
      return SupportingDocument.fromJson({'url': rawDocument});
    }
    if ([
      'dokumen_url',
      'dokumenUrl',
      'dokumen_path',
      'dokumenPath',
      'signed_url',
      'file_path',
    ].any(attendance.containsKey)) {
      return SupportingDocument.fromJson(attendance);
    }
    return null;
  }

  static String? _firstDocumentString(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static String _documentBasename(String path) {
    final parts = path
        .split(RegExp(r'[/\\?#]'))
        .where((part) => part.isNotEmpty);
    return parts.isEmpty ? '' : parts.last;
  }

  final String fileName;
  final String sizeLabel;
  final String? previewUrl;

  /// Path dokumen dari backend (`dokumen_path` pengajuan).
  final String? path;

  bool get isImage {
    final imageExtension = RegExp(
      r'\.(jpg|jpeg|png|webp)(?:[?#]|$)',
      caseSensitive: false,
    );
    return [
      fileName,
      previewUrl,
      path,
    ].whereType<String>().any(imageExtension.hasMatch);
  }
}

class StudentAttendance {
  const StudentAttendance({
    required this.nim,
    required this.name,
    required this.className,
    required this.status,
    this.checkInTime,
    this.note,
    this.document,
    this.pengajuanId,
    this.pengajuanStatus,
  });

  factory StudentAttendance.fromJson(Map<String, dynamic> json) {
    return StudentAttendance(
      nim: (json['nim'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      className: (json['className'] as String?) ?? '',
      status: attendanceStatusFromApi(
        (json['status'] as String?) ?? 'belum_absen',
      ),
      checkInTime: json['checkInTime'] as String?,
      note: json['note'] as String?,
      document: SupportingDocument.fromAttendanceJson(json),
      pengajuanId: json['pengajuan_id'] as String?,
      pengajuanStatus: PengajuanStatus.fromApi(
        json['pengajuan_status'] as String?,
      ),
    );
  }

  final String nim;
  final String name;
  final String className;
  final AttendanceStatus status;
  final String? checkInTime;
  final String? note;
  final SupportingDocument? document;

  /// ID `pengajuan_ketidakhadiran`; dipakai sebagai kunci keputusan dosen.
  final String? pengajuanId;
  final PengajuanStatus? pengajuanStatus;

  String get id => nim;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

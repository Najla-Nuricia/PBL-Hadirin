import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/dosen/attendance_session.dart';
import 'package:mobile/models/dosen/attendance_status.dart';
import 'package:mobile/models/dosen/attendance_summary.dart';
import 'package:mobile/models/dosen/student_attendance.dart';
import 'package:mobile/pages/dosen/widgets/supporting_document_card.dart';

void main() {
  test('belum absen is not counted as alfa in attendance summaries', () {
    final summary = AttendanceSummary.fromStudents([
      const StudentAttendance(
        nim: '001',
        name: 'Mahasiswa hadir',
        className: 'TI-3A',
        status: AttendanceStatus.hadir,
      ),
      const StudentAttendance(
        nim: '002',
        name: 'Mahasiswa belum absen',
        className: 'TI-3A',
        status: AttendanceStatus.belumAbsen,
      ),
      const StudentAttendance(
        nim: '003',
        name: 'Mahasiswa alfa',
        className: 'TI-3A',
        status: AttendanceStatus.alfa,
      ),
    ]);

    expect(summary.hadir, 1);
    expect(summary.alfa, 1);
    expect(summary.total, 3);
    expect(summary.persentaseKehadiran, 50);
  });

  test('attendance API status belum_absen maps to the pending status', () {
    final student = StudentAttendance.fromJson({
      'nim': '001',
      'name': 'Mahasiswa',
      'className': 'TI-3A',
      'status': 'belum_absen',
    });

    expect(student.status, AttendanceStatus.belumAbsen);
  });

  test('rejected leave stays alfa in the roster and recap', () {
    final session = AttendanceSession.fromApiJson({
      'date': '2026-12-07',
      'students': [
        {'nim': '001', 'name': 'Izin ditolak', 'status': 'alfa'},
        {'nim': '002', 'name': 'Hadir', 'status': 'hadir'},
        {'nim': '003', 'name': 'Belum absen', 'status': 'belum_absen'},
      ],
      'summary': {
        'hadir': 1,
        'izin': 0,
        'sakit': 0,
        'belum_absen': 1,
        'alfa': 1,
        'total': 3,
        'persentase_kehadiran': 50,
      },
    });

    expect(session.students.map((student) => student.status), [
      AttendanceStatus.alfa,
      AttendanceStatus.hadir,
      AttendanceStatus.belumAbsen,
    ]);
    expect(session.ringkasan.alfa, 1);
    expect(session.ringkasan.hadir, 1);
    expect(session.ringkasan.belumAbsen, 1);
    expect(session.ringkasan.persentaseKehadiran, 50);
  });

  test('API recap does not count pending students as alfa', () {
    final session = AttendanceSession.fromApiJson({
      'date': '2026-12-11',
      'students': [
        {
          'nim': '001',
          'name': 'Mahasiswa hadir',
          'className': 'TI-3A',
          'status': 'hadir',
        },
        {
          'nim': '002',
          'name': 'Mahasiswa belum absen',
          'className': 'TI-3A',
          'status': 'belum_absen',
        },
      ],
      'summary': {
        'hadir': 1,
        'izin': 0,
        'sakit': 0,
        'belum_absen': 0,
        'alfa': 15,
        'total': 16,
        'persentase_kehadiran': 6,
      },
    });

    expect(session.ringkasan.hadir, 1);
    expect(session.ringkasan.belumAbsen, 1);
    expect(session.ringkasan.alfa, 0);
    expect(session.ringkasan.total, 2);
  });

  group('SupportingDocument parsing', () {
    test('reads a signed attachment URL and identifies images', () {
      final attendance = StudentAttendance.fromJson({
        'nim': '2211003',
        'name': 'Citra Lestari',
        'status': 'izin',
        'dokumen': {
          'dokumen_url': 'https://files.example/surat-izin.jpg?signature=abc',
          'nama_file': 'surat-izin.jpg',
        },
      });

      expect(attendance.document?.previewUrl, contains('signature=abc'));
      expect(attendance.document?.fileName, 'surat-izin.jpg');
      expect(attendance.document?.isImage, isTrue);
    });

    test('reads a document path from a nested request', () {
      final attendance = StudentAttendance.fromJson({
        'nim': '2211005',
        'name': 'Eko Prasetyo',
        'status': 'sakit',
        'pengajuan': {'dokumen_path': '/uploads/surat-dokter.pdf'},
      });

      expect(attendance.document?.path, '/uploads/surat-dokter.pdf');
      expect(attendance.document?.fileName, 'surat-dokter.pdf');
      expect(attendance.document?.isImage, isFalse);
    });
  });

  testWidgets('image displays immediately without a view button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportingDocumentCard(
            document: const SupportingDocument(
              fileName: 'surat-izin.jpg',
              previewUrl: 'https://files.example/surat-izin.jpg',
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.byTooltip('Lihat dokumen'), findsNothing);
    expect(find.byTooltip('Buka dokumen'), findsNothing);
  });

  testWidgets('non-image document view action invokes its callback', (
    tester,
  ) async {
    var wasViewed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportingDocumentCard(
            document: const SupportingDocument(fileName: 'surat-izin.pdf'),
            onView: () => wasViewed = true,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Buka dokumen'));

    expect(wasViewed, isTrue);
  });
}

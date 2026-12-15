import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/data/dosen/lecturer_providers.dart';
import 'package:mobile/models/dosen/attendance_session.dart';
import 'package:mobile/models/dosen/attendance_status.dart';
import 'package:mobile/models/dosen/student_attendance.dart';
import 'package:mobile/models/pengajuan_status.dart';
import 'package:mobile/pages/dosen/student_detail_page.dart';
import 'package:mobile/pages/dosen/widgets/student_attendance_tile.dart';
import 'package:mobile/theme/app_theme.dart';

/// Payload nyata `GET /dosen/jadwal/{id}/kehadiran` untuk mahasiswa berstatus
/// sakit yang melampirkan surat.
const _apiPayload = {
  'jadwal_id': 'jadwal-1',
  'sesi_presensi_id': 'sesi-1',
  'courseName': 'Kecerdasan Buatan',
  'className': 'TI-3Z',
  'date': '2026-12-11',
  'summary': {
    'hadir': 0,
    'izin': 0,
    'sakit': 1,
    'belum_absen': 0,
    'alfa': 0,
    'total': 1,
  },
  'students': [
    {
      'nim': '333',
      'name': 'Alma',
      'className': 'TI-3Z',
      'status': 'sakit',
      'checkInTime': null,
      'note': 'Sy anu',
      'document': {
        'fileName':
            '5058be15f417_Food_Waste_Connect_Platform_Penghubung_Sampah_Ma.pdf',
        'path': '333/5058be15f417_Food_Waste_Connect_Platform_Penghubung_Sampah_Ma.pdf',
        'dokumen_url': 'https://example.supabase.co/storage/v1/object/public/dokumen-pengajuan/333/surat_sakit.pdf',
      },
      'pengajuan_id': 'pengajuan-1',
      'pengajuan_status': 'pending',
    },
  ],
};

StudentAttendance _sakitStudent() =>
    AttendanceSession.fromApiJson(_apiPayload).students.single;

Map<String, dynamic> _payloadWith({
  required String status,
  required String pengajuanStatus,
}) {
  final student = Map<String, dynamic>.from(
    (_apiPayload['students'] as List<dynamic>).single as Map<String, dynamic>,
  );
  student['status'] = status;
  student['pengajuan_status'] = pengajuanStatus;
  return {..._apiPayload, 'students': [student]};
}

Future<void> _pumpDetail(
  WidgetTester tester,
  Map<String, dynamic> payload,
) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) =>
            const StudentDetailPage(studentId: '333'),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        attendanceSessionProvider.overrideWith(
          (ref) async => AttendanceSession.fromApiJson(payload),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('surat sakit dari backend terbaca sebagai dokumen pendukung', () {
    final student = _sakitStudent();

    expect(student.status, AttendanceStatus.sakit);
    expect(student.note, 'Sy anu');
    expect(student.document, isNotNull);
    expect(
      student.document!.fileName,
      '5058be15f417_Food_Waste_Connect_Platform_Penghubung_Sampah_Ma.pdf',
    );
    expect(student.document!.previewUrl, contains('surat_sakit.pdf'));
  });

  test('status pengajuan dan id dibaca dari respons dosen', () {
    final student = _sakitStudent();

    expect(student.pengajuanId, 'pengajuan-1');
    expect(student.pengajuanStatus, PengajuanStatus.pending);
  });

  testWidgets('pengajuan pending menampilkan tombol keputusan', (
    tester,
  ) async {
    await _pumpDetail(tester, _apiPayload);

    expect(find.text('Terima'), findsOneWidget);
    expect(find.text('Tolak'), findsOneWidget);
  });

  testWidgets('pengajuan diterima menampilkan banner tanpa tombol', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _payloadWith(status: 'sakit', pengajuanStatus: 'diterima'),
    );

    expect(find.text('Pengajuan telah disetujui'), findsOneWidget);
    expect(find.text('Terima'), findsNothing);
    expect(find.text('Tolak'), findsNothing);
  });

  testWidgets('pengajuan ditolak menampilkan banner tanpa tombol', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _payloadWith(status: 'alfa', pengajuanStatus: 'ditolak'),
    );

    expect(find.text('Pengajuan telah ditolak'), findsOneWidget);
    expect(find.text('Terima'), findsNothing);
    expect(find.text('Tolak'), findsNothing);
  });

  testWidgets('baris daftar kehadiran dosen menandai surat sakit', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StudentAttendanceTile(student: _sakitStudent(), onTap: () {}),
        ),
      ),
    );

    expect(find.text('Surat'), findsOneWidget);
  });

  testWidgets('detail mahasiswa dosen menampilkan surat sakit', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const StudentDetailPage(studentId: '333'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceSessionProvider.overrideWith(
            (ref) async => AttendanceSession.fromApiJson(_apiPayload),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sy anu'), findsOneWidget);
    expect(
      find.text(
        '5058be15f417_Food_Waste_Connect_Platform_Penghubung_Sampah_Ma.pdf',
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Buka dokumen'), findsOneWidget);
  });
}

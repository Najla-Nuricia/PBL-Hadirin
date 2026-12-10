import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/dosen/student_attendance.dart';
import 'package:mobile/pages/dosen/widgets/supporting_document_card.dart';

void main() {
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

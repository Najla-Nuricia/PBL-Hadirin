import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/admin/jadwal.dart';
import 'package:mobile/pages/admin/tambah_dosen_page.dart';

void main() {
  for (final isEdit in [false, true]) {
    testWidgets('email wajib dan valid saat ${isEdit ? "edit" : "tambah"} dosen',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: TambahDosenPage(
          initialItem: isEdit
              ? const Dosen(nip: '123', nama: 'Budi', email: 'budi@example.com')
              : null,
        ),
      ));
      final fields = find.byType(TextFormField);
      if (!isEdit) {
        await tester.enterText(fields.at(0), '123');
        await tester.enterText(fields.at(1), 'Budi');
      }
      await tester.enterText(fields.at(2), '');
      expect(tester.state<FormState>(find.byType(Form)).validate(), isFalse);
      await tester.pump();
      expect(find.text('Email dosen wajib diisi'), findsOneWidget);
      await tester.enterText(fields.at(2), 'email-salah');
      expect(tester.state<FormState>(find.byType(Form)).validate(), isFalse);
      await tester.pump();
      expect(find.text('Email tidak valid'), findsOneWidget);
      await tester.enterText(fields.at(2), 'budi@example.com');
      expect(tester.state<FormState>(find.byType(Form)).validate(), isTrue);
    });
  }
}

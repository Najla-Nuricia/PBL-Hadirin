import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/auth/secure_auth_session_store.dart';
import 'package:mobile/data/mhs/dummy_student_auth_repository.dart';
import 'package:mobile/pages/mhs/change_password_page.dart';

void main() {
  setUp(MemoryAuthSessionStore.clearAll);

  testWidgets('changes password using the current password', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = DummyStudentAuthRepository(latency: Duration.zero);
    final nim = DummyStudentAuthRepository.demoAccount.nim;
    await tester.pumpWidget(
      MaterialApp(
        home: ChangePasswordPage(nim: nim, repository: repository),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('current-password-field')),
      'wrong-password',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-password-field')),
      'password-baru',
    );
    await tester.enterText(
      find.byKey(const ValueKey('confirm-password-field')),
      'password-baru',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));

    expect(find.text('Kata sandi saat ini salah.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('current-password-field')),
      DummyStudentAuthRepository.demoAccount.password,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));

    expect(find.text('Kata sandi berhasil diubah.'), findsOneWidget);
    expect(
      await tester.runAsync(
        () => repository.login(nim: nim, password: 'password-baru'),
      ),
      isNotNull,
    );
  });

  testWidgets('validates empty, short, identical, and mismatched inputs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = DummyStudentAuthRepository(latency: Duration.zero);
    await tester.pumpWidget(
      MaterialApp(
        home: ChangePasswordPage(
          nim: DummyStudentAuthRepository.demoAccount.nim,
          repository: repository,
        ),
      ),
    );

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi saat ini wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi baru wajib diisi.'), findsOneWidget);
    expect(find.text('Konfirmasi kata sandi wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('current-password-field')),
      'sandiLama1',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-password-field')),
      'pendek',
    );
    await tester.enterText(
      find.byKey(const ValueKey('confirm-password-field')),
      'tidakSama',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
    expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('new-password-field')),
      'sandiLama1',
    );
    await tester.enterText(
      find.byKey(const ValueKey('confirm-password-field')),
      'sandiLama1',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi baru harus berbeda.'), findsOneWidget);
  });

  testWidgets(
    'shows backend error message on remote failure without clearing form',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = DummyStudentAuthRepository(
        latency: Duration.zero,
        useRemoteApi: true,
        httpClient: MockClient((request) async {
          if (request.url.path == '/auth/login') {
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-mhs',
                'user': {
                  'nim': '2341720001',
                  'fullName': 'Mahasiswa Uji',
                  'className': 'TI-3A',
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'detail': 'Sesi login telah berakhir.'}),
            401,
          );
        }),
      );
      await tester.runAsync(
        () => repository.login(nim: '2341720001', password: 'oldpassword123'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ChangePasswordPage(nim: '2341720001', repository: repository),
        ),
      );

      await tester.enterText(
        find.byKey(const ValueKey('current-password-field')),
        'oldpassword123',
      );
      await tester.enterText(
        find.byKey(const ValueKey('new-password-field')),
        'newpassword123',
      );
      await tester.enterText(
        find.byKey(const ValueKey('confirm-password-field')),
        'newpassword123',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Sesi login telah berakhir.'), findsOneWidget);
      expect(find.text('oldpassword123'), findsOneWidget);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/admin/admin_auth_repository.dart';
import 'package:mobile/data/auth/secure_auth_session_store.dart';
import 'package:mobile/pages/admin/admin_change_password_page.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  setUp(() async {
    MemoryAuthSessionStore.clearAll();
    await adminAuthRepository.logout();
  });

  tearDown(() async {
    await adminAuthRepository.logout();
  });

  testWidgets('validates and updates admin password in demo session', (
    tester,
  ) async {
    await tester.runAsync(
      () => adminAuthRepository.login(
        username: AdminAuthRepository.demoUsername,
        password: AdminAuthRepository.demoPassword,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const AdminChangePasswordPage()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi saat ini wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('admin-current-password-field')),
      'salah123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('admin-new-password-field')),
      'rahasia456',
    );
    await tester.enterText(
      find.byKey(const ValueKey('admin-confirm-password-field')),
      'rahasia456',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi saat ini salah.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('admin-current-password-field')),
      AdminAuthRepository.demoPassword,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi berhasil diubah.'), findsOneWidget);
  });

  testWidgets('rejects short, identical, and mismatched passwords', (
    tester,
  ) async {
    await tester.runAsync(
      () => adminAuthRepository.login(
        username: AdminAuthRepository.demoUsername,
        password: AdminAuthRepository.demoPassword,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const AdminChangePasswordPage()),
    );
    await tester.pumpAndSettle();

    // Password baru < 8 karakter dan konfirmasi tidak sama.
    await tester.enterText(
      find.byKey(const ValueKey('admin-current-password-field')),
      AdminAuthRepository.demoPassword,
    );
    await tester.enterText(
      find.byKey(const ValueKey('admin-new-password-field')),
      '1234567',
    );
    await tester.enterText(
      find.byKey(const ValueKey('admin-confirm-password-field')),
      'berbeda123',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
    expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);

    // Password baru sama dengan password saat ini (minimal 8 karakter).
    await tester.enterText(
      find.byKey(const ValueKey('admin-current-password-field')),
      'sandiLama123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('admin-new-password-field')),
      'sandiLama123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('admin-confirm-password-field')),
      'sandiLama123',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi baru harus berbeda.'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/data/dosen/dummy_lecturer_auth_repository.dart';
import 'package:mobile/routing/lecturer_route_paths.dart';
import 'package:mobile/routing/lecturer_router.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late GoRouter router;

  Future<void> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    router = createLecturerRouter();
    addTearDown(router.dispose);
    router.go(LecturerRoutePaths.login);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextFormField),
  );

  String currentPath() => router.state.uri.path;

  Future<void> tapButton(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('login', () {
    testWidgets('back button returns to role selection', (tester) async {
      await pumpApp(tester);

      await tapButton(tester, find.byTooltip('Kembali'));

      expect(currentPath(), LecturerRoutePaths.onboardingRole);
      expect(find.text('Pilih peran Anda'), findsOneWidget);
    });

    testWidgets('shows validation errors for empty fields', (tester) async {
      await pumpApp(tester);

      expect(find.text('Login Dosen'), findsOneWidget);
      await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));

      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);
      expect(currentPath(), LecturerRoutePaths.login);
    });

    testWidgets('rejects a malformed email address', (tester) async {
      await pumpApp(tester);

      await tester.enterText(field('Email'), 'dosen.hadirin.id');
      await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));

      expect(find.text('Email tidak valid.'), findsOneWidget);
      expect(currentPath(), LecturerRoutePaths.login);
    });

    testWidgets('rejects wrong credentials', (tester) async {
      await pumpApp(tester);

      await tester.enterText(field('Email'), 'dosen@hadirin.id');
      await tester.enterText(field('Password'), 'salah-password');
      await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));

      expect(find.text('Email atau password salah.'), findsOneWidget);
      expect(currentPath(), LecturerRoutePaths.login);
    });

    testWidgets('logs in with the demo account and opens beranda', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.enterText(
        field('Email'),
        DummyLecturerAuthRepository.demoAccount.email,
      );
      await tester.enterText(
        field('Password'),
        DummyLecturerAuthRepository.demoAccount.password,
      );
      await tapButton(tester, find.widgetWithText(FilledButton, 'Masuk'));

      expect(currentPath(), LecturerRoutePaths.beranda);
      expect(find.byTooltip('Kembali'), findsNothing);
    });

    testWidgets('back from attendance list returns to its previous route', (
      tester,
    ) async {
      await pumpApp(tester);
      router.go(LecturerRoutePaths.beranda);
      await tester.pumpAndSettle();
      router.push(LecturerRoutePaths.daftarKehadiran);
      await tester.pumpAndSettle();

      expect(currentPath(), LecturerRoutePaths.daftarKehadiran);
      await tapButton(tester, find.byTooltip('Kembali'));

      expect(currentPath(), LecturerRoutePaths.beranda);
    });

    testWidgets('system back at the lecturer root does not exit the app', (
      tester,
    ) async {
      await pumpApp(tester);
      router.go(LecturerRoutePaths.beranda);
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(currentPath(), LecturerRoutePaths.beranda);
      expect(find.text('Jadwal Hari Ini'), findsOneWidget);
    });

    testWidgets('does not offer lecturer self-registration', (tester) async {
      await pumpApp(tester);

      expect(find.widgetWithText(OutlinedButton, 'Daftar'), findsNothing);
      expect(find.text('Registrasi Dosen'), findsNothing);
    });
  });
}

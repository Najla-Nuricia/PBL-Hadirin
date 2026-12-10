import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/routing/admin_router.dart';
import 'package:mobile/routing/lecturer_route_paths.dart';
import 'package:mobile/routing/lecturer_router.dart';
import 'package:mobile/routing/student_route_paths.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  Future<void> pumpRolePage(WidgetTester tester, GoRouter router) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    router.go('/onboarding/peran');
    await tester.pumpAndSettle();
    expect(find.text('Pilih peran Anda'), findsOneWidget);
  }

  Future<void> tapRole(WidgetTester tester, String label) async {
    final tile = find.text(label);
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  testWidgets('lecturer mode opens the student login from role picker', (
    tester,
  ) async {
    final router = createLecturerRouter(showOnboarding: true);
    await pumpRolePage(tester, router);

    await tapRole(tester, 'Mahasiswa');

    expect(router.state.uri.path, StudentRoutePaths.login);
    expect(find.text('Login Mahasiswa'), findsOneWidget);
  });

  testWidgets('lecturer mode opens the admin login from role picker', (
    tester,
  ) async {
    final router = createLecturerRouter(showOnboarding: true);
    await pumpRolePage(tester, router);

    await tapRole(tester, 'Admin');

    expect(router.state.uri.path, AdminRoutePaths.login);
    expect(find.text('Login Sekretaris Jurusan'), findsOneWidget);
  });

  testWidgets('admin mode opens the student login from role picker', (
    tester,
  ) async {
    final router = createAdminRouter(showOnboarding: true);
    await pumpRolePage(tester, router);

    await tapRole(tester, 'Mahasiswa');

    expect(router.state.uri.path, StudentRoutePaths.login);
    expect(find.text('Login Mahasiswa'), findsOneWidget);
  });

  testWidgets('lecturer mode opens the lecturer login from role picker', (
    tester,
  ) async {
    final router = createLecturerRouter(showOnboarding: true);
    await pumpRolePage(tester, router);

    await tapRole(tester, 'Dosen');

    expect(router.state.uri.path, LecturerRoutePaths.login);
    expect(find.text('Login Dosen'), findsOneWidget);
  });
}

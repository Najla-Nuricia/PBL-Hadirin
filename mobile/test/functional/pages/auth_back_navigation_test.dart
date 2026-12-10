import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/routing/admin_router.dart';
import 'package:mobile/routing/lecturer_route_paths.dart';
import 'package:mobile/routing/lecturer_router.dart';
import 'package:mobile/routing/student_router.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  Future<void> pumpRouter(WidgetTester tester, GoRouter router) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pressSystemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('system back from student login opens the role picker', (
    tester,
  ) async {
    final router = createStudentRouter();
    await pumpRouter(tester, router);
    expect(router.state.uri.path, StudentRoutePaths.login);

    await pressSystemBack(tester);

    expect(router.state.uri.path, StudentRoutePaths.onboardingRole);
    expect(find.text('Pilih peran Anda'), findsOneWidget);
  });

  testWidgets('system back from lecturer login opens the role picker', (
    tester,
  ) async {
    final router = createLecturerRouter(showOnboarding: true);
    await pumpRouter(tester, router);
    router.go(LecturerRoutePaths.login);
    await tester.pumpAndSettle();

    await pressSystemBack(tester);

    expect(router.state.uri.path, StudentRoutePaths.onboardingRole);
    expect(find.text('Pilih peran Anda'), findsOneWidget);
  });

  testWidgets('system back from admin login opens the role picker', (
    tester,
  ) async {
    final router = createAdminRouter();
    await pumpRouter(tester, router);
    expect(router.state.uri.path, AdminRoutePaths.login);

    await pressSystemBack(tester);

    expect(router.state.uri.path, StudentRoutePaths.onboardingRole);
    expect(find.text('Pilih peran Anda'), findsOneWidget);
  });

  testWidgets('system back from the role picker opens onboarding', (
    tester,
  ) async {
    final router = createStudentRouter();
    await pumpRouter(tester, router);
    router.go(StudentRoutePaths.onboardingRole);
    await tester.pumpAndSettle();

    await pressSystemBack(tester);

    expect(router.state.uri.path, StudentRoutePaths.onboarding);
    expect(find.text('Mulai'), findsOneWidget);
  });

  testWidgets('system back on onboarding does not leave the app', (
    tester,
  ) async {
    final router = createStudentRouter();
    await pumpRouter(tester, router);
    router.go(StudentRoutePaths.onboarding);
    await tester.pumpAndSettle();

    await pressSystemBack(tester);

    expect(router.state.uri.path, StudentRoutePaths.onboarding);
    expect(find.text('Mulai'), findsOneWidget);
  });

  testWidgets('in-app back arrow from login opens the role picker', (
    tester,
  ) async {
    final router = createStudentRouter();
    await pumpRouter(tester, router);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, StudentRoutePaths.onboardingRole);
    expect(find.text('Pilih peran Anda'), findsOneWidget);
  });
}

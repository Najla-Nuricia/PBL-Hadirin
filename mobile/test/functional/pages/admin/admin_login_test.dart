import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/routing/admin_router.dart';
import 'package:mobile/routing/student_router.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  testWidgets('admin login opens academic data and admin navbar works', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = adminRouter;
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light),
    );
    await tester.pumpAndSettle();

    expect(router.state.uri.path, AdminRoutePaths.login);
    expect(find.text('Login Sekretaris Jurusan'), findsOneWidget);
    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'admin');
    await tester.enterText(loginFields.at(1), '123');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, AdminRoutePaths.dataAkademik);
    expect(find.text('Data Akademik'), findsOneWidget);
    expect(find.text('Tahun Ajaran'), findsOneWidget);
    expect(find.text('Mata Kuliah'), findsOneWidget);
    expect(find.text('Dosen'), findsOneWidget);
    expect(find.text('Kelas'), findsOneWidget);
    expect(find.text('Ruangan'), findsOneWidget);
    expect(find.text('Akun'), findsOneWidget);
    expect(find.text('Tambah Jadwal'), findsNothing);

    await tester.tap(find.text('Jadwal'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AdminRoutePaths.jadwal);

    await tester.tap(find.byTooltip('Tambah Jadwal'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AdminRoutePaths.tambahJadwal);
  });

  testWidgets('admin login back button returns to role selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = createAdminRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Kembali'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih peran Anda'), findsOneWidget);
    expect(router.state.uri.path, AdminRoutePaths.onboardingRole);
  });

  testWidgets('Android back returns from Mata Kuliah to Data Akademik', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = createAdminRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light),
    );
    await tester.pumpAndSettle();

    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'admin');
    await tester.enterText(loginFields.at(1), '123');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Mata Kuliah'));
    await tester.tap(find.text('Mata Kuliah'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AdminRoutePaths.mataKuliah);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(router.state.uri.path, AdminRoutePaths.dataAkademik);
    expect(find.text('Data Akademik'), findsOneWidget);
  });

  testWidgets('student router admin shell memetakan tab dengan benar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = createStudentRouter();
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light),
    );
    await tester.pumpAndSettle();

    router.go(AdminRoutePaths.jadwal);
    await tester.pumpAndSettle();
    expect(find.text('Daftar Jadwal'), findsOneWidget);

    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AdminRoutePaths.akun);
    expect(find.text('Informasi Akun'), findsOneWidget);
    expect(find.text('Daftar Jadwal'), findsNothing);
  });
}

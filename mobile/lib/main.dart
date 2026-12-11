// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/admin/admin_auth_repository.dart';
import 'data/api_config.dart';
import 'data/auth/secure_auth_session_store.dart';
import 'data/dosen/dummy_lecturer_auth_repository.dart';
import 'data/mhs/dummy_student_auth_repository.dart';
import 'routing/admin_router.dart';
import 'routing/lecturer_router.dart';
import 'routing/student_router.dart';
import 'theme/app_theme.dart';

const _appRole = String.fromEnvironment('APP_ROLE');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.resolveBaseUrl();
  await adminAuthRepository.restoreSession();
  await lecturerAuthRepository.restoreSession();
  await studentAuthRepository.restoreSession();
  final activeRole = await defaultAuthSessionStore.readActiveRole();
  runApp(ProviderScope(child: HadirinApp(savedRole: activeRole)));
}

class HadirinApp extends StatelessWidget {
  const HadirinApp({this.savedRole, super.key});

  final String? savedRole;

  @override
  Widget build(BuildContext context) {
    final appRole = _appRole.isNotEmpty
        ? _appRole
        : savedRole != null
        ? savedRole!
        : 'student';

    return MaterialApp.router(
      title: 'Hadirin',
      theme: AppTheme.light,
      routerConfig: switch (appRole) {
        'student' => createStudentRouter(
          showOnboarding: studentAuthRepository.currentAccount == null,
          hasSession: studentAuthRepository.currentAccount != null,
        ),
        'lecturer' => createLecturerRouter(
          showOnboarding: lecturerAuthRepository.currentAccount == null,
        ),
        _ => createAdminRouter(
          showOnboarding: adminAuthRepository.currentAccount == null,
          hasSession: adminAuthRepository.currentAccount != null,
        ),
      },
    );
  }
}

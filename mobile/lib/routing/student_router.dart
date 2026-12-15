import 'package:go_router/go_router.dart';

import 'app_router.dart';
import 'student_route_paths.dart';

export 'student_route_paths.dart';

final GoRouter studentRouter = createStudentRouter();

GoRouter createStudentRouter({
  bool showOnboarding = false,
  bool hasSession = false,
}) => GoRouter(
  initialLocation: showOnboarding
      ? StudentRoutePaths.onboarding
      : hasSession
      ? StudentRoutePaths.beranda
      : StudentRoutePaths.login,
  routes: buildAppRoutes(),
);

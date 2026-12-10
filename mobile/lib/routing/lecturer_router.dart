// lib/routing/lecturer_router.dart
import 'package:go_router/go_router.dart';

import 'app_router.dart';
import 'lecturer_route_paths.dart';

final GoRouter lecturerRouter = createLecturerRouter();

GoRouter createLecturerRouter({bool showOnboarding = false}) => GoRouter(
  initialLocation: showOnboarding ? '/onboarding' : LecturerRoutePaths.beranda,
  routes: buildAppRoutes(),
);

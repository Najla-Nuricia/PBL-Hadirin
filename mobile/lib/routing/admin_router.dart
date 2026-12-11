import 'package:go_router/go_router.dart';

import 'admin_route_paths.dart';
import 'app_router.dart';

export 'admin_route_paths.dart';

final GoRouter adminRouter = createAdminRouter();

GoRouter createAdminRouter({
  bool showOnboarding = false,
  bool hasSession = false,
}) => GoRouter(
  initialLocation: showOnboarding
      ? '/onboarding'
      : hasSession
      ? AdminRoutePaths.dataAkademik
      : AdminRoutePaths.login,
  routes: buildAppRoutes(),
);

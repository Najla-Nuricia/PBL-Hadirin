import 'package:go_router/go_router.dart';

import '../pages/admin/admin_change_password_page.dart';
import '../pages/admin/admin_navigation_shell.dart';
import '../pages/admin/admin_profile_page.dart';
import '../pages/admin/auth/admin_login_page.dart';
import '../pages/admin/data_academic_page.dart';
import '../pages/admin/dosen_list_page.dart';
import '../pages/admin/jadwal_list_page.dart';
import '../pages/admin/kelas_list_page.dart';
import '../pages/admin/mahasiswa_list_page.dart';
import '../pages/admin/mata_kuliah_list_page.dart';
import '../pages/admin/tahun_ajaran_list_page.dart';
import '../pages/admin/whitelist_nim_page.dart';
import '../pages/admin/tambah_jadwal_page.dart';
import '../pages/admin/tambah_tahun_ajaran_page.dart';
import '../pages/admin/tambah_kelas_page.dart';
import '../pages/admin/ruangan_qr_page.dart';
import '../pages/admin/tambah_ruangan_page.dart';
import '../pages/admin/tambah_dosen_page.dart';
import '../pages/admin/tambah_mata_kuliah_page.dart';
import '../pages/onboarding_page.dart';
import 'admin_route_paths.dart';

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
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingWelcomePage(),
      routes: [
        GoRoute(
          path: 'peran',
          builder: (context, state) => OnboardingRolePage(
            onAdminPressed: () => context.go(AdminRoutePaths.login),
          ),
        ),
      ],
    ),
    GoRoute(
      path: AdminRoutePaths.login,
      builder: (context, state) => const AdminLoginPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.tambahJadwal,
      builder: (context, state) => const TambahJadwalPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.changePassword,
      builder: (context, state) => const AdminChangePasswordPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.tahunAjaran,
      builder: (context, state) => const TahunAjaranListPage(),
      routes: [
        GoRoute(
          path: AdminRoutePaths.tambahTahunAjaranSegment,
          builder: (context, state) => const TambahTahunAjaranPage(),
        ),
      ],
    ),
    GoRoute(
      path: AdminRoutePaths.kelas,
      builder: (context, state) => const KelasListPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.tambahKelas,
      builder: (context, state) => const TambahKelasPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.ruangan,
      builder: (context, state) => const RuanganQrPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.tambahRuangan,
      builder: (context, state) => const TambahRuanganPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.dosen,
      builder: (context, state) => const DosenListPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.mahasiswa,
      builder: (context, state) => const MahasiswaListPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.mataKuliah,
      builder: (context, state) => const MataKuliahListPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.tambahMataKuliah,
      builder: (context, state) => const TambahMataKuliahPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.tambahDosen,
      builder: (context, state) => const TambahDosenPage(),
    ),
    GoRoute(
      path: AdminRoutePaths.whitelistNim,
      builder: (context, state) => const WhitelistNimPage(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AdminNavigationShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AdminRoutePaths.dataAkademik,
              builder: (context, state) => const DataAcademicPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AdminRoutePaths.jadwal,
              builder: (context, state) => const JadwalListPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AdminRoutePaths.akun,
              builder: (context, state) => const AdminProfilePage(),
            ),
          ],
        ),
      ],
    ),
  ],
);

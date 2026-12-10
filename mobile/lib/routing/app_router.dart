// lib/routing/app_router.dart
import 'package:go_router/go_router.dart';

import '../data/dosen/lecturer_profile_preview.dart';
import '../data/mhs/dummy_student_auth_repository.dart';
import '../data/mhs/student_account.dart';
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
import '../pages/admin/ruangan_qr_page.dart';
import '../pages/admin/tahun_ajaran_list_page.dart';
import '../pages/admin/tambah_dosen_page.dart';
import '../pages/admin/tambah_jadwal_page.dart';
import '../pages/admin/tambah_kelas_page.dart';
import '../pages/admin/tambah_mata_kuliah_page.dart';
import '../pages/admin/tambah_ruangan_page.dart';
import '../pages/admin/tambah_tahun_ajaran_page.dart';
import '../pages/admin/whitelist_nim_page.dart';
import '../pages/dosen/attendance_list_page.dart';
import '../pages/dosen/auth/lecturer_login_page.dart';
import '../pages/dosen/cek_presensi_page.dart';
import '../pages/dosen/lecturer_change_password_page.dart';
import '../pages/dosen/lecturer_navigation_shell.dart';
import '../pages/dosen/lecturer_profile_page.dart';
import '../pages/dosen/student_detail_page.dart';
import '../pages/mhs/absensi_page.dart';
import '../pages/mhs/auth/student_face_scan_page.dart';
import '../pages/mhs/auth/student_login_page.dart';
import '../pages/mhs/auth/student_register_page.dart';
import '../pages/mhs/beranda_page.dart';
import '../pages/mhs/change_password_page.dart';
import '../pages/mhs/profil_page.dart';
import '../pages/mhs/riwayat_page.dart';
import '../pages/mhs/student_navigation_shell.dart';
import '../pages/mhs/surat_page.dart';
import '../pages/onboarding_page.dart';
import 'admin_route_paths.dart';
import 'back_to_route.dart';
import 'lecturer_route_paths.dart';
import 'student_route_paths.dart';

/// Semua rute ketiga peran.
///
/// Halaman pilih peran bisa membuka login peran mana pun, jadi setiap router
/// harus memuat rute mahasiswa, dosen, dan admin sekaligus. Router per peran
/// hanya berbeda di [GoRouter.initialLocation].
List<RouteBase> buildAppRoutes() => [
  GoRoute(
    path: StudentRoutePaths.onboarding,
    builder: (context, state) =>
        const BackToRoute(child: OnboardingWelcomePage()),
    routes: [
      GoRoute(
        path: 'peran',
        builder: (context, state) => BackToRoute(
          fallback: StudentRoutePaths.onboarding,
          child: OnboardingRolePage(
            onStudentPressed: () => context.go(StudentRoutePaths.login),
            onLecturerPressed: () => context.go(LecturerRoutePaths.login),
            onAdminPressed: () => context.go(AdminRoutePaths.login),
          ),
        ),
      ),
    ],
  ),
  GoRoute(
    path: LecturerRoutePaths.login,
    builder: (context, state) => BackToRoute(
      fallback: StudentRoutePaths.onboardingRole,
      child: const LecturerLoginPage(),
    ),
  ),
  StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) => LecturerNavigationShell(
      navigationShell: navigationShell,
      showNavbar: LecturerRoutePaths.showsNavbar(state.uri.path),
    ),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: LecturerRoutePaths.beranda,
            builder: (context, state) => const CekPresensiPage(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: LecturerRoutePaths.kehadiran,
            builder: (context, state) => const CekPresensiPage(),
            routes: [
              GoRoute(
                path: LecturerRoutePaths.daftarSegment,
                builder: (context, state) => const AttendanceListPage(),
                routes: [
                  GoRoute(
                    path: ':studentId',
                    builder: (context, state) => StudentDetailPage(
                      studentId: state.pathParameters['studentId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: LecturerRoutePaths.profil,
            builder: (context, state) =>
                LecturerProfilePage(profile: lecturerProfilePreview),
            routes: [
              GoRoute(
                path: 'ubah-kata-sandi',
                builder: (context, state) => const LecturerChangePasswordPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  GoRoute(
    path: AdminRoutePaths.login,
    builder: (context, state) => BackToRoute(
      fallback: StudentRoutePaths.onboardingRole,
      child: const AdminLoginPage(),
    ),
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
  GoRoute(
    path: StudentRoutePaths.login,
    builder: (context, state) => BackToRoute(
      fallback: StudentRoutePaths.onboardingRole,
      child: const StudentLoginPage(),
    ),
  ),
  GoRoute(
    path: StudentRoutePaths.register,
    builder: (context, state) => const StudentRegisterPage(),
    routes: [
      GoRoute(
        path: StudentRoutePaths.registerFaceScanSegment,
        redirect: (context, state) => state.extra is StudentRegistrationDraft
            ? null
            : StudentRoutePaths.register,
        builder: (context, state) => StudentFaceScanPage(
          draft: state.extra! as StudentRegistrationDraft,
        ),
      ),
    ],
  ),
  StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) {
      return StudentNavigationShell(
        navigationShell: navigationShell,
        showNavbar: state.uri.path != StudentRoutePaths.changePassword,
      );
    },
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: StudentRoutePaths.beranda,
            builder: (context, state) => const BerandaPage(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: StudentRoutePaths.riwayat,
            builder: (context, state) => const RiwayatPage(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: StudentRoutePaths.absensi,
            builder: (context, state) => const AbsensiPage(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: StudentRoutePaths.surat,
            builder: (context, state) => const SuratPage(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: StudentRoutePaths.profil,
            builder: (context, state) => ProfilPage(
              account:
                  studentAuthRepository.currentAccount ??
                  DummyStudentAuthRepository.demoAccount,
            ),
          ),
        ],
      ),
    ],
  ),
  GoRoute(
    path: StudentRoutePaths.changePassword,
    builder: (context, state) => ChangePasswordPage(
      nim:
          (studentAuthRepository.currentAccount ??
                  DummyStudentAuthRepository.demoAccount)
              .nim,
    ),
  ),
];

abstract final class AdminRoutePaths {
  /// Halaman pilih peran onboarding, dipakai tombol kembali di halaman login.
  static const onboardingRole = '/onboarding/peran';
  static const login = '/admin/login';
  static const dataAkademik = '/admin/data-akademik';
  static const tambahJadwal = '/admin/tambah-jadwal';
  static const jadwal = '/admin/jadwal';
  static const tahunAjaran = '/admin/tahun-ajaran';
  static const tambahTahunAjaranSegment = 'tambah';
  static const tambahTahunAjaran = '$tahunAjaran/$tambahTahunAjaranSegment';
  static const kelas = '/admin/kelas';
  static const tambahKelas = '/admin/kelas/tambah';
  static const ruangan = '/admin/ruangan';
  static const tambahRuangan = '/admin/ruangan/tambah';
  static const dosen = '/admin/dosen';
  static const tambahDosen = '/admin/dosen/tambah';
  static const mahasiswa = '/admin/mahasiswa';
  static const mataKuliah = '/admin/mata-kuliah';
  static const whitelistNim = '/admin/whitelist-nim';
  static const tambahMataKuliah = '/admin/mata-kuliah/tambah';
  static const akun = '/admin/akun';
  static const changePassword = '/admin/akun/ubah-kata-sandi';
}

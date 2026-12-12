/// Status keputusan dosen atas pengajuan izin, sakit, atau kompensasi.
///
/// Backend menyimpan `pending`, `diterima`, dan `ditolak`. Layar memakai satu
/// label Indonesia yang sama supaya dosen dan mahasiswa membaca status identik.
enum PengajuanStatus {
  pending('Menunggu'),
  diterima('Disetujui'),
  ditolak('Ditolak');

  const PengajuanStatus(this.label);

  final String label;

  static PengajuanStatus? fromApi(String? raw) {
    final normalized = (raw ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s-]+'), '_');
    return switch (normalized) {
      'pending' || 'menunggu' => pending,
      'diterima' || 'disetujui' => diterima,
      'ditolak' => ditolak,
      _ => null,
    };
  }

  /// Nilai yang dikirim ke backend saat dosen memutuskan.
  String get decisionValue => name;
}

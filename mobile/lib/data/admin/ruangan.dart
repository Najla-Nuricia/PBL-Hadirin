class RuanganQrItem {
  const RuanganQrItem({
    required this.kode,
    required this.nama,
    required this.qrToken,
    this.title = '',
    this.instruksi = '',
  });

  final String kode;
  final String nama;
  final String qrToken;
  final String title;
  final String instruksi;

  factory RuanganQrItem.fromJson(Map<String, dynamic> json) {
    final kode = (json['kode'] as String?)?.trim().toUpperCase() ?? '';
    final nama = (json['nama'] as String?)?.trim() ?? 'Ruangan $kode';
    final token = (json['qr_token'] as String?)?.trim() ?? 'HADIRIN:ROOM:$kode';
    return RuanganQrItem(
      kode: kode,
      nama: nama,
      qrToken: token,
      title:
          (json['title'] as String?) ?? 'KARTU PRESENSI PINTU: $nama ($kode)',
      instruksi: (json['instruksi'] as String?) ?? 'Pindai QR ini pada pintu ruangan sebelum masuk kelas untuk membuka verifikasi presensi wajah Hadirin.',
    );
  }
}

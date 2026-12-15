/// Model mahasiswa untuk kelola data dari sisi admin (`/admin/mahasiswa`).
///
/// Backend mengembalikan `UserSummary` yang mengirim beberapa alias
/// (`fullName`/`nama_lengkap`, `className`/`kelas`, dll), jadi semua dibaca
/// dengan aman.
class AdminMahasiswa {
  const AdminMahasiswa({
    required this.nim,
    required this.nama,
    this.email,
    this.noHp,
    this.kelasId,
    this.kelas,
    this.prodi,
    this.tingkat,
    this.hasFaceRegistered = false,
  });

  factory AdminMahasiswa.fromAdminApiJson(Map<String, dynamic> json) =>
      AdminMahasiswa(
        nim: _string(json['nim']),
        nama: _string(_first(json['fullName'], json['nama_lengkap'], json['name'])),
        email: _optional(_first(json['email'])),
        noHp: _optional(_first(json['phoneNumber'], json['no_hp'])),
        kelasId: _optional(_first(json['kelas_id'])),
        kelas: _optional(_first(json['className'], json['kelas'])),
        prodi: _optional(_first(json['prodi'])),
        tingkat: _integer(_first(json['tingkat'])),
        hasFaceRegistered: json['has_face_registered'] == true,
      );

  factory AdminMahasiswa.fromJson(Map<String, dynamic> json) =>
      AdminMahasiswa.fromAdminApiJson(json);

  final String nim;
  final String nama;
  final String? email;
  final String? noHp;
  final String? kelasId;
  final String? kelas;
  final String? prodi;
  final int? tingkat;
  final bool hasFaceRegistered;

  String get kelasLabel {
    final value = kelas?.trim();
    return value == null || value.isEmpty ? 'Belum ada kelas' : value;
  }

  static Object? _first(Object? a, [Object? b, Object? c]) =>
      (a != null && a.toString().isNotEmpty) ? a : (b != null && b.toString().isNotEmpty) ? b : c;

  static String _string(Object? value) => value?.toString() ?? '';

  static String? _optional(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static int? _integer(Object? value) {
    if (value is num) return value.toInt();
    if (value == null) return null;
    return int.tryParse(value.toString());
  }
}

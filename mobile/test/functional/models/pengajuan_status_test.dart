import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/pengajuan_status.dart';

void main() {
  test('status backend dan label mahasiswa memakai satu pemetaan', () {
    expect(PengajuanStatus.fromApi('pending'), PengajuanStatus.pending);
    expect(PengajuanStatus.fromApi('diterima'), PengajuanStatus.diterima);
    expect(PengajuanStatus.fromApi('disetujui'), PengajuanStatus.diterima);
    expect(PengajuanStatus.fromApi('ditolak'), PengajuanStatus.ditolak);
  });

  test('nilai kosong atau tidak dikenal tidak dipaksakan menjadi status', () {
    expect(PengajuanStatus.fromApi(null), isNull);
    expect(PengajuanStatus.fromApi(''), isNull);
    expect(PengajuanStatus.fromApi('entah'), isNull);
  });

  test('label yang dilihat mahasiswa dan dosen konsisten', () {
    expect(PengajuanStatus.pending.label, 'Menunggu');
    expect(PengajuanStatus.diterima.label, 'Disetujui');
    expect(PengajuanStatus.ditolak.label, 'Ditolak');
  });
}

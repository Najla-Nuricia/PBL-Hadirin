import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/dosen/dosen_dashboard.dart';

void main() {
  test('periode backend membatasi ganjil dan genap pada tanggal pilihan', () {
    final ganjil = DosenJadwalItem.fromJson({
      'jadwal_id': 'g1',
      'tanggal_mulai': '2026-09-01',
      'tanggal_selesai': '2027-03-01',
    });
    final genap = DosenJadwalItem.fromJson({
      'jadwal_id': 'g2',
      'tanggal_mulai': '2027-03-02',
      'tanggal_selesai': '2027-08-31',
    });
    expect(ganjil.appliesOn(DateTime(2026, 8, 31)), isFalse);
    expect(ganjil.appliesOn(DateTime(2027, 3, 1, 23)), isTrue);
    expect(ganjil.appliesOn(DateTime(2027, 3, 2)), isFalse);
    expect(genap.appliesOn(DateTime(2027, 3, 1)), isFalse);
    expect(genap.appliesOn(DateTime(2027, 3, 2)), isTrue);
    expect(genap.appliesOn(DateTime(2027, 8, 31)), isTrue);
    expect(genap.appliesOn(DateTime(2028, 3, 6)), isFalse);
    expect(
      DosenJadwalItem.fromJson({'jadwal_id': 'missing'})
          .appliesOn(DateTime.now()),
      isFalse,
    );
  });
}

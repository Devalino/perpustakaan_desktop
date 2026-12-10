import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_desktop/models/transaksi_models.dart';
import 'package:perpustakaan_desktop/utils/denda.dart';
import 'package:perpustakaan_desktop/utils/format.dart';

void main() {
  final tempo = DateTime(2026, 12, 10);

  test('tepat waktu atau lebih awal tidak terlambat', () {
    expect(hariTerlambat(tempo, DateTime(2026, 12, 10)), 0);
    expect(hariTerlambat(tempo, DateTime(2026, 12, 1)), 0);
  });

  test('hari terlambat dihitung dari tanggal, jam diabaikan', () {
    expect(hariTerlambat(tempo, DateTime(2026, 12, 13, 23, 59)), 3);
    expect(hariTerlambat(DateTime(2026, 12, 31), DateTime(2027, 1, 2)), 2);
  });

  test('denda = hari x eksemplar x Rp1.000', () {
    expect(hitungDenda(hariTerlambat: 3, totalEksemplar: 2), 6000);
    expect(hitungDenda(hariTerlambat: 0, totalEksemplar: 5), 0);
  });

  test('format rupiah dan tanggal', () {
    expect(rupiah(0), 'Rp0');
    expect(rupiah(1000), 'Rp1.000');
    expect(rupiah(1250000), 'Rp1.250.000');
    expect(tanggalSql(DateTime(2026, 1, 5)), '2026-01-05');
    expect(tanggalTampil(DateTime(2026, 1, 5)), '05/01/2026');
  });

  test('status TERLAMBAT dihitung, bukan disimpan', () {
    PeminjamanRingkas buat(String status) => PeminjamanRingkas.fromMap({
          'id_peminjaman': 'PJ001',
          'nama_anggota': 'Budi',
          'nama_petugas': 'Sari',
          'tanggal_pinjam': '2026-12-03',
          'tanggal_jatuh_tempo': '2026-12-10',
          'status_peminjaman': status,
          'total_buku': 2,
        });

    final dipinjam = buat('DIPINJAM');
    expect(dipinjam.statusTampilan(DateTime(2026, 12, 10)), 'DIPINJAM');
    expect(dipinjam.statusTampilan(DateTime(2026, 12, 12)), 'TERLAMBAT');
    expect(dipinjam.dendaBerjalan(DateTime(2026, 12, 12)), 4000);
    expect(buat('KEMBALI').statusTampilan(DateTime(2026, 12, 12)), 'KEMBALI');
    expect(buat('KEMBALI').dendaBerjalan(DateTime(2026, 12, 12)), 0);
  });
}

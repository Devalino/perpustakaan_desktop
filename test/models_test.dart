import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_desktop/models/models.dart';

void main() {
  test('Buku.fromMap membaca kolom huruf kapital dan kolom nullable', () {
    final b = Buku.fromMap({
      'ID_BUKU': 'B001',
      'JUDUL': 'Laskar Pelangi',
      'PENULIS': 'Andrea Hirata',
      'PENERBIT': null,
      'TAHUN_TERBIT': null,
      'STOK': 3,
    });
    expect(b.idBuku, 'B001');
    expect(b.penerbit, isNull);
    expect(b.tahunTerbit, isNull);
    expect(b.stok, 3);
  });

  test('Peminjaman dan Pengembalian round-trip', () {
    final p = Peminjaman.fromMap({
      'id_peminjaman': 'P001',
      'id_anggota': 'A001',
      'id_petugas': 'T001',
      'tanggal_pinjam': DateTime(2026, 1, 5),
      'tanggal_jatuh_tempo': DateTime(2026, 1, 12),
      'status_peminjaman': 'DIPINJAM',
    });
    expect(Peminjaman.fromMap(p.toMap()).tanggalJatuhTempo,
        DateTime(2026, 1, 12));

    final k = Pengembalian.fromMap({
      'id_pengembalian': 'K001',
      'id_peminjaman': 'P001',
      'tanggal_kembali': DateTime(2026, 1, 14),
      'denda': 2000,
    });
    expect(k.denda, 2000.0);
  });
}

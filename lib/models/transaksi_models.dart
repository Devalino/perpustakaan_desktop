import '../utils/denda.dart';
import '../utils/row_reader.dart';

/// Satu baris daftar peminjaman (gabungan PEMINJAMAN, ANGGOTA, PETUGAS).
class PeminjamanRingkas {
  const PeminjamanRingkas({
    required this.idPeminjaman,
    required this.namaAnggota,
    required this.namaPetugas,
    required this.tanggalPinjam,
    required this.tanggalJatuhTempo,
    required this.status,
    required this.totalBuku,
  });

  final String idPeminjaman;
  final String namaAnggota;
  final String namaPetugas;
  final DateTime tanggalPinjam;
  final DateTime tanggalJatuhTempo;

  /// Status di database: DIPINJAM atau KEMBALI.
  final String status;

  /// Total eksemplar buku pada peminjaman ini.
  final int totalBuku;

  factory PeminjamanRingkas.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return PeminjamanRingkas(
      idPeminjaman: r.str('id_peminjaman'),
      namaAnggota: r.str('nama_anggota'),
      namaPetugas: r.str('nama_petugas'),
      tanggalPinjam: r.date('tanggal_pinjam'),
      tanggalJatuhTempo: r.date('tanggal_jatuh_tempo'),
      status: r.str('status_peminjaman'),
      totalBuku: r.integer('total_buku'),
    );
  }

  /// TERLAMBAT tidak disimpan di database: dihitung dari status dan tanggal.
  bool terlambat(DateTime hariIni) =>
      status == 'DIPINJAM' &&
      hariTerlambat(tanggalJatuhTempo, hariIni) > 0;

  String statusTampilan(DateTime hariIni) =>
      terlambat(hariIni) ? 'TERLAMBAT' : status;

  /// Denda sementara sampai [hariIni] (0 bila sudah dikembalikan).
  int dendaBerjalan(DateTime hariIni) => status == 'DIPINJAM'
      ? hitungDenda(
          hariTerlambat: hariTerlambat(tanggalJatuhTempo, hariIni),
          totalEksemplar: totalBuku,
        )
      : 0;
}

/// Satu buku pada DETAIL_PEMINJAMAN.
class ItemDetail {
  const ItemDetail({
    required this.idBuku,
    required this.judul,
    required this.jumlah,
  });

  final String idBuku;
  final String judul;
  final int jumlah;

  factory ItemDetail.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return ItemDetail(
      idBuku: r.str('id_buku'),
      judul: r.str('judul'),
      jumlah: r.integer('jumlah'),
    );
  }
}

/// Satu baris riwayat pengembalian, dengan data peminjaman untuk rincian.
class RiwayatPengembalian {
  const RiwayatPengembalian({
    required this.idPengembalian,
    required this.idPeminjaman,
    required this.namaAnggota,
    required this.tanggalPinjam,
    required this.tanggalJatuhTempo,
    required this.totalBuku,
    required this.tanggalKembali,
    required this.denda,
  });

  final String idPengembalian;
  final String idPeminjaman;
  final String namaAnggota;
  final DateTime tanggalPinjam;
  final DateTime tanggalJatuhTempo;

  /// Total eksemplar pada peminjaman (jumlah seluruh detail).
  final int totalBuku;
  final DateTime tanggalKembali;

  /// Denda yang tersimpan di PENGEMBALIAN saat proses dijalankan.
  final int denda;

  factory RiwayatPengembalian.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return RiwayatPengembalian(
      idPengembalian: r.str('id_pengembalian'),
      idPeminjaman: r.str('id_peminjaman'),
      namaAnggota: r.str('nama_anggota'),
      tanggalPinjam: r.date('tanggal_pinjam'),
      tanggalJatuhTempo: r.date('tanggal_jatuh_tempo'),
      totalBuku: r.integer('total_buku'),
      tanggalKembali: r.date('tanggal_kembali'),
      denda: r.decimal('denda').round(),
    );
  }
}

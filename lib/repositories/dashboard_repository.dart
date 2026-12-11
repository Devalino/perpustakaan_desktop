import '../database/oracle_connection.dart';
import '../utils/row_reader.dart';

/// Angka ringkasan untuk dashboard.
class RingkasanDashboard {
  const RingkasanDashboard({
    required this.judulBuku,
    required this.anggota,
    required this.petugas,
    required this.sedangDipinjam,
    required this.terlambat,
  });

  final int judulBuku;
  final int anggota;
  final int petugas;
  final int sedangDipinjam;
  final int terlambat;
}

class DashboardRepository {
  DashboardRepository(this._db);

  final OracleConnection _db;

  Future<RingkasanDashboard> ringkasan() async {
    final rows = await _db.query(
      'SELECT '
      '(SELECT COUNT(*) FROM buku) AS jml_judul, '
      '(SELECT COUNT(*) FROM anggota) AS jml_anggota, '
      '(SELECT COUNT(*) FROM petugas) AS jml_petugas, '
      "(SELECT COUNT(*) FROM peminjaman WHERE status_peminjaman = 'DIPINJAM') "
      'AS jml_dipinjam, '
      '(SELECT COUNT(*) FROM peminjaman '
      " WHERE status_peminjaman = 'DIPINJAM' "
      ' AND tanggal_jatuh_tempo < TRUNC(SYSDATE)) AS jml_terlambat '
      'FROM DUAL',
    );
    final r = RowReader(rows.first);
    return RingkasanDashboard(
      judulBuku: r.integer('jml_judul'),
      anggota: r.integer('jml_anggota'),
      petugas: r.integer('jml_petugas'),
      sedangDipinjam: r.integer('jml_dipinjam'),
      terlambat: r.integer('jml_terlambat'),
    );
  }
}

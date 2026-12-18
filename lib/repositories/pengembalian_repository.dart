import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../database/oracle_driver.dart';
import '../models/transaksi_models.dart';
import '../utils/denda.dart';
import '../utils/format.dart';
import '../utils/id_format.dart';
import '../utils/row_reader.dart';

/// Hasil pemrosesan satu pengembalian.
class HasilPengembalian {
  const HasilPengembalian({
    required this.idPengembalian,
    required this.hariTerlambat,
    required this.totalEksemplar,
    required this.denda,
  });

  final String idPengembalian;
  final int hariTerlambat;
  final int totalEksemplar;
  final int denda;
}

/// Akses PENGEMBALIAN.
class PengembalianRepository {
  PengembalianRepository(this._db);

  final OracleConnection _db;

  Future<List<RiwayatPengembalian>> riwayat({String keyword = ''}) async {
    final k = '%${keyword.trim().toUpperCase()}%';
    final rows = await _db.query(
      'SELECT g.id_pengembalian, g.id_peminjaman, a.nama_anggota, '
      "TO_CHAR(p.tanggal_pinjam, 'YYYY-MM-DD') AS tanggal_pinjam, "
      "TO_CHAR(p.tanggal_jatuh_tempo, 'YYYY-MM-DD') AS tanggal_jatuh_tempo, "
      '(SELECT NVL(SUM(d.jumlah), 0) FROM detail_peminjaman d '
      ' WHERE d.id_peminjaman = p.id_peminjaman) AS total_buku, '
      "TO_CHAR(g.tanggal_kembali, 'YYYY-MM-DD') AS tanggal_kembali, g.denda "
      'FROM pengembalian g '
      'JOIN peminjaman p ON p.id_peminjaman = g.id_peminjaman '
      'JOIN anggota a ON a.id_anggota = p.id_anggota '
      'WHERE UPPER(g.id_pengembalian) LIKE :k1 '
      'OR UPPER(g.id_peminjaman) LIKE :k2 '
      'OR UPPER(a.nama_anggota) LIKE :k3 '
      'ORDER BY g.tanggal_kembali DESC, g.id_pengembalian DESC',
      {'k1': k, 'k2': k, 'k3': k},
    );
    return rows.map(RiwayatPengembalian.fromMap).toList();
  }

  /// Memproses pengembalian dalam SATU transaksi: mencatat pengembalian,
  /// menghitung denda dari data di database, menambah stok, dan mengubah
  /// status peminjaman menjadi KEMBALI.
  ///
  /// Denda = hari terlambat x total eksemplar x Rp1.000.
  Future<HasilPengembalian> proses({
    required String idPeminjaman,
    required DateTime tanggalKembali,
  }) {
    return _db.transaction((tx) async {
      // FOR UPDATE: mengunci baris agar tidak diproses dua kali bersamaan.
      final rows = await tx.query(
        'SELECT status_peminjaman, '
        "TO_CHAR(tanggal_pinjam, 'YYYY-MM-DD') AS tanggal_pinjam, "
        "TO_CHAR(tanggal_jatuh_tempo, 'YYYY-MM-DD') AS tanggal_jatuh_tempo "
        'FROM peminjaman WHERE id_peminjaman = :id FOR UPDATE',
        {'id': idPeminjaman},
      );
      if (rows.isEmpty) {
        throw DatabaseException('Peminjaman $idPeminjaman tidak ditemukan.');
      }
      final p = RowReader(rows.first);
      if (p.str('status_peminjaman') != 'DIPINJAM') {
        throw DatabaseException(
            'Peminjaman $idPeminjaman sudah dikembalikan.');
      }
      if (tanggalSaja(tanggalKembali).isBefore(p.date('tanggal_pinjam'))) {
        throw DatabaseException(
            'Tanggal kembali tidak boleh sebelum tanggal pinjam.');
      }

      final details = await tx.query(
        'SELECT id_buku, jumlah FROM detail_peminjaman '
        'WHERE id_peminjaman = :id',
        {'id': idPeminjaman},
      );
      final total =
          details.fold<int>(0, (sum, d) => sum + RowReader(d).integer('jumlah'));
      final hari = hariTerlambat(p.date('tanggal_jatuh_tempo'), tanggalKembali);
      final denda = hitungDenda(hariTerlambat: hari, totalEksemplar: total);

      final idPengembalian =
          formatId('PG', await _nextVal(tx, 'seq_pengembalian'));
      await tx.execute(
        'INSERT INTO pengembalian (id_pengembalian, id_peminjaman, '
        'tanggal_kembali, denda) '
        "VALUES (:id, :pjm, TO_DATE(:tk, 'YYYY-MM-DD'), :denda)",
        {
          'id': idPengembalian,
          'pjm': idPeminjaman,
          'tk': tanggalSql(tanggalKembali),
          'denda': denda,
        },
      );

      for (final d in details) {
        final r = RowReader(d);
        final updated = await tx.execute(
          'UPDATE buku SET stok = stok + :j WHERE id_buku = :b',
          {'j': r.integer('jumlah'), 'b': r.str('id_buku')},
        );
        if (updated == 0) {
          throw DatabaseException(
              'Buku ${r.str('id_buku')} tidak ditemukan saat mengembalikan '
              'stok. Pengembalian dibatalkan.');
        }
      }

      await tx.execute(
        "UPDATE peminjaman SET status_peminjaman = 'KEMBALI' "
        'WHERE id_peminjaman = :id',
        {'id': idPeminjaman},
      );

      return HasilPengembalian(
        idPengembalian: idPengembalian,
        hariTerlambat: hari,
        totalEksemplar: total,
        denda: denda,
      );
    });
  }

  Future<int> _nextVal(DbSession tx, String sequence) async {
    final rows = await tx.query('SELECT $sequence.NEXTVAL AS n FROM DUAL');
    return RowReader(rows.first).integer('n');
  }
}

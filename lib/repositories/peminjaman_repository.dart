import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../database/oracle_driver.dart';
import '../models/transaksi_models.dart';
import '../utils/format.dart';
import '../utils/id_format.dart';
import '../utils/row_reader.dart';

/// Satu buku yang dipinjam: buku dan jumlah eksemplarnya.
class ItemPinjam {
  const ItemPinjam({required this.idBuku, required this.jumlah});

  final String idBuku;
  final int jumlah;
}

/// Akses PEMINJAMAN dan DETAIL_PEMINJAMAN.
class PeminjamanRepository {
  PeminjamanRepository(this._db);

  final OracleConnection _db;

  /// Daftar peminjaman. [status] opsional: 'DIPINJAM' atau 'KEMBALI'.
  Future<List<PeminjamanRingkas>> list({
    String keyword = '',
    String? status,
  }) async {
    final k = '%${keyword.trim().toUpperCase()}%';
    final rows = await _db.query(
      'SELECT p.id_peminjaman, a.nama_anggota, t.nama_petugas, '
      "TO_CHAR(p.tanggal_pinjam, 'YYYY-MM-DD') AS tanggal_pinjam, "
      "TO_CHAR(p.tanggal_jatuh_tempo, 'YYYY-MM-DD') AS tanggal_jatuh_tempo, "
      'p.status_peminjaman, '
      '(SELECT NVL(SUM(d.jumlah), 0) FROM detail_peminjaman d '
      ' WHERE d.id_peminjaman = p.id_peminjaman) AS total_buku '
      'FROM peminjaman p '
      'JOIN anggota a ON a.id_anggota = p.id_anggota '
      'JOIN petugas t ON t.id_petugas = p.id_petugas '
      'WHERE (UPPER(p.id_peminjaman) LIKE :k1 OR UPPER(a.nama_anggota) LIKE :k2) '
      '${status == null ? '' : 'AND p.status_peminjaman = :st '}'
      'ORDER BY p.tanggal_pinjam DESC, p.id_peminjaman DESC',
      {'k1': k, 'k2': k, if (status != null) 'st': status},
    );
    return rows.map(PeminjamanRingkas.fromMap).toList();
  }

  Future<List<ItemDetail>> detail(String idPeminjaman) async {
    final rows = await _db.query(
      'SELECT d.id_buku, b.judul, d.jumlah '
      'FROM detail_peminjaman d JOIN buku b ON b.id_buku = d.id_buku '
      'WHERE d.id_peminjaman = :id ORDER BY d.id_detail',
      {'id': idPeminjaman},
    );
    return rows.map(ItemDetail.fromMap).toList();
  }

  /// Membuat peminjaman baru dalam SATU transaksi: peminjaman, detail, dan
  /// pengurangan stok. Bila salah satu gagal (mis. stok kurang), semuanya
  /// dibatalkan. Mengembalikan ID peminjaman (PJ001, ...).
  Future<String> tambah({
    required String idAnggota,
    required String idPetugas,
    required DateTime tanggalPinjam,
    required DateTime tanggalJatuhTempo,
    required List<ItemPinjam> items,
  }) async {
    if (items.isEmpty) {
      throw DatabaseException('Pilih minimal satu buku.');
    }
    if (items.map((e) => e.idBuku).toSet().length != items.length) {
      throw DatabaseException(
          'Satu buku hanya boleh satu baris. Ubah jumlahnya saja.');
    }
    if (items.any((e) => e.jumlah < 1)) {
      throw DatabaseException('Jumlah buku minimal 1.');
    }
    if (tanggalJatuhTempo.isBefore(tanggalPinjam)) {
      throw DatabaseException(
          'Tanggal jatuh tempo tidak boleh sebelum tanggal pinjam.');
    }

    return _db.transaction((tx) async {
      final id = formatId('PJ', await _nextVal(tx, 'seq_peminjaman'));
      await tx.execute(
        'INSERT INTO peminjaman (id_peminjaman, id_anggota, id_petugas, '
        'tanggal_pinjam, tanggal_jatuh_tempo, status_peminjaman) '
        "VALUES (:id, :anggota, :petugas, TO_DATE(:tp, 'YYYY-MM-DD'), "
        "TO_DATE(:tj, 'YYYY-MM-DD'), 'DIPINJAM')",
        {
          'id': id,
          'anggota': idAnggota,
          'petugas': idPetugas,
          'tp': tanggalSql(tanggalPinjam),
          'tj': tanggalSql(tanggalJatuhTempo),
        },
      );

      for (final item in items) {
        // Pengurangan stok atomik: hanya berhasil bila stok masih cukup.
        final updated = await tx.execute(
          'UPDATE buku SET stok = stok - :j1 '
          'WHERE id_buku = :b AND stok >= :j2',
          {'j1': item.jumlah, 'b': item.idBuku, 'j2': item.jumlah},
        );
        if (updated == 0) {
          throw DatabaseException(
              'Stok buku ${item.idBuku} tidak mencukupi atau buku tidak '
              'ditemukan. Peminjaman dibatalkan.');
        }
        final idDetail = formatId('D', await _nextVal(tx, 'seq_detail'));
        await tx.execute(
          'INSERT INTO detail_peminjaman (id_detail, id_peminjaman, id_buku, '
          'jumlah) VALUES (:d, :p, :b, :j)',
          {
            'd': idDetail,
            'p': id,
            'b': item.idBuku,
            'j': item.jumlah,
          },
        );
      }
      return id;
    });
  }

  Future<int> _nextVal(DbSession tx, String sequence) async {
    final rows = await tx.query('SELECT $sequence.NEXTVAL AS n FROM DUAL');
    return RowReader(rows.first).integer('n');
  }
}

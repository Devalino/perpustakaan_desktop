import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../models/buku.dart';
import '../utils/id_format.dart';
import '../utils/row_reader.dart';

/// Akses tabel BUKU.
class BukuRepository {
  BukuRepository(this._db);

  final OracleConnection _db;

  static const _cols = 'id_buku, judul, penulis, penerbit, tahun_terbit, stok';

  Future<List<Buku>> list({String keyword = ''}) async {
    final k = '%${keyword.trim().toUpperCase()}%';
    final rows = await _db.query(
      'SELECT $_cols FROM buku '
      'WHERE UPPER(id_buku) LIKE :k1 OR UPPER(judul) LIKE :k2 '
      'OR UPPER(penulis) LIKE :k3 ORDER BY id_buku',
      {'k1': k, 'k2': k, 'k3': k},
    );
    return rows.map(Buku.fromMap).toList();
  }

  /// Menambah buku dengan ID otomatis (B001, B002, ...). Mengembalikan ID baru.
  /// `idBuku` pada [buku] diabaikan.
  Future<String> tambah(Buku buku) async {
    final rows = await _db.query('SELECT seq_buku.NEXTVAL AS n FROM DUAL');
    final id = formatId('B', RowReader(rows.first).integer('n'));

    // Nilai kosong ditulis sebagai NULL langsung di SQL (bukan bind).
    final penerbit = buku.penerbit == null ? 'NULL' : ':penerbit';
    final tahun = buku.tahunTerbit == null ? 'NULL' : ':tahun';
    await _db.execute(
      'INSERT INTO buku (id_buku, judul, penulis, penerbit, tahun_terbit, stok) '
      'VALUES (:id, :judul, :penulis, $penerbit, $tahun, :stok)',
      {
        'id': id,
        'judul': buku.judul,
        'penulis': buku.penulis,
        if (buku.penerbit != null) 'penerbit': buku.penerbit,
        if (buku.tahunTerbit != null) 'tahun': buku.tahunTerbit,
        'stok': buku.stok,
      },
    );
    return id;
  }

  Future<void> ubah(Buku buku) async {
    final penerbit = buku.penerbit == null ? 'NULL' : ':penerbit';
    final tahun = buku.tahunTerbit == null ? 'NULL' : ':tahun';
    final affected = await _db.execute(
      'UPDATE buku SET judul = :judul, penulis = :penulis, '
      'penerbit = $penerbit, tahun_terbit = $tahun, stok = :stok '
      'WHERE id_buku = :id',
      {
        'judul': buku.judul,
        'penulis': buku.penulis,
        if (buku.penerbit != null) 'penerbit': buku.penerbit,
        if (buku.tahunTerbit != null) 'tahun': buku.tahunTerbit,
        'stok': buku.stok,
        'id': buku.idBuku,
      },
    );
    if (affected == 0) {
      throw DatabaseException(
          'Buku ${buku.idBuku} tidak ditemukan. Mungkin sudah dihapus.');
    }
  }

  Future<void> hapus(String idBuku) async {
    try {
      final affected = await _db.execute(
        'DELETE FROM buku WHERE id_buku = :id',
        {'id': idBuku},
      );
      if (affected == 0) {
        throw DatabaseException('Buku $idBuku tidak ditemukan.');
      }
    } on DatabaseException catch (e) {
      // ORA-02292: masih dirujuk oleh DETAIL_PEMINJAMAN.
      if (e.code == 2292) {
        throw DatabaseException(
          'Buku $idBuku tidak dapat dihapus karena sudah tercatat pada '
          'peminjaman.',
          cause: e,
          code: e.code,
        );
      }
      rethrow;
    }
  }
}

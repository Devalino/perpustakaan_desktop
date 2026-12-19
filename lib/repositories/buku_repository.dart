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

  /// Saran kode berikutnya (B001, B002, ...). Hanya saran di form: yang
  /// menjamin keunikan adalah primary key di database.
  Future<String> saranId() async {
    final rows = await _db.query(
      'SELECT NVL(MAX(TO_NUMBER(SUBSTR(id_buku, 2))), 0) AS n FROM buku '
      "WHERE REGEXP_LIKE(id_buku, '^B[0-9]{3}\$')",
    );
    return formatId('B', RowReader(rows.first).integer('n') + 1);
  }

  /// Menambah buku dengan kode yang diisi pengguna. Kode yang sudah dipakai
  /// ditolak database (ORA-00001) dan diterjemahkan menjadi pesan ramah.
  Future<void> tambah(Buku buku) async {
    final penerbit = buku.penerbit == null ? 'NULL' : ':penerbit';
    final tahun = buku.tahunTerbit == null ? 'NULL' : ':tahun';
    try {
      await _db.execute(
        'INSERT INTO buku (id_buku, judul, penulis, penerbit, tahun_terbit, stok) '
        'VALUES (:id, :judul, :penulis, $penerbit, $tahun, :stok)',
        {
          'id': buku.idBuku,
          'judul': buku.judul,
          'penulis': buku.penulis,
          if (buku.penerbit != null) 'penerbit': buku.penerbit,
          if (buku.tahunTerbit != null) 'tahun': buku.tahunTerbit,
          'stok': buku.stok,
        },
      );
    } on DatabaseException catch (e) {
      if (e.code == 1) {
        throw DatabaseException(
          'Kode ${buku.idBuku} sudah dipakai buku lain. Silakan gunakan kode lain.',
          cause: e,
          code: 1,
        );
      }
      rethrow;
    }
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

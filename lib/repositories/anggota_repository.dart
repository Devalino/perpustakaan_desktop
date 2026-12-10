import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../models/anggota.dart';
import '../utils/id_format.dart';
import '../utils/row_reader.dart';

/// Akses tabel ANGGOTA.
class AnggotaRepository {
  AnggotaRepository(this._db);

  final OracleConnection _db;

  static const _cols = 'id_anggota, nama_anggota, alamat, no_telp';

  Future<List<Anggota>> list({String keyword = ''}) async {
    final k = '%${keyword.trim().toUpperCase()}%';
    final rows = await _db.query(
      'SELECT $_cols FROM anggota '
      'WHERE UPPER(id_anggota) LIKE :k1 OR UPPER(nama_anggota) LIKE :k2 '
      'OR UPPER(no_telp) LIKE :k3 ORDER BY id_anggota',
      {'k1': k, 'k2': k, 'k3': k},
    );
    return rows.map(Anggota.fromMap).toList();
  }

  /// Menambah anggota dengan ID otomatis (A001, A002, ...). Mengembalikan ID.
  Future<String> tambah(Anggota a) async {
    final rows = await _db.query('SELECT seq_anggota.NEXTVAL AS n FROM DUAL');
    final id = formatId('A', RowReader(rows.first).integer('n'));
    await _db.execute(
      'INSERT INTO anggota (id_anggota, nama_anggota, alamat, no_telp) '
      'VALUES (:id, :nama, :alamat, :telp)',
      {
        'id': id,
        'nama': a.namaAnggota,
        'alamat': a.alamat,
        'telp': a.noTelp,
      },
    );
    return id;
  }

  Future<void> ubah(Anggota a) async {
    final affected = await _db.execute(
      'UPDATE anggota SET nama_anggota = :nama, alamat = :alamat, '
      'no_telp = :telp WHERE id_anggota = :id',
      {
        'nama': a.namaAnggota,
        'alamat': a.alamat,
        'telp': a.noTelp,
        'id': a.idAnggota,
      },
    );
    if (affected == 0) {
      throw DatabaseException(
          'Anggota ${a.idAnggota} tidak ditemukan. Mungkin sudah dihapus.');
    }
  }

  Future<void> hapus(String idAnggota) async {
    try {
      final affected = await _db.execute(
        'DELETE FROM anggota WHERE id_anggota = :id',
        {'id': idAnggota},
      );
      if (affected == 0) {
        throw DatabaseException('Anggota $idAnggota tidak ditemukan.');
      }
    } on DatabaseException catch (e) {
      // ORA-02292: masih dirujuk oleh PEMINJAMAN.
      if (e.code == 2292) {
        throw DatabaseException(
          'Anggota $idAnggota tidak dapat dihapus karena sudah tercatat pada '
          'peminjaman.',
          cause: e,
          code: e.code,
        );
      }
      rethrow;
    }
  }
}

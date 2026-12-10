import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../models/petugas.dart';
import '../utils/id_format.dart';
import '../utils/row_reader.dart';

/// Akses tabel PETUGAS.
class PetugasRepository {
  PetugasRepository(this._db);

  final OracleConnection _db;

  static const _cols = 'id_petugas, nama_petugas, jabatan';

  Future<List<Petugas>> list({String keyword = ''}) async {
    final k = '%${keyword.trim().toUpperCase()}%';
    final rows = await _db.query(
      'SELECT $_cols FROM petugas '
      'WHERE UPPER(id_petugas) LIKE :k1 OR UPPER(nama_petugas) LIKE :k2 '
      'OR UPPER(jabatan) LIKE :k3 ORDER BY id_petugas',
      {'k1': k, 'k2': k, 'k3': k},
    );
    return rows.map(Petugas.fromMap).toList();
  }

  /// Menambah petugas dengan ID otomatis (P001, P002, ...). Mengembalikan ID.
  Future<String> tambah(Petugas p) async {
    final rows = await _db.query('SELECT seq_petugas.NEXTVAL AS n FROM DUAL');
    final id = formatId('P', RowReader(rows.first).integer('n'));
    final jabatan = p.jabatan == null ? 'NULL' : ':jabatan';
    await _db.execute(
      'INSERT INTO petugas (id_petugas, nama_petugas, jabatan) '
      'VALUES (:id, :nama, $jabatan)',
      {
        'id': id,
        'nama': p.namaPetugas,
        if (p.jabatan != null) 'jabatan': p.jabatan,
      },
    );
    return id;
  }

  Future<void> ubah(Petugas p) async {
    final jabatan = p.jabatan == null ? 'NULL' : ':jabatan';
    final affected = await _db.execute(
      'UPDATE petugas SET nama_petugas = :nama, jabatan = $jabatan '
      'WHERE id_petugas = :id',
      {
        'nama': p.namaPetugas,
        if (p.jabatan != null) 'jabatan': p.jabatan,
        'id': p.idPetugas,
      },
    );
    if (affected == 0) {
      throw DatabaseException(
          'Petugas ${p.idPetugas} tidak ditemukan. Mungkin sudah dihapus.');
    }
  }

  Future<void> hapus(String idPetugas) async {
    try {
      final affected = await _db.execute(
        'DELETE FROM petugas WHERE id_petugas = :id',
        {'id': idPetugas},
      );
      if (affected == 0) {
        throw DatabaseException('Petugas $idPetugas tidak ditemukan.');
      }
    } on DatabaseException catch (e) {
      // ORA-02292: masih dirujuk oleh PEMINJAMAN.
      if (e.code == 2292) {
        throw DatabaseException(
          'Petugas $idPetugas tidak dapat dihapus karena sudah tercatat pada '
          'peminjaman.',
          cause: e,
          code: e.code,
        );
      }
      rethrow;
    }
  }
}

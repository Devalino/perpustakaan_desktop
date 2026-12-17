import '../config/database_config.dart';
import 'database_exception.dart';
import 'oracle_driver.dart';
import 'oracle_driver_adapter.dart';

/// Service koneksi Oracle: membuka, menjalankan query, dan menutup koneksi.
/// Kredensial dibaca dari [DatabaseConfig] (`--dart-define`).
class OracleConnection {
  OracleConnection({
    OracleDriver? driver,
    String? dsn,
    String? username,
    String? password,
  })  : _driver = driver ?? OracleDbDriver(),
        _dsn = dsn ?? DatabaseConfig.dsn,
        _username = username ?? DatabaseConfig.username,
        _password = password ?? DatabaseConfig.password;

  final OracleDriver _driver;
  final String _dsn;
  final String _username;
  final String _password;
  bool _isOpen = false;

  bool get isOpen => _isOpen;

  Future<void> open() async {
    if (_isOpen) return;

    final missing = DatabaseConfig.findMissing(
      dsn: _dsn,
      username: _username,
      password: _password,
    );
    if (missing.isNotEmpty) {
      throw DatabaseException(DatabaseConfig.missingMessage(missing));
    }

    try {
      await _driver.connect(
        dsn: _dsn,
        username: _username,
        password: _password,
      );
      _isOpen = true;
    } on DatabaseException {
      rethrow;
    } catch (e) {
      throw DatabaseException(
        'Gagal terhubung ke Oracle ($_dsn sebagai $_username). '
        'Periksa apakah database aktif, DSN benar, serta user dan '
        'password valid. Detail: $e',
        cause: e,
      );
    }
  }

  Future<List<Map<String, Object?>>> query(
    String sql, [
    Map<String, Object?> binds = const {},
  ]) async {
    await open();
    try {
      return await _driver.query(sql, binds);
    } on DatabaseException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Query gagal dijalankan. Detail: $e', cause: e);
    }
  }

  /// INSERT/UPDATE/DELETE dengan COMMIT otomatis. Mengembalikan jumlah baris.
  Future<int> execute(
    String sql, [
    Map<String, Object?> binds = const {},
  ]) async {
    await open();
    try {
      return await _driver.execute(sql, binds);
    } on DatabaseException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Perintah gagal dijalankan. Detail: $e',
          cause: e);
    }
  }

  /// Menjalankan beberapa perintah sebagai satu transaksi (semua berhasil
  /// atau semuanya dibatalkan).
  Future<T> transaction<T>(Future<T> Function(DbSession tx) action) async {
    await open();
    try {
      return await _driver.transaction(action);
    } on DatabaseException {
      rethrow;
    } catch (e) {
      throw DatabaseException(
          'Transaksi gagal dan dibatalkan. Detail: $e',
          cause: e);
    }
  }

  /// Nomor baru dari NOMOR_DOK lewat fn_nomor_baru, mis. 'B' -> 'B007'.
  Future<String> nomorBaru(String jenis) async {
    await open();
    try {
      final hasil = await _driver.executeOutString(
        'BEGIN :hasil := fn_nomor_baru(:jenis); END;',
        {'jenis': jenis},
        'hasil',
      );
      if (hasil == null || hasil.isEmpty) {
        throw DatabaseException('Nomor $jenis tidak diperoleh dari database.');
      }
      return hasil;
    } on DatabaseException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Gagal mengambil nomor. Detail: $e', cause: e);
    }
  }

  /// Uji koneksi sederhana.
  Future<void> ping() async {
    await query('SELECT 1 AS ok FROM DUAL');
  }

  Future<void> close() async {
    if (!_isOpen) return;
    try {
      await _driver.close();
    } catch (e) {
      throw DatabaseException('Gagal menutup koneksi. Detail: $e', cause: e);
    } finally {
      _isOpen = false;
    }
  }
}

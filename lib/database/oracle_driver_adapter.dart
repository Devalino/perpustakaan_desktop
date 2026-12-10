import 'package:oracledb/oracledb.dart' as ora;

import 'database_exception.dart';
import 'oracle_driver.dart';

/// Implementasi [OracleDriver] memakai package `oracledb` (driver Dart murni,
/// tanpa Oracle Instant Client). Hanya file ini yang memanggil API package.
class OracleDbDriver implements OracleDriver {
  ora.OracleConnection? _conn;

  ora.OracleConnection _requireConn() {
    final conn = _conn;
    if (conn == null) throw DatabaseException('Koneksi belum dibuka.');
    return conn;
  }

  @override
  Future<void> connect({
    required String dsn,
    required String username,
    required String password,
  }) async {
    try {
      _conn = await ora.OracleConnection.connect(
        dsn,
        user: username,
        password: password,
      );
    } on ora.OracleException catch (e) {
      throw DatabaseException(_pesan(e), cause: e, code: e.errorCode);
    }
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String sql, [
    Map<String, Object?> binds = const {},
  ]) async {
    final conn = _requireConn();
    try {
      final result = await conn.execute(sql, binds.isEmpty ? null : binds);
      return result.rows
          .map((row) => Map<String, Object?>.from(row.toMap()))
          .toList();
    } on ora.OracleException catch (e) {
      throw DatabaseException(_pesan(e), cause: e, code: e.errorCode);
    }
  }

  @override
  Future<int> execute(
    String sql, [
    Map<String, Object?> binds = const {},
  ]) async {
    final conn = _requireConn();
    try {
      final result = await conn.execute(sql, binds.isEmpty ? null : binds);
      await conn.commit();
      return result.rowsAffected ?? 0;
    } on ora.OracleException catch (e) {
      try {
        await conn.rollback();
      } catch (_) {
        // Abaikan: error asli lebih penting untuk dilaporkan.
      }
      throw DatabaseException(_pesan(e), cause: e, code: e.errorCode);
    }
  }

  @override
  Future<void> close() async {
    final conn = _conn;
    _conn = null;
    await conn?.close();
  }

  String _pesan(ora.OracleException e) {
    final hint = switch (e.errorCode) {
      1017 => ' Username atau password salah.',
      12541 => ' Listener Oracle tidak aktif atau host/port salah.',
      12514 => ' Service name pada DSN tidak dikenal (cek FREEPDB1).',
      _ => '',
    };
    return '${e.code}: ${e.message}.$hint';
  }
}

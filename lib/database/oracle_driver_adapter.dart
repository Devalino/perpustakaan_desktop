import 'package:oracledb/oracledb.dart' as ora;

import 'database_exception.dart';
import 'oracle_driver.dart';

String _pesan(ora.OracleException e) {
  final hint = switch (e.errorCode) {
    1017 => ' Username atau password salah.',
    12541 => ' Listener Oracle tidak aktif atau host/port salah.',
    12514 => ' Service name pada DSN tidak dikenal (cek FREEPDB1).',
    12150 => ' Listener Oracle tidak aktif, periksa lagi',
    _ => '',
  };
  return '${e.code}: ${e.message}.$hint';
}

DatabaseException _wrap(ora.OracleException e) =>
    DatabaseException(_pesan(e), cause: e, code: e.errorCode);

Future<List<Map<String, Object?>>> _runQuery(
  ora.OracleConnection conn,
  String sql,
  Map<String, Object?> binds,
) async {
  try {
    final result = await conn.execute(sql, binds.isEmpty ? null : binds);
    return result.rows
        .map((row) => Map<String, Object?>.from(row.toMap()))
        .toList();
  } on ora.OracleException catch (e) {
    throw _wrap(e);
  }
}

Future<int> _runExecute(
  ora.OracleConnection conn,
  String sql,
  Map<String, Object?> binds,
) async {
  try {
    final result = await conn.execute(sql, binds.isEmpty ? null : binds);
    return result.rowsAffected ?? 0;
  } on ora.OracleException catch (e) {
    throw _wrap(e);
  }
}

class _OracleSession implements DbSession {
  _OracleSession(this._conn);

  final ora.OracleConnection _conn;

  @override
  Future<List<Map<String, Object?>>> query(
    String sql, [
    Map<String, Object?> binds = const {},
  ]) =>
      _runQuery(_conn, sql, binds);

  @override
  Future<int> execute(
    String sql, [
    Map<String, Object?> binds = const {},
  ]) =>
      _runExecute(_conn, sql, binds);

  @override
  Future<String?> executeOutString(
    String sql,
    Map<String, Object?> binds,
    String outName,
  ) async {
    try {
      final result = await _conn.execute(sql, {
        ...binds,
        outName: ora.OracleBind.out(type: ora.OracleDbType.varchar, maxSize: 20),
      });
      return result.outBinds[outName]?.toString();
    } on ora.OracleException catch (e) {
      throw _wrap(e);
    }
  }
}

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
      throw _wrap(e);
    }
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String sql, [
    Map<String, Object?> binds = const {},
  ]) =>
      _runQuery(_requireConn(), sql, binds);

  @override
  Future<int> execute(
    String sql, [
    Map<String, Object?> binds = const {},
  ]) async {
    final conn = _requireConn();
    try {
      final affected = await _runExecute(conn, sql, binds);
      await conn.commit();
      return affected;
    } catch (e) {
      await _tryRollback(conn);
      if (e is ora.OracleException) throw _wrap(e);
      rethrow;
    }
  }

  @override
  Future<T> transaction<T>(Future<T> Function(DbSession tx) action) async {
    final conn = _requireConn();
    try {
      final result = await action(_OracleSession(conn));
      await conn.commit();
      return result;
    } catch (e) {
      await _tryRollback(conn);
      if (e is ora.OracleException) throw _wrap(e);
      rethrow;
    }
  }

  Future<void> _tryRollback(ora.OracleConnection conn) async {
    try {
      await conn.rollback();
    } catch (_) {
      // Abaikan: error asli lebih penting untuk dilaporkan.
    }
  }

  @override
  Future<String?> executeOutString(
    String sql,
    Map<String, Object?> binds,
    String outName,
  ) async {
    final conn = _requireConn();
    try {
      final result = await conn.execute(sql, {
        ...binds,
        outName: ora.OracleBind.out(type: ora.OracleDbType.varchar, maxSize: 20),
      });
      await conn.commit();
      return result.outBinds[outName]?.toString();
    } catch (e) {
      await _tryRollback(conn);
      if (e is ora.OracleException) throw _wrap(e);
      rethrow;
    }
  }

  @override
  Future<void> close() async {
    final conn = _conn;
    _conn = null;
    await conn?.close();
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_desktop/config/database_config.dart';
import 'package:perpustakaan_desktop/database/database_exception.dart';
import 'package:perpustakaan_desktop/database/oracle_connection.dart';
import 'package:perpustakaan_desktop/database/oracle_driver.dart';

class FakeDriver implements OracleDriver {
  String? dsn, user, pass;
  bool closed = false;
  bool failConnect = false;

  @override
  Future<void> connect({
    required String dsn,
    required String username,
    required String password,
  }) async {
    if (failConnect) throw StateError('ORA-12541: no listener');
    this.dsn = dsn;
    user = username;
    pass = password;
  }

  @override
  Future<List<Map<String, Object?>>> query(String sql,
          [Map<String, Object?> binds = const {}]) async =>
      [
        {'OK': 1}
      ];

  @override
  Future<int> execute(String sql,
          [Map<String, Object?> binds = const {}]) async =>
      1;

  @override
  Future<T> transaction<T>(Future<T> Function(DbSession tx) action) =>
      action(_FakeSession());

  @override
  Future<String?> executeOutString(
    String sql,
    Map<String, Object?> binds,
    String outName,
  ) async =>
      'B001';

  @override
  Future<void> close() async => closed = true;
}

void main() {
  test('findMissing melaporkan variabel yang kosong', () {
    expect(
      DatabaseConfig.findMissing(dsn: '', username: 'u', password: ''),
      ['DB_DSN', 'DB_PASS'],
    );
  });

  test('open meneruskan konfigurasi ke driver', () async {
    final d = FakeDriver();
    final c = OracleConnection(
        driver: d, dsn: 'host:1521/X', username: 'usr', password: 'pw');
    await c.open();
    expect([d.dsn, d.user, d.pass], ['host:1521/X', 'usr', 'pw']);
    expect(c.isOpen, isTrue);
    await c.close();
    expect(d.closed, isTrue);
    expect(c.isOpen, isFalse);
  });

  test('konfigurasi kosong menghasilkan pesan jelas', () {
    final c = OracleConnection(
        driver: FakeDriver(), dsn: '', username: '', password: '');
    expect(
      c.open(),
      throwsA(isA<DatabaseException>()
          .having((e) => e.message, 'message', contains('DB_DSN'))),
    );
  });

  test('error driver dibungkus DatabaseException', () {
    final c = OracleConnection(
        driver: FakeDriver()..failConnect = true,
        dsn: 'a',
        username: 'b',
        password: 'c');
    expect(c.ping(), throwsA(isA<DatabaseException>()));
  });
}

class _FakeSession implements DbSession {
  @override
  Future<List<Map<String, Object?>>> query(String sql,
          [Map<String, Object?> binds = const {}]) async =>
      [];

  @override
  Future<int> execute(String sql,
          [Map<String, Object?> binds = const {}]) async =>
      1;

  @override
  Future<String?> executeOutString(
    String sql,
    Map<String, Object?> binds,
    String outName,
  ) async =>
      'B001';
}

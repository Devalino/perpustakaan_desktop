import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_desktop/database/oracle_connection.dart';
import 'package:perpustakaan_desktop/database/oracle_driver.dart';
import 'package:perpustakaan_desktop/main.dart';
import 'package:perpustakaan_desktop/screens/app_shell.dart';

/// Driver palsu: tidak memakai Oracle sungguhan.
class _FakeDriver implements OracleDriver {
  @override
  Future<void> connect({
    required String dsn,
    required String username,
    required String password,
  }) async {}

  @override
  Future<List<Map<String, Object?>>> query(String sql,
          [Map<String, Object?> binds = const {}]) async =>
      sql.contains('jml_judul')
          ? [
              {
                'JML_JUDUL': 3,
                'JML_ANGGOTA': 2,
                'JML_PETUGAS': 1,
                'JML_DIPINJAM': 1,
                'JML_TERLAMBAT': 0,
              }
            ]
          : [];

  @override
  Future<int> execute(String sql,
          [Map<String, Object?> binds = const {}]) async =>
      1;

  @override
  Future<T> transaction<T>(Future<T> Function(DbSession tx) action) =>
      throw UnimplementedError();

  @override
  Future<String?> executeOutString(
    String sql,
    Map<String, Object?> binds,
    String outName,
  ) async =>
      'B001';

  @override
  Future<void> close() async {}
}

void main() {
  testWidgets('tanpa --dart-define tampil pesan konfigurasi', (tester) async {
    await tester.pumpWidget(const PerpustakaanApp());
    expect(find.text('Konfigurasi database belum lengkap'), findsOneWidget);
  });

  testWidgets('dashboard menampilkan angka dan sidebar berpindah halaman',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: AppShell(
        connection: OracleConnection(
          driver: _FakeDriver(),
          dsn: 'x',
          username: 'y',
          password: 'z',
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Judul buku'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Terhubung ke Oracle.'), findsOneWidget);

    await tester.tap(find.text('Data Buku'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada data buku.'), findsOneWidget);
  });
}

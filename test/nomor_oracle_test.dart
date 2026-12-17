import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_desktop/config/database_config.dart';
import 'package:perpustakaan_desktop/database/oracle_connection.dart';

/// Uji manual OUT bind ke fn_nomor_baru. Butuh Oracle sungguhan:
/// flutter test test/nomor_oracle_test.dart --dart-define=... (ketiga DB_*)
/// Catatan: setiap jalan menaikkan penghitung B satu kali (menyisakan celah).
void main() {
  test('fn_nomor_baru mengembalikan nomor dari Oracle', () async {
    final c = OracleConnection();
    try {
      final n = await c.nomorBaru('B');
      expect(n, matches(RegExp(r'^B[0-9]{3,}$')));
      // ignore: avoid_print
      print('Nomor dari Oracle: $n');
    } finally {
      await c.close();
    }
  },
      skip: DatabaseConfig.isComplete
          ? false
          : 'Lewati: jalankan dengan --dart-define DB_DSN, DB_USER, DB_PASS');
}

/// Batas antara aplikasi dan package `oracledb`.
///
/// Seluruh pemanggilan API `oracledb` hanya boleh ada di implementasi
/// interface ini, sehingga bagian lain aplikasi tidak bergantung pada
/// detail package.
abstract class OracleDriver {
  Future<void> connect({
    required String dsn,
    required String username,
    required String password,
  });

  /// Menjalankan SELECT dan mengembalikan baris sebagai Map kolom -> nilai.
  Future<List<Map<String, Object?>>> query(
    String sql, [
    Map<String, Object?> binds = const {},
  ]);

  /// Menjalankan INSERT/UPDATE/DELETE lalu COMMIT. Bila gagal, ROLLBACK.
  /// Mengembalikan jumlah baris yang terpengaruh.
  Future<int> execute(
    String sql, [
    Map<String, Object?> binds = const {},
  ]);

  Future<void> close();
}

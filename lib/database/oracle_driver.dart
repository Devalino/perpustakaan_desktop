/// Sesi di dalam satu transaksi: perintah tidak di-commit satu per satu.
abstract class DbSession {
  Future<List<Map<String, Object?>>> query(
    String sql, [
    Map<String, Object?> binds = const {},
  ]);

  /// Mengembalikan jumlah baris yang terpengaruh (tanpa commit).
  Future<int> execute(
    String sql, [
    Map<String, Object?> binds = const {},
  ]);

  /// Blok PL/SQL dengan satu OUT VARCHAR2 [outName] (tanpa commit).
  Future<String?> executeOutString(
    String sql,
    Map<String, Object?> binds,
    String outName,
  );
}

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

  /// Menjalankan [action] sebagai satu transaksi: COMMIT bila selesai tanpa
  /// error, ROLLBACK bila ada error apa pun (error diteruskan ke pemanggil).
  Future<T> transaction<T>(Future<T> Function(DbSession tx) action);

  /// Menjalankan blok PL/SQL dengan satu parameter OUT (VARCHAR2) bernama
  /// [outName] dan mengembalikan nilainya. COMMIT dilakukan setelahnya.
  Future<String?> executeOutString(
    String sql,
    Map<String, Object?> binds,
    String outName,
  );

  Future<void> close();
}

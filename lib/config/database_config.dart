/// Konfigurasi database dibaca dari `--dart-define` saat build/run.
///
/// Contoh:
/// flutter run -d windows `
///   --dart-define=DB_DSN=localhost:1521/FREEPDB1 `
///   --dart-define=DB_USER=perpustakaan `
///   --dart-define=DB_PASS=PASSWORD_DATABASE
class DatabaseConfig {
  const DatabaseConfig._();

  static const String dsn = String.fromEnvironment('DB_DSN');
  static const String username = String.fromEnvironment('DB_USER');
  static const String password = String.fromEnvironment('DB_PASS');

  /// Nama variabel yang belum diisi, mengacu pada nilai bawaan [dsn],
  /// [username], dan [password].
  static List<String> get missingKeys => findMissing(
        dsn: dsn,
        username: username,
        password: password,
      );

  static bool get isComplete => missingKeys.isEmpty;

  static List<String> findMissing({
    required String dsn,
    required String username,
    required String password,
  }) =>
      [
        if (dsn.trim().isEmpty) 'DB_DSN',
        if (username.trim().isEmpty) 'DB_USER',
        if (password.isEmpty) 'DB_PASS',
      ];

  static String missingMessage(List<String> keys) =>
      'Konfigurasi database belum lengkap. Variabel yang belum diisi: '
      '${keys.join(', ')}. Jalankan aplikasi dengan --dart-define, '
      'lihat README.md.';
}

/// Error koneksi/query database dengan pesan yang mudah dipahami.
/// [code] berisi nomor ORA-xxxxx bila error berasal dari Oracle.
class DatabaseException implements Exception {
  DatabaseException(this.message, {this.cause, this.code});

  final String message;
  final Object? cause;
  final int? code;

  @override
  String toString() => message;
}

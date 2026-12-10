/// Membaca satu baris hasil query. Nama kolom tidak peka huruf besar/kecil
/// karena Oracle mengembalikan nama kolom dalam huruf kapital.
class RowReader {
  RowReader(Map<String, Object?> raw)
      : _m = {for (final e in raw.entries) e.key.toLowerCase(): e.value};

  final Map<String, Object?> _m;

  String str(String key) => _m[key]!.toString();
  String? strOrNull(String key) => _m[key]?.toString();

  int integer(String key) => (_m[key]! as num).toInt();
  int? integerOrNull(String key) => (_m[key] as num?)?.toInt();

  double decimal(String key) => (_m[key]! as num).toDouble();

  DateTime date(String key) {
    final v = _m[key]!;
    return v is DateTime ? v : DateTime.parse(v.toString());
  }
}

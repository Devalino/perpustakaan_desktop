import '../utils/row_reader.dart';

/// Tabel PETUGAS.
class Petugas {
  const Petugas({
    required this.idPetugas,
    required this.namaPetugas,
    this.jabatan,
  });

  final String idPetugas; // VARCHAR2(10), PK
  final String namaPetugas; // VARCHAR2(100)
  final String? jabatan; // VARCHAR2(100), nullable

  factory Petugas.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return Petugas(
      idPetugas: r.str('id_petugas'),
      namaPetugas: r.str('nama_petugas'),
      jabatan: r.strOrNull('jabatan'),
    );
  }

  Map<String, Object?> toMap() => {
        'id_petugas': idPetugas,
        'nama_petugas': namaPetugas,
        'jabatan': jabatan,
      };
}

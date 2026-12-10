import '../utils/row_reader.dart';

/// Tabel ANGGOTA.
class Anggota {
  const Anggota({
    required this.idAnggota,
    required this.namaAnggota,
    required this.alamat,
    required this.noTelp,
  });

  final String idAnggota; // VARCHAR2(10), PK
  final String namaAnggota; // VARCHAR2(100)
  final String alamat; // VARCHAR2(100)
  final String noTelp; // VARCHAR2(20)

  factory Anggota.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return Anggota(
      idAnggota: r.str('id_anggota'),
      namaAnggota: r.str('nama_anggota'),
      alamat: r.str('alamat'),
      noTelp: r.str('no_telp'),
    );
  }

  Map<String, Object?> toMap() => {
        'id_anggota': idAnggota,
        'nama_anggota': namaAnggota,
        'alamat': alamat,
        'no_telp': noTelp,
      };
}

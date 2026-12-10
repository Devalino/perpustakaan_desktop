import '../utils/row_reader.dart';

/// Tabel BUKU.
class Buku {
  const Buku({
    required this.idBuku,
    required this.judul,
    required this.penulis,
    this.penerbit,
    this.tahunTerbit,
    required this.stok,
  });

  final String idBuku; // VARCHAR2(10), PK
  final String judul; // VARCHAR2(100)
  final String penulis; // VARCHAR2(100)
  final String? penerbit; // VARCHAR2(100), nullable
  final int? tahunTerbit; // NUMBER(4), nullable
  final int stok; // NUMBER(10)

  factory Buku.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return Buku(
      idBuku: r.str('id_buku'),
      judul: r.str('judul'),
      penulis: r.str('penulis'),
      penerbit: r.strOrNull('penerbit'),
      tahunTerbit: r.integerOrNull('tahun_terbit'),
      stok: r.integer('stok'),
    );
  }

  Map<String, Object?> toMap() => {
        'id_buku': idBuku,
        'judul': judul,
        'penulis': penulis,
        'penerbit': penerbit,
        'tahun_terbit': tahunTerbit,
        'stok': stok,
      };
}

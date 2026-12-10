import '../utils/row_reader.dart';

/// Tabel DETAIL_PEMINJAMAN.
class DetailPeminjaman {
  const DetailPeminjaman({
    required this.idDetail,
    required this.idPeminjaman,
    required this.idBuku,
    required this.jumlah,
  });

  final String idDetail; // VARCHAR2(10), PK
  final String idPeminjaman; // VARCHAR2(10), FK -> PEMINJAMAN
  final String idBuku; // VARCHAR2(10), FK -> BUKU
  final int jumlah; // NUMBER(10)

  factory DetailPeminjaman.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return DetailPeminjaman(
      idDetail: r.str('id_detail'),
      idPeminjaman: r.str('id_peminjaman'),
      idBuku: r.str('id_buku'),
      jumlah: r.integer('jumlah'),
    );
  }

  Map<String, Object?> toMap() => {
        'id_detail': idDetail,
        'id_peminjaman': idPeminjaman,
        'id_buku': idBuku,
        'jumlah': jumlah,
      };
}

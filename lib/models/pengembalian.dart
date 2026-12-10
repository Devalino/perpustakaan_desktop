import '../utils/row_reader.dart';

/// Tabel PENGEMBALIAN. `id_peminjaman` unik (relasi 1:0..1 dengan PEMINJAMAN).
class Pengembalian {
  const Pengembalian({
    required this.idPengembalian,
    required this.idPeminjaman,
    required this.tanggalKembali,
    required this.denda,
  });

  final String idPengembalian; // VARCHAR2(10), PK
  final String idPeminjaman; // VARCHAR2(10), FK + UNIQUE -> PEMINJAMAN
  final DateTime tanggalKembali; // DATE
  final double denda; // NUMBER(10,2)

  factory Pengembalian.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return Pengembalian(
      idPengembalian: r.str('id_pengembalian'),
      idPeminjaman: r.str('id_peminjaman'),
      tanggalKembali: r.date('tanggal_kembali'),
      denda: r.decimal('denda'),
    );
  }

  Map<String, Object?> toMap() => {
        'id_pengembalian': idPengembalian,
        'id_peminjaman': idPeminjaman,
        'tanggal_kembali': tanggalKembali,
        'denda': denda,
      };
}

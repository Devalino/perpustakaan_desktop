import '../utils/row_reader.dart';

/// Tabel PEMINJAMAN.
class Peminjaman {
  const Peminjaman({
    required this.idPeminjaman,
    required this.idAnggota,
    required this.idPetugas,
    required this.tanggalPinjam,
    required this.tanggalJatuhTempo,
    required this.statusPeminjaman,
  });

  final String idPeminjaman; // VARCHAR2(10), PK
  final String idAnggota; // VARCHAR2(10), FK -> ANGGOTA
  final String idPetugas; // VARCHAR2(10), FK -> PETUGAS
  final DateTime tanggalPinjam; // DATE
  final DateTime tanggalJatuhTempo; // DATE
  final String statusPeminjaman; // VARCHAR2(10)

  factory Peminjaman.fromMap(Map<String, Object?> map) {
    final r = RowReader(map);
    return Peminjaman(
      idPeminjaman: r.str('id_peminjaman'),
      idAnggota: r.str('id_anggota'),
      idPetugas: r.str('id_petugas'),
      tanggalPinjam: r.date('tanggal_pinjam'),
      tanggalJatuhTempo: r.date('tanggal_jatuh_tempo'),
      statusPeminjaman: r.str('status_peminjaman'),
    );
  }

  Map<String, Object?> toMap() => {
        'id_peminjaman': idPeminjaman,
        'id_anggota': idAnggota,
        'id_petugas': idPetugas,
        'tanggal_pinjam': tanggalPinjam,
        'tanggal_jatuh_tempo': tanggalJatuhTempo,
        'status_peminjaman': statusPeminjaman,
      };
}

import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

import '../database/oracle_connection.dart';
import '../repositories/anggota_repository.dart';
import '../repositories/buku_repository.dart';
import '../repositories/peminjaman_repository.dart';
import '../repositories/pengembalian_repository.dart';
import '../utils/denda.dart';
import '../utils/format.dart';
import 'laporan_pdf.dart';

enum JenisLaporan {
  buku('Data Buku', false),
  anggota('Data Anggota', false),
  peminjaman('Peminjaman', true),
  pengembalian('Pengembalian dan Denda', true);

  const JenisLaporan(this.label, this.pakaiPeriode);

  final String label;

  /// Apakah laporan ini bisa difilter berdasarkan periode tanggal.
  final bool pakaiPeriode;
}

/// Mengambil data dari database lalu menyusunnya menjadi PDF.
class LaporanService {
  LaporanService(this._db);

  final OracleConnection _db;

  Future<Uint8List> buat(
    JenisLaporan jenis, {
    DateTime? dari,
    DateTime? sampai,
  }) {
    return switch (jenis) {
      JenisLaporan.buku => _buku(),
      JenisLaporan.anggota => _anggota(),
      JenisLaporan.peminjaman => _peminjaman(dari, sampai),
      JenisLaporan.pengembalian => _pengembalian(dari, sampai),
    };
  }

  bool _dalam(DateTime tanggal, DateTime? dari, DateTime? sampai) {
    final t = tanggalSaja(tanggal);
    if (dari != null && t.isBefore(tanggalSaja(dari))) return false;
    if (sampai != null && t.isAfter(tanggalSaja(sampai))) return false;
    return true;
  }

  String _periode(DateTime? dari, DateTime? sampai) {
    if (dari == null && sampai == null) return 'Periode: semua tanggal';
    if (dari != null && sampai != null) {
      return 'Periode: ${tanggalTampil(dari)} - ${tanggalTampil(sampai)}';
    }
    if (dari != null) return 'Periode: mulai ${tanggalTampil(dari)}';
    return 'Periode: sampai ${tanggalTampil(sampai!)}';
  }

  Future<Uint8List> _buku() async {
    final data = await BukuRepository(_db).list();
    final totalStok = data.fold<int>(0, (s, b) => s + b.stok);
    return buatLaporanPdf(
      judul: 'Laporan Data Buku',
      kolom: const ['ID', 'Judul', 'Penulis', 'Penerbit', 'Tahun', 'Stok'],
      baris: [
        for (final b in data)
          [
            b.idBuku,
            b.judul,
            b.penulis,
            b.penerbit ?? '-',
            b.tahunTerbit?.toString() ?? '-',
            '${b.stok}',
          ],
      ],
      ringkasan: ['Total judul: ${data.length}', 'Total stok: $totalStok'],
      lebarKolom: const {
        0: pw.FixedColumnWidth(45),
        1: pw.FlexColumnWidth(3),
        2: pw.FlexColumnWidth(2),
        3: pw.FlexColumnWidth(2),
        4: pw.FixedColumnWidth(40),
        5: pw.FixedColumnWidth(40),
      },
    );
  }

  Future<Uint8List> _anggota() async {
    final data = await AnggotaRepository(_db).list();
    return buatLaporanPdf(
      judul: 'Laporan Data Anggota',
      kolom: const ['ID', 'Nama', 'Alamat', 'No. telepon'],
      baris: [
        for (final a in data) [a.idAnggota, a.namaAnggota, a.alamat, a.noTelp],
      ],
      ringkasan: ['Total anggota: ${data.length}'],
      lebarKolom: const {
        0: pw.FixedColumnWidth(45),
        1: pw.FlexColumnWidth(2),
        2: pw.FlexColumnWidth(3),
        3: pw.FlexColumnWidth(1.5),
      },
    );
  }

  Future<Uint8List> _peminjaman(DateTime? dari, DateTime? sampai) async {
    final semua = await PeminjamanRepository(_db).list();
    final data =
        semua.where((p) => _dalam(p.tanggalPinjam, dari, sampai)).toList();
    final hariIni = tanggalSaja(DateTime.now());
    final status = [for (final p in data) p.statusTampilan(hariIni)];
    int hitung(String s) => status.where((x) => x == s).length;

    return buatLaporanPdf(
      judul: 'Laporan Peminjaman',
      subjudul: _periode(dari, sampai),
      landscape: true,
      kolom: const [
        'ID',
        'Anggota',
        'Petugas',
        'Tgl pinjam',
        'Jatuh tempo',
        'Buku',
        'Status',
      ],
      baris: [
        for (var i = 0; i < data.length; i++)
          [
            data[i].idPeminjaman,
            data[i].namaAnggota,
            data[i].namaPetugas,
            tanggalTampil(data[i].tanggalPinjam),
            tanggalTampil(data[i].tanggalJatuhTempo),
            '${data[i].totalBuku}',
            status[i],
          ],
      ],
      ringkasan: [
        'Total peminjaman: ${data.length}',
        'Dipinjam: ${hitung('DIPINJAM')}   '
            'Terlambat: ${hitung('TERLAMBAT')}   '
            'Kembali: ${hitung('KEMBALI')}',
      ],
    );
  }

  Future<Uint8List> _pengembalian(DateTime? dari, DateTime? sampai) async {
    final semua = await PengembalianRepository(_db).riwayat();
    final data =
        semua.where((r) => _dalam(r.tanggalKembali, dari, sampai)).toList();
    final totalDenda = data.fold<int>(0, (s, r) => s + r.denda);

    return buatLaporanPdf(
      judul: 'Laporan Pengembalian dan Denda',
      subjudul: _periode(dari, sampai),
      kolom: const [
        'ID pengembalian',
        'ID peminjaman',
        'Anggota',
        'Tgl kembali',
        'Denda',
      ],
      baris: [
        for (final r in data)
          [
            r.idPengembalian,
            r.idPeminjaman,
            r.namaAnggota,
            tanggalTampil(r.tanggalKembali),
            rupiah(r.denda),
          ],
      ],
      ringkasan: [
        'Total pengembalian: ${data.length}',
        'Total denda: ${rupiah(totalDenda)}',
      ],
    );
  }
}

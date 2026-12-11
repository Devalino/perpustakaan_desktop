import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../utils/format.dart';

/// Membuat dokumen PDF laporan berbentuk tabel.
///
/// [kolom] adalah judul kolom, [baris] isi tabel (jumlah sel per baris harus
/// sama dengan jumlah kolom). [ringkasan] ditampilkan di atas tabel.
Future<Uint8List> buatLaporanPdf({
  required String judul,
  String? subjudul,
  required List<String> kolom,
  required List<List<String>> baris,
  List<String> ringkasan = const [],
  Map<int, pw.TableColumnWidth>? lebarKolom,
  bool landscape = false,
}) async {
  final doc = pw.Document(title: judul);

  pw.Widget sel(String teks, {bool tebal = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: pw.Text(
          teks,
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: tebal ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );

  final format = landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;

  doc.addPage(
    pw.MultiPage(
      pageFormat: format,
      margin: const pw.EdgeInsets.all(32),
      // Bawaan MultiPage hanya 20 halaman; laporan panjang tidak boleh gagal.
      maxPages: 2000,
      header: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Perpustakaan',
              style:
                  pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.Text('Dicetak: ${tanggalTampil(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Halaman ${ctx.pageNumber} / ${ctx.pagesCount}',
          style: const pw.TextStyle(fontSize: 8),
        ),
      ),
      build: (ctx) => [
        pw.SizedBox(height: 12),
        pw.Text(judul,
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        if (subjudul != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(subjudul, style: const pw.TextStyle(fontSize: 10)),
          ),
        pw.SizedBox(height: 12),
        for (final r in ringkasan)
          pw.Text(r, style: const pw.TextStyle(fontSize: 10)),
        if (ringkasan.isNotEmpty) pw.SizedBox(height: 10),
        if (baris.isEmpty)
          pw.Text('Tidak ada data.', style: const pw.TextStyle(fontSize: 10))
        else
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
            columnWidths: lebarKolom,
            defaultColumnWidth: const pw.FlexColumnWidth(),
            children: [
              pw.TableRow(
                repeat: true,
                decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                children: [for (final k in kolom) sel(k, tebal: true)],
              ),
              for (final r in baris)
                pw.TableRow(children: [for (final v in r) sel(v)]),
            ],
          ),
      ],
    ),
  );

  return doc.save();
}

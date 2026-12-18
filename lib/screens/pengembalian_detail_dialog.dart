import 'package:flutter/material.dart';

import '../models/transaksi_models.dart';
import '../repositories/peminjaman_repository.dart';
import '../theme/app_theme.dart';
import '../utils/denda.dart';
import '../utils/format.dart';

/// Rincian satu transaksi pengembalian. Denda yang ditampilkan adalah nilai
/// yang tersimpan di database.
class PengembalianDetailDialog extends StatelessWidget {
  const PengembalianDetailDialog({
    super.key,
    required this.repository,
    required this.pengembalian,
  });

  final PeminjamanRepository repository;
  final RiwayatPengembalian pengembalian;

  Widget _baris(String label, String value, {bool tebal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    fontWeight: tebal ? FontWeight.w600 : FontWeight.normal)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = pengembalian;
    final hari = hariTerlambat(r.tanggalJatuhTempo, r.tanggalKembali);

    return AlertDialog(
      title: Text('Rincian Pengembalian ${r.idPengembalian}'),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _baris('Tanggal pengembalian', tanggalTampil(r.tanggalKembali)),
              _baris('ID peminjaman', r.idPeminjaman),
              _baris('Nama anggota', r.namaAnggota),
              _baris('Tanggal peminjaman', tanggalTampil(r.tanggalPinjam)),
              _baris('Jatuh tempo', tanggalTampil(r.tanggalJatuhTempo)),
              _baris('Hari terlambat', '$hari hari'),
              const Divider(height: 24),
              const Text('Buku yang dipinjam',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              FutureBuilder<List<ItemDetail>>(
                future: repository.detail(r.idPeminjaman),
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return Text('${snap.error}',
                        style: const TextStyle(color: AppColors.danger));
                  }
                  return Column(
                    children: [
                      for (final d in snap.data!)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('${d.idBuku} - ${d.judul}',
                                    overflow: TextOverflow.ellipsis),
                              ),
                              Text('x${d.jumlah}'),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
              const Divider(height: 24),
              _baris('Total denda', rupiah(r.denda), tebal: true),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}

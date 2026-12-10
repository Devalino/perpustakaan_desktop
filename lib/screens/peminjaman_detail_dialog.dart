import 'package:flutter/material.dart';

import '../models/transaksi_models.dart';
import '../repositories/peminjaman_repository.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Rincian buku pada satu peminjaman.
class PeminjamanDetailDialog extends StatelessWidget {
  const PeminjamanDetailDialog({
    super.key,
    required this.repository,
    required this.peminjaman,
  });

  final PeminjamanRepository repository;
  final PeminjamanRingkas peminjaman;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Peminjaman ${peminjaman.idPeminjaman}'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Anggota: ${peminjaman.namaAnggota}'),
            Text('Petugas: ${peminjaman.namaPetugas}'),
            Text('Pinjam: ${tanggalTampil(peminjaman.tanggalPinjam)}   '
                'Jatuh tempo: ${tanggalTampil(peminjaman.tanggalJatuhTempo)}'),
            const SizedBox(height: 16),
            const Text('Buku yang dipinjam',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            FutureBuilder<List<ItemDetail>>(
              future: repository.detail(peminjaman.idPeminjaman),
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
          ],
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

import 'package:flutter/material.dart';

import '../database/database_exception.dart';
import '../models/transaksi_models.dart';
import '../repositories/pengembalian_repository.dart';
import '../theme/app_theme.dart';
import '../utils/denda.dart';
import '../utils/format.dart';

/// Dialog proses pengembalian. Menutup dengan [HasilPengembalian] bila sukses.
class PengembalianDialog extends StatefulWidget {
  const PengembalianDialog({
    super.key,
    required this.repository,
    required this.peminjaman,
  });

  final PengembalianRepository repository;
  final PeminjamanRingkas peminjaman;

  @override
  State<PengembalianDialog> createState() => _PengembalianDialogState();
}

class _PengembalianDialogState extends State<PengembalianDialog> {
  late DateTime _kembali;
  late final DateTime _maks;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final today = tanggalSaja(DateTime.now());
    final pinjam = widget.peminjaman.tanggalPinjam;
    _maks = today.isBefore(pinjam) ? pinjam : today;
    _kembali = _maks;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _kembali,
      firstDate: widget.peminjaman.tanggalPinjam,
      lastDate: _maks,
    );
    if (picked != null) setState(() => _kembali = tanggalSaja(picked));
  }

  Future<void> _proses() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final hasil = await widget.repository.proses(
        idPeminjaman: widget.peminjaman.idPeminjaman,
        tanggalKembali: _kembali,
      );
      if (!mounted) return;
      Navigator.of(context).pop(hasil);
    } on DatabaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.peminjaman;
    final hari = hariTerlambat(p.tanggalJatuhTempo, _kembali);
    final denda = hitungDenda(hariTerlambat: hari, totalEksemplar: p.totalBuku);

    return AlertDialog(
      title: Text('Kembalikan ${p.idPeminjaman}'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Anggota: ${p.namaAnggota}'),
            Text('Jatuh tempo: ${tanggalTampil(p.tanggalJatuhTempo)}'),
            Text('Total buku: ${p.totalBuku} eksemplar'),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text('Tanggal kembali: ${tanggalTampil(_kembali)}'),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Terlambat: $hari hari'),
                  Text(
                    '$hari hari x ${p.totalBuku} buku x ${rupiah(tarifDendaPerHari)}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Denda: ${rupiah(denda)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: denda > 0 ? AppColors.danger : AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.danger)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _proses,
          child: Text(_saving ? 'Memproses...' : 'Proses pengembalian'),
        ),
      ],
    );
  }
}

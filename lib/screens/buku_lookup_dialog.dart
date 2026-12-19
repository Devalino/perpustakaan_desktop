import 'package:flutter/material.dart';

import '../models/buku.dart';
import '../theme/app_theme.dart';

/// Dialog lookup buku: cari dengan kata kunci, pilih satu baris.
/// Menutup dengan kode buku (String) yang dipilih.
class BukuLookupDialog extends StatefulWidget {
  const BukuLookupDialog({
    super.key,
    required this.buku,
    required this.sisaStok,
  });

  final List<Buku> buku;
  final int Function(Buku) sisaStok;

  @override
  State<BukuLookupDialog> createState() => _BukuLookupDialogState();
}

class _BukuLookupDialogState extends State<BukuLookupDialog> {
  final _cari = TextEditingController();
  String _kata = '';

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  List<Buku> get _hasil {
    final k = _kata.trim().toLowerCase();
    return widget.buku.where((b) {
      if (widget.sisaStok(b) <= 0) return false;
      if (k.isEmpty) return true;
      return b.idBuku.toLowerCase().contains(k) ||
          b.judul.toLowerCase().contains(k) ||
          b.penulis.toLowerCase().contains(k);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    return AlertDialog(
      title: const Text('Cari Buku'),
      content: SizedBox(
        width: 560,
        height: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _cari,
              autofocus: true,
              onChanged: (v) => setState(() => _kata = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Ketik ID, judul, atau penulis',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: hasil.isEmpty
                  ? const Center(
                      child: Text('Tidak ada buku yang cocok atau stok habis.',
                          style: TextStyle(color: AppColors.muted)),
                    )
                  : ListView.separated(
                      itemCount: hasil.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final b = hasil[i];
                        return ListTile(
                          dense: true,
                          title: Text('${b.idBuku} - ${b.judul}',
                              overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                              '${b.penulis}  |  sisa stok ${widget.sisaStok(b)}'),
                          onTap: () => Navigator.of(context).pop(b.idBuku),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}

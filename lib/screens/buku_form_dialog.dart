import 'package:flutter/material.dart';

import '../database/database_exception.dart';
import '../models/buku.dart';
import '../repositories/buku_repository.dart';
import '../theme/app_theme.dart';

/// Dialog tambah/ubah buku. Menutup dengan `true` bila berhasil disimpan.
class BukuFormDialog extends StatefulWidget {
  const BukuFormDialog({super.key, required this.repository, this.existing});

  final BukuRepository repository;
  final Buku? existing;

  @override
  State<BukuFormDialog> createState() => _BukuFormDialogState();
}

class _BukuFormDialogState extends State<BukuFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judul;
  late final TextEditingController _penulis;
  late final TextEditingController _penerbit;
  late final TextEditingController _tahun;
  late final TextEditingController _stok;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _judul = TextEditingController(text: b?.judul ?? '');
    _penulis = TextEditingController(text: b?.penulis ?? '');
    _penerbit = TextEditingController(text: b?.penerbit ?? '');
    _tahun = TextEditingController(text: b?.tahunTerbit?.toString() ?? '');
    _stok = TextEditingController(text: b?.stok.toString() ?? '0');
  }

  @override
  void dispose() {
    _judul.dispose();
    _penulis.dispose();
    _penerbit.dispose();
    _tahun.dispose();
    _stok.dispose();
    super.dispose();
  }

  String? _wajib(String? v, {int max = 100}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Wajib diisi';
    if (t.length > max) return 'Maksimal $max karakter';
    return null;
  }

  String? _opsional(String? v, {int max = 100}) {
    final t = (v ?? '').trim();
    if (t.length > max) return 'Maksimal $max karakter';
    return null;
  }

  String? _validasiTahun(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    if (!RegExp(r'^\d{4}$').hasMatch(t)) return 'Harus 4 digit, mis. 2020';
    return null;
  }

  String? _validasiStok(String? v) {
    final t = (v ?? '').trim();
    final n = int.tryParse(t);
    if (n == null || n < 0) return 'Harus angka 0 atau lebih';
    if (t.length > 10) return 'Maksimal 10 digit';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final penerbit = _penerbit.text.trim();
    final tahun = _tahun.text.trim();
    final buku = Buku(
      idBuku: widget.existing?.idBuku ?? '',
      judul: _judul.text.trim(),
      penulis: _penulis.text.trim(),
      penerbit: penerbit.isEmpty ? null : penerbit,
      tahunTerbit: tahun.isEmpty ? null : int.parse(tahun),
      stok: int.parse(_stok.text.trim()),
    );

    try {
      if (widget.existing == null) {
        await widget.repository.tambah(buku);
      } else {
        await widget.repository.ubah(buku);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    final editing = widget.existing != null;
    return AlertDialog(
      title: Text(editing ? 'Ubah Buku' : 'Tambah Buku'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (editing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'ID: ${widget.existing!.idBuku}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                TextFormField(
                  controller: _judul,
                  decoration: const InputDecoration(labelText: 'Judul *'),
                  validator: _wajib,
                ),
                TextFormField(
                  controller: _penulis,
                  decoration: const InputDecoration(labelText: 'Penulis *'),
                  validator: _wajib,
                ),
                TextFormField(
                  controller: _penerbit,
                  decoration: const InputDecoration(labelText: 'Penerbit'),
                  validator: _opsional,
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _tahun,
                        decoration:
                            const InputDecoration(labelText: 'Tahun terbit'),
                        keyboardType: TextInputType.number,
                        validator: _validasiTahun,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _stok,
                        decoration: const InputDecoration(labelText: 'Stok *'),
                        keyboardType: TextInputType.number,
                        validator: _validasiStok,
                      ),
                    ),
                  ],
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
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}

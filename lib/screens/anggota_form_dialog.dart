import 'package:flutter/material.dart';

import '../database/database_exception.dart';
import '../models/anggota.dart';
import '../repositories/anggota_repository.dart';
import '../theme/app_theme.dart';

/// Dialog tambah/ubah anggota. Menutup dengan `true` bila berhasil disimpan.
class AnggotaFormDialog extends StatefulWidget {
  const AnggotaFormDialog(
      {super.key, required this.repository, this.existing});

  final AnggotaRepository repository;
  final Anggota? existing;

  @override
  State<AnggotaFormDialog> createState() => _AnggotaFormDialogState();
}

class _AnggotaFormDialogState extends State<AnggotaFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _alamat;
  late final TextEditingController _telp;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _nama = TextEditingController(text: a?.namaAnggota ?? '');
    _alamat = TextEditingController(text: a?.alamat ?? '');
    _telp = TextEditingController(text: a?.noTelp ?? '');
  }

  @override
  void dispose() {
    _nama.dispose();
    _alamat.dispose();
    _telp.dispose();
    super.dispose();
  }

  String? _wajib(String? v, {int max = 100}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Wajib diisi';
    if (t.length > max) return 'Maksimal $max karakter';
    return null;
  }

  String? _validasiTelp(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Wajib diisi';
    if (t.length > 20) return 'Maksimal 20 karakter';
    if (!RegExp(r'^[0-9+\-\s]+$').hasMatch(t)) {
      return 'Hanya angka, +, - dan spasi';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final anggota = Anggota(
      idAnggota: widget.existing?.idAnggota ?? '',
      namaAnggota: _nama.text.trim(),
      alamat: _alamat.text.trim(),
      noTelp: _telp.text.trim(),
    );

    try {
      if (widget.existing == null) {
        await widget.repository.tambah(anggota);
      } else {
        await widget.repository.ubah(anggota);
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
      title: Text(editing ? 'Ubah Anggota' : 'Tambah Anggota'),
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
                      'ID: ${widget.existing!.idAnggota}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                TextFormField(
                  controller: _nama,
                  decoration: const InputDecoration(labelText: 'Nama *'),
                  validator: _wajib,
                ),
                TextFormField(
                  controller: _alamat,
                  decoration: const InputDecoration(labelText: 'Alamat *'),
                  validator: _wajib,
                ),
                TextFormField(
                  controller: _telp,
                  decoration: const InputDecoration(labelText: 'No. telepon *'),
                  keyboardType: TextInputType.phone,
                  validator: _validasiTelp,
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

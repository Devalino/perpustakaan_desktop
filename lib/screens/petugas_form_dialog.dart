import 'package:flutter/material.dart';

import '../database/database_exception.dart';
import '../models/petugas.dart';
import '../repositories/petugas_repository.dart';
import '../theme/app_theme.dart';

/// Dialog tambah/ubah petugas. Menutup dengan `true` bila berhasil disimpan.
class PetugasFormDialog extends StatefulWidget {
  const PetugasFormDialog(
      {super.key, required this.repository, this.existing});

  final PetugasRepository repository;
  final Petugas? existing;

  @override
  State<PetugasFormDialog> createState() => _PetugasFormDialogState();
}

class _PetugasFormDialogState extends State<PetugasFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _jabatan;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nama = TextEditingController(text: p?.namaPetugas ?? '');
    _jabatan = TextEditingController(text: p?.jabatan ?? '');
  }

  @override
  void dispose() {
    _nama.dispose();
    _jabatan.dispose();
    super.dispose();
  }

  String? _wajib(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Wajib diisi';
    if (t.length > 100) return 'Maksimal 100 karakter';
    return null;
  }

  String? _opsional(String? v) {
    if ((v ?? '').trim().length > 100) return 'Maksimal 100 karakter';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final jabatan = _jabatan.text.trim();
    final petugas = Petugas(
      idPetugas: widget.existing?.idPetugas ?? '',
      namaPetugas: _nama.text.trim(),
      jabatan: jabatan.isEmpty ? null : jabatan,
    );

    try {
      if (widget.existing == null) {
        await widget.repository.tambah(petugas);
      } else {
        await widget.repository.ubah(petugas);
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
      title: Text(editing ? 'Ubah Petugas' : 'Tambah Petugas'),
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
                      'ID: ${widget.existing!.idPetugas}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                TextFormField(
                  controller: _nama,
                  decoration: const InputDecoration(labelText: 'Nama *'),
                  validator: _wajib,
                ),
                TextFormField(
                  controller: _jabatan,
                  decoration: const InputDecoration(labelText: 'Jabatan'),
                  validator: _opsional,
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

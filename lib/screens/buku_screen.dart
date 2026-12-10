import 'dart:async';

import 'package:flutter/material.dart';

import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../models/buku.dart';
import '../repositories/buku_repository.dart';
import '../theme/app_theme.dart';
import 'buku_form_dialog.dart';

class BukuScreen extends StatefulWidget {
  const BukuScreen({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<BukuScreen> createState() => _BukuScreenState();
}

class _BukuScreenState extends State<BukuScreen> {
  late final BukuRepository _repo = BukuRepository(widget.connection);
  final _search = TextEditingController();
  Timer? _debounce;
  List<Buku> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.list(keyword: _search.text);
      if (!mounted) return;
      setState(() {
        _items = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openForm({Buku? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BukuFormDialog(repository: _repo, existing: existing),
    );
    if (saved == true) {
      await _load();
      _snack(existing == null ? 'Buku ditambahkan.' : 'Buku diperbarui.');
    }
  }

  Future<void> _delete(Buku b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus buku?'),
        content: Text('${b.idBuku} - ${b.judul}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _repo.hapus(b.idBuku);
      await _load();
      _snack('Buku dihapus.');
    } on DatabaseException catch (e) {
      _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Data Buku',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Buku'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 380,
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari ID, judul, atau penulis',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(
        child: Text('Belum ada data buku.',
            style: TextStyle(color: AppColors.muted)),
      );
    }
    return Card(
      child: LayoutBuilder(
        builder: (context, cons) => SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: cons.maxWidth),
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('ID')),
                  DataColumn(label: Text('Judul')),
                  DataColumn(label: Text('Penulis')),
                  DataColumn(label: Text('Penerbit')),
                  DataColumn(label: Text('Tahun'), numeric: true),
                  DataColumn(label: Text('Stok'), numeric: true),
                  DataColumn(label: Text('Aksi')),
                ],
                rows: [
                  for (final b in _items)
                    DataRow(cells: [
                      DataCell(Text(b.idBuku)),
                      DataCell(Text(b.judul)),
                      DataCell(Text(b.penulis)),
                      DataCell(Text(b.penerbit ?? '-')),
                      DataCell(Text(b.tahunTerbit?.toString() ?? '-')),
                      DataCell(Text('${b.stok}')),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Ubah',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () => _openForm(existing: b),
                          ),
                          IconButton(
                            tooltip: 'Hapus',
                            icon: const Icon(Icons.delete_outline,
                                size: 20, color: AppColors.danger),
                            onPressed: () => _delete(b),
                          ),
                        ],
                      )),
                    ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

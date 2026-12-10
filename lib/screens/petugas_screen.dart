import 'dart:async';

import 'package:flutter/material.dart';

import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../models/petugas.dart';
import '../repositories/petugas_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/master_data_view.dart';
import 'petugas_form_dialog.dart';

class PetugasScreen extends StatefulWidget {
  const PetugasScreen({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<PetugasScreen> createState() => _PetugasScreenState();
}

class _PetugasScreenState extends State<PetugasScreen> {
  late final PetugasRepository _repo = PetugasRepository(widget.connection);
  final _search = TextEditingController();
  Timer? _debounce;
  List<Petugas> _items = [];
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openForm({Petugas? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PetugasFormDialog(repository: _repo, existing: existing),
    );
    if (saved == true) {
      await _load();
      _snack(existing == null ? 'Petugas ditambahkan.' : 'Petugas diperbarui.');
    }
  }

  Future<void> _delete(Petugas p) async {
    final ok = await confirmDelete(
      context,
      title: 'Hapus petugas?',
      detail: '${p.idPetugas} - ${p.namaPetugas}',
    );
    if (!ok) return;
    try {
      await _repo.hapus(p.idPetugas);
      await _load();
      _snack('Petugas dihapus.');
    } on DatabaseException catch (e) {
      _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MasterDataView(
      title: 'Data Petugas',
      addLabel: 'Tambah Petugas',
      searchHint: 'Cari ID, nama, atau jabatan',
      searchController: _search,
      onSearchChanged: _onSearchChanged,
      onAdd: () => _openForm(),
      onRetry: _load,
      loading: _loading,
      error: _error,
      isEmpty: _items.isEmpty,
      emptyText: 'Belum ada data petugas.',
      table: DataTable(
        columns: const [
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('Nama')),
          DataColumn(label: Text('Jabatan')),
          DataColumn(label: Text('Aksi')),
        ],
        rows: [
          for (final p in _items)
            DataRow(cells: [
              DataCell(Text(p.idPetugas)),
              DataCell(Text(p.namaPetugas)),
              DataCell(Text(p.jabatan ?? '-')),
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Ubah',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => _openForm(existing: p),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    icon: const Icon(Icons.delete_outline,
                        size: 20, color: AppColors.danger),
                    onPressed: () => _delete(p),
                  ),
                ],
              )),
            ]),
        ],
      ),
    );
  }
}

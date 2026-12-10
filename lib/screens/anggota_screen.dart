import 'dart:async';

import 'package:flutter/material.dart';

import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../models/anggota.dart';
import '../repositories/anggota_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/master_data_view.dart';
import 'anggota_form_dialog.dart';

class AnggotaScreen extends StatefulWidget {
  const AnggotaScreen({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<AnggotaScreen> createState() => _AnggotaScreenState();
}

class _AnggotaScreenState extends State<AnggotaScreen> {
  late final AnggotaRepository _repo = AnggotaRepository(widget.connection);
  final _search = TextEditingController();
  Timer? _debounce;
  List<Anggota> _items = [];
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

  Future<void> _openForm({Anggota? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AnggotaFormDialog(repository: _repo, existing: existing),
    );
    if (saved == true) {
      await _load();
      _snack(existing == null ? 'Anggota ditambahkan.' : 'Anggota diperbarui.');
    }
  }

  Future<void> _delete(Anggota a) async {
    final ok = await confirmDelete(
      context,
      title: 'Hapus anggota?',
      detail: '${a.idAnggota} - ${a.namaAnggota}',
    );
    if (!ok) return;
    try {
      await _repo.hapus(a.idAnggota);
      await _load();
      _snack('Anggota dihapus.');
    } on DatabaseException catch (e) {
      _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MasterDataView(
      title: 'Data Anggota',
      addLabel: 'Tambah Anggota',
      searchHint: 'Cari ID, nama, atau no. telepon',
      searchController: _search,
      onSearchChanged: _onSearchChanged,
      onAdd: () => _openForm(),
      onRetry: _load,
      loading: _loading,
      error: _error,
      isEmpty: _items.isEmpty,
      emptyText: 'Belum ada data anggota.',
      table: DataTable(
        columns: const [
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('Nama')),
          DataColumn(label: Text('Alamat')),
          DataColumn(label: Text('No. telepon')),
          DataColumn(label: Text('Aksi')),
        ],
        rows: [
          for (final a in _items)
            DataRow(cells: [
              DataCell(Text(a.idAnggota)),
              DataCell(Text(a.namaAnggota)),
              DataCell(Text(a.alamat)),
              DataCell(Text(a.noTelp)),
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Ubah',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => _openForm(existing: a),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    icon: const Icon(Icons.delete_outline,
                        size: 20, color: AppColors.danger),
                    onPressed: () => _delete(a),
                  ),
                ],
              )),
            ]),
        ],
      ),
    );
  }
}

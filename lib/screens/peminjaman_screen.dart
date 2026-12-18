import 'dart:async';

import 'package:flutter/material.dart';

import '../database/oracle_connection.dart';
import '../models/transaksi_models.dart';
import '../repositories/peminjaman_repository.dart';
import '../utils/denda.dart';
import '../utils/format.dart';
import '../widgets/master_data_view.dart';
import '../widgets/status_chip.dart';
import 'peminjaman_detail_dialog.dart';
import 'peminjaman_form_dialog.dart';

class PeminjamanScreen extends StatefulWidget {
  const PeminjamanScreen({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<PeminjamanScreen> createState() => _PeminjamanScreenState();
}

class _PeminjamanScreenState extends State<PeminjamanScreen> {
  late final PeminjamanRepository _repo =
      PeminjamanRepository(widget.connection);
  final _search = TextEditingController();
  Timer? _debounce;
  List<PeminjamanRingkas> _items = [];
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
      final data = await _repo.list(
        keyword: _search.text,
        status: 'DIPINJAM',
      );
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

  Future<void> _tambah() async {
    final id = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PeminjamanFormDialog(connection: widget.connection),
    );
    if (id != null) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Peminjaman $id disimpan.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = tanggalSaja(DateTime.now());
    return MasterDataView(
      title: 'Peminjaman',
      addLabel: 'Peminjaman Baru',
      searchHint: 'Cari ID atau nama anggota',
      searchController: _search,
      onSearchChanged: _onSearchChanged,
      onAdd: _tambah,
      onRetry: _load,
      loading: _loading,
      error: _error,
      isEmpty: _items.isEmpty,
      emptyText: 'Belum ada data peminjaman.',
      table: DataTable(
        columns: const [
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('Anggota')),
          DataColumn(label: Text('Petugas')),
          DataColumn(label: Text('Tgl pinjam')),
          DataColumn(label: Text('Jatuh tempo')),
          DataColumn(label: Text('Buku'), numeric: true),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Aksi')),
        ],
        rows: [
          for (final p in _items)
            DataRow(cells: [
              DataCell(Text(p.idPeminjaman)),
              DataCell(Text(p.namaAnggota)),
              DataCell(Text(p.namaPetugas)),
              DataCell(Text(tanggalTampil(p.tanggalPinjam))),
              DataCell(Text(tanggalTampil(p.tanggalJatuhTempo))),
              DataCell(Text('${p.totalBuku}')),
              DataCell(StatusChip(p.statusTampilan(today))),
              DataCell(IconButton(
                tooltip: 'Lihat rincian',
                icon: const Icon(Icons.visibility_outlined, size: 20),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => PeminjamanDetailDialog(
                      repository: _repo, peminjaman: p),
                ),
              )),
            ]),
        ],
      ),
    );
  }
}

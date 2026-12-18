import 'dart:async';

import 'package:flutter/material.dart';

import '../database/oracle_connection.dart';
import '../models/transaksi_models.dart';
import '../repositories/peminjaman_repository.dart';
import '../repositories/pengembalian_repository.dart';
import '../theme/app_theme.dart';
import '../utils/denda.dart';
import '../utils/format.dart';
import '../widgets/master_data_view.dart';
import '../widgets/status_chip.dart';
import 'pengembalian_detail_dialog.dart';
import 'pengembalian_dialog.dart';

class PengembalianScreen extends StatefulWidget {
  const PengembalianScreen({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<PengembalianScreen> createState() => _PengembalianScreenState();
}

class _PengembalianScreenState extends State<PengembalianScreen> {
  late final PeminjamanRepository _pinjamRepo =
      PeminjamanRepository(widget.connection);
  late final PengembalianRepository _repo =
      PengembalianRepository(widget.connection);
  final _search = TextEditingController();
  Timer? _debounce;

  bool _riwayat = false;
  List<PeminjamanRingkas> _belum = [];
  List<RiwayatPengembalian> _hist = [];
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
      if (_riwayat) {
        final data = await _repo.riwayat(keyword: _search.text);
        if (!mounted) return;
        setState(() => _hist = data);
      } else {
        final data =
            await _pinjamRepo.list(keyword: _search.text, status: 'DIPINJAM');
        if (!mounted) return;
        setState(() => _belum = data);
      }
      if (!mounted) return;
      setState(() => _loading = false);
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

  Future<void> _kembalikan(PeminjamanRingkas p) async {
    final hasil = await showDialog<HasilPengembalian>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PengembalianDialog(repository: _repo, peminjaman: p),
    );
    if (hasil != null) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Pengembalian ${hasil.idPengembalian} diproses. '
            'Denda: ${rupiah(hasil.denda)}'),
      ));
    }
  }

  Widget _tabelBelum() {
    final today = tanggalSaja(DateTime.now());
    return DataTable(
      columns: const [
        DataColumn(label: Text('ID')),
        DataColumn(label: Text('Anggota')),
        DataColumn(label: Text('Tgl pinjam')),
        DataColumn(label: Text('Jatuh tempo')),
        DataColumn(label: Text('Buku'), numeric: true),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('Denda saat ini'), numeric: true),
        DataColumn(label: Text('Aksi')),
      ],
      rows: [
        for (final p in _belum)
          DataRow(cells: [
            DataCell(Text(p.idPeminjaman)),
            DataCell(Text(p.namaAnggota)),
            DataCell(Text(tanggalTampil(p.tanggalPinjam))),
            DataCell(Text(tanggalTampil(p.tanggalJatuhTempo))),
            DataCell(Text('${p.totalBuku}')),
            DataCell(StatusChip(p.statusTampilan(today))),
            DataCell(Text(rupiah(p.dendaBerjalan(today)))),
            DataCell(FilledButton.tonal(
              onPressed: () => _kembalikan(p),
              child: const Text('Kembalikan'),
            )),
          ]),
      ],
    );
  }

  void _lihatRincian(RiwayatPengembalian r) {
    showDialog<void>(
      context: context,
      builder: (_) => PengembalianDetailDialog(
        repository: _pinjamRepo,
        pengembalian: r,
      ),
    );
  }

  Widget _tabelRiwayat() {
    return DataTable(
      columns: const [
        DataColumn(label: Text('ID pengembalian')),
        DataColumn(label: Text('ID peminjaman')),
        DataColumn(label: Text('Anggota')),
        DataColumn(label: Text('Tgl kembali')),
        DataColumn(label: Text('Denda'), numeric: true),
        DataColumn(label: Text('Aksi')),
      ],
      rows: [
        for (final r in _hist)
          DataRow(cells: [
            DataCell(Text(r.idPengembalian)),
            DataCell(Text(r.idPeminjaman)),
            DataCell(Text(r.namaAnggota)),
            DataCell(Text(tanggalTampil(r.tanggalKembali))),
            DataCell(Text(
              rupiah(r.denda),
              style: TextStyle(
                  color: r.denda > 0 ? AppColors.danger : AppColors.muted),
            )),
            DataCell(IconButton(
              tooltip: 'Lihat rincian',
              icon: const Icon(Icons.visibility_outlined, size: 20),
              onPressed: () => _lihatRincian(r),
            )),
          ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return MasterDataView(
      title: 'Pengembalian',
      searchHint: _riwayat
          ? 'Cari ID atau nama anggota'
          : 'Cari ID peminjaman atau nama anggota',
      searchController: _search,
      onSearchChanged: _onSearchChanged,
      onRetry: _load,
      loading: _loading,
      error: _error,
      isEmpty: _riwayat ? _hist.isEmpty : _belum.isEmpty,
      emptyText: _riwayat
          ? 'Belum ada riwayat pengembalian.'
          : 'Tidak ada buku yang sedang dipinjam.',
      extra: Align(
        alignment: Alignment.centerLeft,
        child: SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Belum dikembalikan')),
            ButtonSegment(value: true, label: Text('Riwayat')),
          ],
          selected: {_riwayat},
          onSelectionChanged: (s) {
            setState(() => _riwayat = s.first);
            _load();
          },
        ),
      ),
      table: _riwayat ? _tabelRiwayat() : _tabelBelum(),
    );
  }
}

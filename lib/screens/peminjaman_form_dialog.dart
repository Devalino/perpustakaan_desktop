import 'package:flutter/material.dart';

import '../database/database_exception.dart';
import '../database/oracle_connection.dart';
import '../models/anggota.dart';
import '../models/buku.dart';
import '../models/petugas.dart';
import '../repositories/anggota_repository.dart';
import '../repositories/buku_repository.dart';
import '../repositories/peminjaman_repository.dart';
import '../repositories/petugas_repository.dart';
import '../theme/app_theme.dart';
import '../utils/denda.dart';
import '../utils/format.dart';

class _Item {
  _Item(this.buku, this.jumlah);

  final Buku buku;
  final int jumlah;
}

/// Form peminjaman baru. Menutup dengan ID peminjaman (String) bila berhasil.
class PeminjamanFormDialog extends StatefulWidget {
  const PeminjamanFormDialog({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<PeminjamanFormDialog> createState() => _PeminjamanFormDialogState();
}

class _PeminjamanFormDialogState extends State<PeminjamanFormDialog> {
  late final PeminjamanRepository _repo =
      PeminjamanRepository(widget.connection);

  List<Anggota> _anggota = [];
  List<Petugas> _petugas = [];
  List<Buku> _buku = [];
  bool _loadingData = true;
  String? _loadError;

  String? _idAnggota;
  String? _idPetugas;
  late DateTime _pinjam = tanggalSaja(DateTime.now());
  late DateTime _tempo =
      DateTime(_pinjam.year, _pinjam.month, _pinjam.day + 7);

  final List<_Item> _items = [];
  String? _pilihBuku;
  int _bukuKey = 0;
  final _jumlah = TextEditingController(text: '1');
  String? _itemError;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _jumlah.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      // Berurutan: satu koneksi tidak dipakai untuk query bersamaan.
      final a = await AnggotaRepository(widget.connection).list();
      final p = await PetugasRepository(widget.connection).list();
      final b = await BukuRepository(widget.connection).list();
      if (!mounted) return;
      setState(() {
        _anggota = a;
        _petugas = p;
        _buku = b;
        _loadingData = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loadingData = false;
      });
    }
  }

  List<Buku> get _bukuTersedia => _buku
      .where((b) =>
          b.stok > 0 && !_items.any((i) => i.buku.idBuku == b.idBuku))
      .toList();

  Future<void> _pickDate(bool pinjam) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: pinjam ? _pinjam : _tempo,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (pinjam) {
        _pinjam = tanggalSaja(picked);
      } else {
        _tempo = tanggalSaja(picked);
      }
    });
  }

  void _tambahItem() {
    Buku? buku;
    for (final b in _buku) {
      if (b.idBuku == _pilihBuku) buku = b;
    }
    final j = int.tryParse(_jumlah.text.trim());
    String? err;
    if (buku == null) {
      err = 'Pilih buku terlebih dahulu.';
    } else if (j == null || j < 1) {
      err = 'Jumlah minimal 1.';
    } else if (j > buku.stok) {
      err = 'Jumlah melebihi stok (${buku.stok}).';
    }
    if (err != null) {
      setState(() => _itemError = err);
      return;
    }
    setState(() {
      _items.add(_Item(buku!, j!));
      _pilihBuku = null;
      _bukuKey++;
      _jumlah.text = '1';
      _itemError = null;
    });
  }

  Future<void> _save() async {
    String? err;
    if (_idAnggota == null || _idPetugas == null) {
      err = 'Pilih anggota dan petugas.';
    } else if (_items.isEmpty) {
      err = 'Tambahkan minimal satu buku.';
    } else if (_tempo.isBefore(_pinjam)) {
      err = 'Jatuh tempo tidak boleh sebelum tanggal pinjam.';
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await _repo.tambah(
        idAnggota: _idAnggota!,
        idPetugas: _idPetugas!,
        tanggalPinjam: _pinjam,
        tanggalJatuhTempo: _tempo,
        items: [
          for (final i in _items)
            ItemPinjam(idBuku: i.buku.idBuku, jumlah: i.jumlah),
        ],
      );
      if (!mounted) return;
      Navigator.of(context).pop(id);
    } on DatabaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  Widget _dateButton(String label, DateTime value, bool pinjam) {
    return OutlinedButton.icon(
      onPressed: () => _pickDate(pinjam),
      icon: const Icon(Icons.calendar_today_outlined, size: 18),
      label: Text('$label: ${tanggalTampil(value)}',
          overflow: TextOverflow.ellipsis),
    );
  }

  Widget _content() {
    if (_loadingData) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Text(_loadError!, style: const TextStyle(color: AppColors.danger));
    }
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _idAnggota,
            decoration: const InputDecoration(labelText: 'Anggota *'),
            items: [
              for (final a in _anggota)
                DropdownMenuItem(
                  value: a.idAnggota,
                  child: Text('${a.idAnggota} - ${a.namaAnggota}',
                      overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _idAnggota = v),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _idPetugas,
            decoration: const InputDecoration(labelText: 'Petugas *'),
            items: [
              for (final p in _petugas)
                DropdownMenuItem(
                  value: p.idPetugas,
                  child: Text('${p.idPetugas} - ${p.namaPetugas}',
                      overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _idPetugas = v),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _dateButton('Pinjam', _pinjam, true)),
              const SizedBox(width: 12),
              Expanded(child: _dateButton('Jatuh tempo', _tempo, false)),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Buku yang dipinjam',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: DropdownButtonFormField<String>(
                  key: ValueKey(_bukuKey),
                  isExpanded: true,
                  initialValue: _pilihBuku,
                  decoration: const InputDecoration(labelText: 'Buku'),
                  items: [
                    for (final b in _bukuTersedia)
                      DropdownMenuItem(
                        value: b.idBuku,
                        child: Text('${b.idBuku} - ${b.judul} (stok ${b.stok})',
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _pilihBuku = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _jumlah,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah'),
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FilledButton(
                  onPressed: _tambahItem,
                  child: const Text('Tambah'),
                ),
              ),
            ],
          ),
          if (_itemError != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_itemError!,
                  style: const TextStyle(color: AppColors.danger)),
            ),
          const SizedBox(height: 8),
          if (_items.isEmpty)
            const Text('Belum ada buku.',
                style: TextStyle(color: AppColors.muted)),
          for (var i = 0; i < _items.length; i++)
            Row(
              children: [
                Expanded(
                  child: Text(
                      '${_items[i].buku.idBuku} - ${_items[i].buku.judul}',
                      overflow: TextOverflow.ellipsis),
                ),
                Text('x${_items[i].jumlah}'),
                IconButton(
                  tooltip: 'Hapus dari daftar',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() {
                    _items.removeAt(i);
                    _bukuKey++;
                  }),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Peminjaman Baru'),
      content: SizedBox(width: 640, child: _content()),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: (_saving || _loadingData || _loadError != null)
              ? null
              : _save,
          child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}

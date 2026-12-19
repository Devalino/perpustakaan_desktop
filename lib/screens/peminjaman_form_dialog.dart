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
import 'buku_lookup_dialog.dart';

class _Item {
  _Item(this.buku, this.jumlah);

  final Buku buku;
  int jumlah;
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

  /// Jumlah eksemplar buku [idBuku] yang sudah ada di daftar pilihan.
  int _terpilih(String idBuku) {
    var total = 0;
    for (final i in _items) {
      if (i.buku.idBuku == idBuku) total += i.jumlah;
    }
    return total;
  }

  /// Sisa stok = stok awal dari database dikurangi yang sudah dipilih.
  int _sisaStok(Buku b) => b.stok - _terpilih(b.idBuku);

  /// Total eksemplar seluruh daftar (dasar denda per hari).
  int get _totalEksemplar => _items.fold(0, (s, i) => s + i.jumlah);

  String _labelPilihan() {
    if (_pilihBuku == null) return 'Cari buku...';
    for (final b in _buku) {
      if (b.idBuku == _pilihBuku) return '${b.idBuku} - ${b.judul}';
    }
    return _pilihBuku!;
  }

  Future<void> _cariBuku() async {
    final id = await showDialog<String>(
      context: context,
      builder: (_) => BukuLookupDialog(buku: _buku, sisaStok: _sisaStok),
    );
    if (id != null) {
      setState(() {
        _pilihBuku = id;
        _itemError = null;
      });
    }
  }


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
    } else {
      final sisa = _sisaStok(buku);
      if (sisa <= 0) {
        err = 'Stok buku ini sudah habis dipilih.';
      } else if (j > sisa) {
        err = 'Jumlah melebihi sisa stok ($sisa).';
      }
    }
    if (err != null) {
      setState(() => _itemError = err);
      return;
    }

    final idx = _items.indexWhere((i) => i.buku.idBuku == buku!.idBuku);
    setState(() {
      if (idx >= 0) {
        // Buku yang sama digabung ke baris yang sudah ada.
        _items[idx].jumlah += j!;
      } else {
        _items.add(_Item(buku!, j!));
      }
      _pilihBuku = null;
      _jumlah.text = '1';
      _itemError = null;
    });
  }

  void _ubahJumlah(int i, int delta) {
    final item = _items[i];
    final baru = item.jumlah + delta;
    if (baru < 1) return;
    if (delta > 0 && _sisaStok(item.buku) < 1) return;
    setState(() {
      item.jumlah = baru;
      _itemError = null;
    });
  }

  void _hapusItem(int i) {
    setState(() {
      _items.removeAt(i);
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

  Widget _itemRow(int i) {
    final item = _items[i];
    final bisaTambah = _sisaStok(item.buku) > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${item.buku.idBuku} - ${item.buku.judul}',
                    overflow: TextOverflow.ellipsis),
                Text('sisa stok ${_sisaStok(item.buku)}',
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Kurangi',
            icon: const Icon(Icons.remove_circle_outline, size: 20),
            onPressed: item.jumlah > 1 ? () => _ubahJumlah(i, -1) : null,
          ),
          SizedBox(
            width: 32,
            child: Text('${item.jumlah}', textAlign: TextAlign.center),
          ),
          IconButton(
            tooltip: 'Tambah',
            icon: const Icon(Icons.add_circle_outline, size: 20),
            onPressed: bisaTambah ? () => _ubahJumlah(i, 1) : null,
          ),
          IconButton(
            tooltip: 'Hapus dari daftar',
            icon: const Icon(Icons.delete_outline,
                size: 20, color: AppColors.danger),
            onPressed: () => _hapusItem(i),
          ),
        ],
      ),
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
                child: OutlinedButton.icon(
                  onPressed: _cariBuku,
                  icon: const Icon(Icons.search, size: 18),
                  label: Text(_labelPilihan(),
                      overflow: TextOverflow.ellipsis),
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
          for (var i = 0; i < _items.length; i++) _itemRow(i),
          if (_items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Denda per hari keterlambatan: '
                '${rupiah(_totalEksemplar * tarifDendaPerHari)}\n'
                '($_totalEksemplar eksemplar x ${rupiah(tarifDendaPerHari)})',
              ),
            ),
          ],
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

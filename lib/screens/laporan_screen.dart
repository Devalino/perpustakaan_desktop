import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../database/oracle_connection.dart';
import '../services/laporan_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  late final LaporanService _service = LaporanService(widget.connection);
  JenisLaporan _jenis = JenisLaporan.buku;
  DateTime? _dari;
  DateTime? _sampai;
  Uint8List? _pdf;
  int _versi = 0;
  bool _loading = false;
  String? _error;

  Future<void> _pilihTanggal(bool dari) async {
    final awal = (dari ? _dari : _sampai) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (dari) {
        _dari = picked;
      } else {
        _sampai = picked;
      }
    });
  }

  Future<void> _buat() async {
    final dari = _jenis.pakaiPeriode ? _dari : null;
    final sampai = _jenis.pakaiPeriode ? _sampai : null;
    if (dari != null && sampai != null && dari.isAfter(sampai)) {
      setState(() => _error = 'Tanggal "Dari" tidak boleh setelah "Sampai".');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bytes = await _service.buat(_jenis, dari: dari, sampai: sampai);
      if (!mounted) return;
      setState(() {
        _pdf = bytes;
        _versi++;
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

  Widget _tombolTanggal(String label, DateTime? nilai, bool dari) {
    return OutlinedButton.icon(
      onPressed: () => _pilihTanggal(dari),
      icon: const Icon(Icons.calendar_today_outlined, size: 18),
      label: Text(
          '$label: ${nilai == null ? 'semua' : tanggalTampil(nilai)}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pdf = _pdf;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Laporan',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<JenisLaporan>(
                  initialValue: _jenis,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Jenis laporan',
                    border: OutlineInputBorder(),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    for (final j in JenisLaporan.values)
                      DropdownMenuItem(value: j, child: Text(j.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _jenis = v);
                  },
                ),
              ),
              if (_jenis.pakaiPeriode) ...[
                _tombolTanggal('Dari', _dari, true),
                _tombolTanggal('Sampai', _sampai, false),
                if (_dari != null || _sampai != null)
                  TextButton(
                    onPressed: () => setState(() {
                      _dari = null;
                      _sampai = null;
                    }),
                    child: const Text('Semua tanggal'),
                  ),
              ],
              FilledButton.icon(
                onPressed: _loading ? null : _buat,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_loading ? 'Membuat...' : 'Buat Laporan'),
              ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!,
                  style: const TextStyle(color: AppColors.danger)),
            ),
          const SizedBox(height: 16),
          Expanded(
            child: pdf == null
                ? const Center(
                    child: Text(
                      'Pilih jenis laporan lalu tekan "Buat Laporan".',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                : Card(
                    clipBehavior: Clip.antiAlias,
                    child: PdfPreview(
                      key: ValueKey(_versi),
                      build: (format) => pdf,
                      canChangePageFormat: false,
                      canChangeOrientation: false,
                      canDebug: false,
                      pdfFileName: 'laporan_${_jenis.name}.pdf',
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

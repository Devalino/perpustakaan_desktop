import 'package:flutter/material.dart';

import '../database/oracle_connection.dart';
import '../repositories/dashboard_repository.dart';
import '../theme/app_theme.dart';

enum _Status { loading, ok, failed }

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DashboardRepository _repo = DashboardRepository(widget.connection);
  _Status _status = _Status.loading;
  String _message = 'Menghubungkan ke database...';
  RingkasanDashboard? _data;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _status = _Status.loading;
      _message = 'Menghubungkan ke database...';
    });
    try {
      final data = await _repo.ringkasan();
      if (!mounted) return;
      setState(() {
        _data = data;
        _status = _Status.ok;
        _message = 'Terhubung ke Oracle.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = _Status.failed;
        _message = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = switch (_status) {
      _Status.ok => AppColors.success,
      _Status.failed => AppColors.danger,
      _Status.loading => AppColors.muted,
    };
    final d = _data;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dashboard',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _StatTile(
                  label: 'Judul buku',
                  icon: Icons.menu_book_outlined,
                  value: d?.judulBuku),
              _StatTile(
                  label: 'Anggota',
                  icon: Icons.people_outline,
                  value: d?.anggota),
              _StatTile(
                  label: 'Petugas',
                  icon: Icons.badge_outlined,
                  value: d?.petugas),
              _StatTile(
                  label: 'Sedang dipinjam',
                  icon: Icons.outbox_outlined,
                  value: d?.sedangDipinjam),
              _StatTile(
                  label: 'Terlambat',
                  icon: Icons.warning_amber_outlined,
                  value: d?.terlambat,
                  alert: (d?.terlambat ?? 0) > 0),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.storage_outlined, color: color),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Koneksi database',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(_message, style: TextStyle(color: color)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  FilledButton(
                    onPressed: _status == _Status.loading ? null : _refresh,
                    child: const Text('Muat ulang'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.icon,
    required this.value,
    this.alert = false,
  });

  final String label;
  final IconData icon;
  final int? value;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final accent = alert ? AppColors.danger : AppColors.accent;
    return SizedBox(
      width: 200,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: accent),
              const SizedBox(height: 14),
              Text(
                value?.toString() ?? '-',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: alert ? AppColors.danger : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

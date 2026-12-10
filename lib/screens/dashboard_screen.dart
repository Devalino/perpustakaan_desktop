import 'package:flutter/material.dart';

import '../database/oracle_connection.dart';
import '../theme/app_theme.dart';

enum _Status { idle, testing, ok, failed }

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  _Status _status = _Status.idle;
  String _message = 'Koneksi belum diuji.';

  Future<void> _test() async {
    setState(() {
      _status = _Status.testing;
      _message = 'Menguji koneksi...';
    });
    try {
      await widget.connection.ping();
      if (!mounted) return;
      setState(() {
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
      _ => AppColors.muted,
    };

    return Padding(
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
          const Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _StatTile(label: 'Judul buku', icon: Icons.menu_book_outlined),
              _StatTile(label: 'Anggota', icon: Icons.people_outline),
              _StatTile(label: 'Sedang dipinjam', icon: Icons.outbox_outlined),
              _StatTile(label: 'Petugas', icon: Icons.badge_outlined),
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
                    onPressed: _status == _Status.testing ? null : _test,
                    child: const Text('Uji koneksi'),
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
  const _StatTile({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.accent),
              const SizedBox(height: 14),
              const Text('–',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

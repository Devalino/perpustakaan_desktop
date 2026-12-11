import 'package:flutter/material.dart';

import '../database/oracle_connection.dart';
import '../widgets/app_page.dart';
import '../widgets/sidebar.dart';
import 'anggota_screen.dart';
import 'buku_screen.dart';
import 'dashboard_screen.dart';
import 'laporan_screen.dart';
import 'peminjaman_screen.dart';
import 'pengembalian_screen.dart';
import 'petugas_screen.dart';

/// Kerangka utama: sidebar navigasi + area konten.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.connection});

  final OracleConnection connection;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppPage _page = AppPage.dashboard;

  @override
  void dispose() {
    widget.connection.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          Sidebar(
            selected: _page,
            onSelect: (p) => setState(() => _page = p),
          ),
          Expanded(
            child: switch (_page) {
              AppPage.dashboard => DashboardScreen(connection: widget.connection),
              AppPage.buku => BukuScreen(connection: widget.connection),
              AppPage.anggota => AnggotaScreen(connection: widget.connection),
              AppPage.petugas => PetugasScreen(connection: widget.connection),
              AppPage.peminjaman =>
                PeminjamanScreen(connection: widget.connection),
              AppPage.pengembalian =>
                PengembalianScreen(connection: widget.connection),
              AppPage.laporan => LaporanScreen(connection: widget.connection),
            },
          ),
        ],
      ),
    );
  }
}

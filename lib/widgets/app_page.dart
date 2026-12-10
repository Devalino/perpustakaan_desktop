import 'package:flutter/material.dart';

/// Halaman navigasi utama.
enum AppPage {
  dashboard('Dashboard', Icons.space_dashboard_outlined),
  buku('Data Buku', Icons.menu_book_outlined),
  anggota('Data Anggota', Icons.people_outline),
  petugas('Data Petugas', Icons.badge_outlined),
  peminjaman('Peminjaman', Icons.outbox_outlined),
  pengembalian('Pengembalian', Icons.move_to_inbox_outlined),
  laporan('Laporan', Icons.assessment_outlined);

  const AppPage(this.label, this.icon);

  final String label;
  final IconData icon;
}

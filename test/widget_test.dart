import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_desktop/database/oracle_connection.dart';
import 'package:perpustakaan_desktop/main.dart';
import 'package:perpustakaan_desktop/screens/app_shell.dart';

void main() {
  testWidgets('tanpa --dart-define tampil pesan konfigurasi', (tester) async {
    await tester.pumpWidget(const PerpustakaanApp());
    expect(find.text('Konfigurasi database belum lengkap'), findsOneWidget);
  });

  testWidgets('sidebar berpindah halaman', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: AppShell(
        connection: OracleConnection(
            dsn: 'x', username: 'y', password: 'z'),
      ),
    ));
    expect(find.text('Koneksi database'), findsOneWidget);

    await tester.tap(find.text('Data Anggota'));
    await tester.pump();
    expect(find.text('Modul ini akan dikerjakan pada tahap berikutnya.'),
        findsOneWidget);
  });
}

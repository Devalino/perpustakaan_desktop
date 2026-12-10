import 'package:flutter/material.dart';

import 'config/database_config.dart';
import 'database/oracle_connection.dart';
import 'screens/app_shell.dart';
import 'screens/config_error_screen.dart';
import 'theme/app_theme.dart';

void main() => runApp(const PerpustakaanApp());

class PerpustakaanApp extends StatelessWidget {
  const PerpustakaanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Perpustakaan Desktop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: DatabaseConfig.isComplete
          ? AppShell(connection: OracleConnection())
          : const ConfigErrorScreen(),
    );
  }
}

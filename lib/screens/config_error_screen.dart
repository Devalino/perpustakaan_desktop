import 'package:flutter/material.dart';

import '../config/database_config.dart';
import '../theme/app_theme.dart';

/// Ditampilkan bila `--dart-define` database belum lengkap.
class ConfigErrorScreen extends StatelessWidget {
  const ConfigErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.error_outline, color: AppColors.danger),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Konfigurasi database belum lengkap',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(DatabaseConfig.missingMessage(DatabaseConfig.missingKeys)),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.ink,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const SelectableText(
                      'flutter run -d windows `\n'
                      '  --dart-define=DB_DSN=localhost:1521/FREEPDB1 `\n'
                      '  --dart-define=DB_USER=perpustakaan `\n'
                      '  --dart-define=DB_PASS=PASSWORD_DATABASE',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Consolas',
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

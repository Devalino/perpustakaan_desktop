import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_page.dart';

/// Halaman sementara untuk modul yang dikerjakan pada tahap berikutnya.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.page});

  final AppPage page;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(page.icon, size: 48, color: AppColors.muted),
          const SizedBox(height: 16),
          Text(
            page.label,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const Text(
            'Modul ini akan dikerjakan pada tahap berikutnya.',
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

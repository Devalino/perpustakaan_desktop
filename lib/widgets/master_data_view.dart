import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Kerangka halaman data master: judul, tombol tambah, pencarian, dan tabel.
class MasterDataView extends StatelessWidget {
  const MasterDataView({
    super.key,
    required this.title,
    this.addLabel,
    required this.searchHint,
    required this.searchController,
    required this.onSearchChanged,
    this.onAdd,
    required this.onRetry,
    required this.loading,
    required this.error,
    required this.isEmpty,
    required this.emptyText,
    required this.table,
    this.extra,
  });

  final String title;
  final String? addLabel;
  final String searchHint;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback? onAdd;
  final VoidCallback onRetry;
  final bool loading;
  final String? error;
  final bool isEmpty;
  final String emptyText;
  final Widget table;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (onAdd != null && addLabel != null)
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: Text(addLabel!),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (extra != null) ...[
            extra!,
            const SizedBox(height: 16),
          ],
          SizedBox(
            width: 380,
            child: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: searchHint,
                filled: true,
                fillColor: Colors.white,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error!, style: const TextStyle(color: AppColors.danger)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (isEmpty) {
      return Center(
        child: Text(emptyText, style: const TextStyle(color: AppColors.muted)),
      );
    }
    return Card(
      child: LayoutBuilder(
        builder: (context, cons) => SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: cons.maxWidth),
              child: table,
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog konfirmasi hapus. Mengembalikan true bila pengguna menekan Hapus.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String detail,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(detail),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok == true;
}

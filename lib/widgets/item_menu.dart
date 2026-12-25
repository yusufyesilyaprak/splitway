import 'package:flutter/material.dart';

/// Kartların sağındaki "Düzenle / Sil" menüsü.
class ItemMenu extends StatelessWidget {
  const ItemMenu({super.key, required this.onEdit, required this.onDelete});

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(value: onEdit, child: const Text('Düzenle')),
        PopupMenuItem(value: onDelete, child: const Text('Sil')),
      ],
    );
  }
}

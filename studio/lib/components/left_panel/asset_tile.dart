// One row in the asset ListView. Shows the icon, name, and a delete
// button. Pure presentation — the parent owns the onDelete callback.

import 'package:flutter/material.dart';

import '../../state/studio_state/studio_asset.dart';

class AssetTile extends StatelessWidget {
  final StudioAsset asset;
  final VoidCallback onDelete;

  const AssetTile({super.key, required this.asset, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
      child: Row(
        children: [
          Icon(_iconFor(asset.type), size: 18, color: Colors.grey.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  asset.name,
                  style: const TextStyle(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${asset.type} · ${asset.width}×${asset.height}',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: onDelete,
            icon: const Icon(Icons.close, size: 16),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String type) {
    return switch (type) {
      'image' => Icons.image_outlined,
      'text' => Icons.text_fields,
      'shape' => Icons.category_outlined,
      _ => Icons.insert_drive_file_outlined,
    };
  }
}

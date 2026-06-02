// One row in the asset ListView. Shows the source image as a
// thumbnail (or a fallback icon if no file is attached yet), the
// user-facing label, plus a modify (edit) and remove (close) button.
// Pure presentation — the parent owns the onModify and onDelete
// callbacks.

import 'dart:io';

import 'package:flutter/material.dart';

import '../../state/studio_state/studio_asset.dart';

class AssetTile extends StatelessWidget {
  final StudioAsset asset;
  final VoidCallback onModify;
  final VoidCallback onDelete;

  const AssetTile({
    super.key,
    required this.asset,
    required this.onModify,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.fromLTRB(6, 6, 4, 6),
      child: Row(
        children: [
          _Thumbnail(asset: asset),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              asset.label.isNotEmpty ? asset.label : asset.name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: 'Modify',
            onPressed: onModify,
            icon: const Icon(Icons.edit_outlined, size: 16),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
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
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.asset});
  final StudioAsset asset;

  @override
  Widget build(BuildContext context) {
    final path = asset.filePath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: 36,
        height: 36,
        child: path == null
            ? Container(
                color: Colors.grey.shade200,
                child: Icon(
                  Icons.image_outlined,
                  size: 18,
                  color: Colors.grey.shade600,
                ),
              )
            : Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey.shade200,
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 18,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
      ),
    );
  }
}

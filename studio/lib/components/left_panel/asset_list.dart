// The scrollable asset list. Reads from AssetsController and writes
// back through addAsset/updateAsset/remove. Tapping the "+" tile or
// a row's modify button opens the AssetEditorDialog; on save the
// controller is mutated and the list rebuilds.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/studio_state/assets_controller.dart';
import '../../state/studio_state/studio_asset.dart';
import 'add_asset_tile.dart';
import 'asset_editor_dialog.dart';
import 'asset_tile.dart';

class AssetList extends StatelessWidget {
  const AssetList({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AssetsController>();
    final assets = controller.assets;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      itemCount: assets.length + 1, // +1 for the "+" tile
      separatorBuilder: (_, __) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        if (index == assets.length) {
          return AddAssetTile(
            onTap: () => _openEditor(context, controller, initial: null),
          );
        }
        final a = assets[index];
        return AssetTile(
          asset: a,
          onModify: () => _openEditor(context, controller, initial: a),
          onDelete: () => controller.remove(a.id),
        );
      },
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    AssetsController controller, {
    required StudioAsset? initial,
  }) async {
    final result = await showDialog<AssetEditorResult>(
      context: context,
      builder: (_) => AssetEditorDialog(initial: initial),
    );
    if (result == null) return;
    if (initial == null) {
      controller.addAsset(
        name: result.name,
        label: result.label,
        description: result.description,
        filePath: result.filePath,
        width: result.width,
        height: result.height,
      );
    } else {
      controller.updateAsset(
        initial.id,
        name: result.name,
        label: result.label,
        description: result.description,
        filePath: result.filePath,
        width: result.width,
        height: result.height,
      );
    }
  }
}

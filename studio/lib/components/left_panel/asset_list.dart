// The scrollable asset list. Reads from AssetsController and writes
// back through add/remove. The "+ Add asset" tile is always the last
// item in the list.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/studio_state/assets_controller.dart';
import 'add_asset_tile.dart';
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
          return AddAssetTile(onTap: controller.add);
        }
        final a = assets[index];
        return AssetTile(
          asset: a,
          onDelete: () => controller.remove(a.id),
        );
      },
    );
  }
}

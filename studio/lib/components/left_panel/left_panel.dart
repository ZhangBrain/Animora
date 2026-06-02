// Left rail: pinned PromptSection at the top, scrollable AssetList
// underneath, separated by a thin "Assets" header with a count badge.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/studio_state/assets_controller.dart';
import 'asset_list.dart';
import 'prompt_section.dart';

class LeftPanel extends StatelessWidget {
  final TextEditingController promptController;
  final VoidCallback onGenerate;

  const LeftPanel({
    super.key,
    required this.promptController,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetsController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PromptSection(
          promptController: promptController,
          onGenerate: onGenerate,
        ),
        const Divider(height: 1, thickness: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Text('Assets', style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              Text(
                '${assets.count}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
              ),
            ],
          ),
        ),
        const Expanded(child: AssetList()),
      ],
    );
  }
}

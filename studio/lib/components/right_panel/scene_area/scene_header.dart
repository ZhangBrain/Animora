// Header strip above the scene canvas. Shows "Scene" + a horizontal
// scrollable list of ChoiceChips (one per scene) and the duration of
// the currently selected scene.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/studio_state/document_controller.dart';

class SceneHeader extends StatelessWidget {
  const SceneHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final doc = context.watch<DocumentController>();
    final scenes = doc.scenes;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Text('Scene', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(width: 10),
          if (scenes.isEmpty)
            Text(
              '—',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
            )
          else
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < scenes.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            scenes[i]['name'] as String? ?? 'Scene ${i + 1}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          selected: doc.selectedSceneId == scenes[i]['id'],
                          onSelected: (_) =>
                              doc.selectScene(scenes[i]['id'] as String?),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (doc.selectedScene != null)
            Text(
              'dur ${doc.selectedScene!['duration']}s',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
            ),
        ],
      ),
    );
  }
}

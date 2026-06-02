// Renders the currently selected scene as a fixed-aspect-ratio canvas
// (defaults to 9:16) with the scene's objects stacked on top. Tapping
// an object selects it.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/studio_state/document_controller.dart';
import 'empty_scene.dart';
import 'object_widget.dart';

class SceneCanvas extends StatelessWidget {
  const SceneCanvas({super.key});

  @override
  Widget build(BuildContext context) {
    final doc = context.watch<DocumentController>();
    final scene = doc.selectedScene;
    if (scene == null) return const EmptyScene();

    final canvas =
        (doc.plan!['canvas'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    final aspectW = (canvas['width'] as num?)?.toDouble() ?? 1080.0;
    final aspectH = (canvas['height'] as num?)?.toDouble() ?? 1920.0;
    final bg = (canvas['backgroundColor'] as String?) ?? '#0F172A';

    return Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.all(16),
      alignment: Alignment.center,
      child: AspectRatio(
        aspectRatio: aspectW / aspectH,
        child: Container(
          decoration: BoxDecoration(
            color: _parseHexColor(bg),
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(4),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scaleX = constraints.maxWidth / aspectW;
                final scaleY = constraints.maxHeight / aspectH;
                return Stack(
                  children: [
                    for (final obj in (scene['objects'] as List? ?? const [])
                        .whereType<Map>())
                      ObjectWidget(
                        obj: Map<String, dynamic>.from(obj),
                        scaleX: scaleX,
                        scaleY: scaleY,
                        selected: doc.selectedObjectId == obj['id'],
                        onTap: () => doc.selectObject(obj['id'] as String?),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Color _parseHexColor(String hex) {
    var s = hex.replaceFirst('#', '');
    if (s.length == 6) s = 'FF$s';
    return Color(int.parse(s, radix: 16));
  }
}

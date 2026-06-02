// Renders the currently selected scene as a fixed-aspect-ratio Flame
// canvas (defaults to 9:16) with the scene's objects stacked inside a
// GameWidget. The actual rendering tree lives in SceneGame — this widget
// is just the shell that builds the GameWidget on every rebuild.

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/studio_state/document_controller.dart';
import 'empty_scene.dart';
import 'scene_game.dart';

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
    final bg = _parseHexColor(
      (canvas['backgroundColor'] as String?) ?? '#0F172A',
    );

    return Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.all(16),
      alignment: Alignment.center,
      child: AspectRatio(
        aspectRatio: aspectW / aspectH,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: GameWidget(
            game: SceneGame(
              scene: scene,
              bgColor: bg,
              selectedObjectId: doc.selectedObjectId,
              dimensions: Vector2(aspectW, aspectH),
              onObjectTap: (id) => doc.selectObject(id),
            ),
          ),
        ),
      ),
    );
  }

  static Color _parseHexColor(String hex) {
    var s = hex.replaceFirst('#', '');
    if (s.length == 6) s = 'FF$s';
    return Color(int.parse(s, radix: 16));
  }
}

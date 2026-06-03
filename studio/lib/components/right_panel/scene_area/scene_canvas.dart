// Renders the currently selected scene as a fixed-aspect-ratio Flame
// canvas (defaults to 16:9 / 1920×1080 design units) with the scene's
// objects stacked inside a GameWidget. The actual rendering tree lives
// in SceneGame — this widget is just the shell that builds the
// GameWidget on every rebuild.
//
// The design size is 1920×1080 regardless of plan contents: the
// AspectRatio widget scales that to whatever width the parent column
// gives it. When a plan arrives with its own canvas dimensions, those
// override the defaults.
//
// Always renders — even before a plan is loaded, the user sees the
// dark background at the default 16:9 ratio, so the canvas is never
// a surprise when the first plan arrives.

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/studio_state/document_controller.dart';
import 'scene_game.dart';

class SceneCanvas extends StatelessWidget {
  const SceneCanvas({super.key});

  static const double _defaultWidth = 1920;
  static const double _defaultHeight = 1080;
  static const String _defaultBackground = '#0F172A';

  @override
  Widget build(BuildContext context) {
    final doc = context.watch<DocumentController>();
    final plan = doc.plan;
    final scene = doc.selectedScene ?? const <String, dynamic>{};
    final canvas = (plan?['canvas'] as Map?)?.cast<String, dynamic>();
    final aspectW = (canvas?['width'] as num?)?.toDouble() ?? _defaultWidth;
    final aspectH = (canvas?['height'] as num?)?.toDouble() ?? _defaultHeight;
    final bg = _parseHexColor(
      (canvas?['backgroundColor'] as String?) ?? _defaultBackground,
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
              timeline: (plan?['timeline'] as List?) ?? const [],
              onObjectTap: (id) => doc.selectObject(id),
              onSequenceReady: (seq) => doc.setSequence(seq),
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

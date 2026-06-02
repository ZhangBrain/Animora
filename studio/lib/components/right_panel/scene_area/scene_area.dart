// Top 2/3 of the right panel. Owns the scene header (chip strip) and
// the canvas (or an empty placeholder if no plan is loaded yet).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/studio_state/document_controller.dart';
import 'empty_scene.dart';
import 'scene_canvas.dart';
import 'scene_header.dart';

class SceneArea extends StatelessWidget {
  const SceneArea({super.key});

  @override
  Widget build(BuildContext context) {
    final hasPlan = context.watch<DocumentController>().hasPlan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SceneHeader(),
        Expanded(
          child: hasPlan ? const SceneCanvas() : const EmptyScene(),
        ),
      ],
    );
  }
}

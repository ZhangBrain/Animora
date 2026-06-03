// Top 2/3 of the right panel. Owns the scene header (chip strip) and
// stacks the canvas + timeline vertically. Both canvas and timeline
// render unconditionally — when no plan is loaded, SceneCanvas shows
// the default 16:9 background and SceneTimeline shows a default
// 10-second track with tick marks. This keeps the right panel from
// shifting around when the first plan arrives.

import 'package:flutter/material.dart';

import 'scene_canvas.dart';
import 'scene_header.dart';
import 'scene_timeline.dart';

class SceneArea extends StatelessWidget {
  const SceneArea({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SceneHeader(),
        const Expanded(child: SceneCanvas()),
        const SceneTimeline(),
      ],
    );
  }
}

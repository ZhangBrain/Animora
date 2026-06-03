// Flutter shell that hosts the SceneTimelineGame. Reads the
// DocumentController for the current plan's total duration and timeline
// and rebuilds the GameWidget (and its game) on every change. Sits
// directly below the SceneCanvas inside SceneArea.
//
// Always renders — when there's no plan, the track and tick marks
// are still drawn (against a default 10s duration) so the user can
// see the timeline structure from the start. Action dots only appear
// once a plan with timeline entries is loaded.
//
// No controls yet (no playhead, no scrub). The dots are read-only
// markers — adding a playhead + tap-to-seek is a follow-up.

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/studio_state/document_controller.dart';
import 'scene_timeline_game.dart';

class SceneTimeline extends StatelessWidget {
  const SceneTimeline({super.key});

  /// Matches the default `ProjectSpec.duration` in HomeScreen. Shown
  /// until a plan arrives with its own `canvas.duration`.
  static const double _defaultDurationSeconds = 10;

  @override
  Widget build(BuildContext context) {
    final doc = context.watch<DocumentController>();
    final plan = doc.plan;
    final canvas = (plan?['canvas'] as Map?)?.cast<String, dynamic>();
    final totalDuration =
        (canvas?['duration'] as num?)?.toDouble() ?? _defaultDurationSeconds;
    final timeline = (plan?['timeline'] as List?)
            ?.whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList() ??
        const <Map<String, dynamic>>[];

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: GameWidget(
        game: SceneTimelineGame(
          totalDuration: totalDuration,
          timeline: timeline,
        ),
      ),
    );
  }
}

// Flame game that renders the timeline control below the scene canvas.
//
// World coordinates: x = seconds (0..totalDuration), y = 1 unit. The
// FixedResolutionViewport scales that to the widget's pixel size, so
// layout uses world units (e.g. x=5 means 5 seconds) and the viewfinder
// handles the pixel mapping for free.
//
// What it draws, top to bottom:
//   - track bar (thin horizontal line through the middle of the world)
//   - tick marks every 5 seconds (a vertical bar + a "Ns" label below)
//   - one dot per timeline entry at the entry's `at` time
//
// The game is rebuilt from scratch on every DocumentController change —
// same pattern as SceneGame, since the data set is small and rebuilds
// are cheap. No interaction yet; the dots are read-only markers. A
// future playhead + tap-to-seek is a follow-up.

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart';

class SceneTimelineGame extends FlameGame {
  SceneTimelineGame({
    required this.totalDuration,
    required this.timeline,
  });

  /// Total animation duration in seconds. The world's x-axis goes from
  /// 0 to this value, so a tick labelled "5s" lands at world x = 5.
  final double totalDuration;

  /// Raw timeline entries (each a `Map<String, dynamic>`) — same shape
  /// as `plan['timeline']`. We only read `at` and `action`; the full
  /// action body isn't needed for display.
  final List<Map<String, dynamic>> timeline;

  @override
  Color backgroundColor() => const Color(0xFFF1F5F9);

  @override
  Future<void> onLoad() async {
    // 1-unit-tall world; viewfinder centers on (totalDuration/2, 0.5).
    final viewport = FixedResolutionViewport(
      resolution: Vector2(totalDuration, 1),
    );
    final camera = CameraComponent(
      viewport: viewport,
      viewfinder: Viewfinder()..zoom = 1.0,
    );
    camera.viewfinder.position = Vector2(totalDuration / 2, 0.5);
    this.camera = camera;

    world.add(_TrackBar(width: totalDuration));

    // Ticks at 0s, then every 5s, plus the final second if it isn't
    // already on a 5s boundary.
    final tickSeconds = <double>[0];
    for (var s = 5.0; s < totalDuration; s += 5.0) {
      tickSeconds.add(s);
    }
    if (tickSeconds.last < totalDuration) {
      tickSeconds.add(totalDuration);
    }
    for (final s in tickSeconds) {
      world.add(_TickMark(seconds: s));
    }

    // One dot per action. Camera actions are skipped — the camera is
    // a singleton, not a node, and would render without a target
    // anyway. Scene actions (load/remove) get a distinct color so the
    // eye can pick out "lifecycle" events at a glance.
    for (final entry in timeline) {
      final at = _readAt(entry);
      if (at == null) continue;
      final action = entry['action'] as String?;
      if (action == 'cameraZoom') continue;
      world.add(_ActionDot(seconds: at, action: action));
    }
  }

  static double? _readAt(Map<String, dynamic> entry) {
    final v = entry['at'] ?? entry['startAt'] ?? entry['startTime'];
    if (v is num) return v.toDouble();
    return null;
  }
}

/// Thin horizontal bar that runs the full width of the world. Sits at
/// the vertical middle so ticks can extend above it and labels can sit
/// below it without overlapping.
class _TrackBar extends PositionComponent {
  _TrackBar({required double width})
      : super(
          position: Vector2.zero(),
          size: Vector2(width, 0.04),
          anchor: Anchor.topLeft,
        );

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFFCBD5E1);
    canvas.drawRect(size.toRect(), paint);
  }
}

/// Vertical tick at `seconds` with a "Ns" label below it. The tick
/// reaches down to the track bar; the label sits below the track so
/// it doesn't crowd neighboring ticks.
class _TickMark extends PositionComponent {
  _TickMark({required this.seconds})
      : super(
          position: Vector2(seconds, 0.18),
          size: Vector2(0.003, 0.32),
          anchor: Anchor.topCenter,
        );

  final double seconds;

  static final TextPaint _labelRenderer = TextPaint(
    style: TextStyle(
      color: const Color(0xFF475569),
      fontSize: 0.16,
      fontWeight: FontWeight.w500,
    ),
  );

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFF94A3B8);
    // Anchor is topCenter, so the rect's left edge is at -size.x/2.
    canvas.drawRect(
      Rect.fromLTWH(-size.x / 2, 0, size.x, size.y),
      paint,
    );
    _labelRenderer.render(
      canvas,
      '${_formatSeconds(seconds)}s',
      Vector2(0, 0.42),
      anchor: Anchor.topCenter,
    );
  }

  static String _formatSeconds(double s) {
    if (s == s.roundToDouble()) return s.toInt().toString();
    return s.toStringAsFixed(1);
  }
}

/// Small filled circle at the time the action fires. Color hints at
/// the action's branch so load/remove stand out from the regular node
/// effects. A darker outline keeps overlapping dots readable.
class _ActionDot extends PositionComponent {
  _ActionDot({required this.seconds, this.action})
      : super(
          position: Vector2(seconds, 0.5),
          size: Vector2(0.06, 0.06),
          anchor: Anchor.center,
        );

  final double seconds;
  final String? action;

  static const _nodeColor = Color(0xFFF59E0B);
  static const _nodeOutline = Color(0xFFB45309);
  static const _sceneColor = Color(0xFF10B981);
  static const _sceneOutline = Color(0xFF047857);

  bool get _isSceneAction => action == 'load' || action == 'remove';

  @override
  void render(Canvas canvas) {
    final fill = Paint()..color = _isSceneAction ? _sceneColor : _nodeColor;
    final outline = Paint()
      ..color = _isSceneAction ? _sceneOutline : _nodeOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.008;
    final r = size.x / 2;
    canvas.drawCircle(Offset.zero, r, fill);
    canvas.drawCircle(Offset.zero, r, outline);
  }
}

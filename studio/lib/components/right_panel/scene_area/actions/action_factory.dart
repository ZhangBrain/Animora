// Maps a single AnimationDSL timeline entry to the right concrete
// AnimoraAction. Returns null for unknown action names so callers can
// log and skip without a try/catch on every timeline entry.

import 'animora_action.dart';
import 'bounce_action.dart';
import 'camera_zoom_action.dart';
import 'fade_action.dart';
import 'lifecycle_action.dart';
import 'move_action.dart';
import 'rotate_action.dart';
import 'scale_action.dart';
import 'slide_action.dart';
import 'typewriter_action.dart';

class ActionFactory {
  /// Returns null when the action name isn't recognized. Common fields
  /// (duration, easing, targetId) are read here; action-specific fields
  /// (toX/toY, direction, etc.) are read in the per-action branch.
  static AnimoraAction? fromDsl(Map<String, dynamic> entry) {
    final name = entry['action'] as String?;
    if (name == null) return null;
    final duration = _readDouble(entry['duration'], fallback: 0.5);
    final easing = (entry['easing'] as String?) ?? 'easeInOut';

    switch (name) {
      case 'fadeIn':
        return FadeInAction(duration: duration, easing: easing);
      case 'fadeOut':
        return FadeOutAction(duration: duration, easing: easing);
      case 'moveTo':
        return MoveToAction(
          duration: duration,
          toX: _readDouble(entry['toX'], fallback: 0),
          toY: _readDouble(entry['toY'], fallback: 0),
          easing: easing,
        );
      case 'scaleTo':
        return ScaleToAction(
          duration: duration,
          factor: _readDouble(entry['factor'], fallback: 1.0),
          easing: easing,
        );
      case 'rotateTo':
        return RotateToAction(
          duration: duration,
          degrees: _readDouble(entry['degrees'], fallback: 0),
          easing: easing,
        );
      case 'slideIn':
        return SlideInAction(
          duration: duration,
          direction: (entry['direction'] as String?) ?? 'left',
          distance: _readDouble(entry['distance'], fallback: 100),
          easing: easing,
        );
      case 'slideOut':
        return SlideOutAction(
          duration: duration,
          direction: (entry['direction'] as String?) ?? 'left',
          distance: _readDouble(entry['distance'], fallback: 100),
          easing: easing,
        );
      case 'typewriter':
        return TypewriterAction(duration: duration, easing: easing);
      case 'load':
        return LoadAction(duration: duration, easing: easing);
      case 'remove':
        return RemoveAction(duration: duration, easing: easing);
      case 'bounce':
        return BounceAction(
          duration: duration,
          amplitude: _readDouble(entry['amplitude'], fallback: 20),
          period: _readDouble(entry['period'], fallback: 0.5),
          decay: _readDouble(entry['decay'], fallback: 4.0),
          easing: easing,
        );
      case 'cameraZoom':
        return CameraZoomAction(
          duration: duration,
          targetZoom: _readDouble(entry['zoom'], fallback: 1.0),
          easing: easing,
        );
      default:
        return null;
    }
  }

  static double _readDouble(dynamic v, {required double fallback}) {
    if (v is num) return v.toDouble();
    return fallback;
  }
}

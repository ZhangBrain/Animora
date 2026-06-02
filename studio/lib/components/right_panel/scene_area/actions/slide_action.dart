// Slide in / out — moves a node in from outside the canvas (`slideIn`)
// or out beyond its declared position (`slideOut`). The direction +
// distance pair from the DSL is converted to a Vector2 offset in canvas
// units and applied via MoveToEffect (in) or MoveByEffect (out).

import 'package:flame/components.dart';
import 'package:flame/effects.dart';

import '../nodes/base_node.dart';
import 'animora_action.dart';
import 'easing.dart';

class SlideInAction extends NodeAnimoraAction {
  final String direction;
  final double distance;

  SlideInAction({
    required super.duration,
    required this.direction,
    required this.distance,
    super.easing,
  });

  @override
  String get name => 'slideIn';

  @override
  Effect effectFor(BaseNode target) {
    final offset = _offsetFor(direction, distance);
    final start = target.position.clone() + offset;
    final dest = target.position.clone();
    // Temporarily snap to start so MoveToEffect animates into place.
    final original = target.position.clone();
    target.position = start;
    return MoveToEffect(
      dest,
      EffectController(duration: duration, curve: curveFor(easing)),
      target: target,
      onComplete: () {
        // Ensure final position is the declared one even if user changed
        // it during the animation.
        target.position = original;
      },
    );
  }
}

class SlideOutAction extends NodeAnimoraAction {
  final String direction;
  final double distance;

  SlideOutAction({
    required super.duration,
    required this.direction,
    required this.distance,
    super.easing,
  });

  @override
  String get name => 'slideOut';

  @override
  Effect effectFor(BaseNode target) {
    return MoveByEffect(
      _offsetFor(direction, distance),
      EffectController(duration: duration, curve: curveFor(easing)),
      target: target,
    );
  }
}

Vector2 _offsetFor(String direction, double distance) {
  switch (direction) {
    case 'left':
      return Vector2(-distance, 0);
    case 'right':
      return Vector2(distance, 0);
    case 'up':
      return Vector2(0, -distance);
    case 'down':
      return Vector2(0, distance);
    default:
      return Vector2.zero();
  }
}

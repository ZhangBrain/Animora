// MoveTo — slides a node from its current position to (toX, toY) over
// `duration` seconds. DSL values are in canvas units.

import 'package:flame/components.dart';
import 'package:flame/effects.dart';

import '../nodes/base_node.dart';
import 'animora_action.dart';
import 'easing.dart';

class MoveToAction extends NodeAnimoraAction {
  final double toX;
  final double toY;

  MoveToAction({
    required super.duration,
    required this.toX,
    required this.toY,
    super.easing,
  });

  @override
  String get name => 'moveTo';

  @override
  Effect effectFor(BaseNode target) {
    return MoveToEffect(
      Vector2(toX, toY),
      EffectController(duration: duration, curve: curveFor(easing)),
      target: target,
    );
  }
}

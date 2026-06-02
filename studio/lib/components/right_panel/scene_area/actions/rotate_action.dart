// RotateTo — sets a node's absolute rotation in degrees. The DSL
// expresses rotation in degrees; we convert to radians here so all
// downstream code stays in Flame's native unit.

import 'dart:math' as math;

import 'package:flame/effects.dart';

import '../nodes/base_node.dart';
import 'animora_action.dart';
import 'easing.dart';

class RotateToAction extends NodeAnimoraAction {
  final double degrees;

  RotateToAction({
    required super.duration,
    required this.degrees,
    super.easing,
  });

  @override
  String get name => 'rotateTo';

  @override
  Effect effectFor(BaseNode target) {
    return RotateEffect.to(
      degrees * math.pi / 180.0,
      EffectController(duration: duration, curve: curveFor(easing)),
    );
  }
}

// ScaleTo — sets a node's uniform scale to `factor` over `duration`
// seconds. DSL only supports a single scalar; we apply it to both axes.

import 'package:flame/components.dart';
import 'package:flame/effects.dart';

import '../nodes/base_node.dart';
import 'animora_action.dart';
import 'easing.dart';

class ScaleToAction extends NodeAnimoraAction {
  final double factor;

  ScaleToAction({
    required super.duration,
    required this.factor,
    super.easing,
  });

  @override
  String get name => 'scaleTo';

  @override
  Effect effectFor(BaseNode target) {
    return ScaleEffect.to(
      Vector2.all(factor),
      EffectController(duration: duration, curve: curveFor(easing)),
      onComplete: () {},
    );
  }
}

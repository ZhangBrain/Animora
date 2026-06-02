// Bounce — applies a damped sine wave to a node's y-position over
// `duration` seconds. The node's declared position is treated as the
// resting point; the effect adds a positive/negative vertical offset
// on top of it.
//
// Formula: y_offset = amplitude * sin(2π·t/period) * exp(-decay·t)
//
// where t is normalized progress (0..1). The decay term makes the
// oscillation die out by the end of the animation so the node settles.

import 'dart:math' as math;

import 'package:flame/effects.dart';

import '../nodes/base_node.dart';
import 'animora_action.dart';
import 'easing.dart';

class BounceAction extends NodeAnimoraAction {
  final double amplitude;
  final double period;
  final double decay;

  BounceAction({
    required super.duration,
    this.amplitude = 20.0,
    this.period = 0.5,
    this.decay = 4.0,
    super.easing,
  });

  @override
  String get name => 'bounce';

  @override
  Effect effectFor(BaseNode target) {
    return BounceEffect(
      EffectController(duration: duration, curve: curveFor(easing)),
      target: target,
      amplitude: amplitude,
      period: period,
      decay: decay,
    );
  }
}

class BounceEffect extends Effect {
  BounceEffect(
    super.controller, {
    required this.target,
    required this.amplitude,
    required this.period,
    required this.decay,
  });

  BaseNode target;
  final double amplitude;
  final double period;
  final double decay;

  double _baseY = 0;

  @override
  void onStart() {
    _baseY = target.position.y;
  }

  @override
  void apply(double progress) {
    // Use a small effective period even when the duration is long, so
    // the bounce reads as multiple oscillations rather than one slow
    // wave. The exponential decay still kills it off naturally.
    final seconds = (controller.duration ?? 1.0) * progress;
    final phase = 2 * math.pi * seconds / period;
    final envelope = math.exp(-decay * seconds);
    final offset = amplitude * math.sin(phase) * envelope;
    target.position.y = _baseY + offset;
  }

  @override
  void reset() {
    super.reset();
    target.position.y = _baseY;
  }
}

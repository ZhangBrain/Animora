// Fade in / out — drives a BaseNode's opacity from the current value
// to 1.0 (in) or 0.0 (out) over `duration` seconds.

import 'package:flame/effects.dart';

import '../nodes/base_node.dart';
import 'animora_action.dart';
import 'easing.dart';

class FadeInAction extends NodeAnimoraAction {
  FadeInAction({required super.duration, super.easing});

  @override
  String get name => 'fadeIn';

  @override
  Effect effectFor(BaseNode target) {
    return OpacityEffect.to(
      1.0,
      EffectController(duration: duration, curve: curveFor(easing)),
      target: _OpacityAdapter(target),
    );
  }
}

class FadeOutAction extends NodeAnimoraAction {
  FadeOutAction({required super.duration, super.easing});

  @override
  String get name => 'fadeOut';

  @override
  Effect effectFor(BaseNode target) {
    return OpacityEffect.to(
      0.0,
      EffectController(duration: duration, curve: curveFor(easing)),
      target: _OpacityAdapter(target),
    );
  }
}

/// Bridges BaseNode.opacity to the OpacityProvider interface that
/// Flame's OpacityEffect expects. OpacityEffect applies incremental
/// changes to the target's opacity value.
class _OpacityAdapter implements OpacityProvider {
  _OpacityAdapter(this.node);
  final BaseNode node;

  @override
  double get opacity => node.opacity;

  @override
  set opacity(double value) => node.opacity = value;
}

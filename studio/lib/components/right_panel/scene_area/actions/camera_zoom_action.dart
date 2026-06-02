// CameraZoom — animates the Viewfinder's `zoom` value from the current
// level to a target multiplier over `duration` seconds. We don't have
// a built-in Flame effect for this, so we implement a custom Effect
// that drives `viewfinder.zoom` directly each tick.

import 'package:flame/camera.dart';
import 'package:flame/effects.dart';

import 'animora_action.dart';
import 'easing.dart';

class CameraZoomAction extends CameraAnimoraAction {
  final double targetZoom;

  CameraZoomAction({
    required super.duration,
    required this.targetZoom,
    super.easing,
  });

  @override
  String get name => 'cameraZoom';

  @override
  Effect effectFor(Viewfinder camera) {
    return CameraZoomEffect(
      EffectController(duration: duration, curve: curveFor(easing)),
      target: camera,
      targetZoom: targetZoom,
    );
  }
}

class CameraZoomEffect extends Effect {
  CameraZoomEffect(
    super.controller, {
    required this.target,
    required this.targetZoom,
  });

  final Viewfinder target;
  final double targetZoom;
  double _startZoom = 1.0;

  @override
  void onStart() {
    _startZoom = target.zoom;
  }

  @override
  void apply(double progress) {
    target.zoom = _startZoom + (targetZoom - _startZoom) * progress;
  }

  @override
  void reset() {
    super.reset();
    target.zoom = _startZoom;
  }
}

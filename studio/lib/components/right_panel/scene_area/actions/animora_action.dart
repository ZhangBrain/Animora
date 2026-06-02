// Base hierarchy for the 10 timeline actions the AnimationDSL defines.
//
// AnimoraAction is the umbrella class. Two concrete branches:
//
//   NodeAnimoraAction    — drives a BaseNode (e.g. fade, move, typewriter)
//   CameraAnimoraAction  — drives the Viewfinder (e.g. cameraZoom)
//
// Each concrete action is a value class that knows how to build the
// Flame `Effect` it will apply to its target. A future TimelinePlayer
// will iterate the timeline and call `effectFor(target)` on each
// action; the action itself never mutates state.

import 'package:flame/camera.dart';
import 'package:flame/effects.dart';

import '../nodes/base_node.dart';

abstract class AnimoraAction {
  final double duration;
  final String easing;

  AnimoraAction({required this.duration, this.easing = 'easeInOut'});

  String get name;
}

abstract class NodeAnimoraAction extends AnimoraAction {
  NodeAnimoraAction({required super.duration, super.easing});

  Effect effectFor(BaseNode target);
}

abstract class CameraAnimoraAction extends AnimoraAction {
  CameraAnimoraAction({required super.duration, super.easing});

  Effect effectFor(Viewfinder camera);
}

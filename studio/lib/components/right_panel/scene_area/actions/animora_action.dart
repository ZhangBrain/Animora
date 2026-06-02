// Base hierarchy for the 10 timeline actions the AnimationDSL defines.
//
// AnimoraAction is the umbrella class. Three concrete branches:
//
//   NodeAnimoraAction     — drives a BaseNode via a Flame Effect
//                           (e.g. fade, move, typewriter, bounce)
//   CameraAnimoraAction   — drives the Viewfinder via a Flame Effect
//                           (e.g. cameraZoom)
//   SceneAnimoraAction    — mutates the scene's component tree
//                           (e.g. load, remove) at the scheduled time.
//
// Each concrete action is a value class that knows how to apply itself
// to its target. Node/Camera actions return a Flame `Effect`; scene
// actions take a `run(world, target)` callback that the sequence
// invokes once at the entry's startAt.

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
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

/// Scene-level actions don't have a meaningful "Effect" to apply — they
/// restructure the world (add a node, remove a node). The sequence
/// dispatches to `run(world, target)` once at the entry's startAt.
abstract class SceneAnimoraAction extends AnimoraAction {
  SceneAnimoraAction({required super.duration, super.easing});

  void run(Component world, BaseNode target);
}

// Lifecycle actions — add/remove a node to/from the scene's world.
// Distinct from NodeAnimoraAction because they don't drive a node's
// own state (position/opacity/...) and don't have a duration-based
// Effect to attach; they just mutate the component tree at the
// scheduled time.
//
//   LoadAction    — adds the target to the world if it isn't already
//                   attached. No-op when the target is already parented.
//   RemoveAction  — removes the target from its parent. No-op if the
//                   target has no parent.

import 'package:flame/components.dart';

import '../nodes/base_node.dart';
import 'animora_action.dart';

class LoadAction extends SceneAnimoraAction {
  LoadAction({required super.duration, super.easing});

  @override
  String get name => 'load';

  @override
  void run(Component world, BaseNode target) {
    if (target.parent == null) {
      world.add(target);
    }
  }
}

class RemoveAction extends SceneAnimoraAction {
  RemoveAction({required super.duration, super.easing});

  @override
  String get name => 'remove';

  @override
  void run(Component world, BaseNode target) {
    target.removeFromParent();
  }
}

// Flame game that hosts the scene's BaseNodes. The whole game is
// rebuilt on every DocumentController change (scene swap, selection
// change, property edit). For 3-5 components this is cheap; future
// optimization can keep the game alive and patch individual nodes.
//
// The camera uses a FixedResolutionViewport matching the DSL canvas
// size, so world coordinates ARE the DSL coordinates. The Viewfinder
// then scales that logical view to whatever pixel size the GameWidget
// gets from the outer AspectRatio.
//
// Once all BaseNodes are in the world, onLoad also builds the
// runtime ActionSequence for the plan's timeline and hands it back
// to the caller via `onSequenceReady`. The caller (SceneCanvas) pushes
// it into DocumentController so a future play button can attach it
// to a world to start playback. The sequence is built without a
// world reference — it's resolved from `parent` at play time, so it
// stays valid across SceneGame rebuilds.

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart' show Color;

import 'actions/sequence.dart';
import 'nodes/background_node.dart';
import 'nodes/base_node.dart';
import 'nodes/node_factory.dart';

class SceneGame extends FlameGame with TapCallbacks {
  SceneGame({
    required this.scene,
    required this.bgColor,
    required this.onObjectTap,
    this.selectedObjectId,
    required this.dimensions,
    this.timeline = const [],
    this.onSequenceReady,
  });

  final Map<String, dynamic> scene;
  final Color bgColor;
  final void Function(String? id) onObjectTap;
  final String? selectedObjectId;
  final Vector2 dimensions;

  /// Raw timeline entries from `plan['timeline']`. Used to build the
  /// ActionSequence once all BaseNodes are in the world.
  final List<dynamic> timeline;

  /// Fires once per onLoad, after the sequence is built. Receives
  /// `null` if the timeline is empty or all entries are unresolvable
  /// (unknown action / unknown targetId).
  final void Function(ActionSequence? sequence)? onSequenceReady;

  @override
  Color backgroundColor() => bgColor;

  @override
  Future<void> onLoad() async {
    // Swap the default MaxViewport for a FixedResolutionViewport so
    // world coordinates match the DSL canvas.
    final viewport = FixedResolutionViewport(resolution: dimensions);
    final camera = CameraComponent(
      viewport: viewport,
      viewfinder: Viewfinder()..zoom = 1.0,
    );
    camera.viewfinder.position = dimensions / 2;
    this.camera = camera;

    // Solid background rect the same size as the canvas, so the grey
    // mat behind the GameWidget doesn't show through. Added first so
    // every other node renders on top of it.
    world.add(BackgroundNode(size: dimensions, color: bgColor));

    for (final raw in (scene['objects'] as List? ?? const [])
        .whereType<Map>()) {
      final obj = Map<String, dynamic>.from(raw);
      final node = NodeFactory.fromDsl(obj);
      node.selected = node.id.isNotEmpty && node.id == selectedObjectId;
      world.add(node);
    }

    _buildAndHandOffSequence();
  }

  void _buildAndHandOffSequence() {
    final nodesById = <String, BaseNode>{};
    for (final child in world.children) {
      if (child is BaseNode) {
        nodesById[child.id] = child;
      }
    }
    final sequence = actionSequenceFromDsl(
      timeline: timeline,
      nodesById: nodesById,
    );
    onSequenceReady?.call(sequence);
  }

  @override
  void onTapDown(TapDownEvent event) {
    // Walk the components at the tap point from top to bottom (reversed
    // because componentsAtPoint returns back-to-front) and return the
    // first BaseNode we find.
    final hits = componentsAtPoint(event.canvasPosition).toList();
    for (final c in hits.reversed) {
      if (c is BaseNode) {
        onObjectTap(c.id);
        return;
      }
    }
    // Empty area tap — clear selection.
    onObjectTap(null);
  }
}

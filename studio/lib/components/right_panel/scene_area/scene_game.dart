// Flame game that hosts the scene's BaseNodes. The whole game is
// rebuilt on every DocumentController change (scene swap, selection
// change, property edit). For 3-5 components this is cheap; future
// optimization can keep the game alive and patch individual nodes.
//
// The camera uses a FixedResolutionViewport matching the DSL canvas
// size, so world coordinates ARE the DSL coordinates. The Viewfinder
// then scales that logical view to whatever pixel size the GameWidget
// gets from the outer AspectRatio.

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart' show Color;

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
  });

  final Map<String, dynamic> scene;
  final Color bgColor;
  final void Function(String? id) onObjectTap;
  final String? selectedObjectId;
  final Vector2 dimensions;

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

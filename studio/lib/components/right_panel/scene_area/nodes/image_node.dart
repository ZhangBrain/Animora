// Renders an `image` object as an indigo placeholder rectangle with a
// white inner frame. We don't have real asset bytes yet, so this matches
// the visual treatment that the old ObjectWidget used, adapted to a
// child-component layout that composes with Flame effects.

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'base_node.dart';

class ImageNode extends BaseNode {
  ImageNode({
    required super.id,
    required super.position,
    required super.size,
    super.angle,
    super.opacity,
  }) {
    add(
      RectangleComponent(
        size: size,
        position: Vector2.zero(),
        paint: Paint()..color = const Color(0xFF7986CB),
      ),
    );
    // Inner white "photo" frame so the placeholder reads as an image
    // rather than a solid block.
    final inset = (size.x + size.y) / 12;
    if (inset > 0 && size.x > inset * 2 && size.y > inset * 2) {
      add(
        RectangleComponent(
          size: Vector2(size.x - inset * 2, size.y - inset * 2),
          position: Vector2(inset, inset),
          paint: Paint()..color = const Color(0xFFE8EAF6),
        ),
      );
    }
  }
}

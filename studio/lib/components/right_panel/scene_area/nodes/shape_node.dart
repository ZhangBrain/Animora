// Renders a `shape` object as a solid rounded rectangle. The color is
// read from the DSL `content` field as a hex string (e.g. "#14B8A6"),
// matching the old ObjectWidget behavior.

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'base_node.dart';

class ShapeNode extends BaseNode {
  ShapeNode({
    required super.id,
    required super.position,
    required super.size,
    String? color,
    super.angle,
    super.opacity,
  }) {
    final colorValue = _parseColor(color) ?? const Color(0xFF14B8A6);
    add(
      RectangleComponent(
        size: size,
        position: Vector2.zero(),
        paint: Paint()..color = colorValue,
      ),
    );
  }

  static Color? _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    var s = hex.replaceFirst('#', '');
    if (s.length == 6) s = 'FF$s';
    try {
      return Color(int.parse(s, radix: 16));
    } catch (_) {
      return null;
    }
  }
}

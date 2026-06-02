// Maps a single AnimationDSL object map to the right typed BaseNode
// subclass. Centralizes the "what type is this?" switch so individual
// node classes don't have to know about each other.

import 'package:flame/components.dart';

import 'base_node.dart';
import 'image_node.dart';
import 'shape_node.dart';
import 'text_node.dart';

class NodeFactory {
  static BaseNode fromDsl(Map<String, dynamic> obj) {
    final id = obj['id'] as String? ?? '';
    final pos = _readVec(obj, 'position');
    final size = _readVec(obj, 'size', fallback: Vector2(100, 60));
    final angle = _readAngle(obj['rotation']);
    final opacity = _readDouble(obj['opacity'], fallback: 1.0);
    final type = obj['type'] as String? ?? 'shape';

    switch (type) {
      case 'text':
        final style =
            (obj['style'] as Map?)?.cast<String, dynamic>() ??
                const <String, dynamic>{};
        return TextNode(
          id: id,
          position: pos,
          size: size,
          content: (obj['content'] as String?) ?? '',
          color: style['color'] as String?,
          fontSize: _readDouble(style['fontSize'], fallback: 24),
          fontWeight: style['fontWeight'] as String?,
          align: style['align'] as String?,
          angle: angle,
          opacity: opacity,
        );
      case 'image':
        return ImageNode(
          id: id,
          position: pos,
          size: size,
          angle: angle,
          opacity: opacity,
        );
      default: // shape
        return ShapeNode(
          id: id,
          position: pos,
          size: size,
          color: obj['content'] as String?,
          angle: angle,
          opacity: opacity,
        );
    }
  }

  static Vector2 _readVec(
    Map<String, dynamic> obj,
    String path, {
    Vector2? fallback,
  }) {
    final map = (obj[path] as Map?)?.cast<String, dynamic>();
    if (map == null) return fallback ?? Vector2.zero();
    return Vector2(
      _readDouble(map['x'], fallback: 0),
      _readDouble(map['y'], fallback: 0),
    );
  }

  static double _readDouble(dynamic v, {required double fallback}) {
    if (v is num) return v.toDouble();
    return fallback;
  }

  // DSL rotation is in degrees; Flame PositionComponent.angle is in
  // radians.
  static double _readAngle(dynamic v) {
    final deg = _readDouble(v, fallback: 0);
    return deg * 3.141592653589793 / 180.0;
  }
}

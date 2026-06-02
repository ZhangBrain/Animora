// The scene's full-canvas background. Lives in front of nothing and
// behind every other node, filling the entire DSL canvas with a solid
// color. Distinct from BaseNode on purpose — the background should
// never be selectable, never carry the amber border, and should not
// participate in timeline actions, so it doesn't share that type's
// surface (id, opacity, selection, transform).

import 'dart:ui';

import 'package:flame/components.dart';

class BackgroundNode extends PositionComponent {
  BackgroundNode({
    required Vector2 size,
    required this.color,
  }) : super(size: size, position: Vector2.zero());

  final Color color;

  @override
  void render(Canvas canvas) {
    canvas.drawRect(
      Offset.zero & size.toSize(),
      Paint()..color = color,
    );
  }
}

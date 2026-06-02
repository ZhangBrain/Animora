// Base class for scene objects rendered as Flame Components. Holds the
// shared fields the DSL exposes (id, position, size, angle, opacity) and
// draws the amber 2px selection border on top of whatever the subclass
// renders. Opacity is applied via Canvas.saveLayer so it composes
// correctly with arbitrary child render trees (RectangleComponent,
// TextComponent, etc.) that don't all implement HasPaint.

import 'dart:ui';

import 'package:flame/components.dart';

abstract class BaseNode extends PositionComponent {
  final String id;
  bool selected;
  double _opacity;

  BaseNode({
    required this.id,
    required Vector2 position,
    required Vector2 size,
    double angle = 0,
    double opacity = 1.0,
  })  : selected = false,
        _opacity = opacity.clamp(0.0, 1.0).toDouble(),
        super(
          position: position,
          size: size,
          angle: angle,
          anchor: Anchor.topLeft,
        );

  double get opacity => _opacity;
  set opacity(double value) {
    _opacity = value.clamp(0.0, 1.0).toDouble();
  }

  static const Color _borderColor = Color(0xFFFFC107);

  @override
  void render(Canvas canvas) {
    canvas.saveLayer(Offset.zero & size.toSize(), Paint()..color = Color.fromRGBO(0, 0, 0, _opacity));
    super.render(canvas);
    if (selected) {
      final paint = Paint()
        ..color = _borderColor
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      canvas.drawRect(size.toRect(), paint);
    }
    canvas.restore();
  }
}

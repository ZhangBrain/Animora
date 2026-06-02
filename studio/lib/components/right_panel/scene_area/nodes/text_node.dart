// Renders a `text` object using Flame's TextComponent. The font size is
// in DSL canvas units (the FixedResolutionViewport in SceneGame will
// scale it down to widget pixels automatically, matching the old
// ObjectWidget's fontSize * scaleX behavior).

import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart';

import 'base_node.dart';

class TextNode extends BaseNode {
  final TextComponent _textComponent;
  final String _fullText;

  TextNode({
    required super.id,
    required super.position,
    required super.size,
    required String content,
    String? color,
    double fontSize = 24,
    String? fontWeight,
    String? align,
    super.angle,
    super.opacity,
  })  : _fullText = content,
        _textComponent = TextComponent(
          text: content,
          textRenderer: _makeRenderer(
            content: content,
            color: color,
            fontSize: fontSize,
            fontWeight: fontWeight,
          ),
          anchor: _anchorFor(align),
          position: Vector2.zero(),
        ) {
    add(_textComponent);
  }

  static TextPaint _makeRenderer({
    required String content,
    String? color,
    required double fontSize,
    String? fontWeight,
  }) {
    final colorValue = _parseColor(color) ?? const Color(0xFFFFFFFF);
    return TextPaint(
      style: TextStyle(
        color: colorValue,
        fontSize: fontSize,
        fontWeight: fontWeight == 'bold' ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  static Anchor _anchorFor(String? align) {
    return switch (align) {
      'left' => Anchor.topLeft,
      'right' => Anchor.topRight,
      _ => Anchor.topCenter,
    };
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

  /// The full text this node will display. Used by TypewriterEffect.
  String get fullText => _fullText;

  /// Replaces the rendered text. The text is snapped back to the full
  /// text on reset.
  void setRevealedText(String revealed) {
    _textComponent.text = revealed;
  }

  /// Returns the underlying TextComponent for cases where callers want
  /// to drive effects on the renderer directly.
  TextComponent get textComponent => _textComponent;
}

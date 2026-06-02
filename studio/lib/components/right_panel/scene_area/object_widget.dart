// Renders a single AnimationDSL object inside the scene canvas. Translates
// pixel coordinates from the DSL into the canvas's actual rendered size
// and shows a tappable hit-area with an amber border when selected.

import 'package:flutter/material.dart';

class ObjectWidget extends StatelessWidget {
  final Map<String, dynamic> obj;
  final double scaleX;
  final double scaleY;
  final bool selected;
  final VoidCallback onTap;

  const ObjectWidget({
    super.key,
    required this.obj,
    required this.scaleX,
    required this.scaleY,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pos = (obj['position'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final size = (obj['size'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final x = ((pos['x'] as num?)?.toDouble() ?? 0) * scaleX;
    final y = ((pos['y'] as num?)?.toDouble() ?? 0) * scaleY;
    final w = ((size['width'] as num?)?.toDouble() ?? 100) * scaleX;
    final h = ((size['height'] as num?)?.toDouble() ?? 60) * scaleY;
    final opacity =
        ((obj['opacity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0);
    final rotation = ((obj['rotation'] as num?)?.toDouble() ?? 0);
    final type = obj['type'] as String? ?? 'shape';

    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: rotation * 3.1415926 / 180,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                border: selected
                    ? Border.all(color: Colors.amber, width: 2)
                    : null,
              ),
              child: _body(type, w, h),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(String type, double w, double h) {
    switch (type) {
      case 'text':
        final style =
            (obj['style'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
        return Container(
          width: w,
          height: h,
          alignment: _alignFor(style['align'] as String?),
          padding: const EdgeInsets.all(2),
          child: Text(
            (obj['content'] as String?) ?? '',
            style: TextStyle(
              color: _parseColor(style['color'] as String?) ?? Colors.white,
              fontSize:
                  ((style['fontSize'] as num?)?.toDouble() ?? 24) *
                      ((scaleX + scaleY) / 2),
              fontWeight: style['fontWeight'] == 'bold'
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        );
      case 'image':
        // No asset bytes available — render an indigo placeholder.
        return Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: Colors.indigo.shade300,
            borderRadius: BorderRadius.circular(2),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.image_outlined,
            color: Colors.indigo.shade50,
            size: (w + h) / 6,
          ),
        );
      default: // shape
        return Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: _parseColor(obj['content'] as String?) ?? Colors.teal,
            borderRadius: BorderRadius.circular(2),
          ),
        );
    }
  }

  Alignment _alignFor(String? align) {
    return switch (align) {
      'left' => Alignment.centerLeft,
      'right' => Alignment.centerRight,
      _ => Alignment.center,
    };
  }

  Color? _parseColor(String? hex) {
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

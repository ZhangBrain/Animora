// The little status indicator on the left of the status bar. Renders
// either a spinner (while connecting) or a solid colored dot.

import 'package:flutter/material.dart';

class StatusDot extends StatelessWidget {
  final Color color;
  final bool spinning;
  final double size;

  const StatusDot({
    super.key,
    required this.color,
    required this.spinning,
    this.size = 10,
  });

  @override
  Widget build(BuildContext context) {
    if (spinning) {
      return SizedBox(
        width: size + 2,
        height: size + 2,
        child: CircularProgressIndicator(strokeWidth: 1.5, color: color),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

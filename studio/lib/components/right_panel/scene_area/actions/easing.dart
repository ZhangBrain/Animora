// Maps the AnimationDSL easing-string vocabulary to Flutter's Curves.
// Centralized here so the action classes don't all carry a copy of the
// same switch.

import 'package:flutter/animation.dart';

Curve curveFor(String easing) {
  switch (easing) {
    case 'easeIn':
      return Curves.easeIn;
    case 'easeOut':
      return Curves.easeOut;
    case 'linear':
      return Curves.linear;
    case 'easeInOut':
    default:
      return Curves.easeInOut;
  }
}

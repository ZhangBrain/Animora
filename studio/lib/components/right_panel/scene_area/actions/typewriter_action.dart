// Typewriter — progressively reveals the text on a TextNode, one
// character at a time, over `duration` seconds. Implemented as a
// custom Effect that mutates the TextNode's rendered text each tick.
//
// The snapshot of the full text is taken when the effect mounts (via
// onMount), and `apply(progress)` is overridden to compute the revealed
// substring from the controller's progress.

import 'package:flame/effects.dart';

import '../nodes/base_node.dart';
import '../nodes/text_node.dart';
import 'animora_action.dart';
import 'easing.dart';

class TypewriterAction extends NodeAnimoraAction {
  TypewriterAction({required super.duration, super.easing});

  @override
  String get name => 'typewriter';

  @override
  Effect effectFor(BaseNode target) {
    return TypewriterEffect(
      EffectController(duration: duration, curve: curveFor(easing)),
      target: target is TextNode ? target : null,
    );
  }
}

class TypewriterEffect extends Effect {
  TypewriterEffect(super.controller, {TextNode? target}) : _target = target;

  TextNode? _target;
  String _fullText = '';
  int _lastRevealed = 0;

  @override
  void onMount() {
    super.onMount();
    final t = _target ?? (parent is TextNode ? parent as TextNode : null);
    if (t != null) {
      _target = t;
      _fullText = t.fullText;
      t.setRevealedText('');
    }
  }

  @override
  void apply(double progress) {
    final t = _target;
    if (t == null) return;
    final total = _fullText.length;
    if (total == 0) {
      if (_lastRevealed != 0) {
        t.setRevealedText('');
        _lastRevealed = 0;
      }
      return;
    }
    final revealed = (progress * total).ceil().clamp(0, total);
    if (revealed != _lastRevealed) {
      t.setRevealedText(_fullText.substring(0, revealed));
      _lastRevealed = revealed;
    }
  }

  @override
  void reset() {
    super.reset();
    _lastRevealed = 0;
    _target?.setRevealedText('');
  }
}

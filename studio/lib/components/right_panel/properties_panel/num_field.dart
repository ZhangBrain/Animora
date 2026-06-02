// A compact numeric input for the properties form. Commits on submit
// (Enter) or on focus loss, reverts to the source value on focus loss
// if the user typed something that doesn't parse.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NumField extends StatefulWidget {
  final String label;
  final num? value;
  final ValueChanged<num> onChanged;

  const NumField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  State<NumField> createState() => _NumFieldState();
}

class _NumFieldState extends State<NumField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _format(widget.value));
    _focus = FocusNode();
    _focus.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant NumField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus) {
      final formatted = _format(widget.value);
      if (_ctrl.text != formatted) _ctrl.text = formatted;
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) {
      _ctrl.text = _format(widget.value);
    }
  }

  String _format(num? v) {
    if (v == null) return '';
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toString();
  }

  void _commit() {
    final n = num.tryParse(_ctrl.text);
    if (n != null) widget.onChanged(n);
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      focusNode: _focus,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
      ],
      decoration: InputDecoration(
        isDense: true,
        labelText: widget.label,
        border: const OutlineInputBorder(),
      ),
      style: const TextStyle(fontSize: 12),
      onSubmitted: (_) => _commit(),
      onEditingComplete: _commit,
    );
  }
}

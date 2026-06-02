// A labeled text input for the properties form. Renamed from the
// in-file `_TextField` to avoid shadowing flutter's own `TextField`.

import 'package:flutter/material.dart';

class TextFieldRow extends StatefulWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  const TextFieldRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  State<TextFieldRow> createState() => _TextFieldRowState();
}

class _TextFieldRowState extends State<TextFieldRow> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
    _focus = FocusNode();
  }

  @override
  void didUpdateWidget(covariant TextFieldRow old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && widget.value != _ctrl.text) {
      _ctrl.text = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              widget.label,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 11),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              decoration: const InputDecoration(
                isDense: true,
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(fontSize: 12),
              onSubmitted: widget.onChanged,
              onEditingComplete: () {
                widget.onChanged(_ctrl.text);
                _focus.unfocus();
              },
            ),
          ),
        ],
      ),
    );
  }
}

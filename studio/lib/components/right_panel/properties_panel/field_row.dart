// A horizontal label + N inputs row used in the properties form.
// The label is fixed at 64px; inputs share the remaining width evenly.

import 'package:flutter/material.dart';

class FieldRow extends StatelessWidget {
  final String label;
  final List<Widget> fields;

  const FieldRow({super.key, required this.label, required this.fields});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 11),
            ),
          ),
          ...fields.expand((f) => [
                Expanded(child: f),
                const SizedBox(width: 6),
              ]),
        ],
      ),
    );
  }
}

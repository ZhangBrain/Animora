// Bottom 1/3 of the right panel. Shows a hint when no object is
// selected, otherwise the editable PropertiesForm for the selected
// object.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/studio_state/document_controller.dart';
import 'properties_form.dart';

class PropertiesPanel extends StatelessWidget {
  const PropertiesPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final doc = context.watch<DocumentController>();
    final obj = doc.selectedObject;
    if (obj == null) {
      return Container(
        color: Colors.grey.shade50,
        padding: const EdgeInsets.all(12),
        alignment: Alignment.center,
        child: Text(
          doc.hasPlan
              ? 'Select an object in the scene to edit its properties'
              : 'No plan loaded',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
      );
    }
    return PropertiesForm(obj: obj);
  }
}

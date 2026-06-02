// The editable form for the currently selected object. Renders fixed
// rows for position/size/opacity/rotation and text-type-specific
// rows for content/color/fontSize.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/studio_state/document_controller.dart';
import 'field_row.dart';
import 'num_field.dart';
import 'text_field_row.dart';

class PropertiesForm extends StatelessWidget {
  final Map<String, dynamic> obj;

  const PropertiesForm({super.key, required this.obj});

  @override
  Widget build(BuildContext context) {
    final doc = context.read<DocumentController>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(obj: obj),
          const SizedBox(height: 8),
          FieldRow(
            label: 'Position',
            fields: [
              NumField(
                label: 'x',
                value: _readNum(obj, 'position.x'),
                onChanged: (v) => doc.updateObjectField('position.x', v),
              ),
              NumField(
                label: 'y',
                value: _readNum(obj, 'position.y'),
                onChanged: (v) => doc.updateObjectField('position.y', v),
              ),
            ],
          ),
          FieldRow(
            label: 'Size',
            fields: [
              NumField(
                label: 'w',
                value: _readNum(obj, 'size.width'),
                onChanged: (v) => doc.updateObjectField('size.width', v),
              ),
              NumField(
                label: 'h',
                value: _readNum(obj, 'size.height'),
                onChanged: (v) => doc.updateObjectField('size.height', v),
              ),
            ],
          ),
          FieldRow(
            label: 'Other',
            fields: [
              NumField(
                label: 'opacity',
                value: _readNum(obj, 'opacity'),
                onChanged: (v) => doc.updateObjectField('opacity', v),
              ),
              NumField(
                label: 'rotation',
                value: _readNum(obj, 'rotation'),
                onChanged: (v) => doc.updateObjectField('rotation', v),
              ),
            ],
          ),
          if (obj['type'] == 'text') ...[
            const SizedBox(height: 8),
            TextFieldRow(
              label: 'content',
              value: (obj['content'] as String?) ?? '',
              onChanged: (v) => doc.updateObjectField('content', v),
            ),
            TextFieldRow(
              label: 'color',
              value: _readStr(obj, 'style.color'),
              onChanged: (v) => doc.updateObjectField('style.color', v),
            ),
            NumField(
              label: 'fontSize',
              value: _readNum(obj, 'style.fontSize'),
              onChanged: (v) => doc.updateObjectField('style.fontSize', v),
            ),
          ],
        ],
      ),
    );
  }

  num? _readNum(Map<String, dynamic> obj, String path) {
    final parts = path.split('.');
    dynamic cur = obj;
    for (final p in parts) {
      if (cur is! Map) return null;
      cur = cur[p];
    }
    return cur is num ? cur : null;
  }

  String _readStr(Map<String, dynamic> obj, String path) {
    final parts = path.split('.');
    dynamic cur = obj;
    for (final p in parts) {
      if (cur is! Map) return '';
      cur = cur[p];
    }
    return cur?.toString() ?? '';
  }
}

class _Header extends StatelessWidget {
  final Map<String, dynamic> obj;
  const _Header({required this.obj});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Object: ${obj['id']}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.indigo.shade50,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            obj['type'] as String? ?? '',
            style: TextStyle(color: Colors.indigo.shade700, fontSize: 11),
          ),
        ),
        const Spacer(),
        if (obj['assetId'] != null)
          Text(
            'asset: ${obj['assetId']}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
          ),
      ],
    );
  }
}

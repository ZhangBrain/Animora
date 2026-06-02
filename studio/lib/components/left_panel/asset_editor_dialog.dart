// Add/edit asset popup. Same dialog for both flows: when [initial]
// is null we're adding; otherwise we're editing an existing asset and
// the form is pre-filled. Returns a [AssetEditorResult] on Save, or
// null on Cancel.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../state/studio_state/studio_asset.dart';

class AssetEditorResult {
  AssetEditorResult({
    required this.name,
    required this.label,
    required this.description,
    this.filePath,
    this.width = 512,
    this.height = 512,
  });

  final String name;
  final String label;
  final String description;
  final String? filePath;
  final int width;
  final int height;
}

class AssetEditorDialog extends StatefulWidget {
  const AssetEditorDialog({super.key, this.initial});

  final StudioAsset? initial;

  @override
  State<AssetEditorDialog> createState() => _AssetEditorDialogState();
}

class _AssetEditorDialogState extends State<AssetEditorDialog> {
  late final TextEditingController _labelController;
  late final TextEditingController _descController;

  String? _filePath;
  String? _fileName;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _labelController = TextEditingController(text: initial?.label ?? '');
    _descController = TextEditingController(text: initial?.description ?? '');
    _filePath = initial?.filePath;
    _fileName = initial?.name;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _descController.dispose();
    super.dispose();
  }

  bool get _canSave => (_filePath != null || widget.initial != null) &&
      _labelController.text.trim().isNotEmpty;

  Future<void> _pickImage() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(source: ImageSource.gallery);
      if (xfile == null) return;
      setState(() {
        _filePath = xfile.path;
        _fileName = _fileName ?? _basename(xfile.path);
      });
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _save() {
    final label = _labelController.text.trim();
    if (label.isEmpty) return;
    Navigator.of(context).pop(
      AssetEditorResult(
        name: _fileName ?? (widget.initial?.name ?? 'asset.png'),
        label: label,
        description: _descController.text.trim(),
        filePath: _filePath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.initial == null ? 'Add asset' : 'Edit asset',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),
              _ImagePickerArea(
                filePath: _filePath,
                picking: _picking,
                onTap: _pickImage,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _labelController,
                decoration: const InputDecoration(
                  labelText: 'Label',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descController,
                decoration: const InputDecoration(
                  labelText: 'Desc',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: _canSave ? _save : null,
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePickerArea extends StatelessWidget {
  const _ImagePickerArea({
    required this.filePath,
    required this.picking,
    required this.onTap,
  });

  final String? filePath;
  final bool picking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasImage = filePath != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 96,
        decoration: BoxDecoration(
          color: Colors.indigo.shade50,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.indigo.shade200),
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: hasImage
            ? Image.file(
                File(filePath!),
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
            : picking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add, size: 18, color: Colors.indigo.shade700),
        const SizedBox(width: 6),
        Text(
          'Pick image',
          style: TextStyle(
            color: Colors.indigo.shade700,
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

String _basename(String path) {
  final i = path.lastIndexOf(Platform.pathSeparator);
  return i >= 0 ? path.substring(i + 1) : path;
}

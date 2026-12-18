import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'web_camera_dialog.dart';

class ShowImagePicker extends StatefulWidget {
  final void Function(XFile pickedImage) onImagePicked;
  final String? initialImageBase64;
  final bool enabled;

  const ShowImagePicker({
    super.key,
    required this.onImagePicked,
    this.initialImageBase64,
    this.enabled = true,
  });

  @override
  State<ShowImagePicker> createState() => _ShowImagePickerState();
}

class _ShowImagePickerState extends State<ShowImagePicker> {
  XFile? _pickedImage;

  Future<void> _pickImage(ImageSource source) async {
    if (!widget.enabled) return;
    FocusScope.of(context).unfocus();

    XFile? pickedFile;

    if (kIsWeb && source == ImageSource.camera) {
      pickedFile = await showDialog<XFile>(
        context: context,
        builder: (_) => const WebCameraDialog(),
      );
    } else {
      pickedFile = await ImagePicker().pickImage(
        source: source,
        imageQuality: 50,
        maxWidth: 400,
      );
    }

    if (pickedFile == null || !mounted) return;

    setState(() {
      _pickedImage = pickedFile;
    });
    widget.onImagePicked(pickedFile);
  }

  Uint8List? _decodeBase64(String? base64Str) {
    if (base64Str == null || base64Str.trim().isEmpty) return null;
    try {
      return base64Decode(base64Str);
    } catch (_) {
      return null;
    }
  }

  Widget _buildPreview() {
    if (_pickedImage != null) {
      return kIsWeb
          ? Image.network(_pickedImage!.path, fit: BoxFit.cover)
          : Image.file(File(_pickedImage!.path), fit: BoxFit.cover);
    }

    final existingBytes = _decodeBase64(widget.initialImageBase64);
    if (existingBytes != null) {
      return Image.memory(
        existingBytes,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const _ImagePlaceholder(
          label: 'Could not decode existing image',
        ),
      );
    }

    return const _ImagePlaceholder(label: 'Select a show poster image');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 180,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: _buildPreview(),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                widget.enabled ? () => _pickImage(ImageSource.camera) : null,
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.enabled
                    ? () => _pickImage(ImageSource.gallery)
                    : null,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  final String label;

  const _ImagePlaceholder({required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 40,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Cross-platform image picker widget supporting camera and gallery.
class ShowImagePicker extends StatefulWidget {
  final void Function(XFile pickedImage) onImagePicked;
  final String? initialImageUrl;
  final bool enabled;

  const ShowImagePicker({
    super.key,
    required this.onImagePicked,
    this.initialImageUrl,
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

    final effectiveSource = kIsWeb ? ImageSource.gallery : source;
    final pickedFile = await ImagePicker().pickImage(
      source: effectiveSource,
      imageQuality: 70,
      maxWidth: 800,
    );

    if (pickedFile == null || !mounted) return;

    setState(() {
      _pickedImage = pickedFile;
    });
    widget.onImagePicked(pickedFile);
  }

  Widget _buildPreview() {
    if (_pickedImage != null) {
      return kIsWeb
          ? Image.network(_pickedImage!.path, fit: BoxFit.cover)
          : Image.file(File(_pickedImage!.path), fit: BoxFit.cover);
    }

    final initialUrl = widget.initialImageUrl;
    if (initialUrl != null && initialUrl.isNotEmpty) {
      return Image.network(
        initialUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const _ImagePlaceholder(
          label: 'Could not load existing image',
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

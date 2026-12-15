import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class WebCameraDialog extends StatefulWidget {
  const WebCameraDialog({super.key});

  @override
  State<WebCameraDialog> createState() => _WebCameraDialogState();
}

class _WebCameraDialogState extends State<WebCameraDialog> {
  CameraController? _controller;
  String? _error;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() => _error = 'No camera found on this device.');
        }
        return;
      }

      final controller = CameraController(
        cameras.first,
        ResolutionPreset.low, // Keeps captured image lightweight for Firestore Base64
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() => _controller = controller);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not access camera: $e');
      }
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _isCapturing) {
      return;
    }

    setState(() => _isCapturing = true);
    try {
      final XFile capturedFile = await controller.takePicture();
      if (mounted) {
        Navigator.of(context).pop(capturedFile);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          _error = 'Failed to capture photo: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isReady = _controller != null && _controller!.value.isInitialized;

    return AlertDialog(
      title: const Text('Take Show Photo'),
      content: SizedBox(
        width: 420,
        height: 320,
        child: _error != null
            ? Center(
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        )
            : !isReady
            ? const Center(child: CircularProgressIndicator())
            : ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CameraPreview(_controller!),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isCapturing ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: isReady && !_isCapturing ? _capture : null,
          icon: const Icon(Icons.camera_alt),
          label: Text(_isCapturing ? 'Capturing...' : 'Capture'),
        ),
      ],
    );
  }
}
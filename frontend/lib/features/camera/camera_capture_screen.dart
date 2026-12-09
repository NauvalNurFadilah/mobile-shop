import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/toast_helper.dart';

class CameraCaptureScreen extends StatefulWidget {
  final String title;
  const CameraCaptureScreen({super.key, this.title = 'Capture Photo'});

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  final ImagePicker _picker = ImagePicker();
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  bool _initializing = true;
  String? _cameraError;

  XFile? _capturedFile;
  Uint8List? _previewBytes;

  @override
  void initState() {
    super.initState();
    _initCameras();
  }

  Future<void> _initCameras() async {
    setState(() {
      _initializing = true;
      _cameraError = null;
    });
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _cameraError = 'No hardware camera detected on this device. Use gallery or system picker.';
          _initializing = false;
        });
        return;
      }
      await _startCamera(_selectedCameraIndex);
    } catch (e) {
      if (mounted) {
        setState(() {
          _cameraError = 'Camera unavailable ($e). You can select from Gallery below.';
          _initializing = false;
        });
      }
    }
  }

  Future<void> _startCamera(int index) async {
    await _controller?.dispose();
    final ctrl = CameraController(_cameras[index], ResolutionPreset.medium, enableAudio: false);
    _controller = ctrl;
    try {
      await ctrl.initialize();
      if (mounted) setState(() => _initializing = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _cameraError = 'Camera permission or hardware error: $e';
          _initializing = false;
        });
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    setState(() => _initializing = true);
    await _startCamera(_selectedCameraIndex);
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      final file = await _controller!.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          _capturedFile = file;
          _previewBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) ToastHelper.showError(context, 'Failed to take photo: $e');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          _capturedFile = file;
          _previewBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) ToastHelper.showError(context, 'Gallery selection failed: $e');
    }
  }

  Future<void> _captureViaSystemCamera() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          _capturedFile = file;
          _previewBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) ToastHelper.showError(context, 'System camera failed: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkText,
      appBar: AppBar(
        backgroundColor: AppColors.darkText,
        foregroundColor: AppColors.white,
        title: Text(widget.title, style: const TextStyle(color: AppColors.white)),
        actions: [
          if (_cameras.length > 1 && _capturedFile == null)
            IconButton(
              tooltip: 'Switch Front / Rear Camera',
              onPressed: _switchCamera,
              icon: const Icon(Icons.cameraswitch_rounded),
            ),
        ],
      ),
      body: _capturedFile != null && _previewBytes != null
          ? Column(
              children: [
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.memory(_previewBytes!, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.white,
                            side: const BorderSide(color: AppColors.white),
                          ),
                          onPressed: () => setState(() {
                            _capturedFile = null;
                            _previewBytes = null;
                          }),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retake'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.pop(context, _capturedFile),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Use Photo'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              children: [
                Expanded(
                  child: _initializing
                      ? const Center(child: CircularProgressIndicator(color: AppColors.white))
                      : _cameraError != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.camera_alt_outlined, size: 64, color: Colors.white54),
                                    const SizedBox(height: 16),
                                    Text(
                                      _cameraError!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(color: Colors.white70),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: CameraPreview(_controller!),
                              ),
                            ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  color: Colors.black26,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        tooltip: 'Choose from Gallery',
                        onPressed: _pickFromGallery,
                        icon: const Icon(Icons.photo_library_rounded, color: AppColors.white, size: 30),
                      ),
                      if (_controller != null && _controller!.value.isInitialized)
                        GestureDetector(
                          onTap: _takePicture,
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.white, width: 4),
                              color: AppColors.primaryPurple,
                            ),
                            child: const Icon(Icons.camera_alt_rounded, color: AppColors.white, size: 30),
                          ),
                        )
                      else if (!kIsWeb)
                        ElevatedButton.icon(
                          onPressed: _captureViaSystemCamera,
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text('Open Camera'),
                        ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

// no direct dart:isolate or dart:typed_data imports needed here

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:workshop_google_ml_kit_2026/textrecognizer_painter.dart'; // Dein CustomBodyWidget
import 'package:workshop_google_ml_kit_2026/image_processing_isolate.dart';

class TextRecognitionScreen extends StatefulWidget {
  const TextRecognitionScreen({super.key});

  @override
  State<TextRecognitionScreen> createState() => _TextRecognitionScreenState();
}

class _TextRecognitionScreenState extends State<TextRecognitionScreen> {
  // 1. Variablen für Kamera und ML Kit
  CameraController? _cameraController;
  ImageProcessingIsolateClient? _isolateClient;
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  bool _isProcessing = false;
  RecognizedText? _recognizedText;
  Size? _imageSize;
  // Throttle processing: only process every N-th frame
  final int _frameSkip =
      2; // process every 3rd frame (0,1,2 -> process when count%3==0)
  int _frameCount = 0;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    // spawn isolate for image conversion
    ImageProcessingIsolateClient.spawn()
        .then((c) {
          _isolateClient = c;
        })
        .catchError((_) {
          // ignore; we'll fall back to main-isolate conversion
        });
  }

  // 2. Kamera initialisieren
  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    final firstCamera = cameras.first;

    // Use a lower resolution to speed up initialization and processing
    _cameraController = CameraController(
      firstCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _cameraController?.initialize();
    if (!mounted) return;

    // Stream starten
    _cameraController?.startImageStream((CameraImage image) {
      // Simple frame skipping to avoid processing every frame
      _frameCount = (_frameCount + 1) % (_frameSkip + 1);
      if (_frameCount != 0) return;

      if (!_isProcessing) {
        _isProcessing = true;
        _processCameraImage(image).whenComplete(() => _isProcessing = false);
      }
    });

    setState(() {});
  }

  // 3. ML Kit Logik: CameraImage zu InputImage konvertieren
  Future<void> _processCameraImage(CameraImage image) async {
    // Try to offload plane conversion to the isolate first.
    InputImage? inputImage;

    try {
      if (_isolateClient != null) {
        final planesData = image.planes.map((p) => p.bytes).toList();

        final bytes = await _isolateClient!.convertPlanes(planesData);
        if (bytes != null) {
          final sensorOrientation =
              _cameraController?.description.sensorOrientation ?? 0;
          final rotation = InputImageRotationValue.fromRawValue(
            sensorOrientation,
          );
          final format = InputImageFormatValue.fromRawValue(image.format.raw);
          if (rotation != null && format != null) {
            // Use first plane's bytesPerRow for metadata (best-effort)
            final bytesPerRow = image.planes.isNotEmpty
                ? image.planes[0].bytesPerRow
                : image.width * 3;
            inputImage = InputImage.fromBytes(
              bytes: bytes,
              metadata: InputImageMetadata(
                size: Size(image.width.toDouble(), image.height.toDouble()),
                rotation: rotation,
                format: format,
                bytesPerRow: bytesPerRow,
              ),
            );
          }
        }
      }
    } catch (e) {
      // isolate failed — fall through to main-isolate converter
    }

    inputImage ??= _inputImageFromCameraImage(image);
    if (inputImage == null) return;

    final recognizedText = await _textRecognizer.processImage(inputImage);

    if (mounted) {
      setState(() {
        _recognizedText = recognizedText;
        // Speichere die Bildgröße für den Painter (Wichtig: Rotation beachten!)
        _imageSize = Size(image.width.toDouble(), image.height.toDouble());
      });
    }
    // processing flag will be cleared by the caller's whenComplete
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _textRecognizer.close();
    _isolateClient?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        forceMaterialTransparency: true,
        title: const Text("Text Recognition OCR"),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Kamera-Vorschau
          if (_cameraController != null &&
              _cameraController!.value.isInitialized)
            CameraPreview(_cameraController!)
          else
            const Center(child: CircularProgressIndicator()),

          // Unser Custom Painter Overlay
          if (_recognizedText != null && _imageSize != null)
            CustomPaint(
              painter: TextRecognizerPainter(
                _recognizedText!,
                _imageSize!,
                _cameraController!.description.sensorOrientation,
              ),
            ),

          // Dein ursprüngliches CustomBodyWidget (falls es UI-Overlays hat)
          // CustomBodyWidget(child: Column(children: [])),
        ],
      ),
    );
  }

  // Hilfsmethode: Konvertierung (vereinfacht für das Beispiel)
  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final sensorOrientation =
        _cameraController?.description.sensorOrientation ?? 0;
    final rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (format != InputImageFormat.bgra8888 &&
            format != InputImageFormat.nv21))
      return null;

    if (image.planes.length != 1) return null;
    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }
}

// 4. Der Painter (wie zuvor besprochen)

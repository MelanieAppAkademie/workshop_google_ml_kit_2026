import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:workshop_google_ml_kit_2026/textrecognizer_painter.dart';

class TextRecognitionScreen extends StatefulWidget {
  const TextRecognitionScreen({super.key});

  @override
  State<TextRecognitionScreen> createState() => _TextRecognitionScreenState();
}

class _TextRecognitionScreenState extends State<TextRecognitionScreen> {
  // Controller & Recognizer
  CameraController? _cameraController;
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );
  final ImagePicker _imagePicker = ImagePicker();

  // Status-Variablen
  bool _isLive = false;
  bool _isProcessing = false;
  RecognizedText? _recognizedText;
  Size? _imageSize;
  File? _staticImage;

  @override
  void dispose() {
    _stopLiveFeed();
    _textRecognizer.close();
    super.dispose();
  }

  // --- LOGIK: LIVE KAMERA ---

  Future<void> _startLiveFeed() async {
    final cameras = await availableCameras();
    _cameraController = CameraController(
      cameras.first,
      ResolutionPreset.medium, // Medium reicht für OCR völlig aus und spart CPU
      enableAudio: false,
    );

    await _cameraController?.initialize();
    _cameraController?.startImageStream(_processCameraImage);

    setState(() {
      _isLive = true;
      _staticImage = null;
    });
  }

  Future<void> _stopLiveFeed() async {
    await _cameraController?.stopImageStream();
    await _cameraController?.dispose();
    _cameraController = null;
    setState(() => _isLive = false);
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      final inputImage = _inputImageFromCameraImage(image);
      if (inputImage == null) return;

      final recognizedText = await _textRecognizer.processImage(inputImage);

      if (mounted) {
        setState(() {
          _recognizedText = recognizedText;
          _imageSize = Size(image.width.toDouble(), image.height.toDouble());
        });
      }
    } finally {
      _isProcessing = false;
    }
  }

  // --- LOGIK: BILD AUS GALERIE ---

  Future<void> _pickImage() async {
    if (_isLive) await _stopLiveFeed();

    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile == null) return;

    final file = File(pickedFile.path);
    final inputImage = InputImage.fromFile(file);

    setState(() => _isProcessing = true);

    final recognizedText = await _textRecognizer.processImage(inputImage);

    setState(() {
      _staticImage = file;
      _recognizedText = recognizedText;
      _imageSize =
          null; // Painter wird für statisches Bild anders berechnet oder deaktiviert
      _isProcessing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("OCR Scanner 2026"),
        actions: [
          if (_isLive)
            IconButton(icon: const Icon(Icons.stop), onPressed: _stopLiveFeed),
        ],
      ),
      body: Stack(
        children: [
          // 1. Hintergrund: Entweder Live-Kamera oder Statisches Bild
          Positioned.fill(child: _buildBackground()),

          // 2. Overlay: Custom Painter (nur im Live-Modus sinnvoll)
          if (_isLive && _recognizedText != null && _imageSize != null)
            Positioned.fill(
              child: CustomPaint(
                painter: TextRecognizerPainter(
                  _recognizedText!,
                  _imageSize!,
                  _cameraController!.description.sensorOrientation,
                ),
              ),
            ),

          // 3. Status-Anzeige
          if (_isProcessing) const Center(child: CircularProgressIndicator()),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _buildControls(),
    );
  }

  Widget _buildBackground() {
    if (_isLive &&
        _cameraController != null &&
        _cameraController!.value.isInitialized) {
      return CameraPreview(_cameraController!);
    } else if (_staticImage != null) {
      return Image.file(_staticImage!, fit: BoxFit.contain);
    }
    return const Center(child: Text("Wähle eine Quelle"));
  }

  Widget _buildControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        FloatingActionButton(
          heroTag: "gallery",
          onPressed: _pickImage,
          child: const Icon(Icons.photo_library),
        ),
        FloatingActionButton(
          heroTag: "camera",
          onPressed: _isLive ? null : _startLiveFeed,
          child: const Icon(Icons.videocam),
        ),
      ],
    );
  }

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

    return InputImage.fromBytes(
      bytes: image.planes.first.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }
}

// --- OPTIMIERTER PAINTER ---

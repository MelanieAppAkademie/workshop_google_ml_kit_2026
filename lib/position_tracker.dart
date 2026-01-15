import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:workshop_google_ml_kit_2026/position_painter.dart';

// Wir definieren den Painter direkt in derselben Datei oder importieren ihn,
// wenn er in einer eigenen Datei liegt. (Siehe Teil 2 unten für den Code)
// import 'pose_painter.dart';

class PoseDetectorView extends StatefulWidget {
  const PoseDetectorView({super.key});

  @override
  State<PoseDetectorView> createState() => _PoseDetectorViewState();
}

class _PoseDetectorViewState extends State<PoseDetectorView> {
  CameraController? _cameraController;
  // Wir nutzen den 'stream' Modus für schnellere Verarbeitung bei Videos
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );

  bool _isBusy = false;
  List<Pose> _poses = [];
  Size? _imageSize;
  int _rotation = 0;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    // Für Pose Detection ist oft die Frontkamera interessanter (Spiegel-Effekt)
    CameraDescription camera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    // Medium Resolution ist ein guter Kompromiss zwischen Geschwindigkeit und Genauigkeit
    _cameraController = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    await _cameraController?.initialize();
    if (!mounted) return;

    // Sensor Rotation speichern für den Painter
    _rotation = _cameraController!.description.sensorOrientation;

    _cameraController?.startImageStream(_processCameraImage);
    setState(() {});
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isBusy) return;
    _isBusy = true;

    final inputImage = _inputImageFromCameraImage(
      image,
      _cameraController!,
      _rotation,
    );
    if (inputImage == null) {
      _isBusy = false;
      return;
    }

    try {
      final poses = await _poseDetector.processImage(inputImage);

      if (mounted) {
        setState(() {
          _poses = poses;
          _imageSize = Size(image.width.toDouble(), image.height.toDouble());
        });
      }
    } catch (e) {
      debugPrint("Error detecting pose: $e");
    } finally {
      _isBusy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Kamera Vorschau
          CameraPreview(_cameraController!),

          // 2. Der Pose Painter
          if (_imageSize != null && _poses.isNotEmpty)
            CustomPaint(
              painter: PosePainter(
                poses: _poses,
                absoluteImageSize: _imageSize!,
                rotation: _rotation,
                // Wichtig: Wenn Frontkamera genutzt wird, muss das Bild oft gespiegelt werden
                isFrontCamera:
                    _cameraController!.description.lensDirection ==
                    CameraLensDirection.front,
              ),
            ),
        ],
      ),
    );
  }
}

// Hilfsfunktion zur Konvertierung (Standard ML Kit Boilerplate)
InputImage? _inputImageFromCameraImage(
  CameraImage image,
  CameraController controller,
  int rotation,
) {
  final format = InputImageFormatValue.fromRawValue(image.format.raw);
  if (format == null) return null;

  final rotationValue = InputImageRotationValue.fromRawValue(rotation);
  if (rotationValue == null) return null;

  if (image.planes.isEmpty) return null;
  final plane = image.planes.first;

  return InputImage.fromBytes(
    bytes: plane.bytes,
    metadata: InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotationValue,
      format: format,
      bytesPerRow: plane.bytesPerRow,
    ),
  );
}

// Notwendiger Import für Platform Check in der Hilfsfunktion

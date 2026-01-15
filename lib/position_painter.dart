import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'dart:io'; // Für Platform check

class PosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size absoluteImageSize;
  final int rotation;
  final bool isFrontCamera;

  PosePainter({
    required this.poses,
    required this.absoluteImageSize,
    required this.rotation,
    required this.isFrontCamera,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paintDot = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.yellowAccent
      ..strokeWidth = 4.0;

    final paintLine = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.cyanAccent
      ..strokeWidth = 3.0;

    // 1. Skalierungsfaktoren berechnen
    // Bei den meisten Smartphones sind Kamera-Sensorbreite/Höhe im Vergleich zum Screen vertauscht.
    bool isRotated = rotation == 90 || rotation == 270;

    // Wenn Android und rotiert, müssen wir die Dimensionen tauschen, um korrekt zu skalieren
    final double imageWidth = Platform.isAndroid && isRotated
        ? absoluteImageSize.height
        : absoluteImageSize.width;
    final double imageHeight = Platform.isAndroid && isRotated
        ? absoluteImageSize.width
        : absoluteImageSize.height;

    final double scaleX = size.width / imageWidth;
    final double scaleY = size.height / imageHeight;

    for (final pose in poses) {
      // Hilfsfunktion, um einen skalierten Punkt zu bekommen
      Offset getScaledPoint(PoseLandmark landmark) {
        double x = landmark.x * scaleX;
        double y = landmark.y * scaleY;

        // WICHTIG: Bei Frontkamera müssen wir die X-Achse spiegeln
        if (isFrontCamera && Platform.isAndroid) {
          x = size.width - x;
        }
        // iOS spiegelt die Vorschau oft automatisch, aber die Koordinaten nicht immer.
        // Das hier ist der kniffligste Teil und muss je nach Device getestet werden.
        // Für dieses Beispiel gehe ich von Standard Android-Verhalten aus.

        return Offset(x, y);
      }

      // 2. Alle Landmarks (Punkte) zeichnen
      pose.landmarks.forEach((_, landmark) {
        canvas.drawCircle(getScaledPoint(landmark), 5, paintDot);
      });

      // 3. Verbindungen (Linien) zeichnen
      // Wir definieren Paare von Landmarks, die verbunden werden sollen.
      void paintConnection(PoseLandmarkType type1, PoseLandmarkType type2) {
        final PoseLandmark? joint1 = pose.landmarks[type1];
        final PoseLandmark? joint2 = pose.landmarks[type2];

        if (joint1 != null && joint2 != null) {
          canvas.drawLine(
            getScaledPoint(joint1),
            getScaledPoint(joint2),
            paintLine,
          );
        }
      }

      // Torso
      paintConnection(
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.rightShoulder,
      );
      paintConnection(PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);
      paintConnection(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip);
      paintConnection(
        PoseLandmarkType.rightShoulder,
        PoseLandmarkType.rightHip,
      );

      // Arme
      paintConnection(
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.leftElbow,
      );
      paintConnection(PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist);
      paintConnection(
        PoseLandmarkType.rightShoulder,
        PoseLandmarkType.rightElbow,
      );
      paintConnection(PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist);

      // Beine
      paintConnection(PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee);
      paintConnection(PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle);
      paintConnection(PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee);
      paintConnection(PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle);

      // Optional: Gesichtskonturen, Hände, Füße, wenn benötigt...
    }
  }

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) {
    // Wir wollen immer neu zeichnen, wenn sich die Liste der Posen ändert
    return oldDelegate.poses != poses;
  }
}

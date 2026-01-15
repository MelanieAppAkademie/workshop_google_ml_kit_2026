import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class TextRecognizerPainter extends CustomPainter {
  final RecognizedText recognizedText;
  final Size absoluteImageSize;
  final int rotation;

  TextRecognizerPainter(
    this.recognizedText,
    this.absoluteImageSize,
    this.rotation,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.lightBlueAccent;

    // Skalierung berechnen (wichtig für Übereinstimmung von Box & Text)
    // Bei Portrait-Handys sind Breite/Höhe des Bildes oft vertauscht zum Screen
    final double scaleX = size.width / absoluteImageSize.height;
    final double scaleY = size.height / absoluteImageSize.width;

    for (final block in recognizedText.blocks) {
      final rect = Rect.fromLTRB(
        block.boundingBox.left * scaleX,
        block.boundingBox.top * scaleY,
        block.boundingBox.right * scaleX,
        block.boundingBox.bottom * scaleY,
      );
      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

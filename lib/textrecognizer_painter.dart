import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class TextRecognizerPainter extends CustomPainter {
  final RecognizedText recognizedText;
  final Size absoluteImageSize;
  final int sensorOrientation;

  TextRecognizerPainter(
    this.recognizedText,
    this.absoluteImageSize,
    this.sensorOrientation,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.cyanAccent;

    for (final textBlock in recognizedText.blocks) {
      // WICHTIG: Da die Kamera oft im Landscape-Modus streamt, das Handy aber Portrait ist,
      // müssen wir die Skalierung anpassen.
      final double scaleX = size.width / absoluteImageSize.height;
      final double scaleY = size.height / absoluteImageSize.width;

      final rect = Rect.fromLTRB(
        textBlock.boundingBox.left * scaleX,
        textBlock.boundingBox.top * scaleY,
        textBlock.boundingBox.right * scaleX,
        textBlock.boundingBox.bottom * scaleY,
      );

      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

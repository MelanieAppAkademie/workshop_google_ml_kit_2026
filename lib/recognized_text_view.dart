import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class RecognizedTextView extends StatelessWidget {
  final RecognizedText recognizedText;

  const RecognizedTextView({super.key, required this.recognizedText});

  @override
  Widget build(BuildContext context) {
    final text = recognizedText.text;
    return Scaffold(
      appBar: AppBar(title: const Text('Recognized Text')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: SelectableText(
            text.isEmpty ? 'No text recognized.' : text,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // copy to clipboard
          // keep simple: pop back for now
          Navigator.of(context).pop();
        },
        child: const Icon(Icons.check),
      ),
    );
  }
}

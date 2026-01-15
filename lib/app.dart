import 'package:flutter/material.dart';
import 'package:workshop_google_ml_kit_2026/home_widget.dart';
import 'package:workshop_google_ml_kit_2026/main.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: HomeWidget());
  }
}

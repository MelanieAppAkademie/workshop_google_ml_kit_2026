import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:workshop_google_ml_kit_2026/background_widget.dart';
import 'package:workshop_google_ml_kit_2026/entity_chat_app.dart';
import 'package:workshop_google_ml_kit_2026/menu_point_widget.dart';
import 'package:workshop_google_ml_kit_2026/position_tracker.dart';
import 'package:workshop_google_ml_kit_2026/text_recognition_screen.dart';

class HomeWidget extends StatelessWidget {
  const HomeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> destinations = [
      {
        "name": "Text Erkennung (OCR)",
        "apiType": "Vision API",
        "destination": TextRecognitionScreen(),
      },
      {
        "name": "Positionserkennung",
        "apiType": "Vision API",
        "destination": PoseDetectorView(),
      },
      {
        "name": "Entitätsextraktion",
        "apiType": "Natural Language API",
        "destination": EntityChatApp(),
      },
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text("Google ML Kit Workshop"),
        centerTitle: true,
        forceMaterialTransparency: true,
      ),
      body: CustomBodyWidget(
        child: ListView.separated(
          itemCount: destinations.length,
          itemBuilder: (context, index) {
            final menuPoint = destinations[index];
            return MenuPointWidget(
              nextDestination: menuPoint["destination"],
              apiType: menuPoint["apiType"],
              name: menuPoint["name"],
            );
          },
          separatorBuilder: (context, index) => SizedBox(height: 10),
        ),
      ),
    );
  }
}

class CustomBodyWidget extends StatelessWidget {
  final Widget child;
  const CustomBodyWidget({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: .expand,
      children: [
        BackgroundWidget(),
        SafeArea(minimum: EdgeInsets.symmetric(horizontal: 16), child: child),
      ],
    );
  }
}

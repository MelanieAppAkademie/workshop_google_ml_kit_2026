import 'package:flutter/services.dart';
import 'package:google_mlkit_entity_extraction/google_mlkit_entity_extraction.dart';

class EntityService {
  // Wir nutzen Deutsch als Hauptsprache
  final EntityExtractor _extractor = EntityExtractor(
    language: EntityExtractorLanguage.german,
  );

  Future<List<EntityAnnotation>> extract(String text) async {
    try {
      // Manchmal hilft es, das Modell explizit vorher zu prüfen/herunterzuladen
      // falls die automatische Initialisierung im nativen Teil hakt.
      return await _extractor.annotateText(text);
    } on PlatformException catch (e) {
      print("Native Fehler: ${e.message}");
      return [];
    }
  }

  void dispose() => _extractor.close();
}

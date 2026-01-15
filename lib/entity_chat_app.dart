import 'package:flutter/material.dart';
import 'package:google_mlkit_entity_extraction/google_mlkit_entity_extraction.dart';
import 'package:workshop_google_ml_kit_2026/entity_service.dart';
import 'package:workshop_google_ml_kit_2026/home_widget.dart';

class EntityChatApp extends StatefulWidget {
  const EntityChatApp({super.key});

  @override
  State<EntityChatApp> createState() => _EntityChatAppState();
}

class _EntityChatAppState extends State<EntityChatApp> {
  final EntityService _entityService = EntityService();
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [];

  void _sendMessage() async {
    if (_controller.text.isEmpty) return;

    final text = _controller.text;
    _controller.clear();

    // 1. Nachricht zur Liste hinzufügen
    final newMessage = ChatMessage(text: text);
    setState(() => _messages.add(newMessage));

    // 2. Entitäten extrahieren
    final annotations = await _entityService.extract(text);

    // 3. UI aktualisieren mit gefundenen Daten
    setState(() {
      newMessage.entities = annotations;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Entity Extraction Chat"),
        forceMaterialTransparency: true,
      ),
      body: CustomBodyWidget(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: _messages.length,
                itemBuilder: (context, index) =>
                    _buildMessageBubble(_messages[index]),
              ),
            ),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blueAccent.shade100,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Text(message.text),
          ),
          // Anzeige der extrahierten Entitäten
          if (message.entities.isNotEmpty)
            Wrap(
              spacing: 5,
              children: message.entities.expand((ann) => ann.entities).map((
                entity,
              ) {
                return Chip(
                  backgroundColor: Colors.greenAccent.shade100,
                  label: Text(_getEntityLabel(entity)),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  String _getEntityLabel(Entity entity) {
    switch (entity.type) {
      case EntityType.dateTime:
        return "📅 Datum";
      case EntityType.address:
        return "📍 Adresse";
      case EntityType.phone:
        return "📞 Telefon";
      case EntityType.url:
        return "🔗 Link";
      default:
        return "💡 Info";
    }
  }

  Widget _buildInputArea() {
    return Container(
      padding: .all(16),
      decoration: BoxDecoration(
        color: Colors.white38,
        borderRadius: .circular(200),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: const InputDecoration(
                hintText: "Schreib: 'Treffen morgen um 10 in Berlin'",
              ),
            ),
          ),
          IconButton.filled(
            icon: const Icon(Icons.send),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  List<EntityAnnotation> entities = [];
  ChatMessage({required this.text});
}

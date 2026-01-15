import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

// A small persistent isolate that accepts camera plane bytes (as TransferableTypedData)
// and returns a single Uint8List suitable for building an InputImage on the main isolate.

class ImageProcessingIsolateClient {
  late SendPort _sendPort;
  final ReceivePort _receivePort = ReceivePort();
  final Map<int, Completer<Uint8List?>> _pending = {};
  int _nextId = 1;

  ImageProcessingIsolateClient._();

  static Future<ImageProcessingIsolateClient> spawn() async {
    final client = ImageProcessingIsolateClient._();
    final completer = Completer<SendPort>();

    final isolateReceive = ReceivePort();
    isolateReceive.listen((message) {
      if (message is SendPort) {
        completer.complete(message);
      }
    });

    await Isolate.spawn(_isolateEntry, isolateReceive.sendPort);
    client._sendPort = await completer.future;

    // listen for responses from the isolate
    client._receivePort.listen((message) {
      // expected: [id, bytesOrNull]
      if (message is List && message.length == 2) {
        final id = message[0] as int;
        final data = message[1] as Uint8List?;
        final c = client._pending.remove(id);
        if (c != null) c.complete(data);
      }
    });

    // tell isolate where to send responses
    client._sendPort.send(client._receivePort.sendPort);

    return client;
  }

  Future<Uint8List?> convertPlanes(List<dynamic> planesData) {
    final id = _nextId++;
    final c = Completer<Uint8List?>();
    _pending[id] = c;
    _sendPort.send([id, planesData]);
    return c.future;
  }

  void dispose() {
    _receivePort.close();
    // we don't kill the isolate explicitly here; it's ok for short-lived apps
  }
}

// The isolate entrypoint. It will receive a SendPort first (to reply back),
// then a sequence of messages where each is: [id, List<TransferableTypedData> planesData]
// It replies with: [id, Uint8List?]
void _isolateEntry(SendPort initialReplyTo) {
  final port = ReceivePort();
  // send our SendPort back to spawner
  initialReplyTo.send(port.sendPort);

  SendPort? replyPort;

  port.listen((message) {
    // first, expect to receive the caller's reply port
    if (message is SendPort) {
      replyPort = message;
      return;
    }

    if (message is List && message.length == 2 && replyPort != null) {
      final id = message[0] as int;
      final planesData = message[1] as List;

      try {
        // Reconstruct per-plane bytes
        final List<Uint8List> planes = [];
        for (final t in planesData) {
          if (t is TransferableTypedData) {
            final materialized = t.materialize();
            planes.add(materialized.asUint8List());
          } else if (t is Uint8List) {
            planes.add(t);
          }
        }

        // If there's only one plane, return it directly
        Uint8List? out;
        if (planes.length == 1) {
          out = planes.first;
        } else {
          // For now, we do not implement full YUV420->NV21 conversion here.
          // Return null to indicate the isolate could not convert multi-plane images.
          out = null;
        }

        replyPort!.send([id, out]);
      } catch (e) {
        replyPort!.send([id, null]);
      }
    }
  });
}

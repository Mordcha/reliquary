import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

/// Worker entry for one AnkiConnect POST. Runs off the Flutter UI isolate
/// so a stuck Anki UI thread cannot freeze painting/input.
///
/// Messages in: `{endpoint, body, timeoutMs, reply: SendPort}`.
/// Messages out: `{sent: true}` then `{ok, text, status}` or `{ok: false, error, kind}`.
void ankiHttpIsolateMain(SendPort ready) {
  final inbox = ReceivePort();
  ready.send(inbox.sendPort);
  inbox.listen((raw) async {
    final msg = Map<String, Object?>.from(raw as Map);
    final reply = msg['reply'] as SendPort;
    final endpoint = msg['endpoint'] as String;
    final body = msg['body'] as String;
    final timeoutMs = msg['timeoutMs'] as int;
    HttpClient? client;
    try {
      client = HttpClient();
      final timeout = Duration(milliseconds: timeoutMs);
      client.connectionTimeout = timeout;
      client.idleTimeout = timeout;
      final request = await client.postUrl(Uri.parse(endpoint));
      request.persistentConnection = false;
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final bytes = utf8.encode(body);
      request.contentLength = bytes.length;
      request.add(bytes);
      reply.send(<String, Object?>{'sent': true});
      final response = await request.close();
      final text = await utf8.decoder.bind(response).join();
      reply.send(<String, Object?>{
        'ok': true,
        'text': text,
        'status': response.statusCode,
      });
    } catch (e) {
      reply.send(<String, Object?>{
        'ok': false,
        'error': e.toString(),
        'kind': e.runtimeType.toString(),
      });
    } finally {
      try {
        client?.close(force: true);
      } catch (_) {}
    }
  });
}

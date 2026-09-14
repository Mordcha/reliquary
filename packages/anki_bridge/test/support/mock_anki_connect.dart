import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Local HTTP stand-in for AnkiConnect. Records JSON-RPC bodies.
class MockAnkiConnect {
  MockAnkiConnect({this.script = const <String, Object?>{}});

  /// action → result. If missing, respond with error unless [onRequest] handles it.
  Map<String, Object?> script;

  /// Optional override. Return a full `{result, error}` map, or null to use [script].
  Map<String, Object?>? Function(Map<String, Object?> request)? onRequest;

  int statusCode = 200;
  String? rawBody;
  bool closeAfterRequest = false;

  /// Delay before writing a response. Used to test invoke timeout / Anki busy.
  Duration? hangFor;

  /// Accept the POST and never write a response (Anki UI thread stuck).
  bool hangForever = false;

  /// Last POST Content-Length. -1 if the header was omitted.
  int lastContentLength = -1;

  /// UTF-8 byte length of the last request body.
  int lastBodyBytes = 0;

  final List<Map<String, Object?>> requests = [];
  final List<String> actions = [];

  HttpServer? _server;

  String get url {
    final server = _server;
    if (server == null) {
      throw StateError('MockAnkiConnect.start() has not been called');
    }
    return 'http://${server.address.address}:${server.port}';
  }

  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_handle);
  }

  Future<void> _handle(HttpRequest request) async {
    lastContentLength = request.contentLength;
    final text = await utf8.decoder.bind(request).join();
    lastBodyBytes = utf8.encode(text).length;
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      request.response.statusCode = 400;
      request.response.write('bad json');
      await request.response.close();
      return;
    }

    final body = asJsonMap(decoded);
    requests.add(body);
    final action = body['action']?.toString() ?? '';
    actions.add(action);

    final response = request.response;
    response.statusCode = statusCode;
    response.headers.contentType = ContentType.json;

    if (hangForever) {
      return;
    }
    final hang = hangFor;
    if (hang != null && hang > Duration.zero) {
      await Future<void>.delayed(hang);
    }

    if (rawBody != null) {
      try {
        response.write(rawBody);
        await response.close();
      } catch (_) {}
      if (closeAfterRequest) {
        await stop();
      }
      return;
    }

    Map<String, Object?> payload;
    final custom = onRequest?.call(body);
    if (custom != null) {
      payload = custom;
    } else if (script.containsKey(action)) {
      payload = <String, Object?>{'result': script[action], 'error': null};
    } else {
      payload = <String, Object?>{
        'result': null,
        'error': 'unsupported action: $action',
      };
    }

    try {
      response.write(jsonEncode(payload));
      await response.close();
    } catch (_) {}
    if (closeAfterRequest) {
      await stop();
    }
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }
}

Map<String, Object?> asJsonMap(Object? value) {
  if (value is Map<String, Object?>) {
    return Map<String, Object?>.from(value);
  }
  if (value is Map<String, dynamic>) {
    return Map<String, Object?>.from(value);
  }
  throw StateError('expected JSON object, got ${value.runtimeType}');
}

Map<String, Object?> sampleCurrentCard({
  int cardId = 1498938915662,
  String deckName = 'ReliquaryThrow',
  List<int> buttons = const <int>[1, 2, 3, 4],
  String question = '<div class="secret-front">FRONT_HTML</div>',
  String answer = '<div class="secret-back">BACK_HTML</div>',
  List<String>? nextReviews,
}) {
  return <String, Object?>{
    'cardId': cardId,
    'question': question,
    'answer': answer,
    'deckName': deckName,
    'modelName': 'Basic',
    'fieldOrder': 0,
    'fields': <String, Object?>{
      'Front': <String, Object?>{'value': 'front content', 'order': 0},
      'Back': <String, Object?>{'value': 'back content', 'order': 1},
    },
    'template': 'Forward',
    'buttons': buttons,
    if (nextReviews != null) 'nextReviews': nextReviews,
    'css': 'p { font-family: Arial; }',
  };
}

Map<String, Object?> g1Script({
  String deckName = 'ReliquaryThrow',
  List<int> buttons = const <int>[1, 2, 3, 4],
}) {
  return <String, Object?>{
    'version': 6,
    'guiDeckReview': true,
    'guiShowQuestion': true,
    'guiCurrentCard': sampleCurrentCard(deckName: deckName, buttons: buttons),
    'guiShowAnswer': true,
    'guiAnswerCard': true,
    'guiUndo': true,
    'guiStartCardTimer': true,
    'guiReviewActive': true,
  };
}

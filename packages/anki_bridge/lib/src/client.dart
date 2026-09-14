import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'actions.dart';
import 'current_card.dart';
import 'exceptions.dart';
import 'http_isolate.dart';
import 'json.dart';

/// JSON-RPC client for AnkiConnect (`{result, error}`).
///
/// Uses `dart:io` [HttpClient]. Public methods are the G1 `gui*` set plus
/// [version]. Does not expose collection-wide `findNotes` / `cardsInfo`.
class AnkiConnectClient {
  AnkiConnectClient({
    this.endpoint = defaultAnkiConnectEndpoint,
    this.apiKey,
    this.timeout = const Duration(seconds: 10),
    this.apiVersion = ankiConnectApiVersion,
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient(),
       _ownsHttpClient = httpClient == null {
    _applyTimeouts(_httpClient);
  }

  final String endpoint;
  final String? apiKey;
  final Duration timeout;
  final int apiVersion;

  HttpClient _httpClient;
  final bool _ownsHttpClient;

  static const addonCode = ankiConnectAddonCode;

  void _applyTimeouts(HttpClient client) {
    client.connectionTimeout = timeout;
    client.idleTimeout = timeout;
  }

  void _replaceClient() {
    try {
      _httpClient.close(force: true);
    } catch (_) {}
    if (_ownsHttpClient) {
      _httpClient = HttpClient();
      _applyTimeouts(_httpClient);
    }
  }

  void _abort(HttpClientRequest? request) {
    try {
      request?.abort();
    } catch (_) {}
  }

  /// Hard wall-clock deadline. Dart [Future.timeout] on [HttpClientRequest.close]
  /// does not reliably abort a hung AnkiConnect socket on Windows, so this
  /// [Timer] destroys the [HttpClient] when [timeout] elapses.
  Future<T> _runWithDeadline<T>(String action, Future<T> Function() body) {
    final done = Completer<T>();
    _wroteBody = false;
    final timer = Timer(timeout, () {
      _abort(_inFlight);
      _inFlight = null;
      if (!done.isCompleted) {
        if (_wroteBody) {
          done.completeError(
            AnkiBusyException(action: action, timeout: timeout),
          );
        } else {
          done.completeError(
            AnkiConnectException(
              'AnkiConnect timed out after ${timeout.inMilliseconds}ms '
              'at $endpoint. ${ankiConnectInstallHint()}',
              action: action,
            ),
          );
        }
      }
      try {
        _isoOut?.close();
      } catch (_) {}
      _isoOut = null;
      _killWorker();
      _replaceClient();
    });
    body().then(
      (value) {
        timer.cancel();
        if (!done.isCompleted) done.complete(value);
      },
      onError: (Object error, StackTrace stack) {
        timer.cancel();
        if (!done.isCompleted) done.completeError(error, stack);
      },
    );
    return done.future;
  }

  HttpClientRequest? _inFlight;
  Isolate? _worker;
  ReceivePort? _isoOut;
  var _wroteBody = false;
  bool? _reviewActiveSupported;

  void _killWorker() {
    try {
      _worker?.kill(priority: Isolate.immediate);
    } catch (_) {}
    _worker = null;
  }

  /// Low-level invoke. [action] must be an AnkiConnect name.
  ///
  /// HTTP runs on a worker isolate so a stuck AnkiConnect cannot freeze
  /// Flutter painting/input. A wall-clock [Timer] kills that isolate when
  /// [timeout] elapses.
  Future<Object?> invoke(String action, {Map<String, Object?>? params}) {
    return _runWithDeadline(action, () {
      if (_ownsHttpClient) {
        return _invokeViaIsolate(action, params);
      }
      return _invokeOnce(action, params);
    });
  }

  Future<Object?> _invokeOnce(
    String action,
    Map<String, Object?>? params,
  ) async {
    final uri = Uri.parse(endpoint);
    final payload = <String, Object?>{
      'action': action,
      'version': apiVersion,
      if (apiKey != null) 'key': apiKey,
      if (params != null && params.isNotEmpty) 'params': params,
    };
    final body = jsonEncode(payload);

    HttpClientRequest? request;
    var sent = false;
    late HttpClientResponse response;
    try {
      request = await _httpClient.postUrl(uri);
      _inFlight = request;
      request.persistentConnection = false;
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final bytes = utf8.encode(body);
      request.contentLength = bytes.length;
      request.add(bytes);
      sent = true;
      _wroteBody = true;
      response = await request.close();
    } on SocketException catch (e) {
      _inFlight = null;
      throw AnkiConnectException(
        'AnkiConnect not reachable at $endpoint. '
        '${ankiConnectInstallHint()} (${e.message})',
        action: action,
      );
    } on HttpException catch (e) {
      _inFlight = null;
      throw AnkiConnectException(
        'AnkiConnect HTTP error at $endpoint: ${e.message}',
        action: action,
      );
    } on TimeoutException {
      _abort(request);
      _inFlight = null;
      _replaceClient();
      if (sent) {
        throw AnkiBusyException(action: action, timeout: timeout);
      }
      throw AnkiConnectException(
        'AnkiConnect timed out after ${timeout.inMilliseconds}ms at $endpoint. '
        '${ankiConnectInstallHint()}',
        action: action,
      );
    }
    _inFlight = null;

    final String text;
    try {
      text = await utf8.decoder.bind(response).join();
    } on TimeoutException {
      _abort(request);
      _replaceClient();
      throw AnkiBusyException(action: action, timeout: timeout);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AnkiConnectException(
        'HTTP ${response.statusCode} from AnkiConnect',
        action: action,
        statusCode: response.statusCode,
      );
    }

    late final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (e) {
      throw AnkiConnectException(
        'AnkiConnect returned non-JSON: ${e.message}',
        action: action,
      );
    }

    final map = jsonObject(decoded, 'AnkiConnect response');
    // Empty / missing body makes AnkiConnect reply with a greeting instead of
    // JSON-RPC. That is not a version() success (result would parse as Null).
    if (!map.containsKey('result') && map.containsKey('apiVersion')) {
      throw AnkiConnectException(
        'AnkiConnect returned an apiVersion greeting, not JSON-RPC. '
        'Empty or missing request body (apiVersion=${map['apiVersion']}).',
        action: action,
      );
    }
    return _resultOrThrow(action, map);
  }

  Object? _resultOrThrow(String action, Map<String, Object?> map) {
    final error = map['error'];
    if (error != null) {
      final text = error is String ? error : error.toString();
      if (isAnkiQueueMismatch(text)) {
        throw AnkiQueueMismatchException(text, action: action);
      }
      throw AnkiConnectException(text, action: action);
    }
    return map['result'];
  }

  Future<Object?> _invokeViaIsolate(
    String action,
    Map<String, Object?>? params,
  ) async {
    final payload = <String, Object?>{
      'action': action,
      'version': apiVersion,
      if (apiKey != null) 'key': apiKey,
      if (params != null && params.isNotEmpty) 'params': params,
    };
    final body = jsonEncode(payload);
    final ready = ReceivePort();
    _worker = await Isolate.spawn(ankiHttpIsolateMain, ready.sendPort);
    final send = await ready.first as SendPort;
    ready.close();
    final out = ReceivePort();
    _isoOut = out;
    send.send(<String, Object?>{
      'endpoint': endpoint,
      'body': body,
      'timeoutMs': timeout.inMilliseconds,
      'reply': out.sendPort,
    });
    try {
      await for (final raw in out) {
        final msg = Map<String, Object?>.from(raw as Map);
        if (msg['sent'] == true) {
          _wroteBody = true;
          continue;
        }
        if (msg['ok'] == true) {
          return _decodeHttp(
            action,
            msg['text'] as String,
            msg['status'] as int,
          );
        }
        final kind = (msg['kind'] as String?) ?? '';
        final err = (msg['error'] as String?) ?? 'isolate error';
        if (kind.contains('Socket')) {
          throw AnkiConnectException(
            'AnkiConnect not reachable at $endpoint. '
            '${ankiConnectInstallHint()} ($err)',
            action: action,
          );
        }
        throw AnkiConnectException(
          'AnkiConnect HTTP error at $endpoint: $err',
          action: action,
        );
      }
      throw AnkiConnectException(
        'AnkiConnect isolate ended without a response',
        action: action,
      );
    } finally {
      _isoOut = null;
      out.close();
      _killWorker();
    }
  }

  Object? _decodeHttp(String action, String text, int statusCode) {
    if (statusCode < 200 || statusCode >= 300) {
      throw AnkiConnectException(
        'HTTP $statusCode from AnkiConnect',
        action: action,
        statusCode: statusCode,
      );
    }
    late final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (e) {
      throw AnkiConnectException(
        'AnkiConnect returned non-JSON: ${e.message}',
        action: action,
      );
    }
    final map = jsonObject(decoded, 'AnkiConnect response');
    if (!map.containsKey('result') && map.containsKey('apiVersion')) {
      throw AnkiConnectException(
        'AnkiConnect returned an apiVersion greeting, not JSON-RPC. '
        'Empty or missing request body (apiVersion=${map['apiVersion']}).',
        action: action,
      );
    }
    return _resultOrThrow(action, map);
  }

  Future<int> version() async {
    final result = await invoke(AnkiConnectAction.version.name);
    return jsonInt(result, 'version');
  }

  /// Start reviewer for [name]. Returns false if the deck is missing.
  Future<bool> guiDeckReview(String name) async {
    final result = await invoke(
      AnkiConnectAction.guiDeckReview.name,
      params: <String, Object?>{'name': name},
    );
    return jsonBool(result, 'guiDeckReview');
  }

  /// Current reviewer card, or null if not in review.
  Future<AnkiCurrentCard?> guiCurrentCard() async {
    final result = await invoke(AnkiConnectAction.guiCurrentCard.name);
    if (result == null) return null;
    return AnkiCurrentCard.fromJson(jsonObject(result, 'guiCurrentCard'));
  }

  Future<bool> guiShowQuestion() async {
    final result = await invoke(AnkiConnectAction.guiShowQuestion.name);
    return jsonBool(result, 'guiShowQuestion');
  }

  Future<bool> guiShowAnswer() async {
    final result = await invoke(AnkiConnectAction.guiShowAnswer.name);
    return jsonBool(result, 'guiShowAnswer');
  }

  /// True when Anki's reviewer has a card and window.state == review.
  /// Null if this AnkiConnect build does not expose the action.
  Future<bool?> guiReviewActive() async {
    if (_reviewActiveSupported == false) return null;
    try {
      final result = await invoke(AnkiConnectAction.guiReviewActive.name);
      _reviewActiveSupported = true;
      return jsonBool(result, 'guiReviewActive');
    } on AnkiConnectException catch (e) {
      if (isAnkiUnsupportedAction(e.message)) {
        _reviewActiveSupported = false;
        return null;
      }
      rethrow;
    }
  }

  /// Rate the current card. [ease] is 1 Again … 4 Easy.
  Future<bool> guiAnswerCard(int ease) async {
    if (ease < AnkiEase.again || ease > AnkiEase.easy) {
      throw ArgumentError.value(ease, 'ease', 'Anki ease must be 1–4');
    }
    final result = await invoke(
      AnkiConnectAction.guiAnswerCard.name,
      params: <String, Object?>{'ease': ease},
    );
    return jsonBool(result, 'guiAnswerCard');
  }

  Future<bool> guiUndo() async {
    final result = await invoke(AnkiConnectAction.guiUndo.name);
    return jsonBool(result, 'guiUndo');
  }

  /// Reset Anki's card timer (call when Reliquary shows the card).
  Future<bool> guiStartCardTimer() async {
    final result = await invoke(AnkiConnectAction.guiStartCardTimer.name);
    return jsonBool(result, 'guiStartCardTimer');
  }

  Future<void> close() async {
    _killWorker();
    if (_ownsHttpClient) {
      _httpClient.close(force: true);
    }
  }
}

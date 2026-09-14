/// AnkiConnect transport or `{result, error}` failure.
class AnkiConnectException implements Exception {
  AnkiConnectException(this.message, {this.action, this.statusCode});

  final String message;
  final String? action;
  final int? statusCode;

  @override
  String toString() {
    final buf = StringBuffer('AnkiConnectException');
    if (action != null) buf.write('($action)');
    buf.write(': $message');
    if (statusCode != null) buf.write(' [HTTP $statusCode]');
    return buf.toString();
  }
}

/// AnkiConnect accepted the HTTP request but did not finish in [timeout].
/// AnkiConnect runs on Anki's UI thread — clicking Anki blocks Reliquary.
class AnkiBusyException extends AnkiConnectException {
  AnkiBusyException({String? action, Duration? timeout})
    : super(
        'Anki busy. AnkiConnect is blocked on Anki\'s UI thread'
        '${timeout != null ? ' (waited ${timeout.inMilliseconds}ms)' : ''}. '
        'Leave Anki in the background — do not click it.',
        action: action,
      );
}

/// Anki modal / queue mismatch. Do not retry-spam; Anki is waiting on OK.
class AnkiQueueMismatchException extends AnkiConnectException {
  AnkiQueueMismatchException(String message, {String? action})
    : super(message, action: action);
}

bool isAnkiQueueMismatch(String message) {
  final m = message.toLowerCase();
  return m.contains('not at top of queue') || m.contains('invalidinput');
}

bool isAnkiUnsupportedAction(String message) {
  final m = message.toLowerCase();
  return m.contains('unsupported') ||
      m.contains('invalid action') ||
      m.contains('no such action') ||
      m.contains('unknown action');
}

/// Thrown when [ANKI_THROW_DECK] is missing. Live path and G1 smoke
/// must not guess a deck (never default to the 150k collection).
class MissingThrowawayDeck implements Exception {
  const MissingThrowawayDeck();

  static const message =
      'ANKI_THROW_DECK is required (throwaway deck name). '
      'Refusing to run — will not default to a live collection.';

  @override
  String toString() => 'MissingThrowawayDeck: $message';
}

/// Official AnkiConnect add-on code (brief §4 / §6).
const ankiConnectAddonCode = '2055492159';

const defaultAnkiConnectEndpoint = 'http://127.0.0.1:8765';

/// AnkiConnect protocol version sent on every request.
const ankiConnectApiVersion = 6;

/// Actions Reliquary drives. Names match AnkiConnect; do not invent.
enum AnkiConnectAction {
  guiDeckReview,
  guiCurrentCard,
  guiShowQuestion,
  guiShowAnswer,
  guiAnswerCard,
  guiStartCardTimer,
  guiUndo,
  guiReviewActive,
  version,
}

/// `guiAnswerCard` ease integers (Anki 1–4).
abstract final class AnkiEase {
  static const again = 1;
  static const hard = 2;
  static const good = 3;
  static const easy = 4;
}

/// One-screen install hint if AnkiConnect is missing (UI later).
String ankiConnectInstallHint() =>
    'Install AnkiConnect (add-on $ankiConnectAddonCode) in Anki 2.1+, '
    'then keep Anki running. Reliquary talks to $defaultAnkiConnectEndpoint.';

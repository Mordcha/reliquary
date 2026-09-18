import 'dart:io';

import 'actions.dart';
import 'client.dart';
import 'current_card.dart';
import 'exceptions.dart';
import 'fake_bridge.dart';
import 'review_bridge.dart';
import 'smoke.dart';

/// Launch wiring. Default is FakeAnki. Live requires `RELIQUARY_ANKI=live`
/// **and** `ANKI_THROW_DECK`. Missing deck refuses to start — never guesses.
class ReliquaryAnkiLaunch {
  const ReliquaryAnkiLaunch.fake()
    : live = false,
      deckName = reliquarySmokeDeckName,
      endpoint = defaultAnkiConnectEndpoint;

  const ReliquaryAnkiLaunch.live({
    required this.deckName,
    this.endpoint = defaultAnkiConnectEndpoint,
  }) : live = true;

  static const envFlag = 'RELIQUARY_ANKI';
  static const liveValue = 'live';

  final bool live;
  final String deckName;
  final String endpoint;

  /// Unset / not `live` → FakeAnki. `live` without [ANKI_THROW_DECK]
  /// throws [MissingThrowawayDeck].
  static ReliquaryAnkiLaunch fromEnvironment([Map<String, String>? env]) {
    final e = env ?? Platform.environment;
    final flag = e[envFlag]?.trim().toLowerCase() ?? '';
    if (flag != liveValue) {
      return const ReliquaryAnkiLaunch.fake();
    }
    final smoke = SmokeConfig.fromEnvironment(e);
    if (smoke == null) {
      throw const MissingThrowawayDeck();
    }
    return ReliquaryAnkiLaunch.live(
      deckName: smoke.deckName,
      endpoint: smoke.endpoint,
    );
  }

  AnkiReviewBridge openBridge({AnkiConnectClient? client}) {
    if (!live) return FakeAnkiBridge.sample();
    return LiveAnkiReviewBridge(
      throwawayDeck: deckName,
      client: client ?? AnkiConnectClient(endpoint: endpoint),
    );
  }
}

/// Backoff after a **single** [guiDeckReview] while Qt leaves overview.
/// Never a second [guiDeckReview] — that kicks a reviewing Anki back
/// to overview. Known AnkiConnect race; see `out/p1-enter-review-gate.md`.
const liveReviewRetries = <Duration>[
  Duration(milliseconds: 400),
  Duration(milliseconds: 800),
  Duration(milliseconds: 1600),
];

/// Pause after [guiDeckReview] so Qt can enter the reviewer before
/// [guiShowQuestion]. Needed when Anki is still on deck overview / Study Now.
const liveReviewSettle = Duration(milliseconds: 400);

/// HUD / exception when the single enter lands on overview.
String reviewNotActiveStudyNow([String deck = reliquarySmokeDeckName]) =>
    'Review not active — Study Now on $deck';

/// AnkiConnect-backed reviewer. Construct only with a throwaway deck
/// (`ANKI_THROW_DECK`). Never against the 150k collection. Default
/// `flutter run` uses [FakeAnkiBridge] via [ReliquaryAnkiLaunch].
class LiveAnkiReviewBridge implements AnkiReviewBridge {
  LiveAnkiReviewBridge({
    required String throwawayDeck,
    AnkiConnectClient? client,
    this.dueRemaining = 0,
    this.reviewSettle = liveReviewSettle,
    List<Duration>? reviewRetries,
  }) : throwawayDeck = _requireThrowaway(throwawayDeck),
       client = client ?? AnkiConnectClient(),
       reviewRetries = reviewRetries ?? liveReviewRetries;

  static String _requireThrowaway(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const MissingThrowawayDeck();
    }
    return trimmed;
  }

  /// Deck [guiDeckReview] is allowed to open. Never a live collection name.
  final String throwawayDeck;

  final AnkiConnectClient client;

  /// Tests set [Duration.zero]. Live GUI uses [liveReviewSettle].
  final Duration reviewSettle;

  /// Handshake waits. Tests pass `[Duration.zero]`.
  final List<Duration> reviewRetries;

  /// Cached HUD placeholder. Never filled by a collection scan.
  @override
  int dueRemaining;

  /// Cached overdue stub for Siege HP. Never filled by `cardsInfo` / `findNotes`.
  @override
  int cachedOverdueEstimate = 0;

  @override
  Future<bool> startDeckReview(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const MissingThrowawayDeck();
    }
    if (trimmed != throwawayDeck) {
      throw AnkiConnectException(
        'Live path refuses deck "$trimmed"; throwaway is $throwawayDeck',
        action: 'guiDeckReview',
      );
    }
    if (await attachIfThrowawayReview() != null) {
      return true;
    }
    // Exactly one guiDeckReview per enter. Never loop — a second call
    // while Anki is reviewing kicks it back to overview.
    final started = await client.guiDeckReview(throwawayDeck);
    if (!started) return false;
    if (await _pollUntilActive() != null) return true;
    throw AnkiConnectException(
      reviewNotActiveStudyNow(throwawayDeck),
      action: 'guiCurrentCard',
    );
  }

  bool _isThrowawayCard(AnkiCurrentCard card) => card.deckName == throwawayDeck;

  /// Attach only: never guiDeckReview / overview / browser.
  @override
  Future<AnkiCurrentCard?> attachIfThrowawayReview() async {
    final active = await client.guiReviewActive();
    final card = await client.guiCurrentCard();
    if (card == null) return null;
    if (active == false) return null;
    if (!_isThrowawayCard(card)) return null;
    return card;
  }

  /// After a single guiDeckReview: poll. Never call guiDeckReview again.
  Future<AnkiCurrentCard?> _pollUntilActive() async {
    final delays = reviewRetries.isEmpty
        ? <Duration>[reviewSettle]
        : reviewRetries;
    for (final delay in delays) {
      if (delay > Duration.zero) {
        await Future<void>.delayed(delay);
      }
      final card = await _probeReview();
      if (card != null) return card;
    }
    return null;
  }

  /// guiShowQuestion + guiReviewActive + guiCurrentCard. No guiDeckReview.
  Future<AnkiCurrentCard?> _probeReview() async {
    await client.guiShowQuestion();
    final active = await client.guiReviewActive();
    final card = await client.guiCurrentCard();
    if (card == null) return null;
    if (active == false) return null;
    if (!_isThrowawayCard(card)) return null;
    return card;
  }

  Future<AnkiCurrentCard?> _enterReviewOnce() async {
    final attached = await attachIfThrowawayReview();
    if (attached != null) return attached;
    final started = await client.guiDeckReview(throwawayDeck);
    if (!started) return null;
    return _pollUntilActive();
  }

  @override
  Future<AnkiCurrentCard?> currentCard() => client.guiCurrentCard();

  @override
  Future<bool> showQuestion() => client.guiShowQuestion();

  @override
  Future<bool> showAnswer() => client.guiShowAnswer();

  @override
  Future<bool> isReviewActive() async {
    final active = await client.guiReviewActive();
    if (active != null) return active;
    final card = await client.guiCurrentCard();
    return card != null;
  }

  @override
  Future<bool> isShowingCard(int cardId) async {
    final active = await client.guiReviewActive();
    final card = await client.guiCurrentCard();
    if (card == null) return false;
    if (active == false) return false;
    if (!_isThrowawayCard(card)) return false;
    return card.cardId == cardId;
  }

  @override
  Future<bool> answerCard(int ease, {int? expectedCardId}) async {
    if (expectedCardId != null && !await isShowingCard(expectedCardId)) {
      await _enterReviewOnce();
      return false;
    }
    try {
      return await client.guiAnswerCard(ease);
    } on AnkiQueueMismatchException {
      rethrow;
    }
  }

  /// AnkiConnect `guiUndo` is `self.window().undo(); return True` (`mw.undo()`).
  /// It does not `nextCard` or force-redraw the undone card. Reliquary must
  /// not invent a redraw (`guiDeckReview` while reviewing is forbidden).
  @override
  Future<bool> undo({int? expectedCardId}) async {
    try {
      final ok = await client.guiUndo();
      if (!ok) return false;
      return true;
    } on AnkiQueueMismatchException {
      rethrow;
    }
  }

  @override
  Future<bool> startCardTimer() => client.guiStartCardTimer();

  @override
  Future<void> close() => client.close();
}

/// One-screen install hint if AnkiConnect is missing (HUD can show this).
String liveAnkiUnavailableHint() => ankiConnectInstallHint();

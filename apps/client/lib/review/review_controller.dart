import 'package:flutter/foundation.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_game/game.dart';
import 'package:reliquary_save/save.dart';

import '../vault/save_lore_sink.dart';
import '../vault/session_sync.dart';

/// Wires [SortieSession] to an [AnkiReviewBridge].
///
/// AnkiConnect stays behind the bridge. Widget tests inject [FakeAnkiBridge].
class ReviewController extends ChangeNotifier {
  ReviewController({
    required this.bridge,
    SortieSession? session,
    this.save,
    List<LoreCandidate>? lorePool,
    this.deckName = reliquarySmokeDeckName,
    this.rank = '—',
    this.shield = 0,
  }) : lorePool = lorePool ?? const <LoreCandidate>[],
       session =
           session ??
           SortieSession(loreSink: save == null ? null : SaveLoreSink(save));

  final AnkiReviewBridge bridge;
  SortieSession session;
  final SaveStore? save;
  final List<LoreCandidate> lorePool;
  final String deckName;

  /// HUD placeholders (G2). Rank/shield are not combat-sim yet.
  String rank;
  int shield;

  AnkiCurrentCard? _card;
  bool _answerVisible = false;
  bool _paused = false;
  bool _busy = false;
  bool _started = false;
  String? _status;

  final List<CombatSnapshot> _undoStack = <CombatSnapshot>[];

  AnkiCurrentCard? get card => _card;
  bool get answerVisible => _answerVisible;
  bool get paused => _paused;
  bool get started => _started;
  bool get busy => _busy;
  String? get status => _status;

  static const statusAnkiBusy = 'Anki busy';
  static const statusReviewNotActive = 'Review not active';
  static const statusAnkiUndoFailed = 'Anki undo failed';
  static const statusDeckNotInReview = 'Deck not in review';

  /// Enter landed on Anki overview. Operator: Study Now, then Space.
  /// See `out/p1-enter-review-gate.md`.
  static String statusStudyNow([String deck = reliquarySmokeDeckName]) =>
      reviewNotActiveStudyNow(deck);

  /// Live AnkiConnect `guiUndo` is `mw.undo()` only — no reviewer redraw.
  /// See `out/p0-undo-paper-gate.md`.
  static const statusSchedulerUndoOnly =
      'scheduler undo only — paper not restored';

  /// Alias of [statusSchedulerUndoOnly].
  static const statusUndoDidNotRestorePaper = statusSchedulerUndoOnly;

  static bool isReviewNotActiveStatus(String? s) {
    if (s == null) return false;
    return s == statusReviewNotActive ||
        s.startsWith('$statusReviewNotActive —');
  }

  bool get hasCard => _card != null;

  bool get _statusHidesCard =>
      _status == statusAnkiBusy ||
      isReviewNotActiveStatus(_status) ||
      _status == statusAnkiUndoFailed ||
      _status == statusDeckNotInReview ||
      _status == statusSchedulerUndoOnly ||
      (_status != null && isAnkiQueueMismatch(_status!));

  bool get canShowAnswer =>
      !_paused &&
      !_busy &&
      hasCard &&
      !_answerVisible &&
      session.timer.phase == CardPhase.question;

  bool get canRate => !_paused && !_busy && hasCard && _answerVisible;

  bool get canUndo => !_paused && !_busy && _undoStack.isNotEmpty;

  int get hp => session.hp;
  int get maxHp => session.config.maxHp;
  int get combo => session.combo;
  int get dueRemaining => bridge.dueRemaining;
  int get cachedOverdueEstimate => bridge.cachedOverdueEstimate;
  int get chamberRemaining => session.enemyHpRemaining;
  int get chamberSize => session.enemyHpMax;

  int get chamberIndex {
    if (chamberSize <= 0) return 0;
    final cleared = chamberSize - chamberRemaining;
    if (chamberRemaining <= 0) return chamberSize;
    return (cleared + 1).clamp(1, chamberSize);
  }

  CardPhase get phase => session.timer.phase;

  int get timerSeconds {
    final ms = session.timer.remaining.inMilliseconds;
    if (ms <= 0) return 0;
    return (ms / 1000).ceil();
  }

  double get timerProgress {
    final limit = session.timer.limitForPhase;
    if (limit == Duration.zero) return 0;
    final rem = session.timer.remaining;
    final t = rem.inMilliseconds / limit.inMilliseconds;
    if (t < 0) return 0;
    if (t > 1) return 1;
    return t;
  }

  bool get timerInDanger {
    if (phase != CardPhase.question && phase != CardPhase.answer) {
      return false;
    }
    return timerSeconds <= 3;
  }

  /// HTML for the center surface. Empty when paused, no card, or a
  /// visible Anki failure (do not look like an empty queue success).
  String get displayedHtml {
    if (_paused) return '';
    if (_statusHidesCard) return '';
    final c = _card;
    if (c == null) return '';
    return _answerVisible ? c.answer : c.question;
  }

  String _statusFor(AnkiConnectException e) {
    if (e is AnkiBusyException) return statusAnkiBusy;
    if (e is AnkiQueueMismatchException || isAnkiQueueMismatch(e.message)) {
      return e.message;
    }
    if (e.message.contains('Review not active')) {
      if (e.message.contains('Study Now')) return e.message;
      return statusStudyNow(deckName);
    }
    if (e.message.contains('timed out')) return statusAnkiBusy;
    return e.message;
  }

  bool get _needsHandshake =>
      isReviewNotActiveStatus(_status) ||
      (_status != null && isAnkiQueueMismatch(_status!));

  /// Start a new sortie from the Map picker. Clears undo; does not fetch.
  void beginSortie(SortieLaunch launch) {
    _undoStack.clear();
    _paused = false;
    _started = false;
    _busy = false;
    _answerVisible = false;
    _card = null;
    _status = null;
    session = SortieSession(
      mode: launch.mode,
      hardcore: launch.hardcore,
      chamberSize: launch.chamberSize,
      vaultLength: launch.vaultLength,
      cachedOverdue: launch.mode == SortieMode.siege
          ? (launch.cachedOverdue > 0
                ? launch.cachedOverdue
                : cachedOverdueEstimate)
          : launch.cachedOverdue,
      loreSink: session.loreSink,
    );
    _syncRank();
    notifyListeners();
  }

  void _syncRank() {
    switch (session.mode) {
      case SortieMode.patrol:
        rank = '—';
      case SortieMode.siege:
        rank = session.bossHp <= 0 && session.bossMaxHp > 0 ? 'CLEAR' : 'SIEGE';
      case SortieMode.deepVault:
        final g = session.vaultGrade;
        rank = g == null ? 'VAULT' : g.letter;
    }
  }

  Future<void> start() async {
    _busy = true;
    _paused = false;
    _answerVisible = false;
    _undoStack.clear();
    _status = null;
    _started = false;
    notifyListeners();
    try {
      final ok = await bridge.startDeckReview(deckName);
      if (!ok) {
        _card = null;
        _status = statusDeckNotInReview;
        return;
      }
      await _loadQuestion(requireReview: true);
      _started = _card != null;
      if (!_started && (_status == null || _status == 'No cards remaining')) {
        _status = statusStudyNow(deckName);
      }
    } on AnkiConnectException catch (e) {
      _started = false;
      _card = null;
      _status = _statusFor(e);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Space/Enter: reveal on the question; Strike/Good (ease 3) on the answer.
  /// No-ops while busy so a held key cannot double-rate.
  Future<void> onSpaceOrEnter() async {
    if (_needsHandshake && !_busy) {
      await retryHandshake();
      return;
    }
    if (canShowAnswer) {
      await showAnswer();
      return;
    }
    if (canRate) {
      await rate(Ease.good);
    }
  }

  /// Operator-triggered re-enter of Reliquary::_smoke review. Not a spam loop.
  /// Attach-only if Anki is already reviewing; one enter only if it is not.
  Future<void> retryHandshake() async {
    final alreadyBusy = _busy;
    if (!alreadyBusy) {
      _busy = true;
      _status = null;
      notifyListeners();
    }
    try {
      final attached = await bridge.attachIfThrowawayReview();
      if (attached != null) {
        await _loadQuestion(requireReview: true);
        _started = _card != null;
        if (!_started) {
          _status = statusStudyNow(deckName);
        }
        return;
      }
      final ok = await bridge.startDeckReview(deckName);
      if (!ok) {
        _card = null;
        _started = false;
        _status = statusDeckNotInReview;
        return;
      }
      await _loadQuestion(requireReview: true);
      _started = _card != null;
      if (!_started) {
        _status = statusStudyNow(deckName);
      }
    } on AnkiConnectException catch (e) {
      _started = false;
      _card = null;
      _status = _statusFor(e);
    } finally {
      if (!alreadyBusy) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> showAnswer() async {
    if (!canShowAnswer) return;
    _busy = true;
    notifyListeners();
    try {
      if (!await bridge.isReviewActive()) {
        _status = statusReviewNotActive;
        return;
      }
      final ok = await bridge.showAnswer();
      if (!ok) {
        _status = statusReviewNotActive;
        return;
      }
      session.revealAnswer(fromTimeout: false);
      _answerVisible = true;
      _status = null;
    } on AnkiConnectException catch (e) {
      _status = _statusFor(e);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> rate(Ease ease) async {
    if (!canRate) return;
    _busy = true;
    notifyListeners();
    try {
      final shownId = _card?.cardId;
      if (shownId != null && !await bridge.isShowingCard(shownId)) {
        _status = statusReviewNotActive;
        await retryHandshake();
        return;
      }
      _undoStack.add(session.snapshot());
      final owned = save?.discoveredIds() ?? const <String>{};
      final pool = [
        for (final c in lorePool)
          if (!owned.contains(c.id)) c,
      ];
      final outcome = session.rate(ease, lorePool: pool);
      try {
        final ok = await bridge.answerCard(
          ease.ankiEase,
          expectedCardId: shownId,
        );
        if (!ok) {
          final snap = _undoStack.removeLast();
          session.restore(snap);
          _status = statusReviewNotActive;
          return;
        }
      } on AnkiQueueMismatchException catch (e) {
        final snap = _undoStack.removeLast();
        session.restore(snap);
        _status = e.message;
        return;
      } on AnkiConnectException catch (e) {
        final snap = _undoStack.removeLast();
        session.restore(snap);
        _status = _statusFor(e);
        return;
      }
      _persist(walletDelta: outcome.shardsGained);
      _syncRank();
      _answerVisible = false;
      await _loadQuestion();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> undoLast() async {
    if (!canUndo) return;
    _busy = true;
    notifyListeners();
    try {
      final postGoodId = _card?.cardId;
      final ok = await bridge.undo(expectedCardId: postGoodId);
      if (!ok) {
        _status = statusAnkiUndoFailed;
        return;
      }
      final snap = _undoStack.removeLast();
      final shardDelta = session.shards - snap.shards;
      session.restore(snap);
      _persist(walletDelta: -shardDelta);
      _syncRank();
      _answerVisible = false;
      await bridge.showQuestion();
      var card = await bridge.currentCard();
      if (card == null || card.cardId == postGoodId) {
        card = await bridge.attachIfThrowawayReview();
      }
      if (card == null || card.cardId == postGoodId) {
        // Live Anki greys the post-Good card; do not keep showing it as undone.
        _card = null;
        _status = statusSchedulerUndoOnly;
        return;
      }
      _card = card;
      _status = null;
      await bridge.startCardTimer();
      session.beginCard();
    } on AnkiQueueMismatchException catch (e) {
      _status = e.message;
    } on AnkiConnectException catch (e) {
      _status = _statusFor(e);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void togglePause() {
    if (_paused) {
      resume();
    } else {
      pause();
    }
  }

  void pause() {
    if (_paused) return;
    _paused = true;
    session.timer.pause();
    notifyListeners();
  }

  void resume() {
    if (!_paused) return;
    _paused = false;
    session.timer.resume();
    notifyListeners();
  }

  /// Advance the review timer. No-op while paused. Tests call this
  /// directly; the shell ticks when [ReviewShell.autoTick] is true.
  Future<void> tick(Duration dt) async {
    if (_paused || _busy || !_started) return;
    final fired = session.timer.tick(dt);
    if (fired) {
      await _onTimeout();
    } else {
      notifyListeners();
    }
  }

  Future<void> _onTimeout() async {
    _busy = true;
    notifyListeners();
    var autoAgain = false;
    try {
      final out = session.onTimeout();
      autoAgain = out.hardcoreAutoAgain;
      if (out.answerShown) {
        _answerVisible = true;
        try {
          await bridge.showAnswer();
        } on AnkiConnectException catch (e) {
          _status = _statusFor(e);
        }
      }
    } finally {
      _busy = false;
      notifyListeners();
    }
    if (autoAgain) {
      await rate(Ease.again);
    }
  }

  Future<void> _loadQuestion({bool requireReview = false}) async {
    try {
      _card = await bridge.currentCard();
      _answerVisible = false;
      if (_card == null) {
        if (requireReview) {
          _status = statusStudyNow(deckName);
          return;
        }
        session.finalizeVaultIfNeeded();
        _syncRank();
        _status = session.vaultGrade != null
            ? 'Vault ${session.vaultGrade!.letter}'
            : 'No cards remaining';
        return;
      }
      _status = null;
      await bridge.showQuestion();
      await bridge.startCardTimer();
      session.beginCard();
    } on AnkiConnectException catch (e) {
      _card = null;
      _status = _statusFor(e);
    }
  }

  void _persist({int walletDelta = 0}) {
    final store = save;
    if (store == null || !store.isOpen) return;
    persistSortie(store, session, walletDelta: walletDelta);
  }

  void applySettings(SettingsStub settings) {
    session.hardcore = settings.hardcore;
    session.timer.questionLimit = Duration(seconds: settings.questionSeconds);
    session.timer.answerLimit = Duration(seconds: settings.answerSeconds);
    shield = settings.dailyShieldCharges;
    _syncRank();
    notifyListeners();
  }

  @override
  void dispose() {
    bridge.close();
    super.dispose();
  }
}

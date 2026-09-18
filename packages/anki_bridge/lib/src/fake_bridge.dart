import 'current_card.dart';
import 'exceptions.dart';
import 'review_bridge.dart';

/// Throwaway deck name for G1/G2 smoke when Desktop Anki returns.
/// Live smoke still requires `ANKI_THROW_DECK` — this is not a default.
const reliquarySmokeDeckName = 'Reliquary::_smoke';

/// One fake reviewer card. HTML is for the card surface — do not log it.
class FakeReviewCard {
  const FakeReviewCard({
    required this.cardId,
    required this.questionHtml,
    required this.answerHtml,
    this.css,
    this.deckName = reliquarySmokeDeckName,
    this.modelName = 'Basic',
    this.buttons = const <int>[1, 2, 3, 4],
    this.front = '',
    this.back = '',
  });

  final int cardId;
  final String questionHtml;
  final String answerHtml;
  final String? css;
  final String deckName;
  final String modelName;
  final List<int> buttons;
  final String front;
  final String back;

  AnkiCurrentCard toCurrentCard() {
    return AnkiCurrentCard(
      cardId: cardId,
      question: questionHtml,
      answer: answerHtml,
      deckName: deckName,
      modelName: modelName,
      fieldOrder: 0,
      fields: <String, AnkiField>{
        'Front': AnkiField(value: front, order: 0),
        'Back': AnkiField(value: back, order: 1),
      },
      buttons: buttons,
      css: css,
    );
  }

  @override
  String toString() =>
      'FakeReviewCard(cardId: $cardId, deckName: $deckName, '
      'buttons: $buttons)';
}

/// In-memory Anki reviewer. No HTTP. Widget tests and the G2 desktop
/// launch (AnkiConnect blocked) use this.
class FakeAnkiBridge implements AnkiReviewBridge {
  FakeAnkiBridge({
    List<FakeReviewCard>? queue,
    int? dueRemaining,
    int? overdueEstimate,
  }) : queue = List<FakeReviewCard>.unmodifiable(
         queue ?? FakeAnkiBridge.sampleQueue(),
       ) {
    _dueRemaining = dueRemaining ?? this.queue.length;
    cachedOverdueEstimate = overdueEstimate ?? this.queue.length;
  }

  /// Twenty sci-fantasy stubs. First card has stable copy for widget tests.
  factory FakeAnkiBridge.sample({
    int count = 20,
    int? dueRemaining,
    int? overdueEstimate,
  }) {
    return FakeAnkiBridge(
      queue: sampleQueue(count: count),
      dueRemaining: dueRemaining,
      overdueEstimate: overdueEstimate,
    );
  }

  static List<FakeReviewCard> sampleQueue({int count = 20}) {
    final n = count < 1 ? 1 : count;
    return [for (var i = 0; i < n; i++) _sampleCard(i)];
  }

  static FakeReviewCard _sampleCard(int i) {
    if (i == 0) {
      return const FakeReviewCard(
        cardId: 9001,
        questionHtml: '<div>Name the vault&#39;s only study verb.</div>',
        answerHtml:
            '<div>Name the vault&#39;s only study verb.</div>'
            '<hr><div>Answering the card.</div>',
        front: "Name the vault's only study verb.",
        back: 'Answering the card.',
      );
    }
    if (i == 1) {
      return const FakeReviewCard(
        cardId: 9002,
        questionHtml: '<div>What is a due card in the Reliquary?</div>',
        answerHtml:
            '<div>What is a due card in the Reliquary?</div>'
            '<hr><div>A mnemonic parasite — a rift-beast.</div>',
        front: 'What is a due card in the Reliquary?',
        back: 'A mnemonic parasite — a rift-beast.',
      );
    }
    final n = i + 1;
    return FakeReviewCard(
      cardId: 9100 + i,
      questionHtml: '<div>Vault seal $n: name the parasite class.</div>',
      answerHtml:
          '<div>Vault seal $n: name the parasite class.</div>'
          '<hr><div>Mnemonic rift-beast, class $n.</div>',
      front: 'Vault seal $n: name the parasite class.',
      back: 'Mnemonic rift-beast, class $n.',
    );
  }

  final List<FakeReviewCard> queue;

  /// Action names, in order. Never includes card HTML.
  final List<String> actions = <String>[];

  /// Anki ease integers committed this session (1–4).
  final List<int> ratings = <int>[];

  int index = 0;
  bool showingAnswer = false;
  bool inReview = false;
  String? lastDeckName;
  int _dueRemaining = 0;

  /// When true, [undo] returns false and does not roll back the fake queue.
  bool undoReturnsFalse = false;

  /// Test hook: throw instead of committing [answerCard]. Client tests
  /// inject [AnkiBusyException] without a live AnkiConnect hang.
  AnkiConnectException? failAnswerWith;

  /// Default true: [undo] rolls the fake queue back to the undone card.
  /// Set false to match live AnkiConnect (`mw.undo()` greys the current
  /// card and does not redraw the previous one).
  bool undoRestoresPaper = true;

  /// Stub overdue count for Siege HP. Frozen; never a live search.
  @override
  int cachedOverdueEstimate = 0;

  @override
  int get dueRemaining => _dueRemaining;

  bool get hasCard => inReview && index >= 0 && index < queue.length;

  FakeReviewCard? get currentFake => hasCard ? queue[index] : null;

  @override
  Future<bool> startDeckReview(String name) async {
    actions.add('guiDeckReview');
    lastDeckName = name;
    inReview = queue.isNotEmpty;
    index = 0;
    showingAnswer = false;
    ratings.clear();
    _dueRemaining = queue.length;
    return inReview;
  }

  @override
  Future<AnkiCurrentCard?> currentCard() async {
    actions.add('guiCurrentCard');
    if (suppressCurrentCard) return null;
    final card = currentFake;
    if (card == null) return null;
    return card.toCurrentCard();
  }

  @override
  Future<bool> showQuestion() async {
    actions.add('guiShowQuestion');
    if (!inReview) return false;
    showingAnswer = false;
    return hasCard;
  }

  @override
  Future<bool> showAnswer() async {
    actions.add('guiShowAnswer');
    if (!hasCard) return false;
    showingAnswer = true;
    return true;
  }

  @override
  Future<bool> answerCard(int ease, {int? expectedCardId}) async {
    if (ease < 1 || ease > 4) {
      throw ArgumentError.value(ease, 'ease', 'Anki ease must be 1–4');
    }
    actions.add('guiAnswerCard');
    final fail = failAnswerWith;
    if (fail != null) {
      throw fail;
    }
    if (!hasCard) return false;
    if (expectedCardId != null && currentFake!.cardId != expectedCardId) {
      return false;
    }
    ratings.add(ease);
    index += 1;
    showingAnswer = false;
    if (_dueRemaining > 0) _dueRemaining -= 1;
    return true;
  }

  @override
  Future<bool> undo({int? expectedCardId}) async {
    actions.add('guiUndo');
    if (undoReturnsFalse) return false;
    if (ratings.isEmpty) return false;
    ratings.removeLast();
    _dueRemaining += 1;
    if (!undoRestoresPaper) {
      // Scheduler undo only — leave the post-Good card as current.
      return true;
    }
    index -= 1;
    if (index < 0) index = 0;
    showingAnswer = false;
    return true;
  }

  @override
  Future<bool> isReviewActive() async => inReview && hasCard;

  @override
  Future<bool> isShowingCard(int cardId) async =>
      inReview && currentFake?.cardId == cardId;

  /// When true, [currentCard] returns null (Anki grey / no reviewer card).
  bool suppressCurrentCard = false;

  @override
  Future<AnkiCurrentCard?> attachIfThrowawayReview() async {
    actions.add('attachIfThrowawayReview');
    if (!inReview || suppressCurrentCard) return null;
    final card = currentFake;
    if (card == null) return null;
    return card.toCurrentCard();
  }

  @override
  Future<bool> startCardTimer() async {
    actions.add('guiStartCardTimer');
    return hasCard;
  }

  @override
  Future<void> close() async {
    inReview = false;
  }
}

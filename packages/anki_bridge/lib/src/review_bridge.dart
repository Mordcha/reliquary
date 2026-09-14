import 'current_card.dart';

/// Reviewer-facing Anki operations. Live talks to AnkiConnect; tests use
/// [FakeAnkiBridge]. Never scans the collection.
///
/// G2 HUD must not require a live AnkiConnect endpoint.
abstract class AnkiReviewBridge {
  /// Start the reviewer for [name]. Returns false if the deck is missing.
  Future<bool> startDeckReview(String name);

  /// Current reviewer card, or null if not in review / queue empty.
  Future<AnkiCurrentCard?> currentCard();

  Future<bool> showQuestion();

  Future<bool> showAnswer();

  /// Rate the current card. [ease] is 1 Again … 4 Easy.
  /// [expectedCardId] is the card Reliquary is showing; live refuses to
  /// answer if Anki's current card differs.
  Future<bool> answerCard(int ease, {int? expectedCardId});

  Future<bool> undo({int? expectedCardId});

  /// Anki reviewer is actually in review (not deck overview / deck list).
  Future<bool> isReviewActive();

  /// Anki's current cardId matches the card Reliquary is drawing.
  Future<bool> isShowingCard(int cardId);

  /// If Anki is already reviewing the throwaway, return that card.
  /// Never [guiDeckReview] / overview / browser.
  Future<AnkiCurrentCard?> attachIfThrowawayReview();

  /// Reset Anki's card timer (call when Reliquary shows the card).
  Future<bool> startCardTimer();

  /// HUD due remaining. Fake returns the stub queue; live is a cache
  /// placeholder (no `findNotes` / `cardsInfo`).
  int get dueRemaining;

  /// Cached overdue estimate for Siege boss HP. FakeAnki supplies a stub.
  /// Never filled by a live collection scan.
  int get cachedOverdueEstimate;

  Future<void> close();
}

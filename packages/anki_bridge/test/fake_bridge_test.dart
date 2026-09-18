import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:test/test.dart';

void main() {
  group('FakeAnkiBridge', () {
    test('sample queue is 20 cards on Reliquary::_smoke', () {
      final fake = FakeAnkiBridge.sample();
      expect(fake.queue, hasLength(20));
      expect(fake.queue.first.deckName, reliquarySmokeDeckName);
      expect(fake.dueRemaining, 20);
      expect(fake.cachedOverdueEstimate, 20);
    });

    test('overdue estimate is a frozen stub, not a live scan', () {
      final fake = FakeAnkiBridge.sample(count: 5, overdueEstimate: 40);
      expect(fake.cachedOverdueEstimate, 40);
      expect(fake.dueRemaining, 5);
    });

    test('start / question / answer / Good / undo without HTTP', () async {
      final fake = FakeAnkiBridge.sample(count: 3);
      expect(await fake.startDeckReview(reliquarySmokeDeckName), isTrue);
      expect(fake.lastDeckName, reliquarySmokeDeckName);

      final q = await fake.currentCard();
      expect(q, isNotNull);
      expect(q!.cardId, 9001);
      expect(q.buttons, [1, 2, 3, 4]);
      expect(fake.showingAnswer, isFalse);

      expect(await fake.showAnswer(), isTrue);
      expect(fake.showingAnswer, isTrue);

      expect(await fake.answerCard(AnkiEase.good), isTrue);
      expect(fake.ratings, [3]);
      expect(fake.index, 1);
      expect(fake.dueRemaining, 2);
      expect(fake.showingAnswer, isFalse);

      expect(await fake.undo(), isTrue);
      expect(fake.ratings, isEmpty);
      expect(fake.index, 0);
      expect(fake.dueRemaining, 3);

      expect(fake.actions, [
        'guiDeckReview',
        'guiCurrentCard',
        'guiShowAnswer',
        'guiAnswerCard',
        'guiUndo',
      ]);
    });

    test('failAnswerWith throws without rating', () async {
      final fake = FakeAnkiBridge.sample(count: 1);
      await fake.startDeckReview(reliquarySmokeDeckName);
      fake.failAnswerWith = AnkiBusyException(
        action: 'guiAnswerCard',
        timeout: const Duration(milliseconds: 200),
      );
      await expectLater(
        fake.answerCard(AnkiEase.good),
        throwsA(isA<AnkiBusyException>()),
      );
      expect(fake.ratings, isEmpty);
      expect(fake.index, 0);
    });

    test('answerCard rejects ease outside 1–4', () async {
      final fake = FakeAnkiBridge.sample(count: 1);
      await fake.startDeckReview(reliquarySmokeDeckName);
      await expectLater(
        () => fake.answerCard(0),
        throwsA(isA<ArgumentError>()),
      );
      expect(fake.ratings, isEmpty);
    });

    test('queue empty after last rating; currentCard is null', () async {
      final fake = FakeAnkiBridge.sample(count: 1);
      await fake.startDeckReview(reliquarySmokeDeckName);
      await fake.showAnswer();
      await fake.answerCard(AnkiEase.easy);
      expect(fake.dueRemaining, 0);
      expect(await fake.currentCard(), isNull);
    });

    test('undoRestoresPaper false leaves post-Good card as current', () async {
      final fake = FakeAnkiBridge.sample(count: 3);
      fake.undoRestoresPaper = false;
      await fake.startDeckReview(reliquarySmokeDeckName);
      await fake.showAnswer();
      expect(await fake.answerCard(AnkiEase.good), isTrue);
      expect(fake.index, 1);
      expect(await fake.currentCard(), isNotNull);
      expect((await fake.currentCard())!.cardId, 9002);

      expect(await fake.undo(), isTrue);
      expect(fake.ratings, isEmpty);
      expect(fake.index, 1, reason: 'live-like: paper stays on post-Good card');
      expect((await fake.currentCard())!.cardId, 9002);
    });

    test('does not expose a live endpoint', () {
      final fake = FakeAnkiBridge.sample(count: 1);
      expect(fake, isA<AnkiReviewBridge>());
      expect(fake, isNot(isA<LiveAnkiReviewBridge>()));
      expect(fake, isNot(isA<AnkiConnectClient>()));
    });
  });
}

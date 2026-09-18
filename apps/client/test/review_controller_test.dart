import 'package:flutter_test/flutter_test.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_client/review/card_surface.dart';
import 'package:reliquary_client/review/review_controller.dart';
import 'package:reliquary_client/vault/save_lore_sink.dart';
import 'package:reliquary_game/game.dart';
import 'package:reliquary_save/save.dart';

void main() {
  test('htmlToPlainText strips tags and decodes entities', () {
    expect(
      htmlToPlainText(
        '<div>Name the vault&#39;s only study verb.</div><hr><div>Answering the card.</div>',
      ),
      "Name the vault's only study verb.\n\nAnswering the card.",
    );
  });

  test(
    'FakeAnkiBridge 20-card loop uses SortieSession; undo restores',
    () async {
      final bridge = FakeAnkiBridge.sample(count: 20);
      final c = ReviewController(bridge: bridge);
      await c.start();
      expect(c.hasCard, isTrue);
      expect(c.dueRemaining, 20);
      expect(c.hp, 10);
      expect(c.combo, 0);

      for (var i = 0; i < 20; i++) {
        expect(c.hasCard, isTrue, reason: 'card $i');
        await c.showAnswer();
        expect(c.answerVisible, isTrue);
        await c.rate(i == 5 ? Ease.again : Ease.good);
      }

      expect(bridge.ratings, hasLength(20));
      expect(bridge.ratings.where((e) => e == 3), hasLength(19));
      expect(bridge.ratings[5], 1);
      expect(c.hasCard, isFalse);
      expect(c.dueRemaining, 0);
      expect(c.session.ratedThisRun, 20);
      expect(c.hp, 9);
      // 19 Goods, 1 Again in the middle: combo ends at 14 (cards 6–19).
      expect(c.combo, 14);

      await c.undoLast();
      expect(c.hasCard, isTrue);
      expect(c.dueRemaining, 1);
      expect(c.session.ratedThisRun, 19);
      expect(bridge.ratings, hasLength(19));
      expect(c.card!.cardId, 9119);
      expect(c.answerVisible, isFalse);
      expect(c.status, isNull);
    },
  );

  test('undo after Good redraws the undone card, not the next one', () async {
    final bridge = FakeAnkiBridge.sample(count: 3);
    final c = ReviewController(bridge: bridge);
    await c.start();
    expect(c.card!.cardId, 9001);
    await c.showAnswer();
    await c.rate(Ease.good);
    expect(c.card!.cardId, 9002);
    expect(c.displayedHtml, contains('due card'));
    await c.undoLast();
    expect(c.card!.cardId, 9001);
    expect(c.answerVisible, isFalse);
    expect(c.displayedHtml, contains("only study verb"));
    expect(c.combo, 0);
    expect(c.status, isNull);
    expect(bridge.actions, contains('guiShowQuestion'));
    expect(bridge.actions.last, 'guiStartCardTimer');
  });

  test(
    'grey Anki after undo hides paper and does not keep post-Good card',
    () async {
      final bridge = FakeAnkiBridge.sample(count: 3);
      final c = ReviewController(bridge: bridge);
      await c.start();
      await c.showAnswer();
      await c.rate(Ease.good);
      expect(c.card!.cardId, 9002);
      expect(c.combo, 1);
      bridge.actions.clear();
      bridge.suppressCurrentCard = true;
      await c.undoLast();
      expect(c.combo, 0);
      expect(c.status, ReviewController.statusSchedulerUndoOnly);
      expect(c.status, 'scheduler undo only — paper not restored');
      expect(c.displayedHtml, isEmpty);
      expect(c.card, isNull);
      expect(bridge.actions, isNot(contains('guiDeckReview')));
    },
  );

  test('scheduler undo without paper restore clears post-Good card', () async {
    final bridge = FakeAnkiBridge.sample(count: 3);
    bridge.undoRestoresPaper = false;
    final c = ReviewController(bridge: bridge);
    await c.start();
    await c.showAnswer();
    await c.rate(Ease.good);
    expect(c.card!.cardId, 9002);
    expect(c.combo, 1);
    expect(c.displayedHtml, contains('due card'));
    bridge.actions.clear();
    await c.undoLast();
    expect(c.combo, 0, reason: 'CombatSnapshot still restores');
    expect(
      bridge.ratings,
      isEmpty,
      reason: 'FakeAnki scheduler undo still runs',
    );
    expect(c.status, ReviewController.statusSchedulerUndoOnly);
    expect(c.status, 'scheduler undo only — paper not restored');
    expect(c.displayedHtml, isEmpty);
    expect(c.card, isNull);
    expect(c.hasCard, isFalse);
    expect(bridge.actions, isNot(contains('guiDeckReview')));
  });

  test('normal timeout shows answer and does not auto-rate', () async {
    final bridge = FakeAnkiBridge.sample(count: 2);
    final c = ReviewController(bridge: bridge);
    await c.start();
    expect(c.timerSeconds, 15);
    await c.tick(const Duration(seconds: 15));
    expect(c.answerVisible, isTrue);
    expect(c.hp, 9);
    expect(c.session.pendingHardcoreAutoAgain, isFalse);
    expect(c.session.ratedThisRun, 0);
    expect(bridge.ratings, isEmpty);
    expect(c.session.timer.phase, CardPhase.answer);
  });

  test('pause freezes elapsed across ticks', () async {
    final c = ReviewController(bridge: FakeAnkiBridge.sample(count: 1));
    await c.start();
    await c.tick(const Duration(seconds: 2));
    expect(c.session.timer.elapsed, const Duration(seconds: 2));
    c.pause();
    await c.tick(const Duration(seconds: 10));
    expect(c.session.timer.elapsed, const Duration(seconds: 2));
    expect(c.displayedHtml, isEmpty);
    c.resume();
    await c.tick(const Duration(seconds: 1));
    expect(c.session.timer.elapsed, const Duration(seconds: 3));
  });

  test(
    'hardcore timeout flags auto-Again only after the answer is shown',
    () async {
      final bridge = FakeAnkiBridge.sample(count: 2);
      final c = ReviewController(
        bridge: bridge,
        session: SortieSession(hardcore: true),
      );
      await c.start();
      await c.tick(const Duration(seconds: 15));
      expect(bridge.ratings, [1]);
      expect(c.session.ratedThisRun, 1);
      expect(c.session.combo, 0);
      // timeout hit + Again hit
      expect(c.hp, 8);
    },
  );

  test(
    'applySettings hardcore off never auto-rates; on does after answer',
    () async {
      final store = SaveStore(path: ':memory:');
      await store.open();
      expect(store.readSettings().hardcore, isFalse);
      final bridge = FakeAnkiBridge.sample(count: 3);
      final c = ReviewController(
        bridge: bridge,
        save: store,
        session: SortieSession(hardcore: false),
      );
      c.applySettings(store.readSettings());
      await c.start();
      await c.tick(const Duration(seconds: 15));
      expect(bridge.ratings, isEmpty);
      expect(c.session.pendingHardcoreAutoAgain, isFalse);

      store.writeSettings(SettingsStub.defaults.copyWith(hardcore: true));
      c.beginSortie(const SortieLaunch(hardcore: true));
      c.applySettings(store.readSettings());
      await c.start();
      await c.tick(const Duration(seconds: 15));
      expect(bridge.ratings, [1]);
      expect(c.session.hardcore, isTrue);
      await store.close();
    },
  );

  test('beginSortie siege wires cached overdue; Good chips boss', () async {
    final bridge = FakeAnkiBridge.sample(count: 4, overdueEstimate: 9);
    final c = ReviewController(bridge: bridge);
    c.beginSortie(const SortieLaunch(mode: SortieMode.siege, cachedOverdue: 9));
    await c.start();
    expect(c.session.mode, SortieMode.siege);
    expect(c.session.bossHp, 9);
    await c.showAnswer();
    await c.rate(Ease.easy);
    expect(c.session.bossHp, 8);
    expect(c.rank, 'SIEGE');
  });

  test(
    'empty FakeAnki start is Deck not in review, not empty success',
    () async {
      final c = ReviewController(bridge: FakeAnkiBridge(queue: const []));
      await c.start();
      expect(c.started, isFalse);
      expect(c.hasCard, isFalse);
      expect(c.status, ReviewController.statusDeckNotInReview);
      expect(c.status, isNot('No cards remaining'));
      expect(c.displayedHtml, isEmpty);
    },
  );

  test(
    'guiUndo false is visible and does not restore CombatSnapshot',
    () async {
      final bridge = FakeAnkiBridge.sample(count: 3);
      final c = ReviewController(bridge: bridge);
      await c.start();
      await c.showAnswer();
      await c.rate(Ease.good);
      expect(c.combo, 1);
      expect(bridge.ratings, [3]);
      bridge.undoReturnsFalse = true;
      await c.undoLast();
      expect(c.status, ReviewController.statusAnkiUndoFailed);
      expect(
        c.combo,
        1,
        reason: 'CombatSnapshot stays until Anki undo succeeds',
      );
      expect(bridge.ratings, [3]);
      expect(c.displayedHtml, isEmpty);
    },
  );

  test('Space on question reveals; Space on answer rates Good once', () async {
    final bridge = FakeAnkiBridge.sample(count: 3);
    final c = ReviewController(bridge: bridge);
    await c.start();
    expect(c.answerVisible, isFalse);
    await c.onSpaceOrEnter();
    expect(c.answerVisible, isTrue);
    expect(bridge.ratings, isEmpty);
    await c.onSpaceOrEnter();
    expect(bridge.ratings, [3]);
    expect(c.card!.cardId, 9002);
    expect(c.answerVisible, isFalse);
    await c.onSpaceOrEnter();
    expect(c.answerVisible, isTrue);
    expect(bridge.ratings, [
      3,
    ], reason: 'Space on the new question only reveals');
    final first = c.onSpaceOrEnter();
    final second = c.onSpaceOrEnter();
    await first;
    await second;
    expect(bridge.ratings, [3, 3], reason: 'busy blocks a double-rate');
  });

  test('does not construct a live AnkiConnect client', () {
    final bridge = FakeAnkiBridge.sample(count: 1);
    final c = ReviewController(bridge: bridge);
    expect(c.bridge, isA<FakeAnkiBridge>());
    expect(c.bridge, isNot(isA<LiveAnkiReviewBridge>()));
  });

  test(
    'lore drop writes discovered_lore; undo revokes and refunds shards',
    () async {
      final store = SaveStore(path: ':memory:');
      await store.open();
      DateTime clock() => DateTime.utc(2026, 9, 13, 8);
      final session = SortieSession(
        chamberSize: 1,
        loreRng: LoreDropRng(nextDouble: () => 0.0),
        loreSink: SaveLoreSink(store),
        runId: 'sortie-g3',
        clock: clock,
      );
      final bridge = FakeAnkiBridge.sample(count: 3);
      final c = ReviewController(
        bridge: bridge,
        session: session,
        save: store,
        lorePool: const [LoreCandidate(id: '001', depth: 1)],
      );
      await c.start();
      await c.showAnswer();
      await c.rate(Ease.good);
      expect(store.discoveredIds(), {'001'});
      expect(store.discoveredById('001')?.sourceRun, 'sortie-g3');
      expect(store.discoveredById('001')?.streakAtDrop, 1);
      expect(store.readSession().walletShards, greaterThan(0));

      await c.undoLast();
      expect(store.discoveredIds(), isEmpty);
      expect(store.readSession().walletShards, 0);
      expect(c.session.lastLoreId, isNull);
      await store.close();
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_client/review/review_controller.dart';

import 'support/pump_review.dart';

void main() {
  testWidgets('Space and Enter show the answer; 1–4 do not rate before', (
    tester,
  ) async {
    final bridge = FakeAnkiBridge.sample(count: 4);
    final c = await pumpReview(tester, bridge: bridge);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    await tester.pump();
    expect(c.answerVisible, isFalse);
    expect(c.session.ratedThisRun, 0);
    expect(bridge.ratings, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(c.answerVisible, isTrue);
    expect(find.textContaining('Answering the card.'), findsOneWidget);
  });

  testWidgets('1–4 rate Again/Hard/Good/Easy through SortieSession', (
    tester,
  ) async {
    final bridge = FakeAnkiBridge.sample(count: 8);
    final c = await pumpReview(tester, bridge: bridge, cards: 8);

    Future<void> revealAnd(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.pump();
      await tester.sendKeyEvent(key);
      await tester.pump();
      await tester.pump();
    }

    await revealAnd(LogicalKeyboardKey.digit3);
    expect(bridge.ratings.last, 3);
    expect(c.session.combo, 1);
    expect(c.session.hp, 10);

    await revealAnd(LogicalKeyboardKey.digit4);
    expect(bridge.ratings.last, 4);
    expect(c.session.combo, 2);

    await revealAnd(LogicalKeyboardKey.digit2);
    expect(bridge.ratings.last, 2);
    expect(c.session.combo, 2);

    await revealAnd(LogicalKeyboardKey.digit1);
    expect(bridge.ratings.last, 1);
    expect(c.session.combo, 0);
    expect(c.session.hp, 9);
  });

  testWidgets('Esc pauses: timer frozen, card hidden; Esc resumes', (
    tester,
  ) async {
    final c = await pumpReview(tester);
    final before = c.session.timer.elapsed;

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(c.paused, isTrue);
    expect(find.byKey(const Key('pause-overlay')), findsOneWidget);
    expect(
      find.textContaining("Name the vault's only study verb."),
      findsNothing,
    );

    await c.tick(const Duration(seconds: 5));
    await tester.pump();
    expect(c.session.timer.elapsed, before);
    expect(c.session.timer.paused, isTrue);
    expect(c.answerVisible, isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    await tester.pump();
    expect(c.session.ratedThisRun, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(c.paused, isFalse);
    expect(find.byKey(const Key('pause-overlay')), findsNothing);
    expect(
      find.textContaining("Name the vault's only study verb."),
      findsOneWidget,
    );
  });

  testWidgets('Space on the answer rates Good; Space on the question reveals', (
    tester,
  ) async {
    final bridge = FakeAnkiBridge.sample(count: 3);
    final c = await pumpReview(tester, bridge: bridge);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    expect(c.answerVisible, isTrue);
    expect(bridge.ratings, isEmpty);
    expect(c.card!.cardId, 9001);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    expect(bridge.ratings, [3]);
    expect(c.card!.cardId, 9002);
    expect(c.answerVisible, isFalse);
    expect(
      find.textContaining("Name the vault's only study verb."),
      findsNothing,
    );
  });

  testWidgets('Strike button rates Good after answer is shown', (tester) async {
    final bridge = FakeAnkiBridge.sample(count: 3);
    final c = await pumpReview(tester, bridge: bridge);

    await tester.tap(find.byKey(const Key('rate-strike')));
    await tester.pump();
    await tester.pump();
    expect(bridge.ratings, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const Key('rate-strike')));
    await tester.pump();
    await tester.pump();
    expect(bridge.ratings, [3]);
    expect(c.session.combo, 1);
    expect(find.text('x1'), findsOneWidget);
  });

  testWidgets('Ctrl+Z undoes last combat tick via the fake bridge', (
    tester,
  ) async {
    final bridge = FakeAnkiBridge.sample(count: 4);
    final c = await pumpReview(tester, bridge: bridge);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    await tester.pump();
    expect(c.session.combo, 1);
    expect(bridge.ratings, [3]);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await tester.pump();
    await tester.pump();
    expect(c.session.combo, 0);
    expect(bridge.ratings, isEmpty);
    expect(c.card!.cardId, 9001);
    expect(c.answerVisible, isFalse);
    expect(
      find.textContaining("Name the vault's only study verb."),
      findsOneWidget,
    );
    expect(c.status, isNull);
  });

  testWidgets('AnkiBusyException on rate shows Anki busy and keys still work', (
    tester,
  ) async {
    final bridge = FakeAnkiBridge.sample(count: 3);
    final c = await pumpReview(tester, bridge: bridge);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    expect(c.answerVisible, isTrue);

    bridge.failAnswerWith = AnkiBusyException(
      action: 'guiAnswerCard',
      timeout: const Duration(milliseconds: 200),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    await tester.pump();
    expect(c.status, ReviewController.statusAnkiBusy);
    expect(c.busy, isFalse);
    expect(find.text('Anki busy'), findsOneWidget);
    expect(bridge.ratings, isEmpty);

    bridge.failAnswerWith = null;
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    await tester.pump();
    expect(bridge.ratings, [3]);
    expect(c.status, isNull);
    expect(c.busy, isFalse);
    expect(c.card!.cardId, 9002);
    expect(find.text('Anki busy'), findsNothing);
  });

  testWidgets(
    'live-like undo shows scheduler-only status, not post-Good paper',
    (tester) async {
      final bridge = FakeAnkiBridge.sample(count: 3);
      bridge.undoRestoresPaper = false;
      final c = await pumpReview(tester, bridge: bridge);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pump();
      await tester.pump();
      expect(c.session.combo, 1);
      expect(c.card!.cardId, 9002);
      expect(find.textContaining('due card'), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
      await tester.pump();
      await tester.pump();
      expect(c.session.combo, 0);
      expect(
        find.text('scheduler undo only — paper not restored'),
        findsOneWidget,
      );
      expect(find.textContaining('due card'), findsNothing);
      expect(c.card, isNull);
    },
  );
}

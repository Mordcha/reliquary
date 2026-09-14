import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reliquary_client/main.dart';
import 'package:reliquary_client/review/review_hud.dart';
import 'package:reliquary_client/theme/colors.dart';

import 'support/pump_review.dart';

void main() {
  testWidgets('G2 shell lays out HUD, portraits, card, ratings', (
    tester,
  ) async {
    await pumpReview(tester);
    expect(find.byKey(const Key('hud-hp')), findsOneWidget);
    expect(find.byKey(const Key('hud-shield')), findsOneWidget);
    expect(find.byKey(const Key('hud-combo')), findsOneWidget);
    expect(find.byKey(const Key('hud-timer')), findsOneWidget);
    expect(find.byKey(const Key('hud-rank')), findsOneWidget);
    expect(find.byKey(const Key('hud-due')), findsOneWidget);
    expect(find.byKey(const Key('player-portrait')), findsOneWidget);
    expect(find.byKey(const Key('enemy-portrait')), findsOneWidget);
    expect(find.byKey(const Key('anki-card-webview')), findsOneWidget);
    expect(find.byKey(const Key('rate-miss')), findsOneWidget);
    expect(find.byKey(const Key('rate-glance')), findsOneWidget);
    expect(find.byKey(const Key('rate-strike')), findsOneWidget);
    expect(find.byKey(const Key('rate-crit')), findsOneWidget);
    expect(find.text('1  MISS'), findsOneWidget);
    expect(find.text('2  GLANCE'), findsOneWidget);
    expect(find.text('3  STRIKE'), findsOneWidget);
    expect(find.text('4  CRIT'), findsOneWidget);
    expect(find.text('Again'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('PLAYER'), findsOneWidget);
    expect(find.text('ENEMY'), findsOneWidget);
    expect(find.text('SHIELD'), findsOneWidget);
    expect(find.text('COMBO'), findsOneWidget);
    expect(find.text('RANK'), findsOneWidget);
    expect(find.text('DUE'), findsOneWidget);
    expect(
      find.textContaining("Name the vault's only study verb."),
      findsOneWidget,
    );
    expect(find.textContaining('Answering the card.'), findsNothing);
  });

  testWidgets('top HUD spans full content width, not a centered chip', (
    tester,
  ) async {
    await pumpReview(tester);
    final hud = tester.getRect(find.byType(ReviewHud));
    final player = tester.getRect(find.byKey(const Key('player-portrait')));
    final enemy = tester.getRect(find.byKey(const Key('enemy-portrait')));
    expect(hud.left, closeTo(player.left, 0.5));
    expect(hud.right, closeTo(enemy.right, 0.5));
    expect(hud.width, greaterThan(enemy.width * 2));
  });

  testWidgets('enemy HP strip has 1px oxblood border and ENEMY HP label', (
    tester,
  ) async {
    await pumpReview(tester);
    final strip = tester.widget<Container>(find.byKey(const Key('enemy-hp')));
    final deco = strip.decoration! as BoxDecoration;
    expect(deco.border, Border.all(color: ReliquaryColors.oxblood, width: 1));
    expect(find.textContaining('ENEMY HP'), findsOneWidget);
    final label = tester.widget<Text>(find.textContaining('ENEMY HP'));
    expect(label.style?.color, ReliquaryColors.cardPaper);
    expect(label.style?.fontWeight, FontWeight.w600);
  });

  testWidgets('default ReliquaryApp loads FakeAnkiBridge sample HTML', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(const ReliquaryApp(autoTick: false));
    await pumpUntilReview(tester);
    expect(
      find.textContaining("Name the vault's only study verb."),
      findsOneWidget,
    );
    expect(find.byKey(const Key('anki-card-webview')), findsOneWidget);
  });

  testWidgets('sample HTML answer appears after Space', (tester) async {
    final c = await pumpReview(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    expect(c.answerVisible, isTrue);
    expect(find.textContaining('Answering the card.'), findsOneWidget);
  });
}

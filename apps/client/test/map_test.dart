import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_client/main.dart';
import 'package:reliquary_client/review/review_controller.dart';
import 'package:reliquary_game/game.dart';
import 'package:reliquary_save/save.dart';

import 'support/lore_fixture.dart';
import 'support/pump_review.dart';

Future<ReviewController> _pumpMap(
  WidgetTester tester, {
  required SaveStore save,
  FakeAnkiBridge? bridge,
  ReviewController? controller,
}) async {
  if (!save.isOpen) await save.open();
  final c =
      controller ??
      ReviewController(
        bridge: bridge ?? FakeAnkiBridge.sample(count: 8, overdueEstimate: 12),
      );
  if (!c.started) await c.start();
  await tester.binding.setSurfaceSize(const Size(1280, 720));
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });
  await tester.pumpWidget(
    ReliquaryApp(
      controller: c,
      save: save,
      catalog: loreFixtureCatalog(),
      autoTick: false,
      seedDemoLore: false,
    ),
  );
  await pumpUntilReview(tester);
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pump();
  await tester.tap(find.byKey(const Key('pause-map')));
  await tester.pump();
  await tester.pump();
  return c;
}

Future<void> _waitForSortie(WidgetTester tester, ReviewController c) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump();
    if (c.started && find.byKey(const Key('hud-hp')).evaluate().isNotEmpty) {
      return;
    }
  }
  throw TestFailure('Sortie HUD did not appear after Map start');
}

void main() {
  testWidgets('Map lists Patrol, Siege, Deep Vault and hardcore off', (
    tester,
  ) async {
    final save = SaveStore(path: ':memory:');
    await _pumpMap(tester, save: save);
    expect(find.byKey(const Key('map-mode-patrol')), findsOneWidget);
    expect(find.byKey(const Key('map-mode-siege')), findsOneWidget);
    expect(find.byKey(const Key('map-mode-deep-vault')), findsOneWidget);
    expect(find.byKey(const Key('map-hardcore')), findsOneWidget);
    expect(find.text('HARDCORE'), findsOneWidget);
    expect(find.text('Pick a sortie.'), findsOneWidget);
    expect(find.text('Orbital chart'), findsNothing);
    expect(find.text('Due queue. Chambers of 10.'), findsOneWidget);
    expect(
      find.text('Boss HP = cached overdue. Good/Easy chip.'),
      findsOneWidget,
    );
    expect(find.text('Fixed 50 / 100 / 250. Grade S–D.'), findsOneWidget);
    expect(save.readSettings().hardcore, isFalse);
    await save.close();
  });

  testWidgets('Siege start uses FakeAnki overdue stub as boss HP', (
    tester,
  ) async {
    final save = SaveStore(path: ':memory:');
    final bridge = FakeAnkiBridge.sample(count: 8, overdueEstimate: 12);
    final c = await _pumpMap(tester, save: save, bridge: bridge);

    await tester.tap(find.byKey(const Key('map-mode-siege')));
    await tester.pump();
    expect(find.byKey(const Key('map-overdue-stub')), findsOneWidget);
    expect(find.textContaining('cached overdue'), findsOneWidget);

    await tester.tap(find.byKey(const Key('map-start')));
    await _waitForSortie(tester, c);

    expect(find.byKey(const Key('hud-hp')), findsOneWidget);
    expect(c.session.mode, SortieMode.siege);
    expect(c.session.bossMaxHp, 12);
    expect(c.session.bossHp, 12);
    expect(c.chamberRemaining, 12);
    expect(c.rank, 'SIEGE');
    expect(save.readSettings().lastMode, 'siege');

    await c.showAnswer();
    await c.rate(Ease.good);
    expect(c.session.bossHp, 11);
    expect(c.session.firstSiegeChip, isTrue);
    await c.showAnswer();
    await c.rate(Ease.hard);
    expect(c.session.bossHp, 11, reason: 'Hard does not chip the boss');
    await save.close();
  });

  testWidgets('Deep Vault size 50/100/250 starts a gauntlet', (tester) async {
    final save = SaveStore(path: ':memory:');
    final c = await _pumpMap(tester, save: save);

    await tester.tap(find.byKey(const Key('map-mode-deep-vault')));
    await tester.pump();
    expect(find.byKey(const Key('map-vault-50')), findsOneWidget);
    expect(find.byKey(const Key('map-vault-100')), findsOneWidget);
    expect(find.byKey(const Key('map-vault-250')), findsOneWidget);

    await tester.tap(find.byKey(const Key('map-vault-100')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('map-start')));
    await _waitForSortie(tester, c);

    expect(c.session.mode, SortieMode.deepVault);
    expect(c.session.vaultLength, VaultLength.hundred);
    expect(c.session.chamberSize, 100);
    expect(c.rank, 'VAULT');
    expect(save.readSettings().lastVaultLength, 100);
    await save.close();
  });

  testWidgets(
    'hardcore toggle persists off-by-default; ON auto-Again after answer',
    (tester) async {
      final save = SaveStore(path: ':memory:');
      final bridge = FakeAnkiBridge.sample(count: 4);
      final c = await _pumpMap(tester, save: save, bridge: bridge);

      expect(save.readSettings().hardcore, isFalse);
      await tester.tap(find.byKey(const Key('map-hardcore-on')));
      await tester.pump();
      expect(save.readSettings().hardcore, isTrue);

      await tester.tap(find.byKey(const Key('map-start')));
      await _waitForSortie(tester, c);

      expect(c.session.hardcore, isTrue);
      expect(c.session.ratedThisRun, 0);
      await c.tick(const Duration(seconds: 15));
      expect(c.answerVisible || c.session.ratedThisRun == 1, isTrue);
      expect(bridge.ratings, [1], reason: 'auto-Again only after answer shown');
      expect(c.session.ratedThisRun, 1);
      await save.close();
    },
  );
}

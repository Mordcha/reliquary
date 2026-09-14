import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_client/main.dart';
import 'package:reliquary_client/review/review_controller.dart';
import 'package:reliquary_save/save.dart';

import 'support/lore_fixture.dart';
import 'support/pump_review.dart';

Future<void> _pumpHub(
  WidgetTester tester, {
  required SaveStore save,
  ReviewController? controller,
}) async {
  if (!save.isOpen) await save.open();
  if (controller != null && !controller.started) {
    await controller.start();
  }
  await tester.binding.setSurfaceSize(const Size(1280, 720));
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });
  await tester.pumpWidget(
    ReliquaryApp(
      controller: controller,
      save: save,
      catalog: loreFixtureCatalog(),
      autoTick: false,
      seedDemoLore: true,
    ),
  );
  await pumpUntilReview(tester);
}

void main() {
  testWidgets('pause menu opens Outpost; spend timer +2s; no gacha', (
    tester,
  ) async {
    final save = SaveStore(path: ':memory:');
    await save.open();
    save.writeSession(SessionRecord.fresh.copyWith(walletShards: 80));
    final bridge = FakeAnkiBridge.sample(count: 3);
    final c = ReviewController(bridge: bridge);
    await _pumpHub(tester, save: save, controller: c);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.byKey(const Key('pause-overlay')), findsOneWidget);
    expect(find.byKey(const Key('pause-outpost')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause-outpost')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('outpost-screen')), findsOneWidget);
    expect(find.textContaining('gacha'), findsNothing);
    expect(find.text('SHARDS'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(find.text('Timer +2s'), findsOneWidget);
    expect(find.text('Daily shield'), findsOneWidget);
    expect(find.text('Weapon skin'), findsOneWidget);

    await tester.tap(find.byKey(const Key('outpost-spend-timer')));
    await tester.pump();
    await tester.pump();
    expect(save.readSession().walletShards, 55);
    expect(save.readSettings().timerPlus2, isTrue);
    expect(save.readSettings().questionSeconds, 17);
    expect(find.textContaining('Chronometer'), findsOneWidget);

    await tester.tap(find.byKey(const Key('outpost-spend-shield')));
    await tester.pump();
    expect(save.readSession().walletShards, 5);
    expect(save.readSettings().dailyShieldOwned, isTrue);
    expect(save.readSettings().dailyShieldCharges, 1);

    await save.close();
  });

  testWidgets('outpost cosmetics are placeholders and persist', (tester) async {
    final save = SaveStore(path: ':memory:');
    await save.open();
    save.writeSession(SessionRecord.fresh.copyWith(walletShards: 100));
    final c = ReviewController(bridge: FakeAnkiBridge.sample(count: 2));
    await _pumpHub(tester, save: save, controller: c);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.tap(find.byKey(const Key('pause-outpost')));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('outpost-cosmetic-weapon')));
    await tester.pump();
    expect(save.readSettings().weaponSkinOwned, isTrue);
    expect(save.readSession().walletShards, 60);
    expect(find.textContaining('equipped'), findsOneWidget);
    await save.close();
  });
}

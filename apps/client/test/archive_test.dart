import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_client/main.dart';
import 'package:reliquary_client/review/review_controller.dart';
import 'package:reliquary_save/save.dart';

import 'support/lore_fixture.dart';
import 'support/pump_review.dart';

void main() {
  testWidgets('Archive lists seeded 001–002 only; detail shows locked copy', (
    tester,
  ) async {
    final save = SaveStore(path: ':memory:');
    await save.open();
    save.seedDemoLoreIfEmpty(ts: DateTime.utc(2026, 9, 13, 12));
    final c = ReviewController(bridge: FakeAnkiBridge.sample(count: 2));
    await c.start();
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
    await tester.tap(find.byKey(const Key('pause-archive')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('archive-screen')), findsOneWidget);
    expect(find.byKey(const Key('archive-entry-001')), findsOneWidget);
    expect(find.byKey(const Key('archive-entry-002')), findsOneWidget);
    expect(find.byKey(const Key('archive-entry-021')), findsNothing);
    expect(find.text('Suspended Choir'), findsNothing);
    expect(find.text('First Seal, Still Warm'), findsOneWidget);

    await tester.tap(find.byKey(const Key('archive-entry-001')));
    await tester.pump();
    expect(find.byKey(const Key('archive-detail-title')), findsOneWidget);
    expect(
      find.textContaining('The wax is empire-gold and has never fully cooled.'),
      findsOneWidget,
    );
    expect(find.textContaining('SEAL'), findsWidgets);
    expect(find.byKey(const Key('archive-detail-discovered')), findsOneWidget);
    expect(find.textContaining('2026-09-13'), findsOneWidget);
    await save.close();
  });

  testWidgets('pause Map opens picker and returns', (tester) async {
    final save = SaveStore(path: ':memory:');
    await save.open();
    final c = ReviewController(bridge: FakeAnkiBridge.sample(count: 1));
    await c.start();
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
    expect(find.byKey(const Key('map-screen')), findsOneWidget);
    expect(find.byKey(const Key('map-picker')), findsOneWidget);
    expect(find.byKey(const Key('map-mode-patrol')), findsOneWidget);
    expect(find.byKey(const Key('map-mode-siege')), findsOneWidget);
    expect(find.byKey(const Key('map-mode-deep-vault')), findsOneWidget);
    await tester.tap(find.byKey(const Key('map-back')));
    await tester.pump();
    expect(find.byKey(const Key('pause-overlay')), findsOneWidget);
    await save.close();
  });
}

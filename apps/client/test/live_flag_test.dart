import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_client/main.dart';
import 'package:reliquary_save/save.dart';

import 'support/lore_fixture.dart';
import 'support/pump_review.dart';

void main() {
  testWidgets('lockDeckName keeps ANKI_THROW_DECK; ignores sidecar lastDeck', (
    tester,
  ) async {
    final save = SaveStore(path: ':memory:');
    await save.open();
    save.writeSettings(SettingsStub.defaults.copyWith(lastDeck: 'Default'));
    final bridge = FakeAnkiBridge.sample(count: 2);
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await save.close();
    });
    await tester.pumpWidget(
      ReliquaryApp(
        bridge: bridge,
        save: save,
        catalog: loreFixtureCatalog(),
        autoTick: false,
        seedDemoLore: false,
        deckName: reliquarySmokeDeckName,
        lockDeckName: true,
      ),
    );
    await pumpUntilReview(tester);
    expect(bridge.lastDeckName, reliquarySmokeDeckName);
    expect(bridge.lastDeckName, isNot('Default'));
    expect(bridge, isNot(isA<LiveAnkiReviewBridge>()));
  });
}

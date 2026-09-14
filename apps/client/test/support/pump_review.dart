import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_client/main.dart';
import 'package:reliquary_client/review/review_controller.dart';

Future<ReviewController> pumpReview(
  WidgetTester tester, {
  FakeAnkiBridge? bridge,
  int cards = 5,
  Size size = const Size(1280, 720),
}) async {
  final c = ReviewController(
    bridge: bridge ?? FakeAnkiBridge.sample(count: cards),
  );
  await c.start();
  await tester.binding.setSurfaceSize(size);
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });
  await tester.pumpWidget(ReliquaryApp(controller: c, autoTick: false));
  await pumpUntilReview(tester);
  return c;
}

/// Flush ReliquaryApp sidecar boot until the sortie HUD is on screen.
Future<void> pumpUntilReview(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump();
    if (find.byKey(const Key('hud-hp')).evaluate().isNotEmpty) return;
  }
  throw TestFailure('Review HUD did not appear after boot');
}

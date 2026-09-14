/// AnkiConnect JSON-RPC client (G1) + reviewer bridge (G2).
///
/// Talks to add-on 2055492159 over HTTP. Default endpoint
/// `http://127.0.0.1:8765`. Does not scan the collection.
///
/// Widget tests and the G2 shell use [FakeAnkiBridge] — no live `gui*`.
library;

export 'src/actions.dart';
export 'src/client.dart';
export 'src/current_card.dart';
export 'src/exceptions.dart';
export 'src/fake_bridge.dart';
export 'src/live_bridge.dart';
export 'src/review_bridge.dart';
export 'src/smoke.dart';

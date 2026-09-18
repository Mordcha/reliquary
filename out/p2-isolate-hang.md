# P2 — Isolate hang (verified)

Alt-tab / Anki modal froze Reliquary keys. Worker isolate + wall-clock kill is in tree. Reliquary does **not** patch `AnkiConnect.py`.

## Symptom (live, `Reliquary::_smoke`)

Clicking Anki, alt-tab onto Anki, or an Anki modal (`InvalidInput: not at top of queue`) blocked AnkiConnect. Reliquary:

- Timer kept ticking
- Keys were dead (UI isolate stuck in the HTTP wait)
- Queue-mismatch retries could spam Anki while a modal was up

AnkiConnect runs on Anki's **UI thread**. A stuck Anki UI does not finish the HTTP response.

## Why `Future.timeout` is not enough (Windows)

Dart `Future.timeout` on `HttpClientRequest.close` does **not** reliably abort a hung AnkiConnect socket on Windows. The future errors, but the in-flight `HttpClient` request can keep the isolate blocked. Reliquary uses a wall-clock `Timer` that kills the worker isolate and replaces the client.

## Fix (in tree)

| Layer | Behavior |
|---|---|
| HTTP | Worker isolate (`ankiHttpIsolateMain`) so a stuck AnkiConnect cannot freeze Flutter painting/input |
| Deadline | Wall-clock `Timer` → `Isolate.kill` + `AnkiBusyException` |
| Queue modal | `not at top of queue` / InvalidInput → `AnkiQueueMismatchException` (no retry-spam) |
| HUD | `Anki busy` / the queue text; `_busy` cleared in `finally` so keys work after abort |

FakeAnki remains the default launch. Client tests inject `AnkiBusyException` via `FakeAnkiBridge.failAnswerWith` — no live hang in `flutter test`.

## Verify

```
cd packages/anki_bridge
dart test

cd apps/client
flutter test
```

Targeted:

```
dart test test/client_test.dart
flutter test test/review_controller_test.dart test/review_keyboard_test.dart
```

Expect:

- hung POST → `AnkiBusyException`, then the same client recovers
- `not at top of queue` → `AnkiQueueMismatchException`, one `guiAnswerCard`
- FakeAnki rate that throws busy → HUD **Anki busy**, `busy == false`, next rate continues

## Leave alone

- Do **not** patch `AnkiConnect.py`
- Do **not** add `findNotes` / `cardsInfo` / `deckNames`
- Do **not** reopen P0 (undo paper) or P1 (enter / Study Now)
- Re-verify this hang on Windows if you touch HTTP again

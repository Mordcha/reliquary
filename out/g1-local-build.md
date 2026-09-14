# Reliquary — G1 local build (Windows, 2026-09-13)

G1 smoke already **PASS 7/7** against `Reliquary::_smoke` (see `docs/G1_WINDOWS_PASS.md`). Deck was not recreated. No genre / add-on / Android research.

Stopped after transport + live-flag + Map copy. **No Flutter Windows runner.** `flutter` is not on PATH; `C:\src\dart-sdk` is Dart 3.13.3 only. Did not run `flutter create windows`. Did not add `android/`.

## What landed

### 1. AnkiConnect transport (kept) + regression

`packages/anki_bridge/lib/src/client.dart` still POSTs with:

- `utf8.encode(body)` + `request.contentLength` + `request.add(bytes)`
- `request.persistentConnection = false`

Empty-body AnkiConnect greeting `{"apiVersion":"AnkiConnect v.6"}` is **not** version success. `invoke()` throws `AnkiConnectException` (greeting, not JSON-RPC). Timeout also includes the AnkiConnect install hint (Windows `127.0.0.1:1` SYN-retries instead of immediate refuse).

Tests: `packages/anki_bridge` `dart analyze` clean, **`dart test` 36 passed**.

### 2. Live path behind a flag (FakeAnki remains default)

`ReliquaryAnkiLaunch.fromEnvironment()`:

| Env | Result |
|---|---|
| `RELIQUARY_ANKI` unset / not `live` | `FakeAnkiBridge` |
| `RELIQUARY_ANKI=live` + `ANKI_THROW_DECK` set | `LiveAnkiReviewBridge` for that deck |
| `RELIQUARY_ANKI=live` without `ANKI_THROW_DECK` | refuse — `MissingThrowawayDeck`, process exit 2 |

Live construction requires a non-blank throwaway. `startDeckReview` will not open a different deck (no HTTP). Sidecar `lastDeck` is ignored when live (`lockDeckName`). No `findNotes` / `cardsInfo` / `deckNames`. Card HTML is not logged.

### 3. Face Lows (Map copy only)

- Subtitle `Orbital chart` → `Pick a sortie.`
- Patrol: `Due queue. Chambers of 10.`
- Siege: `Boss HP = cached overdue. Good/Easy chip.`
- Deep Vault: `Fixed 50 / 100 / 250. Grade S–D.`

Palette, rating verbs, card paper, hardcore default OFF — untouched.

`packages/game` `dart analyze` clean, **`dart test` 52 passed**.

### 4. Client wiring (not launched)

`apps/client/lib/main.dart` reads the flag. Widget tests added (`test/live_flag_test.dart`, Map copy asserts). **`flutter test` / `flutter run` not executed** — no Flutter SDK / Windows desktop toolchain on this machine.

## Not landed (blocked)

- `apps/client/windows/` runner
- `android/`
- Real Anki HTML webview / Face live shots
- Live 20-card loop against Desktop Anki from the client

## When Flutter Windows exists

Default (FakeAnki):

```bat
cd apps\client
flutter run -d windows
```

Live throwaway only:

```bat
cd apps\client
set RELIQUARY_ANKI=live
set ANKI_THROW_DECK=Reliquary::_smoke
set ANKI_CONNECT_URL=http://127.0.0.1:8765
flutter run -d windows
```

Unset `RELIQUARY_ANKI` → FakeAnki. Missing `ANKI_THROW_DECK` with `live` → exit 2.

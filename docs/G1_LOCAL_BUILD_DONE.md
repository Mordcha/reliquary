# Reliquary — local Grok Build (operator Windows) 2026-09-13

G1 stayed PASS on `Reliquary::_smoke`. Deck was not recreated. Work stopped after three code items: this machine has Dart 3.13.3 (`C:\src\dart-sdk`) and **no Flutter / Windows desktop toolchain**.

Repo path: `C:\Users\dalli\NAS\NAS Sync\GoogleDrive\reliquary`

## Landed

1. **Transport + regression** (`packages/anki_bridge/lib/src/client.dart`)
   - UTF-8 bytes + `contentLength`
   - `persistentConnection = false`
   - Empty-body `{"apiVersion":"AnkiConnect v.6"}` is failure, not version success
   - `dart analyze` clean; `dart test` **36 passed**

2. **Live path flag-only**
   - Default launch: FakeAnki
   - `RELIQUARY_ANKI=live` + `ANKI_THROW_DECK` → `LiveAnkiReviewBridge` for that deck only
   - live without deck → refuse, exit 2
   - Live `startDeckReview` will not open a different deck
   - Sidecar `lastDeck` ignored when live
   - No `findNotes` / `cardsInfo` / `deckNames`
   - Card HTML not logged

3. **Map Face Lows**
   - Subtitle: Pick a sortie.
   - Patrol: Due queue. Chambers of 10.
   - Siege: Boss HP = cached overdue. Good/Easy chip.
   - Deep Vault: Fixed 50 / 100 / 250. Grade S–D.
   - Palette, verbs, card paper, hardcore default OFF untouched
   - `packages/game` `dart test` **52 passed**

## Stopped

- No `android/`
- No `flutter create windows`
- Client wiring in `apps/client/lib/main.dart` exists; `flutter test` / `flutter run` **not** executed
- Details on disk: `out/g1-local-build.md`

## Next (do not reopen G1)

Need Flutter + Visual Studio “Desktop development with C++”, then Windows runner + webview. Or Bot VM merges this tree when the weekly pool resets. Still throwaway deck only.

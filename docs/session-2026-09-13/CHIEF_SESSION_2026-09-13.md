# Reliquary operator session — 2026-09-13

Host: Windows (`C:\Users\dalli`). Anki 2.1+ desktop, AnkiConnect v6 at `http://127.0.0.1:8765`.
Throwaway deck only: `Reliquary::_smoke`.
Bot weekly pool was empty. Work continued with local Dart, then local Grok Build, then Flutter Windows.

**Ctrl+Z does not restore the previous card in Anki.** Anki greys the *current* card and shows a small “answer undo successful” toast. Reliquary rolls combo/HP and prints `undo did not restore paper`.

## Done (do not redo)

- AnkiConnect version `{"result":6,"error":null}`
- G1 CLI smoke 7/7 PASS on `_smoke`
- FakeAnki Windows window (`reliquary_client.exe`, Flutter 3.47.4 + VS 2022 C++)
- Live flag: `RELIQUARY_ANKI=live` + `ANKI_THROW_DECK` required
- Map Face Lows landed
- Transport: UTF-8 contentLength + persistentConnection = false
- Attach: if already reviewing `_smoke`, do not call guiDeckReview
- Tests last reported: anki_bridge 45, flutter test 34

## Errors

1. CMD curl syntax / 127.0.0.01 typo
2. G1 version Null — empty POST body, AnkiConnect greeting
3. G1 Write failed — keep-alive
4. G1 guiShowQuestion false — empty queue
5. Live with Anki closed — No cards remaining
6. guiDeckReview → overview only (AnkiConnect race)
7. Anki modal `not at top of queue` freezes Reliquary
8. Alt-tab / clicking Anki same freeze
9. guiDeckReview while reviewing kicks Anki to overview
10. Launch from deck list: Gui review is not currently active
11. Study Now first then Reliquary: forward sync works
12. Ctrl+Z: toast + grey current card; paper not previous card

## Ritual until P0/P1

1. Anki deck list, no modals
2. Reliquary::_smoke → Study Now (card visible)
3. flutter run -d windows with RELIQUARY_ANKI=live, ANKI_THROW_DECK=Reliquary::_smoke
4. Do not click Anki. Do not open PA / Geography.
5. Space reveal; Space on answer = Good. Ctrl+Z paper is broken.

## Next

Undo must redraw the undone card in both windows, or Reliquary must document Ctrl+Z as scheduler-only. No Android. No 150k.

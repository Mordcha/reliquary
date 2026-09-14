# G1 AnkiConnect smoke — how to run

Meter: SuperGrok. Package: `packages/anki_bridge` (not the Flutter HUD).

Live smoke talks to a **tiny throwaway deck only**. Do not point it at the live ~150k collection. The runner **fails hard** if the deck name is missing — it will not guess `Default` or list decks.

CI does **not** need Anki: `cd packages/anki_bridge && dart test` uses a mock HTTP server.

## Blocked until Deck provides

1. Throwaway deck name (Anki deck with at least one new/due card).
2. AnkiConnect URL, if it is not `http://127.0.0.1:8765`.

Put those in env and run. Do not create or select a live-collection deck from this client.

## Prerequisites

- Anki 2.1+ running, AnkiConnect add-on **2055492159** installed.
- AnkiConnect listening (default `http://127.0.0.1:8765`).
- A dedicated throwaway deck (a handful of cards). Not the study backlog.

## Env

| Variable | Required | Default |
|---|---|---|
| `ANKI_THROW_DECK` | **yes** | — (exit 2 if unset/blank) |
| `ANKI_CONNECT_URL` | no | `http://127.0.0.1:8765` |

## Run (once Deck has the name / URL)

From the repo:

```sh
cd packages/anki_bridge
ANKI_THROW_DECK='Reliquary G1 Throw' \
ANKI_CONNECT_URL=http://127.0.0.1:8765 \
dart run bin/smoke.dart
```

Omit `ANKI_CONNECT_URL` to use the default.

Pass looks like:

```
Reliquary G1 AnkiConnect smoke
  endpoint: http://127.0.0.1:8765
  deck:     Reliquary G1 Throw
[1/7] version ... 6  PASS
[2/7] guiDeckReview(Reliquary G1 Throw) ... true  PASS
[3/7] guiShowQuestion ... true  PASS
[4/7] guiCurrentCard ... cardId=… buttons=4 deck=…  PASS
[5/7] guiShowAnswer ... true  PASS
[6/7] guiAnswerCard(Good=3) ... true  PASS
[7/7] guiUndo ... true  PASS
G1 smoke: PASS (7/7)
```

`guiUndo` reverts the Good rating so the throwaway card is not consumed.

Exit codes: `0` pass, `1` AnkiConnect/step failure, `2` missing `ANKI_THROW_DECK`.

## Sequence (fixed)

`version` → `guiDeckReview(name)` → `guiShowQuestion` → `guiCurrentCard` → `guiShowAnswer` → `guiAnswerCard(ease=3 Good)` → `guiUndo`

The smoke **never** calls `findNotes`, `cardsInfo`, or `deckNames`. It does not log card HTML.

## Unit tests (no live Anki)

```sh
cd packages/anki_bridge
dart test
dart analyze
```

# P1 — Enter review gate

Reliquary does **not** loop `guiDeckReview` and does **not** patch `AnkiConnect.py`. Until AnkiConnect actually enters review from the deck list, live launch from overview/deck browser stays gated: **Study Now on `Reliquary::_smoke`**, then Space attaches.

## AnkiConnect race

Add-on **2055492159** `guiDeckReview` is only:

```python
def guiDeckReview(self, name):
    if self.guiDeckOverview(name):
        self.window().moveToState('review')
        return True
    return False
```

`guiDeckOverview` selects the deck and calls `mw.onOverview()`. Overview refresh is async (`QueryOp` for counts). `moveToState('review')` runs immediately after — Qt often still sits on overview.

Cite: [FooSoft/anki-connect `plugin/__init__.py`](https://github.com/FooSoft/anki-connect/blob/master/plugin/__init__.py) (`guiDeckReview` / `guiDeckOverview`).

Anki's own Study Now (overview `study` link) does:

```python
self.mw.col.startTimebox()
self.mw.moveToState("review")
```

Cite: [ankitects/anki `qt/aqt/overview.py`](https://github.com/ankitects/anki/blob/main/qt/aqt/overview.py) (`_linkHandler` `"study"`).

A real AnkiConnect fix is **`startTimebox()` + `QTimer.singleShot`** so `moveToState('review')` runs after overview has settled. That is an **AnkiConnect.py** patch. Reliquary must **not** ship it.

## Why no loop

A second `guiDeckReview` while Anki is already reviewing calls `guiDeckOverview` first and **kicks Anki back to overview**. Operator proof: attach-if-already-reviewing works; looping `guiDeckReview` fights Study Now.

Chief: exactly **one** `guiDeckReview` per enter. Never loop.

## Reliquary behavior

| Path | Live AnkiConnect | FakeAnki (default) |
|---|---|---|
| Already reviewing `_smoke` | **attach** — no `guiDeckReview` | starts the stub queue |
| Not reviewing | **one** `guiDeckReview`, then poll 400 / 800 / 1600ms | enters immediately |
| Poll still on overview | HUD **Review not active — Study Now on Reliquary::_smoke** | n/a |
| Space / retryHandshake | attach if reviewing; **one** enter only if not | n/a |

After that single `guiDeckReview`, Reliquary polls `guiShowQuestion` → `guiReviewActive` → `guiCurrentCard`. No second `guiDeckReview` inside the enter. No `findNotes` / `cardsInfo` / `deckNames`.

## Operator ritual (until reopen)

1. Anki open, no error modals.
2. `Reliquary::_smoke` → **Study Now** until a card is visible.
3. Reliquary live (`RELIQUARY_ANKI=live` + `ANKI_THROW_DECK=Reliquary::_smoke`).
4. If Reliquary started first and shows the Study Now HUD: click Study Now on `_smoke`, then Space — attach only.

## Reopen condition

Reopen unattended enter only when:

- Anki-owner agrees to an AnkiConnect.py patch, **or**
- upstream AnkiConnect ships `startTimebox()` + `QTimer.singleShot` (or equivalent) so `guiDeckReview` actually reaches review.

Until then, live enter from the deck list stays gated. Do not invent a fix by looping `guiDeckReview`, patching `AnkiConnect.py`, or scanning the collection.

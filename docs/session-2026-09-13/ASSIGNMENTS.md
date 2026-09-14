# Chief — cut this session into jobs

Do not reopen genre, add-ons research, Android, or the 150k collection.

## Forge / anki_bridge owner

**P0 — Undo paper + Anki reviewer redraw**

After `guiUndo` Anki toasts “answer undo successful” and **greys the current card**. It does **not** show the previous card. Reliquary prints `undo did not restore paper` and rolls combo/HP only.

Need: after undo, Anki’s reviewer must actually present the undone card; Reliquary must `guiCurrentCard` that card. If Anki’s `window.undo()` does not advance the reviewer, that is an AnkiConnect/Anki limitation — document it and gate Ctrl+Z as “scheduler undo only” until a real redraw exists.

**P1 — Enter review without operator Study Now**

`guiDeckReview` lands on overview. Calling it while already reviewing **kicks Anki back to overview**. Attach-if-already-reviewing is in tree and works. Starting from the deck list still shows `Gui review is not currently active.` Known AnkiConnect race (overview then `moveToState('review')`). Do not patch AnkiConnect.py unless Forge and Anki-owner agree. Do not loop `guiDeckReview`.

**P2 — Isolate hang**

Alt-tab / Anki modal `not at top of queue` froze Reliquary (timer lived, keys dead). Worker isolate + wall-clock abort is in tree; re-verify on Windows if you touch HTTP again.

## Face

Do not restyle. Optional Low later: hide `portrait + weapon` placeholders. HUD `DUE 0` while `_smoke` has learning cards — only if Forge exposes a safe count (no `cardsInfo` on the 150k).

## Client / Windows

Repo now has `windows/` + Flutter 3.47.4 + VS 2022 C++ on the operator PC. Keep `linux/`. No `android/`.

Live launch:

```
RELIQUARY_ANKI=live
ANKI_THROW_DECK=Reliquary::_smoke
ANKI_CONNECT_URL=http://127.0.0.1:8765
```

Default launch remains FakeAnki.

## Anki collection owner

Throwaway deck `Reliquary::_smoke` only. Never point Reliquary at PA / Ultimate Geography / the 150k. Operator add-ons (AnKing, Japanese like a breeze, Review Heatmap) stay; do not debug them unless they block `gui*`.

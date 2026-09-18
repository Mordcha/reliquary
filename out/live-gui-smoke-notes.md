# Reliquary — live GUI notes (Windows, throwaway only)

Deck: **`Reliquary::_smoke`**. FakeAnki default. No `findNotes` / `cardsInfo` / `deckNames`. No `android/`. Do not patch AnkiConnect.py.

Operator proof: if Anki is already reviewing Reliquary::_smoke, `guiDeckReview` jumps **back to overview**. After Decks → _smoke → Study Now with Reliquary already up, both stay in sync.

## 1. Attach, do not reset

If `guiReviewActive` and `guiCurrentCard.deckName == ANKI_THROW_DECK`:

- **Never** `guiDeckReview` / `guiDeckOverview` / `guiDeckBrowser`
- Just draw that card

## 2. guiDeckReview only when not in review

Call `guiDeckReview(Reliquary::_smoke)` **once**, then poll (`guiShowQuestion` → `guiReviewActive` → `guiCurrentCard`, 400ms then 800ms then 1600ms). Never a second `guiDeckReview` inside that enter.

If it lands on overview, **do not** call `guiDeckReview` again (that fights Study Now). HUD: **Review not active — Study Now on Reliquary::_smoke**. Space attaches if already reviewing; **one** enter only if still not. Gate: `out/p1-enter-review-gate.md`.

## 3. Undo paper

Gated. See **`out/p0-undo-paper-gate.md`**. AnkiConnect `guiUndo` is `mw.undo()` only — no reviewer redraw.

After `guiUndo == true`: restore CombatSnapshot, then `guiShowQuestion` + `guiCurrentCard`.

- If that card is the undone card (different cardId from the post-Good paper), draw it (FakeAnki default).
- If Anki greys / card null / still the post-Good cardId: **attach only** (no `guiDeckReview`).
- If still no undone card: HUD **scheduler undo only — paper not restored** (do not keep showing the post-Good card).

## 4. Still in place

- Rate only if Anki `cardId` matches Reliquary's paper. InvalidInput / not at top of queue: show that text, no retry-spam.
- Anki HTTP on a worker isolate; wall-clock abort → HUD **Anki busy**; `_busy` cleared. Notes: `out/p2-isolate-hang.md`.
- Space on question = reveal; Space on answer = Good.

## Tests

```
cd packages\anki_bridge
dart test

cd apps\client
flutter test
```

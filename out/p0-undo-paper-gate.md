# P0 — Undo paper gate

Ctrl+Z is **scheduler undo only** until Anki or AnkiConnect can redraw the undone card. Reliquary does not invent a reviewer redraw.

## AnkiConnect limit

Add-on **2055492159** `guiUndo` is only:

```python
def guiUndo(self):
    self.window().undo()
    return True
```

`window()` is `aqt.mw`, so this is **`mw.undo()`** — no `nextCard`, no `_showQuestion`, no force redraw of the undone card.

Cite: [FooSoft/anki-connect `plugin/__init__.py`](https://github.com/FooSoft/anki-connect/blob/master/plugin/__init__.py) (`guiUndo`). Reliquary must **not** patch `AnkiConnect.py`.

## Operator symptom (live, `Reliquary::_smoke`)

After Reliquary Ctrl+Z / `guiUndo == true`:

- Anki toast: “answer undo successful”
- The **current** (post-Good) card greys
- The **previous** card does not appear

## Reliquary behavior

| Layer | Live AnkiConnect | FakeAnki (default) |
|---|---|---|
| Scheduler (`guiUndo`) | **yes** | **yes** (queue index rolls back) |
| CombatSnapshot (HP / combo / lore) | **yes** | **yes** |
| Paper (undone card HTML) | **no** | **yes** (different `cardId`) |

When `guiCurrentCard` is null, grey, or still the post-Good `cardId`:

- Paper / HUD: **`scheduler undo only — paper not restored`**
- Clear the post-Good paper (do not keep showing it as if undone)
- Attach-only peek if needed — **no** `guiDeckReview` while reviewing
- No `findNotes` / `cardsInfo` / `deckNames`

FakeAnki that restores a different `cardId` still clears that status and draws the undone card.

## Reopen condition

Reopen live paper restore only when Anki or AnkiConnect exposes a **real reviewer redraw of the undone card** (not `mw.undo()` alone). Until then, live Ctrl+Z stays scheduler undo + combat rollback.

Do not invent a redraw via `guiDeckReview`, `findNotes`, or `cardsInfo`.

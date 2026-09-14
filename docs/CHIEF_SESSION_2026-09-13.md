# Reliquary operator session — 2026-09-13

Host: Windows (`C:\Users\dalli`). Anki 2.1+ desktop, AnkiConnect v6 at `http://127.0.0.1:8765`.  
Throwaway deck only: `Reliquary::_smoke`.  
Bot weekly pool was empty. Work continued with local Dart, then local Grok Build, then Flutter Windows.

Correct a prior misread: **Ctrl+Z does not restore the previous card in Anki.** Anki greys the *current* card and shows a small “answer undo successful” toast. Reliquary rolls combo/HP and prints `undo did not restore paper`.

---

## Done (do not redo)

| Gate | Result |
|---|---|
| AnkiConnect `version` | `{"result":6,"error":null}` |
| G1 CLI smoke 7/7 | PASS on `_smoke` (cardId `1789340134254` during first pass) |
| FakeAnki Windows window | `reliquary_client.exe` Debug, Flutter 3.47.4 + VS 2022 C++ |
| Live flag | `RELIQUARY_ANKI=live` + `ANKI_THROW_DECK` required; else FakeAnki; live without deck = exit 2 |
| Map Face Lows | “Pick a sortie.” Patrol / Siege / Deep Vault blurbs |
| Transport | UTF-8 `contentLength` + `persistentConnection = false` |
| Greeting payload | `{"apiVersion":...}` is failure, not version success |
| Attach | If already reviewing `_smoke`, do **not** call `guiDeckReview` |
| Tests last reported | `anki_bridge` 45, `apps/client` flutter 34 |

Tooling on this PC: Dart `C:\src\dart-sdk` 3.13.3; Flutter `C:\src\flutter` 3.47.4. Repo: `C:\Users\dalli\NAS\NAS Sync\GoogleDrive\reliquary`.

---

## Errors (chronological)

1. **CMD curl** — bash line-continuations / typo `127.0.0.01`. Fixed with a one-line Windows curl.
2. **G1 version Null** — Dart `HttpClient.write` without `Content-Length`. AnkiConnect returned the GET greeting. Fix: encode bytes + `contentLength`.
3. **G1 Write failed on step 2** — keep-alive reuse. Fix: `persistentConnection = false`.
4. **G1 guiShowQuestion false** — empty / finished `_smoke` queue. Added Basic notes.
5. **Live with Anki closed** — center “No cards remaining”, DUE 0. Expected.
6. **guiDeckReview → overview only** — AnkiConnect race. Reliquary showed a smoke note while Anki sat on Study Now. Ratings could still change counts. Ctrl+Z did not restore paper.
7. **`not at top of queue` (Anki modal)** — Reliquary and Anki queue desynced. Modal blocks AnkiConnect → Reliquary freeze (timer running, keys dead).
8. **Alt-tab / clicking Anki** — same freeze class.
9. **guiDeckReview while already reviewing** — kicks Anki **back** to overview. Fixed by attach-if-active.
10. **Launch from deck list** — Reliquary: `Gui review is not currently active.` Honest.
11. **Study Now first, then Reliquary** — both show the same card; forward ratings stay in sync.
12. **Ctrl+Z** — Anki toast “answer undo successful”; **current card greys**; previous card does **not** appear. Reliquary: `undo did not restore paper` + combo/HP rollback.

---

## Screenshots in this pack

Operator uploads in chat were overwritten on disk except the last frame. That frame is the important one.

| File | What it is |
|---|---|
| `screenshots/03_undo_greys_current_card_not_previous.png` | Anki reviewer: `test1` **greyed** (not the prior card). Reliquary paper: **undo did not restore paper**. HUD HP 9/10 combo x2 timer 0s DUE 0. Anki still in `_smoke` reviewer (`Show Answer` / `Undo Review` visible). |
| `screenshots/ref_g2_hud_face.png` | Earlier Face HUD reference (bot era). |

### Screenshots described, file not retained

**A — Live, Anki closed**  
Reliquary “No cards remaining”, DUE 0, HP 10/10.

**B — Anki overview after `guiDeckReview`**  
Title `Reliquary::_smoke:-: (PA::Top 200) – PA School – Anki`. New 2 / Learning 5 / To Review 0. Study Now + heatmap. Not a card.

**C — Side-by-side first sync (pre-attach fix)**  
Anki and Reliquary both on `test1`. Reliquary combo x3. Then Reliquary launch kicked Anki to overview until operator did Decks → `_smoke` → Study Now again.

**D — Launch without Study Now (post-attach)**  
Anki: deck list (`Reliquary::_smoke` 0 / 2 / 0). Reliquary paper: `Gui review is not currently active.`

**E — Happy path attach**  
Both windows: `smoke Q1`. Anki `6 + 0 + 0` counts on the reviewer bar. Reliquary timer running. This is the working forward path.

**F — Undo (this pack’s PNG)**  
See table above. Operator clarification: grey = current card, **not** a restored previous card.

---

## Working operator ritual (until P0/P1 land)

1. Anki open, no error modals, **deck list**.
2. `Reliquary::_smoke` → **Study Now** until a card is visible.
3. Reliquary live env:

```bat
cd /d "C:\Users\dalli\NAS\NAS Sync\GoogleDrive\reliquary\apps\client"
set RELIQUARY_ANKI=live
set ANKI_THROW_DECK=Reliquary::_smoke
set ANKI_CONNECT_URL=http://127.0.0.1:8765
flutter run -d windows
```

4. Do not click Anki after that. Do not open PA / Ultimate Geography.
5. Space = reveal; Space on answer = Good. 1–4 rate.
6. Treat Ctrl+Z as **broken for paper** until Forge says otherwise.

---

## Hard rules (unchanged)

- Anki is source of truth for scheduling.
- No `findNotes` / `cardsInfo` / `deckNames` on the live 150k collection.
- No `android/` this phase.
- FakeAnki remains default launch.
- Notion primary / Drive secondary for logs. This pack goes to Drive `docs/`.

## Next slice (single)

Undo must either (a) make Anki show the undone card and Reliquary draw it, or (b) Reliquary must stop claiming a paper restore and document Ctrl+Z as scheduler-only. Do not start Android. Do not retune palette.

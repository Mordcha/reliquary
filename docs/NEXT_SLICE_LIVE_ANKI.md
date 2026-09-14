# Reliquary — next slice (LIVE ANKI, desktop only)

**For:** Chief → Forge / Deck / Face.  
**When:** first session after SuperGrok meter resets.  
**Do not** re-open genre, palette, modes, lore table, or Android.

Locked product docs (already in repo + Drive):

- `CHIEF_RELIQUARY_BRIEF.md`
- `AGENTS.md`
- `docs/ARCHITECTURE.md`
- `docs/ANDROID_FUTURE.md` (read only — G4 still deferred)
- `out/g1-smoke-notes.md`
- `out/g2-shell-summary.md`
- `out/g3-summary.md`
- `out/modes-g5-summary.md`

## Operator already did (2026-09-13, CONFIRMED)

Host: **Windows** (`C:\Users\dalli`). Anki + AnkiConnect live there. Not the Linux Bot VM.

| Check | Result |
|---|---|
| AnkiConnect HTTP | `{"apiVersion": "AnkiConnect v.6"}` |
| JSON-RPC `version` | **`6`** (`POST http://127.0.0.1:8765`) |
| Throwaway deck | **`Reliquary::_smoke` exists** |

That is still **not** G1 PASS. G1 is the 7-step `bin/smoke.dart` sequence. Do not re-ask the operator to create the deck or find AnkiConnect.

**Topology (do not ignore):** smoke against `127.0.0.1:8765` only works on the **Windows Anki machine**. The Bot VM’s localhost is a different socket. Options, in order:

1. Run `dart run bin/smoke.dart` on Windows if Dart/Flutter exists there.
2. If the client must stay on the Linux VM, operator will give an explicit URL + AnkiConnect API key. Do not LAN-scan. Do not guess `192.168.*`.
3. If neither: write `out/g1-live-blocked.md` (Windows confirmed, VM cannot see 8765) and stop. Do not invent a tunnel.

## This slice — one job

Make Reliquary rate cards in **the throwaway deck only**, then render real Anki HTML in the center surface.

Stop when all of these are true:

1. `packages/anki_bridge` live smoke is **PASS 7/7** against `Reliquary::_smoke`.
2. `apps/client` can be launched with `LiveAnkiReviewBridge` **behind an explicit flag** (default remains FakeAnki).
3. Center card is Anki HTML + CSS + media base URL (webview), not the sample string.
4. 20 cards on the throwaway deck: Space/1–4/Esc/Ctrl+Z match Anki scheduler + combat snapshot + lore revoke.
5. Face has three new shots in `out/`: live HUD, Outpost, Archive. Med-HUD width fix must be visible (full-bleed rail, oxblood enemy box).

## Exact commands (no invention)

G1 live smoke (must reach the Windows AnkiConnect):

```sh
cd packages/anki_bridge
ANKI_THROW_DECK='Reliquary::_smoke' \
ANKI_CONNECT_URL='http://127.0.0.1:8765' \
dart run bin/smoke.dart
```

Windows CMD equivalent if smoke runs on the Anki PC:

```bat
cd packages\anki_bridge
set ANKI_THROW_DECK=Reliquary::_smoke
set ANKI_CONNECT_URL=http://127.0.0.1:8765
dart run bin/smoke.dart
```

**Do not scan the LAN. Do not call `deckNames` / `findNotes` / `cardsInfo` on the whole collection.** Deck existence is already confirmed. If smoke cannot connect, fail and write the blocked note — never guess `Default`.

Suggested client flag (do not bikeshed the name):

```sh
cd apps/client
RELIQUARY_ANKI=live \
ANKI_THROW_DECK='Reliquary::_smoke' \
flutter run -d linux
```

On Windows desktop target, use `-d windows` only if that target already exists. Do not add an Android target. Unset / missing `RELIQUARY_ANKI=live` → FakeAnki. That default stays.

## Allowed AnkiConnect surface

Already locked: `version`, `guiDeckReview`, `guiShowQuestion`, `guiCurrentCard`, `guiShowAnswer`, `guiAnswerCard`, `guiUndo`, `guiStartCardTimer`.

Add **only if the webview cannot render without it**:

- `getMediaDirPath` or equivalent media base
- a single current-card fetch already implied by `guiCurrentCard`

Still forbidden on the hot path: `findNotes`, `cardsInfo` over the collection, listing all decks, logging card HTML to disk.

## Hard rules (repeat from AGENTS.md)

- Desktop only. No `android/`. No APK.
- Never open the 150k collection for this slice. Throwaway deck only.
- Anki stays scheduler. Reliquary does not write ease/intervals/FSRS.
- Hardcore default OFF. Timeout never auto-rates in normal mode.
- Lore: batch_01 JSON only. No batch_02 ingestion this slice unless a file already sits in `data/lore/` and tests parse it. Do not invent fragments in code.
- Palette locked. No second theme. No Pokémon / anime IP. No Imagine character splash this slice unless Face asks for geometric portraits only.
- Hide or minimize the Anki window if cheap; do not block the slice on window management.
- Upload decisions + shots to Notion (primary) and this Drive folder (secondary). Do not skip the run log.

## Out of scope this slice

- Android / Pixel 7 Pro
- New modes
- New shard formula
- Gacha
- Rewriting lore prose
- Full 150k due scan
- “Polish the map empty space”
- Re-researching Anki gamification add-ons
- Re-creating `Reliquary::_smoke`

## Pass / fail

| Check | Pass |
|---|---|
| Smoke 7/7 on `Reliquary::_smoke` | required (or documented VM-block) |
| FakeAnki still default launch | required |
| Live path refuses to start without `ANKI_THROW_DECK` | required |
| Webview shows throwaway card CSS/media | required if smoke passed |
| Undo rolls back Anki + HP/combo/shards + lore row | required if smoke passed |
| No `cardsInfo` / `findNotes` on production | required |
| Face shots: live HUD + Outpost + Archive | required if live path runs |
| Android files added | **fail the slice** |

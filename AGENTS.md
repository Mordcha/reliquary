# Reliquary — AGENTS.md (LOCKED)

Later `grok` sessions must not re-open these decisions. Brief: `CHIEF_RELIQUARY_BRIEF.md`.

## Product
- Name: Reliquary. Sci-fantasy. Archivist-Knight of a ruined star-empire.
- Tone: Destiny architecture + Darkest Dungeon pressure + quiet archive.
- Not Pokémon. Not anime IP. Not farm-sim. Not Quizlet matching.
- Only study verb: answering Anki cards. Anki owns scheduling and the collection.

## Platform
- **v1 build:** Flutter **desktop** only (Linux first on this VM).
- **Android:** spec in `docs/ANDROID_FUTURE.md`. No APK, no Gradle target, no device testing this cycle (G4 deferred).

## Gameplay (locked)
- Structure: Sortie (during cards) + Outpost (between sorties).
- Modes (wired; `packages/game` owns rules): Patrol, Siege, Deep Vault (50/100/250, grade S–D). Map picks mode + vault size and starts the sortie.
- Hardcore **off by default**. Timeout auto-Again **only after answer is shown** (G5). Wired through sidecar settings + review path. Never auto-rate in normal mode.
- Normal timeout: HP loss, answer shown, **user still picks** Again/Hard/Good/Easy.
- Shard formula v1: `shards += base(ease) * combo * sessionAccuracyWeight`
  - Again 0, Hard 1, Good 2, Easy 3
  - Combo is the value **after** this rating (Good/Easy +1, Hard hold, Again 0)
  - Accuracy weight = (Good+Easy) / rated this run, **floored at 0.5**
- HP 0 = wipe: sortie fails, loot drops one rarity, **Anki reviews may continue**.
- Do not change Anki intervals, ease, or FSRS.

## Lore
- Chest / chamber-clear drop only. Never mid-card, never on Again, never on pause.
- Table: `RELIQUARY_LORE_BATCH_01.md` + `data/lore/batch_01.json`. Do not invent a second table.
- Session cap 1; cap 2 if peak combo ≥ 30; combo 50 still cap 2 (quality weight, not extra drops).
- Wipe grants no consolation fragment. Undo of the granting rating revokes the drop.

## Architecture
- `apps/client` — Flutter desktop. Card = Anki HTML in a webview (not reimplemented templates).
- `packages/game` — pure Dart rules + unit tests (`dart test`). Mandatory.
- `packages/anki_bridge` — AnkiConnect JSON-RPC (`gui*` + `version` only). Add-on **2055492159**. Optional detected dependency.
- `packages/save` — sidecar SQLite (`sqlite3` Dart package). Never write HP/shards/lore onto notes. File: `~/.local/share/reliquary/reliquary.sqlite` (override `RELIQUARY_SAVE`).
- Hot path: one current-card fetch. No full-collection `cardsInfo` / `findNotes`.
- 150k notes. Cache due counts. Siege HP = cached overdue estimate.

## G1 throwaway-deck rule
- Live AnkiConnect smoke is `packages/anki_bridge/bin/smoke.dart`.
- **Required** env: `ANKI_THROW_DECK` (tiny throwaway deck). Fail hard if missing — never default to a live deck / the 150k collection.
- Optional env: `ANKI_CONNECT_URL` (default `http://127.0.0.1:8765`).
- Sequence only: `version` → `guiDeckReview(name)` → `guiShowQuestion` → `guiCurrentCard` → `guiShowAnswer` → `guiAnswerCard(Good=3)` → `guiUndo`.
- Never `findNotes` / `cardsInfo` on the whole collection. Never list all decks. Do not log card HTML.
- CI uses mocked HTTP (`dart test` in this package). Live smoke waits on Deck for the throwaway name/URL (`out/g1-smoke-notes.md`).

## Controls (desktop, G2 shell)
- Space/Enter show answer; 1–4 Again/Hard/Good/Easy (Miss/Glance/Strike/Crit); Esc pause (timer frozen, card hidden); Ctrl+Z undoes scheduler + combat/lore. Live paper is gated (`scheduler undo only — paper not restored`) until Anki redraw exists; FakeAnki still restores paper. See `out/p0-undo-paper-gate.md`. Live enter from the deck list is gated (`Review not active — Study Now on Reliquary::_smoke`) until AnkiConnect ships startTimebox+QTimer; one `guiDeckReview` per enter, never a loop. See `out/p1-enter-review-gate.md`. Hung AnkiConnect (alt-tab / modal) is isolate + wall-clock kill → HUD `Anki busy`; `_busy` cleared. P2 verified: `out/p2-isolate-hang.md`.
- AnkiConnect is behind `AnkiReviewBridge`. Widget tests and `flutter run` use `FakeAnkiBridge` (deck name `Reliquary::_smoke`). Do not call live `gui*` while Desktop Anki is blocked.

## Visual
- Accent: vault-gold on charcoal. Tokens: `refs/visual_refs/reliquary_visual_refs/06_generated_locked/`.
- Readable card text first; particles second. Do not invent a second theme.

## Gates
| Gate | Slice |
|---|---|
| G0 grok current | done (see README) |
| G1 AnkiConnect smoke | client + mock tests **this slice**; live smoke = throwaway deck only |
| G2 HUD 20 cards + undo | shell + FakeAnkiBridge 20-card loop this slice; live Anki scheduling waits on Desktop |
| G3 sidecar persist | SQLite sidecar + Outpost + Archive; FakeAnki default |
| G4 Android | documented only |
| G5 hardcore auto-Again after answer | rules in `packages/game`; settings toggle + review path |
| G6 lore cap + streak tests | rules in `packages/game` |

## Don’t
- Don’t research the genre. Don’t clone anime/Nintendo assets.
- Don’t auto-rate in normal mode. Don’t extra-confirm Again/Good.
- Don’t start Android. Don’t commit secrets or the live collection.
- Don’t generate lore beyond batch 01.

## G3 (sidecar + Outpost + Archive)
- Pause menu: Outpost / Archive / Map. Map is the mode picker (Patrol / Siege / Deep Vault). Outpost is between sorties; no card rendering.
- Spend shards on cosmetic placeholders + one unlock tree (Chronometer +2s → Daily shield). No gacha.
- Archive reads `data/lore/batch_01.json`; shows only sidecar-unlocked ids. Demo seeds 001–002.
- `LoreDropSink` writes `discovered_lore` on drop; undo revokes. Do not rewrite lore prose.

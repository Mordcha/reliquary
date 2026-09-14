# Reliquary architecture (v1 desktop)

Short map. Locked brief: `CHIEF_RELIQUARY_BRIEF.md`. Decisions: `AGENTS.md`.

```
┌─────────────────────────────────────────────────────────┐
│ apps/client   Flutter desktop window ( Reliquary GUI )  │
│               webview ← Anki HTML+CSS+media base URL    │
└────────────┬───────────────────────────┬────────────────┘
             │                           │
             ▼                           ▼
┌────────────────────────┐    ┌──────────────────────────┐
│ packages/anki_bridge   │    │ packages/game            │
│ AnkiConnect JSON-RPC   │    │ HP, combo, shards, wipe  │
│ guiDeckReview,         │    │ timer, hardcore flag,    │
│ guiCurrentCard,        │    │ lore-drop RNG            │
│ guiShowQuestion/Answer,│    │ pure Dart, unit-tested   │
│ guiAnswerCard,         │    └──────────────────────────┘
│ guiStartCardTimer,     │
│ guiUndo                │    ┌──────────────────────────┐
│ add-on 2055492159      │    │ packages/save            │
└────────────▲───────────┘    │ sidecar SQLite           │
             │                │ discovered_lore(id, ts,  │
             │                │   source_run, streak)    │
      Anki 2.1+ (background)  └──────────────────────────┘
      owns collection + FSRS
```

## Slice 1 (this drop)

| Path | State |
|---|---|
| `packages/game` | Implemented + `dart test` |
| `packages/anki_bridge` | Stub in slice 1; **G1 client + mock tests now** |
| `packages/save` | **G3:** SQLite sidecar (was stub in slice 1) |
| `apps/client` | Flutter Linux skeleton (no HUD) |
| Modes | **Wired:** Patrol, Siege (cached overdue boss HP), Deep Vault (50/100/250, S–D) |

## G1 (AnkiConnect smoke)

| Path | State |
|---|---|
| `packages/anki_bridge` | JSON-RPC via `dart:io` HttpClient. `version` + `gui*` only. |
| Live smoke | `bin/smoke.dart` — requires `ANKI_THROW_DECK`. See `out/g1-smoke-notes.md`. Deck when Desktop returns: `Reliquary::_smoke`. |

## G2 (review shell)

| Path | State |
|---|---|
| `apps/client` | Desktop review HUD: Top HUD, left/right portrait stubs, center sample-HTML card surface, bottom Miss/Glance/Strike/Crit. Keyboard loop. |
| `AnkiReviewBridge` | Interface. `FakeAnkiBridge` for launch + widget tests. `LiveAnkiReviewBridge` wraps AnkiConnect — **do not** construct against production. |
| Card surface | Sample HTML string (plain-text extract). Real Anki webview + CSS/media later. |
| Tests | `flutter test` in `apps/client` — no live AnkiConnect. |

## Rules of the hot path

- One current-card fetch per card. Cache due counts (refresh on session start, every N≥20 ratings, or deck change).
- Siege HP = cached overdue estimate, not a live full search.
- Do not log card HTML. Do not write XP/HP/shards/lore onto notes.
- Undo = AnkiConnect `guiUndo` **and** restore the last `CombatSnapshot` (combat tick + lore drop).

## G3 (sidecar + Outpost + Archive)

| Path | State |
|---|---|
| `packages/save` | SQLite sidecar (`sqlite3`). `discovered_lore`, session/wallet, settings stubs. Temp-DB round-trip tests. |
| `packages/game` | `LoreDropSink` on drop; undo revokes. `LoreCatalog.parse` of batch_01. |
| `apps/client` | Outpost spend (no gacha), Archive reader, Map mode picker. Pause menu opens all three. |
| Launch | Still `FakeAnkiBridge`. Sidecar default `~/.local/share/reliquary/reliquary.sqlite`. |

## Modes + G5 (this slice)

| Path | State |
|---|---|
| `packages/game` | Patrol short chambers (10, refill). Siege boss HP = cached overdue; Good/Easy chip. Deep Vault 50/100/250 with grade S–D. DueCache refresh every 20 from a stub — never `cardsInfo`. |
| `packages/anki_bridge` | `cachedOverdueEstimate` stub on FakeAnki. Live field is a placeholder; never a collection scan. |
| `packages/save` | Settings: `hardcore` (default off), `last_mode`, `last_vault_length`. |
| `apps/client` | Map picker starts a sortie. Hardcore toggle → sidecar → `ReviewController.applySettings`. Timeout auto-Again only after the answer is shown. |
| Face Meds HUD | Unchanged (width, oxblood enemy HP, palette, verbs, card). |

## Data

- Lore copy: `data/lore/batch_01.json` (source of truth). Archive reads it; do not rewrite prose.
- Visual tokens: `refs/visual_refs/reliquary_visual_refs/06_generated_locked/`.

## Android

See `docs/ANDROID_FUTURE.md`. Not in the v1 build graph.

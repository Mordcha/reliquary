# Reliquary G3 — sidecar save + Outpost + Archive

**Date:** 2026-09-13  
**Meter:** SuperGrok  
**Gate:** G3 sidecar survives restart; shards + lore unlocks persist.

Visual tokens: `refs/visual_refs/reliquary_visual_refs/06_generated_locked/` (palette + outpost wireframe). Vault-gold on charcoal. Face may CRITIQUE later — look was not redesigned. No Pokémon / anime art. No Android. **FakeAnki remains the default launch path** (no live AnkiConnect `gui*`).

## Launch (no Anki required)

Default entrypoint still constructs `FakeAnkiBridge.sample()` (deck name `Reliquary::_smoke`). It does **not** open `http://127.0.0.1:8765`.

```sh
cd apps/client
flutter run -d linux
```

Window: void-black chrome (`#0B0C0E`). Sortie HUD is G2. Esc pause now offers **OUTPOST / ARCHIVE / MAP**. First-run sidecar seeds lore **001–002** so Archive is not empty.

Sidecar file (user-visible; Syncthing-friendly):

```
~/.local/share/reliquary/reliquary.sqlite
```

Override with `RELIQUARY_SAVE=/path/to/reliquary.sqlite`.

Do **not** run live `gui*` against the production collection. Leave `packages/anki_bridge` smoke as-is until Desktop returns:

```sh
cd packages/anki_bridge
ANKI_THROW_DECK='Reliquary::_smoke' dart run bin/smoke.dart
```

## What shipped

### `packages/save` — SQLite sidecar (`sqlite3` Dart package)

Not Anki note fields. Schema:

| Table | Columns |
|---|---|
| `discovered_lore` | `id`, `ts`, `source_run`, `streak_at_drop` |
| `session` | wallet shards + HP / combo / run shards / wipe / pity / run id / chamber |
| `settings` | timer lengths, hardcore, last deck, reduce-motion, outpost unlock flags |

Merge rule (stored, not a sync engine): last completed sortie wins; never blocks AnkiWeb.

### Outpost (between sorties)

Locked wireframe: viewport (Vault wing A / Archive hall / Restricted stack) + Inspect/Spend. Spend shards, **no gacha**.

| Spend | Cost | Effect |
|---|---|---|
| Timer +2s (Chronometer) | 25 | question timer 15 → 17 |
| Daily shield (tree node after Chronometer) | 50 | 1 shield charge |
| Weapon skin (placeholder) | 40 | Ash-edge flag |
| Vault wing (placeholder) | 60 | Wing A flag |

### Archive

List + detail from `data/lore/batch_01.json` (title, type, body, discovered-at). Only unlocked ids from the sidecar. Prose is not rewritten. Demo seed: **001, 002**. Further ids unlock via the lore-drop API.

### Lore-drop hooks

`SortieSession` takes a `LoreDropSink`. On a chamber-clear hit it writes `discovered_lore`. Undo of that rating **revokes** the row. Shards credited on rate are refunded on undo.

## Tests (all green, no live Anki)

### `packages/save` — `dart test` **7 passed**

```
cd packages/save && dart test
00:00 +7: All tests passed!
```

Temp-file round-trip (shards + session + settings + lore), in-memory store, revoke-across-reopen, demo seed.

### `packages/game` — `dart test` **36 passed**

Includes sink record/revoke + `LoreCatalog.parse` of all 50 batch_01 entries.

### `apps/client` — `flutter test` **19 passed** (was 14)

```
cd apps/client && flutter test
00:01 +19: All tests passed!
```

`flutter analyze`: No issues found.

| File | Covers |
|---|---|
| `test/outpost_test.dart` | pause → Outpost; Chronometer + Daily shield spend; cosmetics; no “gacha” |
| `test/archive_test.dart` | seeded 001–002 only; locked body copy; Map stub |
| `test/review_controller_test.dart` | lore drop → sidecar; undo revokes + refunds shards |
| G2 suites | HUD / keyboard / 20-card FakeAnki loop — still green |

### `packages/anki_bridge` — `dart test` **27 passed** (unchanged)

## Not this wave

- Live AnkiConnect `gui*` / 20-card scheduling match — Desktop Anki blocked
- Real webview (CSS + media base URL)
- Patrol / Siege / Deep Vault wiring (Map is a stub)
- Android (G4) — still no `apps/client/android/`
- Face CRITIQUE of Outpost/Archive look

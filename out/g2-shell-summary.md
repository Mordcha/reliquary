# Reliquary G2 — review shell

**Date:** 2026-09-13  
**Meter:** SuperGrok  
**Gate:** G2 HUD + keyboard. Desktop Anki blocked — **no live AnkiConnect `gui*`**.

Visual tokens: `refs/visual_refs/reliquary_visual_refs/06_generated_locked/` (palette + sortie wireframe). Vault-gold on charcoal. No Pokémon / anime art. No Android.

## Launch (no Anki required)

Default entrypoint constructs `FakeAnkiBridge.sample()` (20 sci-fantasy stubs, deck name `Reliquary::_smoke`). It does **not** open `http://127.0.0.1:8765`.

```sh
cd apps/client
flutter run -d linux
```

Window: 1440×810, void-black chrome (`#0B0C0E`). Sample card HTML is shown in the center paper surface.

Do **not** run live `gui*` against the production collection. Leave `packages/anki_bridge` smoke as-is until Desktop returns:

```sh
cd packages/anki_bridge
ANKI_THROW_DECK='Reliquary::_smoke' dart run bin/smoke.dart
```

## Layout (brief §3)

| Region | What |
|---|---|
| Top HUD | HP pips (oxblood + numeric) · Shield placeholder · Combo · Timer ring · Rank placeholder · Due remaining |
| Left | Player portrait stub (geometric archivist-knight + weapon) |
| Center | Anki card “webview” — sample HTML string, card-paper surround. Sacred rectangle, no particles |
| Right | Enemy portrait stub (geometric rift-beast) + enemy HP / chamber index |
| Bottom | **1 MISS** / **2 GLANCE** / **3 STRIKE** / **4 CRIT** → Again / Hard / Good / Easy |

## Keyboard

| Key | Action |
|---|---|
| Space / Enter | Show answer |
| 1 2 3 4 | Again / Hard / Good / Easy (disabled until answer is showing) |
| Esc | Pause — timer frozen, card hidden. Esc again resumes |
| Ctrl+Z | Undo last rating (fake `guiUndo` + `CombatSnapshot` restore) |

Wired through `ReviewController` → `SortieSession` + `AnkiReviewBridge`.

## Anki behind an interface

```
AnkiReviewBridge
  FakeAnkiBridge     ← flutter run + widget tests (this wave)
  LiveAnkiReviewBridge ← wraps AnkiConnectClient; not constructed from main()
```

Live smoke (`bin/smoke.dart`) unchanged. Still requires `ANKI_THROW_DECK`. Still refuses to guess a live deck.

## Tests (all green, no live Anki)

### `apps/client` — `flutter test` **14 passed**

```
cd apps/client && flutter test
00:01 +14: All tests passed!
```

`flutter analyze`: No issues found.

| File | Count | Covers |
|---|---|---|
| `test/widget_test.dart` | 3 | HUD/portraits/card/4 buttons; default `ReliquaryApp` sample HTML; Space shows answer |
| `test/review_keyboard_test.dart` | 5 | 1–4 ignored before answer; 1–4 map through `SortieSession`; Esc pause/resume; Strike click; Ctrl+Z undo |
| `test/review_controller_test.dart` | 6 | HTML strip; **20-card** Good/Again loop + undo; normal timeout no auto-rate; pause freeze; hardcore auto-Again after answer; fake ≠ live |

### `packages/anki_bridge` — `dart test` **27 passed** (5 new)

```
cd packages/anki_bridge && dart test
00:00 +27: All tests passed!
```

New: `test/fake_bridge_test.dart` (5) — sample queue on `Reliquary::_smoke`, Q/A/Good/undo, ease bounds, empty queue, no live endpoint. G1 mock-HTTP + smoke tests unchanged.

### `packages/game` — `dart test` **34 passed** (unchanged)

## Not this wave

- Live 20-card Anki scheduling match (G2 gate remainder) — Desktop Anki blocked
- Real webview (CSS + media base URL) — sample HTML string only
- Outpost / Archive / sidecar (G3)
- Patrol / Siege / Deep Vault wiring
- Android (G4) — still no `apps/client/android/`

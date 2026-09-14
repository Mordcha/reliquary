# Reliquary G2 Meds — HUD width + enemy HP strip

**Date:** 2026-09-13  
**Meter:** SuperGrok  
**Source:** `out/g2-face-critique.md` — Verdict Ship, 2 Meds.  
**Refs:** `refs/visual_refs/reliquary_visual_refs/06_generated_locked/` (sortie wireframe + palette v1)

FakeAnki remains the default launch path (`FakeAnkiBridge.sample()`, deck `Reliquary::_smoke`). No live AnkiConnect `gui*`.

## What changed

### 1. Top HUD is a full-width rail (not a centered chip)

Wireframe chrome is a full-bleed status bar. `ReviewHud` had been shrink-wrapping to its stats row, so the gold box sat as a centered chip.

| File | Change |
|---|---|
| `apps/client/lib/review/review_shell.dart` | Sortie `Column` now `crossAxisAlignment: CrossAxisAlignment.stretch` so the HUD, portraits row, and rating bar share one content width. |
| `apps/client/lib/review/review_hud.dart` | `width: double.infinity` + left-aligned `FittedBox`. Stats stay left-clustered (HP · Shield · Combo · timer · Rank · Due) inside a vault-gold bar that matches the three-column width below. |

### 2. Enemy HP strip is a 1px oxblood threat box

The strip had been a borderless oxblood wash that blended into the enemy panel. Wireframe is a red-boxed block with a readable label.

| File | Change |
|---|---|
| `apps/client/lib/review/portraits.dart` `_EnemyHpBar` | 1px **oxblood** border (`ReliquaryColors.oxblood` = palette `#8B2E2E`, not Face danger `#D3542C`). Inset 6px so the box reads against charcoal. Label `ENEMY HP  /  CH n/n` is **card paper** `#E7E1D3`, 11px, letter-spacing 1.2, weight 600. Fill track kept oxblood. |

Danger (`#D3542C`) stays the timeout last-3s token. One-accent rule unchanged: vault-gold on charcoal; oxblood is the locked HP fill, used here as the wireframe red-box.

### Tests

`apps/client/test/widget_test.dart` — two layout assertions:

- HUD left/right edges match player/enemy portrait column edges (not a chip).
- `enemy-hp` `BoxDecoration` is `Border.all(color: oxblood, width: 1)` and the label is card-paper + w600.

`cd apps/client && flutter test` → **21 passed**. `flutter analyze` → no issues.

Default `ReliquaryApp` still boots `FakeAnkiBridge.sample()`.

## Left alone (per Face / Chief)

- Locked palette hex + one-accent rule (no teal in HUD)
- 1–4 verb set (MISS / GLANCE / STRIKE / CRIT) and Anki mapping
- Center card-paper sacred rectangle
- Geometric portrait stubs (no Imagine / no character art)
- Outpost / Archive / Map (G3)
- Low items: leftover `portrait + weapon` / `portrait` captions; timer `0s` on the Face capture

## How to screenshot

Window is 1440×810, void-black chrome (`#0B0C0E`). Sample card HTML is the center paper surface.

```sh
cd apps/client
flutter run -d linux
```

Wait until the sortie HUD is up (sample question: *Name the vault's only study verb.*). Then:

**Option A — ImageMagick (this VM):**

```sh
# Title bar is "Reliquary" (linux/runner/my_application.cc).
DISPLAY=:14 import -window Reliquary ../../out/g2-med-hud.png
```

If `-window Reliquary` misses the client (header vs GTK title), list then crop:

```sh
DISPLAY=:14 xwininfo -root -tree | grep -i reliquary
DISPLAY=:14 import -window <WINDOW_ID> ../../out/g2-med-hud.png
```

**Option B — Flutter attach (while `flutter run` is in the foreground):**

Press `s` is not a Flutter screenshot key. Use the OS grab above, or:

```sh
flutter screenshot -d linux -o ../../out/g2-med-hud.png
```

(`flutter screenshot` needs a running observatory from `flutter run`.)

**What Face should see vs `out/g2-hud-face.png`:**

1. Top gold bar spans the same width as PLAYER | CARD | ENEMY (flush with portrait outer edges). Stats stay on the left of that rail — not a floating chip.
2. Enemy HP is a distinct oxblood-outlined rectangle at the bottom of the right panel, label cream/card-paper and readable.

Do **not** run live `gui*` against the production collection.

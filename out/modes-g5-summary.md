# Modes + G5 — launch notes

**Wave:** Map beyond stub, mode wiring, G5 hardcore toggle.  
**Date:** 2026-09-13  
**Launch:** FakeAnki default (`Reliquary::_smoke`). No live AnkiConnect. No Android. No `cardsInfo`.

## What shipped

### Modes (`packages/game` owns rules)

| Mode | Behaviour |
|---|---|
| **Patrol** (default) | Normal due queue. Short chambers of 10; refill on clear. Again does not tick the chamber. |
| **Siege** | World-boss HP = **cached overdue estimate** (FakeAnki stub, frozen at sortie start). Good/Easy chip 1. Hard/Again do not. Visible on the existing enemy HP bar (oxblood strip unchanged). First Good/Easy sets `firstSiegeChip` (lore depth 2). |
| **Deep Vault** | Timed gauntlet, fixed count **50 / 100 / 250**. Every rating (including Again) counts. Grade **S–D** at target or when the queue empties. A/S sets `firstDeepVaultAOrS` (lore depth 3). |

**Deep Vault grade (locked):**

- **S** — completed, not wiped, accuracy ≥ 0.90, zero timeouts
- **A** — completed, not wiped, accuracy ≥ 0.80 (or 90% with a timeout)
- **B** — completed, not wiped, accuracy ≥ 0.65
- **C** — completed, not wiped, accuracy ≥ 0.50 — or wiped/incomplete at ≥ 50%
- **D** — otherwise

Due counts refresh from a **stub** every 20 ratings. Never a live `findNotes` / `cardsInfo`.

### G5 hardcore

- **Default OFF** (sidecar `settings.hardcore = 0`).
- Map row: HARDCORE OFF / ON. Persists through sidecar; `ReviewController.applySettings` writes it onto the sortie.
- **ON:** timeout → HP loss → answer shown → **then** auto-Again. The session never rates in `onTimeout` itself.
- **OFF (normal):** timeout → HP loss → answer shown → **user still picks** Again/Hard/Good/Easy. Never auto-rate.

### Map

Pause (Esc) → **MAP** opens a vault-gold / charcoal mode picker (not a stub).

- Pick Patrol / Siege / Deep Vault.
- Deep Vault shows 50 / 100 / 250 chips.
- Siege shows the cached overdue stub (“no live scan”).
- **BEGIN …** starts a new sortie with that mode. Last mode + vault length persist.

### Left alone (this wave)

- Face G2 Meds HUD: width, enemy HP oxblood strip, palette, Miss/Glance/Strike/Crit verbs, card surface.
- Live G1 AnkiConnect / 150k collection.
- Android.
- Crossbox.

## How to run

```
cd apps/client && flutter run -d linux
```

FakeAnki 20-card smoke deck. Sidecar: `~/.local/share/reliquary/reliquary.sqlite`.

To disable hardcore: Esc → Map → HARDCORE **OFF** → Begin (or Return; toggle already persisted).

## Tests

```
cd packages/game && dart test          # 51 passed (modes + G5 + combat/lore)
cd packages/save && dart test          # hardcore default-off round-trip
cd packages/anki_bridge && dart test   # FakeAnki overdue stub; no live scan
cd apps/client && flutter test         # 27 passed (≥21). HUD width + oxblood still green.
```

## Binary

Same desktop target: `apps/client` Linux. No APK.

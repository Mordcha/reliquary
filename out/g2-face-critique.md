# Reliquary G2 CRITIQUE — Face
**Date:** 2026-09-13  
**Shot:** `/workspace/reliquary/out/g2-hud-face.png`  
**Refs:** `refs/visual_refs/reliquary_visual_refs/06_generated_locked/` (sortie wireframe + palette v1)  
**Meter:** shell / desktop capture

## Verdict: Ship (2 Med)

## Current (vs locked sortie)
- Layout matches locked wireframe: top HUD · PLAYER | ANKI CARD | ENEMY · bottom 1–4.
- Palette tokens present: void `#0B0C0E`, charcoal panels, vault-gold borders, ash body, card paper `#E7E1D3`, oxblood HP, gold-dim idle.
- Center sacred card readable; no particles; geometric portrait stubs (no anime/Pokémon).
- Buttons: charcoal fill, gold border when rate-enabled, ash labels; verbs MISS/GLANCE/STRIKE/CRIT locked.
- Enemy HP / CH index present under right panel.

## Issues
### Med
1. **Top HUD width** — Make `ReviewHud` span full content width like the locked sortie bar (not a narrow centered chip). Where: `review_hud.dart` / shell padding. Why: wireframe chrome is a full-bleed status rail.
2. **Enemy HP strip** — Add a 1px oxblood/danger border and stronger label contrast so the strip reads as the wireframe’s red-boxed threat block. Where: `_EnemyHpBar` in `portraits.dart`. Why: currently blends into the enemy panel wash.

### Low
3. Drop leftover captions `portrait + weapon` / `portrait` now that geometry stubs exist (`portraits.dart`).
4. Timer showing `0s` on the capture looks dead — confirm open-state timer isn’t starting empty (if by design, leave).

### High
none

## Leave alone
- Locked palette hex + one-accent rule (no teal in HUD)
- 1–4 verb set and Anki mapping
- Center card-paper sacred rectangle
- Geometric stubs (no Imagine / no character art this gate)
- Outpost layout / G3+ surfaces

## No redesign / no LOOK / no Imagine

# Reliquary CRITIQUE — Map / modes / G5
**Date:** 2026-09-13  
**Shots:** `out/g5-map-face.png`, `out/g5-map-deepvault-face.png`  
**Scope:** Esc→MAP modes (Patrol / Siege / Deep Vault) + G5 hardcore. FakeAnki.  
**Leave alone (Chief):** palette, rating verbs, card surface, prior G2 Meds.

## Verdict: Ship

## Current
- Map is a real picker (not stub): SELECT SORTIE with Patrol / Siege / Deep Vault.
- Selected mode = vault-gold border; idle = gold-dim. BEGIN label tracks mode.
- Deep Vault reveals VAULT LENGTH chips 50 / 100 / 250 (50 default in shot).
- Siege card shows Boss HP from cached overdue; copy says no live scan.
- HARDCORE row with OFF/ON; helper text; **OFF selected by default** in both shots.
- RETURN in top rail. Void/charcoal/vault-gold consistent with locked tokens.
- Primary action one click from Map open (BEGIN …).

## Issues
### High
none

### Med
none blocking

### Low
1. Shorten mode blurbs to one line each so the three cards stay desk-readable when Siege wraps. Where: `_ModeCard` blurbs / `sortieModeBlurb`. Why: equal columns get cramped.
2. Replace or drop subtitle “Orbital chart” for a plain cue (“Pick a sortie”). Where: `_MapHud`. Why: label doesn’t teach the screen.

## Leave alone
- Locked palette / one accent
- Miss/Glance/Strike/Crit + card paper
- Hardcore default OFF + timeout-after-answer copy
- FakeAnki overdue stub wording
- Esc→pause→MAP path (works; no redesign)

## No redesign / no Imagine

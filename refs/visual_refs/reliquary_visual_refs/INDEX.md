# Reliquary visual reference pack

Mood only. Do not copy characters, logos, UI assets, or watermarked stock into the build. Recreate in Reliquary chrome using the **locked palette**.

## Locked look
- Destiny architecture (stone + metal + planet light)
- Darkest Dungeon pressure (sparse HUD, costly mistakes)
- Quiet archive (seals, parchment, named beasts)
- Accent: vault-gold on charcoal. Teal only for depth-3 / Siege quiet.

## Read first
1. `06_generated_locked/palette_locked.png` — hex tokens. This wins over every found palette.
2. `06_generated_locked/layout_sortie_wireframe.png` — review screen. Card webview is sacred.
3. `06_generated_locked/layout_outpost_wireframe.png` — between sorties.

## Folder map
| Folder | Use for |
|---|---|
| `00_palette` | Found strips. Subordinate to locked palette. |
| `01_layout_hud` | Sortie composition. Best analog: Slay the Spire (left / card-center / right / bottom verbs). |
| `02_outpost` | Hub, map picker, inspect pane. |
| `03_architecture` | Backgrounds, chamber transitions, pause/wipe mood. |
| `04_archive_lore` | Bestiary page structure, wax seals. |
| `05_combat_widgets` | HP bars, boss bar, timer ring. Includes two **negative** refs (too toy / too busy). |
| `06_generated_locked` | Ship these proportions. |

## Steal / don't
**Steal:** information hierarchy, sparsity, gold-on-dark contrast, player-left / enemy-right, ring timer, segmented siege bar, hamlet-as-home.

**Don't:** Pokémon battle frames, Duolingo birds, farm-sim villages, anime auras, candy-gold cartoon buttons, particles over card text, second accent color.

## Imagine / Build
When using `grok imagine`, prompt from `palette_locked.png` + the wireframes + one architecture still. Do not img2img copyrighted HUD screens into production assets.

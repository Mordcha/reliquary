# Reliquary

Desktop v1 Anki game client (Flutter). Locked brief: `CHIEF_RELIQUARY_BRIEF.md`.

## Grok Build
- CLI: `grok 1.0.30 (04b7ffed98c6) [stable]` on Bot VM (G0 passed 2026-09-13).
- Meter: SuperGrok weekly pool.
- Flutter: 3.47.4 stable / Dart 3.13.3 (Linux desktop enabled; no Android target).
- Android: deferred — see `docs/ANDROID_FUTURE.md` (Forge).

## Layout
```
reliquary/
  apps/client/          # Flutter desktop — G2 HUD + G3 Outpost/Archive
  packages/game/        # pure Dart rules + tests
  packages/anki_bridge/ # AnkiConnect + FakeAnkiBridge
  packages/save/        # sidecar SQLite
  data/lore/batch_01.json
  refs/visual_refs/     # locked tokens + wireframes
```

Launch (no live Anki): `cd apps/client && flutter run -d linux`  
Save file: `~/.local/share/reliquary/reliquary.sqlite` (or `RELIQUARY_SAVE`). First run seeds lore 001–002. Esc → Outpost / Archive / Map.

Map picks **Patrol** (due queue, short chambers), **Siege** (boss HP = FakeAnki cached overdue stub; Good/Easy chip), or **Deep Vault** (50/100/250, grade S–D). Hardcore is **off** by default (Map toggle). Disable it there if a previous run left it on — timeout then never auto-rates; you still pick Again/Hard/Good/Easy.

```
cd packages/save && dart test
cd packages/game && dart test
cd apps/client && flutter test
```
## Do not
- No APK this cycle. No Pokémon/anime IP. No collection writes beyond normal review ratings.

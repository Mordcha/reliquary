# Reliquary

Private desktop Anki game client (Flutter). Sci-fantasy. Archivist-Knight.

**Repo:** https://github.com/Mordcha/reliquary (private)

Anki remains scheduler of record. Live work uses throwaway deck `Reliquary::_smoke` only. Never point this client at the 150k collection until Chief opens that gate.

Locked brief: `CHIEF_RELIQUARY_BRIEF.md` (Drive). Session 2026-09-13: `docs/session-2026-09-13/`.

## Layout

```
apps/client/           Flutter desktop (linux/ + windows/ on operator PC)
packages/game/         rules + tests
packages/anki_bridge/  AnkiConnect gui* + FakeAnki
packages/save/         sidecar SQLite
data/lore/             batch 01
```

## Launch

FakeAnki (default):

```bat
cd apps\client
flutter run -d windows
```

Live (`_smoke` only). Anki open, Study Now on that deck first:

```bat
set RELIQUARY_ANKI=live
set ANKI_THROW_DECK=Reliquary::_smoke
set ANKI_CONNECT_URL=http://127.0.0.1:8765
flutter run -d windows
```

## Status 2026-09-13

- G1 AnkiConnect smoke PASS
- Windows FakeAnki window runs
- Live attach after Study Now: forward ratings sync
- Ctrl+Z: scheduler undo only — paper not restored (P0). Gate: `out/p0-undo-paper-gate.md`.
- Live enter from deck list: Review not active — Study Now on Reliquary::_smoke (P1). Gate: `out/p1-enter-review-gate.md`.
- Hung AnkiConnect (alt-tab / modal): isolate + wall-clock kill → HUD Anki busy (P2 verified). Notes: `out/p2-isolate-hang.md`.

## Do not

- No APK. No findNotes/cardsInfo on the live collection. No Pokémon/anime IP.

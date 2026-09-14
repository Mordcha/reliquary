# Reliquary client

Flutter **Linux desktop** G2 review shell + G3 Outpost/Archive. Vault-gold on charcoal. No Android target.

Default launch uses `FakeAnkiBridge` (sample HTML, deck name `Reliquary::_smoke`). Does **not** call live AnkiConnect `gui*`.

```
cd apps/client
flutter run -d linux
flutter test
```

Sidecar: `~/.local/share/reliquary/reliquary.sqlite` (override `RELIQUARY_SAVE`).

Keyboard: Space/Enter show answer; 1–4 Miss/Glance/Strike/Crit; Esc pause (Outpost / Archive / Map); Ctrl+Z undo.

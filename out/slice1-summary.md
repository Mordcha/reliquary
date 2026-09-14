# Reliquary slice 1 — summary

**Date:** 2026-09-13  
**Meter:** SuperGrok  
**Grok Build:** `grok 1.0.30 (04b7ffed98c6) [stable]` (README line kept; G0)

## Toolchain (this VM)

| Tool | Version | Notes |
|---|---|---|
| Flutter | **3.47.4** stable | `/home/box/sdk/flutter` · channel stable · framework `9584c6713b` |
| Dart | **3.13.3** stable | bundled with Flutter (`dart --version` works) |
| Linux desktop | **enabled** | `flutter config --enable-linux-desktop: true` |
| Android SDK | absent | intentional — no APK / no `apps/client/android/` |

Install: official tarball `flutter_linux_3.47.4-stable.tar.xz` (sha256 verified), non-interactive. PATH: `~/.local/bin` + `/usr/local/bin` symlinks. Analytics disabled.

```
Flutter 3.47.4 • channel stable • https://github.com/flutter/flutter.git
Framework • revision 9584c6713b (2026-09-10) • Engine 06a2e2a110
Tools • Dart 3.13.3 • DevTools 2.60.0
```

`flutter doctor`: Flutter ✓, Linux toolchain ✓ (clang 19.1.7, cmake 3.31.6, ninja 1.12.1), Android toolchain ✗ (not used).

## Tests

### `packages/game` — `dart test` **GREEN**

```
cd packages/game && dart test
00:00 +34: All tests passed!
```

34 tests across:

- `test/shards_test.dart` — Again 0 / Hard 1 / Good 2 / Easy 3 × combo × accuracyWeight (floor **0.5**)
- `test/combat_test.dart` — combo, HP, wipe at 0 (loot rarity drop, ratings continue), undo snapshot, mode enums
- `test/timer_hardcore_test.dart` — 15s/10s timer, pause, G5 hardcore auto-Again **only after answer shown**
- `test/lore_drop_test.dart` — locked table (0.035 × 2.5 = 0.0875), pity, cap 1/2, quality weight at combo 50, depth unlocks, RNG hook, undo revoke, no wipe consolation

`dart analyze` on `game`, `anki_bridge`, `save`: **No issues found.**

### `apps/client` — `flutter test` **GREEN**

```
00:00 +1: All tests passed!
```

`flutter analyze`: **No issues found.**

## Scaffold written

| Path | Slice 1 state |
|---|---|
| `packages/game/` | Pure Dart rules implemented + tests |
| `packages/anki_bridge/` | Stub (add-on 2055492159, `gui*` names only) |
| `packages/save/` | Stub (sidecar schema intent) |
| `apps/client/` | Flutter Linux skeleton (charcoal / vault-gold shell). **No `android/`** |
| `AGENTS.md` | Locked decisions |
| `docs/ARCHITECTURE.md` | Short map |
| `docs/ANDROID_FUTURE.md` | Spec only (brief Android sections) |
| `README.md` | Grok 1.0.30 line preserved |

## Explicitly not done (per slice 1)

- AnkiConnect smoke (G1)
- HUD / webview / keyboard review loop (G2)
- Outpost, Archive reader, sidecar I/O (G3)
- Patrol / Siege / Deep Vault wiring (enums only)
- Android APK / Gradle (G4 deferred)

## Run

```
flutter --version
dart --version
cd packages/game && dart test
cd apps/client && flutter run -d linux   # skeleton window only
```

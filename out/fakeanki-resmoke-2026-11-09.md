# FakeAnki re-smoke — 2026-11-09

Verification only. Tree under test is `main` at `9eb359e` (`P2: re-verify isolate hang + Anki busy HUD tests.`), checked out as `cursor/fakeanki-resmoke-1109`. No app or rules edits. `RELIQUARY_ANKI` is unset. `ANKI_CONNECT_URL` is unset. Live AnkiConnect is not started.

Host: Ubuntu 24.04.5 LTS, kernel `6.12.113+`, `linux_x64`.

## Toolchain

Pinned Flutter SDK archive:

`https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.47.4-stable.tar.xz`

SHA-256 `5b45f0ceda99b9bebdc873e7e69f6450aeb4c30f454b505e2e62fc9255a907d3` (matches the stable release index). Installed at `/home/ubuntu/sdk/flutter`. Analytics disabled after the first `flutter --version`.

| Tool | Exact version |
|---|---|
| Flutter | 3.47.4, channel stable |
| Framework | revision `9584c6713b` (2026-09-10 15:25:10 -0700) |
| Engine | hash `0e228ec8c8d2abc9fcf1d053e8a40665bb859ec7` (revision `06a2e2a110`, 2026-09-03) |
| Dart | 3.13.3 (stable) (Tue Sep 1 01:07:17 2026 -0700) on `linux_x64` |
| DevTools | 2.60.0 |
| `libsqlite3-0` | 3.45.1-1ubuntu2.9 (`libsqlite3.so.0` → `libsqlite3.so.0.8.6`) |
| `libsqlite3-dev` | 3.45.1-1ubuntu2.9 (provides `libsqlite3.so`) |
| `sqlite3` CLI | 3.45.1 2024-01-30 16:01:20 `e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1` (64-bit) |

`dart` and `flutter` both resolve to `/home/ubuntu/sdk/flutter/bin`.

## Commands

```sh
cd packages/anki_bridge && dart pub get && dart test && dart analyze
cd packages/game        && dart pub get && dart test && dart analyze
cd packages/save        && dart pub get && dart test && dart analyze
cd apps/client          && flutter pub get && flutter test && flutter analyze
```

`RELIQUARY_ANKI=live` is not set for any of these. Analyze is report-only.

## Baseline

| Suite | Required | Actual | Result |
|---|---|---|---|
| `packages/anki_bridge` | 48 | pending | pending |
| `packages/game` | 52 | pending | pending |
| `packages/save` | 7 | pending | pending |
| `apps/client` | 42 | pending | pending |

## AnkiConnect (`127.0.0.1:8765`)

Nothing was listening on port 8765 before the run. Connection attempts during the suites are recorded after the test run. This commit is the toolchain checkpoint, written before the long test run.

## Analyze

Pending.

## Failures

None recorded yet. If a suite fails, the root cause goes here and the code is left unchanged.

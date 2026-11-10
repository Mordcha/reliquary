# FakeAnki re-smoke — 2026-11-09

Verification only. Tree under test is `main` at `9eb359e` (`P2: re-verify isolate hang + Anki busy HUD tests.`), checked out as `cursor/fakeanki-resmoke-1109`. No app or rules code was edited. `RELIQUARY_ANKI`, `ANKI_CONNECT_URL`, and `ANKI_THROW_DECK` stayed unset. Live AnkiConnect was not started.

Host: Ubuntu 24.04.5 LTS, kernel `6.12.113+`, `linux_x64`.
Run window: 2026-11-10 04:19:28Z through 04:20:35Z.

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

`dart` and `flutter` both resolve to `/home/ubuntu/sdk/flutter/bin`. `libsqlite3-0` was already present; `apt` brought it to `3.45.1-1ubuntu2.9` and installed `libsqlite3-dev` at the same version so the unversioned `libsqlite3.so` exists for the Dart `sqlite3` package.

## Commands

`PATH` prefixed with `/home/ubuntu/sdk/flutter/bin`. No `RELIQUARY_ANKI=live`.

```sh
cd packages/anki_bridge && dart pub get && dart test --reporter expanded && dart analyze
cd packages/game        && dart pub get && dart test --reporter expanded && dart analyze
cd packages/save        && dart pub get && dart test --reporter expanded && dart analyze
cd apps/client          && flutter pub get && flutter test --reporter expanded && flutter analyze
```

Each `dart test` / `flutter test` was wrapped in `strace -f -s 240 -e trace=connect` so a TCP connect is visible. `ss -ltn` was checked before the first suite and after the client suite.

`dart pub get` / `flutter pub get` all exited 0 (`Got dependencies!`). No `pubspec.lock` file changed.

## Results

| Suite | Baseline | Passed | Failed | Exit |
|---|---|---|---|---|
| `packages/anki_bridge` | 48 | 48 | 0 | 0 |
| `packages/game` | 52 | 52 | 0 | 0 |
| `packages/save` | 7 | 8 | 0 | 0 |
| `apps/client` | 42 | 42 | 0 | 0 |

Runner lines:

```
anki_bridge  00:00 +48: All tests passed!
game         00:00 +52: All tests passed!
save         00:00 +8:  All tests passed!
apps/client  00:08 +42: All tests passed!
```

`packages/save` is one above the written baseline of 7. The eight passing tests are:

1. open creates schema; empty session and lore
2. shards + session fields + settings + lore round-trip via temp DB
3. in-memory store round-trips without a file
4. revoke removes discovered_lore; reopen stays revoked
5. seedDemoLoreIfEmpty unlocks 001–002 once
6. settings stubs persist independently of session
7. hardcore defaults off and round-trips when enabled
8. merge rule is last completed sortie wins

No suite printed a failure, a skip, or `Some tests failed`.

## Analyze

Report only. Nothing was edited to satisfy the analyzer.

| Suite | Command | Exit | Summary |
|---|---|---|---|
| `packages/anki_bridge` | `dart analyze` | 0 | No issues found! |
| `packages/game` | `dart analyze` | 0 | No issues found! |
| `packages/save` | `dart analyze` | 0 | No issues found! |
| `apps/client` | `flutter analyze` | 0 | No issues found! (ran in 5.8s) |

## AnkiConnect (`127.0.0.1:8765`)

Nothing was listening on port 8765 before the run or after it (`ss -ltn`).

`strace` connect records:

| Suite | Connects to port 8765 | What did connect |
|---|---|---|
| `anki_bridge` | 0 | Ephemeral `127.0.0.1` ports (in-process mock AnkiConnect). One `connect` to `127.0.0.1:1` (`sin_port=htons(1)`, `EINPROGRESS`) from the connection-refused install-hint test. |
| `game` | 0 | No `connect` syscalls. |
| `save` | 0 | No `connect` syscalls. SQLite stayed on a temp file / memory. |
| `apps/client` | 0 | DNS (`:53`), public HTTPS (`:443`), and a handful of ephemeral `127.0.0.1` ports from the Flutter tool. None is 8765. |

`RELIQUARY_ANKI=live` was never set.

## Failures

No suite failed. There is no defect to trace on this tree. The fresh-machine run meets the baseline, and `packages/save` beats it by one (8 passed, baseline 7).

## Left uncommitted

`dart pub get` rewrote already-tracked `.dart_tool` files under `packages/anki_bridge` and `packages/game` (`package_config.json`, the `test` snapshot, and the incremental kernel). Those files were restored to `9eb359e` and are not part of this note. `pubspec.lock` did not change. `.dart_tool/` and build outputs were not added.

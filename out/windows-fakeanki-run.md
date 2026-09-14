# Reliquary — Windows FakeAnki run (2026-09-13)

**Stop here.** Default launch is FakeAnki. No live collection. No APK. No new lore/modes/palette.

Window is up: process `reliquary_client` (pid 20200), title `reliquary_client`.
Built `apps/client/build/windows/x64/runner/Debug/reliquary_client.exe`.
`RELIQUARY_ANKI` was unset. `flutter run -d windows` only.

## Toolchain (this machine)

| Item | Result |
|---|---|
| Flutter | 3.47.4 stable at `C:\src\flutter` (git clone `-b stable`) |
| Dart (Flutter) | 3.13.3 — same version as existing `C:\src\dart-sdk`; no extra Dart install |
| Git | 2.55.0 via winget `Git.Git` (required for the clone) |
| User PATH | `C:\src\flutter\bin` and `C:\Program Files\Git\cmd` appended |
| VS | Community 2022 17.14.40 + NativeDesktop (`C:\Program Files\Microsoft Visual Studio\2022\Community`) |
| Windows SDK | 10.0.26100.0 |
| Disk C: | 105 GB free at detect (above 20 GB gate) |
| Android | **not** installed. `apps/client/android/` **absent** |
| Chrome | missing (unused) |

`flutter config --no-analytics --enable-windows-desktop` then `flutter doctor -v`: Flutter √, Visual Studio √, Windows device √. Android/Chrome X left as-is.

## Client

```
cd apps\client
flutter create --platforms=windows .
flutter pub get
flutter analyze    # No issues found
flutter test       # All tests passed (28)
flutter run -d windows
```

- `windows/` added. `linux/` kept. **no `android/`**.
- Launch env: `RELIQUARY_ANKI` empty → `ReliquaryAnkiLaunch` FakeAnki.
- Log: `out/windows-fakeanki-run.log`
- VM service: `http://127.0.0.1:60782/M-u-IzrSMCs=/`

G1 throwaway deck `Reliquary::_smoke` was not recreated. No `findNotes` / `cardsInfo` / `deckNames`.

## Not done (out of scope)

- Live Anki (`RELIQUARY_ANKI=live`)
- Real Anki HTML webview / Face live shots
- Android / APK

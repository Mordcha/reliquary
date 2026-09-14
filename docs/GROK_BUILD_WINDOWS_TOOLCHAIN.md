# Reliquary — Grok Build prompt (Windows toolchain + next steps)

Paste into the existing `grok` session in:

`C:\Users\dalli\NAS\NAS Sync\GoogleDrive\reliquary`

---

Read AGENTS.md, out/g1-local-build.md, and this message. Do not research genre, Anki add-ons, or Android.

## Already true (do not redo)

- G1 PASS on AnkiConnect v6 / `Reliquary::_smoke` / `http://127.0.0.1:8765`
- Dart 3.13.3 is at `C:\src\dart-sdk` and on PATH
- `packages/anki_bridge` transport fixes + live-flag wiring + Map Face Lows already landed
- This machine had **no Flutter** and **no Windows desktop toolchain** last check
- Default launch stays FakeAnki. Live only if `RELIQUARY_ANKI=live` AND `ANKI_THROW_DECK` set
- Never `findNotes` / `cardsInfo` / `deckNames` on the 150k collection. Never recreate the smoke deck. No `android/`.

## Job

Get a Windows Reliquary window running with FakeAnki. Then stop.

### A. Detect (no full-disk crawl)

Check, in this order only:

1. `Get-Command flutter, dart`
2. `Test-Path C:\src\flutter\bin\flutter.bat`
3. `Test-Path $env:LOCALAPPDATA\flutter\bin\flutter.bat`
4. `flutter doctor -v` if flutter exists
5. `vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64` if vswhere exists (`${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe`)

Do not `Get-ChildItem C:\`. If Flutter is missing, say so and install — do not search the NAS.

### B. Install only what is missing (ask once, then do it)

Need:

1. Flutter stable SDK → prefer `C:\src\flutter` next to Dart. Add `C:\src\flutter\bin` to the **user** PATH.
2. Visual Studio Community (2022 or 2026) with workload **Desktop development with C++** (`Microsoft.VisualStudio.Workload.NativeDesktop`) + recommended components. No Azure, no Office, no Android, no Unity, no Python extra.

Preferred commands (Windows, admin/UAC expected — wait for the operator if elevation pops):

```powershell
winget install -e --id Git.Git --accept-package-agreements --accept-source-agreements
# Flutter via git if C:\src\flutter does not exist:
git clone https://github.com/flutter/flutter.git -b stable C:\src\flutter
```

Visual Studio (adjust year if winget lists 2026):

```powershell
winget install -e --id Microsoft.VisualStudio.2022.Community --override "--wait --passive --add Microsoft.VisualStudio.Workload.NativeDesktop --includeRecommended"
```

Then:

```powershell
[Environment]::SetEnvironmentVariable('Path', $env:Path + ';C:\src\flutter\bin', 'User')
C:\src\flutter\bin\flutter.bat config --no-analytics
C:\src\flutter\bin\flutter.bat config --enable-windows-desktop
C:\src\flutter\bin\flutter.bat doctor -v
```

Do **not** install Android Studio, Android SDK, Chrome-as-required beyond doctor warnings, or a second Dart SDK. Doctor may warn about Chrome/VS Code — ignore those.

If winget / VS install fails, write `out/windows-toolchain-blocked.md` with the error and stop. Do not invent a portable MSVC.

### C. Reliquary Windows runner

Only after `flutter doctor` shows Flutter + Visual Studio C++ usable:

```bat
cd apps\client
flutter create --platforms=windows .
flutter pub get
flutter analyze
flutter test
```

Keep existing `linux/` if present. Do not strip Linux. Do not add `android`.

If `windows/` already exists, do not run create again.

### D. Run FakeAnki (prove a window)

```bat
cd apps\client
flutter run -d windows
```

Default must be FakeAnki (`Reliquary::_smoke` sample cards). Do not set `RELIQUARY_ANKI=live` for this first run.

If the window starts, write `out/windows-fakeanki-run.md` (what doctor said, what create added, test counts, whether the window launched). Stop.

Optional second run **only if** the operator has Anki open and asks: same command with

```bat
set RELIQUARY_ANKI=live
set ANKI_THROW_DECK=Reliquary::_smoke
set ANKI_CONNECT_URL=http://127.0.0.1:8765
flutter run -d windows
```

Still throwaway deck only.

### E. Hard stops

- No APK, no Gradle, no Pixel
- No new lore table, no palette change, no new modes
- No collection-wide AnkiConnect calls
- No always-on live Anki
- If disk space looks under ~20 GB free before VS, stop and report — do not start the installer

Write progress as you go to `out/windows-toolchain.md`.

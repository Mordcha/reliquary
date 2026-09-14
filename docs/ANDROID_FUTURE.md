# Android — FUTURE SPEC ONLY

**Status:** G4 deferred. Do **not** produce an APK, Flutter Android target, Gradle project, or device testing in the desktop v1 cycle. Same Flutter UI is the *future* plan, not this repo’s v1 build graph.

This page copies the locked Android sections of `CHIEF_RELIQUARY_BRIEF.md`. Stop after this document.

---

## What Android is (later)

A **full twin** of Reliquary: sortie + outpost + Archive on device. Sideload APK. Target device: **Pixel 7 Pro**. Portrait-first.

Do **not** open `collection.anki2` for writes outside AnkiDroid / official Anki APIs. Do not silently write the collection file.

## Controls (FUTURE — do not implement)

- Tap card: show answer
- Swipe: left Again, down Hard, up Good, right Easy
- Same HUD information as desktop, stacked for portrait
  - Player HP | Shield | Combo | Timer ring | Rank | Due remaining
  - Card webview (Anki HTML)
  - Enemy / chamber
  - Four rating verbs
- Haptics: hit / timeout / wipe
- Outpost and Archive on device, not desktop-only

## Architecture to try (future cycle)

Preferred order; **stop at the first that can rate a card safely**:

1. Official AnkiDroid APIs / reviewer integration that can show HTML and submit ease.
2. Local Anki rust/backend bindings if already usable **without forking the DB**.
3. Overlay companion that talks to a **desktop AnkiConnect** instance on the same network (fallback only; not “full twin”).

**Why this is delayed:** AnkiDroid has no AnkiConnect `gui*` reviewer. Content Provider is mostly notes/add. That is why Android is not in v1.

AnkiConnect (add-on 2055492159) is a desktop Anki 2.1+ HTTP API. It is not an AnkiDroid feature.

## Collection rules (same as desktop)

- Anki / AnkiDroid remains scheduler and collection owner.
- Never full-collection `cardsInfo` / `findNotes` on the hot path (~150k notes).
- Game state in sidecar SQLite, not note fields.
- Sync v1: copy sidecar via Anki media folder or a user-visible file (Syncthing). No custom cloud.
- Merge: last completed sortie wins; never block AnkiWeb / AnkiDroid sync.

## Visual

Same locked bar: dark archive, muted metals, vault-gold on charcoal. Do not invent a second Android theme.

## Explicitly out of v1

- No `android/` module under `apps/client`
- No `flutter build apk` / `appbundle`
- No Pixel 7 Pro test pass
- No tokens spent designing Android UI beyond this page

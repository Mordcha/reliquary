# Reliquary Anki add-on (Beat 2)

Installable Anki 2.1+ add-on. The HUD calls `ReliquaryRules` from Beat 1. Anki rates the card. This package only observes that rating.

The Flutter client is unchanged. `packages/game` is unchanged. `AGENTS.md` still describes the old Flutter lock and is not part of this beat.

This beat is headless. It does not open Anki, does not open a collection file, and does not talk to AnkiConnect.

## Toolchain

Pinned in `tool/toolchain.env` and `.github/workflows/ci.yml`:

| Tool | Version |
|---|---|
| Flutter | 3.47.4 |
| Dart | 3.13.3 (bundled with that Flutter) |
| Node | 26.13.0 (Active LTS) |
| Python | 3.12 in CI. Any CPython 3.11+ matches the add-on code. |
| pytest | 9.2.0 (`addon/requirements-dev.txt`) |
| Playwright | 1.65.0, Chromium |

## Build

From the repo root, with those binaries on `PATH`:

```bash
python -m pip install -r addon/requirements-dev.txt
python -m playwright install chromium
tool/build_rules_js.sh
tool/build_addon.sh
```

`tool/build_addon.sh` copies `packages/game_js/build/reliquary_rules.js` into the package and writes `dist/reliquary.ankiaddon`. That zip is the installable add-on: `manifest.json`, `__init__.py`, `reliquary_addon/`, and `web/` at the archive root. `user_files/` is not inside the zip, so installing an update does not replace a wallet.

In Anki: Tools → Add-ons → Install from file, and choose `dist/reliquary.ankiaddon`. This repository has not been loaded inside Anki.

## Layout

```
addon/
  __init__.py            Anki entry. Imports aqt only when Anki is present.
  manifest.json          package reliquary, version 0.2.0
  reliquary_addon/       hooks, allowlist, save file, HUD injection
  web/hud.html           standalone page used by the headless browser test
  web/hud.css            locked palette
  web/hud.js             HUD. Calls ReliquaryRules.
  tests/                 pytest, fake reviewer, Playwright
dist/reliquary.ankiaddon build output, not committed
```

## Hooks

Subscribed, and no others (`addon/reliquary_addon/hooks.py`):

| Hook | What the add-on does |
|---|---|
| `reviewer_did_show_question` | If the deck is allowlisted, tell the HUD `onQuestionShown`. |
| `reviewer_did_show_answer` | `onAnswerShown`. |
| `reviewer_did_answer_card` | `onRate` with the ease Anki already applied (1–4). |
| `state_did_undo` | `onUndo`. Ctrl+Z is not reimplemented. |
| `webview_will_set_content` | Inject the HUD on the reviewer, and a bottom-bar observer. |
| `webview_did_receive_js_message` | Save file, pause, timeout, and the button list the bottom bar already rendered. |
| `reviewer_will_end` | Save, then stop. |
| `day_did_change` | Count the notification. No queue change. |

`reviewer_will_answer_card` is not subscribed. That hook can change or skip the ease. This add-on must not.

## Allowlist

`user_files/allowlist.json`. Default, written the first time the file is missing:

```json
{ "decks": ["Reliquary::_smoke"] }
```

The match is the full deck name. Any other deck, an empty name, or a file that does not parse: the add-on does not inject, does not send HUD commands, and does not write the save. A bad file is left as it is.

The current deck is the deck Anki already selected (`decks.current()`), or the single id already on the card. The add-on does not list decks.

## Save

`user_files/reliquary.json`, next to the add-on. It is the JSON from `ReliquaryRules.save()` plus:

```json
{ "addon": { "timerEnabled": true, "pauseKey": "Escape" } }
```

`load()` restores wallet, discovered lore, and the rules settings. It does not rewind HP, combo, or run shards. Undo of a granting rating still revokes that lore row, because that is what `onUndo` already does.

Nothing is written onto notes.

## Settings that persist

| Setting | Default | Where |
|---|---|---|
| Question timer | 15 seconds | rules `settings.questionSeconds` |
| Answer timer | 10 seconds | rules `settings.answerSeconds` |
| Timer | on | `addon.timerEnabled`. Off skips HUD ticks. The next sortie also passes `timerEnabled: false`. |
| Hardcore | off | rules `settings.hardcore` |
| Last deck | `Reliquary::_smoke` | rules `settings.lastDeck`. A value not on the allowlist is rejected and the file is not changed. |
| Reduce motion | off | rules `settings.reduceMotion` |
| Pause key | `Escape` (`KeyboardEvent.key`) | `addon.pauseKey` |

The rest of the rules settings object (`timerPlus2`, shields, skins, last mode, last vault length) is stored because `save()` writes it. This beat has no Outpost shop and no map screen.

## HUD

Locked palette and the sortie wireframe in `refs/visual_refs/reliquary_visual_refs/06_generated_locked/`.

Top: player HP (pips plus `hp/max`), shield, combo, timer ring plus seconds, rank, due remaining. HP is never color alone: the fraction is text, and empty pips are `░`.

Left: caption `portrait + weapon`, a neutral gold mark, run shards and wallet. Right: caption `portrait`, enemy HP as `remaining/max`, chamber index. Center: Anki's card. The overlay does not paint that rectangle. Bottom: Miss / Glance / Strike / Crit for Again / Hard / Good / Easy.

Keyboard, standalone page: Space or Enter reveals. 1–4 rate after the answer is shown, and only for a button that is on screen. Inside Anki those keys stay Anki's. The add-on does not press them.

Pause is Esc unless the setting says otherwise. Pause hides the card and freezes the timer. Whether Esc is already taken inside Anki is not known yet.

Due remaining is shown when a count was already supplied (the fake reviewer, or the numbers already sitting in the bottom bar). This beat does not ask the scheduler for queue counts. Siege boss HP stays 0 unless a cached overdue count was already supplied the same way.

## 3 buttons and 4 buttons

Verbs follow the rules API, which maps ease 1–4 to Again / Hard / Good / Easy. A button is drawn only for an ease the card actually has. Ease 4 is Crit. A 3-ease card hides Crit and does not gain a fourth rating.

Anki's own 3-button reviewer labels those eases Again / Good / Easy (`_answerButtonList` in `aqt/reviewer.py`). Ease 3 is still Good inside `ReliquaryRules`. The HUD keeps the Strike label for ease 3 so the verb matches the score. It does not relabel ease 3 as Crit, and it does not send ease 4. The bottom-bar observer reads `data-ease` from markup Anki already built and posts that list. That path has not been run inside Anki.

## Leeches

A card Anki already tagged `leech` shows the word `leech` beside the top bar. The card stays in the review. The add-on does not bury it, suspend it, or move its due date.

## Typed answers

The HUD adds a text field only when the template is a type-in and the expected answer is one token with no whitespace. A multi-word answer gets no field. A normal card gets no field. Anki's own card HTML is not rewritten.

Charged-shot scoring is a stub. The line under the field says it is not scored. Typing does not change shards. `ReliquaryRules` has no charged-shot method, and `packages/game` is not changed here.

## Two rules the HUD does not paper over

Undo restores timer phase and does not restore elapsed time. After undo, the next `reviewer_did_show_question` calls `onQuestionShown`, which starts a fresh question timer. The headless test ticks 4s on the question and 2s on the answer, rates, undoes, and checks that the phase is `answer` and elapsed is still 2000 ms.

`onRate` marks the card rated before the lore roll. A chamber-clear Good can drop even when `onAnswerShown` never ran. The HUD calls `onLore` when `lastEvent.lore.hit` is set. There is no lore toast in this beat.

## Tests

```bash
python -m pytest addon/tests -q
python tool/check_addon_static.py
tool/build_addon.sh
```

`tool/check_addon_static.py` fails the build if the add-on source (or the zip, once built) contains note writes, scheduler calls, collection-wide searches, or AnkiConnect `gui*` usage. The token list is in that script.

Run the three commands twice. A test that passes only on the second run is a failure.

Beat 1 stays on `tool/build_rules_js.sh` (Dart `packages/game`, Dart `packages/game_js`, Node vectors).

## Not proven

- The package has not been installed in Anki. Hook order, the bottom-bar observer, and night-mode inside Anki's webview are untested there.
- Esc may already be used by Anki. The pause key is configurable for that reason.
- Charged shot does not score.
- Due counts and Siege overdue are not read from the scheduler. They appear only when a count was already supplied.
- Anki's 3-button ease 3 is labeled Easy by Anki and Good by the rules. The HUD follows the rules.

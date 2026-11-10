# reliquary_game_js

Thin JavaScript API over `packages/game`. The combat rules are not rewritten. `dart compile js` emits one script, `reliquary_rules.js`, for a reviewer HUD.

The Flutter client is unchanged. `packages/game` behaviour is unchanged. `AGENTS.md` is updated in a later beat.

## Toolchain

Pinned in `tool/toolchain.env`:

| Tool | Version |
|---|---|
| Flutter | 3.47.4 |
| Dart | 3.13.3 (the SDK bundled with that Flutter) |
| Node | 26.13.0 (Active LTS, Lithium) |

`tool/build_rules_js.sh` refuses to run on any other version.

## Build and test

From the repo root, with those binaries on `PATH`:

```bash
tool/build_rules_js.sh
```

The script:

1. Checks the toolchain pin.
2. Runs `dart test` in `packages/game` (the existing rules suite).
3. Runs `dart test` in `packages/game_js` (the same vectors, on the Dart VM).
4. Compiles `bin/reliquary_rules.dart` with `dart compile js -O2 --csp --no-source-maps`.
5. Runs the Node tests in `packages/game_js/test` against `build/reliquary_rules.js`.

`-O2` is the production setting that still follows Dart semantics. `-O4` enables `--trust-primitives`, which the compiler describes as sensitive to input data, so it is not used. `--csp` keeps `eval` out of the bundle.

`build/reliquary_rules.js` is a build output. It is not committed. Regenerate it with the script.

Run the script twice in a row when you need to know a pass was not an accident of order. A test that passes only on the second run is a failure.

## API

After the script loads, `globalThis.ReliquaryRules` is the module.

```javascript
const rules = ReliquaryRules.create(JSON.stringify({
  seed: 1,
  clock: '2026-11-09T00:00:00.000Z',
  pool: [{ id: '001', depth: 1 }]
}));
```

`pool` entries are `{id, depth}` candidates (batch 01 ids). The bundle does not embed lore prose.

| Method | Role |
|---|---|
| `ReliquaryRules.version` | `'0.1.0'` |
| `create(optionsJson)` | New engine. `seed` restarts on every sortie. `clock` stamps lore rows. |
| `startSortie(mode, hardcore, optionsJson?)` | `mode` is `patrol`, `siege`, or `deepVault`. Hardcore defaults off when omitted from JSON events. Options: `vaultLength` 50/100/250, `cachedOverdue`, `chamberSize`, `questionSeconds`, `answerSeconds`, `timerEnabled`, `runId`, `pool`. |
| `onQuestionShown()` | Show the question and start its timer. |
| `onAnswerShown()` | Show the answer. |
| `onRate(ease)` | Anki ease 1–4 (Again/Hard/Good/Easy). Pushes an undo snapshot first. |
| `onUndo()` | Restores the last rating. `applied` is false when the stack is empty. Revokes a lore grant from that rating. |
| `onTimeout()` | HP loss. In hardcore, sets the auto-Again flag **after** the answer is shown. Does not rate. |
| `onPause()` / `onResume()` | Freeze or resume the timer. |
| `tick(milliseconds)` | Advance the timer. Returns true when the phase limit is hit. Does not call `onTimeout`. |
| `finalizeVault()` | Grade an unfinished Deep Vault. |
| `snapshot()` | JSON state. See below. |
| `save()` | JSON wallet, discovered lore, and settings. |
| `load(json)` | Replaces those three. Applies hardcore and the timer limits to the open sortie. Does not rewind HP, combo, or run shards. |
| `apply(eventJson)` | One scripted event (`start`, `question`, `answer`, `rate`, `undo`, `timeout`, `pause`, `resume`, `tick`, `finalize`, `save`, `load`). Returns the snapshot JSON. |

Every method except `tick`, `save`, and `create` returns the snapshot JSON. `tick` returns a boolean. `save` returns the document.

### Snapshot

HP, combo, peak combo, run `shards`, `walletShards`, wipe, timer (phase, remaining, elapsed, limit, paused, enabled, seconds), chamber, boss, `enemyHpRemaining` / `enemyHpMax` (boss in a siege, chamber otherwise), grade letter, `vaultTargetMet`, lore cap and quality weight, and `lastEvent`.

`lastEvent.lore` is the drop result for a rating (`hit`, `id`, `p`, `qualityWeight`), or null when the rules did not roll. `lastEvent.hardcoreAutoAgain` is set only by `onTimeout`.

`vaultComplete` matches `SortieSession.vaultComplete`: a Deep Vault grade has been assigned, including an early `finalizeVault`. `vaultTargetMet` is separate and is true only when the rated count reached 50, 100, or 250.

`SortieSession.rate` marks the card rated before it rolls lore. A chamber-clear Good can drop even if `onAnswerShown` was never called. Pause, Again, the session cap, and an empty eligible pool still block the drop. The HUD should reveal the answer before rating; the rules do not do that for it.

### Save document

```json
{
  "version": 1,
  "rulesVersion": "0.1.0",
  "walletShards": 0,
  "lore": [{ "id": "001", "ts": "2026-11-09T00:00:00.000Z", "sourceRun": "run", "streakAtDrop": 1 }],
  "settings": { "questionSeconds": 15, "answerSeconds": 10, "hardcore": false }
}
```

Settings fields match the sidecar defaults: question 15s, answer 10s, hardcore off, deck `Reliquary::_smoke`, plus the outpost flags (`timerPlus2`, shields, skins, last mode, last vault length). This package does not sell those unlocks. It stores them.

Wallet shards persist across `startSortie`. Run `shards` reset with the new sortie. A rating adds the same payout to both. Undo removes that payout from both.

### Undo and the timer

The combat snapshot restores timer phase. It does not restore elapsed time. That is existing `CombatSnapshot` behaviour. After undo, call `onQuestionShown` when the card is shown again.

### RNG

Drops use a Park–Miller LCG (`16807`, mod `2^31−1`) seeded per sortie. The same seed yields the same stream on the Dart VM and in the compiled script. The generator searches seeds; the chosen seed is stored in each vector.

## Golden vectors

`packages/game/test_vectors/*.json` is the shared input. Each file is a scripted event list plus the snapshot after every event. Expected values are produced by `packages/game_js/tool/generate_vectors.dart`, which runs this API on the Dart VM and checks the locked formulas (shard payout, grades, lore probability, caps) before writing.

```bash
cd packages/game_js
dart run tool/generate_vectors.dart
```

Do that only when the export shape changes. Do not regenerate to hide a rules change.

Coverage:

| Vector | What it locks |
|---|---|
| `patrol_hardcore_off` | Hardcore off, empty undo, default save |
| `patrol_shard_formula` | Again 0 / Hard 1 / Good 2 / Easy 3, combo, 0.5 accuracy floor, undo |
| `patrol_timeout_before_reveal_normal` | 15s question timeout, user still rates |
| `patrol_timeout_after_reveal_normal` | 10s answer timeout |
| `patrol_timeout_before_reveal_hardcore` | Flag after the answer, then a separate Again (2 HP) |
| `patrol_timeout_after_reveal_hardcore` | Same flag on the answer timer |
| `patrol_timeout_both_phases_normal` | Question timeout and answer timeout, user still rates |
| `patrol_pause_resume` | Pause freezes elapsed |
| `patrol_timer_disabled` | Disabled timer never fires |
| `patrol_wipe_reviews_continue` | HP 0, loot rarity drops, no lore, reviews continue |
| `patrol_lore_cap_combo_30_50` | Miss/hit pattern, cap 2 at combo 30 and at 50, quality 1.5, undo does not revoke a non-grant |
| `patrol_lore_undo_revoke` | Undo revokes the granting rating |
| `patrol_lore_blocked_while_paused` | Same seed, pause blocks the drop |
| `patrol_rate_on_question_still_rolls` | Same seed. `rate()` marks the card rated before the roll, so the drop still lands |
| `patrol_depth2_locked` | Depth 2 stays locked on a patrol clear |
| `siege_chip_and_boss` | Boss HP is cached overdue; only Good/Easy chip |
| `siege_depth2_lore` | Boss kill drops depth-2 id 021 |
| `siege_negative_overdue` | Negative overdue clamps to 0 |
| `deep_vault_50_grade_s_depth3` | Grade S, depth 3, id 036, quality 1.5 |
| `deep_vault_50_grade_a_timeout` | Grade A when a timeout breaks S |
| `deep_vault_50_grade_b` / `_c` / `_d` | Accuracy bands |
| `deep_vault_50_incomplete_d` / `_c` | `finalizeVault` before the target |
| `deep_vault_wipe_grade_c` | Wipe, no consolation, grade C at half the target |
| `deep_vault_50_again_blocks_lore` | Final Again still grades S and drops nothing |
| `deep_vault_100_grade_s` / `deep_vault_250_grade_s` | Grade waits for 100 and for 250 |

The Dart test also checks every snapshot against `LoreDropTable`, `gradeDeepVault`, and the enemy-bar rules, then compares it to the file. The Node test compares `reliquary_rules.js` to the same file. Both must match exactly.

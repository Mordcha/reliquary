import 'dart:convert';
import 'dart:io';

import 'package:reliquary_game/game.dart';
import 'package:reliquary_game_js/reliquary_rules.dart';

const String clockIso = '2026-11-09T00:00:00.000Z';

final DateTime clock = DateTime.parse(clockIso).toUtc();

final List<LoreCandidate> pair = [
  const LoreCandidate(id: '001', depth: 1),
  const LoreCandidate(id: '002', depth: 1),
];

final List<LoreCandidate> only021 = [const LoreCandidate(id: '021', depth: 2)];

final List<LoreCandidate> only036 = [const LoreCandidate(id: '036', depth: 3)];

final LoreDropTable table = LoreDropTable();

void main() {
  final outDir = _repoRoot().childDirectory('packages/game/test_vectors');
  if (outDir.existsSync()) {
    for (final entity in outDir.listSync()) {
      if (entity is File && entity.path.endsWith('.json')) {
        entity.deleteSync();
      }
    }
  } else {
    outDir.createSync(recursive: true);
  }

  final hitSeed = _findHitSeed();
  final capSeed = _findCapSeed();
  final siegeSeed = _findSiegeDepth2Seed();
  final vaultSeed = _findVaultDepth3Seed();
  stdout.writeln(
    'seeds hit=$hitSeed cap=$capSeed siege=$siegeSeed vault=$vaultSeed',
  );

  final drafts = <_Draft>[
    _hardcoreOff(),
    _shardFormula(),
    _timeoutBeforeNormal(),
    _timeoutAfterNormal(),
    _timeoutBeforeHardcore(),
    _timeoutAfterHardcore(),
    _timeoutBothNormal(),
    _pauseResume(),
    _timerDisabled(),
    _wipe(),
    _loreCap(capSeed),
    _loreUndo(hitSeed),
    _lorePaused(hitSeed),
    _rateOnQuestionStillRolls(hitSeed),
    _depth2Locked(),
    _siegeChip(),
    _siegeDepth2(siegeSeed),
    _siegeNegativeOverdue(),
    _vaultGradesS(vaultSeed),
    _vaultGradeA(),
    _vaultGradeBand(
      name: 'deep_vault_50_grade_b',
      goods: 33,
      hards: 17,
      letter: 'B',
    ),
    _vaultGradeBand(
      name: 'deep_vault_50_grade_c',
      goods: 25,
      hards: 25,
      letter: 'C',
    ),
    _vaultGradeBand(
      name: 'deep_vault_50_grade_d',
      goods: 24,
      hards: 26,
      letter: 'D',
    ),
    _vaultIncomplete(
      name: 'deep_vault_50_incomplete_d',
      goods: 24,
      letter: 'D',
    ),
    _vaultIncomplete(
      name: 'deep_vault_50_incomplete_c',
      goods: 25,
      letter: 'C',
    ),
    _vaultWipeGradeC(),
    _vaultAgainBlocks(),
    _vaultLength(cards: 100),
    _vaultLength(cards: 250),
    _saveLoad(),
  ];

  const encoder = JsonEncoder.withIndent('  ');
  for (final draft in drafts) {
    final file = outDir.childFile('${draft.name}.json');
    file.writeAsStringSync('${encoder.convert(draft.toJson())}\n');
    stdout.writeln('${draft.name}  events=${draft.events.length}');
  }
  stdout.writeln('wrote ${drafts.length} vectors to ${outDir.path}');
}

Directory _repoRoot() {
  var dir = Directory.current.absolute;
  while (true) {
    final agents = File('${dir.path}/AGENTS.md');
    final game = Directory('${dir.path}/packages/game');
    if (agents.existsSync() && game.existsSync()) return dir;
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError('repo root not found from ${Directory.current.path}');
    }
    dir = parent;
  }
}

extension on Directory {
  Directory childDirectory(String name) => Directory('$path/$name');
  File childFile(String name) => File('$path/$name');
}

class _Draft {
  _Draft({
    required this.name,
    required this.description,
    required this.seed,
    required this.pool,
    required this.events,
    required this.states,
  });

  final String name;
  final String description;
  final int seed;
  final List<LoreCandidate> pool;
  final List<Map<String, Object?>> events;
  final List<Map<String, Object?>> states;

  Map<String, Object?> toJson() => {
    'name': name,
    'description': description,
    'seed': seed,
    'clock': clockIso,
    'pool': poolToJson(pool),
    'events': events,
    'states': states,
  };
}

_Draft _run({
  required String name,
  required String description,
  required int seed,
  required List<LoreCandidate> pool,
  required List<Map<String, Object?>> events,
  void Function(
    List<Map<String, Object?>> events,
    List<Map<String, Object?>> states,
  )?
  check,
}) {
  final rules = ReliquaryRules(seed: seed, clock: clock, lorePool: pool);
  final written = <Map<String, Object?>>[];
  final states = <Map<String, Object?>>[];
  String? lastSave;
  for (final event in events) {
    final concrete = Map<String, Object?>.from(event);
    if (concrete['op'] == 'load' && concrete['json'] == '@lastSave') {
      final saved = lastSave;
      if (saved == null) throw StateError('$name load before save');
      concrete['json'] = saved;
    }
    final state = rules.apply(concrete);
    if (concrete['op'] == 'save') {
      final doc = state['saveDocument'];
      if (doc is! String || doc.isEmpty) {
        throw StateError('$name save did not emit a document');
      }
      lastSave = doc;
    }
    written.add(concrete);
    states.add(state);
  }
  check?.call(written, states);
  return _Draft(
    name: name,
    description: description,
    seed: seed,
    pool: pool,
    events: written,
    states: states,
  );
}

Map<String, Object?> ev(String op, [Map<String, Object?> fields = const {}]) =>
    {'op': op, ...fields};

Map<String, Object?> start(
  String mode, {
  bool? hardcore,
  int? vaultLength,
  int? cachedOverdue,
  int? chamberSize,
  bool? timerEnabled,
}) {
  return ev('start', {
    'mode': mode,
    if (hardcore != null) 'hardcore': hardcore,
    if (vaultLength != null) 'vaultLength': vaultLength,
    if (cachedOverdue != null) 'cachedOverdue': cachedOverdue,
    if (chamberSize != null) 'chamberSize': chamberSize,
    if (timerEnabled != null) 'timerEnabled': timerEnabled,
  });
}

Map<String, Object?> rate(int ease) => ev('rate', {'ease': ease});

List<Map<String, Object?>> rates(int count, int ease) => [
  for (var i = 0; i < count; i++) rate(ease),
];

Map<String, Object?> _stateAtRate(List<Map<String, Object?>> states, int n) {
  var seen = 0;
  for (final state in states) {
    if (_last(state)['op'] == 'rate') {
      seen += 1;
      if (seen == n) return state;
    }
  }
  throw StateError('rate $n not found');
}

Map<String, Object?> _last(Map<String, Object?> state) {
  final event = state['lastEvent'];
  if (event is! Map) throw StateError('lastEvent missing');
  return Map<String, Object?>.from(event);
}

Map<String, Object?>? _lore(Map<String, Object?> state) {
  final lore = _last(state)['lore'];
  if (lore == null) return null;
  if (lore is! Map) throw StateError('lore is not an object');
  return Map<String, Object?>.from(lore);
}

void _eq(Object? actual, Object? expected, String message) {
  if (actual != expected) {
    throw StateError('$message: $actual != $expected');
  }
}

int _findHitSeed() {
  for (var seed = 1; seed < 100000; seed++) {
    final rules = ReliquaryRules(seed: seed, clock: clock, lorePool: pair);
    rules.startSortie(mode: 'patrol', hardcore: false, chamberSize: 1);
    rules.onQuestionShown();
    rules.onAnswerShown();
    rules.onRate(3);
    if (_lore(rules.snapshot())?['hit'] == true) return seed;
  }
  throw StateError('no chamber-clear hit seed');
}

int _findCapSeed() {
  for (var seed = 1; seed < 200000; seed++) {
    final rules = ReliquaryRules(seed: seed, clock: clock, lorePool: pair);
    rules.startSortie(mode: 'patrol', hardcore: false);
    rules.onQuestionShown();
    rules.onAnswerShown();
    final hits = <bool>[];
    for (var card = 1; card <= 40; card++) {
      rules.onRate(3);
      if (card % 10 == 0) {
        hits.add(_lore(rules.snapshot())?['hit'] == true);
      }
    }
    if (hits.length == 4 &&
        hits[0] == false &&
        hits[1] == false &&
        hits[2] == true &&
        hits[3] == true) {
      return seed;
    }
  }
  throw StateError('no combo-cap seed');
}

int _findSiegeDepth2Seed() {
  for (var seed = 1; seed < 100000; seed++) {
    final rules = ReliquaryRules(seed: seed, clock: clock, lorePool: only021);
    rules.startSortie(mode: 'siege', hardcore: false, cachedOverdue: 10);
    for (var i = 0; i < 10; i++) {
      rules.onRate(3);
    }
    final lore = _lore(rules.snapshot());
    if (lore?['hit'] == true && lore?['id'] == '021') return seed;
  }
  throw StateError('no siege depth-2 seed');
}

int _findVaultDepth3Seed() {
  for (var seed = 1; seed < 100000; seed++) {
    final rules = ReliquaryRules(seed: seed, clock: clock, lorePool: only036);
    rules.startSortie(mode: 'deepVault', hardcore: false, vaultLength: 50);
    for (var i = 0; i < 50; i++) {
      rules.onRate(3);
    }
    final lore = _lore(rules.snapshot());
    if (lore?['hit'] == true && lore?['id'] == '036') return seed;
  }
  throw StateError('no deep-vault depth-3 seed');
}

_Draft _hardcoreOff() {
  return _run(
    name: 'patrol_hardcore_off',
    description:
        'Hardcore defaults off. Empty undo is a no-op. A Good pays 2 shards.',
    seed: 1,
    pool: pair,
    events: [
      start('patrol'),
      ev('undo'),
      ev('question'),
      ev('answer'),
      rate(3),
      ev('save'),
    ],
    check: (events, states) {
      _eq(states.first['hardcore'], false, 'hardcore');
      _eq(states.first['mode'], 'patrol', 'mode');
      _eq(states.first['chamberSize'], 10, 'chamber');
      _eq(states.first['maxHp'], 10, 'hp');
      _eq(states.first['questionSeconds'], 15, 'question');
      _eq(_last(states[1])['applied'], false, 'empty undo');
      final rated = _stateAtRate(states, 1);
      _eq(rated['shards'], 2, 'shards');
      _eq(rated['walletShards'], 2, 'wallet');
      _eq(rated['combo'], 1, 'combo');
      _eq(rated['pendingHardcoreAutoAgain'], false, 'flag');
      final saved = VaultDocument.decode(
        states.last['saveDocument']! as String,
      );
      _eq(saved.settings.hardcore, false, 'saved hardcore');
      _eq(saved.settings.questionSeconds, 15, 'saved question');
      _eq(saved.settings.answerSeconds, 10, 'saved answer');
      _eq(saved.settings.lastDeck, 'Reliquary::_smoke', 'deck');
      _eq(saved.walletShards, 2, 'saved wallet');
      _eq(saved.lore.length, 0, 'saved lore');
    },
  );
}

_Draft _shardFormula() {
  return _run(
    name: 'patrol_shard_formula',
    description:
        'Good, Easy, Hard, Again. Then undo Again and Hard. '
        'Payout is base × combo × accuracy weight, floored.',
    seed: 1,
    pool: const [],
    events: [
      start('patrol'),
      ev('question'),
      ev('answer'),
      rate(3),
      ev('question'),
      ev('answer'),
      rate(4),
      ev('question'),
      ev('answer'),
      rate(2),
      ev('question'),
      ev('answer'),
      rate(1),
      ev('undo'),
      ev('undo'),
    ],
    check: (events, states) {
      final goods = _stateAtRate(states, 1);
      final easy = _stateAtRate(states, 2);
      final hard = _stateAtRate(states, 3);
      final again = _stateAtRate(states, 4);
      _eq(goods['shards'], 2, 'good shards');
      _eq(goods['combo'], 1, 'good combo');
      _eq(goods['hp'], 10, 'good hp');
      _eq(_last(goods)['shardsGained'], 2, 'good gain');
      _eq(easy['shards'], 8, 'easy shards');
      _eq(easy['combo'], 2, 'easy combo');
      _eq(_last(easy)['shardsGained'], 6, 'easy gain');
      _eq(hard['shards'], 9, 'hard shards');
      _eq(hard['combo'], 2, 'hard combo');
      _eq(_last(hard)['shardsGained'], 1, 'hard gain');
      _eq(again['shards'], 9, 'again shards');
      _eq(again['combo'], 0, 'again combo');
      _eq(again['hp'], 9, 'again hp');
      _eq(_last(again)['shardsGained'], 0, 'again gain');
      _eq(states[states.length - 2]['shards'], 9, 'undo again shards');
      _eq(states[states.length - 2]['hp'], 10, 'undo again hp');
      _eq(states[states.length - 2]['combo'], 2, 'undo again combo');
      _eq(states.last['shards'], 8, 'undo hard shards');
      _eq(states.last['combo'], 2, 'undo hard combo');
      _eq(states.last['walletShards'], 8, 'wallet follows undo');
    },
  );
}

_Draft _timeoutBeforeNormal() {
  return _run(
    name: 'patrol_timeout_before_reveal_normal',
    description:
        'Question timer hits 15s. Normal timeout shows the answer, costs 1 HP, '
        'and does not rate. The player still chooses Good.',
    seed: 1,
    pool: const [],
    events: [
      start('patrol', hardcore: false),
      ev('question'),
      ev('tick', {'ms': 15000}),
      ev('timeout'),
      rate(3),
    ],
    check: (events, states) {
      final tick = states[2];
      _eq(_last(tick)['timerFired'], true, 'fired');
      final timeout = states[3];
      _eq(timeout['hp'], 9, 'hp');
      _eq(timeout['phase'], 'answer', 'phase');
      _eq(timeout['timerElapsedMs'], 0, 'elapsed reset');
      _eq(timeout['timedOutThisCard'], true, 'timed out');
      _eq(timeout['pendingHardcoreAutoAgain'], false, 'flag');
      _eq(timeout['ratedThisRun'], 0, 'not rated');
      _eq(_last(timeout)['answerShown'], true, 'shown');
      _eq(_last(timeout)['hardcoreAutoAgain'], false, 'auto');
      final rated = states[4];
      _eq(rated['combo'], 1, 'combo');
      _eq(rated['shards'], 2, 'shards');
      _eq(rated['hp'], 9, 'hp after good');
    },
  );
}

_Draft _timeoutAfterNormal() {
  return _run(
    name: 'patrol_timeout_after_reveal_normal',
    description: 'Answer timer hits 10s. Normal timeout costs 1 HP. Hard at combo 0 pays 0.',
    seed: 1,
    pool: const [],
    events: [
      start('patrol'),
      ev('question'),
      ev('answer'),
      ev('tick', {'ms': 10000}),
      ev('timeout'),
      rate(2),
    ],
    check: (events, states) {
      final timeout = states[4];
      _eq(timeout['hp'], 9, 'hp');
      _eq(timeout['phase'], 'answer', 'phase');
      _eq(timeout['pendingHardcoreAutoAgain'], false, 'flag');
      _eq(timeout['ratedThisRun'], 0, 'not rated');
      final rated = states[5];
      _eq(_last(rated)['shardsGained'], 0, 'hard pays 0');
      _eq(rated['combo'], 0, 'combo');
      _eq(rated['hp'], 9, 'hp');
    },
  );
}

_Draft _timeoutBeforeHardcore() {
  return _run(
    name: 'patrol_timeout_before_reveal_hardcore',
    description:
        'Hardcore question timeout sets the auto-Again flag and does not rate. '
        'The following Again is a separate rate: timeout HP plus Again HP.',
    seed: 1,
    pool: const [],
    events: [
      start('patrol', hardcore: true),
      ev('question'),
      ev('timeout'),
      rate(1),
    ],
    check: (events, states) {
      _eq(states.first['hardcore'], true, 'hardcore');
      final timeout = states[2];
      _eq(timeout['hp'], 9, 'hp');
      _eq(timeout['phase'], 'answer', 'phase');
      _eq(timeout['pendingHardcoreAutoAgain'], true, 'flag');
      _eq(timeout['ratedThisRun'], 0, 'not rated');
      _eq(_last(timeout)['hardcoreAutoAgain'], true, 'auto');
      final rated = states[3];
      _eq(rated['hp'], 8, 'hp');
      _eq(rated['combo'], 0, 'combo');
      _eq(rated['shards'], 0, 'shards');
      _eq(rated['pendingHardcoreAutoAgain'], false, 'flag cleared');
      _eq(rated['ratedThisRun'], 1, 'rated');
    },
  );
}

_Draft _timeoutAfterHardcore() {
  return _run(
    name: 'patrol_timeout_after_reveal_hardcore',
    description: 'Hardcore answer timeout sets the auto-Again flag only after the answer is showing.',
    seed: 1,
    pool: const [],
    events: [
      start('patrol', hardcore: true),
      ev('question'),
      ev('answer'),
      ev('timeout'),
      rate(1),
    ],
    check: (events, states) {
      final shown = states[2];
      _eq(shown['phase'], 'answer', 'shown');
      _eq(shown['pendingHardcoreAutoAgain'], false, 'not yet');
      final timeout = states[3];
      _eq(timeout['phase'], 'answer', 'still answer');
      _eq(timeout['hp'], 9, 'hp');
      _eq(timeout['pendingHardcoreAutoAgain'], true, 'flag');
      _eq(timeout['ratedThisRun'], 0, 'not rated');
      _eq(states[4]['hp'], 8, 'after again');
    },
  );
}

_Draft _timeoutBothNormal() {
  return _run(
    name: 'patrol_timeout_both_phases_normal',
    description:
        'Normal mode can time out on the question and again on the answer. '
        'The player still picks the ease.',
    seed: 1,
    pool: const [],
    events: [
      start('patrol', hardcore: false),
      ev('question'),
      ev('timeout'),
      ev('tick', {'ms': 10000}),
      ev('timeout'),
      rate(3),
    ],
    check: (events, states) {
      _eq(states[2]['hp'], 9, 'question timeout');
      _eq(_last(states[3])['timerFired'], true, 'answer fired');
      _eq(states[4]['hp'], 8, 'answer timeout');
      _eq(states[4]['pendingHardcoreAutoAgain'], false, 'flag');
      _eq(states[5]['hp'], 8, 'good does not heal');
      _eq(states[5]['combo'], 1, 'combo');
      _eq(states[5]['shards'], 2, 'shards');
    },
  );
}

_Draft _pauseResume() {
  return _run(
    name: 'patrol_pause_resume',
    description: 'Pause freezes the question timer. Resume lets it finish.',
    seed: 1,
    pool: const [],
    events: [
      start('patrol'),
      ev('question'),
      ev('tick', {'ms': 14000}),
      ev('pause'),
      ev('tick', {'ms': 10000}),
      ev('pause'),
      ev('tick', {'ms': 5000}),
      ev('resume'),
      ev('tick', {'ms': 1000}),
      ev('resume'),
    ],
    check: (events, states) {
      _eq(states[2]['timerElapsedMs'], 14000, '14s');
      _eq(_last(states[2])['timerFired'], false, 'not yet');
      _eq(states[2]['timerSeconds'], 1, 'ceil second');
      _eq(states[4]['timerPaused'], true, 'paused');
      _eq(states[4]['timerElapsedMs'], 14000, 'frozen');
      _eq(_last(states[4])['timerFired'], false, 'pause tick');
      _eq(states[6]['timerElapsedMs'], 14000, 'second pause');
      _eq(states[8]['timerPaused'], false, 'resumed');
      _eq(states[8]['timerElapsedMs'], 15000, 'clamped');
      _eq(_last(states[8])['timerFired'], true, 'fired');
      _eq(states[8]['hp'], 10, 'tick does not spend HP');
    },
  );
}

_Draft _timerDisabled() {
  return _run(
    name: 'patrol_timer_disabled',
    description: 'A disabled timer never fires.',
    seed: 1,
    pool: const [],
    events: [
      start('patrol', timerEnabled: false),
      ev('question'),
      ev('tick', {'ms': 60000}),
    ],
    check: (events, states) {
      _eq(states.last['timerEnabled'], false, 'disabled');
      _eq(states.last['timerElapsedMs'], 0, 'elapsed');
      _eq(_last(states.last)['timerFired'], false, 'fired');
      _eq(states.last['hp'], 10, 'hp');
    },
  );
}

_Draft _wipe() {
  return _run(
    name: 'patrol_wipe_reviews_continue',
    description:
        'Ten Agains wipe at HP 0, drop loot one rarity, and grant no lore. '
        'A later Good still rates.',
    seed: 1,
    pool: pair,
    events: [
      start('patrol'),
      for (var i = 0; i < 10; i++) ...[ev('question'), ev('answer'), rate(1)],
      ev('question'),
      ev('answer'),
      rate(3),
    ],
    check: (events, states) {
      final wipe = _stateAtRate(states, 10);
      _eq(wipe['hp'], 0, 'hp');
      _eq(wipe['wiped'], true, 'wiped');
      _eq(wipe['lootRarityDropped'], true, 'loot');
      _eq(wipe['dropsThisSession'], 0, 'no lore');
      _eq(_lore(wipe), null, 'no consolation');
      final kept = _stateAtRate(states, 11);
      _eq(kept['hp'], 0, 'stays 0');
      _eq(kept['wiped'], true, 'still wiped');
      _eq(kept['combo'], 1, 'reviews continue');
      _eq(kept['ratedThisRun'], 11, 'rated');
      _eq((kept['shards'] as int) > 0, true, 'shards after wipe');
    },
  );
}

_Draft _loreCap(int seed) {
  return _run(
    name: 'patrol_lore_cap_combo_30_50',
    description:
        'Fixed seed. Chamber clears at combo 10 and 20 miss. Clears at 30 and 40 hit. '
        'Combo 50 keeps the cap at 2 and raises quality weight. '
        'Undo of the non-granting 50th Good does not revoke a drop.',
    seed: seed,
    pool: pair,
    events: [
      start('patrol'),
      ev('question'),
      ev('answer'),
      ...rates(50, 3),
      ev('undo'),
    ],
    check: (events, states) {
      void expectRoll(
        int card, {
        required bool hit,
        required double p,
        String? id,
      }) {
        final state = _stateAtRate(states, card);
        final lore = _lore(state);
        if (lore == null) throw StateError('card $card should roll');
        _eq(lore['hit'], hit, 'card $card hit');
        _eq(lore['p'], p, 'card $card p');
        if (hit) _eq(lore['id'], id, 'card $card id');
      }

      expectRoll(
        10,
        hit: false,
        p: table.rollProbability(peakComboInChamber: 10, pityMisses: 0),
      );
      _eq(_stateAtRate(states, 10)['pityMisses'], 1, 'pity 10');
      _eq(_stateAtRate(states, 10)['loreSessionCap'], 1, 'cap 10');
      expectRoll(
        20,
        hit: false,
        p: table.rollProbability(peakComboInChamber: 20, pityMisses: 1),
      );
      _eq(_stateAtRate(states, 20)['loreSessionCap'], 1, 'cap 20');
      expectRoll(
        30,
        hit: true,
        p: table.rollProbability(peakComboInChamber: 30, pityMisses: 2),
        id: '001',
      );
      _eq(_stateAtRate(states, 30)['dropsThisSession'], 1, 'drops 30');
      _eq(_stateAtRate(states, 30)['loreSessionCap'], 2, 'cap 30');
      _eq(_stateAtRate(states, 30)['pityMisses'], 0, 'pity reset');
      expectRoll(
        40,
        hit: true,
        p: table.rollProbability(peakComboInChamber: 40, pityMisses: 0),
        id: '002',
      );
      _eq(_stateAtRate(states, 40)['dropsThisSession'], 2, 'drops 40');
      final at50 = _stateAtRate(states, 50);
      _eq(_lore(at50), null, 'third drop blocked');
      _eq(at50['dropsThisSession'], 2, 'drops stay 2');
      _eq(at50['combo'], 50, 'combo 50');
      _eq(at50['loreSessionCap'], table.sessionCap(50), 'cap 50');
      _eq(at50['loreSessionCap'], 2, 'cap is 2');
      _eq(at50['loreQualityWeight'], table.qualityWeight(50), 'quality');
      _eq(at50['loreQualityWeight'], 1.5, 'quality 1.5');
      _eq((at50['discoveredLore'] as List).length, 2, 'two fragments');
      final undone = states.last;
      _eq(_last(undone)['applied'], true, 'undo');
      _eq(undone['combo'], 49, 'combo rewound');
      _eq(undone['loreQualityWeight'], 1.0, 'quality rewound');
      _eq(undone['dropsThisSession'], 2, 'undo did not revoke');
      _eq((undone['discoveredLore'] as List).length, 2, 'both remain');
      _eq(undone['lastLoreId'], '002', 'last id');
      _eq(undone['walletShards'], undone['shards'], 'wallet');
    },
  );
}

_Draft _loreUndo(int seed) {
  return _run(
    name: 'patrol_lore_undo_revoke',
    description:
        'A chamber-clear Good grants a fragment. Undo of that rating revokes it. '
        'Elapsed time is not part of the combat snapshot, so it stays.',
    seed: seed,
    pool: pair,
    events: [
      start('patrol', chamberSize: 1),
      ev('question'),
      ev('answer'),
      ev('tick', {'ms': 3000}),
      rate(3),
      ev('undo'),
      ev('question'),
    ],
    check: (events, states) {
      final granted = states[4];
      final lore = _lore(granted);
      _eq(lore?['hit'], true, 'hit');
      _eq(lore?['id'], '001', 'id');
      _eq(granted['dropsThisSession'], 1, 'drops');
      _eq((granted['discoveredLore'] as List).length, 1, 'saved');
      _eq(granted['walletShards'], 2, 'wallet');
      final undone = states[5];
      _eq(_last(undone)['applied'], true, 'applied');
      _eq(undone['dropsThisSession'], 0, 'drops');
      _eq(undone['lastLoreId'], null, 'id');
      _eq((undone['discoveredLore'] as List).length, 0, 'revoked');
      _eq(undone['walletShards'], 0, 'wallet');
      _eq(undone['shards'], 0, 'shards');
      _eq(undone['phase'], 'answer', 'phase restored');
      _eq(undone['timerElapsedMs'], 3000, 'elapsed not restored');
      _eq(states.last['phase'], 'question', 'card shown again');
      _eq(states.last['timerElapsedMs'], 0, 'new question');
    },
  );
}

_Draft _lorePaused(int seed) {
  return _run(
    name: 'patrol_lore_blocked_while_paused',
    description:
        'Same seed as the granting undo vector. Pause blocks the drop.',
    seed: seed,
    pool: pair,
    events: [
      start('patrol', chamberSize: 1),
      ev('question'),
      ev('answer'),
      ev('pause'),
      rate(3),
    ],
    check: (events, states) {
      final rated = states.last;
      _eq(_lore(rated), null, 'no drop');
      _eq(rated['dropsThisSession'], 0, 'drops');
      _eq(rated['pityMisses'], 0, 'pity');
      _eq((rated['discoveredLore'] as List).length, 0, 'none');
      _eq(rated['shards'], 2, 'combat still pays');
      _eq(_last(rated)['chamberCleared'], true, 'cleared');
    },
  );
}

_Draft _rateOnQuestionStillRolls(int seed) {
  return _run(
    name: 'patrol_rate_on_question_still_rolls',
    description:
        'Same seed as the granting undo vector. rate() marks the card rated before the lore roll, '
        'so a chamber-clear Good still drops when the answer was not shown. '
        'mayRoll rejects a question phase; SortieSession.rate has already left it.',
    seed: seed,
    pool: pair,
    events: [start('patrol', chamberSize: 1), ev('question'), rate(3)],
    check: (events, states) {
      final rated = states.last;
      final lore = _lore(rated);
      _eq(lore?['hit'], true, 'hit');
      _eq(lore?['id'], '001', 'id');
      _eq(rated['phase'], 'rated', 'phase');
      _eq(rated['dropsThisSession'], 1, 'drops');
      _eq((rated['discoveredLore'] as List).length, 1, 'saved');
    },
  );
}

_Draft _depth2Locked() {
  return _run(
    name: 'patrol_depth2_locked',
    description: 'A depth-2 fragment is not in the eligible pool before a siege chip or 200 successes.',
    seed: 1,
    pool: only021,
    events: [
      start('patrol', chamberSize: 1),
      ev('question'),
      ev('answer'),
      rate(3),
    ],
    check: (events, states) {
      final lore = _lore(states.last);
      _eq(lore?['hit'], false, 'miss');
      _eq(lore?['id'], null, 'id');
      _eq(states.last['pityMisses'], 1, 'pity');
      _eq(states.last['firstSiegeChip'], false, 'no chip');
      _eq((states.last['discoveredLore'] as List).length, 0, 'none');
    },
  );
}

_Draft _siegeChip() {
  return _run(
    name: 'siege_chip_and_boss',
    description: 'Boss HP is the cached overdue. Hard and Again chip 0. Good and Easy chip 1.',
    seed: 1,
    pool: pair,
    events: [
      start('siege', cachedOverdue: 3),
      ev('question'),
      ev('answer'),
      rate(2),
      ev('question'),
      ev('answer'),
      rate(1),
      ev('question'),
      ev('answer'),
      rate(3),
      ev('question'),
      ev('answer'),
      rate(3),
      ev('question'),
      ev('answer'),
      rate(4),
    ],
    check: (events, states) {
      _eq(states.first['bossMaxHp'], 3, 'max');
      _eq(states.first['bossHp'], 3, 'hp');
      _eq(states.first['enemyHpMax'], 3, 'enemy max');
      final hard = _stateAtRate(states, 1);
      _eq(hard['bossHp'], 3, 'hard');
      _eq(_last(hard)['siegeChipped'], false, 'hard chip');
      _eq(hard['chamberRemaining'], 9, 'hard chamber');
      final again = _stateAtRate(states, 2);
      _eq(again['bossHp'], 3, 'again');
      _eq(again['hp'], 9, 'again hp');
      _eq(again['chamberRemaining'], 9, 'again chamber');
      final good = _stateAtRate(states, 3);
      _eq(good['bossHp'], 2, 'good');
      _eq(_last(good)['siegeChipped'], true, 'good chip');
      _eq(good['firstSiegeChip'], true, 'first chip');
      _eq(_stateAtRate(states, 4)['bossHp'], 1, 'second good');
      final easy = _stateAtRate(states, 5);
      _eq(easy['bossHp'], 0, 'dead');
      _eq(_last(easy)['chamberCleared'], true, 'clear');
      _eq(_last(easy)['siegeChipped'], true, 'easy chip');
    },
  );
}

_Draft _siegeDepth2(int seed) {
  return _run(
    name: 'siege_depth2_lore',
    description: 'Killing the overdue boss is a chest. The first chip unlocks depth 2, so 021 can drop.',
    seed: seed,
    pool: only021,
    events: [start('siege', cachedOverdue: 10), ...rates(10, 3)],
    check: (events, states) {
      final last = states.last;
      final lore = _lore(last);
      _eq(last['bossHp'], 0, 'dead');
      _eq(last['firstSiegeChip'], true, 'chip');
      _eq(lore?['hit'], true, 'hit');
      _eq(lore?['id'], '021', 'id');
      _eq(
        lore?['p'],
        table.rollProbability(peakComboInChamber: 10, pityMisses: 0),
        'p',
      );
      _eq(lore?['qualityWeight'], 1.0, 'quality');
      _eq((last['discoveredLore'] as List).length, 1, 'one');
    },
  );
}

_Draft _siegeNegativeOverdue() {
  return _run(
    name: 'siege_negative_overdue',
    description: 'A negative cached overdue is clamped to 0 boss HP.',
    seed: 1,
    pool: const [],
    events: [start('siege', cachedOverdue: -4), rate(3)],
    check: (events, states) {
      _eq(states.first['bossMaxHp'], 0, 'max');
      _eq(states.first['bossHp'], 0, 'hp');
      _eq(states.last['bossHp'], 0, 'stays');
      _eq(_last(states.last)['siegeChipped'], false, 'no chip');
    },
  );
}

_Draft _vaultGradesS(int seed) {
  return _run(
    name: 'deep_vault_50_grade_s_depth3',
    description:
        'Fifty Goods, no timeouts: grade S. The clear unlocks depth 3 and 036 drops. '
        'Quality weight at combo 50 is 1.5.',
    seed: seed,
    pool: only036,
    events: [start('deepVault', vaultLength: 50), ...rates(50, 3)],
    check: (events, states) {
      _eq(_stateAtRate(states, 49)['grade'], null, 'not early');
      final last = states.last;
      _eq(last['grade'], 'S', 'grade');
      _eq(last['vaultTargetMet'], true, 'met');
      _eq(last['firstDeepVaultAOrS'], true, 'unlock');
      _eq(last['timeoutCount'], 0, 'timeouts');
      final lore = _lore(last);
      _eq(lore?['hit'], true, 'hit');
      _eq(lore?['id'], '036', 'id');
      _eq(lore?['qualityWeight'], 1.5, 'quality');
      _eq(
        lore?['p'],
        table.rollProbability(peakComboInChamber: 50, pityMisses: 0),
        'p',
      );
    },
  );
}

_Draft _vaultGradeA() {
  return _run(
    name: 'deep_vault_50_grade_a_timeout',
    description: 'One question timeout plus fifty Goods is accuracy 1 with a timeout: grade A, not S.',
    seed: 1,
    pool: const [],
    events: [
      start('deepVault', vaultLength: 50),
      ev('question'),
      ev('tick', {'ms': 15000}),
      ev('timeout'),
      ...rates(50, 3),
    ],
    check: (events, states) {
      final last = states.last;
      _eq(last['grade'], 'A', 'grade');
      _eq(last['timeoutCount'], 1, 'timeout');
      _eq(last['goodPlusEasy'], 50, 'goods');
      _eq(last['ratedThisRun'], 50, 'rated');
      _eq(last['hp'], 9, 'hp');
      _eq(last['vaultTargetMet'], true, 'met');
    },
  );
}

_Draft _vaultGradeBand({
  required String name,
  required int goods,
  required int hards,
  required String letter,
}) {
  return _run(
    name: name,
    description: 'Deep Vault 50. $goods Good and $hards Hard. Grade $letter.',
    seed: 1,
    pool: const [],
    events: [
      start('deepVault', vaultLength: 50),
      ...rates(goods, 3),
      ...rates(hards, 2),
    ],
    check: (events, states) {
      final last = states.last;
      _eq(last['grade'], letter, 'grade');
      _eq(last['goodPlusEasy'], goods, 'goods');
      _eq(last['ratedThisRun'], goods + hards, 'rated');
      _eq(last['wiped'], false, 'wipe');
      _eq(last['vaultLength'], 50, 'length');
    },
  );
}

_Draft _vaultIncomplete({
  required String name,
  required int goods,
  required String letter,
}) {
  return _run(
    name: name,
    description:
        'Queue ended after $goods of 50. finalizeVault grades $letter.',
    seed: 1,
    pool: const [],
    events: [
      start('deepVault', vaultLength: 50),
      ...rates(goods, 3),
      ev('finalize'),
    ],
    check: (events, states) {
      _eq(_stateAtRate(states, goods)['grade'], null, 'before finalize');
      final last = states.last;
      _eq(last['grade'], letter, 'grade');
      _eq(last['vaultTargetMet'], false, 'short');
      _eq(last['ratedThisRun'], goods, 'rated');
      _eq(_last(last)['op'], 'finalize', 'op');
    },
  );
}

_Draft _vaultWipeGradeC() {
  return _run(
    name: 'deep_vault_wipe_grade_c',
    description:
        'Ten Agains wipe the vault. Thirty ratings is at least half the target, so finalize is C. '
        'Agains count toward the fixed length. No consolation fragment.',
    seed: 1,
    pool: pair,
    events: [
      start('deepVault', vaultLength: 50),
      ...rates(10, 1),
      ...rates(20, 3),
      ev('finalize'),
    ],
    check: (events, states) {
      final wiped = _stateAtRate(states, 10);
      _eq(wiped['hp'], 0, 'hp');
      _eq(wiped['wiped'], true, 'wiped');
      _eq(wiped['lootRarityDropped'], true, 'loot');
      _eq(_lore(wiped), null, 'no lore');
      final last = states.last;
      _eq(last['grade'], 'C', 'grade');
      _eq(last['ratedThisRun'], 30, 'rated');
      _eq(last['vaultTargetMet'], false, 'short');
      _eq(last['dropsThisSession'], 0, 'drops');
    },
  );
}

_Draft _vaultAgainBlocks() {
  return _run(
    name: 'deep_vault_50_again_blocks_lore',
    description: 'Forty-nine Goods and a final Again still grade S, and Again never drops lore.',
    seed: 1,
    pool: pair,
    events: [start('deepVault', vaultLength: 50), ...rates(49, 3), rate(1)],
    check: (events, states) {
      final last = states.last;
      _eq(last['grade'], 'S', 'grade');
      _eq(last['hp'], 9, 'hp');
      _eq(last['goodPlusEasy'], 49, 'goods');
      _eq(_lore(last), null, 'blocked');
      _eq(last['dropsThisSession'], 0, 'drops');
      _eq(last['firstDeepVaultAOrS'], true, 'unlock');
    },
  );
}

_Draft _vaultLength({required int cards}) {
  return _run(
    name: 'deep_vault_${cards}_grade_s',
    description:
        'Deep Vault $cards. Grade stays empty until card $cards, then S.',
    seed: 1,
    pool: const [],
    events: [
      start('deepVault', vaultLength: cards),
      ...rates(cards, 3),
    ],
    check: (events, states) {
      final early = cards == 250 ? 100 : 50;
      _eq(_stateAtRate(states, early)['grade'], null, 'not at $early');
      _eq(states.last['grade'], 'S', 'grade');
      _eq(states.last['vaultLength'], cards, 'length');
      _eq(states.last['vaultTargetMet'], true, 'met');
      _eq(states.last['ratedThisRun'], cards, 'rated');
    },
  );
}

_Draft _saveLoad() {
  final document = VaultDocument(
    walletShards: 40,
    lore: const [
      LoreRecord(
        id: '001',
        ts: clockIso,
        sourceRun: 'archive',
        streakAtDrop: 4,
      ),
    ],
    settings: SettingsJson.defaults.copyWith(
      questionSeconds: 17,
      hardcore: true,
      timerPlus2: true,
      weaponSkinOwned: true,
      dailyShieldCharges: 2,
      lastMode: 'siege',
      lastVaultLength: 100,
    ),
  );
  final encoded = document.encode();
  return _run(
    name: 'save_load_wallet_lore_settings',
    description:
        'load replaces wallet, lore, and settings without rewinding the sortie. '
        'Hardcore and the question limit apply immediately. save writes that document back.',
    seed: 1,
    pool: pair,
    events: [
      start('patrol', hardcore: false),
      ev('question'),
      ev('load', {'json': encoded}),
      ev('timeout'),
      rate(1),
      ev('save'),
    ],
    check: (events, states) {
      _eq(states[1]['questionSeconds'], 15, 'before');
      _eq(states[1]['hardcore'], false, 'before flag');
      final loaded = states[2];
      _eq(loaded['walletShards'], 40, 'wallet');
      _eq(loaded['questionSeconds'], 17, 'question');
      _eq(loaded['timerLimitMs'], 17000, 'limit');
      _eq(loaded['timerRemainingMs'], 17000, 'remaining');
      _eq(loaded['hardcore'], true, 'hardcore');
      _eq(loaded['mode'], 'patrol', 'sortie mode stays');
      _eq((loaded['discoveredLore'] as List).length, 1, 'lore');
      _eq(loaded['shards'], 0, 'run shards untouched');
      final timeout = states[3];
      _eq(_last(timeout)['hardcoreAutoAgain'], true, 'flag');
      _eq(timeout['hp'], 9, 'hp');
      _eq(timeout['ratedThisRun'], 0, 'not rated');
      final rated = states[4];
      _eq(rated['hp'], 8, 'again');
      _eq(rated['walletShards'], 40, 'again pays 0');
      _eq(states.last['saveDocument'], encoded, 'round trip');
    },
  );
}

import 'dart:convert';
import 'dart:io';

import 'package:reliquary_game/game.dart';
import 'package:reliquary_game_js/reliquary_rules.dart';
import 'package:test/test.dart';

void main() {
  final clock = DateTime.utc(2026, 11, 9);

  test('park-miller first draw is stable', () {
    expect(ParkMillerRng(1).nextDouble(), 16807 / 2147483647.0);
  });

  test('shard payout matches base × combo × accuracy weight', () {
    final rules = ReliquaryRules(seed: 1, clock: clock);
    rules.startSortie(mode: 'patrol', hardcore: false);
    var combo = 0;
    var goodPlusEasy = 0;
    var rated = 0;
    var shards = 0;
    var hp = 10;
    for (final ease in [Ease.good, Ease.easy, Ease.hard, Ease.again]) {
      rules.onQuestionShown();
      rules.onAnswerShown();
      rules.onRate(ease.ankiEase);
      if (ease == Ease.again) {
        hp = applyHpLoss(hp, hpLossForAgain(CombatConfig.v1));
      }
      combo = comboAfter(ease, combo);
      rated += 1;
      if (ease.isSuccess) goodPlusEasy += 1;
      shards += shardPayoutFloored(
        ease: ease,
        combo: combo,
        goodPlusEasy: goodPlusEasy,
        ratedThisRun: rated,
      );
      final snap = rules.snapshot();
      expect(snap['shards'], shards);
      expect(snap['combo'], combo);
      expect(snap['hp'], hp);
      expect(snap['walletShards'], shards);
    }
    expect(shards, 9);
    expect(hp, 9);
  });

  test('timeout never rates; hardcore only raises the Again flag', () {
    final normal = ReliquaryRules(seed: 1, clock: clock);
    normal.startSortie(mode: 'patrol', hardcore: false);
    normal.onQuestionShown();
    expect(normal.tick(15000), isTrue);
    normal.onTimeout();
    expect(normal.snapshot()['hp'], 9);
    expect(normal.snapshot()['ratedThisRun'], 0);
    expect(normal.snapshot()['pendingHardcoreAutoAgain'], isFalse);

    final hardcore = ReliquaryRules(seed: 1, clock: clock);
    hardcore.startSortie(mode: 'patrol', hardcore: true);
    hardcore.onQuestionShown();
    hardcore.onAnswerShown();
    hardcore.onTimeout();
    expect(hardcore.snapshot()['phase'], 'answer');
    expect(hardcore.snapshot()['pendingHardcoreAutoAgain'], isTrue);
    expect(hardcore.snapshot()['ratedThisRun'], 0);
    hardcore.onRate(1);
    expect(hardcore.snapshot()['hp'], 8);
    expect(hardcore.snapshot()['pendingHardcoreAutoAgain'], isFalse);
  });

  test('wipe at 0 still pays the next Good from the shard formula', () {
    final rules = ReliquaryRules(seed: 1, clock: clock);
    rules.startSortie(mode: 'patrol');
    for (var i = 0; i < 10; i++) {
      rules.onRate(1);
    }
    expect(rules.snapshot()['hp'], 0);
    expect(rules.snapshot()['wiped'], isTrue);
    expect(rules.snapshot()['lootRarityDropped'], isTrue);
    rules.onRate(3);
    final gained = shardPayoutFloored(
      ease: Ease.good,
      combo: 1,
      goodPlusEasy: 1,
      ratedThisRun: 11,
    );
    expect(rules.snapshot()['shards'], gained);
    expect(rules.snapshot()['hp'], 0);
    expect(rules.snapshot()['combo'], 1);
  });

  test('fifty Goods grade S through gradeDeepVault', () {
    final rules = ReliquaryRules(seed: 1, clock: clock);
    rules.startSortie(mode: 'deepVault', vaultLength: 50);
    for (var i = 0; i < 49; i++) {
      rules.onRate(3);
    }
    expect(rules.snapshot()['grade'], isNull);
    rules.onRate(3);
    expect(
      rules.snapshot()['grade'],
      gradeDeepVault(
        target: 50,
        rated: 50,
        goodPlusEasy: 50,
        timeoutCount: 0,
        wiped: false,
      ).letter,
    );
  });

  test('undo revokes the granting rating and load restores the document', () {
    const pool = [LoreCandidate(id: '001', depth: 1)];
    ReliquaryRules? hit;
    for (var seed = 1; seed < 5000; seed++) {
      final rules = ReliquaryRules(seed: seed, clock: clock, lorePool: pool);
      rules.startSortie(mode: 'patrol', chamberSize: 1);
      rules.onQuestionShown();
      rules.onAnswerShown();
      rules.onRate(3);
      final lore = (rules.snapshot()['lastEvent']! as Map)['lore'];
      if (lore is Map && lore['hit'] == true) {
        hit = rules;
        break;
      }
    }
    final rules = hit;
    expect(rules, isNotNull);
    final granted = rules!;
    final saved = granted.save();
    expect(granted.snapshot()['lastLoreId'], '001');
    granted.onUndo();
    expect(granted.snapshot()['lastLoreId'], isNull);
    expect(granted.snapshot()['dropsThisSession'], 0);
    expect(granted.discovered, isEmpty);
    expect(granted.walletShards, 0);
    granted.load(saved);
    expect(granted.discovered, hasLength(1));
    expect(granted.walletShards, 2);
    expect(granted.save(), saved);
  });

  test('combo 30/50 cap vector matches the locked drop table', () {
    final file = File('../game/test_vectors/patrol_lore_cap_combo_30_50.json');
    final vector = jsonDecode(file.readAsStringSync());
    if (vector is! Map) fail('cap vector');
    final rules = ReliquaryRules(
      seed: (vector['seed'] as num).toInt(),
      clock: DateTime.parse(vector['clock'] as String),
      lorePool: parsePool(vector['pool']),
    );
    final rawEvents = vector['events'];
    if (rawEvents is! List) fail('events');
    final states = <Map<String, Object?>>[];
    for (final event in rawEvents) {
      if (event is! Map) fail('event');
      states.add(rules.apply(Map<String, Object?>.from(event)));
    }
    const table = LoreDropTable();
    Map<String, Object?>? loreAt(int n) {
      var seen = 0;
      for (final state in states) {
        final last = state['lastEvent'];
        if (last is Map && last['op'] == 'rate') {
          seen += 1;
          if (seen == n) {
            final lore = last['lore'];
            if (lore == null) return null;
            if (lore is! Map) fail('lore');
            return Map<String, Object?>.from(lore);
          }
        }
      }
      fail('rate $n');
    }

    expect(
      loreAt(10)!['p'],
      table.rollProbability(peakComboInChamber: 10, pityMisses: 0),
    );
    expect(loreAt(10)!['hit'], isFalse);
    expect(
      loreAt(20)!['p'],
      table.rollProbability(peakComboInChamber: 20, pityMisses: 1),
    );
    expect(loreAt(30)!['hit'], isTrue);
    expect(loreAt(30)!['id'], '001');
    expect(
      loreAt(30)!['p'],
      table.rollProbability(peakComboInChamber: 30, pityMisses: 2),
    );
    expect(loreAt(40)!['hit'], isTrue);
    expect(loreAt(40)!['id'], '002');
    expect(loreAt(50), isNull);
    expect(states.last['loreSessionCap'], 2);
    expect(states.last['combo'], 49);
    expect(rules.snapshot()['loreQualityWeight'], table.qualityWeight(49));
  });
}

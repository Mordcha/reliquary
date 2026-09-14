import 'package:reliquary_game/game.dart';
import 'package:test/test.dart';

void main() {
  const table = LoreDropTable();

  group('probability table (locked)', () {
    test('combo 22 first roll → 0.035 × 2.5 = 0.0875', () {
      expect(table.comboMultiplier(22), 2.5);
      expect(
        table.rollProbability(peakComboInChamber: 22, pityMisses: 0),
        closeTo(0.0875, 1e-12),
      );
    });

    test('streak bands', () {
      expect(table.comboMultiplier(0), 1.0);
      expect(table.comboMultiplier(9), 1.0);
      expect(table.comboMultiplier(10), 1.75);
      expect(table.comboMultiplier(19), 1.75);
      expect(table.comboMultiplier(20), 2.5);
      expect(table.comboMultiplier(29), 2.5);
      expect(table.comboMultiplier(30), 3.5);
      expect(table.comboMultiplier(49), 3.5);
      expect(table.comboMultiplier(50), 5.0);
    });

    test('soft pity +0.02 per miss; hard ceiling 0.25', () {
      expect(
        table.rollProbability(peakComboInChamber: 0, pityMisses: 1),
        closeTo(0.055, 1e-12),
      );
      final hot = table.rollProbability(peakComboInChamber: 50, pityMisses: 20);
      expect(hot, LoreDropTable.pCeiling);
      expect(hot <= 0.25, isTrue);
    });
  });

  group('session cap and quality weight', () {
    test('default cap 1; combo 30 → 2; combo 50 still 2', () {
      expect(table.sessionCap(0), 1);
      expect(table.sessionCap(29), 1);
      expect(table.sessionCap(30), 2);
      expect(table.sessionCap(50), 2);
    });

    test('combo 50 raises quality weight, not cap', () {
      expect(table.qualityWeight(49), 1.0);
      expect(table.qualityWeight(50), 1.5);
    });
  });

  group('eligibility', () {
    test('never on Again, mid-question, pause, or wipe consolation', () {
      bool roll({
        bool chest = true,
        Ease? ease = Ease.good,
        bool mid = false,
        bool paused = false,
        bool wiped = false,
        int drops = 0,
        int peak = 0,
      }) => table.mayRoll(
        chamberClearedOrChest: chest,
        lastEase: ease,
        midQuestion: mid,
        paused: paused,
        wipedThisTick: wiped,
        dropsThisSession: drops,
        peakComboThisSession: peak,
      );

      expect(roll(), isTrue);
      expect(roll(ease: Ease.again), isFalse);
      expect(roll(mid: true), isFalse);
      expect(roll(paused: true), isFalse);
      expect(roll(wiped: true), isFalse);
      expect(roll(chest: false), isFalse);
      expect(roll(drops: 1), isFalse);
      expect(roll(drops: 1, peak: 30), isTrue);
      expect(roll(drops: 2, peak: 50), isFalse);
    });
  });

  group('depth unlocks', () {
    test(
      'depth 1 on first sortie; 2 at 200 or siege chip; 3 at 1000 or vault A/S',
      () {
        expect(
          table.unlockedDepth(
            lifetimeSuccessfulRatings: 0,
            firstSiegeChip: false,
            firstDeepVaultAOrS: false,
            firstSortieStarted: false,
          ),
          0,
        );
        expect(
          table.unlockedDepth(
            lifetimeSuccessfulRatings: 0,
            firstSiegeChip: false,
            firstDeepVaultAOrS: false,
            firstSortieStarted: true,
          ),
          1,
        );
        expect(
          table.unlockedDepth(
            lifetimeSuccessfulRatings: 200,
            firstSiegeChip: false,
            firstDeepVaultAOrS: false,
            firstSortieStarted: true,
          ),
          2,
        );
        expect(
          table.unlockedDepth(
            lifetimeSuccessfulRatings: 0,
            firstSiegeChip: true,
            firstDeepVaultAOrS: false,
            firstSortieStarted: true,
          ),
          2,
        );
        expect(
          table.unlockedDepth(
            lifetimeSuccessfulRatings: 1000,
            firstSiegeChip: false,
            firstDeepVaultAOrS: false,
            firstSortieStarted: true,
          ),
          3,
        );
        expect(
          table.unlockedDepth(
            lifetimeSuccessfulRatings: 0,
            firstSiegeChip: false,
            firstDeepVaultAOrS: true,
            firstSortieStarted: true,
          ),
          3,
        );
      },
    );
  });

  group('RNG hook', () {
    final pool = [
      const LoreCandidate(id: '001', depth: 1),
      const LoreCandidate(id: '021', depth: 2),
    ];

    test('injected 0.0 always hits when eligible; 1.0 always misses', () {
      final hit = LoreDropRng(nextDouble: () => 0.0);
      final miss = LoreDropRng(nextDouble: () => 1.0);
      final eligiblePool = hit.eligiblePool(undiscovered: pool, maxDepth: 1);
      expect(eligiblePool.map((c) => c.id), ['001']);

      final h = hit.roll(
        eligible: true,
        peakComboInChamber: 22,
        pityMisses: 0,
        peakComboThisSession: 22,
        pool: eligiblePool,
        pickIndex: 0,
      );
      expect(h.hit, isTrue);
      expect(h.id, '001');
      expect(h.p, closeTo(0.0875, 1e-12));

      final m = miss.roll(
        eligible: true,
        peakComboInChamber: 22,
        pityMisses: 0,
        peakComboThisSession: 22,
        pool: eligiblePool,
        pickIndex: 0,
      );
      expect(m.hit, isFalse);
      expect(m.id, isNull);
    });

    test('session roll + undo revokes the drop', () {
      final rng = LoreDropRng(nextDouble: () => 0.0);
      final s = SortieSession(chamberSize: 1, loreRng: rng);
      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      final before = s.snapshot();
      final out = s.rate(Ease.good, lorePool: pool);
      expect(out.chamberCleared, isTrue);
      expect(out.lore?.hit, isTrue);
      expect(s.dropsThisSession, 1);
      expect(s.lastLoreId, '001');

      s.restore(before);
      expect(s.dropsThisSession, 0);
      expect(s.lastLoreId, isNull);
    });

    test('lore-drop sink writes grant; undo calls revoke', () {
      final events = <String>[];
      final sink = _RecordingSink(events);
      final clock = () => DateTime.utc(2026, 9, 13, 8);
      final rng = LoreDropRng(nextDouble: () => 0.0);
      final s = SortieSession(
        chamberSize: 1,
        loreRng: rng,
        loreSink: sink,
        runId: 'sortie-g3',
        clock: clock,
      );
      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      final before = s.snapshot();
      s.rate(Ease.good, lorePool: pool);
      expect(events, ['drop:001:sortie-g3:1']);
      s.restore(before);
      expect(events, ['drop:001:sortie-g3:1', 'revoke:001']);
    });

    test('wipe does not grant a consolation fragment', () {
      final rng = LoreDropRng(nextDouble: () => 0.0);
      final s = SortieSession(loreRng: rng);
      s.hp = 1;
      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      final out = s.rate(Ease.again, lorePool: pool);
      expect(out.wiped, isTrue);
      expect(out.lore, isNull);
      expect(s.dropsThisSession, 0);
      expect(s.lootRarityDropped, isTrue);
    });
  });
}

class _RecordingSink implements LoreDropSink {
  _RecordingSink(this.events);

  final List<String> events;

  @override
  void onLoreDropped(LoreDropGrant grant) {
    events.add('drop:${grant.id}:${grant.sourceRun}:${grant.streakAtDrop}');
  }

  @override
  void onLoreRevoked(String id) {
    events.add('revoke:$id');
  }
}

import 'package:reliquary_game/game.dart';
import 'package:test/test.dart';

void main() {
  group('combo', () {
    test('starts at 0; Good and Easy increment; Hard holds; Again resets', () {
      expect(comboAfter(Ease.good, 0), 1);
      expect(comboAfter(Ease.easy, 1), 2);
      expect(comboAfter(Ease.hard, 2), 2);
      expect(comboAfter(Ease.again, 2), 0);
    });
  });

  group('HP and wipe', () {
    test('v1 max HP is 10; Again and timeout each cost 1', () {
      expect(CombatConfig.v1.maxHp, 10);
      expect(hpLossForAgain(CombatConfig.v1), 1);
      expect(hpLossForTimeout(CombatConfig.v1), 1);
    });

    test('HP 0 is a wipe; HP does not go negative', () {
      expect(applyHpLoss(1, 1), 0);
      expect(isWipe(0), isTrue);
      expect(applyHpLoss(0, 1), 0);
      expect(isWipe(5), isFalse);
    });
  });

  group('SortieSession combat loop', () {
    test('Good increments combo and grants shards; Again resets combo and costs HP', () {
      final s = SortieSession();
      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      final good = s.rate(Ease.good);
      expect(good.combo, 1);
      expect(good.shardsGained, 2);
      expect(s.shards, 2);
      expect(s.hp, 10);

      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      final miss = s.rate(Ease.again);
      expect(miss.combo, 0);
      expect(miss.shardsGained, 0);
      expect(s.hp, 9);
    });

    test('wipe at HP 0 drops loot one rarity; ratings still apply', () {
      final s = SortieSession();
      for (var i = 0; i < 10; i++) {
        s.beginCard();
        s.revealAnswer(fromTimeout: false);
        s.rate(Ease.again);
      }
      expect(s.hp, 0);
      expect(s.wiped, isTrue);
      expect(s.lootRarityDropped, isTrue);
      expect(s.combo, 0);

      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      final after = s.rate(Ease.good);
      expect(after.wiped, isTrue);
      expect(after.combo, 1);
      expect(s.ratedThisRun, 11);
    });

    test('hardcore is off by default', () {
      final s = SortieSession();
      expect(s.hardcore, isFalse);
      expect(s.timeoutPolicy, TimeoutPolicy.normal);
    });

    test('default sortie is Patrol with short chambers', () {
      expect(
        SortieMode.values,
        containsAll([
          SortieMode.patrol,
          SortieMode.siege,
          SortieMode.deepVault,
        ]),
      );
      final s = SortieSession();
      expect(s.mode, SortieMode.patrol);
      expect(s.chamberSize, patrolChamberSize);
      expect(s.chamberRemaining, patrolChamberSize);
    });

    test('undo snapshot rolls back HP, combo, shards, and lore id', () {
      final s = SortieSession();
      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      s.rate(Ease.good);
      final snap = s.snapshot();
      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      s.rate(Ease.again);
      expect(s.hp, 9);
      expect(s.combo, 0);
      s.restore(snap);
      expect(s.hp, 10);
      expect(s.combo, 1);
      expect(s.shards, 2);
    });
  });
}

import 'package:reliquary_game/game.dart';
import 'package:test/test.dart';

void _rate(SortieSession s, Ease ease) {
  s.beginCard();
  s.revealAnswer(fromTimeout: false);
  s.rate(ease);
}

void main() {
  group('Patrol', () {
    test('short chambers of 10; refill on clear; Again does not tick', () {
      final s = SortieSession(mode: SortieMode.patrol);
      expect(s.chamberSize, 10);
      for (var i = 0; i < 9; i++) {
        _rate(s, Ease.good);
      }
      expect(s.chamberRemaining, 1);
      _rate(s, Ease.again);
      expect(s.chamberRemaining, 1, reason: 'Again is not a chamber tick');
      final last = () {
        s.beginCard();
        s.revealAnswer(fromTimeout: false);
        return s.rate(Ease.good);
      }();
      expect(last.chamberCleared, isTrue);
      expect(s.chamberRemaining, 10, reason: 'next short chamber');
    });
  });

  group('Siege', () {
    test('boss HP is the cached overdue estimate; never a live search', () {
      final s = SortieSession(mode: SortieMode.siege, cachedOverdue: 7);
      expect(s.bossMaxHp, 7);
      expect(s.bossHp, 7);
      expect(s.enemyHpRemaining, 7);
      expect(s.enemyHpMax, 7);
      expect(s.dueCache.overdueEstimate, 7);
      expect(s.chamberSize, patrolChamberSize);
    });

    test('Good and Easy chip the boss; Hard and Again do not', () {
      final s = SortieSession(mode: SortieMode.siege, cachedOverdue: 5);
      _rate(s, Ease.good);
      expect(s.bossHp, 4);
      expect(s.firstSiegeChip, isTrue);
      _rate(s, Ease.easy);
      expect(s.bossHp, 3);
      _rate(s, Ease.hard);
      expect(s.bossHp, 3);
      _rate(s, Ease.again);
      expect(s.bossHp, 3);
    });

    test('undo restores boss HP and firstSiegeChip', () {
      final s = SortieSession(mode: SortieMode.siege, cachedOverdue: 4);
      final before = s.snapshot();
      _rate(s, Ease.good);
      expect(s.bossHp, 3);
      expect(s.firstSiegeChip, isTrue);
      s.restore(before);
      expect(s.bossHp, 4);
      expect(s.firstSiegeChip, isFalse);
    });

    test('boss kill is a chamber-clear / chest for lore', () {
      final s = SortieSession(
        mode: SortieMode.siege,
        cachedOverdue: 1,
        loreRng: LoreDropRng(nextDouble: () => 0.0),
      );
      s.beginCard();
      s.revealAnswer(fromTimeout: false);
      final out = s.rate(
        Ease.good,
        lorePool: const [LoreCandidate(id: '001', depth: 1)],
      );
      expect(out.siegeChipped, isTrue);
      expect(out.bossHp, 0);
      expect(out.chamberCleared, isTrue);
      expect(out.lore?.hit, isTrue);
      expect(s.firstSiegeChip, isTrue);
    });
  });

  group('Deep Vault grade S–D', () {
    test('lengths are 50 / 100 / 250', () {
      expect(VaultLength.fifty.cards, 50);
      expect(VaultLength.hundred.cards, 100);
      expect(VaultLength.twoFifty.cards, 250);
      expect(
        SortieSession(
          mode: SortieMode.deepVault,
          vaultLength: VaultLength.hundred,
        ).chamberSize,
        100,
      );
    });

    test('S: complete, no wipe, ≥90% accuracy, zero timeouts', () {
      expect(
        gradeDeepVault(
          target: 50,
          rated: 50,
          goodPlusEasy: 45,
          timeoutCount: 0,
          wiped: false,
        ),
        VaultGrade.s,
      );
    });

    test('A: complete, no wipe, ≥80% (or 90% with a timeout)', () {
      expect(
        gradeDeepVault(
          target: 50,
          rated: 50,
          goodPlusEasy: 40,
          timeoutCount: 0,
          wiped: false,
        ),
        VaultGrade.a,
      );
      expect(
        gradeDeepVault(
          target: 50,
          rated: 50,
          goodPlusEasy: 45,
          timeoutCount: 1,
          wiped: false,
        ),
        VaultGrade.a,
      );
    });

    test('B / C / D accuracy bands and incomplete / wipe', () {
      expect(
        gradeDeepVault(
          target: 50,
          rated: 50,
          goodPlusEasy: 33,
          timeoutCount: 0,
          wiped: false,
        ),
        VaultGrade.b,
      );
      expect(
        gradeDeepVault(
          target: 50,
          rated: 50,
          goodPlusEasy: 25,
          timeoutCount: 0,
          wiped: false,
        ),
        VaultGrade.c,
      );
      expect(
        gradeDeepVault(
          target: 50,
          rated: 50,
          goodPlusEasy: 20,
          timeoutCount: 0,
          wiped: false,
        ),
        VaultGrade.d,
      );
      expect(
        gradeDeepVault(
          target: 50,
          rated: 10,
          goodPlusEasy: 10,
          timeoutCount: 0,
          wiped: true,
        ),
        VaultGrade.d,
      );
      expect(
        gradeDeepVault(
          target: 50,
          rated: 30,
          goodPlusEasy: 20,
          timeoutCount: 0,
          wiped: true,
        ),
        VaultGrade.c,
      );
    });

    test('session assigns grade at target; A/S sets firstDeepVaultAOrS', () {
      final s = SortieSession(
        mode: SortieMode.deepVault,
        vaultLength: VaultLength.fifty,
        chamberSize: 3,
      );
      // Override remaining to a tiny gauntlet so the test is short; grade
      // still uses vaultLength.cards (50). Finalize after 3 cards.
      for (var i = 0; i < 3; i++) {
        _rate(s, Ease.good);
      }
      expect(s.chamberRemaining, 0);
      expect(s.ratedThisRun, 3);
      final grade = s.finalizeVaultIfNeeded();
      expect(grade, VaultGrade.d, reason: '3/50 is incomplete');
      expect(s.firstDeepVaultAOrS, isFalse);
    });

    test('Again counts toward the fixed card count', () {
      final s = SortieSession(
        mode: SortieMode.deepVault,
        vaultLength: VaultLength.fifty,
        chamberSize: 2,
      );
      _rate(s, Ease.again);
      expect(s.chamberRemaining, 1);
      _rate(s, Ease.good);
      expect(s.chamberRemaining, 0);
      expect(s.ratedThisRun, 2);
    });

    test('complete tiny vault with A/S unlock when target matches size', () {
      final s = SortieSession(
        mode: SortieMode.deepVault,
        vaultLength: VaultLength.fifty,
        chamberSize: 50,
      );
      for (var i = 0; i < 50; i++) {
        _rate(s, Ease.good);
      }
      expect(s.vaultGrade, VaultGrade.s);
      expect(s.firstDeepVaultAOrS, isTrue);
      expect(s.vaultComplete, isTrue);
    });
  });

  group('DueCache', () {
    test(
      'refresh every 20 ratings from a stub, never implying a live scan',
      () {
        var cache = const DueCache().onSessionStart(overdue: 40, due: 20);
        expect(cache.overdueEstimate, 40);
        expect(cache.needsRefresh, isFalse);
        for (var i = 0; i < 19; i++) {
          cache = cache.onRated();
        }
        expect(cache.needsRefresh, isFalse);
        cache = cache.onRated();
        expect(cache.needsRefresh, isTrue);
        cache = cache.refreshFromStub(overdue: 40, due: cache.dueRemaining);
        expect(cache.overdueEstimate, 40);
        expect(cache.needsRefresh, isFalse);
      },
    );

    test('SortieSession refreshes the stub counter at N=20', () {
      final s = SortieSession(cachedOverdue: 12);
      for (var i = 0; i < 20; i++) {
        _rate(s, Ease.good);
      }
      expect(s.dueCache.ratingsSinceRefresh, 0);
      expect(s.dueCache.overdueEstimate, 12);
    });
  });

  group('sortieModeBlurb', () {
    test('one-line Face Lows copy', () {
      expect(sortieModeBlurb(SortieMode.patrol), 'Due queue. Chambers of 10.');
      expect(
        sortieModeBlurb(SortieMode.siege),
        'Boss HP = cached overdue. Good/Easy chip.',
      );
      expect(
        sortieModeBlurb(SortieMode.deepVault),
        'Fixed 50 / 100 / 250. Grade S–D.',
      );
    });
  });

  group('SortieLaunch', () {
    test('patrol/siege chamber 10; deep vault uses selected length', () {
      expect(const SortieLaunch().mode, SortieMode.patrol);
      expect(const SortieLaunch().hardcore, isFalse);
      expect(const SortieLaunch().chamberSize, 10);
      expect(
        const SortieLaunch(mode: SortieMode.siege, cachedOverdue: 9).bossMaxHp,
        9,
      );
      expect(
        const SortieLaunch(
          mode: SortieMode.deepVault,
          vaultLength: VaultLength.twoFifty,
        ).chamberSize,
        250,
      );
    });
  });
}

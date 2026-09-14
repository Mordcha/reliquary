import 'dart:math' as math;

import 'ease.dart';

/// Locked lore-drop table from `RELIQUARY_LORE_BATCH_01.md` / `data/lore/batch_01.json`.
///
/// Slice 1 implements the **RNG hooks** (probability, caps, pity, depth unlock,
/// undo revoke). Presentation (toast / Archive) is later.
class LoreDropTable {
  const LoreDropTable();

  static const double baseP = 0.035;
  static const double pityAdd = 0.02;
  static const double pCeiling = 0.25;
  static const int sessionCapDefault = 1;
  static const int sessionCapAtCombo30 = 2;

  /// Peak combo 50+ does not raise the cap; it raises quality weight.
  static const int qualityWeightCombo = 50;
  static const double qualityWeightAt50 = 1.5;
  static const double qualityWeightDefault = 1.0;

  static const int depth2SuccessfulRatings = 200;
  static const int depth3SuccessfulRatings = 1000;

  /// Session drop cap. Combo 30 unlocks 2; combo 50 stays 2.
  int sessionCap(int peakComboThisSession) {
    if (peakComboThisSession >= 30) return sessionCapAtCombo30;
    return sessionCapDefault;
  }

  /// Quality weight hook (rarity). Cap stays 2 at combo 50; quality rises.
  double qualityWeight(int peakComboThisSession) {
    if (peakComboThisSession >= qualityWeightCombo) {
      return qualityWeightAt50;
    }
    return qualityWeightDefault;
  }

  /// Streak modifier from **peak combo in the current chamber**.
  double comboMultiplier(int peakComboInChamber) {
    if (peakComboInChamber >= 50) return 5.0;
    if (peakComboInChamber >= 30) return 3.5;
    if (peakComboInChamber >= 20) return 2.5;
    if (peakComboInChamber >= 10) return 1.75;
    return 1.0;
  }

  /// Worked example lock: combo 22, first roll → 0.035 × 2.5 = 0.0875.
  double rollProbability({
    required int peakComboInChamber,
    required int pityMisses,
  }) {
    final raw =
        baseP * comboMultiplier(peakComboInChamber) + pityAdd * pityMisses;
    return math.min(pCeiling, raw);
  }

  /// Highest unlocked depth (1–3).
  int unlockedDepth({
    required int lifetimeSuccessfulRatings,
    required bool firstSiegeChip,
    required bool firstDeepVaultAOrS,
    required bool firstSortieStarted,
  }) {
    var depth = firstSortieStarted ? 1 : 0;
    if (lifetimeSuccessfulRatings >= depth2SuccessfulRatings ||
        firstSiegeChip) {
      depth = math.max(depth, 2);
    }
    if (lifetimeSuccessfulRatings >= depth3SuccessfulRatings ||
        firstDeepVaultAOrS) {
      depth = math.max(depth, 3);
    }
    return depth;
  }

  /// A roll is allowed only after a chamber-clear / chest, never Again /
  /// mid-question / pause, never as wipe consolation, and under session cap.
  bool mayRoll({
    required bool chamberClearedOrChest,
    required Ease? lastEase,
    required bool midQuestion,
    required bool paused,
    required bool wipedThisTick,
    required int dropsThisSession,
    required int peakComboThisSession,
  }) {
    if (!chamberClearedOrChest) return false;
    if (midQuestion) return false;
    if (paused) return false;
    if (wipedThisTick) return false;
    if (lastEase == Ease.again) return false;
    if (dropsThisSession >= sessionCap(peakComboThisSession)) return false;
    return true;
  }
}

class LoreCandidate {
  const LoreCandidate({required this.id, required this.depth});

  final String id;
  final int depth;
}

class LoreDropResult {
  const LoreDropResult({
    required this.hit,
    required this.p,
    this.id,
    this.qualityWeight = 1.0,
  });

  final bool hit;
  final double p;
  final String? id;
  final double qualityWeight;
}

/// Grant written to the sidecar `discovered_lore` table.
class LoreDropGrant {
  const LoreDropGrant({
    required this.id,
    required this.ts,
    required this.sourceRun,
    required this.streakAtDrop,
  });

  final String id;
  final DateTime ts;
  final String sourceRun;
  final int streakAtDrop;
}

/// Persistence hook. Sidecar implements this; tests use a recorder.
/// Undo of the granting rating must [onLoreRevoked].
abstract interface class LoreDropSink {
  void onLoreDropped(LoreDropGrant grant);
  void onLoreRevoked(String id);
}

/// Inject [nextDouble] (0 inclusive, 1 exclusive) for tests.
class LoreDropRng {
  LoreDropRng({
    required double Function() nextDouble,
    this.table = const LoreDropTable(),
  }) : _nextDouble = nextDouble;

  final double Function() _nextDouble;
  final LoreDropTable table;

  /// Uniform draw from undiscovered ids with depth <= [maxDepth].
  List<LoreCandidate> eligiblePool({
    required List<LoreCandidate> undiscovered,
    required int maxDepth,
  }) {
    return [
      for (final c in undiscovered)
        if (c.depth <= maxDepth) c,
    ];
  }

  LoreDropResult roll({
    required bool eligible,
    required int peakComboInChamber,
    required int pityMisses,
    required int peakComboThisSession,
    required List<LoreCandidate> pool,
    required int pickIndex,
  }) {
    if (!eligible) {
      return LoreDropResult(hit: false, p: 0);
    }
    final p = table.rollProbability(
      peakComboInChamber: peakComboInChamber,
      pityMisses: pityMisses,
    );
    final qw = table.qualityWeight(peakComboThisSession);
    if (pool.isEmpty) {
      return LoreDropResult(hit: false, p: p, qualityWeight: qw);
    }
    final sample = _nextDouble();
    if (sample >= p) {
      return LoreDropResult(hit: false, p: p, qualityWeight: qw);
    }
    final idx = pickIndex < 0 ? 0 : pickIndex % pool.length;
    return LoreDropResult(hit: true, p: p, id: pool[idx].id, qualityWeight: qw);
  }
}

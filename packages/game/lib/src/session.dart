import 'combat.dart';
import 'ease.dart';
import 'lore_drop.dart';
import 'modes.dart';
import 'shards.dart';
import 'timer.dart';

/// Snapshot of combat + lore for Anki undo (`guiUndo` must roll this back).
class CombatSnapshot {
  const CombatSnapshot({
    required this.hp,
    required this.combo,
    required this.peakCombo,
    required this.chamberPeakCombo,
    required this.ratedThisRun,
    required this.goodPlusEasy,
    required this.shards,
    required this.wiped,
    required this.lootRarityDropped,
    required this.pendingHardcoreAutoAgain,
    required this.phase,
    required this.chamberRemaining,
    required this.dropsThisSession,
    required this.pityMisses,
    required this.lastLoreId,
    required this.hardcore,
    required this.mode,
    required this.lifetimeSuccessfulRatings,
    required this.timeoutCount,
    required this.bossHp,
    required this.bossMaxHp,
    required this.firstSiegeChip,
    required this.firstDeepVaultAOrS,
    required this.vaultGrade,
    required this.dueRatingsSinceRefresh,
  });

  final int hp;
  final int combo;
  final int peakCombo;
  final int chamberPeakCombo;
  final int ratedThisRun;
  final int goodPlusEasy;
  final int shards;
  final bool wiped;
  final bool lootRarityDropped;
  final bool pendingHardcoreAutoAgain;
  final CardPhase phase;
  final int chamberRemaining;
  final int dropsThisSession;
  final int pityMisses;
  final String? lastLoreId;
  final bool hardcore;
  final SortieMode mode;
  final int lifetimeSuccessfulRatings;
  final int timeoutCount;
  final int bossHp;
  final int bossMaxHp;
  final bool firstSiegeChip;
  final bool firstDeepVaultAOrS;
  final VaultGrade? vaultGrade;
  final int dueRatingsSinceRefresh;
}

class RateOutcome {
  const RateOutcome({
    required this.ease,
    required this.combo,
    required this.shardsGained,
    required this.hp,
    required this.wiped,
    required this.chamberCleared,
    required this.lore,
    this.siegeChipped = false,
    this.bossHp = 0,
    this.vaultComplete = false,
    this.vaultGrade,
  });

  final Ease ease;
  final int combo;
  final int shardsGained;
  final int hp;
  final bool wiped;
  final bool chamberCleared;
  final LoreDropResult? lore;
  final bool siegeChipped;
  final int bossHp;
  final bool vaultComplete;
  final VaultGrade? vaultGrade;
}

class TimeoutOutcome {
  const TimeoutOutcome({
    required this.hp,
    required this.wiped,
    required this.answerShown,
    required this.hardcoreAutoAgain,
  });

  final int hp;
  final bool wiped;
  final bool answerShown;

  /// True only after the answer is shown (G5). Caller then auto-rates Again.
  final bool hardcoreAutoAgain;
}

int _siegeBossMax(SortieMode mode, int cachedOverdue) {
  if (mode != SortieMode.siege) return 0;
  return cachedOverdue < 0 ? 0 : cachedOverdue;
}

int _chamberSizeFor({
  required SortieMode mode,
  required VaultLength vaultLength,
  int? chamberSize,
}) {
  if (chamberSize != null) return chamberSize;
  if (mode == SortieMode.deepVault) return vaultLength.cards;
  return patrolChamberSize;
}

/// Headless sortie. Anki reviews may continue after a wipe.
class SortieSession {
  SortieSession({
    this.config = CombatConfig.v1,
    this.mode = SortieMode.patrol,
    bool hardcore = false,
    int? chamberSize,
    this.vaultLength = VaultLength.fifty,
    int cachedOverdue = 0,
    LoreDropRng? loreRng,
    this.loreSink,
    String? runId,
    DateTime Function()? clock,
  }) : hp = config.maxHp,
       hardcore = hardcore,
       chamberSize = _chamberSizeFor(
         mode: mode,
         vaultLength: vaultLength,
         chamberSize: chamberSize,
       ),
       cachedOverdue = cachedOverdue < 0 ? 0 : cachedOverdue,
       bossMaxHp = _siegeBossMax(mode, cachedOverdue),
       bossHp = _siegeBossMax(mode, cachedOverdue),
       dueCache = DueCache(
         overdueEstimate: cachedOverdue < 0 ? 0 : cachedOverdue,
       ),
       _loreRng =
           loreRng ??
           LoreDropRng(nextDouble: () => 1.0) /* default: never hit */,
       runId = runId ?? 'run',
       _clock = clock ?? DateTime.now {
    timer = ReviewTimer(
      questionLimit: Duration(seconds: config.questionSeconds),
      answerLimit: Duration(seconds: config.answerSeconds),
    );
    chamberRemaining = this.chamberSize;
  }

  final CombatConfig config;
  final SortieMode mode;
  final int chamberSize;
  final VaultLength vaultLength;
  final int cachedOverdue;
  final LoreDropRng _loreRng;
  final LoreDropSink? loreSink;
  final String runId;
  final DateTime Function() _clock;
  final LoreDropTable loreTable = const LoreDropTable();

  late final ReviewTimer timer;

  int hp;
  int combo = 0;
  int peakCombo = 0;
  int chamberPeakCombo = 0;
  int ratedThisRun = 0;
  int goodPlusEasy = 0;
  int shards = 0;
  late int chamberRemaining;
  int dropsThisSession = 0;
  int pityMisses = 0;
  int lifetimeSuccessfulRatings = 0;
  int timeoutCount = 0;
  int bossMaxHp;
  int bossHp;
  DueCache dueCache;

  bool hardcore;
  bool wiped = false;
  bool lootRarityDropped = false;
  bool pendingHardcoreAutoAgain = false;
  bool firstSortieStarted = false;
  bool firstSiegeChip = false;
  bool firstDeepVaultAOrS = false;
  VaultGrade? vaultGrade;

  String? lastLoreId;
  Ease? lastEase;

  bool get isHardcore => hardcore;

  TimeoutPolicy get timeoutPolicy =>
      hardcore ? TimeoutPolicy.hardcore : TimeoutPolicy.normal;

  /// Enemy-bar remaining: raid-slice chamber, or Siege boss HP.
  int get enemyHpRemaining =>
      mode == SortieMode.siege ? bossHp : chamberRemaining;

  /// Enemy-bar max: raid-slice size, or cached overdue (Siege).
  int get enemyHpMax => mode == SortieMode.siege ? bossMaxHp : chamberSize;

  bool get vaultComplete => mode == SortieMode.deepVault && vaultGrade != null;

  CombatSnapshot snapshot() => CombatSnapshot(
    hp: hp,
    combo: combo,
    peakCombo: peakCombo,
    chamberPeakCombo: chamberPeakCombo,
    ratedThisRun: ratedThisRun,
    goodPlusEasy: goodPlusEasy,
    shards: shards,
    wiped: wiped,
    lootRarityDropped: lootRarityDropped,
    pendingHardcoreAutoAgain: pendingHardcoreAutoAgain,
    phase: timer.phase,
    chamberRemaining: chamberRemaining,
    dropsThisSession: dropsThisSession,
    pityMisses: pityMisses,
    lastLoreId: lastLoreId,
    hardcore: hardcore,
    mode: mode,
    lifetimeSuccessfulRatings: lifetimeSuccessfulRatings,
    timeoutCount: timeoutCount,
    bossHp: bossHp,
    bossMaxHp: bossMaxHp,
    firstSiegeChip: firstSiegeChip,
    firstDeepVaultAOrS: firstDeepVaultAOrS,
    vaultGrade: vaultGrade,
    dueRatingsSinceRefresh: dueCache.ratingsSinceRefresh,
  );

  void restore(CombatSnapshot snap) {
    final revokedId = lastLoreId;
    hp = snap.hp;
    combo = snap.combo;
    peakCombo = snap.peakCombo;
    chamberPeakCombo = snap.chamberPeakCombo;
    ratedThisRun = snap.ratedThisRun;
    goodPlusEasy = snap.goodPlusEasy;
    shards = snap.shards;
    wiped = snap.wiped;
    lootRarityDropped = snap.lootRarityDropped;
    pendingHardcoreAutoAgain = snap.pendingHardcoreAutoAgain;
    chamberRemaining = snap.chamberRemaining;
    dropsThisSession = snap.dropsThisSession;
    pityMisses = snap.pityMisses;
    lastLoreId = snap.lastLoreId;
    hardcore = snap.hardcore;
    lifetimeSuccessfulRatings = snap.lifetimeSuccessfulRatings;
    timeoutCount = snap.timeoutCount;
    bossHp = snap.bossHp;
    bossMaxHp = snap.bossMaxHp;
    firstSiegeChip = snap.firstSiegeChip;
    firstDeepVaultAOrS = snap.firstDeepVaultAOrS;
    vaultGrade = snap.vaultGrade;
    dueCache = DueCache(
      overdueEstimate: dueCache.overdueEstimate,
      dueRemaining: dueCache.dueRemaining,
      ratingsSinceRefresh: snap.dueRatingsSinceRefresh,
    );
    timer.phase = snap.phase;
    // Undo of the granting rating revokes the sidecar row.
    if (revokedId != null && revokedId != lastLoreId) {
      loreSink?.onLoreRevoked(revokedId);
    }
  }

  void beginCard() {
    firstSortieStarted = true;
    pendingHardcoreAutoAgain = false;
    lastEase = null;
    timer.showQuestion();
  }

  void revealAnswer({required bool fromTimeout}) {
    timer.showAnswer(fromTimeout: fromTimeout);
  }

  /// Question or answer timeout. Hardcore auto-Again is a **flag** after
  /// the answer is shown — this method never rates the card itself.
  TimeoutOutcome onTimeout() {
    if (timer.phase == CardPhase.question) {
      _applyTimeoutHit();
      revealAnswer(fromTimeout: true);
      if (hardcore) {
        pendingHardcoreAutoAgain = true;
      }
      return TimeoutOutcome(
        hp: hp,
        wiped: wiped,
        answerShown: true,
        hardcoreAutoAgain: pendingHardcoreAutoAgain,
      );
    }
    if (timer.phase == CardPhase.answer) {
      _applyTimeoutHit();
      if (hardcore) {
        pendingHardcoreAutoAgain = true;
      }
      return TimeoutOutcome(
        hp: hp,
        wiped: wiped,
        answerShown: true,
        hardcoreAutoAgain: pendingHardcoreAutoAgain,
      );
    }
    return TimeoutOutcome(
      hp: hp,
      wiped: wiped,
      answerShown: timer.phase == CardPhase.answer,
      hardcoreAutoAgain: false,
    );
  }

  void _applyTimeoutHit() {
    timeoutCount += 1;
    hp = applyHpLoss(hp, hpLossForTimeout(config));
    _checkWipe();
  }

  void _checkWipe() {
    if (!isWipe(hp)) return;
    if (!wiped) {
      wiped = true;
      lootRarityDropped = true; // loot drops one rarity; no lore consolation
    }
  }

  /// Apply an Anki rating to combat. Safe after wipe (reviews continue).
  RateOutcome rate(Ease ease, {List<LoreCandidate> lorePool = const []}) {
    lastEase = ease;
    pendingHardcoreAutoAgain = false;

    if (ease == Ease.again) {
      hp = applyHpLoss(hp, hpLossForAgain(config));
      _checkWipe();
    }

    combo = comboAfter(ease, combo);
    if (combo > peakCombo) peakCombo = combo;
    if (combo > chamberPeakCombo) chamberPeakCombo = combo;

    ratedThisRun += 1;
    if (ease.isSuccess) {
      goodPlusEasy += 1;
      lifetimeSuccessfulRatings += 1;
    }

    final gained = shardPayoutFloored(
      ease: ease,
      combo: combo,
      goodPlusEasy: goodPlusEasy,
      ratedThisRun: ratedThisRun,
    );
    shards += gained;

    var chamberCleared = false;
    var siegeChipped = false;
    var vaultJustComplete = false;

    if (mode == SortieMode.deepVault) {
      if (chamberRemaining > 0) {
        chamberRemaining -= 1;
      }
      if (ratedThisRun >= vaultLength.cards && vaultGrade == null) {
        chamberCleared = true;
        vaultJustComplete = true;
      }
    } else if (ease != Ease.again && chamberRemaining > 0) {
      chamberRemaining -= 1;
      if (chamberRemaining == 0) {
        chamberCleared = true;
      }
    }

    if (mode == SortieMode.siege) {
      final chip = siegeChipFor(ease);
      if (chip > 0 && bossHp > 0) {
        firstSiegeChip = true;
        bossHp = applyHpLoss(bossHp, chip);
        siegeChipped = true;
        if (bossHp == 0) {
          chamberCleared = true;
        }
      }
    }

    timer.markRated();
    dueCache = dueCache.onRated();
    if (dueCache.needsRefresh) {
      // Refresh from the same cached stub — never a live collection scan.
      dueCache = dueCache.refreshFromStub(
        overdue: dueCache.overdueEstimate,
        due: dueCache.dueRemaining,
      );
    }

    if (vaultJustComplete ||
        (mode == SortieMode.deepVault &&
            vaultGrade == null &&
            ratedThisRun >= vaultLength.cards)) {
      _assignVaultGrade();
      vaultJustComplete = true;
    }

    final lore = _maybeRollLore(
      chamberCleared: chamberCleared,
      ease: ease,
      pool: lorePool,
    );

    if (chamberCleared &&
        (mode == SortieMode.patrol || mode == SortieMode.siege) &&
        chamberRemaining == 0) {
      chamberRemaining = chamberSize;
      if (lore == null || !lore.hit) {
        chamberPeakCombo = 0;
      }
    }

    return RateOutcome(
      ease: ease,
      combo: combo,
      shardsGained: gained,
      hp: hp,
      wiped: wiped,
      chamberCleared: chamberCleared,
      lore: lore,
      siegeChipped: siegeChipped,
      bossHp: bossHp,
      vaultComplete: vaultJustComplete,
      vaultGrade: vaultGrade,
    );
  }

  /// Grade an unfinished Deep Vault (queue empty before the target).
  VaultGrade? finalizeVaultIfNeeded() {
    if (mode != SortieMode.deepVault) return vaultGrade;
    if (vaultGrade != null) return vaultGrade;
    _assignVaultGrade();
    return vaultGrade;
  }

  void _assignVaultGrade() {
    vaultGrade = gradeDeepVault(
      target: vaultLength.cards,
      rated: ratedThisRun,
      goodPlusEasy: goodPlusEasy,
      timeoutCount: timeoutCount,
      wiped: wiped,
    );
    if (vaultGrade == VaultGrade.s || vaultGrade == VaultGrade.a) {
      firstDeepVaultAOrS = true;
    }
  }

  LoreDropResult? _maybeRollLore({
    required bool chamberCleared,
    required Ease ease,
    required List<LoreCandidate> pool,
  }) {
    final eligible = loreTable.mayRoll(
      chamberClearedOrChest: chamberCleared,
      lastEase: ease,
      midQuestion: timer.phase == CardPhase.question,
      paused: timer.paused,
      wipedThisTick: false, // wipe consolation is a separate path; never here
      dropsThisSession: dropsThisSession,
      peakComboThisSession: peakCombo,
    );
    // Explicit: a wipe does not grant a consolation fragment.
    if (wiped && !chamberCleared) {
      return null;
    }
    final depth = loreTable.unlockedDepth(
      lifetimeSuccessfulRatings: lifetimeSuccessfulRatings,
      firstSiegeChip: firstSiegeChip,
      firstDeepVaultAOrS: firstDeepVaultAOrS,
      firstSortieStarted: firstSortieStarted,
    );
    final eligiblePool = _loreRng.eligiblePool(
      undiscovered: pool,
      maxDepth: depth,
    );
    final result = _loreRng.roll(
      eligible: eligible,
      peakComboInChamber: chamberPeakCombo,
      pityMisses: pityMisses,
      peakComboThisSession: peakCombo,
      pool: eligiblePool,
      pickIndex: 0,
    );
    if (!eligible) return result.hit ? result : null;
    if (result.hit) {
      final id = result.id;
      final streak = chamberPeakCombo;
      dropsThisSession += 1;
      pityMisses = 0;
      lastLoreId = id;
      chamberPeakCombo = 0;
      if (id != null) {
        loreSink?.onLoreDropped(
          LoreDropGrant(
            id: id,
            ts: _clock(),
            sourceRun: runId,
            streakAtDrop: streak,
          ),
        );
      }
      return result;
    }
    pityMisses += 1;
    return result;
  }
}

import 'ease.dart';

/// Sortie modes. Patrol is the default due-queue path.
enum SortieMode { patrol, siege, deepVault }

/// Timeout policy. Hardcore is off by default (G5).
enum TimeoutPolicy {
  /// Timeout: HP loss, answer shown, user still picks Again/Hard/Good/Easy.
  normal,

  /// Timeout: HP loss, answer shown, then auto-Again via Anki API.
  /// Auto-Again must not fire until the answer is shown.
  hardcore,
}

/// Deep Vault run grade.
enum VaultGrade {
  s,
  a,
  b,
  c,
  d;

  String get letter => name.toUpperCase();
}

/// Deep Vault fixed card counts.
enum VaultLength {
  fifty(50),
  hundred(100),
  twoFifty(250);

  const VaultLength(this.cards);
  final int cards;

  static VaultLength fromCards(int cards) {
    switch (cards) {
      case 100:
        return VaultLength.hundred;
      case 250:
        return VaultLength.twoFifty;
      default:
        return VaultLength.fifty;
    }
  }
}

/// Patrol / Siege raid-slice length. Short chambers.
const int patrolChamberSize = 10;

/// Ratings between cached due/overdue refreshes. Never a live collection scan.
const int dueCacheRefreshEvery = 20;

/// Good/Easy each chip the Siege world-boss by this amount.
const int siegeChipAmount = 1;

SortieMode parseSortieMode(String name) {
  for (final mode in SortieMode.values) {
    if (mode.name == name) return mode;
  }
  return SortieMode.patrol;
}

String sortieModeTitle(SortieMode mode) {
  switch (mode) {
    case SortieMode.patrol:
      return 'Patrol';
    case SortieMode.siege:
      return 'Siege';
    case SortieMode.deepVault:
      return 'Deep Vault';
  }
}

String sortieModeBlurb(SortieMode mode) {
  switch (mode) {
    case SortieMode.patrol:
      return 'Due queue. Chambers of 10.';
    case SortieMode.siege:
      return 'Boss HP = cached overdue. Good/Easy chip.';
    case SortieMode.deepVault:
      return 'Fixed 50 / 100 / 250. Grade S–D.';
  }
}

/// How much this rating chips the Siege boss. Hard/Again chip 0.
int siegeChipFor(Ease ease) {
  if (ease == Ease.good || ease == Ease.easy) return siegeChipAmount;
  return 0;
}

/// Map / review launch payload. [cachedOverdue] is a stub estimate —
/// never a live `cardsInfo` / `findNotes` scan.
class SortieLaunch {
  const SortieLaunch({
    this.mode = SortieMode.patrol,
    this.vaultLength = VaultLength.fifty,
    this.hardcore = false,
    this.cachedOverdue = 0,
  });

  final SortieMode mode;
  final VaultLength vaultLength;
  final bool hardcore;

  /// Frozen overdue estimate used as Siege boss max HP.
  final int cachedOverdue;

  int get chamberSize {
    switch (mode) {
      case SortieMode.patrol:
      case SortieMode.siege:
        return patrolChamberSize;
      case SortieMode.deepVault:
        return vaultLength.cards;
    }
  }

  int get bossMaxHp {
    if (mode != SortieMode.siege) return 0;
    return cachedOverdue < 0 ? 0 : cachedOverdue;
  }
}

/// Cached due / overdue counts. Siege HP reads [overdueEstimate].
///
/// Refresh is from a caller-supplied stub (FakeAnki or a previous cache),
/// never a live collection scan.
class DueCache {
  const DueCache({
    this.overdueEstimate = 0,
    this.dueRemaining = 0,
    this.ratingsSinceRefresh = 0,
  });

  final int overdueEstimate;
  final int dueRemaining;
  final int ratingsSinceRefresh;

  static const refreshEvery = dueCacheRefreshEvery;

  bool get needsRefresh => ratingsSinceRefresh >= refreshEvery;

  DueCache onSessionStart({required int overdue, required int due}) {
    return DueCache(overdueEstimate: overdue, dueRemaining: due);
  }

  DueCache onRated() {
    return DueCache(
      overdueEstimate: overdueEstimate,
      dueRemaining: dueRemaining > 0 ? dueRemaining - 1 : 0,
      ratingsSinceRefresh: ratingsSinceRefresh + 1,
    );
  }

  /// Replace from a cached stub only — never `cardsInfo` / `findNotes`.
  DueCache refreshFromStub({required int overdue, required int due}) {
    return DueCache(overdueEstimate: overdue, dueRemaining: due);
  }
}

/// Locked Deep Vault grade.
///
/// Timed gauntlet: per-card timers already apply; [timeoutCount] is the
/// miss clock. Accuracy = (Good+Easy) / rated this run.
///
/// - S: completed, not wiped, accuracy ≥ 0.90, zero timeouts
/// - A: completed, not wiped, accuracy ≥ 0.80
/// - B: completed, not wiped, accuracy ≥ 0.65
/// - C: completed, not wiped, accuracy ≥ 0.50 — or wiped/incomplete at ≥ 50%
/// - D: otherwise
VaultGrade gradeDeepVault({
  required int target,
  required int rated,
  required int goodPlusEasy,
  required int timeoutCount,
  required bool wiped,
}) {
  final completed = target > 0 && rated >= target;
  if (wiped || !completed) {
    if (target <= 0 || rated * 2 < target) return VaultGrade.d;
    return VaultGrade.c;
  }
  final accuracy = goodPlusEasy / rated;
  if (accuracy >= 0.90 && timeoutCount == 0) return VaultGrade.s;
  if (accuracy >= 0.80) return VaultGrade.a;
  if (accuracy >= 0.65) return VaultGrade.b;
  if (accuracy >= 0.50) return VaultGrade.c;
  return VaultGrade.d;
}

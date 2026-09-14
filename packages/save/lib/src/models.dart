/// Merge rule (brief §4): last completed sortie wins; never block AnkiWeb.
enum SaveMergeRule { lastCompletedSortieWins }

/// Row in `discovered_lore` (id, ts, source_run, streak_at_drop).
class DiscoveredLoreRow {
  const DiscoveredLoreRow({
    required this.id,
    required this.ts,
    required this.sourceRun,
    required this.streakAtDrop,
  });

  final String id;
  final DateTime ts;
  final String sourceRun;
  final int streakAtDrop;

  int get tsMillis => ts.toUtc().millisecondsSinceEpoch;

  @override
  bool operator ==(Object other) =>
      other is DiscoveredLoreRow &&
      other.id == id &&
      other.tsMillis == tsMillis &&
      other.sourceRun == sourceRun &&
      other.streakAtDrop == streakAtDrop;

  @override
  int get hashCode => Object.hash(id, tsMillis, sourceRun, streakAtDrop);

  @override
  String toString() =>
      'DiscoveredLoreRow($id, $sourceRun, streak=$streakAtDrop, ts=$tsMillis)';
}

/// Combat + wallet fields persisted across restart (G3).
class SessionRecord {
  const SessionRecord({
    required this.walletShards,
    required this.hp,
    required this.maxHp,
    required this.combo,
    required this.peakCombo,
    required this.chamberPeakCombo,
    required this.ratedThisRun,
    required this.goodPlusEasy,
    required this.runShards,
    required this.wiped,
    required this.lootRarityDropped,
    required this.dropsThisSession,
    required this.pityMisses,
    required this.lifetimeSuccessfulRatings,
    required this.runId,
    required this.lastLoreId,
    required this.hardcore,
    required this.mode,
    required this.chamberRemaining,
    required this.chamberSize,
  });

  final int walletShards;
  final int hp;
  final int maxHp;
  final int combo;
  final int peakCombo;
  final int chamberPeakCombo;
  final int ratedThisRun;
  final int goodPlusEasy;
  final int runShards;
  final bool wiped;
  final bool lootRarityDropped;
  final int dropsThisSession;
  final int pityMisses;
  final int lifetimeSuccessfulRatings;
  final String runId;
  final String? lastLoreId;
  final bool hardcore;
  final String mode;
  final int chamberRemaining;
  final int chamberSize;

  static const fresh = SessionRecord(
    walletShards: 0,
    hp: 10,
    maxHp: 10,
    combo: 0,
    peakCombo: 0,
    chamberPeakCombo: 0,
    ratedThisRun: 0,
    goodPlusEasy: 0,
    runShards: 0,
    wiped: false,
    lootRarityDropped: false,
    dropsThisSession: 0,
    pityMisses: 0,
    lifetimeSuccessfulRatings: 0,
    runId: '',
    lastLoreId: null,
    hardcore: false,
    mode: 'patrol',
    chamberRemaining: 10,
    chamberSize: 10,
  );

  SessionRecord copyWith({
    int? walletShards,
    int? hp,
    int? maxHp,
    int? combo,
    int? peakCombo,
    int? chamberPeakCombo,
    int? ratedThisRun,
    int? goodPlusEasy,
    int? runShards,
    bool? wiped,
    bool? lootRarityDropped,
    int? dropsThisSession,
    int? pityMisses,
    int? lifetimeSuccessfulRatings,
    String? runId,
    String? lastLoreId,
    bool clearLastLoreId = false,
    bool? hardcore,
    String? mode,
    int? chamberRemaining,
    int? chamberSize,
  }) {
    return SessionRecord(
      walletShards: walletShards ?? this.walletShards,
      hp: hp ?? this.hp,
      maxHp: maxHp ?? this.maxHp,
      combo: combo ?? this.combo,
      peakCombo: peakCombo ?? this.peakCombo,
      chamberPeakCombo: chamberPeakCombo ?? this.chamberPeakCombo,
      ratedThisRun: ratedThisRun ?? this.ratedThisRun,
      goodPlusEasy: goodPlusEasy ?? this.goodPlusEasy,
      runShards: runShards ?? this.runShards,
      wiped: wiped ?? this.wiped,
      lootRarityDropped: lootRarityDropped ?? this.lootRarityDropped,
      dropsThisSession: dropsThisSession ?? this.dropsThisSession,
      pityMisses: pityMisses ?? this.pityMisses,
      lifetimeSuccessfulRatings:
          lifetimeSuccessfulRatings ?? this.lifetimeSuccessfulRatings,
      runId: runId ?? this.runId,
      lastLoreId: clearLastLoreId
          ? lastLoreId
          : (lastLoreId ?? this.lastLoreId),
      hardcore: hardcore ?? this.hardcore,
      mode: mode ?? this.mode,
      chamberRemaining: chamberRemaining ?? this.chamberRemaining,
      chamberSize: chamberSize ?? this.chamberSize,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SessionRecord &&
      other.walletShards == walletShards &&
      other.hp == hp &&
      other.maxHp == maxHp &&
      other.combo == combo &&
      other.peakCombo == peakCombo &&
      other.chamberPeakCombo == chamberPeakCombo &&
      other.ratedThisRun == ratedThisRun &&
      other.goodPlusEasy == goodPlusEasy &&
      other.runShards == runShards &&
      other.wiped == wiped &&
      other.lootRarityDropped == lootRarityDropped &&
      other.dropsThisSession == dropsThisSession &&
      other.pityMisses == pityMisses &&
      other.lifetimeSuccessfulRatings == lifetimeSuccessfulRatings &&
      other.runId == runId &&
      other.lastLoreId == lastLoreId &&
      other.hardcore == hardcore &&
      other.mode == mode &&
      other.chamberRemaining == chamberRemaining &&
      other.chamberSize == chamberSize;

  @override
  int get hashCode => Object.hashAll([
    walletShards,
    hp,
    maxHp,
    combo,
    peakCombo,
    chamberPeakCombo,
    ratedThisRun,
    goodPlusEasy,
    runShards,
    wiped,
    lootRarityDropped,
    dropsThisSession,
    pityMisses,
    lifetimeSuccessfulRatings,
    runId,
    lastLoreId,
    hardcore,
    mode,
    chamberRemaining,
    chamberSize,
  ]);
}

/// Settings stubs (brief dues): timers, hardcore, last deck, reduce-motion,
/// plus outpost unlock flags.
class SettingsStub {
  const SettingsStub({
    required this.questionSeconds,
    required this.answerSeconds,
    required this.hardcore,
    required this.lastDeck,
    required this.reduceMotion,
    required this.timerPlus2,
    required this.dailyShieldOwned,
    required this.dailyShieldCharges,
    required this.weaponSkinOwned,
    required this.vaultWingOwned,
    required this.lastMode,
    required this.lastVaultLength,
  });

  final int questionSeconds;
  final int answerSeconds;
  final bool hardcore;
  final String lastDeck;
  final bool reduceMotion;
  final bool timerPlus2;
  final bool dailyShieldOwned;
  final int dailyShieldCharges;
  final bool weaponSkinOwned;
  final bool vaultWingOwned;
  final String lastMode;
  final int lastVaultLength;

  static const defaults = SettingsStub(
    questionSeconds: 15,
    answerSeconds: 10,
    hardcore: false,
    lastDeck: 'Reliquary::_smoke',
    reduceMotion: false,
    timerPlus2: false,
    dailyShieldOwned: false,
    dailyShieldCharges: 0,
    weaponSkinOwned: false,
    vaultWingOwned: false,
    lastMode: 'patrol',
    lastVaultLength: 50,
  );

  SettingsStub copyWith({
    int? questionSeconds,
    int? answerSeconds,
    bool? hardcore,
    String? lastDeck,
    bool? reduceMotion,
    bool? timerPlus2,
    bool? dailyShieldOwned,
    int? dailyShieldCharges,
    bool? weaponSkinOwned,
    bool? vaultWingOwned,
    String? lastMode,
    int? lastVaultLength,
  }) {
    return SettingsStub(
      questionSeconds: questionSeconds ?? this.questionSeconds,
      answerSeconds: answerSeconds ?? this.answerSeconds,
      hardcore: hardcore ?? this.hardcore,
      lastDeck: lastDeck ?? this.lastDeck,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      timerPlus2: timerPlus2 ?? this.timerPlus2,
      dailyShieldOwned: dailyShieldOwned ?? this.dailyShieldOwned,
      dailyShieldCharges: dailyShieldCharges ?? this.dailyShieldCharges,
      weaponSkinOwned: weaponSkinOwned ?? this.weaponSkinOwned,
      vaultWingOwned: vaultWingOwned ?? this.vaultWingOwned,
      lastMode: lastMode ?? this.lastMode,
      lastVaultLength: lastVaultLength ?? this.lastVaultLength,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SettingsStub &&
      other.questionSeconds == questionSeconds &&
      other.answerSeconds == answerSeconds &&
      other.hardcore == hardcore &&
      other.lastDeck == lastDeck &&
      other.reduceMotion == reduceMotion &&
      other.timerPlus2 == timerPlus2 &&
      other.dailyShieldOwned == dailyShieldOwned &&
      other.dailyShieldCharges == dailyShieldCharges &&
      other.weaponSkinOwned == weaponSkinOwned &&
      other.vaultWingOwned == vaultWingOwned &&
      other.lastMode == lastMode &&
      other.lastVaultLength == lastVaultLength;

  @override
  int get hashCode => Object.hash(
    questionSeconds,
    answerSeconds,
    hardcore,
    lastDeck,
    reduceMotion,
    timerPlus2,
    dailyShieldOwned,
    dailyShieldCharges,
    weaponSkinOwned,
    vaultWingOwned,
    lastMode,
    lastVaultLength,
  );
}

/// Deterministic outpost prices. No gacha.
abstract final class OutpostPrices {
  static const timerPlus2 = 25;
  static const dailyShield = 50;
  static const weaponSkin = 40;
  static const vaultWing = 60;
}

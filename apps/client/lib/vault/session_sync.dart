import 'package:reliquary_game/game.dart';
import 'package:reliquary_save/save.dart';

SessionRecord sessionRecordFrom(
  SortieSession session, {
  required int walletShards,
}) {
  return SessionRecord(
    walletShards: walletShards,
    hp: session.hp,
    maxHp: session.config.maxHp,
    combo: session.combo,
    peakCombo: session.peakCombo,
    chamberPeakCombo: session.chamberPeakCombo,
    ratedThisRun: session.ratedThisRun,
    goodPlusEasy: session.goodPlusEasy,
    runShards: session.shards,
    wiped: session.wiped,
    lootRarityDropped: session.lootRarityDropped,
    dropsThisSession: session.dropsThisSession,
    pityMisses: session.pityMisses,
    lifetimeSuccessfulRatings: session.lifetimeSuccessfulRatings,
    runId: session.runId,
    lastLoreId: session.lastLoreId,
    hardcore: session.hardcore,
    mode: session.mode.name,
    chamberRemaining: session.chamberRemaining,
    chamberSize: session.chamberSize,
  );
}

void persistSortie(
  SaveStore store,
  SortieSession session, {
  int walletDelta = 0,
}) {
  if (!store.isOpen) return;
  final current = store.readSession();
  store.writeSession(
    sessionRecordFrom(
      session,
      walletShards: current.walletShards + walletDelta,
    ),
  );
}

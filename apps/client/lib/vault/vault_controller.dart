import 'package:flutter/foundation.dart';
import 'package:reliquary_game/game.dart';
import 'package:reliquary_save/save.dart';

/// Outpost wallet, cosmetics, unlock tree, and discovered lore.
class VaultController extends ChangeNotifier {
  VaultController({required this.store, required this.catalog});

  final SaveStore store;
  final LoreCatalog catalog;

  SessionRecord session = SessionRecord.fresh;
  SettingsStub settings = SettingsStub.defaults;
  List<DiscoveredLoreRow> discovered = const [];

  int get walletShards => session.walletShards;

  int get archiveFound => discovered.length;

  int get archiveTotal => catalog.entries.length;

  Set<String> get discoveredIds => {for (final row in discovered) row.id};

  List<LoreEntry> get unlockedEntries {
    final ids = discoveredIds;
    return [
      for (final e in catalog.entries)
        if (ids.contains(e.id)) e,
    ];
  }

  DiscoveredLoreRow? discoveredRow(String id) {
    for (final row in discovered) {
      if (row.id == id) return row;
    }
    return null;
  }

  Future<void> load() async {
    session = store.readSession();
    settings = store.readSettings();
    discovered = store.listDiscoveredLore();
    notifyListeners();
  }

  List<LoreCandidate> get undiscoveredPool =>
      catalog.undiscovered(discoveredIds);

  bool get canBuyTimerPlus2 =>
      !settings.timerPlus2 && walletShards >= OutpostPrices.timerPlus2;

  bool get canBuyDailyShield =>
      settings.timerPlus2 &&
      !settings.dailyShieldOwned &&
      walletShards >= OutpostPrices.dailyShield;

  bool get canBuyWeaponSkin =>
      !settings.weaponSkinOwned && walletShards >= OutpostPrices.weaponSkin;

  bool get canBuyVaultWing =>
      !settings.vaultWingOwned && walletShards >= OutpostPrices.vaultWing;

  Future<bool> buyTimerPlus2() async {
    if (!canBuyTimerPlus2) return false;
    session = session.copyWith(
      walletShards: walletShards - OutpostPrices.timerPlus2,
    );
    settings = settings.copyWith(
      timerPlus2: true,
      questionSeconds: settings.questionSeconds + 2,
    );
    _flush();
    return true;
  }

  Future<bool> buyDailyShield() async {
    if (!canBuyDailyShield) return false;
    session = session.copyWith(
      walletShards: walletShards - OutpostPrices.dailyShield,
    );
    settings = settings.copyWith(
      dailyShieldOwned: true,
      dailyShieldCharges: settings.dailyShieldCharges + 1,
    );
    _flush();
    return true;
  }

  Future<bool> buyWeaponSkin() async {
    if (!canBuyWeaponSkin) return false;
    session = session.copyWith(
      walletShards: walletShards - OutpostPrices.weaponSkin,
    );
    settings = settings.copyWith(weaponSkinOwned: true);
    _flush();
    return true;
  }

  Future<bool> buyVaultWing() async {
    if (!canBuyVaultWing) return false;
    session = session.copyWith(
      walletShards: walletShards - OutpostPrices.vaultWing,
    );
    settings = settings.copyWith(vaultWingOwned: true);
    _flush();
    return true;
  }

  /// G5: hardcore off by default. Persist through sidecar settings.
  void setHardcore(bool value) {
    if (settings.hardcore == value) return;
    settings = settings.copyWith(hardcore: value);
    store.writeSettings(settings);
    notifyListeners();
  }

  void rememberLaunch(SortieLaunch launch) {
    settings = settings.copyWith(
      hardcore: launch.hardcore,
      lastMode: launch.mode.name,
      lastVaultLength: launch.vaultLength.cards,
    );
    store.writeSettings(settings);
    notifyListeners();
  }

  void _flush() {
    store.writeSession(session);
    store.writeSettings(settings);
    discovered = store.listDiscoveredLore();
    notifyListeners();
  }
}

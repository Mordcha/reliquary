import 'dart:io';

import 'package:reliquary_save/save.dart';
import 'package:test/test.dart';

void main() {
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('reliquary_save_');
  });

  tearDown(() {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  SaveStore fileStore() => SaveStore(path: '${tmp.path}/$sidecarFileName');

  test('open creates schema; empty session and lore', () async {
    final store = fileStore();
    await store.open();
    expect(store.readSession(), SessionRecord.fresh);
    expect(store.listDiscoveredLore(), isEmpty);
    expect(store.readSettings(), SettingsStub.defaults);
    await store.close();
    expect(File('${tmp.path}/$sidecarFileName').existsSync(), isTrue);
  });

  test(
    'shards + session fields + settings + lore round-trip via temp DB',
    () async {
      final path = '${tmp.path}/$sidecarFileName';
      final ts = DateTime.utc(2026, 9, 13, 12, 0, 0);
      final session = SessionRecord.fresh.copyWith(
        walletShards: 1840,
        hp: 7,
        combo: 4,
        peakCombo: 31,
        chamberPeakCombo: 12,
        ratedThisRun: 20,
        goodPlusEasy: 18,
        runShards: 44,
        wiped: false,
        dropsThisSession: 1,
        pityMisses: 2,
        lifetimeSuccessfulRatings: 200,
        runId: 'sortie-g3',
        lastLoreId: '001',
        hardcore: false,
        mode: 'patrol',
        chamberRemaining: 3,
        chamberSize: 10,
      );
      final settings = SettingsStub.defaults.copyWith(
        questionSeconds: 17,
        answerSeconds: 10,
        lastDeck: 'Reliquary::_smoke',
        reduceMotion: true,
        timerPlus2: true,
        dailyShieldOwned: true,
        dailyShieldCharges: 1,
        weaponSkinOwned: true,
      );
      final lore = [
        DiscoveredLoreRow(
          id: '001',
          ts: ts,
          sourceRun: 'sortie-g3',
          streakAtDrop: 12,
        ),
        DiscoveredLoreRow(
          id: '002',
          ts: ts.add(const Duration(minutes: 4)),
          sourceRun: 'sortie-g3',
          streakAtDrop: 0,
        ),
      ];

      final writer = SaveStore(path: path);
      await writer.open();
      writer.writeSession(session);
      writer.writeSettings(settings);
      for (final row in lore) {
        writer.upsertDiscoveredLore(row);
      }
      await writer.close();

      final reader = SaveStore(path: path);
      await reader.open();
      expect(reader.readSession(), session);
      expect(reader.readSettings(), settings);
      expect(reader.listDiscoveredLore(), lore);
      expect(reader.discoveredIds(), {'001', '002'});
      expect(reader.discoveredById('001')?.streakAtDrop, 12);
      await reader.close();
    },
  );

  test('in-memory store round-trips without a file', () async {
    final store = SaveStore(path: ':memory:');
    await store.open();
    store.creditWalletShards(25);
    store.upsertDiscoveredLore(
      DiscoveredLoreRow(
        id: '001',
        ts: DateTime.utc(2026, 9, 13),
        sourceRun: 'mem',
        streakAtDrop: 3,
      ),
    );
    expect(store.readSession().walletShards, 25);
    expect(store.discoveredIds(), {'001'});
    expect(File('${tmp.path}/$sidecarFileName').existsSync(), isFalse);
    await store.close();
  });

  test('revoke removes discovered_lore; reopen stays revoked', () async {
    final path = '${tmp.path}/$sidecarFileName';
    final store = SaveStore(path: path);
    await store.open();
    store.upsertDiscoveredLore(
      DiscoveredLoreRow(
        id: '001',
        ts: DateTime.utc(2026, 9, 13),
        sourceRun: 'r1',
        streakAtDrop: 8,
      ),
    );
    store.upsertDiscoveredLore(
      DiscoveredLoreRow(
        id: '002',
        ts: DateTime.utc(2026, 9, 13),
        sourceRun: 'r1',
        streakAtDrop: 1,
      ),
    );
    store.revokeDiscoveredLore('001');
    expect(store.discoveredIds(), {'002'});
    await store.close();

    final again = SaveStore(path: path);
    await again.open();
    expect(again.discoveredIds(), {'002'});
    expect(again.discoveredById('001'), isNull);
    await again.close();
  });

  test('seedDemoLoreIfEmpty unlocks 001–002 once', () async {
    final store = fileStore();
    await store.open();
    store.seedDemoLoreIfEmpty(ts: DateTime.utc(2026, 9, 13));
    expect(store.discoveredIds(), {'001', '002'});
    store.seedDemoLoreIfEmpty(ts: DateTime.utc(2026, 9, 14));
    expect(store.listDiscoveredLore(), hasLength(2));
    expect(store.discoveredById('001')?.sourceRun, 'demo');
    await store.close();
  });

  test('settings stubs persist independently of session', () async {
    final store = fileStore();
    await store.open();
    store.setSetting('question_seconds', '17');
    store.setSetting('hardcore', '0');
    expect(store.getSetting('question_seconds'), '17');
    final loaded = store.readSettings();
    expect(loaded.questionSeconds, 17);
    expect(loaded.hardcore, isFalse);
    expect(loaded.lastMode, 'patrol');
    expect(loaded.lastVaultLength, 50);
    await store.close();
  });

  test('hardcore defaults off and round-trips when enabled', () async {
    final store = fileStore();
    await store.open();
    expect(store.readSettings().hardcore, isFalse);
    store.writeSettings(
      SettingsStub.defaults.copyWith(
        hardcore: true,
        lastMode: 'siege',
        lastVaultLength: 100,
      ),
    );
    final loaded = store.readSettings();
    expect(loaded.hardcore, isTrue);
    expect(loaded.lastMode, 'siege');
    expect(loaded.lastVaultLength, 100);
    await store.close();
  });

  test('merge rule is last completed sortie wins', () {
    expect(SaveStore.mergeRule, SaveMergeRule.lastCompletedSortieWins);
  });
}

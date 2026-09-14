import 'dart:ffi';
import 'dart:io';

import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart';

import 'models.dart';

bool _sqliteOpened = false;

void _ensureSqliteLibrary() {
  if (_sqliteOpened) return;
  _sqliteOpened = true;
  open.overrideFor(OperatingSystem.linux, () {
    const names = <String>[
      'libsqlite3.so.0',
      'libsqlite3.so',
      '/usr/lib/x86_64-linux-gnu/libsqlite3.so.0',
    ];
    Object? last;
    for (final name in names) {
      try {
        return DynamicLibrary.open(name);
      } catch (e) {
        last = e;
      }
    }
    throw StateError('Could not load libsqlite3: $last');
  });
}

const _schemaVersion = 1;

const _demoLoreIds = ['001', '002'];

/// Sidecar SQLite store. File or in-memory. Not Anki notes.
class SaveStore {
  SaveStore({this.path = ':memory:'});

  /// Temp-file / user-visible sqlite path. `:memory:` is an in-process DB.
  final String path;

  static const mergeRule = SaveMergeRule.lastCompletedSortieWins;

  static const demoLoreIds = _demoLoreIds;

  Database? _db;

  bool get isOpen => _db != null;

  Database get _requireDb {
    final db = _db;
    if (db == null) {
      throw StateError('SaveStore is closed. Call open() first. path=$path');
    }
    return db;
  }

  /// Open (or create) the sidecar and migrate schema.
  Future<void> open() async {
    if (_db != null) return;
    _ensureSqliteLibrary();
    if (path == ':memory:') {
      _db = sqlite3.openInMemory();
    } else {
      final file = File(path);
      final dir = file.parent;
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      _db = sqlite3.open(path);
    }
    _migrate(_requireDb);
  }

  Future<void> close() async {
    _db?.dispose();
    _db = null;
  }

  void _migrate(Database db) {
    db.execute('PRAGMA foreign_keys = ON;');
    final row = db.select('PRAGMA user_version;').first;
    final version = row['user_version'] as int;
    if (version < 1) {
      db.execute('''
CREATE TABLE IF NOT EXISTS discovered_lore (
  id TEXT PRIMARY KEY NOT NULL,
  ts INTEGER NOT NULL,
  source_run TEXT NOT NULL,
  streak_at_drop INTEGER NOT NULL
);
''');
      db.execute('''
CREATE TABLE IF NOT EXISTS session (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  wallet_shards INTEGER NOT NULL DEFAULT 0,
  hp INTEGER NOT NULL DEFAULT 10,
  max_hp INTEGER NOT NULL DEFAULT 10,
  combo INTEGER NOT NULL DEFAULT 0,
  peak_combo INTEGER NOT NULL DEFAULT 0,
  chamber_peak_combo INTEGER NOT NULL DEFAULT 0,
  rated_this_run INTEGER NOT NULL DEFAULT 0,
  good_plus_easy INTEGER NOT NULL DEFAULT 0,
  run_shards INTEGER NOT NULL DEFAULT 0,
  wiped INTEGER NOT NULL DEFAULT 0,
  loot_rarity_dropped INTEGER NOT NULL DEFAULT 0,
  drops_this_session INTEGER NOT NULL DEFAULT 0,
  pity_misses INTEGER NOT NULL DEFAULT 0,
  lifetime_successful_ratings INTEGER NOT NULL DEFAULT 0,
  run_id TEXT NOT NULL DEFAULT '',
  last_lore_id TEXT,
  hardcore INTEGER NOT NULL DEFAULT 0,
  mode TEXT NOT NULL DEFAULT 'patrol',
  chamber_remaining INTEGER NOT NULL DEFAULT 10,
  chamber_size INTEGER NOT NULL DEFAULT 10
);
''');
      db.execute('''
CREATE TABLE IF NOT EXISTS settings (
  key TEXT PRIMARY KEY NOT NULL,
  value TEXT NOT NULL
);
''');
      db.execute('INSERT OR IGNORE INTO session (id) VALUES (1);');
      db.execute('PRAGMA user_version = $_schemaVersion;');
    }
  }

  // --- discovered_lore ---

  void upsertDiscoveredLore(DiscoveredLoreRow row) {
    _requireDb.execute(
      '''
INSERT INTO discovered_lore (id, ts, source_run, streak_at_drop)
VALUES (?, ?, ?, ?)
ON CONFLICT(id) DO UPDATE SET
  ts = excluded.ts,
  source_run = excluded.source_run,
  streak_at_drop = excluded.streak_at_drop;
''',
      [row.id, row.tsMillis, row.sourceRun, row.streakAtDrop],
    );
  }

  void revokeDiscoveredLore(String id) {
    _requireDb.execute('DELETE FROM discovered_lore WHERE id = ?;', [id]);
  }

  List<DiscoveredLoreRow> listDiscoveredLore() {
    final rows = _requireDb.select(
      'SELECT id, ts, source_run, streak_at_drop FROM discovered_lore ORDER BY ts ASC, id ASC;',
    );
    return [
      for (final row in rows)
        DiscoveredLoreRow(
          id: row['id'] as String,
          ts: DateTime.fromMillisecondsSinceEpoch(
            row['ts'] as int,
            isUtc: true,
          ),
          sourceRun: row['source_run'] as String,
          streakAtDrop: row['streak_at_drop'] as int,
        ),
    ];
  }

  Set<String> discoveredIds() => {
    for (final row in listDiscoveredLore()) row.id,
  };

  DiscoveredLoreRow? discoveredById(String id) {
    final rows = _requireDb.select(
      'SELECT id, ts, source_run, streak_at_drop FROM discovered_lore WHERE id = ?;',
      [id],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return DiscoveredLoreRow(
      id: row['id'] as String,
      ts: DateTime.fromMillisecondsSinceEpoch(row['ts'] as int, isUtc: true),
      sourceRun: row['source_run'] as String,
      streakAtDrop: row['streak_at_drop'] as int,
    );
  }

  /// First-run demo: unlock 001–002 so Archive is not empty.
  /// No-op if any lore is already stored.
  void seedDemoLoreIfEmpty({DateTime? ts, String sourceRun = 'demo'}) {
    if (listDiscoveredLore().isNotEmpty) return;
    final stamp = (ts ?? DateTime.utc(2026, 9, 13)).toUtc();
    for (final id in _demoLoreIds) {
      upsertDiscoveredLore(
        DiscoveredLoreRow(
          id: id,
          ts: stamp,
          sourceRun: sourceRun,
          streakAtDrop: 0,
        ),
      );
    }
  }

  // --- session / wallet ---

  SessionRecord readSession() {
    final rows = _requireDb.select('SELECT * FROM session WHERE id = 1;');
    if (rows.isEmpty) return SessionRecord.fresh;
    final row = rows.first;
    return SessionRecord(
      walletShards: row['wallet_shards'] as int,
      hp: row['hp'] as int,
      maxHp: row['max_hp'] as int,
      combo: row['combo'] as int,
      peakCombo: row['peak_combo'] as int,
      chamberPeakCombo: row['chamber_peak_combo'] as int,
      ratedThisRun: row['rated_this_run'] as int,
      goodPlusEasy: row['good_plus_easy'] as int,
      runShards: row['run_shards'] as int,
      wiped: (row['wiped'] as int) != 0,
      lootRarityDropped: (row['loot_rarity_dropped'] as int) != 0,
      dropsThisSession: row['drops_this_session'] as int,
      pityMisses: row['pity_misses'] as int,
      lifetimeSuccessfulRatings: row['lifetime_successful_ratings'] as int,
      runId: row['run_id'] as String,
      lastLoreId: row['last_lore_id'] as String?,
      hardcore: (row['hardcore'] as int) != 0,
      mode: row['mode'] as String,
      chamberRemaining: row['chamber_remaining'] as int,
      chamberSize: row['chamber_size'] as int,
    );
  }

  void writeSession(SessionRecord record) {
    _requireDb.execute(
      '''
INSERT INTO session (
  id, wallet_shards, hp, max_hp, combo, peak_combo, chamber_peak_combo,
  rated_this_run, good_plus_easy, run_shards, wiped, loot_rarity_dropped,
  drops_this_session, pity_misses, lifetime_successful_ratings, run_id,
  last_lore_id, hardcore, mode, chamber_remaining, chamber_size
) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(id) DO UPDATE SET
  wallet_shards = excluded.wallet_shards,
  hp = excluded.hp,
  max_hp = excluded.max_hp,
  combo = excluded.combo,
  peak_combo = excluded.peak_combo,
  chamber_peak_combo = excluded.chamber_peak_combo,
  rated_this_run = excluded.rated_this_run,
  good_plus_easy = excluded.good_plus_easy,
  run_shards = excluded.run_shards,
  wiped = excluded.wiped,
  loot_rarity_dropped = excluded.loot_rarity_dropped,
  drops_this_session = excluded.drops_this_session,
  pity_misses = excluded.pity_misses,
  lifetime_successful_ratings = excluded.lifetime_successful_ratings,
  run_id = excluded.run_id,
  last_lore_id = excluded.last_lore_id,
  hardcore = excluded.hardcore,
  mode = excluded.mode,
  chamber_remaining = excluded.chamber_remaining,
  chamber_size = excluded.chamber_size;
''',
      [
        record.walletShards,
        record.hp,
        record.maxHp,
        record.combo,
        record.peakCombo,
        record.chamberPeakCombo,
        record.ratedThisRun,
        record.goodPlusEasy,
        record.runShards,
        record.wiped ? 1 : 0,
        record.lootRarityDropped ? 1 : 0,
        record.dropsThisSession,
        record.pityMisses,
        record.lifetimeSuccessfulRatings,
        record.runId,
        record.lastLoreId,
        record.hardcore ? 1 : 0,
        record.mode,
        record.chamberRemaining,
        record.chamberSize,
      ],
    );
  }

  void creditWalletShards(int delta) {
    final current = readSession();
    writeSession(current.copyWith(walletShards: current.walletShards + delta));
  }

  // --- settings stubs ---

  SettingsStub readSettings() {
    final map = <String, String>{};
    final rows = _requireDb.select('SELECT key, value FROM settings;');
    for (final row in rows) {
      map[row['key'] as String] = row['value'] as String;
    }
    bool flag(String key, {bool fallback = false}) {
      final v = map[key];
      if (v == null) return fallback;
      return v == '1' || v == 'true';
    }

    int integer(String key, int fallback) {
      final v = map[key];
      if (v == null) return fallback;
      return int.tryParse(v) ?? fallback;
    }

    const d = SettingsStub.defaults;
    return SettingsStub(
      questionSeconds: integer('question_seconds', d.questionSeconds),
      answerSeconds: integer('answer_seconds', d.answerSeconds),
      hardcore: flag('hardcore', fallback: d.hardcore),
      lastDeck: map['last_deck'] ?? d.lastDeck,
      reduceMotion: flag('reduce_motion', fallback: d.reduceMotion),
      timerPlus2: flag('timer_plus_2', fallback: d.timerPlus2),
      dailyShieldOwned: flag(
        'daily_shield_owned',
        fallback: d.dailyShieldOwned,
      ),
      dailyShieldCharges: integer('daily_shield_charges', d.dailyShieldCharges),
      weaponSkinOwned: flag('weapon_skin_owned', fallback: d.weaponSkinOwned),
      vaultWingOwned: flag('vault_wing_owned', fallback: d.vaultWingOwned),
      lastMode: map['last_mode'] ?? d.lastMode,
      lastVaultLength: integer('last_vault_length', d.lastVaultLength),
    );
  }

  void writeSettings(SettingsStub settings) {
    void put(String key, String value) {
      _requireDb.execute(
        '''
INSERT INTO settings (key, value) VALUES (?, ?)
ON CONFLICT(key) DO UPDATE SET value = excluded.value;
''',
        [key, value],
      );
    }

    String yn(bool v) => v ? '1' : '0';
    put('question_seconds', '${settings.questionSeconds}');
    put('answer_seconds', '${settings.answerSeconds}');
    put('hardcore', yn(settings.hardcore));
    put('last_deck', settings.lastDeck);
    put('reduce_motion', yn(settings.reduceMotion));
    put('timer_plus_2', yn(settings.timerPlus2));
    put('daily_shield_owned', yn(settings.dailyShieldOwned));
    put('daily_shield_charges', '${settings.dailyShieldCharges}');
    put('weapon_skin_owned', yn(settings.weaponSkinOwned));
    put('vault_wing_owned', yn(settings.vaultWingOwned));
    put('last_mode', settings.lastMode);
    put('last_vault_length', '${settings.lastVaultLength}');
  }

  String? getSetting(String key) {
    final rows = _requireDb.select(
      'SELECT value FROM settings WHERE key = ?;',
      [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  void setSetting(String key, String value) {
    _requireDb.execute(
      '''
INSERT INTO settings (key, value) VALUES (?, ?)
ON CONFLICT(key) DO UPDATE SET value = excluded.value;
''',
      [key, value],
    );
  }
}

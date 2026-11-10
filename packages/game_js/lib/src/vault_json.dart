import 'dart:convert';

import 'json_util.dart';

/// One discovered fragment, same fields as the sidecar `discovered_lore` row.
class LoreRecord {
  const LoreRecord({
    required this.id,
    required this.ts,
    required this.sourceRun,
    required this.streakAtDrop,
  });

  final String id;
  final String ts;
  final String sourceRun;
  final int streakAtDrop;

  Map<String, Object?> toJson() => {
    'id': id,
    'ts': ts,
    'sourceRun': sourceRun,
    'streakAtDrop': streakAtDrop,
  };

  factory LoreRecord.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final ts = json['ts'];
    final sourceRun = json['sourceRun'];
    final streak = json['streakAtDrop'];
    if (id is! String ||
        ts is! String ||
        sourceRun is! String ||
        streak is! num) {
      throw const FormatException(
        'lore row needs id, ts, sourceRun, streakAtDrop',
      );
    }
    return LoreRecord(
      id: id,
      ts: ts,
      sourceRun: sourceRun,
      streakAtDrop: streak.toInt(),
    );
  }
}

/// Sidecar settings shape. Defaults match `SettingsStub.defaults`.
///
/// Shop purchases stay in the Flutter client. This object only round-trips.
class SettingsJson {
  const SettingsJson({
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

  static const defaults = SettingsJson(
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

  SettingsJson copyWith({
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
    return SettingsJson(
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

  Map<String, Object?> toJson() => {
    'questionSeconds': questionSeconds,
    'answerSeconds': answerSeconds,
    'hardcore': hardcore,
    'lastDeck': lastDeck,
    'reduceMotion': reduceMotion,
    'timerPlus2': timerPlus2,
    'dailyShieldOwned': dailyShieldOwned,
    'dailyShieldCharges': dailyShieldCharges,
    'weaponSkinOwned': weaponSkinOwned,
    'vaultWingOwned': vaultWingOwned,
    'lastMode': lastMode,
    'lastVaultLength': lastVaultLength,
  };

  factory SettingsJson.fromJson(Map<String, Object?> json) {
    int integer(String key) {
      final value = json[key];
      if (value is! num) {
        throw FormatException('settings.$key must be a number');
      }
      return value.toInt();
    }

    bool flag(String key) {
      final value = json[key];
      if (value is! bool) {
        throw FormatException('settings.$key must be a boolean');
      }
      return value;
    }

    String text(String key) {
      final value = json[key];
      if (value is! String) {
        throw FormatException('settings.$key must be a string');
      }
      return value;
    }

    return SettingsJson(
      questionSeconds: integer('questionSeconds'),
      answerSeconds: integer('answerSeconds'),
      hardcore: flag('hardcore'),
      lastDeck: text('lastDeck'),
      reduceMotion: flag('reduceMotion'),
      timerPlus2: flag('timerPlus2'),
      dailyShieldOwned: flag('dailyShieldOwned'),
      dailyShieldCharges: integer('dailyShieldCharges'),
      weaponSkinOwned: flag('weaponSkinOwned'),
      vaultWingOwned: flag('vaultWingOwned'),
      lastMode: text('lastMode'),
      lastVaultLength: integer('lastVaultLength'),
    );
  }
}

/// Plain JSON save of wallet, discovered lore, and settings.
class VaultDocument {
  const VaultDocument({
    required this.walletShards,
    required this.lore,
    required this.settings,
    this.rulesVersion = '0.1.0',
  });

  static const int schemaVersion = 1;

  final int walletShards;
  final List<LoreRecord> lore;
  final SettingsJson settings;
  final String rulesVersion;

  Map<String, Object?> toJson() => {
    'version': schemaVersion,
    'rulesVersion': rulesVersion,
    'walletShards': walletShards,
    'lore': [for (final row in lore) row.toJson()],
    'settings': settings.toJson(),
  };

  String encode() => jsonEncode(toJson());

  factory VaultDocument.decode(String source) {
    return VaultDocument.fromJson(decodeObject(source));
  }

  factory VaultDocument.fromJson(Map<String, Object?> json) {
    final version = json['version'];
    if (version is! num || version.toInt() != schemaVersion) {
      throw FormatException('save version must be $schemaVersion');
    }
    final wallet = json['walletShards'];
    if (wallet is! num) {
      throw const FormatException('walletShards must be a number');
    }
    final rawLore = json['lore'];
    if (rawLore is! List) {
      throw const FormatException('lore must be a list');
    }
    final lore = <LoreRecord>[];
    for (final item in rawLore) {
      if (item is! Map) {
        throw const FormatException('lore row must be an object');
      }
      lore.add(LoreRecord.fromJson(Map<String, Object?>.from(item)));
    }
    final rawSettings = json['settings'];
    if (rawSettings is! Map) {
      throw const FormatException('settings must be an object');
    }
    final rulesVersion = json['rulesVersion'];
    return VaultDocument(
      walletShards: wallet.toInt(),
      lore: lore,
      settings: SettingsJson.fromJson(Map<String, Object?>.from(rawSettings)),
      rulesVersion: rulesVersion is String ? rulesVersion : '0.1.0',
    );
  }
}

import 'dart:convert';

import 'package:reliquary_game/game.dart';

Map<String, Object?> decodeObject(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map) {
    throw const FormatException('expected a JSON object');
  }
  return Map<String, Object?>.from(decoded);
}

int? optionalInt(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is num) return value.toInt();
  throw ArgumentError('$key must be a number');
}

List<LoreCandidate> parsePool(Object? raw) {
  if (raw == null) return const [];
  if (raw is! List) {
    throw ArgumentError('lore pool must be a list');
  }
  final out = <LoreCandidate>[];
  for (final item in raw) {
    if (item is! Map) {
      throw ArgumentError('lore candidate must be an object');
    }
    final id = item['id'];
    final depth = item['depth'];
    if (id is! String || depth is! num) {
      throw ArgumentError('lore candidate needs id and depth');
    }
    out.add(LoreCandidate(id: id, depth: depth.toInt()));
  }
  return out;
}

List<Map<String, Object?>> poolToJson(List<LoreCandidate> pool) => [
  for (final candidate in pool) {'id': candidate.id, 'depth': candidate.depth},
];

SortieMode parseModeStrict(String name) {
  for (final mode in SortieMode.values) {
    if (mode.name == name) return mode;
  }
  throw ArgumentError('unknown mode "$name"');
}

VaultLength parseVaultStrict(int cards) {
  switch (cards) {
    case 50:
      return VaultLength.fifty;
    case 100:
      return VaultLength.hundred;
    case 250:
      return VaultLength.twoFifty;
    default:
      throw ArgumentError('vaultLength must be 50, 100, or 250');
  }
}

Ease parseEase(Object? raw) {
  if (raw is num) {
    final ease = Ease.fromAnkiEase(raw.toInt());
    if (ease != null) return ease;
  } else if (raw is String) {
    switch (raw) {
      case 'again':
        return Ease.again;
      case 'hard':
        return Ease.hard;
      case 'good':
        return Ease.good;
      case 'easy':
        return Ease.easy;
    }
    final parsed = int.tryParse(raw);
    if (parsed != null) {
      final ease = Ease.fromAnkiEase(parsed);
      if (ease != null) return ease;
    }
  }
  throw ArgumentError('ease must be 1–4 or again/hard/good/easy');
}

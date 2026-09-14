import 'dart:convert';

import 'lore_drop.dart';

/// One discoverable from `data/lore/batch_01.json`. Body is locked copy.
class LoreEntry {
  const LoreEntry({
    required this.id,
    required this.cat,
    required this.type,
    required this.title,
    required this.depth,
    required this.body,
    this.aftertaste,
  });

  final String id;
  final String cat;
  final String type;
  final String title;
  final int depth;
  final String body;
  final String? aftertaste;

  LoreCandidate get candidate => LoreCandidate(id: id, depth: depth);

  /// Display label for Archive. Does not rewrite [body].
  String get typeLabel {
    switch (type) {
      case 'seal':
        return 'Seal';
      case 'bestiary':
        return 'Bestiary';
      case 'scroll':
        return 'Scroll';
      case 'field_note':
        return 'Field note';
      case 'transmission':
        return 'Transmission';
      case 'epitaph':
        return 'Epitaph';
      case 'schematic':
        return 'Schematic';
      default:
        return type;
    }
  }
}

/// Parser for batch_01.json. Does not invent entries.
class LoreCatalog {
  LoreCatalog(this.entries);

  final List<LoreEntry> entries;

  factory LoreCatalog.parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('lore catalog must be an object');
    }
    final raw = decoded['entries'];
    if (raw is! List) {
      throw const FormatException('lore catalog missing entries');
    }
    final parsed = <LoreEntry>[];
    for (final item in raw) {
      if (item is! Map) {
        throw const FormatException('lore entry must be an object');
      }
      parsed.add(
        LoreEntry(
          id: item['id']! as String,
          cat: (item['cat'] as String?) ?? '',
          type: item['type']! as String,
          title: item['title']! as String,
          depth: (item['depth'] as num).toInt(),
          body: item['body']! as String,
          aftertaste: item['aftertaste'] as String?,
        ),
      );
    }
    return LoreCatalog(List<LoreEntry>.unmodifiable(parsed));
  }

  LoreEntry? byId(String id) {
    for (final e in entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<LoreCandidate> get candidates => [for (final e in entries) e.candidate];

  List<LoreCandidate> undiscovered(Set<String> ownedIds) => [
    for (final e in entries)
      if (!ownedIds.contains(e.id)) e.candidate,
  ];
}

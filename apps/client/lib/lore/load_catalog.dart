import 'dart:io';

import 'package:flutter/services.dart';
import 'package:reliquary_game/game.dart';

const loreAssetPath = 'assets/lore/batch_01.json';

LoreCatalog? catalogFromDisk() {
  var dir = Directory.current;
  for (var i = 0; i < 8; i++) {
    final f = File('${dir.path}/data/lore/batch_01.json');
    if (f.existsSync()) {
      return LoreCatalog.parse(f.readAsStringSync());
    }
    dir = dir.parent;
  }
  return null;
}

/// Load batch_01 from the repo file, then Flutter assets.
Future<LoreCatalog> loadBatch01Catalog() async {
  final disk = catalogFromDisk();
  if (disk != null) return disk;
  try {
    final fromAsset = await rootBundle.loadString(loreAssetPath);
    return LoreCatalog.parse(fromAsset);
  } catch (_) {
    return LoreCatalog(const []);
  }
}

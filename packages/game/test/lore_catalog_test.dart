import 'dart:io';

import 'package:reliquary_game/game.dart';
import 'package:test/test.dart';

String _batch01() {
  var dir = Directory.current;
  for (var i = 0; i < 8; i++) {
    final f = File('${dir.path}/data/lore/batch_01.json');
    if (f.existsSync()) return f.readAsStringSync();
    dir = dir.parent;
  }
  throw StateError(
    'data/lore/batch_01.json not found from ${Directory.current.path}',
  );
}

void main() {
  test('parses batch_01.json: 50 entries, locked copy intact', () {
    final catalog = LoreCatalog.parse(_batch01());
    expect(catalog.entries, hasLength(50));
    expect(catalog.byId('001')?.title, 'First Seal, Still Warm');
    expect(
      catalog.byId('001')?.body,
      contains('The wax is empire-gold and has never fully cooled.'),
    );
    expect(catalog.byId('002')?.type, 'bestiary');
    expect(catalog.byId('050')?.depth, 3);
    expect(catalog.candidates, hasLength(50));
    expect(catalog.undiscovered({'001', '002'}), hasLength(48));
  });
}

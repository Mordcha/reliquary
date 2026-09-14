import 'dart:io';

import 'package:reliquary_anki_bridge/anki_bridge.dart';

/// Live G1 smoke. Requires `ANKI_THROW_DECK`. See `out/g1-smoke-notes.md`.
void main() async {
  exitCode = await runG1SmokeMain();
}

/// Thin HUD API over `package:reliquary_game`.
///
/// Combat, shards, timers, modes, and lore caps stay in that package.
/// This library adds JSON, an undo stack, and a wallet.
library;

export 'src/engine.dart';
export 'src/json_util.dart';
export 'src/rng.dart';
export 'src/vault_json.dart';

const String reliquaryRulesVersion = '0.1.0';

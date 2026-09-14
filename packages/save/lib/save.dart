/// Sidecar SQLite for Reliquary.
///
/// Game state lives here — never on Anki note fields or deck descriptions.
/// Merge rule (brief §4): last completed sortie wins; never block AnkiWeb.
library;

export 'src/models.dart';
export 'src/paths.dart';
export 'src/store.dart';

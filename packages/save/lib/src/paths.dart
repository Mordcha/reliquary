import 'dart:io';

/// Default sidecar filename (user-visible; Syncthing-friendly).
const sidecarFileName = 'reliquary.sqlite';

/// Override with `RELIQUARY_SAVE`. Otherwise `~/.local/share/reliquary/`.
String defaultSidecarPath() {
  final override = Platform.environment['RELIQUARY_SAVE'];
  if (override != null && override.isNotEmpty) return override;
  final home = Platform.environment['HOME'] ?? '.';
  return '$home/.local/share/reliquary/$sidecarFileName';
}

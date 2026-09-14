import 'package:reliquary_game/game.dart';
import 'package:reliquary_save/save.dart';

/// Writes lore-drop grants to the sidecar. Undo revokes the row.
class SaveLoreSink implements LoreDropSink {
  SaveLoreSink(this.store, {this.onChange});

  final SaveStore store;
  final void Function()? onChange;

  @override
  void onLoreDropped(LoreDropGrant grant) {
    store.upsertDiscoveredLore(
      DiscoveredLoreRow(
        id: grant.id,
        ts: grant.ts.toUtc(),
        sourceRun: grant.sourceRun,
        streakAtDrop: grant.streakAtDrop,
      ),
    );
    onChange?.call();
  }

  @override
  void onLoreRevoked(String id) {
    store.revokeDiscoveredLore(id);
    onChange?.call();
  }
}

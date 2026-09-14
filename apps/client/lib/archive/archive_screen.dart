import 'package:flutter/material.dart';
import 'package:reliquary_game/game.dart';
import 'package:reliquary_save/save.dart';

import '../theme/colors.dart';
import '../vault/vault_controller.dart';

/// Lore reader. Unlocked ids only. Does not rewrite batch_01 prose.
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key, required this.vault, this.onBack});

  final VaultController vault;
  final VoidCallback? onBack;

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.vault,
      builder: (context, _) {
        final entries = widget.vault.unlockedEntries;
        final selected = _selectedId == null
            ? null
            : widget.vault.catalog.byId(_selectedId!);
        final unlocked =
            selected != null &&
            widget.vault.discoveredIds.contains(selected.id);
        return Scaffold(
          backgroundColor: ReliquaryColors.voidBlack,
          body: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ArchiveHud(
                  found: widget.vault.archiveFound,
                  total: widget.vault.archiveTotal,
                  onBack: widget.onBack,
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 2,
                        child: _ArchiveList(
                          entries: entries,
                          selectedId: _selectedId,
                          onSelect: (id) => setState(() => _selectedId = id),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 5,
                        child: _ArchiveDetail(
                          entry: unlocked ? selected : null,
                          row: _selectedId == null
                              ? null
                              : widget.vault.discoveredRow(_selectedId!),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ArchiveHud extends StatelessWidget {
  const _ArchiveHud({required this.found, required this.total, this.onBack});

  final int found;
  final int total;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: reliquaryPanel(border: ReliquaryColors.vaultGold),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          const Text(
            'ARCHIVE',
            style: TextStyle(
              color: ReliquaryColors.vaultGold,
              fontSize: 13,
              letterSpacing: 2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 22),
          Text(
            '$found / $total recovered',
            style: const TextStyle(color: ReliquaryColors.ash, fontSize: 13),
          ),
          const Spacer(),
          if (onBack != null)
            InkWell(
              key: const Key('archive-back'),
              onTap: onBack,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(
                  'RETURN',
                  style: TextStyle(
                    color: ReliquaryColors.vaultGold,
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ArchiveList extends StatelessWidget {
  const _ArchiveList({
    required this.entries,
    required this.selectedId,
    required this.onSelect,
  });

  final List<LoreEntry> entries;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('archive-list'),
      decoration: reliquaryPanel(),
      child: entries.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No fragments recovered.',
                key: Key('archive-empty'),
                style: TextStyle(color: ReliquaryColors.goldDim, fontSize: 13),
              ),
            )
          : ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final e = entries[i];
                final selected = e.id == selectedId;
                final color = e.depth >= 3
                    ? ReliquaryColors.riftTeal
                    : ReliquaryColors.vaultGold;
                return Material(
                  color: selected
                      ? ReliquaryColors.slateMetal
                      : ReliquaryColors.charcoal,
                  child: InkWell(
                    key: Key('archive-entry-${e.id}'),
                    onTap: () => onSelect(e.id),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.title,
                            style: TextStyle(
                              color: ReliquaryColors.ash,
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${e.typeLabel}  ·  ${e.id}',
                            style: TextStyle(color: color, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _ArchiveDetail extends StatelessWidget {
  const _ArchiveDetail({required this.entry, required this.row});

  final LoreEntry? entry;
  final DiscoveredLoreRow? row;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('archive-detail'),
      decoration: reliquaryPanel(
        fill: ReliquaryColors.voidBlack,
        border: ReliquaryColors.vaultGold,
      ),
      child: entry == null
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Select a recovered fragment.',
                style: TextStyle(color: ReliquaryColors.goldDim, fontSize: 14),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    '${entry!.typeLabel.toUpperCase()}  ·  ${entry!.cat}',
                    key: const Key('archive-detail-type'),
                    style: TextStyle(
                      color: entry!.depth >= 3
                          ? ReliquaryColors.riftTeal
                          : ReliquaryColors.goldDim,
                      fontSize: 10,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    entry!.title,
                    key: const Key('archive-detail-title'),
                    style: const TextStyle(
                      color: ReliquaryColors.vaultGold,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (row != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                    child: Text(
                      'Discovered  ${_formatTs(row!.ts)}  ·  ${row!.sourceRun}',
                      key: const Key('archive-detail-discovered'),
                      style: const TextStyle(
                        color: ReliquaryColors.goldDim,
                        fontSize: 11,
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: ReliquaryColors.cardPaper,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            entry!.body,
                            key: const Key('archive-detail-body'),
                            style: const TextStyle(
                              color: ReliquaryColors.voidBlack,
                              fontSize: 16,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

String _formatTs(DateTime ts) {
  final u = ts.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${u.year}-${two(u.month)}-${two(u.day)} ${two(u.hour)}:${two(u.minute)} UTC';
}

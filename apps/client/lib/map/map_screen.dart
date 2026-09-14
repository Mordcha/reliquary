import 'package:flutter/material.dart';
import 'package:reliquary_game/game.dart';

import '../theme/colors.dart';

/// Map: pick Patrol / Siege / Deep Vault and start a sortie.
/// Vault-gold on charcoal. No second theme.
class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    required this.cachedOverdue,
    this.initialMode = SortieMode.patrol,
    this.initialVaultLength = VaultLength.fifty,
    this.hardcore = false,
    this.onBack,
    this.onHardcoreChanged,
    this.onStart,
  });

  /// FakeAnki stub overdue count. Never a live collection scan.
  final int cachedOverdue;
  final SortieMode initialMode;
  final VaultLength initialVaultLength;
  final bool hardcore;
  final VoidCallback? onBack;
  final ValueChanged<bool>? onHardcoreChanged;
  final ValueChanged<SortieLaunch>? onStart;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late SortieMode _mode;
  late VaultLength _vault;
  late bool _hardcore;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _vault = widget.initialVaultLength;
    _hardcore = widget.hardcore;
  }

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hardcore != widget.hardcore && _hardcore != widget.hardcore) {
      _hardcore = widget.hardcore;
    }
  }

  SortieLaunch get _launch => SortieLaunch(
    mode: _mode,
    vaultLength: _vault,
    hardcore: _hardcore,
    cachedOverdue: widget.cachedOverdue,
  );

  void _setHardcore(bool value) {
    setState(() => _hardcore = value);
    widget.onHardcoreChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReliquaryColors.voidBlack,
      body: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MapHud(onBack: widget.onBack),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                key: const Key('map-picker'),
                decoration: reliquaryPanel(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'SELECT SORTIE',
                      style: TextStyle(
                        color: ReliquaryColors.goldDim,
                        fontSize: 11,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final mode in SortieMode.values) ...[
                          if (mode != SortieMode.values.first)
                            const SizedBox(width: 10),
                          Expanded(
                            child: _ModeCard(
                              mode: mode,
                              selected: _mode == mode,
                              overdue: widget.cachedOverdue,
                              onTap: () => setState(() => _mode = mode),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (_mode == SortieMode.deepVault) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'VAULT LENGTH',
                        style: TextStyle(
                          color: ReliquaryColors.goldDim,
                          fontSize: 11,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final length in VaultLength.values) ...[
                            if (length != VaultLength.values.first)
                              const SizedBox(width: 10),
                            _LengthChip(
                              length: length,
                              selected: _vault == length,
                              onTap: () => setState(() => _vault = length),
                            ),
                          ],
                        ],
                      ),
                    ],
                    if (_mode == SortieMode.siege) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Cached overdue (stub): ${widget.cachedOverdue}  ·  boss HP',
                        key: const Key('map-overdue-stub'),
                        style: const TextStyle(
                          color: ReliquaryColors.ash,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'No live AnkiConnect scan. FakeAnki supplies the estimate.',
                        style: TextStyle(
                          color: ReliquaryColors.goldDim,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    const Spacer(),
                    _HardcoreRow(hardcore: _hardcore, onChanged: _setHardcore),
                    const SizedBox(height: 12),
                    _BeginButton(
                      label: 'BEGIN  ${sortieModeTitle(_mode).toUpperCase()}',
                      onTap: widget.onStart == null
                          ? null
                          : () => widget.onStart!(_launch),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapHud extends StatelessWidget {
  const _MapHud({this.onBack});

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
            'MAP',
            style: TextStyle(
              color: ReliquaryColors.vaultGold,
              fontSize: 13,
              letterSpacing: 2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 16),
          const Text(
            'Pick a sortie.',
            style: TextStyle(color: ReliquaryColors.ash, fontSize: 13),
          ),
          const Spacer(),
          if (onBack != null)
            InkWell(
              key: const Key('map-back'),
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

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.selected,
    required this.overdue,
    required this.onTap,
  });

  final SortieMode mode;
  final bool selected;
  final int overdue;
  final VoidCallback onTap;

  Key get _key {
    switch (mode) {
      case SortieMode.patrol:
        return const Key('map-mode-patrol');
      case SortieMode.siege:
        return const Key('map-mode-siege');
      case SortieMode.deepVault:
        return const Key('map-mode-deep-vault');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ReliquaryColors.charcoal,
      child: InkWell(
        key: _key,
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            border: Border.all(
              color: selected
                  ? ReliquaryColors.vaultGold
                  : ReliquaryColors.goldDim,
              width: selected ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sortieModeTitle(mode).toUpperCase(),
                style: TextStyle(
                  color: selected
                      ? ReliquaryColors.vaultGold
                      : ReliquaryColors.ash,
                  fontSize: 13,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                sortieModeBlurb(mode),
                style: const TextStyle(
                  color: ReliquaryColors.goldDim,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              if (mode == SortieMode.siege) ...[
                const SizedBox(height: 8),
                Text(
                  'Boss $overdue HP',
                  style: const TextStyle(
                    color: ReliquaryColors.ash,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LengthChip extends StatelessWidget {
  const _LengthChip({
    required this.length,
    required this.selected,
    required this.onTap,
  });

  final VaultLength length;
  final bool selected;
  final VoidCallback onTap;

  Key get _key {
    switch (length) {
      case VaultLength.fifty:
        return const Key('map-vault-50');
      case VaultLength.hundred:
        return const Key('map-vault-100');
      case VaultLength.twoFifty:
        return const Key('map-vault-250');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ReliquaryColors.charcoal,
      child: InkWell(
        key: _key,
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            border: Border.all(
              color: selected
                  ? ReliquaryColors.vaultGold
                  : ReliquaryColors.goldDim,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            '${length.cards}',
            style: TextStyle(
              color: selected ? ReliquaryColors.vaultGold : ReliquaryColors.ash,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _HardcoreRow extends StatelessWidget {
  const _HardcoreRow({required this.hardcore, required this.onChanged});

  final bool hardcore;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('map-hardcore'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: ReliquaryColors.goldDim),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HARDCORE',
                  style: TextStyle(
                    color: ReliquaryColors.ash,
                    fontSize: 12,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Timeout auto-Again only after the answer is shown. Off by default.',
                  style: TextStyle(
                    color: ReliquaryColors.goldDim,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _ToggleChip(
            key: const Key('map-hardcore-off'),
            label: 'OFF',
            selected: !hardcore,
            onTap: () => onChanged(false),
          ),
          const SizedBox(width: 6),
          _ToggleChip(
            key: const Key('map-hardcore-on'),
            label: 'ON',
            selected: hardcore,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected
                ? ReliquaryColors.vaultGold
                : ReliquaryColors.goldDim,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? ReliquaryColors.vaultGold
                : ReliquaryColors.goldDim,
            fontSize: 11,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _BeginButton extends StatelessWidget {
  const _BeginButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: ReliquaryColors.charcoal,
      child: InkWell(
        key: const Key('map-start'),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            border: Border.all(
              color: enabled
                  ? ReliquaryColors.vaultGold
                  : ReliquaryColors.goldDim,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: enabled
                  ? ReliquaryColors.vaultGold
                  : ReliquaryColors.goldDim,
              fontSize: 13,
              letterSpacing: 2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

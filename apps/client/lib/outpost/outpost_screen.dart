import 'package:flutter/material.dart';
import 'package:reliquary_save/save.dart';

import '../theme/colors.dart';
import '../vault/vault_controller.dart';

/// Between-sorties hub. Spend shards; no gacha. Vault-gold on charcoal.
class OutpostScreen extends StatelessWidget {
  const OutpostScreen({
    super.key,
    required this.vault,
    this.onBack,
    this.onOpenArchive,
  });

  final VaultController vault;
  final VoidCallback? onBack;
  final VoidCallback? onOpenArchive;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vault,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: ReliquaryColors.voidBlack,
          body: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OutpostHud(vault: vault, onBack: onBack),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 5, child: _Viewport(vault: vault)),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: _InspectSpend(
                          vault: vault,
                          onOpenArchive: onOpenArchive,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'OUTPOST — between sorties only. No card rendering here.',
                  key: Key('outpost-footnote'),
                  style: TextStyle(
                    color: ReliquaryColors.goldDim,
                    fontSize: 11,
                    letterSpacing: 0.4,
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

class _OutpostHud extends StatelessWidget {
  const _OutpostHud({required this.vault, this.onBack});

  final VaultController vault;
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
            'RELIQUARY',
            style: TextStyle(
              color: ReliquaryColors.vaultGold,
              fontSize: 13,
              letterSpacing: 2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 22),
          _HudBit(
            key: const Key('outpost-shards'),
            label: 'SHARDS',
            value: '${vault.walletShards}',
          ),
          const SizedBox(width: 22),
          _HudBit(label: 'STREAK BEST', value: '${vault.session.peakCombo}'),
          const SizedBox(width: 22),
          _HudBit(
            key: const Key('outpost-archive-count'),
            label: 'ARCHIVE',
            value: '${vault.archiveFound}/${vault.archiveTotal}',
          ),
          const Spacer(),
          if (onBack != null)
            _QuietButton(
              key: const Key('outpost-back'),
              label: 'RETURN',
              onTap: onBack!,
            ),
        ],
      ),
    );
  }
}

class _HudBit extends StatelessWidget {
  const _HudBit({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: ReliquaryColors.goldDim,
            fontSize: 11,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          value,
          style: const TextStyle(
            color: ReliquaryColors.ash,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _Viewport extends StatelessWidget {
  const _Viewport({required this.vault});

  final VaultController vault;

  @override
  Widget build(BuildContext context) {
    final wing = vault.settings.vaultWingOwned;
    return Container(
      key: const Key('outpost-viewport'),
      decoration: reliquaryPanel(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OUTPOST VIEWPORT  (Destiny-tower architecture, few lights)',
            style: TextStyle(
              color: ReliquaryColors.goldDim,
              fontSize: 11,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _SiteBox(
                    key: const Key('outpost-wing'),
                    label: wing ? 'Vault wing A' : 'Vault wing A  ·  sealed',
                    gold: true,
                    owned: wing,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 28),
                    child: _SiteBox(
                      key: const Key('outpost-hall'),
                      label: 'Archive hall',
                      gold: true,
                      owned: true,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 36),
                    child: _SiteBox(
                      key: const Key('outpost-restricted'),
                      label: 'Restricted stack',
                      gold: false,
                      owned: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SiteBox extends StatelessWidget {
  const _SiteBox({
    super.key,
    required this.label,
    required this.gold,
    required this.owned,
  });

  final String label;
  final bool gold;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    final border = gold
        ? (owned ? ReliquaryColors.vaultGold : ReliquaryColors.goldDim)
        : ReliquaryColors.riftTeal;
    return Container(
      decoration: BoxDecoration(
        color: ReliquaryColors.charcoal,
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.all(12),
      child: Align(
        alignment: Alignment.topLeft,
        child: Text(
          label,
          style: TextStyle(
            color: gold ? ReliquaryColors.ash : ReliquaryColors.riftTeal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _InspectSpend extends StatelessWidget {
  const _InspectSpend({required this.vault, this.onOpenArchive});

  final VaultController vault;
  final VoidCallback? onOpenArchive;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('outpost-inspect'),
      decoration: reliquaryPanel(),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'INSPECT / SPEND',
            style: TextStyle(
              color: ReliquaryColors.vaultGold,
              fontSize: 12,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _SpendRow(
            key: const Key('outpost-cosmetic-weapon'),
            title: 'Weapon skin',
            detail: vault.settings.weaponSkinOwned
                ? 'Ash-edge  ·  equipped'
                : 'Ash-edge blade  ·  ${OutpostPrices.weaponSkin} shards',
            enabled: vault.canBuyWeaponSkin,
            owned: vault.settings.weaponSkinOwned,
            onTap: () {
              vault.buyWeaponSkin();
            },
          ),
          const SizedBox(height: 8),
          _SpendRow(
            key: const Key('outpost-spend-shield'),
            title: 'Daily shield',
            detail: vault.settings.dailyShieldOwned
                ? 'Aegis charged  ·  ${vault.settings.dailyShieldCharges}'
                : vault.settings.timerPlus2
                ? '1 daily shield  ·  ${OutpostPrices.dailyShield} shards'
                : 'Unlocks after Chronometer',
            enabled: vault.canBuyDailyShield,
            owned: vault.settings.dailyShieldOwned,
            onTap: () {
              vault.buyDailyShield();
            },
          ),
          const SizedBox(height: 8),
          _SpendRow(
            key: const Key('outpost-spend-timer'),
            title: 'Timer +2s',
            detail: vault.settings.timerPlus2
                ? 'Chronometer  ·  question ${vault.settings.questionSeconds}s'
                : 'Chronometer  ·  ${OutpostPrices.timerPlus2} shards',
            enabled: vault.canBuyTimerPlus2,
            owned: vault.settings.timerPlus2,
            onTap: () {
              vault.buyTimerPlus2();
            },
          ),
          const SizedBox(height: 8),
          _SpendRow(
            key: const Key('outpost-open-archive'),
            title: 'Open Archive',
            detail: '${vault.archiveFound} recovered',
            enabled: onOpenArchive != null,
            owned: false,
            onTap: () => onOpenArchive?.call(),
          ),
          const SizedBox(height: 8),
          _SpendRow(
            key: const Key('outpost-cosmetic-wing'),
            title: 'Vault wing',
            detail: vault.settings.vaultWingOwned
                ? 'Wing A  ·  unsealed'
                : 'Orbital wing seal  ·  ${OutpostPrices.vaultWing} shards',
            enabled: vault.canBuyVaultWing,
            owned: vault.settings.vaultWingOwned,
            onTap: () {
              vault.buyVaultWing();
            },
          ),
        ],
      ),
    );
  }
}

class _SpendRow extends StatelessWidget {
  const _SpendRow({
    super.key,
    required this.title,
    required this.detail,
    required this.enabled,
    required this.owned,
    required this.onTap,
  });

  final String title;
  final String detail;
  final bool enabled;
  final bool owned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = enabled || owned
        ? ReliquaryColors.vaultGold
        : ReliquaryColors.goldDim;
    return Material(
      color: ReliquaryColors.charcoal,
      child: InkWell(
        onTap: enabled ? () => onTap() : null,
        child: Ink(
          decoration: BoxDecoration(border: Border.all(color: border)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: enabled || owned
                      ? ReliquaryColors.ash
                      : ReliquaryColors.goldDim,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: const TextStyle(
                  color: ReliquaryColors.goldDim,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuietButton extends StatelessWidget {
  const _QuietButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: const TextStyle(
            color: ReliquaryColors.vaultGold,
            fontSize: 11,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

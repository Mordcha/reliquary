import 'package:flutter/material.dart';

/// Locked palette v1 (`refs/visual_refs/.../06_generated_locked/palette_locked.png`).
/// Vault-gold on charcoal. One accent. Do not add teal in the G2 HUD.
abstract final class ReliquaryColors {
  /// App chrome, behind card.
  static const voidBlack = Color(0xFF0B0C0E);

  /// Panels.
  static const charcoal = Color(0xFF16181D);

  /// Borders, inactive.
  static const slateMetal = Color(0xFF2A2E36);

  /// Body text on dark.
  static const ash = Color(0xFFC8C2B4);

  /// Accent, timer, seals.
  static const vaultGold = Color(0xFFC4A35A);

  /// Inactive gold.
  static const goldDim = Color(0xFF7A6430);

  /// Player HP fill.
  static const oxblood = Color(0xFF8B2E2E);

  /// Rare / depth-3 / Siege quiet only — unused in G2.
  static const riftTeal = Color(0xFF3D6B73);

  /// Timeout last 3s.
  static const danger = Color(0xFFD3542C);

  /// Card webview surround. Void text on this.
  static const cardPaper = Color(0xFFE7E1D3);
}

BoxDecoration reliquaryPanel({
  Color fill = ReliquaryColors.charcoal,
  Color border = ReliquaryColors.goldDim,
  double width = 1,
}) {
  return BoxDecoration(
    color: fill,
    border: Border.all(color: border, width: width),
  );
}

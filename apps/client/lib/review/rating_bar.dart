import 'package:flutter/material.dart';
import 'package:reliquary_game/game.dart';

import '../theme/colors.dart';
import 'review_controller.dart';

class _RateSpec {
  const _RateSpec({
    required this.ease,
    required this.digit,
    required this.verb,
    required this.anki,
    required this.key,
  });

  final Ease ease;
  final String digit;
  final String verb;
  final String anki;
  final Key key;
}

const _rates = <_RateSpec>[
  _RateSpec(
    ease: Ease.again,
    digit: '1',
    verb: 'MISS',
    anki: 'Again',
    key: Key('rate-miss'),
  ),
  _RateSpec(
    ease: Ease.hard,
    digit: '2',
    verb: 'GLANCE',
    anki: 'Hard',
    key: Key('rate-glance'),
  ),
  _RateSpec(
    ease: Ease.good,
    digit: '3',
    verb: 'STRIKE',
    anki: 'Good',
    key: Key('rate-strike'),
  ),
  _RateSpec(
    ease: Ease.easy,
    digit: '4',
    verb: 'CRIT',
    anki: 'Easy',
    key: Key('rate-crit'),
  ),
];

/// Bottom 4 rating buttons. Miss/Glance/Strike/Crit → Again/Hard/Good/Easy.
class RatingBar extends StatelessWidget {
  const RatingBar({super.key, required this.controller});

  final ReviewController controller;

  @override
  Widget build(BuildContext context) {
    final enabled = controller.canRate;
    final buttons = controller.card?.buttons ?? const <int>[1, 2, 3, 4];
    return SizedBox(
      height: 92,
      child: Row(
        children: [
          for (var i = 0; i < _rates.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _RateButton(
                spec: _rates[i],
                enabled: enabled && buttons.contains(_rates[i].ease.ankiEase),
                onPressed: () => controller.rate(_rates[i].ease),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RateButton extends StatelessWidget {
  const _RateButton({
    required this.spec,
    required this.enabled,
    required this.onPressed,
  });

  final _RateSpec spec;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final border = enabled
        ? ReliquaryColors.vaultGold
        : ReliquaryColors.goldDim;
    final label = enabled ? ReliquaryColors.ash : ReliquaryColors.goldDim;
    return Material(
      color: ReliquaryColors.charcoal,
      child: InkWell(
        key: spec.key,
        onTap: enabled ? onPressed : null,
        child: Ink(
          decoration: BoxDecoration(
            color: ReliquaryColors.charcoal,
            border: Border.all(color: border, width: enabled ? 1.4 : 1),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${spec.digit}  ${spec.verb}',
                  style: TextStyle(
                    color: label,
                    fontSize: 22,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  spec.anki,
                  style: TextStyle(
                    color: enabled
                        ? ReliquaryColors.goldDim
                        : ReliquaryColors.slateMetal,
                    fontSize: 11,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/colors.dart';
import 'review_controller.dart';

/// Top HUD: HP | Shield | Combo | Timer ring | Rank | Due remaining.
class ReviewHud extends StatelessWidget {
  const ReviewHud({super.key, required this.controller});

  final ReviewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Container(
      height: 52,
      width: double.infinity,
      alignment: Alignment.centerLeft,
      decoration: reliquaryPanel(border: ReliquaryColors.vaultGold),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            _HpMeter(hp: c.hp, maxHp: c.maxHp),
            const SizedBox(width: 18),
            _HudStat(
              key: const Key('hud-shield'),
              label: 'SHIELD',
              value: c.shield > 0 ? '${c.shield}' : '—',
            ),
            const SizedBox(width: 18),
            _HudStat(
              key: const Key('hud-combo'),
              label: 'COMBO',
              value: 'x${c.combo}',
            ),
            const SizedBox(width: 18),
            _TimerChip(controller: c),
            const SizedBox(width: 18),
            _HudStat(key: const Key('hud-rank'), label: 'RANK', value: c.rank),
            const SizedBox(width: 18),
            _HudStat(
              key: const Key('hud-due'),
              label: 'DUE',
              value: '${c.dueRemaining}',
            ),
          ],
        ),
      ),
    );
  }
}

class _HpMeter extends StatelessWidget {
  const _HpMeter({required this.hp, required this.maxHp});

  final int hp;
  final int maxHp;

  @override
  Widget build(BuildContext context) {
    final n = maxHp <= 0 ? 1 : maxHp;
    return Semantics(
      key: const Key('hud-hp'),
      label: 'HP $hp of $maxHp',
      child: Row(
        children: [
          const Text(
            'HP',
            style: TextStyle(
              color: ReliquaryColors.goldDim,
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Container(
                  width: 10,
                  height: 14,
                  margin: const EdgeInsets.only(right: 2),
                  decoration: BoxDecoration(
                    color: i < hp
                        ? ReliquaryColors.oxblood
                        : ReliquaryColors.slateMetal,
                    border: Border.all(
                      color: ReliquaryColors.goldDim,
                      width: 0.6,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
          Text(
            '$hp/$maxHp',
            style: const TextStyle(
              color: ReliquaryColors.ash,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _HudStat extends StatelessWidget {
  const _HudStat({super.key, required this.label, required this.value});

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
            letterSpacing: 0.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({required this.controller});

  final ReviewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final color = c.timerInDanger
        ? ReliquaryColors.danger
        : ReliquaryColors.vaultGold;
    return Semantics(
      key: const Key('hud-timer'),
      label: 'Timer ${c.timerSeconds} seconds',
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CustomPaint(
              painter: _RingPainter(
                progress: c.timerProgress,
                color: color,
                track: ReliquaryColors.slateMetal,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${c.timerSeconds}s',
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 1.5;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.butt;
    canvas.drawCircle(center, radius, trackPaint);
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}

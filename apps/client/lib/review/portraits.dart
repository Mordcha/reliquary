import 'package:flutter/material.dart';
import 'package:reliquary_game/game.dart';

import '../theme/colors.dart';
import 'review_controller.dart';

/// Left: archivist-knight silhouette + weapon. Geometric, not character art.
class PlayerPortraitStub extends StatelessWidget {
  const PlayerPortraitStub({super.key, required this.session});

  final SortieSession session;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('player-portrait'),
      decoration: reliquaryPanel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(10, 8, 10, 4),
            child: Text(
              'PLAYER',
              style: TextStyle(
                color: ReliquaryColors.goldDim,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'portrait + weapon',
              style: TextStyle(color: ReliquaryColors.slateMetal, fontSize: 11),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CustomPaint(painter: _ArchivistKnightPainter()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Text(
              session.wiped ? 'WIPED — reviews continue' : 'Archivist-Knight',
              style: TextStyle(
                color: session.wiped
                    ? ReliquaryColors.danger
                    : ReliquaryColors.ash,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Right: rift-beast stub + enemy HP / chamber index.
class EnemyPortraitStub extends StatelessWidget {
  const EnemyPortraitStub({super.key, required this.controller});

  final ReviewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Container(
      key: const Key('enemy-portrait'),
      decoration: reliquaryPanel(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(10, 8, 10, 4),
            child: Text(
              'ENEMY',
              style: TextStyle(
                color: ReliquaryColors.goldDim,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'portrait',
              style: TextStyle(color: ReliquaryColors.slateMetal, fontSize: 11),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CustomPaint(painter: _RiftBeastPainter()),
            ),
          ),
          _EnemyHpBar(
            remaining: c.chamberRemaining,
            size: c.chamberSize,
            index: c.chamberIndex,
          ),
        ],
      ),
    );
  }
}

class _EnemyHpBar extends StatelessWidget {
  const _EnemyHpBar({
    required this.remaining,
    required this.size,
    required this.index,
  });

  final int remaining;
  final int size;
  final int index;

  @override
  Widget build(BuildContext context) {
    final t = size <= 0 ? 0.0 : remaining / size;
    return Container(
      key: const Key('enemy-hp'),
      margin: const EdgeInsets.fromLTRB(6, 0, 6, 6),
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: ReliquaryColors.oxblood.withValues(alpha: 0.28),
        border: Border.all(color: ReliquaryColors.oxblood, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ENEMY HP  /  CH $index/$size',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ReliquaryColors.cardPaper,
              fontSize: 11,
              height: 1.2,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 8,
            width: double.infinity,
            child: ColoredBox(
              color: ReliquaryColors.oxblood.withValues(alpha: 0.35),
              child: FractionallySizedBox(
                widthFactor: t.clamp(0.0, 1.0),
                alignment: Alignment.centerLeft,
                child: const ColoredBox(color: ReliquaryColors.oxblood),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchivistKnightPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = ReliquaryColors.vaultGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.miter;
    final dim = Paint()
      ..color = ReliquaryColors.goldDim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final cx = size.width * 0.42;
    final head = Offset(cx, size.height * 0.22);
    canvas.drawCircle(head, size.width * 0.11, stroke);

    final torso = Path()
      ..moveTo(cx - size.width * 0.16, size.height * 0.38)
      ..lineTo(cx + size.width * 0.16, size.height * 0.38)
      ..lineTo(cx + size.width * 0.12, size.height * 0.78)
      ..lineTo(cx - size.width * 0.12, size.height * 0.78)
      ..close();
    canvas.drawPath(torso, stroke);

    final blade = Path()
      ..moveTo(size.width * 0.72, size.height * 0.18)
      ..lineTo(size.width * 0.72, size.height * 0.82)
      ..moveTo(size.width * 0.64, size.height * 0.32)
      ..lineTo(size.width * 0.80, size.height * 0.32);
    canvas.drawPath(blade, dim);

    final seal = Path()
      ..moveTo(cx, size.height * 0.48)
      ..lineTo(cx + size.width * 0.06, size.height * 0.56)
      ..lineTo(cx, size.height * 0.64)
      ..lineTo(cx - size.width * 0.06, size.height * 0.56)
      ..close();
    canvas.drawPath(seal, dim);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RiftBeastPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = ReliquaryColors.vaultGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final dim = Paint()
      ..color = ReliquaryColors.goldDim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final cx = size.width / 2;
    final cy = size.height * 0.48;
    final body = Path()
      ..moveTo(cx, cy - size.height * 0.28)
      ..lineTo(cx + size.width * 0.28, cy)
      ..lineTo(cx, cy + size.height * 0.28)
      ..lineTo(cx - size.width * 0.28, cy)
      ..close();
    canvas.drawPath(body, stroke);

    final slash = Path()
      ..moveTo(cx - size.width * 0.08, cy - size.height * 0.12)
      ..lineTo(cx + size.width * 0.10, cy + size.height * 0.14);
    canvas.drawPath(slash, dim);

    final clawL = Path()
      ..moveTo(cx - size.width * 0.28, cy)
      ..lineTo(cx - size.width * 0.42, cy - size.height * 0.10)
      ..moveTo(cx - size.width * 0.28, cy)
      ..lineTo(cx - size.width * 0.42, cy + size.height * 0.10);
    canvas.drawPath(clawL, dim);

    final clawR = Path()
      ..moveTo(cx + size.width * 0.28, cy)
      ..lineTo(cx + size.width * 0.42, cy - size.height * 0.10)
      ..moveTo(cx + size.width * 0.28, cy)
      ..lineTo(cx + size.width * 0.42, cy + size.height * 0.10);
    canvas.drawPath(clawR, dim);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

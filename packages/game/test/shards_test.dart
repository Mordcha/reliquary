import 'package:reliquary_game/game.dart';
import 'package:test/test.dart';

void main() {
  group('shard bases', () {
    test('Again 0 / Hard 1 / Good 2 / Easy 3', () {
      expect(Ease.again.shardBase, 0);
      expect(Ease.hard.shardBase, 1);
      expect(Ease.good.shardBase, 2);
      expect(Ease.easy.shardBase, 3);
    });
  });

  group('accuracyWeight', () {
    test('floored at 0.5 when no successes', () {
      expect(accuracyWeight(goodPlusEasy: 0, ratedThisRun: 1), 0.5);
      expect(accuracyWeight(goodPlusEasy: 0, ratedThisRun: 10), 0.5);
    });

    test('zero rated uses the 0.5 floor', () {
      expect(accuracyWeight(goodPlusEasy: 0, ratedThisRun: 0), 0.5);
    });

    test('Good+Easy / rated when above the floor', () {
      expect(accuracyWeight(goodPlusEasy: 3, ratedThisRun: 4), 0.75);
      expect(accuracyWeight(goodPlusEasy: 1, ratedThisRun: 1), 1.0);
    });
  });

  group('formula base * combo * accuracyWeight', () {
    test('first Good: combo 1, weight 1 → 2 shards', () {
      expect(
        shardPayout(
          ease: Ease.good,
          combo: 1,
          goodPlusEasy: 1,
          ratedThisRun: 1,
        ),
        2.0,
      );
      expect(
        shardPayoutFloored(
          ease: Ease.good,
          combo: 1,
          goodPlusEasy: 1,
          ratedThisRun: 1,
        ),
        2,
      );
    });

    test('Again always pays 0', () {
      expect(
        shardPayout(
          ease: Ease.again,
          combo: 0,
          goodPlusEasy: 5,
          ratedThisRun: 5,
        ),
        0.0,
      );
    });

    test('Hard at combo 0 pays 0 (combo multiplier is current combo)', () {
      expect(
        shardPayout(
          ease: Ease.hard,
          combo: 0,
          goodPlusEasy: 0,
          ratedThisRun: 1,
        ),
        0.0,
      );
    });

    test('Hard at combo 4, 50% accuracy floor → 1*4*0.5 = 2', () {
      expect(
        shardPayout(
          ease: Ease.hard,
          combo: 4,
          goodPlusEasy: 0,
          ratedThisRun: 5,
        ),
        2.0,
      );
    });

    test('Easy crit at combo 3, perfect accuracy → 3*3*1 = 9', () {
      expect(
        shardPayout(
          ease: Ease.easy,
          combo: 3,
          goodPlusEasy: 3,
          ratedThisRun: 3,
        ),
        9.0,
      );
    });

    test('fractional product is floored for integer shards', () {
      // 2 * 1 * 0.5 = 1.0 already int
      expect(
        shardPayoutFloored(
          ease: Ease.good,
          combo: 1,
          goodPlusEasy: 1,
          ratedThisRun: 3,
        ),
        1,
      );
      // 1 * 1 * 0.5 = 0.5 → 0
      expect(
        shardPayoutFloored(
          ease: Ease.hard,
          combo: 1,
          goodPlusEasy: 0,
          ratedThisRun: 2,
        ),
        0,
      );
    });
  });
}

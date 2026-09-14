import 'dart:math' as math;

import 'ease.dart';

/// Locked v1 shard formula:
/// `shards += base(ease) * combo * sessionAccuracyWeight`
///
/// - base: Again 0, Hard 1, Good 2, Easy 3
/// - combo: current combo **after** this rating's combo update
/// - accuracyWeight: (Good+Easy) / rated this run, **floored at 0.5**
///   (lower bound, not integer floor). Rated count includes this card.
///
/// Combo 0 still multiplies as 0 (Again after a miss pays nothing).
/// Good/Easy increment combo before payout so the first hit pays.
double accuracyWeight({required int goodPlusEasy, required int ratedThisRun}) {
  if (ratedThisRun <= 0) return 0.5;
  return math.max(0.5, goodPlusEasy / ratedThisRun);
}

/// Exact (untruncated) shard payout for one rating.
double shardPayout({
  required Ease ease,
  required int combo,
  required int goodPlusEasy,
  required int ratedThisRun,
}) {
  final weight = accuracyWeight(
    goodPlusEasy: goodPlusEasy,
    ratedThisRun: ratedThisRun,
  );
  return ease.shardBase * combo * weight;
}

/// Integer shards granted this tick (product floored after the 0.5 weight floor).
int shardPayoutFloored({
  required Ease ease,
  required int combo,
  required int goodPlusEasy,
  required int ratedThisRun,
}) {
  return shardPayout(
    ease: ease,
    combo: combo,
    goodPlusEasy: goodPlusEasy,
    ratedThisRun: ratedThisRun,
  ).floor();
}

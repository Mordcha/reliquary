/// Card phase for the review timer.
enum CardPhase { idle, question, answer, rated }

/// Headless review timer. Default 15s question / 10s answer (brief §8).
///
/// Tick with injected [Duration] so tests do not sleep. Pause freezes elapsed.
/// Accessibility: [enabled] false means timeout never fires.
class ReviewTimer {
  ReviewTimer({
    this.questionLimit = const Duration(seconds: 15),
    this.answerLimit = const Duration(seconds: 10),
    this.enabled = true,
  });

  Duration questionLimit;
  Duration answerLimit;
  bool enabled;

  CardPhase phase = CardPhase.idle;
  Duration elapsed = Duration.zero;
  bool paused = false;
  bool timedOutThisCard = false;

  Duration get limitForPhase {
    switch (phase) {
      case CardPhase.question:
        return questionLimit;
      case CardPhase.answer:
        return answerLimit;
      case CardPhase.idle:
      case CardPhase.rated:
        return Duration.zero;
    }
  }

  Duration get remaining {
    final limit = limitForPhase;
    if (elapsed >= limit) return Duration.zero;
    return limit - elapsed;
  }

  void showQuestion() {
    phase = CardPhase.question;
    elapsed = Duration.zero;
    paused = false;
    timedOutThisCard = false;
  }

  void showAnswer({required bool fromTimeout}) {
    phase = CardPhase.answer;
    elapsed = Duration.zero;
    if (fromTimeout) timedOutThisCard = true;
  }

  void markRated() {
    phase = CardPhase.rated;
  }

  void pause() => paused = true;

  void resume() => paused = false;

  /// Advance simulated time. Returns true if this tick crossed the limit.
  bool tick(Duration dt) {
    if (!enabled || paused) return false;
    if (phase != CardPhase.question && phase != CardPhase.answer) {
      return false;
    }
    final limit = limitForPhase;
    if (elapsed >= limit) return false;
    elapsed += dt;
    if (elapsed >= limit) {
      elapsed = limit;
      timedOutThisCard = true;
      return true;
    }
    return false;
  }
}

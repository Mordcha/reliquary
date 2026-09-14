import 'package:reliquary_game/game.dart';
import 'package:test/test.dart';

void main() {
  group('ReviewTimer', () {
    test('defaults 15s question / 10s answer', () {
      final t = ReviewTimer();
      expect(t.questionLimit, const Duration(seconds: 15));
      expect(t.answerLimit, const Duration(seconds: 10));
    });

    test('tick fires at the question limit; pause freezes elapsed', () {
      final t = ReviewTimer();
      t.showQuestion();
      expect(t.tick(const Duration(seconds: 14)), isFalse);
      t.pause();
      expect(t.tick(const Duration(seconds: 10)), isFalse);
      expect(t.elapsed, const Duration(seconds: 14));
      t.resume();
      expect(t.tick(const Duration(seconds: 1)), isTrue);
      expect(t.timedOutThisCard, isTrue);
    });

    test('disabled timer never times out (accessibility)', () {
      final t = ReviewTimer(enabled: false);
      t.showQuestion();
      expect(t.tick(const Duration(seconds: 60)), isFalse);
      expect(t.timedOutThisCard, isFalse);
    });
  });

  group('hardcore auto-Again flag (G5)', () {
    test('normal timeout: HP loss, answer shown, user still rates', () {
      final s = SortieSession(hardcore: false);
      s.beginCard();
      final out = s.onTimeout();
      expect(out.answerShown, isTrue);
      expect(out.hardcoreAutoAgain, isFalse);
      expect(s.pendingHardcoreAutoAgain, isFalse);
      expect(s.hp, 9);
      expect(s.timer.phase, CardPhase.answer);
      expect(s.ratedThisRun, 0);

      final rate = s.rate(Ease.good);
      expect(rate.combo, 1);
    });

    test('hardcore timeout: HP loss, answer shown, THEN auto-Again flag', () {
      final s = SortieSession(hardcore: true);
      s.beginCard();
      expect(s.timer.phase, CardPhase.question);
      final out = s.onTimeout();
      expect(out.answerShown, isTrue);
      expect(out.hardcoreAutoAgain, isTrue);
      expect(s.pendingHardcoreAutoAgain, isTrue);
      expect(s.timer.phase, CardPhase.answer);
      expect(s.ratedThisRun, 0, reason: 'must not rate until answer is shown');

      final auto = s.rate(Ease.again);
      expect(auto.combo, 0);
      expect(s.pendingHardcoreAutoAgain, isFalse);
      expect(s.hp, 8); // timeout hit + Again hit
    });

    test(
      'hardcore timeout at 1 HP wipes; flag still set after answer shown',
      () {
        final s = SortieSession(hardcore: true);
        s.hp = 1;
        s.beginCard();
        final out = s.onTimeout();
        expect(out.wiped, isTrue);
        expect(out.answerShown, isTrue);
        expect(out.hardcoreAutoAgain, isTrue);
        expect(s.lootRarityDropped, isTrue);
      },
    );
  });
}

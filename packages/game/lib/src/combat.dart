import 'ease.dart';

/// Locked v1 combat constants. Not Anki interval math.
class CombatConfig {
  const CombatConfig({
    this.maxHp = 10,
    this.againHpLoss = 1,
    this.timeoutHpLoss = 1,
    this.questionSeconds = 15,
    this.answerSeconds = 10,
  });

  final int maxHp;
  final int againHpLoss;
  final int timeoutHpLoss;
  final int questionSeconds;
  final int answerSeconds;

  static const v1 = CombatConfig();
}

int comboAfter(Ease ease, int currentCombo) {
  if (ease == Ease.again) return 0;
  if (ease == Ease.hard) return currentCombo;
  return currentCombo + 1;
}

int hpLossForAgain(CombatConfig config) => config.againHpLoss;

int hpLossForTimeout(CombatConfig config) => config.timeoutHpLoss;

int applyHpLoss(int hp, int loss) {
  final next = hp - loss;
  return next < 0 ? 0 : next;
}

bool isWipe(int hp) => hp <= 0;

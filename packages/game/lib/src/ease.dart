/// Anki ease buttons. Values match AnkiConnect `guiAnswerCard` ease 1–4.
enum Ease {
  again(ankiEase: 1, shardBase: 0),
  hard(ankiEase: 2, shardBase: 1),
  good(ankiEase: 3, shardBase: 2),
  easy(ankiEase: 4, shardBase: 3);

  const Ease({required this.ankiEase, required this.shardBase});

  /// Anki ease integer (1 Again … 4 Easy).
  final int ankiEase;

  /// Locked shard base: Again 0 / Hard 1 / Good 2 / Easy 3.
  final int shardBase;

  bool get isSuccess => this == Ease.good || this == Ease.easy;

  static Ease? fromAnkiEase(int ease) {
    for (final value in Ease.values) {
      if (value.ankiEase == ease) return value;
    }
    return null;
  }
}

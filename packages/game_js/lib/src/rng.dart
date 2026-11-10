/// Park–Miller LCG (mul 16807, mod 2^31−1).
///
/// Stays inside the 53-bit integer range, so the Dart VM and dart2js
/// (IEEE doubles) produce the same stream. Output is in `[0, 1)`.
class ParkMillerRng {
  ParkMillerRng(int seed) : _state = _normalize(seed);

  int _state;

  static const int modulus = 2147483647;

  static int _normalize(int seed) {
    var n = seed % modulus;
    if (n <= 0) {
      n += modulus - 1;
    }
    return n;
  }

  double nextDouble() {
    _state = (16807 * _state) % modulus;
    return _state / modulus.toDouble();
  }
}

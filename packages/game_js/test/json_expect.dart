import 'package:test/test.dart';

void expectSame(Object? actual, Object? expected, String path) {
  if (actual is Map && expected is Map) {
    final actualKeys = [for (final key in actual.keys) key.toString()];
    final expectedKeys = [for (final key in expected.keys) key.toString()];
    expect(actualKeys, expectedKeys, reason: '$path keys');
    for (final key in actualKeys) {
      expectSame(actual[key], expected[key], '$path.$key');
    }
    return;
  }
  if (actual is List && expected is List) {
    expect(actual.length, expected.length, reason: '$path length');
    for (var i = 0; i < actual.length; i++) {
      expectSame(actual[i], expected[i], '$path[$i]');
    }
    return;
  }
  expect(actual, expected, reason: path);
}

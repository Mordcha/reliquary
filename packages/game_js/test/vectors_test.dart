import 'dart:convert';
import 'dart:io';

import 'package:reliquary_game/game.dart';
import 'package:reliquary_game_js/reliquary_rules.dart';
import 'package:test/test.dart';

import 'json_expect.dart';

void main() {
  final dir = Directory('../game/test_vectors');
  final files =
      dir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  test('vector files exist', () {
    expect(files, isNotEmpty);
    expect(files.length, greaterThanOrEqualTo(30));
  });

  for (final file in files) {
    final name = file.uri.pathSegments.last;
    test(name, () {
      final vector = jsonDecode(file.readAsStringSync());
      if (vector is! Map) fail('$name is not an object');
      final rawEvents = vector['events'];
      final rawStates = vector['states'];
      if (rawEvents is! List || rawStates is! List) {
        fail('$name needs events and states');
      }
      expect(rawEvents.length, rawStates.length, reason: '$name length');
      final rules = ReliquaryRules(
        seed: (vector['seed'] as num).toInt(),
        clock: DateTime.parse(vector['clock'] as String),
        lorePool: parsePool(vector['pool']),
      );
      for (var i = 0; i < rawEvents.length; i++) {
        final event = rawEvents[i];
        if (event is! Map) fail('$name event $i');
        final actual = rules.apply(Map<String, Object?>.from(event));
        final label = '$name[$i] ${event['op']}';
        checkDerived(actual, label);
        expectSame(actual, rawStates[i], label);
      }
    });
  }
}

void checkDerived(Map<String, Object?> state, String label) {
  const table = LoreDropTable();
  final mode = state['mode'];
  final peak = state['peakCombo']! as int;
  final drops = state['dropsThisSession']! as int;
  final cap = state['loreSessionCap']! as int;
  final hp = state['hp']! as int;
  final maxHp = state['maxHp']! as int;
  expect(cap, table.sessionCap(peak), reason: '$label cap');
  expect(
    state['loreQualityWeight'],
    table.qualityWeight(peak),
    reason: '$label quality',
  );
  expect(drops <= cap, isTrue, reason: '$label drops $drops cap $cap');
  expect(hp >= 0 && hp <= maxHp, isTrue, reason: '$label hp');

  final grade = state['grade'];
  final rated = state['ratedThisRun']! as int;
  final target = state['vaultLength']! as int;
  if (mode == 'deepVault') {
    if (grade == null) {
      expect(rated < target, isTrue, reason: '$label ungraded but complete');
    } else {
      final expected = gradeDeepVault(
        target: target,
        rated: rated,
        goodPlusEasy: state['goodPlusEasy']! as int,
        timeoutCount: state['timeoutCount']! as int,
        wiped: state['wiped']! as bool,
      ).letter;
      expect(grade, expected, reason: '$label grade');
    }
    expect(
      state['vaultComplete'],
      grade != null,
      reason: '$label vaultComplete',
    );
  } else {
    expect(grade, isNull, reason: '$label grade');
    expect(state['vaultComplete'], isFalse, reason: '$label vaultComplete');
  }
  expect(
    state['vaultTargetMet'],
    mode == 'deepVault' && target > 0 && rated >= target,
    reason: '$label target',
  );
  if (mode == 'siege') {
    expect(state['enemyHpRemaining'], state['bossHp'], reason: '$label enemy');
    expect(state['enemyHpMax'], state['bossMaxHp'], reason: '$label enemy max');
  } else {
    expect(
      state['enemyHpRemaining'],
      state['chamberRemaining'],
      reason: '$label enemy',
    );
    expect(
      state['enemyHpMax'],
      state['chamberSize'],
      reason: '$label enemy max',
    );
  }
}

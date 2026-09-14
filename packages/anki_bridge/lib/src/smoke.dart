import 'dart:io';

import 'actions.dart';
import 'client.dart';
import 'exceptions.dart';

/// Env for [runG1SmokeMain].
class SmokeConfig {
  const SmokeConfig({required this.deckName, required this.endpoint});

  final String deckName;
  final String endpoint;

  /// Null if [ANKI_THROW_DECK] is missing or blank.
  static SmokeConfig? fromEnvironment([Map<String, String>? env]) {
    final e = env ?? Platform.environment;
    final deck = e['ANKI_THROW_DECK']?.trim() ?? '';
    if (deck.isEmpty) return null;
    final url = e['ANKI_CONNECT_URL']?.trim() ?? '';
    return SmokeConfig(
      deckName: deck,
      endpoint: url.isEmpty ? defaultAnkiConnectEndpoint : url,
    );
  }
}

class SmokeStep {
  const SmokeStep({required this.name, required this.passed, this.detail = ''});

  final String name;
  final bool passed;
  final String detail;
}

class SmokeReport {
  const SmokeReport({
    required this.passed,
    required this.steps,
    this.failedStep,
    this.error,
  });

  final bool passed;
  final List<SmokeStep> steps;
  final String? failedStep;
  final String? error;

  int get exitCode => passed ? 0 : 1;
}

/// G1 sequence against a throwaway deck. Never scans the collection.
Future<SmokeReport> runG1Smoke({
  required AnkiConnectClient client,
  required String deckName,
  StringSink? out,
}) async {
  final log = out ?? stdout;
  final trimmed = deckName.trim();
  if (trimmed.isEmpty) {
    log.writeln('G1 smoke: FAIL');
    log.writeln(MissingThrowawayDeck.message);
    return const SmokeReport(
      passed: false,
      steps: [],
      failedStep: 'ANKI_THROW_DECK',
      error: MissingThrowawayDeck.message,
    );
  }

  log.writeln('Reliquary G1 AnkiConnect smoke');
  log.writeln('  endpoint: ${client.endpoint}');
  log.writeln('  deck:     $trimmed');

  final steps = <SmokeStep>[];

  Future<void> runStep(String name, Future<String> Function() body) async {
    log.write('[${steps.length + 1}/7] $name ... ');
    try {
      final detail = await body();
      steps.add(SmokeStep(name: name, passed: true, detail: detail));
      log.writeln('$detail  PASS');
    } on AnkiConnectException catch (e) {
      steps.add(SmokeStep(name: name, passed: false, detail: e.message));
      log.writeln('FAIL');
      log.writeln('      ${e.message}');
      rethrow;
    } on Object catch (e) {
      steps.add(SmokeStep(name: name, passed: false, detail: e.toString()));
      log.writeln('FAIL');
      log.writeln('      $e');
      rethrow;
    }
  }

  try {
    await runStep('version', () async {
      final v = await client.version();
      return v.toString();
    });

    await runStep('guiDeckReview($trimmed)', () async {
      final ok = await client.guiDeckReview(trimmed);
      if (!ok) {
        throw AnkiConnectException(
          'guiDeckReview returned false (deck missing or could not start review)',
          action: 'guiDeckReview',
        );
      }
      return 'true';
    });

    await runStep('guiShowQuestion', () async {
      final ok = await client.guiShowQuestion();
      if (!ok) {
        throw AnkiConnectException(
          'guiShowQuestion returned false (not in review)',
          action: 'guiShowQuestion',
        );
      }
      return 'true';
    });

    await runStep('guiCurrentCard', () async {
      final card = await client.guiCurrentCard();
      if (card == null) {
        throw AnkiConnectException(
          'guiCurrentCard returned null (not in review)',
          action: 'guiCurrentCard',
        );
      }
      // cardId / buttons / deck only — never HTML.
      return 'cardId=${card.cardId} buttons=${card.buttons.length} '
          'deck=${card.deckName}';
    });

    await runStep('guiShowAnswer', () async {
      final ok = await client.guiShowAnswer();
      if (!ok) {
        throw AnkiConnectException(
          'guiShowAnswer returned false (not in review)',
          action: 'guiShowAnswer',
        );
      }
      return 'true';
    });

    await runStep('guiAnswerCard(Good=${AnkiEase.good})', () async {
      final ok = await client.guiAnswerCard(AnkiEase.good);
      if (!ok) {
        throw AnkiConnectException(
          'guiAnswerCard(${AnkiEase.good}) returned false',
          action: 'guiAnswerCard',
        );
      }
      return 'true';
    });

    await runStep('guiUndo', () async {
      final ok = await client.guiUndo();
      if (!ok) {
        throw AnkiConnectException('guiUndo returned false', action: 'guiUndo');
      }
      return 'true';
    });
  } on Object catch (e) {
    final failed = steps.isEmpty ? 'start' : steps.last.name;
    log.writeln('G1 smoke: FAIL at $failed');
    return SmokeReport(
      passed: false,
      steps: List<SmokeStep>.unmodifiable(steps),
      failedStep: failed,
      error: e.toString(),
    );
  }

  log.writeln('G1 smoke: PASS (7/7)');
  return SmokeReport(passed: true, steps: List<SmokeStep>.unmodifiable(steps));
}

/// CLI entry used by `bin/smoke.dart`. Exit 2 if the throwaway deck is unset.
Future<int> runG1SmokeMain({
  Map<String, String>? env,
  StringSink? out,
  StringSink? err,
}) async {
  final log = out ?? stdout;
  final errors = err ?? stderr;
  final config = SmokeConfig.fromEnvironment(env);
  if (config == null) {
    errors.writeln('G1 smoke: FAIL');
    errors.writeln(MissingThrowawayDeck.message);
    return 2;
  }

  final client = AnkiConnectClient(endpoint: config.endpoint);
  try {
    final report = await runG1Smoke(
      client: client,
      deckName: config.deckName,
      out: log,
    );
    return report.exitCode;
  } finally {
    await client.close();
  }
}

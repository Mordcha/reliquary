import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:test/test.dart';

import 'support/mock_anki_connect.dart';

void main() {
  late MockAnkiConnect mock;
  late AnkiConnectClient client;

  setUp(() async {
    mock = MockAnkiConnect(script: g1Script());
    await mock.start();
    client = AnkiConnectClient(endpoint: mock.url);
  });

  tearDown(() async {
    await client.close();
    await mock.stop();
  });

  test('missing ANKI_THROW_DECK fails hard with exit 2 and no HTTP', () async {
    final err = StringBuffer();
    final code = await runG1SmokeMain(
      env: <String, String>{'ANKI_CONNECT_URL': mock.url},
      out: StringBuffer(),
      err: err,
    );
    expect(code, 2);
    expect(err.toString(), contains('ANKI_THROW_DECK is required'));
    expect(err.toString(), contains('will not default to a live collection'));
    expect(mock.requests, isEmpty);
  });

  test('blank ANKI_THROW_DECK is treated as missing', () async {
    final code = await runG1SmokeMain(
      env: <String, String>{
        'ANKI_THROW_DECK': '   ',
        'ANKI_CONNECT_URL': mock.url,
      },
      out: StringBuffer(),
      err: StringBuffer(),
    );
    expect(code, 2);
    expect(mock.requests, isEmpty);
  });

  test('empty deck name on runG1Smoke fails without HTTP', () async {
    final out = StringBuffer();
    final report = await runG1Smoke(client: client, deckName: '', out: out);
    expect(report.passed, isFalse);
    expect(report.failedStep, 'ANKI_THROW_DECK');
    expect(mock.requests, isEmpty);
  });

  test('full G1 sequence against mock HTTP', () async {
    final out = StringBuffer();
    final report = await runG1Smoke(
      client: client,
      deckName: 'ReliquaryThrow',
      out: out,
    );
    expect(report.passed, isTrue);
    expect(report.steps, hasLength(7));
    expect(mock.actions, [
      'version',
      'guiDeckReview',
      'guiShowQuestion',
      'guiCurrentCard',
      'guiShowAnswer',
      'guiAnswerCard',
      'guiUndo',
    ]);
    expect(mock.actions, isNot(contains('findNotes')));
    expect(mock.actions, isNot(contains('cardsInfo')));
    expect(mock.actions, isNot(contains('deckNames')));
    expect(mock.actions, isNot(contains('guiStartCardTimer')));

    final reviewParams = asJsonMap(mock.requests[1]['params']);
    expect(reviewParams['name'], 'ReliquaryThrow');
    final easeParams = asJsonMap(mock.requests[5]['params']);
    expect(easeParams['ease'], 3);

    final printed = out.toString();
    expect(printed, contains('G1 smoke: PASS (7/7)'));
    expect(printed, contains('cardId=1498938915662'));
    expect(printed, isNot(contains('FRONT_HTML')));
    expect(printed, isNot(contains('BACK_HTML')));
    expect(printed, isNot(contains('secret-front')));
  });

  test('runG1SmokeMain uses ANKI_CONNECT_URL and ANKI_THROW_DECK', () async {
    final out = StringBuffer();
    final code = await runG1SmokeMain(
      env: <String, String>{
        'ANKI_THROW_DECK': 'ReliquaryThrow',
        'ANKI_CONNECT_URL': mock.url,
      },
      out: out,
      err: StringBuffer(),
    );
    expect(code, 0);
    expect(out.toString(), contains('G1 smoke: PASS'));
  });

  test('guiDeckReview false fails the smoke', () async {
    mock.script['guiDeckReview'] = false;
    final out = StringBuffer();
    final report = await runG1Smoke(
      client: client,
      deckName: 'ReliquaryThrow',
      out: out,
    );
    expect(report.passed, isFalse);
    expect(report.failedStep, 'guiDeckReview(ReliquaryThrow)');
    expect(out.toString(), contains('G1 smoke: FAIL at guiDeckReview'));
    expect(mock.actions, ['version', 'guiDeckReview']);
  });

  test('error on guiAnswerCard stops before guiUndo', () async {
    mock.onRequest = (req) {
      if (req['action'] == 'guiAnswerCard') {
        return <String, Object?>{
          'result': null,
          'error': 'not in answer state',
        };
      }
      final action = req['action']! as String;
      return <String, Object?>{'result': mock.script[action], 'error': null};
    };
    final report = await runG1Smoke(
      client: client,
      deckName: 'ReliquaryThrow',
      out: StringBuffer(),
    );
    expect(report.passed, isFalse);
    expect(report.failedStep, 'guiAnswerCard(Good=3)');
    expect(mock.actions, isNot(contains('guiUndo')));
  });

  test('SmokeConfig defaults URL when ANKI_CONNECT_URL is unset', () {
    final config = SmokeConfig.fromEnvironment(<String, String>{
      'ANKI_THROW_DECK': 'Throw',
    });
    expect(config, isNotNull);
    expect(config!.endpoint, defaultAnkiConnectEndpoint);
    expect(config.deckName, 'Throw');
  });
}

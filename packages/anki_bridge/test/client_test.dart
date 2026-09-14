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

  test('version sends action+version 6 and parses int result', () async {
    expect(await client.version(), 6);
    expect(mock.requests, hasLength(1));
    expect(mock.requests.single['action'], 'version');
    expect(mock.requests.single['version'], 6);
    expect(mock.requests.single.containsKey('params'), isFalse);
    expect(mock.lastContentLength, greaterThan(0));
    expect(mock.lastContentLength, mock.lastBodyBytes);
  });

  test('apiVersion-only greeting is not treated as version success', () async {
    mock.rawBody = '{"apiVersion": "AnkiConnect v.6"}';
    await expectLater(
      client.version(),
      throwsA(
        isA<AnkiConnectException>()
            .having((e) => e.action, 'action', 'version')
            .having(
              (e) => e.message,
              'message',
              allOf(contains('apiVersion'), contains('greeting')),
            ),
      ),
    );
  });

  test('guiDeckReview sends params.name', () async {
    expect(await client.guiDeckReview('ReliquaryThrow'), isTrue);
    expect(mock.requests.single['action'], 'guiDeckReview');
    final params = asJsonMap(mock.requests.single['params']);
    expect(params['name'], 'ReliquaryThrow');
  });

  test(
    'guiShowQuestion / guiShowAnswer / guiUndo / guiStartCardTimer',
    () async {
      expect(await client.guiShowQuestion(), isTrue);
      expect(await client.guiShowAnswer(), isTrue);
      expect(await client.guiUndo(), isTrue);
      expect(await client.guiStartCardTimer(), isTrue);
      expect(mock.actions, [
        'guiShowQuestion',
        'guiShowAnswer',
        'guiUndo',
        'guiStartCardTimer',
      ]);
    },
  );

  test('guiAnswerCard sends ease; Good is 3', () async {
    expect(await client.guiAnswerCard(AnkiEase.good), isTrue);
    final params = asJsonMap(mock.requests.single['params']);
    expect(params['ease'], 3);
    expect(AnkiEase.good, 3);
  });

  test('guiAnswerCard rejects ease outside 1–4 without HTTP', () async {
    await expectLater(
      () => client.guiAnswerCard(0),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      () => client.guiAnswerCard(5),
      throwsA(isA<ArgumentError>()),
    );
    expect(mock.requests, isEmpty);
  });

  test(
    'guiCurrentCard parses 4-button card without requiring nextReviews',
    () async {
      final card = await client.guiCurrentCard();
      expect(card, isNotNull);
      expect(card!.cardId, 1498938915662);
      expect(card.deckName, 'ReliquaryThrow');
      expect(card.buttons, [1, 2, 3, 4]);
      expect(card.hasFourButtons, isTrue);
      expect(card.fields['Front']!.order, 0);
      expect(card.toString(), contains('cardId: 1498938915662'));
      expect(card.toString(), isNot(contains('FRONT_HTML')));
    },
  );

  test('guiCurrentCard parses 3-button decks', () async {
    mock.script['guiCurrentCard'] = sampleCurrentCard(
      buttons: const <int>[1, 2, 3],
    );
    final card = await client.guiCurrentCard();
    expect(card!.buttons, [1, 2, 3]);
    expect(card.hasFourButtons, isFalse);
  });

  test('guiCurrentCard null result is not-in-review', () async {
    mock.script['guiCurrentCard'] = null;
    expect(await client.guiCurrentCard(), isNull);
  });

  test('non-null error field throws AnkiConnectException', () async {
    mock.onRequest = (_) => <String, Object?>{
      'result': null,
      'error': 'deck was not found: ReliquaryThrow',
    };
    await expectLater(
      client.guiDeckReview('ReliquaryThrow'),
      throwsA(
        isA<AnkiConnectException>()
            .having((e) => e.message, 'message', contains('deck was not found'))
            .having((e) => e.action, 'action', 'guiDeckReview'),
      ),
    );
  });

  test('HTTP non-2xx throws with status', () async {
    mock.statusCode = 500;
    mock.rawBody = 'internal';
    await expectLater(
      client.version(),
      throwsA(
        isA<AnkiConnectException>().having(
          (e) => e.statusCode,
          'statusCode',
          500,
        ),
      ),
    );
  });

  test('malformed JSON throws', () async {
    mock.rawBody = 'not-json';
    await expectLater(
      client.version(),
      throwsA(
        isA<AnkiConnectException>().having(
          (e) => e.message,
          'message',
          contains('non-JSON'),
        ),
      ),
    );
  });

  test('connection refused includes install hint', () async {
    await mock.stop();
    final dead = AnkiConnectClient(
      endpoint: 'http://127.0.0.1:1',
      timeout: const Duration(milliseconds: 200),
    );
    addTearDown(dead.close);
    await expectLater(
      dead.version(),
      throwsA(
        isA<AnkiConnectException>().having(
          (e) => e.message,
          'message',
          allOf(
            anyOf(contains('not reachable'), contains('timed out')),
            contains(ankiConnectAddonCode),
          ),
        ),
      ),
    );
  });

  test('not at top of queue is AnkiQueueMismatchException', () async {
    mock.script['guiAnswerCard'] = true;
    mock.onRequest = (req) {
      if (req['action'] == 'guiAnswerCard') {
        return <String, Object?>{
          'result': null,
          'error': 'InvalidInput: not at top of queue',
        };
      }
      return null;
    };
    await expectLater(
      client.guiAnswerCard(3),
      throwsA(
        isA<AnkiQueueMismatchException>().having(
          (e) => e.message,
          'message',
          contains('not at top of queue'),
        ),
      ),
    );
  });

  test('hung AnkiConnect POST is Anki busy, then client recovers', () async {
    mock.hangForever = true;
    final slow = AnkiConnectClient(
      endpoint: mock.url,
      timeout: const Duration(milliseconds: 200),
    );
    addTearDown(slow.close);
    await expectLater(
      slow.version(),
      throwsA(
        isA<AnkiBusyException>().having(
          (e) => e.message,
          'message',
          contains('Anki busy'),
        ),
      ),
    );
    mock.hangForever = false;
    expect(await slow.version(), 6);
  });

  test('optional apiKey is sent at top level', () async {
    await client.close();
    client = AnkiConnectClient(endpoint: mock.url, apiKey: 'secret');
    await client.version();
    expect(mock.requests.single['key'], 'secret');
  });

  test('invoke is JSON-RPC and does not list decks', () async {
    await client.version();
    await client.guiDeckReview('ReliquaryThrow');
    expect(mock.actions, isNot(contains('deckNames')));
    expect(mock.actions, isNot(contains('deckNamesAndIds')));
    expect(mock.actions, isNot(contains('findNotes')));
    expect(mock.actions, isNot(contains('cardsInfo')));
  });
}

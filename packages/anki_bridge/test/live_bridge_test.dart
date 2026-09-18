import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:test/test.dart';

import 'support/mock_anki_connect.dart';

void main() {
  group('ReliquaryAnkiLaunch', () {
    test('default / unset flag is FakeAnki, not live', () {
      final launch = ReliquaryAnkiLaunch.fromEnvironment(
        const <String, String>{},
      );
      expect(launch.live, isFalse);
      expect(launch.deckName, reliquarySmokeDeckName);
      final bridge = launch.openBridge();
      expect(bridge, isA<FakeAnkiBridge>());
      expect(bridge, isNot(isA<LiveAnkiReviewBridge>()));
    });

    test('RELIQUARY_ANKI other than live stays FakeAnki', () {
      final launch = ReliquaryAnkiLaunch.fromEnvironment(const <String, String>{
        'RELIQUARY_ANKI': 'fake',
        'ANKI_THROW_DECK': 'Reliquary::_smoke',
      });
      expect(launch.live, isFalse);
      expect(launch.openBridge(), isA<FakeAnkiBridge>());
    });

    test('live without ANKI_THROW_DECK refuses to start', () {
      expect(
        () => ReliquaryAnkiLaunch.fromEnvironment(const <String, String>{
          'RELIQUARY_ANKI': 'live',
        }),
        throwsA(isA<MissingThrowawayDeck>()),
      );
      expect(
        () => ReliquaryAnkiLaunch.fromEnvironment(const <String, String>{
          'RELIQUARY_ANKI': 'live',
          'ANKI_THROW_DECK': '   ',
        }),
        throwsA(isA<MissingThrowawayDeck>()),
      );
    });

    test('live plus throwaway constructs LiveAnkiReviewBridge', () {
      final launch = ReliquaryAnkiLaunch.fromEnvironment(const <String, String>{
        'RELIQUARY_ANKI': 'live',
        'ANKI_THROW_DECK': 'Reliquary::_smoke',
        'ANKI_CONNECT_URL': 'http://127.0.0.1:8765',
      });
      expect(launch.live, isTrue);
      expect(launch.deckName, 'Reliquary::_smoke');
      expect(launch.endpoint, 'http://127.0.0.1:8765');
      final client = AnkiConnectClient(endpoint: 'http://127.0.0.1:1');
      addTearDown(client.close);
      final bridge = launch.openBridge(client: client);
      expect(bridge, isA<LiveAnkiReviewBridge>());
      expect(
        (bridge as LiveAnkiReviewBridge).throwawayDeck,
        'Reliquary::_smoke',
      );
    });
  });

  group('LiveAnkiReviewBridge', () {
    test('blank throwawayDeck refuses construction', () {
      expect(
        () => LiveAnkiReviewBridge(throwawayDeck: '  '),
        throwsA(isA<MissingThrowawayDeck>()),
      );
    });

    test('startDeckReview refuses a different deck with no HTTP', () async {
      final mock = MockAnkiConnect(script: g1Script());
      await mock.start();
      addTearDown(mock.stop);
      final client = AnkiConnectClient(endpoint: mock.url);
      addTearDown(client.close);
      final live = LiveAnkiReviewBridge(
        throwawayDeck: 'Reliquary::_smoke',
        client: client,
        reviewSettle: Duration.zero,
        reviewRetries: const [Duration.zero],
      );
      await expectLater(
        live.startDeckReview('Default'),
        throwsA(
          isA<AnkiConnectException>().having(
            (e) => e.message,
            'message',
            allOf(contains('Default'), contains('Reliquary::_smoke')),
          ),
        ),
      );
      expect(mock.actions, isEmpty);
      expect(mock.actions, isNot(contains('deckNames')));
      expect(mock.actions, isNot(contains('findNotes')));
      expect(mock.actions, isNot(contains('cardsInfo')));
    });

    test(
      'attach when already reviewing throwaway skips guiDeckReview',
      () async {
        final mock = MockAnkiConnect(
          script: g1Script(deckName: 'Reliquary::_smoke'),
        );
        await mock.start();
        addTearDown(mock.stop);
        final client = AnkiConnectClient(endpoint: mock.url);
        addTearDown(client.close);
        final live = LiveAnkiReviewBridge(
          throwawayDeck: 'Reliquary::_smoke',
          client: client,
          reviewRetries: const [Duration.zero],
        );
        expect(await live.startDeckReview('Reliquary::_smoke'), isTrue);
        expect(mock.actions, isNot(contains('guiDeckReview')));
        expect(mock.actions, contains('guiReviewActive'));
        expect(mock.actions, contains('guiCurrentCard'));
        expect(mock.actions, isNot(contains('findNotes')));
      },
    );

    test('guiDeckReview once then poll; never loops guiDeckReview', () async {
      var entered = false;
      final mock = MockAnkiConnect(
        script: g1Script(deckName: 'Reliquary::_smoke')
          ..['guiReviewActive'] = false
          ..['guiCurrentCard'] = null,
      );
      mock.onRequest = (req) {
        final action = req['action']?.toString() ?? '';
        if (action == 'guiDeckReview') {
          entered = true;
          return <String, Object?>{'result': true, 'error': null};
        }
        if (action == 'guiReviewActive') {
          return <String, Object?>{'result': entered, 'error': null};
        }
        if (action == 'guiCurrentCard') {
          if (!entered) {
            return <String, Object?>{'result': null, 'error': null};
          }
          return <String, Object?>{
            'result': sampleCurrentCard(deckName: 'Reliquary::_smoke'),
            'error': null,
          };
        }
        return null;
      };
      await mock.start();
      addTearDown(mock.stop);
      final client = AnkiConnectClient(endpoint: mock.url);
      addTearDown(client.close);
      final live = LiveAnkiReviewBridge(
        throwawayDeck: 'Reliquary::_smoke',
        client: client,
        reviewRetries: const [Duration.zero],
      );
      expect(await live.startDeckReview('Reliquary::_smoke'), isTrue);
      expect(mock.actions.where((a) => a == 'guiDeckReview'), hasLength(1));
      expect(mock.actions, isNot(contains('guiDeckOverview')));
      expect(mock.actions, isNot(contains('guiDeckBrowser')));
    });

    test('live settle polls are 400 then 800 then 1600ms', () {
      expect(liveReviewRetries, [
        const Duration(milliseconds: 400),
        const Duration(milliseconds: 800),
        const Duration(milliseconds: 1600),
      ]);
      final client = AnkiConnectClient(endpoint: 'http://127.0.0.1:1');
      addTearDown(client.close);
      expect(
        LiveAnkiReviewBridge(
          throwawayDeck: 'Reliquary::_smoke',
          client: client,
        ).reviewRetries,
        liveReviewRetries,
      );
    });

    test('failed enter does not call guiDeckReview again', () async {
      final mock = MockAnkiConnect(
        script: g1Script(deckName: 'Reliquary::_smoke')
          ..['guiReviewActive'] = false
          ..['guiCurrentCard'] = null,
      );
      await mock.start();
      addTearDown(mock.stop);
      final client = AnkiConnectClient(endpoint: mock.url);
      addTearDown(client.close);
      final live = LiveAnkiReviewBridge(
        throwawayDeck: 'Reliquary::_smoke',
        client: client,
        reviewRetries: const [Duration.zero, Duration.zero, Duration.zero],
      );
      await expectLater(
        live.startDeckReview('Reliquary::_smoke'),
        throwsA(
          isA<AnkiConnectException>().having(
            (e) => e.message,
            'message',
            'Review not active — Study Now on Reliquary::_smoke',
          ),
        ),
      );
      expect(mock.actions.where((a) => a == 'guiDeckReview'), hasLength(1));
      expect(
        mock.actions.where((a) => a == 'guiShowQuestion'),
        hasLength(3),
        reason: 'three settle polls, still one guiDeckReview',
      );
    });

    test('stale other-deck card is not an attach', () async {
      final mock = MockAnkiConnect(
        script: g1Script(deckName: 'Default')..['guiReviewActive'] = true,
      );
      await mock.start();
      addTearDown(mock.stop);
      final client = AnkiConnectClient(endpoint: mock.url);
      addTearDown(client.close);
      final live = LiveAnkiReviewBridge(
        throwawayDeck: 'Reliquary::_smoke',
        client: client,
        reviewRetries: const [Duration.zero],
      );
      await expectLater(
        live.startDeckReview('Reliquary::_smoke'),
        throwsA(isA<AnkiConnectException>()),
      );
      expect(mock.actions, contains('guiDeckReview'));
    });

    test('poll after enter until guiCurrentCard is non-null', () async {
      var entered = false;
      var cardsAfterEnter = 0;
      final mock = MockAnkiConnect(
        script: g1Script(deckName: 'Reliquary::_smoke')
          ..['guiReviewActive'] = false
          ..['guiCurrentCard'] = null,
      );
      mock.onRequest = (req) {
        final action = req['action']?.toString() ?? '';
        if (action == 'guiDeckReview') {
          entered = true;
          return <String, Object?>{'result': true, 'error': null};
        }
        if (action == 'guiReviewActive') {
          return <String, Object?>{'result': entered, 'error': null};
        }
        if (action == 'guiCurrentCard') {
          if (!entered) {
            return <String, Object?>{'result': null, 'error': null};
          }
          cardsAfterEnter += 1;
          if (cardsAfterEnter < 2) {
            return <String, Object?>{'result': null, 'error': null};
          }
          return <String, Object?>{
            'result': sampleCurrentCard(deckName: 'Reliquary::_smoke'),
            'error': null,
          };
        }
        return null;
      };
      await mock.start();
      addTearDown(mock.stop);
      final client = AnkiConnectClient(endpoint: mock.url);
      addTearDown(client.close);
      final live = LiveAnkiReviewBridge(
        throwawayDeck: 'Reliquary::_smoke',
        client: client,
        reviewRetries: const [Duration.zero, Duration.zero],
      );
      expect(await live.startDeckReview('Reliquary::_smoke'), isTrue);
      expect(mock.actions.where((a) => a == 'guiDeckReview'), hasLength(1));
      expect(cardsAfterEnter, 2);
    });

    test('answerCard does not rate when Anki cardId differs', () async {
      final mock = MockAnkiConnect(
        script: g1Script(deckName: 'Reliquary::_smoke'),
      );
      await mock.start();
      addTearDown(mock.stop);
      final client = AnkiConnectClient(endpoint: mock.url);
      addTearDown(client.close);
      final live = LiveAnkiReviewBridge(
        throwawayDeck: 'Reliquary::_smoke',
        client: client,
        reviewRetries: const [Duration.zero],
      );
      expect(await live.startDeckReview('Reliquary::_smoke'), isTrue);
      mock.actions.clear();
      expect(await live.answerCard(3, expectedCardId: 1), isFalse);
      expect(mock.actions, isNot(contains('guiAnswerCard')));
      expect(mock.actions, isNot(contains('guiDeckReview')));
    });

    test('guiAnswerCard InvalidInput is queue mismatch, not retried', () async {
      final mock = MockAnkiConnect(
        script: g1Script(deckName: 'Reliquary::_smoke'),
      );
      mock.onRequest = (req) {
        if (req['action'] == 'guiAnswerCard') {
          return <String, Object?>{
            'result': null,
            'error': 'InvalidInput: not at top of queue',
          };
        }
        return null;
      };
      await mock.start();
      addTearDown(mock.stop);
      final client = AnkiConnectClient(endpoint: mock.url);
      addTearDown(client.close);
      final live = LiveAnkiReviewBridge(
        throwawayDeck: 'Reliquary::_smoke',
        client: client,
        reviewRetries: const [Duration.zero],
      );
      await live.startDeckReview('Reliquary::_smoke');
      final shown = await live.currentCard();
      await expectLater(
        live.answerCard(3, expectedCardId: shown!.cardId),
        throwsA(
          isA<AnkiQueueMismatchException>().having(
            (e) => e.message,
            'message',
            contains('not at top of queue'),
          ),
        ),
      );
      expect(
        mock.actions.where((a) => a == 'guiAnswerCard'),
        hasLength(1),
        reason: 'do not retry-spam while Anki may have a modal',
      );
    });

    test('undo after grey does not call guiDeckReview', () async {
      final mock = MockAnkiConnect(
        script: g1Script(deckName: 'Reliquary::_smoke'),
      );
      await mock.start();
      addTearDown(mock.stop);
      final client = AnkiConnectClient(endpoint: mock.url);
      addTearDown(client.close);
      final live = LiveAnkiReviewBridge(
        throwawayDeck: 'Reliquary::_smoke',
        client: client,
        reviewRetries: const [Duration.zero],
      );
      await live.startDeckReview('Reliquary::_smoke');
      mock.actions.clear();
      mock.script['guiCurrentCard'] = null;
      mock.script['guiReviewActive'] = false;
      expect(await live.undo(), isTrue);
      expect(mock.actions, ['guiUndo']);
      expect(mock.actions, isNot(contains('guiDeckReview')));
    });
  });
}

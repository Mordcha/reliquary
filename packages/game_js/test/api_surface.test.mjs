import path from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';
import assert from 'node:assert/strict';

import { loadRules } from './load_rules.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const api = loadRules(path.resolve(here, '../build/reliquary_rules.js'));

test('named HUD methods match apply()', () => {
  const options = JSON.stringify({
    seed: 1,
    clock: '2026-11-09T00:00:00.000Z',
    pool: [{ id: '001', depth: 1 }],
  });
  const named = api.create(options);
  const dispatched = api.create(options);
  assert.equal(api.version, '0.1.0');
  assert.equal(named.version, '0.1.0');

  const startOptions = JSON.stringify({
    chamberSize: 1,
    vaultLength: 50,
    cachedOverdue: 4,
  });
  assert.deepStrictEqual(
    JSON.parse(named.startSortie('siege', true, startOptions)),
    JSON.parse(
      dispatched.apply(
        JSON.stringify({
          op: 'start',
          mode: 'siege',
          hardcore: true,
          chamberSize: 1,
          vaultLength: 50,
          cachedOverdue: 4,
        }),
      ),
    ),
  );

  function same(leftJson, rightJson) {
    assert.deepStrictEqual(JSON.parse(leftJson), JSON.parse(rightJson));
  }

  same(
    named.onQuestionShown(),
    dispatched.apply(JSON.stringify({ op: 'question' })),
  );
  same(named.onAnswerShown(), dispatched.apply(JSON.stringify({ op: 'answer' })));

  const tickNamed = named.tick(1000);
  const tickDispatched = dispatched.apply(JSON.stringify({ op: 'tick', ms: 1000 }));
  assert.equal(tickNamed, false);
  assert.equal(JSON.parse(tickDispatched).lastEvent.timerFired, false);
  same(named.snapshot(), tickDispatched);

  same(named.onPause(), dispatched.apply(JSON.stringify({ op: 'pause' })));
  const pausedTick = named.tick(99999);
  const pausedDispatched = dispatched.apply(
    JSON.stringify({ op: 'tick', ms: 99999 }),
  );
  assert.equal(pausedTick, false);
  assert.equal(JSON.parse(pausedDispatched).lastEvent.timerFired, false);
  same(named.snapshot(), pausedDispatched);

  same(named.onResume(), dispatched.apply(JSON.stringify({ op: 'resume' })));
  same(named.onTimeout(), dispatched.apply(JSON.stringify({ op: 'timeout' })));
  same(named.onRate(1), dispatched.apply(JSON.stringify({ op: 'rate', ease: 1 })));
  same(named.onUndo(), dispatched.apply(JSON.stringify({ op: 'undo' })));
  same(
    named.finalizeVault(),
    dispatched.apply(JSON.stringify({ op: 'finalize' })),
  );

  const saved = named.save();
  const savedToo = dispatched.save();
  assert.equal(saved, savedToo);
  const parsed = JSON.parse(saved);
  assert.equal(parsed.version, 1);
  assert.equal(parsed.rulesVersion, '0.1.0');
  assert.equal(typeof parsed.walletShards, 'number');
  assert.ok(Array.isArray(parsed.lore));
  assert.equal(typeof parsed.settings.hardcore, 'boolean');
  same(named.load(saved), dispatched.load(savedToo));
});

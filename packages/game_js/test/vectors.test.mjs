import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';
import assert from 'node:assert/strict';

import { loadRules } from './load_rules.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const vectorDir = path.resolve(here, '../../game/test_vectors');
const bundle = path.resolve(here, '../build/reliquary_rules.js');
const api = loadRules(bundle);

const files = fs
  .readdirSync(vectorDir)
  .filter((name) => name.endsWith('.json'))
  .sort();

test('vector count', () => {
  assert.ok(files.length >= 30, `expected at least 30 vectors, got ${files.length}`);
});

for (const file of files) {
  test(file, () => {
    const vector = JSON.parse(fs.readFileSync(path.join(vectorDir, file), 'utf8'));
    assert.equal(vector.events.length, vector.states.length);
    const rules = api.create(
      JSON.stringify({
        seed: vector.seed,
        clock: vector.clock,
        pool: vector.pool,
      }),
    );
    vector.events.forEach((event, index) => {
      const actual = JSON.parse(rules.apply(JSON.stringify(event)));
      assert.deepStrictEqual(
        actual,
        vector.states[index],
        `${file}[${index}] ${event.op}`,
      );
    });
  });
}

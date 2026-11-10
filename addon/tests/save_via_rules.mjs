import path from "node:path";
import { fileURLToPath } from "node:url";

import { loadRules } from "../../packages/game_js/test/load_rules.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const api = loadRules(path.join(root, "packages/game_js/build/reliquary_rules.js"));
const rules = api.create(
  JSON.stringify({
    seed: 1,
    clock: "2026-11-09T00:00:00.000Z",
    pool: [
      { id: "001", depth: 1 },
      { id: "002", depth: 1 },
    ],
  }),
);
rules.startSortie(
  "patrol",
  false,
  JSON.stringify({ questionSeconds: 15, answerSeconds: 10, timerEnabled: true, chamberSize: 1 }),
);
rules.onQuestionShown();
rules.onAnswerShown();
rules.onRate(3);
process.stdout.write(rules.save());

import 'package:reliquary_game/game.dart';

/// Locked copy from data/lore/batch_01.json — do not rewrite.
const loreFixtureJson = '''
{
  "entries": [
    {
      "id": "001",
      "cat": "RELIQUARY//A//001 of ??",
      "type": "seal",
      "title": "First Seal, Still Warm",
      "depth": 1,
      "body": "The wax is empire-gold and has never fully cooled. Around the rim, a prayer filed as a regulation: *What is due must be met. What is met may sleep.* Under the wax, a second impression — smaller, older, not imperial. It looks like a tooth.",
      "aftertaste": "Someone sealed this from the inside."
    },
    {
      "id": "002",
      "cat": "BESTIARY//UNBOUND//014",
      "type": "bestiary",
      "title": "Palimpsest Moth",
      "depth": 1,
      "body": "Wings written over wings. Each layer is a name that almost fits the thing you just reviewed. If you hold still, it lands on the card and tries to feed on the blank. Knights who let it finish report the answer arriving a day late and in the wrong mouth. Do not file under “harmless.” Harmless is how it starts.",
      "aftertaste": "It prefers cards you were sure you knew."
    },
    {
      "id": "021",
      "cat": "BESTIARY//SUSPEND//008",
      "type": "bestiary",
      "title": "Suspended Choir",
      "depth": 2,
      "body": "Voices held on a shelf until a person is ready. They practice harmony without lyrics. When released they remember every hour they were muted and spend it in one sitting. Do not confuse mercy with deletion. The choir is still counting.",
      "aftertaste": "Suspended cards are not dead. The setting agrees."
    }
  ]
}
''';

LoreCatalog loreFixtureCatalog() => LoreCatalog.parse(loreFixtureJson);

# Reliquary — your machine, tonight

AnkiConnect answered. That is step zero, not G1.

## What the screenshot means

Browser GET → `{"apiVersion": "AnkiConnect v.6"}` means:

- Anki is open
- Add-on 2055492159 is loaded
- Something on that host is accepting HTTP

It does **not** mean Reliquary rated a card. The smoke is seven POSTs: version → open deck → question → current card → answer → rate Good → undo.

## Confirm the deck name

In Anki the throwaway deck must be exactly:

```
Reliquary::_smoke
```

(`::` is a child deck. Spelling and underscores matter.)  
A handful of cards. Not the 150k backlog.

## Confirm JSON-RPC (Terminal on the Anki machine)

```sh
curl -s http://127.0.0.1:8765 \
  -H 'Content-Type: application/json' \
  -d '{"action":"version","version":6}'
```

Expect a number (usually `6`), not the browser GET string.

Optional — prove the deck exists without starting review:

```sh
curl -s http://127.0.0.1:8765 \
  -H 'Content-Type: application/json' \
  -d '{"action":"deckNames","version":6}'
```

You should see `Reliquary::_smoke` in the list. This command is fine **for you**. Bots are forbidden from calling `deckNames` so they cannot wander into the live collection.

Do **not** run `guiDeckReview` / `guiAnswerCard` from curl on any real deck.

## If you used a LAN IP in the browser

Default AnkiConnect only binds localhost. If a LAN IP worked, webBindAddress was changed.

- Fine for tonight on a trusted network
- Before Reliquary goes live daily: set an AnkiConnect API key, do not leave 8765 open to the house
- Tell Chief the exact URL (`http://127.0.0.1:8765` vs `http://192.168.x.x:8765`) when the meter resets

## When bots return

Paste / point them at `docs/NEXT_SLICE_LIVE_ANKI.md`.  
One slice: smoke 7/7 on this deck → live bridge behind a flag → real card webview. FakeAnki stays the default.

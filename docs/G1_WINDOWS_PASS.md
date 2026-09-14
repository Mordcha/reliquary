# Reliquary G1 — PASS on operator Windows (2026-09-13)

**Do not re-run deck creation. Do not re-research AnkiConnect.**

```
Reliquary G1 AnkiConnect smoke
  endpoint: http://127.0.0.1:8765
  deck:     Reliquary::_smoke
[1/7] version ... 6  PASS
[2/7] guiDeckReview(Reliquary::_smoke) ... true  PASS
[3/7] guiShowQuestion ... true  PASS
[4/7] guiCurrentCard ... cardId=1789340134254 buttons=4 deck=Reliquary::_smoke  PASS
[5/7] guiShowAnswer ... true  PASS
[6/7] guiAnswerCard(Good=3) ... true  PASS
[7/7] guiUndo ... true  PASS
G1 smoke: PASS (7/7)
```

Host: Windows `C:\Users\dalli`. Anki 2.1+ / AnkiConnect v6. Throwaway deck only.

## Client patches that made this pass (merge into `packages/anki_bridge`)

In `lib/src/client.dart` `invoke()`:

1. Set `request.contentLength` and `request.add(utf8.encode(body))` — do not `write()` a string with no length. Empty body made AnkiConnect return `{"apiVersion":"AnkiConnect v.6"}` and version parsed as Null.
2. `request.persistentConnection = false` — AnkiConnect closes the socket; keep-alive caused `Write failed` on step 2.

Optional: 400ms delay after `guiDeckReview` before `guiShowQuestion` if Qt has not entered review yet (`lib/src/smoke.dart`). Needed once when the deck had just gained cards.

## Still not done

- Live `LiveAnkiReviewBridge` in `apps/client` (flagged; FakeAnki stays default)
- Real Anki HTML webview
- Flutter **Windows** runner (repo is Linux desktop)
- 150k collection — still forbidden for this client

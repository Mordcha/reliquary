/* Reviewer HUD. Numbers come from ReliquaryRules. This file does not rate a card. */
(function () {
  var BUTTONS = [
    { ease: 1, verb: "MISS", anki: "Again", id: "rate-miss" },
    { ease: 2, verb: "GLANCE", anki: "Hard", id: "rate-glance" },
    { ease: 3, verb: "STRIKE", anki: "Good", id: "rate-strike" },
    { ease: 4, verb: "CRIT", anki: "Easy", id: "rate-crit" },
  ];

  var hud = {
    rules: null,
    eases: [1, 2, 3, 4],
    leech: false,
    typeIn: null,
    due: null,
    paused: false,
    timerEnabled: true,
    pauseKey: "Escape",
    reduceMotion: false,
    shield: 0,
    allowlist: ["Reliquary::_smoke"],
    settings: defaultSettings(),
    lastSave: null,
    error: "",
    ended: false,
    asleep: false,
    dayChanges: 0,
    onLore: null,
    _booted: false,
  };

  function defaultSettings() {
    return {
      questionSeconds: 15,
      answerSeconds: 10,
      hardcore: false,
      lastDeck: "Reliquary::_smoke",
      reduceMotion: false,
      lastMode: "patrol",
      lastVaultLength: 50,
      dailyShieldCharges: 0,
    };
  }

  function boot(options) {
    options = options || {};
    if (!window.ReliquaryRules || typeof window.ReliquaryRules.create !== "function") {
      throw new Error("ReliquaryRules is not loaded");
    }
    var loaded = null;
    if (options.load) loaded = JSON.parse(options.load);
    var settings = loaded && loaded.settings ? loaded.settings : {};
    var addon = loaded && loaded.addon ? loaded.addon : {};
    hud.timerEnabled = addon.timerEnabled !== false;
    hud.pauseKey = addon.pauseKey || "Escape";
    hud.settings = Object.assign(defaultSettings(), settings);
    hud.reduceMotion = hud.settings.reduceMotion === true;
    hud.shield = hud.settings.dailyShieldCharges || 0;
    if (options.allowlist) hud.allowlist = options.allowlist.slice();
    hud.rules = window.ReliquaryRules.create(
      JSON.stringify({
        seed: options.seed == null ? 1 : options.seed,
        clock: options.clock || "2026-11-09T00:00:00.000Z",
        pool: options.pool || [],
      }),
    );
    var startOptions = { timerEnabled: hud.timerEnabled };
    if (hud.settings.questionSeconds) startOptions.questionSeconds = hud.settings.questionSeconds;
    if (hud.settings.answerSeconds) startOptions.answerSeconds = hud.settings.answerSeconds;
    if (options.chamberSize) startOptions.chamberSize = options.chamberSize;
    if (options.cachedOverdue != null) startOptions.cachedOverdue = options.cachedOverdue;
    if (options.vaultLength) startOptions.vaultLength = options.vaultLength;
    else if (loaded && hud.settings.lastVaultLength) {
      startOptions.vaultLength = hud.settings.lastVaultLength;
    }
    hud.rules.startSortie(
      hud.settings.lastMode || "patrol",
      hud.settings.hardcore === true,
      JSON.stringify(startOptions),
    );
    if (options.load) {
      hud.rules.load(options.load);
      var again = JSON.parse(options.load);
      hud.settings = Object.assign(defaultSettings(), again.settings || {});
      hud.reduceMotion = hud.settings.reduceMotion === true;
      hud.shield = hud.settings.dailyShieldCharges || 0;
      if (again.addon) {
        hud.timerEnabled = again.addon.timerEnabled !== false;
        if (again.addon.pauseKey) hud.pauseKey = again.addon.pauseKey;
      }
    }
    hud._booted = true;
    hud.ended = false;
    hud.paused = false;
    hud.error = "";
  }

  function snapshotObject() {
    return JSON.parse(hud.rules.snapshot());
  }

  function post(payload) {
    if (payload.type === "save") hud.lastSave = payload.json;
    var text = "reliquary:" + JSON.stringify(payload);
    if (typeof window.reliquaryPost === "function") window.reliquaryPost(text);
    else if (typeof window.pycmd === "function") window.pycmd(text);
  }

  function persist() {
    if (!hud.rules) return;
    var current = JSON.parse(hud.rules.save());
    current.addon = { timerEnabled: hud.timerEnabled, pauseKey: hud.pauseKey };
    post({ type: "save", json: JSON.stringify(current) });
  }

  function noteLore() {
    var lore = snapshotObject().lastEvent && snapshotObject().lastEvent.lore;
    if (lore && lore.hit && typeof hud.onLore === "function") hud.onLore(lore);
  }

  function onQuestionShown() {
    hud.rules.onQuestionShown();
    hud.paused = false;
    render();
  }

  function onAnswerShown() {
    hud.rules.onAnswerShown();
    render();
  }

  function onRate(ease, fromAnki) {
    var numeric = Number(ease);
    if (!fromAnki && hud.eases.indexOf(numeric) < 0) return;
    hud.rules.onRate(numeric);
    noteLore();
    render();
  }

  function onUndo() {
    hud.rules.onUndo();
    render();
  }

  function onTimeout() {
    hud.rules.onTimeout();
    render();
  }

  function onPause() {
    if (!hud.rules || hud.paused) return;
    hud.rules.onPause();
    hud.paused = true;
    post({ type: "pause" });
    render();
  }

  function onResume() {
    if (!hud.rules || !hud.paused) return;
    hud.rules.onResume();
    hud.paused = false;
    post({ type: "resume" });
    render();
  }

  function tick(milliseconds) {
    if (!hud.rules || !hud.timerEnabled) return false;
    var fired = hud.rules.tick(milliseconds);
    if (fired) {
      hud.rules.onTimeout();
      post({ type: "timeout" });
    }
    render();
    return fired;
  }

  function endSortie() {
    if (hud.rules && !hud.paused) hud.rules.onPause();
    hud.paused = true;
    persist();
    hud.ended = true;
    render();
  }

  function updateSettings(partial) {
    partial = partial || {};
    if (!hud.rules) return false;
    var current = JSON.parse(hud.rules.save());
    var settings = current.settings;
    ["questionSeconds", "answerSeconds", "hardcore", "lastDeck", "reduceMotion"].forEach(
      function (key) {
        if (partial[key] != null) settings[key] = partial[key];
      },
    );
    var addon = {
      timerEnabled: partial.timerEnabled != null ? partial.timerEnabled : hud.timerEnabled,
      pauseKey: partial.pauseKey || hud.pauseKey,
    };
    if (!Number.isInteger(settings.questionSeconds) || settings.questionSeconds < 1 || settings.questionSeconds > 600) {
      hud.error = "Question seconds must be from 1 to 600.";
      render();
      return false;
    }
    if (!Number.isInteger(settings.answerSeconds) || settings.answerSeconds < 1 || settings.answerSeconds > 600) {
      hud.error = "Answer seconds must be from 1 to 600.";
      render();
      return false;
    }
    if (!addon.pauseKey || !String(addon.pauseKey).trim()) {
      hud.error = "Pause key is empty.";
      render();
      return false;
    }
    if (hud.allowlist.indexOf(settings.lastDeck) < 0) {
      hud.error = "That deck is not on the allowlist.";
      render();
      return false;
    }
    current.addon = addon;
    var encoded = JSON.stringify(current);
    hud.rules.load(encoded);
    hud.settings = Object.assign(defaultSettings(), settings);
    hud.timerEnabled = addon.timerEnabled;
    hud.pauseKey = addon.pauseKey;
    hud.reduceMotion = settings.reduceMotion === true;
    hud.shield = settings.dailyShieldCharges || 0;
    hud.error = "";
    post({ type: "save", json: encoded });
    render();
    return true;
  }

  function applyCommand(command) {
    if (!command || !command.op) return;
    if (command.op === "sleep") {
      hud.asleep = true;
      render();
      return;
    }
    hud.asleep = false;
    if (command.op === "question") {
      hud.eases = command.eases && command.eases.length ? command.eases.slice() : [1, 2, 3, 4];
      hud.leech = !!command.leech;
      hud.typeIn = command.typeIn || null;
      if (command.due !== undefined) hud.due = command.due;
      if (command.allowlist) hud.allowlist = command.allowlist.slice();
      if (!hud._booted || hud.ended) boot(command);
      onQuestionShown();
      return;
    }
    if (!hud.rules) return;
    if (command.op === "answer") return onAnswerShown();
    if (command.op === "rate") return onRate(command.ease, true);
    if (command.op === "undo") return onUndo();
    if (command.op === "pause") return onPause();
    if (command.op === "resume") return onResume();
    if (command.op === "timeout") return onTimeout();
    if (command.op === "end") return endSortie();
    if (command.op === "buttons") {
      hud.eases = command.eases.slice();
      render();
      return;
    }
    if (command.op === "due") {
      hud.due = command.remaining;
      render();
      return;
    }
    if (command.op === "day") {
      hud.dayChanges += 1;
      render();
    }
  }

  function rankOf(state) {
    if (state.mode === "siege") {
      return state.bossHp <= 0 && state.bossMaxHp > 0 ? "CLEAR" : "SIEGE";
    }
    if (state.mode === "deepVault") return state.grade || "VAULT";
    return "—";
  }

  function chamberIndex(state) {
    var size = state.chamberSize;
    if (!size || size <= 0) return 0;
    if (state.chamberRemaining <= 0) return size;
    var cleared = size - state.chamberRemaining;
    return Math.min(size, Math.max(1, cleared + 1));
  }

  function ensure() {
    var root = document.getElementById("reliquary-root");
    if (root) return root;
    var mount = document.getElementById("reliquary-mount") || document.body;
    root = document.createElement("div");
    root.id = "reliquary-root";
    root.innerHTML =
      '<header class="top chrome" id="top-bar"></header>' +
      '<aside class="side side-left chrome" id="player-side"></aside>' +
      '<section class="sacred"><div class="pause-curtain" id="pause-curtain">Paused</div></section>' +
      '<aside class="side side-right chrome" id="enemy-side"></aside>' +
      '<footer class="bottom chrome"><div id="type-anchor"></div><div id="rate-bar"></div></footer>';
    mount.appendChild(root);
    var sacred = root.querySelector(".sacred");
    if (!document.getElementById("anki-card")) {
      var card = document.createElement("div");
      card.id = "anki-card";
      card.dataset.sacred = "card";
      sacred.appendChild(card);
    }
    document.addEventListener("keydown", onKey);
    return root;
  }

  function onKey(event) {
    if (event.key === hud.pauseKey) {
      event.preventDefault();
      if (hud.paused) onResume();
      else onPause();
      return;
    }
    if (window.RELIQUARY_EMBEDDED) return;
    var target = event.target;
    if (target && (target.id === "reliquary-typeans" || target.closest && target.closest(".settings"))) {
      return;
    }
    if (!hud.rules) return;
    var phase = snapshotObject().phase;
    if (event.key === " " || event.key === "Enter") {
      if (phase === "question") {
        event.preventDefault();
        onAnswerShown();
      }
      return;
    }
    var ease = { "1": 1, "2": 2, "3": 3, "4": 4 }[event.key];
    if (ease && phase === "answer") {
      event.preventDefault();
      onRate(ease, false);
    }
  }

  function render() {
    var root = ensure();
    root.classList.toggle("is-paused", hud.paused);
    root.classList.toggle("is-reduce-motion", hud.reduceMotion);
    root.classList.toggle("is-settings", root.classList.contains("is-settings"));
    root.classList.toggle("asleep", hud.asleep);
    var state = hud.rules ? snapshotObject() : null;
    renderTop(root, state);
    renderPlayer(root, state);
    renderEnemy(root, state);
    renderButtons(root);
    renderTypeIn(root);
    renderSettings(root);
    var badge = document.getElementById("leech-badge");
    if (badge) badge.hidden = !hud.leech;
    var card = document.getElementById("anki-card");
    if (card) {
      if (hud.paused) card.setAttribute("hidden", "hidden");
      else card.removeAttribute("hidden");
    }
  }

  function renderTop(root, state) {
    var bar = root.querySelector("#top-bar");
    var hp = state ? state.hp : 0;
    var maxHp = state ? state.maxHp : 0;
    var pips = "";
    for (var i = 0; i < maxHp; i++) pips += i < hp ? "█" : "░";
    var seconds = !state || !hud.timerEnabled ? "off" : String(state.timerSeconds);
    var danger =
      seconds !== "off" &&
      Number(seconds) <= 3 &&
      (state.phase === "question" || state.phase === "answer");
    var elapsed = state ? state.timerElapsedMs : 0;
    var remaining = state ? state.timerRemainingMs : 0;
    var phase = state ? state.phase : "idle";
    var limit = state && state.timerLimitMs ? state.timerLimitMs : 0;
    var progress = limit > 0 && hud.timerEnabled ? Math.max(0, Math.min(1, remaining / limit)) : 0;
    var dash = Math.round(progress * 100);
    bar.innerHTML =
      '<span id="hud-hp" data-value="' + hp + '" data-max="' + maxHp + '" aria-label="HP ' + hp + " of " + maxHp + '">' +
      '<span class="label">HP</span> <span class="pips" aria-hidden="true">' + pips + "</span> " +
      '<span class="hp-readout">' + hp + "/" + maxHp + "</span></span>" +
      stat("hud-shield", "SHIELD", hud.shield > 0 ? String(hud.shield) : "—") +
      stat("hud-combo", "COMBO", state ? "x" + state.combo : "x0", state ? state.combo : 0) +
      '<span class="timer" id="hud-timer" data-value="' + seconds + '" data-phase="' + phase +
      '" data-elapsed="' + elapsed + '" data-remaining="' + remaining + '">' +
      timerRing(dash) +
      '<span class="timer-readout" data-danger="' + (danger ? "true" : "false") + '">' +
      (seconds === "off" ? "off" : seconds + "s") + "</span></span>" +
      stat("hud-rank", "RANK", state ? rankOf(state) : "—") +
      stat("hud-due", "DUE", hud.due == null ? "—" : String(hud.due)) +
      (hud.leech ? '<span id="leech-badge">leech</span>' : '<span id="leech-badge" hidden>leech</span>');
  }

  function stat(id, label, text, value) {
    var stored = value == null ? text : value;
    return '<span class="stat" id="' + id + '" data-value="' + stored + '"><span class="label">' +
      label + '</span> <span class="value">' + text + "</span></span>";
  }

  function timerRing(dash) {
    var offset = 100 - dash;
    return '<svg width="22" height="22" viewBox="0 0 36 36" aria-hidden="true">' +
      '<circle cx="18" cy="18" r="14" fill="none" stroke="#2a2e36" stroke-width="4"></circle>' +
      '<circle cx="18" cy="18" r="14" fill="none" stroke="#c4a35a" stroke-width="4" ' +
      'stroke-dasharray="100" stroke-dashoffset="' + offset + '" pathLength="100" ' +
      'transform="rotate(-90 18 18)"></circle></svg>';
  }

  function renderPlayer(root, state) {
    var side = root.querySelector("#player-side");
    var wiped = state && state.wiped;
    var shards = state ? state.shards : 0;
    var wallet = state ? state.walletShards : 0;
    side.innerHTML =
      '<div class="side-kicker">PLAYER</div>' +
      '<div class="side-caption">portrait + weapon</div>' +
      '<div class="mark mark-player" aria-hidden="true"></div>' +
      '<div class="side-foot' + (wiped ? " is-wiped" : "") + '">' +
      (wiped ? "WIPED — reviews continue" : "Archivist-Knight") + "</div>" +
      '<div id="hud-shards" data-value="' + shards + '">SHARDS ' + shards + "</div>" +
      '<div id="hud-wallet" data-value="' + wallet + '">WALLET ' + wallet + "</div>" +
      '<button type="button" class="gear" id="settings-toggle">Settings</button>' +
      '<div id="hud-error">' + escapeText(hud.error) + "</div>" +
      settingsForm();
    var toggle = side.querySelector("#settings-toggle");
    toggle.addEventListener("click", function () {
      root.classList.toggle("is-settings");
    });
    var form = side.querySelector("#settings-form");
    form.addEventListener("submit", function (event) {
      event.preventDefault();
      var data = new FormData(form);
      updateSettings({
        questionSeconds: Number(data.get("questionSeconds")),
        answerSeconds: Number(data.get("answerSeconds")),
        hardcore: data.get("hardcore") === "on",
        lastDeck: String(data.get("lastDeck") || ""),
        reduceMotion: data.get("reduceMotion") === "on",
        timerEnabled: data.get("timerEnabled") === "on",
        pauseKey: String(data.get("pauseKey") || "Escape"),
      });
    });
    var capture = side.querySelector("#pause-capture");
    capture.addEventListener("click", function () {
      function once(event) {
        event.preventDefault();
        event.stopPropagation();
        var input = side.querySelector("#set-pause");
        if (input && event.key !== "Tab") input.value = event.key;
        document.removeEventListener("keydown", once, true);
      }
      document.addEventListener("keydown", once, true);
    });
  }

  function settingsForm() {
    var settings = hud.settings;
    return '<form class="settings" id="settings-form">' +
      fieldNumber("set-question", "questionSeconds", "Question seconds", settings.questionSeconds) +
      fieldNumber("set-answer", "answerSeconds", "Answer seconds", settings.answerSeconds) +
      fieldCheck("set-timer", "timerEnabled", "Timer", hud.timerEnabled) +
      fieldCheck("set-hardcore", "hardcore", "Hardcore", settings.hardcore === true) +
      fieldText("set-deck", "lastDeck", "Last deck", settings.lastDeck) +
      fieldCheck("set-motion", "reduceMotion", "Reduce motion", hud.reduceMotion) +
      fieldText("set-pause", "pauseKey", "Pause key", hud.pauseKey) +
      '<button type="button" id="pause-capture">Capture pause key</button>' +
      '<button type="submit" id="settings-save">Save settings</button></form>';
  }

  function fieldNumber(id, name, label, value) {
    return '<label>' + label + '<input id="' + id + '" name="' + name + '" type="number" min="1" max="600" value="' + value + '"></label>';
  }

  function fieldText(id, name, label, value) {
    return '<label>' + label + '<input id="' + id + '" name="' + name + '" type="text" value="' + escapeAttr(value) + '"></label>';
  }

  function fieldCheck(id, name, label, checked) {
    return '<label>' + label + '<input id="' + id + '" name="' + name + '" type="checkbox"' + (checked ? " checked" : "") + "></label>";
  }

  function renderEnemy(root, state) {
    var side = root.querySelector("#enemy-side");
    var remaining = state ? state.enemyHpRemaining : 0;
    var max = state ? state.enemyHpMax : 0;
    var size = state ? state.chamberSize : 0;
    var index = state ? chamberIndex(state) : 0;
    var ratio = max > 0 ? Math.max(0, Math.min(1, remaining / max)) : 0;
    side.innerHTML =
      '<div class="side-kicker">ENEMY</div>' +
      '<div class="side-caption">portrait</div>' +
      '<div class="mark mark-enemy" aria-hidden="true"></div>' +
      '<div class="enemy-hp" id="enemy-hp" data-remaining="' + remaining + '" data-max="' + max +
      '" data-chamber="' + index + '" data-chamber-size="' + size + '">' +
      '<div class="enemy-hp-readout">ENEMY HP ' + remaining + "/" + max + "  CH " + index + "/" + size + "</div>" +
      '<div class="enemy-track"><div class="enemy-fill" style="width:' + Math.round(ratio * 100) + '%"></div></div></div>';
  }

  function renderButtons(root) {
    var bar = root.querySelector("#rate-bar");
    var signature = hud.eases.join(",");
    if (bar.dataset.signature === signature) return;
    bar.dataset.signature = signature;
    bar.textContent = "";
    BUTTONS.forEach(function (spec) {
      if (hud.eases.indexOf(spec.ease) < 0) return;
      var button = document.createElement("button");
      button.type = "button";
      button.id = spec.id;
      button.dataset.ease = String(spec.ease);
      button.title = spec.anki;
      button.textContent = spec.ease + " " + spec.verb;
      button.addEventListener("click", function () {
        if (window.RELIQUARY_EMBEDDED || !hud.rules) return;
        if (snapshotObject().phase !== "answer") return;
        onRate(spec.ease, false);
      });
      bar.appendChild(button);
    });
  }

  function renderTypeIn(root) {
    var anchor = root.querySelector("#type-anchor");
    var existing = document.getElementById("type-in-slot");
    if (!hud.typeIn) {
      if (existing) existing.remove();
      return;
    }
    if (existing && existing.dataset.token === hud.typeIn) return;
    if (existing) existing.remove();
    var slot = document.createElement("div");
    slot.id = "type-in-slot";
    slot.dataset.token = hud.typeIn;
    slot.innerHTML =
      '<label for="reliquary-typeans">Type the token</label>' +
      '<input id="reliquary-typeans" autocomplete="off" />' +
      '<p id="charged-shot" data-charged-shot="stub">Charged shot is not scored. The rules API has no hook for it yet.</p>';
    anchor.appendChild(slot);
  }

  function renderSettings(root) {
    root.classList.toggle("is-reduce-motion", hud.reduceMotion);
  }

  function escapeText(value) {
    return String(value || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;");
  }

  function escapeAttr(value) {
    return escapeText(value).replace(/"/g, "&quot;");
  }

  function startTicker() {
    if (window.RELIQUARY_MANUAL_TICK) return;
    var last = performance.now();
    function frame(now) {
      var dt = now - last;
      last = now;
      if (hud.rules && hud.timerEnabled && !hud.ended) tick(dt);
      window.requestAnimationFrame(frame);
    }
    window.requestAnimationFrame(frame);
  }

  hud.start = function (options) {
    boot(options || {});
    render();
  };
  hud.onQuestionShown = onQuestionShown;
  hud.onAnswerShown = onAnswerShown;
  hud.onRate = function (ease) { onRate(ease, true); };
  hud.onUndo = onUndo;
  hud.onTimeout = onTimeout;
  hud.onPause = onPause;
  hud.onResume = onResume;
  hud.tick = tick;
  hud.snapshot = function () { return hud.rules.snapshot(); };
  hud.save = function () { persist(); return hud.lastSave; };
  hud.load = function (json) {
    boot({ load: json, seed: 1, clock: "2026-11-09T00:00:00.000Z", pool: [] });
    render();
  };
  hud.setButtons = function (eases) { hud.eases = eases.slice(); render(); };
  hud.setLeech = function (flag) { hud.leech = !!flag; render(); };
  hud.setTypeIn = function (token) { hud.typeIn = token || null; render(); };
  hud.setDue = function (value) { hud.due = value; render(); };
  hud.setPauseKey = function (key) { hud.pauseKey = key; };
  hud.updateSettings = updateSettings;
  hud.applyCommand = applyCommand;
  hud.end = endSortie;

  window.reliquaryHud = hud;
  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", function () {
      render();
      startTicker();
    });
  } else {
    render();
    startTicker();
  }
})();

"""Headless HUD. The page drives ReliquaryRules and the DOM must match the snapshot."""

from __future__ import annotations

import shutil
from pathlib import Path

import pytest

from reliquary_addon.host import Host
from reliquary_addon.hooks import install

from fake_reviewer import FakeCard, FakeGuiHooks, FakeReviewer

ROOT = Path(__file__).resolve().parents[2]
HUD = ROOT / "addon" / "web" / "hud.html"
BUNDLE = ROOT / "packages" / "game_js" / "build" / "reliquary_rules.js"


def _ensure_bundle() -> None:
    if not BUNDLE.is_file():
        pytest.fail(f"missing {BUNDLE}; run tool/build_rules_js.sh")
    dest = ROOT / "addon" / "web" / "reliquary_rules.js"
    if not dest.is_file() or dest.stat().st_mtime < BUNDLE.stat().st_mtime:
        shutil.copyfile(BUNDLE, dest)


@pytest.fixture(scope="module")
def browser():
    _ensure_bundle()
    from playwright.sync_api import sync_playwright

    with sync_playwright() as playwright:
        launched = None
        error = None
        launch_args = {"headless": True, "args": ["--no-sandbox", "--disable-dev-shm-usage"]}
        for kwargs in ({"channel": "chrome", **launch_args}, dict(launch_args)):
            try:
                launched = playwright.chromium.launch(**kwargs)
                break
            except Exception as exc:  # pragma: no cover - depends on the machine
                error = exc
        if launched is None:
            raise RuntimeError(error)
        yield launched
        launched.close()


@pytest.fixture
def page(browser):
    tab = browser.new_page(viewport={"width": 1280, "height": 800})
    seen: list[str] = []
    tab.on("request", lambda request: seen.append(request.url))
    tab.goto(HUD.as_uri() + "?manual=1")
    tab.wait_for_function("() => window.reliquaryHud && window.ReliquaryRules")
    tab.seen = seen
    yield tab
    tab.close()


def _read(page):
    return page.evaluate(
        """() => {
          const hud = window.reliquaryHud;
          const snap = JSON.parse(hud.snapshot());
          const hp = document.querySelector('#hud-hp');
          const combo = document.querySelector('#hud-combo');
          const shards = document.querySelector('#hud-shards');
          const timer = document.querySelector('#hud-timer');
          return {
            snap,
            hp: hp.dataset.value,
            hpText: hp.querySelector('.hp-readout').textContent,
            pips: hp.querySelector('.pips').textContent,
            combo: combo.dataset.value,
            comboText: combo.querySelector('.value').textContent,
            shards: shards.dataset.value,
            shardsText: shards.textContent,
            timer: timer.dataset.value,
            phase: timer.dataset.phase,
            elapsed: timer.dataset.elapsed,
            remaining: timer.dataset.remaining,
            timerText: timer.querySelector('.timer-readout').textContent,
          };
        }"""
    )


def _matches(dom, snap):
    assert dom["hp"] == str(snap["hp"])
    assert dom["hpText"] == f"{snap['hp']}/{snap['maxHp']}"
    assert dom["combo"] == str(snap["combo"])
    assert dom["comboText"] == f"x{snap['combo']}"
    assert dom["shards"] == str(snap["shards"])
    assert str(snap["shards"]) in dom["shardsText"]
    assert dom["phase"] == snap["phase"]
    assert dom["elapsed"] == str(snap["timerElapsedMs"])
    assert dom["remaining"] == str(snap["timerRemainingMs"])
    if snap["timerEnabled"]:
        assert dom["timer"] == str(snap["timerSeconds"])
        assert dom["timerText"] == f"{snap['timerSeconds']}s"


def test_show_reveal_rate_undo_matches_the_rules_snapshot(page):
    page.evaluate(
        """() => {
          const hud = window.reliquaryHud;
          hud.start({seed: 1, clock: '2026-11-09T00:00:00.000Z', pool: []});
          hud.onQuestionShown();
          hud.tick(4000);
          hud.onAnswerShown();
          hud.tick(2000);
          hud.onRate(3);
        }"""
    )
    rated = _read(page)
    _matches(rated, rated["snap"])
    assert rated["snap"]["hp"] == 10
    assert rated["snap"]["combo"] == 1
    assert rated["snap"]["shards"] == 2
    assert rated["snap"]["hardcore"] is False
    assert rated["snap"]["phase"] == "rated"

    page.evaluate("() => window.reliquaryHud.onUndo()")
    undone = _read(page)
    _matches(undone, undone["snap"])
    assert undone["snap"]["hp"] == 10
    assert undone["snap"]["combo"] == 0
    assert undone["snap"]["shards"] == 0
    assert undone["snap"]["walletShards"] == 0
    assert undone["snap"]["phase"] == "answer"
    assert undone["snap"]["timerElapsedMs"] == 2000
    assert undone["snap"]["timerRemainingMs"] == 8000
    assert undone["snap"]["timerSeconds"] == 8
    assert "█" in undone["pips"]
    assert "10/10" in undone["hpText"]
    assert not any("8765" in url for url in page.seen)


def test_fake_reviewer_commands_drive_the_hud(page, tmp_path):
    host = Host(tmp_path)
    hooks = FakeGuiHooks()
    install(hooks, host)
    reviewer = FakeReviewer(host, FakeCard(), hooks)
    reviewer.show_question()
    reviewer.show_answer()
    reviewer.rate(3)
    reviewer.undo()
    page.evaluate(
        """(commands) => {
          for (const command of commands) window.reliquaryHud.applyCommand(command);
        }""",
        host.commands,
    )
    state = _read(page)
    _matches(state, state["snap"])
    assert state["snap"]["combo"] == 0
    assert state["snap"]["shards"] == 0
    assert state["snap"]["hp"] == 10
    assert state["phase"] == "answer"
    assert state["timer"] == "10"
    assert page.locator("#hud-due").inner_text().endswith("12")
    assert page.locator("#rate-crit").count() == 1
    assert page.locator(".sacred button").count() == 0


def test_rate_before_reveal_still_rolls_lore(page):
    dropped = page.evaluate(
        """() => {
          const hud = window.reliquaryHud;
          const seen = [];
          hud.onLore = (drop) => seen.push(drop);
          hud.start({
            seed: 1,
            clock: '2026-11-09T00:00:00.000Z',
            pool: [{id: '001', depth: 1}, {id: '002', depth: 1}],
            chamberSize: 1,
          });
          hud.onQuestionShown();
          hud.onRate(3);
          const snap = JSON.parse(hud.snapshot());
          return {seen, lore: snap.lastEvent.lore, combo: snap.combo, shards: snap.shards, phase: snap.phase};
        }"""
    )
    assert dropped["lore"]["hit"] is True
    assert dropped["lore"]["id"] == "001"
    assert dropped["seen"][0]["id"] == "001"
    assert dropped["combo"] == 1
    assert dropped["shards"] == 2
    assert dropped["phase"] == "rated"


def test_three_buttons_hide_crit_and_ignore_a_fourth_key(page):
    page.evaluate(
        """() => {
          const hud = window.reliquaryHud;
          hud.start({seed: 1, clock: '2026-11-09T00:00:00.000Z'});
          hud.setButtons([1, 2, 3]);
          hud.onQuestionShown();
          hud.onAnswerShown();
        }"""
    )
    assert page.locator("#rate-crit").count() == 0
    assert page.locator("#rate-miss").count() == 1
    assert page.locator("#rate-glance").count() == 1
    assert page.locator("#rate-strike").count() == 1
    page.keyboard.press("4")
    assert page.locator("#hud-combo").get_attribute("data-value") == "0"
    page.keyboard.press("3")
    assert page.locator("#hud-combo").get_attribute("data-value") == "1"
    assert page.locator("#hud-shards").get_attribute("data-value") == "2"


def test_leech_label_and_single_token_field(page):
    page.evaluate(
        """() => {
          const hud = window.reliquaryHud;
          hud.start({seed: 1, clock: '2026-11-09T00:00:00.000Z'});
          hud.setLeech(true);
          hud.setTypeIn('alpha');
          hud.onQuestionShown();
        }"""
    )
    assert page.locator("#leech-badge").inner_text() == "leech"
    assert page.locator("#reliquary-typeans").count() == 1
    assert "not scored" in page.locator("#charged-shot").inner_text()
    before = page.locator("#hud-shards").get_attribute("data-value")
    page.fill("#reliquary-typeans", "alpha")
    assert page.locator("#hud-shards").get_attribute("data-value") == before
    page.evaluate("() => window.reliquaryHud.setTypeIn(null)")
    assert page.locator("#reliquary-typeans").count() == 0
    page.evaluate("() => window.reliquaryHud.setLeech(false)")
    assert page.locator("#leech-badge").is_hidden()


def test_pause_key_timer_switch_and_settings(page):
    page.evaluate(
        """() => {
          const hud = window.reliquaryHud;
          hud.start({seed: 1, clock: '2026-11-09T00:00:00.000Z'});
          hud.onQuestionShown();
          hud.tick(1000);
          hud.setPauseKey('F8');
        }"""
    )
    page.keyboard.press("Escape")
    assert "is-paused" not in (page.locator("#reliquary-root").get_attribute("class") or "")
    page.keyboard.press("F8")
    assert "is-paused" in (page.locator("#reliquary-root").get_attribute("class") or "")
    assert page.locator("#anki-card").is_hidden()
    elapsed = page.locator("#hud-timer").get_attribute("data-elapsed")
    page.evaluate("() => window.reliquaryHud.tick(5000)")
    assert page.locator("#hud-timer").get_attribute("data-elapsed") == elapsed
    page.keyboard.press("F8")

    page.click("#settings-toggle")
    page.fill("#set-question", "17")
    page.fill("#set-answer", "9")
    page.uncheck("#set-timer")
    page.check("#set-motion")
    page.fill("#set-pause", "F8")
    page.click("#settings-save")
    saved = page.evaluate("() => JSON.parse(window.reliquaryHud.lastSave)")
    assert saved["settings"]["questionSeconds"] == 17
    assert saved["settings"]["answerSeconds"] == 9
    assert saved["settings"]["hardcore"] is False
    assert saved["settings"]["reduceMotion"] is True
    assert saved["settings"]["lastDeck"] == "Reliquary::_smoke"
    assert saved["addon"] == {"timerEnabled": False, "pauseKey": "F8"}
    assert "is-reduce-motion" in page.locator("#reliquary-root").get_attribute("class")
    snap = page.evaluate("() => JSON.parse(window.reliquaryHud.snapshot())")
    assert snap["questionSeconds"] == 17
    assert snap["answerSeconds"] == 9
    assert snap["hardcore"] is False
    assert page.evaluate("() => window.reliquaryHud.tick(99999)") is False
    assert page.locator("#hud-hp").get_attribute("data-value") == "10"
    assert page.locator("#hud-timer").get_attribute("data-value") == "off"

    page.fill("#set-deck", "Other::vault")
    page.click("#settings-save")
    assert "allowlist" in page.locator("#hud-error").inner_text()
    still = page.evaluate("() => JSON.parse(window.reliquaryHud.lastSave)")
    assert still["settings"]["lastDeck"] == "Reliquary::_smoke"


def test_contrast_uses_the_locked_palette(page):
    colors = page.evaluate(
        """() => {
          const readout = getComputedStyle(document.querySelector('.hp-readout'));
          const root = getComputedStyle(document.querySelector('#reliquary-root'));
          const paper = getComputedStyle(document.querySelector('.sacred'));
          return {text: readout.color, chrome: root.backgroundColor, paper: paper.backgroundColor};
        }"""
    )
    assert colors["text"] == "rgb(200, 194, 180)"
    assert colors["chrome"] == "rgb(11, 12, 14)"
    assert colors["paper"] == "rgb(231, 225, 211)"


def test_question_timeout_shows_hp_with_a_number(page):
    page.evaluate(
        """() => {
          const hud = window.reliquaryHud;
          hud.start({seed: 1, clock: '2026-11-09T00:00:00.000Z'});
          hud.onQuestionShown();
          hud.tick(15000);
        }"""
    )
    state = _read(page)
    _matches(state, state["snap"])
    assert state["snap"]["hp"] == 9
    assert state["snap"]["phase"] == "answer"
    assert "9/10" in state["hpText"]
    assert "░" in state["pips"]
    assert state["snap"]["pendingHardcoreAutoAgain"] is False

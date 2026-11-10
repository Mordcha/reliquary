"""Hook wiring, allowlist inertness, and the save file."""

from __future__ import annotations

import json
from pathlib import Path

from reliquary_addon.hooks import HOOK_NAMES, install
from reliquary_addon.host import Host
from reliquary_addon.live import boot
from reliquary_addon.observe import (
    answer_eases,
    button_specs,
    deck_name,
    is_leech,
    parse_bottom_html,
    type_in_token,
)
from reliquary_addon.store import StoreError

from fake_reviewer import FakeCard, FakeGuiHooks, FakeReviewer, WebContent

ROOT = Path(__file__).resolve().parents[2]


def _host(tmp_path):
    return Host(tmp_path)


def _reviewer(tmp_path, card=None, hooks=True):
    host = _host(tmp_path)
    gui = FakeGuiHooks() if hooks else None
    if gui:
        install(gui, host)
    reviewer = FakeReviewer(host, card or FakeCard(), gui)
    return host, reviewer


def test_install_registers_each_hook_once(tmp_path):
    hooks = FakeGuiHooks()
    install(hooks, Host(tmp_path))
    assert tuple(hooks.registered()) == HOOK_NAMES
    assert set(hooks.registered().values()) == {1}


def test_show_reveal_rate_undo_pause_timeout_end(tmp_path):
    host, reviewer = _reviewer(tmp_path)
    reviewer.show_question()
    reviewer.show_answer()
    reviewer.rate(3)
    reviewer.undo()
    reviewer.pause()
    reviewer.timeout()
    reviewer.end()
    assert [command["op"] for command in host.commands] == [
        "question",
        "answer",
        "rate",
        "undo",
        "pause",
        "timeout",
        "end",
    ]
    assert host.commands[2]["ease"] == 3
    assert host.commands[0]["deck"] == "Reliquary::_smoke"
    assert host.commands[0]["eases"] == [1, 2, 3, 4]
    assert host.commands[0]["due"] == 12
    assert host.active is False
    assert host.injections == 1
    assert "/_addons/reliquary/web/hud.js" in reviewer.web_content.js
    assert "/_addons/reliquary/web/reliquary_rules.js" in reviewer.web_content.js


def test_three_button_card_omits_crit(tmp_path):
    card = FakeCard(answer_buttons=(1, 2, 3))
    host, reviewer = _reviewer(tmp_path, card)
    reviewer.show_question()
    assert host.commands[0]["eases"] == [1, 2, 3]
    verbs = [spec["verb"] for spec in button_specs(host.commands[0]["eases"])]
    assert verbs == ["MISS", "GLANCE", "STRIKE"]
    assert "CRIT" not in verbs


def test_unknown_ease_is_ignored(tmp_path):
    host, reviewer = _reviewer(tmp_path)
    reviewer.show_question()
    reviewer.rate(5)
    assert [command["op"] for command in host.commands] == ["question"]


def test_inert_when_deck_is_not_allowlisted(tmp_path):
    card = FakeCard(deck_name="Other::vault")
    host, reviewer = _reviewer(tmp_path, card)
    reviewer.show_question()
    reviewer.show_answer()
    reviewer.rate(3)
    reviewer.undo()
    reviewer.pause()
    reviewer.timeout()
    reviewer.end()
    reviewer.day_change()
    assert host.commands == []
    assert host.injections == 0
    assert host.day_changes == 0
    assert host.active is False
    result = reviewer.js({"type": "save", "json": "{}"})
    assert result == (True, {"ok": False, "error": "inert"})
    assert not (tmp_path / "reliquary.json").exists()


def test_fail_closed_when_the_deck_is_unknown(tmp_path):
    card = FakeCard(deck_name="")
    host, reviewer = _reviewer(tmp_path, card)
    reviewer.show_question()
    assert host.commands == []
    assert host.injections == 0


def test_corrupt_allowlist_stays_inert_and_is_not_rewritten(tmp_path):
    path = tmp_path / "allowlist.json"
    path.write_text("{", encoding="utf-8")
    host = Host(tmp_path)
    assert host.allowlist.allows("Reliquary::_smoke") is False
    assert path.read_text(encoding="utf-8") == "{"


def test_allowlist_persists_and_default_is_smoke_only(tmp_path):
    host = Host(tmp_path)
    stored = json.loads((tmp_path / "allowlist.json").read_text(encoding="utf-8"))
    assert stored == {"decks": ["Reliquary::_smoke"]}
    host.allowlist.replace(["Reliquary::_smoke", "Reliquary::drill"])
    again = Host(tmp_path)
    assert again.allowlist.decks == ("Reliquary::_smoke", "Reliquary::drill")
    drill = FakeCard(deck_name="Reliquary::drill")
    reviewer = FakeReviewer(again, drill)
    reviewer.show_question()
    assert again.commands[0]["deck"] == "Reliquary::drill"


def test_end_then_undo_does_nothing(tmp_path):
    host, reviewer = _reviewer(tmp_path)
    reviewer.show_question()
    reviewer.end()
    reviewer.undo()
    assert [command["op"] for command in host.commands] == ["question", "end"]


def test_day_change_is_only_a_counter(tmp_path):
    host, reviewer = _reviewer(tmp_path)
    reviewer.day_change()
    assert host.day_changes == 0
    reviewer.show_question()
    reviewer.day_change()
    assert host.day_changes == 1
    assert host.commands[-1] == {"op": "day"}


def test_foreign_js_message_is_left_alone(tmp_path):
    host, reviewer = _reviewer(tmp_path)
    reviewer.show_question()
    handled = (False, None)
    assert host.on_js_message(handled, "ease1", reviewer) == handled
    assert host.on_js_message((True, "kept"), "reliquary:" + json.dumps({"type": "pause"}), reviewer) == (
        True,
        "kept",
    )


def test_save_load_round_trip_and_rejected_deck(tmp_path):
    host, reviewer = _reviewer(tmp_path)
    reviewer.show_question()
    document = _document()
    encoded = json.dumps(document)
    result = reviewer.js({"type": "save", "json": encoded})
    assert result[1]["ok"] is True
    written = json.loads((tmp_path / "reliquary.json").read_text(encoding="utf-8"))
    assert written["walletShards"] == 2
    assert written["settings"]["questionSeconds"] == 15
    assert written["settings"]["answerSeconds"] == 10
    assert written["settings"]["hardcore"] is False
    assert written["settings"]["reduceMotion"] is False
    assert written["settings"]["lastDeck"] == "Reliquary::_smoke"
    assert written["addon"] == {"timerEnabled": True, "pauseKey": "Escape"}
    assert written["lore"][0]["id"] == "001"

    document["settings"]["questionSeconds"] = 17
    document["settings"]["answerSeconds"] = 9
    document["settings"]["hardcore"] = True
    document["settings"]["reduceMotion"] = True
    document["addon"] = {"timerEnabled": False, "pauseKey": "F8"}
    reviewer.js({"type": "save", "json": json.dumps(document)})
    stored = json.loads((tmp_path / "reliquary.json").read_text(encoding="utf-8"))
    assert stored["settings"]["questionSeconds"] == 17
    assert stored["settings"]["answerSeconds"] == 9
    assert stored["settings"]["hardcore"] is True
    assert stored["settings"]["reduceMotion"] is True
    assert stored["addon"] == {"timerEnabled": False, "pauseKey": "F8"}

    document["settings"]["lastDeck"] = "Other::vault"
    rejected = reviewer.js({"type": "save", "json": json.dumps(document)})
    assert rejected[1]["ok"] is False
    untouched = json.loads((tmp_path / "reliquary.json").read_text(encoding="utf-8"))
    assert untouched["settings"]["lastDeck"] == "Reliquary::_smoke"

    host.commands.clear()
    reviewer.show_question()
    assert host.commands[0]["load"] == (tmp_path / "reliquary.json").read_text(encoding="utf-8")


def test_rules_save_matches_the_user_files_document(tmp_path):
    bundle = ROOT / "packages/game_js/build/reliquary_rules.js"
    if not bundle.is_file():
        raise AssertionError(f"missing {bundle}; run tool/build_rules_js.sh")
    import subprocess

    completed = subprocess.run(
        ["node", str(ROOT / "addon/tests/save_via_rules.mjs")],
        check=True,
        capture_output=True,
        text=True,
    )
    document = json.loads(completed.stdout)
    assert document["walletShards"] == 2
    assert document["settings"]["hardcore"] is False
    host, reviewer = _reviewer(tmp_path)
    reviewer.show_question()
    result = reviewer.js({"type": "save", "json": json.dumps(document)})
    assert result[1]["ok"] is True
    stored = json.loads((tmp_path / "reliquary.json").read_text(encoding="utf-8"))
    assert stored["walletShards"] == document["walletShards"]
    assert stored["lore"] == document["lore"]
    assert stored["settings"] == document["settings"]


def test_bottom_bar_markup_hides_a_missing_fourth_ease():
    html = """
    <button data-ease="1">Again</button>
    <button data-ease="2">Good</button>
    <button data-ease="3">Easy</button>
    <span class=new-count>4</span>
    <span class=learn-count>1</span>
    <span class=review-count><u>2</u></span>
    """
    eases, due = parse_bottom_html(html)
    assert eases == [1, 2, 3]
    assert due == 7
    assert all(spec["ease"] != 4 for spec in button_specs(eases))


def test_four_button_markup_keeps_crit():
    html = """
    <button data-ease="1"></button>
    <button data-ease="2"></button>
    <button data-ease="3"></button>
    <button data-ease="4"></button>
    """
    eases, due = parse_bottom_html(html)
    assert eases == [1, 2, 3, 4]
    assert due is None
    assert [spec["verb"] for spec in button_specs(eases)] == [
        "MISS",
        "GLANCE",
        "STRIKE",
        "CRIT",
    ]


def test_leech_is_read_from_tags():
    class Note:
        tags = ["marked", "leech"]

        def __getitem__(self, key):
            return "alpha"

    class Card:
        deck_name = "Reliquary::_smoke"
        template = "{{type:Word}}"

        def note(self):
            return Note()

    card = Card()
    assert is_leech(card) is True
    assert type_in_token(card) == "alpha"


def test_type_in_field_stays_hidden_unless_the_answer_is_one_token():
    class Card:
        template = "{{type:Word}}"
        type_in_expected = "two words"

    assert type_in_token(Card()) is None

    class Plain:
        template = "{{Word}}"
        type_in_expected = "alpha"

    assert type_in_token(Plain()) is None
    assert answer_eases(Plain()) == [1, 2, 3, 4]


def test_current_deck_read_is_a_single_lookup():
    class Decks:
        def current(self):
            return {"name": "Reliquary::_smoke"}

        def name(self, did):
            raise AssertionError(f"id lookup was not required for {did}")

    class Card:
        did = 7
        col = type("Col", (), {"decks": Decks()})()

    assert deck_name(Card()) == "Reliquary::_smoke"


def test_webview_ignores_other_screens(tmp_path):
    host = Host(tmp_path)
    content = WebContent()

    class Overview:
        pass

    host.on_webview_will_set_content(content, Overview())
    assert content.js == []
    assert host.injections == 0


def test_bottom_bar_observer_is_injected_only_for_an_allowlisted_deck(tmp_path):
    host = Host(tmp_path)
    content = WebContent()

    class Bottom:
        reliquary_bottom = True
        card = FakeCard()

    host.on_webview_will_set_content(content, Bottom())
    assert "reliquary-button-observer" in content.head
    blocked = WebContent()

    class Other:
        reliquary_bottom = True
        card = FakeCard(deck_name="Other::vault")

    host.on_webview_will_set_content(blocked, Other())
    assert blocked.head == ""


def test_boot_without_anki_does_nothing():
    assert boot() is None


def test_store_rejects_a_non_object(tmp_path):
    host = Host(tmp_path)
    try:
        host.store.write_document(["nope"], host.allowlist.allows)
    except StoreError as exc:
        assert "object" in str(exc)
    else:
        raise AssertionError("expected StoreError")


def _document():
    return {
        "version": 1,
        "rulesVersion": "0.1.0",
        "walletShards": 2,
        "lore": [
            {
                "id": "001",
                "ts": "2026-11-09T00:00:00.000Z",
                "sourceRun": "run",
                "streakAtDrop": 1,
            }
        ],
        "settings": {
            "questionSeconds": 15,
            "answerSeconds": 10,
            "hardcore": False,
            "lastDeck": "Reliquary::_smoke",
            "reduceMotion": False,
            "timerPlus2": False,
            "dailyShieldOwned": False,
            "dailyShieldCharges": 0,
            "weaponSkinOwned": False,
            "vaultWingOwned": False,
            "lastMode": "patrol",
            "lastVaultLength": 50,
        },
        "addon": {"timerEnabled": True, "pauseKey": "Escape"},
    }

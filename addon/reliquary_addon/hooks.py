"""The only Anki hooks Reliquary subscribes to.

Names and arguments match qt/tools/genhooks_gui.py in Anki's source.
`webview_did_receive_js_message` is a filter. The others are notifications.
"""

from __future__ import annotations

HOOK_NAMES = (
    "reviewer_did_show_question",
    "reviewer_did_show_answer",
    "reviewer_did_answer_card",
    "state_did_undo",
    "webview_will_set_content",
    "webview_did_receive_js_message",
    "reviewer_will_end",
    "day_did_change",
)


def install(gui_hooks: object, host: object) -> None:
    gui_hooks.reviewer_did_show_question.append(host.on_show_question)
    gui_hooks.reviewer_did_show_answer.append(host.on_show_answer)
    gui_hooks.reviewer_did_answer_card.append(host.on_rated)
    gui_hooks.state_did_undo.append(host.on_undo)
    gui_hooks.webview_will_set_content.append(host.on_webview_will_set_content)
    gui_hooks.webview_did_receive_js_message.append(host.on_js_message)
    gui_hooks.reviewer_will_end.append(host.on_reviewer_will_end)
    gui_hooks.day_did_change.append(host.on_day_change)

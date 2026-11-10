"""Read the card Anki already handed the hook.

Deck resolution is the current deck, or the one id already on the card.
Tags are read so a leech can be labeled. Nothing here writes a note or asks
the scheduler how to rate.
"""

from __future__ import annotations

import re

TYPE_RE = re.compile(r"\{\{\s*type:([^}]+)\}\}", re.IGNORECASE)
EASE_RE = re.compile(r'data-ease="([1-4])"')
COUNT_RE = re.compile(
    r"class=(?:new-count|learn-count|review-count)>(.*?)</span>",
    re.IGNORECASE | re.DOTALL,
)
TAG_RE = re.compile(r"<[^>]+>")

RULE_BUTTONS = (
    (1, "MISS", "Again"),
    (2, "GLANCE", "Hard"),
    (3, "STRIKE", "Good"),
    (4, "CRIT", "Easy"),
)


def deck_name(card: object) -> str | None:
    if card is None:
        return None
    explicit = getattr(card, "deck_name", None)
    if isinstance(explicit, str) and explicit:
        return explicit
    col = getattr(card, "col", None)
    decks = getattr(col, "decks", None) if col is not None else None
    current = getattr(decks, "current", None) if decks is not None else None
    if callable(current):
        deck = current()
        if isinstance(deck, dict):
            name = deck.get("name")
            if isinstance(name, str) and name:
                return name
    did = getattr(card, "did", None)
    getter = getattr(decks, "name", None) if decks is not None else None
    if callable(getter) and did is not None:
        name = getter(did)
        if isinstance(name, str) and name:
            return name
    return None


def is_leech(card: object) -> bool:
    flag = getattr(card, "leech", None)
    if isinstance(flag, bool):
        return flag
    return "leech" in _tags(card)


def answer_eases(card: object) -> list[int]:
    raw = getattr(card, "answer_buttons", None)
    if raw is None:
        return [1, 2, 3, 4]
    return _clean_eases(raw)


def button_specs(eases: list[int]) -> list[dict[str, object]]:
    present = set(eases)
    return [
        {"ease": ease, "verb": verb, "anki": anki}
        for ease, verb, anki in RULE_BUTTONS
        if ease in present
    ]


def type_in_token(card: object) -> str | None:
    """Single-token type-in expectation, or None when no field should be added."""
    template = _template_text(card)
    question_html = getattr(card, "question_html", "") or ""
    typed = (
        TYPE_RE.search(template) is not None
        or 'id="typeans"' in question_html
        or "id=typeans" in question_html
        or getattr(card, "type_in", False) is True
    )
    if not typed:
        return None
    expected = getattr(card, "type_in_expected", None)
    if not isinstance(expected, str):
        match = TYPE_RE.search(template)
        if match is not None:
            expected = _field_value(card, _field_name(match.group(1)))
    if not isinstance(expected, str):
        return None
    token = expected.strip()
    if not token or any(character.isspace() for character in token):
        return None
    return token


def due_remaining(card: object) -> int | None:
    value = getattr(card, "due_remaining", None)
    if isinstance(value, int) and not isinstance(value, bool):
        return value
    return None


def parse_bottom_html(html: str) -> tuple[list[int], int | None]:
    """Eases and due total already written into the bottom bar markup."""
    eases: list[int] = []
    for match in EASE_RE.finditer(html):
        ease = int(match.group(1))
        if ease not in eases:
            eases.append(ease)
    counts: list[int] = []
    for match in COUNT_RE.finditer(html):
        text = TAG_RE.sub("", match.group(1))
        digits = "".join(character for character in text if character.isdigit())
        if digits:
            counts.append(int(digits))
    due = sum(counts) if counts else None
    return eases, due


def is_reviewer(context: object) -> bool:
    if context is None:
        return False
    if getattr(context, "reliquary_reviewer", False):
        return True
    return type(context).__name__ == "Reviewer"


def is_bottom_bar(context: object) -> bool:
    if context is None:
        return False
    if getattr(context, "reliquary_bottom", False):
        return True
    return type(context).__name__ == "ReviewerBottomBar"


def card_from_context(context: object) -> object | None:
    if context is None:
        return None
    card = getattr(context, "card", None)
    if card is not None:
        return card
    reviewer = getattr(context, "reviewer", None)
    if reviewer is not None:
        return getattr(reviewer, "card", None)
    return None


def _clean_eases(raw: object) -> list[int]:
    eases: list[int] = []
    if not isinstance(raw, (list, tuple)):
        return [1, 2, 3, 4]
    for item in raw:
        ease = item[0] if isinstance(item, (list, tuple)) and item else item
        if isinstance(ease, dict):
            ease = ease.get("ease")
        if isinstance(ease, bool) or not isinstance(ease, int):
            continue
        if ease in (1, 2, 3, 4) and ease not in eases:
            eases.append(ease)
    return eases


def _tags(card: object) -> list[str]:
    tags = getattr(card, "tags", None)
    if tags is None:
        note_fn = getattr(card, "note", None)
        if not callable(note_fn):
            return []
        note = note_fn()
        tags = getattr(note, "tags", None)
    if tags is None:
        return []
    return [tag for tag in tags if isinstance(tag, str)]


def _template_text(card: object) -> str:
    explicit = getattr(card, "template", None)
    if isinstance(explicit, str):
        return explicit
    note_type = getattr(card, "note_type", None)
    if not callable(note_type):
        return ""
    model = note_type()
    templates = model.get("tmpls") if isinstance(model, dict) else None
    if not templates:
        return ""
    ordinal = getattr(card, "ord", 0) or 0
    try:
        template = templates[ordinal]
    except (IndexError, TypeError, KeyError):
        return ""
    if not isinstance(template, dict):
        return ""
    return f"{template.get('qfmt', '')}\n{template.get('afmt', '')}"


def _field_name(pattern: str) -> str:
    name = pattern.strip()
    if name.lower().startswith("cloze:"):
        name = name.split(":", 1)[1]
    return name.strip()


def _field_value(card: object, field: str) -> str | None:
    note_fn = getattr(card, "note", None)
    if not callable(note_fn) or not field:
        return None
    note = note_fn()
    try:
        value = note[field]
    except Exception:
        return None
    if isinstance(value, str):
        return value
    return None

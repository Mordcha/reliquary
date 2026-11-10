"""Add the HUD and a bottom-bar observer to webviews Anki is already filling."""

from __future__ import annotations

MOUNT = '<div id="reliquary-mount"></div>'

# Watches markup Anki has already built for the bottom bar. It does not rate.
BUTTON_OBSERVER = """
<script id="reliquary-button-observer">
(function () {
  if (window.__reliquaryBottomObserver) return;
  window.__reliquaryBottomObserver = true;
  function post(payload) {
    if (typeof pycmd !== "function") return;
    pycmd("reliquary:" + JSON.stringify(payload));
  }
  function easesFrom(html) {
    var wrap = document.createElement("div");
    wrap.innerHTML = String(html || "");
    var nodes = wrap.querySelectorAll("[data-ease]");
    var eases = [];
    for (var i = 0; i < nodes.length; i++) {
      var ease = Number(nodes[i].getAttribute("data-ease"));
      if ((ease === 1 || ease === 2 || ease === 3 || ease === 4) && eases.indexOf(ease) < 0) {
        eases.push(ease);
      }
    }
    return eases;
  }
  function dueFrom(html) {
    var wrap = document.createElement("div");
    wrap.innerHTML = String(html || "");
    var nodes = wrap.querySelectorAll(".new-count, .learn-count, .review-count");
    if (!nodes.length) return null;
    var total = 0;
    for (var i = 0; i < nodes.length; i++) {
      var digits = (nodes[i].textContent || "").replace(/[^0-9]/g, "");
      if (digits) total += Number(digits);
    }
    return total;
  }
  var previousAnswer = window.showAnswer;
  window.showAnswer = function (middle) {
    var eases = easesFrom(middle);
    if (eases.length) post({type: "buttons", eases: eases});
    if (typeof previousAnswer === "function") return previousAnswer.apply(this, arguments);
  };
  var previousQuestion = window.showQuestion;
  window.showQuestion = function (middle) {
    var due = dueFrom(middle);
    if (due !== null) post({type: "due", remaining: due});
    if (typeof previousQuestion === "function") return previousQuestion.apply(this, arguments);
  };
})();
</script>
"""


def inject_reviewer(web_content: object, package_id: str) -> None:
    base = f"/_addons/{package_id}/web"
    css = f"{base}/hud.css"
    rules = f"{base}/reliquary_rules.js"
    hud = f"{base}/hud.js"
    if css not in web_content.css:
        web_content.css.append(css)
    if rules not in web_content.js:
        web_content.js.append(rules)
    if hud not in web_content.js:
        web_content.js.append(hud)
    if "RELIQUARY_EMBEDDED" not in web_content.head:
        web_content.head += (
            "<script>window.RELIQUARY_EMBEDDED=true;"
            "window.RELIQUARY_MANUAL_TICK=false;</script>"
        )
    if "reliquary-mount" not in web_content.body:
        web_content.body += MOUNT + "<script>document.body.classList.add('reliquary-embedded');</script>"


def inject_bottom(web_content: object) -> None:
    if "reliquary-button-observer" in web_content.head:
        return
    web_content.head += BUTTON_OBSERVER

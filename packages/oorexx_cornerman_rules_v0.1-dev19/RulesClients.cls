/* RulesClients.cls -- the files that go beside pasted code. MADE BY bin/clients.rex
 *  from clients/: change them there, then run it again.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
::class RulesClients public
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-24"
/* one file: name and text */
::method file class
  use strict arg name
  d = .directory~new; d['name'] = name; d['text'] = .resources[name~upper]~makeString('L', '0A'x) || '0A'x; return d
::resource "cornerman_rules.py" end "::ENDOFCLIENT"
"""cornerman_rules.py -- ask a decision endpoint. One file, no other packages.
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.

    from cornerman_rules import decide
    if decide("checkPermitted", age=44, place="Wales")["permitted"] == "yes": ...

The key comes from the environment: CORNERMAN_KEY. CORNERMAN_STAGE is dev, live
or prod (prod when absent). CORNERMAN_TIMEOUT is in seconds (90 when absent: an
endpoint may ask an LLM). There is no default answer: without a decision,
decide raises NoDecision, and its status and needs say why.
"""
import json
import os
import urllib.error
import urllib.request

SITE = "https://cornerman.rasenfalcon.com"


class NoDecision(Exception):
    """receipt: for a call about a person that decided nothing. Keep it."""
    def __init__(self, why, status="NO_ANSWER", needs=(), receipt=None):
        super().__init__(why)
        self.status, self.needs, self.receipt = status, list(needs), receipt


class Decision(dict):
    """The results by name; answer is everything that came back, with because,
    release, rulesChangeOn, and, for a decision about a person, receipt and notice."""
    answer = {}


class _Stay(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):  # the key goes to one address only
        return None


def decide(endpoint, parameters=None, *, answers=None, **more):
    site = os.environ.get("CORNERMAN_URL", SITE).rstrip("/")
    if not site.startswith(("https://", "http://127.0.0.1:", "http://localhost:")):
        raise NoDecision("the address must begin with https://")
    body = {"parameters": {**(parameters or {}), **more}, "stage": os.environ.get("CORNERMAN_STAGE", "prod")}
    if answers:
        body["answers"] = answers
    key = os.environ.get("CORNERMAN_KEY", "").strip()
    if not all(32 < ord(c) < 127 for c in key):   # an error of http.client would print the key
        raise NoDecision("CORNERMAN_KEY holds a character that no key has")
    call = urllib.request.Request(site + "/api/decide/" + urllib.request.quote(endpoint, safe=""), json.dumps(body).encode(),
                                  {"content-type": "application/json", "authorization": "Bearer " + key})
    try:
        with urllib.request.build_opener(_Stay).open(call, timeout=float(os.environ.get("CORNERMAN_TIMEOUT", "90"))) as r:
            text, code = r.read(), r.status
    except urllib.error.HTTPError as e:
        text, code = e.read(), e.code
    except OSError as e:
        raise NoDecision("no answer: %s" % e) from None
    try:
        got = json.loads(text)
        status = got.get("status") or got.get("error") or got["code"]   # code: a refusal of Cornerman itself
    except (ValueError, KeyError, AttributeError, TypeError):
        raise NoDecision("the answer cannot be read (HTTP %s)" % code) from None
    if status != "DECIDED":
        needs = [x["parameter"] for x in got.get("missing", [])] + [x["field"] for x in got.get("invalid", [])] + [x["question"] for x in got.get("open", [])]
        why = got.get("why") or got.get("detail") or ", ".join(needs)
        if code == 401:
            why += ". Make a key on the page /programs and put it into CORNERMAN_KEY"
        raise NoDecision("%s: %s: %s" % (endpoint, status, why), status, needs, got.get("receipt"))
    d = Decision(got["result"])
    d.answer = got
    return d
::ENDOFCLIENT
::resource "decide.cls" end "::ENDOFCLIENT"
/* decide.cls -- ask a decision endpoint from ooRexx. It uses curl, and hands the
 *  key over on standard input, where no process list shows it.
 *     d = .Decide~ask("checkPermitted", .Decide~with("age", 44, "place", "Wales"))
 *     if d["permitted"] == "yes" then ...
 *  Without a decision it raises: there is no default answer. Numbers go as
 *  numbers; .true and .false as .JSONBoolean~true and ~false.
 *  Environment: CORNERMAN_KEY, CORNERMAN_STAGE (prod when absent), CORNERMAN_URL,
 *  CORNERMAN_TIMEOUT in seconds (90 when absent: an endpoint may ask an LLM).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::requires "json.cls"
::class Decide public
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-23"
::method with class                /* names and values, two by two */
  d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = arg(i + 1); end; return d
::method ask class
  use strict arg endpoint, parameters = (.directory~new)
  site = value("CORNERMAN_URL", , "ENVIRONMENT"); if site == "" then site = "https://cornerman.rasenfalcon.com"
  if site~left(8) \== "https://" & site~left(17) \== "http://127.0.0.1:" then raise syntax 88.900 array("the address must begin with https://")
  if endpoint~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-") > 0 then raise syntax 88.900 array("not an endpoint name:" endpoint)
  stage = value("CORNERMAN_STAGE", , "ENVIRONMENT"); if stage == "" then stage = "prod"
  most = value("CORNERMAN_TIMEOUT", , "ENVIRONMENT"); if \most~datatype("W") then most = 90
  key = value("CORNERMAN_KEY", , "ENVIRONMENT")~strip~strip("B", "0A"x)~strip("B", "0D"x)
  if key~verify(xrange("21"x, "7E"x)) > 0 then raise syntax 88.900 array("CORNERMAN_KEY holds a character that no key has")
  b = .directory~new; b["parameters"] = parameters; b["stage"] = stage; body = .json~new~toJson(b)~changeStr("0D"x, "")~changeStr("0A"x, " ")
  in_ = .array~of('url = "' || site || '/api/decide/' || endpoint || '"', 'header = "content-type: application/json"', 'header = "authorization: Bearer' key~changeStr("\", "\\")~changeStr('"', '\"') || '"', 'data-binary = "' || body~changeStr("\", "\\")~changeStr('"', '\"') || '"', "silent", 'write-out = "\n%{http_code}"', "max-time =" most)
  out = .array~new; address system "curl --config -" with input using (in_) output using (out)
  if rc \= 0 then raise syntax 88.900 array("no answer: curl ended with" rc)
  http = out[out~items]; a = self~read(out~section(1, out~items - 1)~makeString("L", "0A"x))
  if \a~isA(.Directory) then raise syntax 88.900 array("the answer cannot be read (HTTP" http || ")")
  if a["status"]~string \== "DECIDED" then do
    w = a["status"]; if w == .nil then w = a["error"]; if w == .nil then w = a["code"]      /* code: a refusal of Cornerman itself */
    t = a["why"]; if t == .nil then t = a["detail"]; if t == .nil then t = ""; if http == 401 then t = t || ". Make a key on the page /programs and put it into CORNERMAN_KEY"
    raise syntax 88.900 array(endpoint "gave no decision:" w~string || ":" t~string)
  end
  return a["result"]
::method read class private
  use strict arg text
  signal on syntax name no
  return .json~new~fromJson(text)
no:
  return .nil
::ENDOFCLIENT
::resource "decide.js" end "::ENDOFCLIENT"
/* decide.js -- shows a part of a page only when the rules say so.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.
 *
 *   <script src="decide.js" data-key="PUBLIC-KEY" defer></script>
 *   <div data-decide="ENDPOINT" data-with="age: #age, place: #place"
 *        data-show="permitted = yes" hidden> ... </div>
 *
 * data-with   parameter: CSS selector of an input, or parameter: 'fixed text'
 * data-show   result = value (or value|value). Anything else keeps it hidden
 * data-text   puts this result into the element as text
 * What is hidden is still in the page. This is for what people see; the server
 * must ask again before it does anything. From a script: await decide(name, {...}).
 */
(function () {
  "use strict";
  var tag = document.currentScript, site = (tag.dataset.url || new URL(tag.src).origin).replace(/\/$/, ""), key = tag.dataset.key || "";

  async function decide(name, parameters) {
    var stop = new AbortController(), timer = setTimeout(function () { stop.abort(); }, 10000);
    try {
      var r = await fetch(site + "/api/public/" + encodeURIComponent(name), {
        method: "POST", mode: "cors", credentials: "omit", cache: "no-store", redirect: "error", referrerPolicy: "origin", signal: stop.signal,
        headers: { "content-type": "application/json", "decision-key": key }, body: JSON.stringify({ parameters: parameters || {} })
      });
      var d = await r.json();
      if (!r.ok || typeof d.status !== "string") throw new Error("no decision (" + r.status + ")");
      return d;                       /* status, result, needs */
    } finally { clearTimeout(timer); }
  }

  function parts(text) {              /* a: #x, b: 'y, z' */
    var out = [], re = /\s*([^:,\s]+)\s*:\s*('[^']*'|[^,]+)\s*(?:,|$)/g, m;
    while ((m = re.exec(text || "")) !== null) out.push([m[1], m[2].trim()]);
    return out;
  }
  function read(what) {
    if (what[0] === "'") return what.slice(1, -1);
    var e = document.querySelector(what); if (!e) return undefined;
    if (e.type === "radio") { e = document.querySelector('input[type=radio][name="' + CSS.escape(e.name) + '"]:checked'); return e ? e.value : undefined; }
    if (e.type === "checkbox") return e.checked;
    var v = "value" in e ? e.value : e.textContent.trim(); if (v === "") return undefined;
    if (e.type === "number" || e.type === "range" || e.dataset.type === "number") { v = Number(v); return Number.isFinite(v) ? v : undefined; }
    return v;
  }
  function watch(box) {
    var list = parts(box.dataset.with), turn = 0, wait = null;
    async function ask() {
      var mine = ++turn, p = {}, d = null; box.hidden = true;
      list.forEach(function (x) { var v = read(x[1]); if (v !== undefined) p[x[0]] = v; });
      try { d = await decide(box.dataset.decide, p); } catch (e) { d = { status: "NO_ANSWER", result: {}, needs: [] }; }
      if (mine !== turn) return;      /* an older answer never overtakes a newer question */
      var ok = false, m = /^\s*([^=\s]+)\s*=\s*(.+?)\s*$/.exec(box.dataset.show || "");
      if (d.status === "DECIDED" && m && Object.prototype.hasOwnProperty.call(d.result, m[1])) ok = m[2].split("|").some(function (v) { return v.trim() === String(d.result[m[1]]); });
      if (d.status === "DECIDED" && box.dataset.text && Object.prototype.hasOwnProperty.call(d.result, box.dataset.text)) { box.textContent = String(d.result[box.dataset.text]); if (!m) ok = true; }
      box.hidden = !ok; box.dispatchEvent(new CustomEvent("decided", { bubbles: true, detail: d }));
    }
    function soon() { turn++; box.hidden = true; clearTimeout(wait); wait = setTimeout(ask, 250); }
    document.addEventListener("input", function (e) { if (list.some(function (x) { return x[1][0] !== "'" && e.target.matches && (e.target.matches(x[1]) || (e.target.type === "radio" && (document.querySelector(x[1]) || {}).name === e.target.name)); })) soon(); });
    ask();
  }
  window.decide = decide;
  function start() { document.querySelectorAll("[data-decide]").forEach(watch); }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start); else start();
})();
::ENDOFCLIENT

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

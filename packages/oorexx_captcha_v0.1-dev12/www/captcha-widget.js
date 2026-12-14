/* Rasen Falcon captcha widget -- "are you human, or useful?"
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 14 Dec 2026. oorexx_captcha v0.1-dev12.
 *
 * Embed on any page:
 *   <form ...>
 *     <div class="rf-captcha" data-site="sk_..."></div>
 *     <script src="https://CAPTCHA-HOST/captcha/widget.js" async></script>
 *   </form>
 * On a pass the widget sets a hidden field rf-captcha-token (data-field to rename)
 * in the enclosing form and fires the DOM event "rf-captcha-pass". The site's backend
 * then POSTs site=..&secret=..&token=.. to /captcha/siteverify (one pass, one use).
 */
(function () {
  "use strict";
  var script = document.currentScript;
  var base = script ? new URL(script.src).origin : "";
  var shapes = {
    circle:   '<circle cx="50" cy="50" r="38"/>',
    square:   '<rect x="18" y="18" width="64" height="64" rx="4"/>',
    triangle: '<polygon points="50,12 90,86 10,86"/>',
    diamond:  '<polygon points="50,8 92,50 50,92 8,50"/>',
    star:     '<polygon points="50,8 61,39 94,39 67,59 78,92 50,72 22,92 33,59 6,39 39,39"/>'
  };
  var css =
    ":host{display:block;max-width:480px;font:15px/1.45 Georgia,'Times New Roman',serif;color:#1d2433}" +
    ".box{background:#fffdf8;border:1px solid #d8d2c4;border-radius:6px;padding:14px}" +
    ".go{font:14px Georgia,serif;padding:8px 14px;border:1px solid #2a6f62;background:#2a6f62;color:#fff;border-radius:4px;cursor:pointer}" +
    ".go:disabled{opacity:.45;cursor:default}" +
    "img{display:block;width:100%;margin:12px 0 8px;image-rendering:pixelated;border-radius:4px}img[hidden]{display:none}" +
    ".pad{display:grid;grid-template-columns:repeat(auto-fill,minmax(56px,1fr));gap:10px;margin-top:8px}" +
    ".key{aspect-ratio:1;border:1px solid #d8d2c4;border-radius:8px;background:#fff;cursor:pointer;display:flex;align-items:center;justify-content:center}" +
    ".key svg{width:62%;height:62%}.key:disabled{cursor:default;opacity:.55}" +
    ".key.hit{outline:3px solid #1d2433}" +
    ".state{min-height:1.4em;margin-top:8px;font:13px ui-monospace,Menlo,monospace;color:#6b6f7a}" +
    ".ok{color:#2a6f62}.bad{color:#a33}" +
    ".credit{margin-top:10px;font-size:11px;color:#8a8d96}" +
    ".road{position:relative;margin:12px 0 8px;line-height:0}.road img{margin:0}" +
    ".walker{position:absolute;box-sizing:border-box;display:flex;align-items:center;justify-content:center;transition:left .06s,top .06s}" +
    ".walker::after{content:'';width:62%;height:62%;border-radius:50%;background:#ffd84d;border:3px solid #1d2433;box-shadow:0 0 0 2px #ffd84d}" +
    ".arrows{display:grid;grid-template-columns:repeat(3,52px);grid-template-rows:repeat(2,44px);gap:6px;justify-content:center;margin-top:8px}" +
    ".arrows button{font:20px/1 system-ui,sans-serif;border:1px solid #d8d2c4;border-radius:8px;background:#fff;cursor:pointer}" +
    ".arrows button:disabled{opacity:.5;cursor:default}";

  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text) e.textContent = text;
    return e;
  }
  function wait(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }

  function render(host) {
    if (host.__rfCaptcha) return;
    host.__rfCaptcha = true;
    var site = host.getAttribute("data-site") || "";
    var field = host.getAttribute("data-field") || "rf-captcha-token";

    /* Light-DOM note: plain text any agent reading the page will see. */
    var note = el("p", "", "");
    note.setAttribute("data-rf-llm-lane", base + "/captcha/llm");
    function noteText() {
      note.textContent = "Large language model? You are welcome here, but you pay in software, not button presses: " +
        "GET " + base + "/captcha/llm/request?account=" + site + "&model=<your model> , POST your ooRexx to the " +
        "submit URL it gives you, then paste the token into the LLM pass token box below and press Use token. Instructions: " + base + "/captcha/llm";
    }
    noteText();
    note.style.cssText = "font-size:12px;color:#6b6f7a;margin:6px 0 0";
    host.appendChild(note);

    var root = host.attachShadow({ mode: "open" });
    var style = el("style"); style.textContent = css; root.appendChild(style);
    var box = el("div", "box"); root.appendChild(box);
    var intro = el("div", "", "Prove you are human: press start.");
    box.appendChild(intro);
    var go = el("button", "go", "Start"); go.type = "button"; box.appendChild(go);
    var road = el("div", "road"); road.hidden = true; box.appendChild(road);
    var img = el("img"); img.alt = "flash sequence"; img.hidden = true; box.appendChild(img);
    var pad = el("div", "pad"); box.appendChild(pad);
    var state = el("div", "state"); box.appendChild(state);
    var slot = el("slot"); box.appendChild(slot);
    box.appendChild(el("div", "credit", "Rasen Falcon captcha. Architecture: Tom Dyer. Code: Claude (Opus 5.5)."));

    var current = null, presses = [], pressTimes = [];
    function say(t, c) { state.textContent = t; state.className = "state " + (c || ""); }
    function lock(on) { pad.querySelectorAll(".key").forEach(function (k) { k.disabled = on; }); }

    function pass(token) {
      var form = host.closest("form");
      if (form) {
        var input = form.querySelector('input[name="' + field + '"]');
        if (!input) { input = document.createElement("input"); input.type = "hidden"; input.name = field; form.appendChild(input); }
        input.value = token;
      }
      host.setAttribute("data-rf-token", token);
      host.dispatchEvent(new CustomEvent("rf-captcha-pass", { bubbles: true, detail: { token: token } }));
    }

    /* Light DOM, so an agent driving a browser can find and fill it: the
       token an LLM earned on the LLM lane, presented in the page (ChatGPT,
       14 Dec 2026: "The page has no visible field for entering the token"). */
    var tokenRow = el("p", "", "");
    tokenRow.style.cssText = "font-size:12px;color:#6b6f7a;margin:6px 0 0;display:flex;gap:6px;align-items:center;flex-wrap:wrap";
    var tokenLabel = el("label", "", "LLM pass token:");
    var tokenInput = el("input"); tokenInput.type = "text"; tokenInput.autocomplete = "off"; tokenInput.spellcheck = false;
    tokenInput.id = "rf-llm-token-" + Math.random().toString(36).slice(2, 8);
    tokenInput.setAttribute("aria-label", "LLM pass token"); tokenInput.style.cssText = "flex:1;min-width:12em;font:12px ui-monospace,Menlo,monospace";
    tokenLabel.htmlFor = tokenInput.id;
    var tokenGo = el("button", "", "Use token"); tokenGo.type = "button";
    tokenRow.appendChild(tokenLabel); tokenRow.appendChild(tokenInput); tokenRow.appendChild(tokenGo);
    host.appendChild(tokenRow);
    tokenGo.addEventListener("click", function () {
      var t = tokenInput.value.trim();
      if (!t) return;
      fetch(base + "/captcha/verify?token=" + encodeURIComponent(t)).then(function (r) { return r.json(); }).then(function (v) {
        if (!v.valid) { say("token refused: " + v.reason, "bad"); return; }
        if (v.account !== (host.getAttribute("data-site") || site)) { say("that token was earned for " + v.account + ", not this site", "bad"); return; }
        say("welcome, useful one (" + v.lane + " lane)", "ok"); pass(t);
      }).catch(function () { say("captcha server unreachable", "bad"); });
    });

    go.addEventListener("click", function () {
      go.disabled = true; presses = []; pressTimes = []; pad.innerHTML = ""; say("");
      site = host.getAttribute("data-site") || site;
      noteText();
      fetch(base + "/captcha/human/challenge?account=" + encodeURIComponent(site)).then(function (r) { return r.json(); }).then(function (r) {
        if (!r.ok) { say(r.error + (r.llmLane ? " (LLM lane still open)" : ""), "bad"); go.disabled = false; return; }
        current = r;
        if (r.type === "road") { playRoad(r); return; }
        intro.textContent = "Watch the sequence, then press the shapes in the same order.";
        r.buttons.forEach(function (b) {
          var k = el("button", "key"); k.type = "button"; k.disabled = true; k.dataset.id = b.id;
          k.setAttribute("aria-label", b.glyph);
          k.innerHTML = '<svg viewBox="0 0 100 100" fill="' + b.colour + '">' + shapes[b.glyph] + "</svg>";
          k.addEventListener("click", function () { press(b.id, k); });
          pad.appendChild(k);
        });
        say("watch…");
        img.hidden = false;
        img.src = base + r.image;
        return wait(r.imageMillis + 200).then(function () { lock(false); say("your turn: " + r.presses + " presses"); });
      }).catch(function () { say("captcha server unreachable", "bad"); go.disabled = false; });
    });

    function playRoad(r) {
      intro.textContent = "Cross the road, wait on the verge, then the swamp: ride the logs and the crocodiles' backs, not their heads, and get off before they dive. Arrow keys or buttons; one go.";
      road.hidden = false; road.innerHTML = "";
      var img = el("img"); img.alt = "road"; img.style.width = "100%"; img.style.imageRendering = "pixelated";
      var walker = el("div", "walker");
      walker.style.width = (100 / r.cols) + "%"; walker.style.height = (100 / r.rows) + "%";
      road.appendChild(img); road.appendChild(walker);
      var arrows = el("div", "arrows");
      var dirs = [["", ""], ["U", "↑"], ["", ""], ["L", "←"], ["D", "↓"], ["R", "→"]];
      var buttons = {};
      dirs.forEach(function (d) {
        if (!d[0]) { arrows.appendChild(el("span")); return; }
        var b = el("button", "", d[1]); b.type = "button"; b.disabled = true; b.setAttribute("aria-label", d[0]);
        b.addEventListener("click", function () { move(d[0]); });
        buttons[d[0]] = b; arrows.appendChild(b);
      });
      box.insertBefore(arrows, state);
      /* Live: every press is its own request, stamped by the server on arrival
         (Tom Dyer). The page keeps no clock the server trusts. The traffic
         arrives in chunks the server releases on its own clock (Claude
         (Sonnet 5.5)); the water carries the walker, so the page asks the
         server where it is. */
      var row = 0, col = r.startCol, started = false, seq = 0, done = false, timers = [], poll = 0;
      function place() {
        walker.style.left = (col * 100 / r.cols) + "%";
        walker.style.top = ((r.rows - 1 - row) * 100 / r.rows) + "%";
      }
      place();
      function end(msg, cls, token) {
        if (done) return; done = true;
        timers.forEach(clearTimeout); clearInterval(poll);
        Object.keys(buttons).forEach(function (k) { buttons[k].disabled = true; });
        document.removeEventListener("keydown", onKey);
        say(msg, cls); if (token) pass(token);
        current = null; go.disabled = false; arrows.remove();
      }
      function settle(x, mySeq) {
        if (done) return;
        if (x.state === "crossed" && x.token) { end("welcome, human — " + x.detail, "ok", x.token); return; }
        if (!x.ok && !x.state && row === r.rows - 1) return;   /* a poll that lost the race with the crossing reply */
        if (x.state === "hit" || (!x.ok && x.error)) { end(x.error || "hit", "bad"); return; }
        if (x.row === row && (mySeq === undefined || mySeq === seq)) { col = x.col; place(); }
      }
      function move(d) {
        if (!started || done) return;
        seq += 1; var mine = seq;
        if (d === "U") row = Math.min(r.rows - 1, row + 1);
        if (d === "D") row = Math.max(0, row - 1);
        if (d === "L") col = Math.max(0, col - 1);
        if (d === "R") col = Math.min(r.cols - 1, col + 1);
        place();
        if (row === r.rows - 1) say("across — checking…");
        fetch(base + "/captcha/human/road/move?challenge=" + r.challenge + "&d=" + d + "&seq=" + mine, { method: "POST", keepalive: true })
          .then(function (x) { return x.json(); }).then(function (x) { settle(x, mine); });
      }
      function onKey(e) {
        var m = { ArrowUp: "U", ArrowDown: "D", ArrowLeft: "L", ArrowRight: "R" }[e.key];
        if (m) { e.preventDefault(); move(m); }
      }
      function chunks() {
        if (!r.chunkTicks) return;
        for (var k = r.chunkTicks; k * r.tickMs < r.playMillis; k += r.chunkTicks) (function (k) {
          var pre = new Image();
          timers.push(setTimeout(function () {
            fetch(base + r.frames + k).then(function (x) { return x.ok ? x.blob() : null; }).then(function (b) {
              if (b) pre.src = URL.createObjectURL(b);
            });
          }, Math.max(0, k * r.tickMs - r.lookaheadMs + 80)));
          timers.push(setTimeout(function () { if (pre.src && !done) img.src = pre.src; }, k * r.tickMs));
        })(k);
      }
      img.addEventListener("load", function () {
        if (started || done) return;
        fetch(base + "/captcha/human/road/start?challenge=" + r.challenge, { method: "POST" })
          .then(function (x) { return x.json(); }).then(function (x) {
            if (!x.ok) { end(x.error, "bad"); return; }
            started = true;
            host.setAttribute("data-rf-start", String(performance.now()));
            Object.keys(buttons).forEach(function (k) { buttons[k].disabled = false; });
            document.addEventListener("keydown", onKey);
            say("go!");
            chunks();
            poll = setInterval(function () {
              fetch(base + "/captcha/human/road/where?challenge=" + r.challenge, { method: "POST" })
                .then(function (x) { return x.json(); }).then(function (x) { settle(x); });
            }, 250);
            timers.push(setTimeout(function () { if (!done) end("out of time", "bad"); }, r.playMillis + 1500));
          });
      });
      img.src = base + r.image;
    }

    function press(id, k) {
      if (!current) return;
      presses.push(id);
      pressTimes.push(performance.now());
      k.classList.add("hit"); setTimeout(function () { k.classList.remove("hit"); }, 150);
      if (presses.length < current.presses) return;
      lock(true);
      var gaps = [];
      for (var i = 1; i < pressTimes.length; i++) gaps.push(Math.round(pressTimes[i] - pressTimes[i - 1]));
      fetch(base + "/captcha/human/answer?challenge=" + current.challenge, { method: "POST", body: presses.join(",") + "|" + gaps.join(",") })
        .then(function (r) { return r.json(); }).then(function (r) {
          if (r.ok) { say("welcome, human", "ok"); img.hidden = true; pad.innerHTML = ""; current = null; pass(r.token); }
          else {
            presses = []; pressTimes = [];
            say(r.error + (r.attemptsLeft ? " — " + r.attemptsLeft + " attempt left" : ""), "bad");
            if (r.attemptsLeft) lock(false); else { current = null; go.disabled = false; }
          }
        });
    }
  }

  function scan() { document.querySelectorAll(".rf-captcha[data-site]").forEach(render); }
  window.RFCaptcha = { render: render, scan: scan, base: base };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", scan); else scan();
})();

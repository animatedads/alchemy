/* As400Web5250.cls - a 5250 in a browser: the address /5250 of the web console.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * The screen is the one of a session (As400Session), drawn as text with its input fields in their places.  A turn is a form: what was changed, and the
 * key.  All of it works without a script; a small one gives the keys of the keyboard, F1 to F24, and puts the cursor where it belongs.
 * It needs no sign on of the console: the sign on is that of the terminal. */
::requires "As400Core.cls"
::requires "As400Http.cls"
::requires "As400Session.cls"

::class As400WebTerminal public
::attribute token get
::attribute secret get
::attribute session get
::attribute device get
::attribute last
::attribute shown                          /* name of the field -> what stood in it */
::attribute note                           /* line 25: why the last turn was not taken */
::method init
  expose token secret session device
  use strict arg session, device
  token = as400Unguessable(32, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"); secret = as400Unguessable(32, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"); self~last = time("F"); self~shown = .directory~new; self~note = ""

/* the wrong passwords are counted by the address that they came from */
::class As400WebDoor
::method init
  expose server address
  use strict arg server, address
::method check
  expose server address
  use strict arg user, password
  return server~admits(address, user, password)

::class As400WebTerminals public inherit As400Module
::constant MOST 20
::constant IDLE 3600                       /* seconds without a turn; 300 before the sign on */
::method init
  expose server all
  use strict arg server
  all = .directory~new
::method items
  expose all
  return all~items
::method tick
  expose all
  numeric digits 20; now = time("F"); do t over all~allIndexes; x = all[t]; limit = self~IDLE; if x~session~job == .nil then limit = 300; if (now - x~last) % 1000000 > limit then self~leave(t); end
::method closeAll
  expose all
  do t over all~allIndexes; self~leave(t); end
::method leave private
  expose all server
  use strict arg t
  x = all~remove(t); if x == .nil then return; x~session~hangUp; self~named(x, "")
::method named private                     /* whose job is at the device */
  expose server
  use strict arg x, text
  d = server~system~qsys~find(x~device, "*DEVD"); if d \== .nil then d~jobName = text
::method answer
  expose all server
  use strict arg p, r
  if r~path == "/5250.js" then return .As400HttpAnswer~new(200, "text/javascript", .resources~keys~makeString("L", "0A"x)"0A"x)~add("Cache-Control", "max-age=3600"); if r~path \== "/5250" then return .As400HttpAnswer~error(404)
  x = all[r~cookie("T5250")]
  if r~method == "POST" then do
    if x == .nil then return self~back; f = r~form; if f["SECRET"] \== x~secret then return .As400HttpAnswer~error(403); x~last = time("F"); self~turn(x, f)
    if x~session~state == "ENDED" then do; self~leave(x~token); return self~sheet("The session is over", '<p>The session is over.</p><p><a href="/5250">A new one</a></p>', .false)~add("Set-Cookie", "T5250=; Path=/5250; Max-Age=0; HttpOnly; SameSite=Strict"); end
    if x~session~job == .nil then self~named(x, ""); else self~named(x, x~session~job~string); return self~back
  end
  if x == .nil then do
    if all~items >= self~MOST then do; a = self~sheet("No terminal is free", '<p>No terminal is free. Try again later.</p>', .false); a~status = 503; return a; end
    taken = .set~new; do v over all~allItems; taken~put(v~device); end; t = server~system~network~server("*TELNET"); if t \== .nil then do v over t~peers; taken~put(v~device); end
    d = server~system~network~deviceFor(taken); if d == .nil then do; a = self~sheet("No device", '<p>No device is varied on.</p>', .false); a~status = 503; return a; end
    s = .As400Session~new(server~system, d~name); s~authenticator = .As400WebDoor~new(server, p~from); s~graphical = .false; x = .As400WebTerminal~new(s, d~name); all[x~token] = x
    return self~draw(x)~add("Set-Cookie", "T5250=" || x~token"; Path=/5250; HttpOnly; SameSite=Strict")
  end
  return self~draw(x)
::method back private
  return .As400HttpAnswer~new(303)~add("Location", "/5250")~add("Cache-Control", "no-store")
/* what came back -> NAME=value; NAME=value; KEY */
::method turn private
  use strict arg x, f
  s = x~session; x~note = ""; key = f["KEY"]; if key == .nil then key = "ENTER"; key = key~upper
  if key == "PRINT" then do; x~note = s~printScreen; return; end
  if key == "SYSREQ" then do; x~note = s~systemRequest(""); return; end
  if key \== "ENTER" & key \== "PAGEUP" & key \== "PAGEDOWN" then if \(key~left(1) == "F" & key~substr(2)~datatype("W")) then do; x~note = "That key does nothing here."; return; end; else if key~substr(2) < 1 | key~substr(2) > 24 then do; x~note = "That key does nothing here."; return; end
  t = ""
  if key~left(1) \== "F" | key == "F4" | s~keepsData(key) then do n over x~shown~allIndexes~sort
    was = x~shown[n]; v = ""; same = .true
    do k = 1 to was[2]~items; p = f["F"k"_"n]; w = was[2][k]; if p == .nil then p = was[1][k]; p = p~translate("  ", "0D0A"x); if p \== was[1][k] then same = .false; if p~verify(xrange("20"x, "7E"x)) > 0 then do; x~note = "A 5250 has only the characters from blank to ~ here."; return; end; if p~length > w & k = was[2]~items then p = p~left(w); if k < was[2]~items then p = p~left(w); v = v || p; end
    if same then iterate
    if was[3] then do; v = v~strip; if v~left(1) == "-" then v = v~substr(2)~strip"-"; end
    v = v~changeStr(";", "1C"x); if s~keepsBlanks then do; k = v~verify(" "); if k > 1 then v = copies("1F"x, k - 1) || v~substr(k); end; t = t || n"="v~strip("T")"; "
  end
  x~note = s~send(t || key)
/* ---- the screen ---- */
::method draw private
  expose server
  use strict arg x
  s = x~session; x~shown = .directory~new; if s~state == "WAITS" then return self~sheet("5250", '<pre class="tube" aria-label="Screen">'as400Html(s~screen~makeString("L", "0A"x)~translate(" ", "00"x))'</pre><p role="status">The program waits for an entry of a data queue. This page looks again every two seconds.</p>'self~keysOf(x, "SYSREQ|Sys_Request"), .true)~add("Refresh", "2")
  lines = s~screen; rows = .array~new; do i = 1 to 24; rows~append(.array~new); end
  do q over s~layout                       /* a field that goes on in the next line is a piece in each of them */
    row = q[1]; col = q[2]; left = q[3]; widths = .array~new; do while left > 0 & row <= 24 & col <= 80; w = min(left, 81 - col); widths~append(w); rows[row]~append(.array~of(row, col, w, q[4], q[5], q[6], q[7], widths~items)); left -= w; row += 1; col = 1; end
    if q[4] then x~shown[q[7]] = .array~of(.array~new, widths, q[8])
  end
  out = .MutableBuffer~new; first = .true
  do i = 1 to 24
    l = ""; if lines~hasIndex(i) then l = lines[i]~translate(" ", "00"x); l = l~left(80); at = 1; list = rows[i]~sortWith(.As400ByColumn~new)
    do q over list
      if q[2] < at | q[2] > 80 then iterate; out~append(as400Html(l~substr(at, q[2] - at))); w = q[3]; v = l~substr(q[2], w); at = q[2] + w
      if q[4] then do
        if q[6] then v = ""; else v = v~translate(" ", "_")~strip("T"); if \q[6] & l~substr(q[2], w)~strip \== "" & l~substr(q[2], w)~translate("", "_ ") \== "" then v = l~substr(q[2], w)~strip("T", "_")~strip("T")
        x~shown[q[7]][1][q[8]] = v; out~append('<input name="F'q[8]'_'as400Html(q[7])'" class="w'w word("plain bright", 1 + q[5])'" maxlength="'w'" value="'as400Html(v)'" aria-label="'as400Html(q[7])'"'); if q[6] then out~append(' type="password" autocomplete="off"'); else out~append(' autocomplete="off" autocapitalize="characters" spellcheck="false"'); if first then out~append(" autofocus"); first = .false; out~append(">")
      end
      else if q[6] then out~append(copies(" ", w)); else if q[5] then out~append('<b>'as400Html(v)'</b>'); else out~append(as400Html(v))
    end
    out~append(as400Html(l~substr(at))"0A"x)
  end
  note = '<p class="note" role="alert">'as400Html(x~note)'</p>'; x~note = ""
  keys = "ENTER|Enter F1|F1 F3|F3 F4|F4 F5|F5 F6|F6 F7|F7 F8|F8 F9|F9 F10|F10 F11|F11 F12|F12 F13|F13 F14|F14 F15|F15 F16|F16 PAGEUP|Page_up PAGEDOWN|Page_down SYSREQ|Sys_Request PRINT|Print"
  return self~sheet("5250" x~device, self~keysOf(x, keys, '<pre class="tube">'out~string'</pre>'note), .true)
::method keysOf private
  use strict arg x, keys, inner = ""
  t = '<form method="post" action="/5250" id="turn" autocomplete="off"><input type="hidden" name="secret" value="' || x~secret'">'; more = '<div class="keys">'; do k over keys~makeArray(" "); parse var k n "|" text; more = more'<button name="key" value="'n'">'text~translate(" ", "_")'</button>'; end
  return t'<button name="key" value="ENTER" class="default" tabindex="-1" aria-hidden="true">Enter</button>'inner || more'</div></form>'      /* the first button is the one that the key Enter of a browser means */
::method sheet private
  use strict arg title, body, script
  js = ""; if script then js = '<script src="/5250.js" defer></script>'
  a = .As400HttpAnswer~new(200, "text/html; charset=utf-8", '<!DOCTYPE html>'"0A"x'<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>'as400Html(title)'</title><link rel="stylesheet" href="/5250.css">'js'</head><body>'body'</body></html>'"0A"x)
  return a~add("Content-Security-Policy", "default-src 'none'; script-src 'self'; style-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'")~add("X-Content-Type-Options", "nosniff")~add("Referrer-Policy", "same-origin")~add("Cache-Control", "no-store")
::method style
  t = .resources~tube~makeString("L", "0A"x); do i = 1 to 80; t = t || "0A"x || ".w"i"{width:"i"ch}"; end; return .As400HttpAnswer~new(200, "text/css", t)~add("Cache-Control", "max-age=3600")
::class As400ByColumn inherit Comparator
::method compare
  use strict arg a, b
  return (a[2] - b[2])~sign

::resource tube
body{margin:0;padding:1rem;background:#0b0f0c;color:#7dea9a;font:16px/1.4 system-ui,sans-serif}a{color:#9fd0ff}
.tube{margin:0;overflow-x:auto;font:1rem/1.35 ui-monospace,"Liberation Mono",Menlo,Consolas,monospace;font-variant-ligatures:none;color:#7dea9a}.tube b{color:#fff;font-weight:400}
.tube input{margin:0;padding:0;border:0;border-radius:0;outline:0;font:inherit;line-height:1.1;color:#9fe8ff;background:transparent;box-shadow:inset 0 -1px #4f9d68}.tube input.bright{color:#fff}.tube input:focus{background:#1d3a28;box-shadow:inset 0 -2px #fff}
.note{min-height:1.5rem;margin:.25rem 0;color:#ffb0a0}.keys{display:flex;flex-wrap:wrap;gap:.35rem}.keys button{min-height:2.25rem;padding:.25rem .7rem;font:inherit;font-size:.85rem;color:#c8f5d4;background:#16241b;border:1px solid #4f9d68;border-radius:4px;cursor:pointer}.keys button:hover{background:#22402d}button:focus-visible{outline:3px solid #9fd0ff}
.default{position:absolute;width:1px;height:1px;padding:0;border:0;overflow:hidden;clip-path:inset(50%)}
@media (max-width:900px){body{padding:.5rem}.tube{font-size:clamp(.3rem,1.9vw,1rem)}}
::END
::resource keys
"use strict";
(function () {
  var form = document.getElementById("turn"); if (!form) { return; }
  var sent = false;
  form.addEventListener("submit", function (e) { if (sent) { e.preventDefault(); } sent = true; });
  window.addEventListener("pageshow", function () { sent = false; });
  function press(key) {
    var b = Array.prototype.filter.call(form.querySelectorAll("button"), function (x) { return x.value === key; })[0];
    if (!b) { b = document.createElement("button"); b.name = "key"; b.value = key; b.className = "default"; form.appendChild(b); }
    form.requestSubmit(b);
  }
  document.addEventListener("keydown", function (e) {
    var m = /^F([1-9]|1[0-2])$/.exec(e.key);
    if (m && !e.ctrlKey && !e.altKey && !e.metaKey) { e.preventDefault(); press("F" + (Number(m[1]) + (e.shiftKey ? 12 : 0))); return; }
    if (e.key === "PageUp") { e.preventDefault(); press("PAGEUP"); }
    if (e.key === "PageDown") { e.preventDefault(); press("PAGEDOWN"); }
  });
}());
::END

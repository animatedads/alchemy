/* cagehost.rex FOLDER KEEPERFILE MINUTES - one Steel Cage in a sealed process.  Orders come as req.1.json, req.2.json and so on, each is done once,, answers go to ans.json, how it stands is in state.json.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.  It has no network and holds no key.  It ends when it is told to, when the keeper is gone, or when nobody used it for MINUTES. */
parse arg f keeper minutes .; signal on syntax name failed; .local~cage = .SteelCage~fromFile(f"/model", f"/disk"); .local~trial = .CageTrial~new(.cage, cageRead(f"/model")); .trial~settle; .local~labels = .directory~new; signal off syntax
next = 1; call tell; last = seconds(); looked = last
do forever
  do while \SysIsFile(f"/req."next".json"); call SysSleep 0.03; if SysIsFile(f"/stop") then exit 0; now = seconds(); if now - last > minutes * 60 then exit 0; if now - looked > 15 then do; looked = now; t = cageReadSoon(keeper); if t == .nil then exit 0; if now - t~word(1) > 60 then exit 0; x = .cage~turn; end; end
  last = seconds(); q = .json~fromJson(cageReadSoon(f"/req."next".json")); a = answer(q); a["n"] = .CageNumber~new(next); next += 1; a["stand"] = stand(); call tell; x = cageWrite(f"/ans.json", cageJson(a))
end
seconds: return .DateTime~new~fullDate / 1000000
tell: d = stand(); d["state"] = "UP"; x = cageWrite(f"/state.json", cageJson(d)); return
failed: d = .directory~new; d["state"] = "FAILED"; d["why"] = condition("O")~message; if d["why"] == .nil then d["why"] = condition("O")~errortext; say d["why"]; say condition("O")~traceback~toString; x = cageWrite(f"/state.json", cageJson(d)); exit 1
::routine stand                            /* what is off, what is cut, who is connected to whom, what was done */
  d = .directory~new; o = .array~new; c = .directory~new; at = .directory~new; do n over .cage~names; if .cage~isOff(n) then o~append(n); t = .cage~thing(n); if t~hasMethod("CONNECTEDTO") then if t~connectedTo \== "" then at[n] = t~connectedTo; else nop; else if t~hasMethod("WHERE") then if t~where~upper \== n then at[n] = t~where; end
  do n over .cage~cableNames; s = .cage~cableState(n); if s \== "" then c[n] = s; end
  all = .cage~steps; h = .array~new; do i = max(.trial~base + 1, all~items - 39) to all~items; t = all[i]; if .labels~hasIndex(i) then t = .labels[i]; else do; m = .trial~markOf(i); if m \== .nil then if m~abbrev("[test]") then t = m; end; h~append(t~left(200)~strip("T")); end; d["off"] = o; d["cables"] = c; d["connected"] = at; d["count"] = .CageNumber~new(all~items - .trial~base); d["steps"] = h; d["match"] = .CageYes~new(.trial~playing); d["setupTroubles"] = .trial~troubles; return d
::routine answer
  use strict arg q; a = .directory~new; a["ok"] = .CageYes~new(.true); signal on syntax name no
  select case q["do"]
    when "type" then do; out = .array~new; m = .cage~thing(q["machine"]); do l over q["lines"]; if m~hasMethod("SECRETLINE") then if m~secretLine(l) \== "" then .labels[.cage~steps~items + 1] = q["machine"]":" m~secretLine(l); t = .trial~seen(.cage~do(q["machine"]":" l)); if q["lines"]~items > 1 then out~append("> "l); if t \== "" then out~append(t); if out~toString~length > 60000 then leave; end; a["text"] = short(out~toString("L", "0A"x)); end
    when "key" then do
      hidden = .set~new; t = .cage~thing(q["machine"]); if t~hasMethod("SCREEN") then do; p = t~screen; if p \== .nil then do x over p["FIELDS"]; if x["HIDDEN"] = 1 then hidden~put(x["ROW"] x["COL"]); end; end
      say_ = ""; do x over q["fields"]; if hidden~hasIndex(x["row"] x["col"]) then say_ = say_ "****"; else say_ = say_ x["text"]; end; .trial~mark("key"); .labels[.cage~steps~items + 1] = q["machine"]":" || say_ "["q["key"]"]"          /* for the list of what was done: never a password */
      l = q["machine"]":" q["key"]; first = 1; do x over q["fields"]; if \first then l = l "/"; first = 0; l = l x["row"] x["col"] "x'" || x["text"]~string~c2x || "'"; end; a["text"] = short(.trial~seen(.cage~do(l))); call picture a, q["machine"]
    end
    when "web" then do                     /* dev12: a browser.  Its text in hexadecimal, so that a blank at its end and a new line arrive */
      m = .cage~thing(q["machine"]); if \m~hasMethod("WEBPAGE") then raise syntax 93.900 array(q["machine"] "is no PC with a web browser"); a["text"] = ""; did = 0; all = .array~new; if q["open"]~string \== "" then all~append("open" q["open"]); if q["back"] = 1 then all~append("back")
      do x over q["fields"]; all~append("fill" x["number"] "= x'" || x["text"]~string~c2x"'"); end; if q["click"]~string \== "" then all~append("click" q["click"]); if all~items = 0 then a["text"] = short(m~do("page"))
      do l over all; say_ = m~secretLine(l); if l~word(1) == "fill" & say_ == "" then do; parse var l what " = x'" hex "'"; say_ = what "=" hex~x2c~translate(" ", "0A0D"x)~left(80)~strip("T"); end; if say_ \== "" then .labels[.cage~steps~items + 1] = q["machine"]":" say_; t = .trial~seen(.cage~do(q["machine"]":" l)); did = 1; a["text"] = short(t); if t~abbrev("%") then leave; end
      if did & a["text"]~abbrev("Filled") | a["text"]~abbrev("Ticked") | a["text"]~abbrev("Cleared") | a["text"]~abbrev("Chosen") | a["text"]~abbrev("It is so") then a["text"] = a["text"] || "0A"x || short(m~do("page")); w = .directory~new; o = .array~new
      do t over m~things; e = .directory~new; do k over .array~of("kind", "label", "value", "to"); e[k] = t[k]; end; e["number"] = .CageNumber~new(t["number"]); e["secret"] = .CageYes~new(t["secret"] = 1); e["options"] = t["options"]; o~append(e); end; w["things"] = o; if q["picture"] = 1 then do; p = m~webPage; if p \== .nil then do k over p~allIndexes; w[k] = p[k]; end; end; a["web"] = w
    end
    when "screen" then do; if q["connect"]~string \== "" then a["text"] = short(.trial~seen(.cage~do(q["machine"]": connect" q["connect"]))); else a["text"] = ""; call picture a, q["machine"]; end
    when "break" then do; w = q["what"]; select case q["action"]; when "cut", "mend" then a["text"] = .cage~do(q["action"] w); when "off", "on" then a["text"] = .cage~do("power" q["action"] w); when "spoil" then a["text"] = .cage~do("spoil" w q["fault"]); end; end
    when "rewind" then do; a["text"] = .trial~back(q["count"]); do k over .labels~allIndexes; if k > .cage~steps~items then .labels~remove(k); end; end
    when "test" then do; .trial~fresh(q["sheet"]); d = .trial~test(q["from"]); a["results"] = d["results"]; a["next"] = d["next"]; a["text"] = ""; end
    when "play" then do; .trial~fresh(q["sheet"]); if q["over"] = 1 then a["text"] = .trial~over; else a["text"] = .trial~play; do k over .labels~allIndexes; if k > .trial~base then .labels~remove(k); end; end
    when "built" then do; if .trial~playing then raise syntax 93.900 array("a match runs. What is done in it is not kept"); b = .trial~built; a["built"] = b[1]; a["others"] = .CageNumber~new(b[2]); a["whys"] = b[3]; a["setup"] = .trial~setup; a["text"] = ""; end
    otherwise a["text"] = ""
  end
  return a
no: a["ok"] = .CageYes~new(.false); w = condition("O"); a["text"] = w~message; if a["text"] == .nil then a["text"] = w~errortext; return a
::routine picture; use strict arg a, n; t = .cage~thing(n); if \t~hasMethod("SCREEN") then return; p = t~screen; if p == .nil then do; a["lost"] = t~lost; return; end; s = .directory~new; s["rows"] = p["ROWS"]; s["row"] = .CageNumber~new(p["CURSOR"]~word(1)); s["col"] = .CageNumber~new(p["CURSOR"]~word(2)); o = .array~new
  do x over p["FIELDS"]; e = .directory~new; do k over .array~of("row", "col", "length"); e[k] = .CageNumber~new(x[k~upper]); end; e["hidden"] = .CageYes~new(x["HIDDEN"] = 1); e["numeric"] = .CageYes~new(x["NUMERIC"] = 1); e["text"] = x["TEXT"]; o~append(e); end; s["fields"] = o; a["screen"] = s; return
::routine short; use strict arg t; if t~length > 60000 then return t~left(60000) || "0A"x || "(cut here)"; return t
::requires "SteelCage.cls"
::requires "CageCore.cls"
::requires "CageTrial.cls"
::options digits 20

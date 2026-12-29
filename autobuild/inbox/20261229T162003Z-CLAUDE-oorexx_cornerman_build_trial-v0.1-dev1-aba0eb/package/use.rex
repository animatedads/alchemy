/* use.rex -- rebuilds what an agent set up from its calls, uses it, and compares with the right results. Calls nobody.
 *   rexx use.rex FOLDER RD|RH|CD|CH [detail]       Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg folder part detail .
exit .BuildUse~new~run(folder, part, detail)
::requires "RulesBench.cls"
::requires "CasesBench.cls"
::requires "GoldRules.cls"
::class BuildUse public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::method run
  use strict arg folder, part, detail
  kind = "rules"; if part~left(1) == "C" then kind = "cases"; whole = 0; n = 0; right = 0; wrong = 0; open = 0; guess = 0; hr = 0; tools = 0; refused = 0; tin = 0; tout = 0; usd = 0; secs = 0; jobs = 0; steady = 0
  lines = .stream~new("jobs/"kind".txt")~makeArray; id = ""
  do i = 1 to lines~items + 1; z = "== end"; if i <= lines~items then z = lines[i]; if z~left(3) == "== " then do
      if id~left(2) == part then do; jobs = jobs + 1; all = 0; of = 0; seen = ""
        do rep = 1 to 9; f = folder"/"id"."rep; if \SysFileExists(f".calls") then iterate; n = n + 1; of = of + 1; if kind == "rules" then m = self~rules(f, id, head, grids, detail); else m = self~cases(f, id, head, grids, detail)
          parse var m r w o g h note; right = right + r; wrong = wrong + w; open = open + o; guess = guess + g; hr = hr + h; good = (w + o + g = 0); if good then all = all + 1; seen = seen word("ALL-RIGHT" "right:"r"/wrong:"w"/undecided:"o"/guess:"g, 2 - good)
          parse value .AgentLoop~slurp(f".done") with a1 a2 a3 a4 a5 a6 .; if a1 \== "" then do; tools = tools + a1; refused = refused + a2; tin = tin + a3; tout = tout + a4; usd = usd + a5; secs = secs + a6; end; end
        whole = whole + all; if all = 0 | all = of then steady = steady + 1; if detail \== "" then say id~left(5) all "of" of "|" head~left(38) "|" seen~strip; end
      parse var z "== " id " | " head; id = id~strip; grids = .array~new; end
    else if z~left(3) == "-- " then grids~append(z~substr(4)); end
  if n = 0 then do; say "nothing to mark"; return 1; end
  say part":" whole "of" n "set up with everything right, for" jobs "jobs. Single calls: right" right", wrong" wrong", not decided" open", guessed where the text is open" guess "(left open:" hr")"
  if usd > 0 then say "  for one job:" (tools / n)~format(, 1) "tool uses," (refused / n)~format(, 1) "refused;" (tin / n)~format(, 0) "tokens in," (tout / n)~format(, 0) "out;" (secs / n)~format(, 0) "seconds;" (usd / n)~format(, 4) "USD"
  return 0
/* the calls that were accepted, once more */
::method replay private
  use strict arg f, b
  do z over .AgentLoop~slurp(f".calls")~makeArray; parse var z t "09"x bad "09"x a "09"x .; if bad == "1" then iterate; if wordpos(t, "rules_call rules_examples rules_check rules_impact rules_coverage rules_describe rules_languages rules_snippet cases_words") > 0 then iterate; x = b~do(t, .json~new~fromJson(a)); end; return b
::method rules private
  use strict arg f, id, head, grids, detail
  parse var head . "|" name "|" out; name = name~strip; out = out~strip; k = self~replay(f, .RulesBench~new)~desk; r = 0; w = 0; o = 0; g = 0; h = 0
  do line over grids; rows = .array~of(.directory~new); do s over line~makeArray(" "); if s~pos("=") = 0 then iterate; end
    rest = line; do while rest~pos("=") > 0; parse var rest key "=" more; key = key~strip; q = more~pos("="); if q = 0 then do; vals = more; rest = ""; end; else do; c = more~left(q - 1); c2 = c~lastPos(" "); vals = c~left(c2 - 1); rest = more~substr(c2 + 1); end
      new = .array~new; do p over rows; do v over vals~strip~makeArray(","); e = .directory~new; do x over p~allIndexes; e[x] = p[x]; end; e[key] = v; new~append(e); end; end; rows = new; end
    do p over rows; d = "2026-12-29"; if p["asof"] \== .nil then d = p["asof"]; j = ""; do x over p~allIndexes~sort; if x \== "asof" then j = j || ',"' || x || '":' || self~value(p[x]); end
      want = .GoldRules~of(id, p, d); a = k~call(name, "{"j~substr(2)"}", "", "prod", "", "", d, .false); st = a["status"]; if st == .nil then st = "ERROR"; got = ""; if st == "DECIDED" then got = a["result"][out]; if got == .nil then st = "NO_RESULT"
      if want == "HOLE" then do; if st == "DECIDED" then g = g + 1; else h = h + 1; end
      else if st \== "DECIDED" then do; o = o + 1; if detail == "each" then say "   " id j st self~first(a); end
      else do; got = got~string; same = got == want; if got~dataType("N") & want~dataType("N") then same = got = want; if same then r = r + 1; else do; w = w + 1; if detail == "each" then say "   " id j "gave" got "and not" want; end; end
    end; end
  return r w o g h
::method first private
  use strict arg a
  if a~hasIndex("detail") then return a["error"] a["detail"]~left(200); return .RulesSay~json(a)~left(200)
::method value private
  use strict arg v
  if v~left(1) \== "[" then do; if v~dataType("N") | v == "true" | v == "false" then return v; return '"'v'"'; end
  v = v~substr(2, v~length - 2); o = ""; do z over v~makeArray(";"); if z~words = 3 then o = o',{"category":"'z~word(1)'","price":'z~word(2)',"quantity":'z~word(3)'}'; else if z \== "" then o = o',"'z'"'; end; return "["o~substr(2)"]"
::method cases private
  use strict arg f, id, head, grids, detail
  parse var head . "|" policy; policy = policy~strip; b = self~replay(f, .CasesBench~new); r = 0; w = 0; o = 0; n = 0
  do line over grids; n = n + 1; case = "T-"n; i = 0
    do z over line~makeArray(";"); i = i + 1; parse var z op a1 a2 a3 a4 ">" want; op = op~strip; want = want~strip; base = '"case":"'case'","by":"X-1"'; got = "no"
      select case op
        when "O" then do; s = b~ask("open", '{'base',"policy":"'policy'","kind":"'a1'","role":"'a2'"}'); d = s["said"]; if d["status"] == "OPENED" then do; got = "opened"; if d["state"] \== .nil then got = d["state"]; end; end
        when "A" then do; s = b~ask("attach", '{'base',"role":"'a1'","id":"t'i'","what":"'a2'","sort":"'a3'","system":"FILES","ref":"R-'i'"}'); d = s["said"]; if d["status"] == "ATTACHED" then got = "ok"; end
        when "S" then do; s = b~ask("step", '{'base',"role":"'a1'","do":"'a2'"}'); d = s["said"]; if d["status"] == "MOVED" then do; got = "moved"; if d["state"] \== .nil then got = d["state"]; end; end
        when "P" then do; s = b~ask("promise", '{'base',"role":"'a1'","id":"t'i'","what":"'a2'","within":'a3',"unit":"'a4'"}'); d = s["said"]; if d["status"] == "PROMISED" then got = d["due"]~left(10); end
        when "L" then do; s = b~ask("get", '{"case":"'case'","role":"'a1'"}'); d = s["said"]; got = ""; if d["deadlines"] \== .nil then do x over d["deadlines"]; got = got x["due"]~left(10); end; got = got~strip; if got == "" then got = "none"; end
        when "V" then do; s = b~ask("get", '{"case":"'case'","role":"'a1'"}'); d = s["said"]; got = "sees"; if s["status"] = 404 then got = "nothing"; else if d["history"] == .nil then got = "shell"; end
        otherwise raise syntax 88.900 array("a line that cannot be read:" z); end
      if want == "any" | got == want then r = r + 1; else do; if want == "no" | got \== "no" then w = w + 1; else o = o + 1; if detail == "each" then say "   " id "story" n":" z~strip "came" got s["body"]~left(170); end; end; end
  return r w o 0 0

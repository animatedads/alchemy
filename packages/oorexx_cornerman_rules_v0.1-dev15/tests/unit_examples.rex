/* unit_examples.rex -- EX01 to EX08 and EX10 of tests/expected.txt (EX09 runs in the core: unit_core.rex).
 *  rexx tests/unit_examples.rex SETS SEED. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"; parse arg sets seed .; if sets == "" then sets = 60; if seed == "" then seed = 2424
tmp = "/tmp/examples" || .RulesToday~pid; address system "mkdir -p" tmp
/* EX01, EX10 */
k = .Open~new(.RulesMemoryStore~new, T0, "tom"); call must k~putRule("g", "", '{"id":"young","rule":"if age < 18 then permitted -> no"}', ""); call must k~putRule("g", "", '{"id":"adult","rule":"if age >= 18 and place != \"FR\" then permitted -> yes"}', "")
call must k~putEndpoint('{"endpoint":"check","parameters":[{"name":"age","type":"NUMBER","min":0,"max":120,"whole":true},{"name":"place","type":"STRING","values":["UK","FR"]}],"groups":["g"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no"]}]}', "")
a = k~examples("check"); b = k~examples("check"); call must k~release("check", "", ""); c = k~examples("check", "dev"); d = k~examples("check", "1"); l = ""
do t over .array~of("check|main|0||", "check|main|201||", "check|main|x||", "check|main|1.5||", "check|main|5|2026-13-01|", "check|main|5||cobol", "check|7|5||", "none|main|5||", "check|main|-1||"); parse var t e "|" o "|" m "|" w "|" g; z = k~examples(e, o, m, w, g); if \z~hasIndex("error") then l = l t; end
call report "EX01", j(a) == j(b) & j(a["examples"]) == j(c["examples"]) & j(c["examples"]) == j(d["examples"]) & a["count"]~string == 6 & k~examples("check", "", 2)["count"]~string == 2 & l == "" & k~work["decisions"] = 0, l j(a)~left(300)
call report "EX10", a["next"]~pos("ask the user which answer is right") > 0 & a["next"]~pos("rules.case_put") > 0, a["next"]
/* EX04, EX05, EX06: the programs run. Old code that is right, has one fault, or stops */
good = .directory~new; bad = .directory~new; stop = .directory~new
good["python"] = 'return "no" if p["age"] < 18 else "yes"'; bad["python"] = 'return "no" if p["age"] <= 18 else "yes"'; stop["python"] = 'return "no" if p["age"] < 18 else 1 // 0'
good["javascript"] = 'return p.age < 18 ? "no" : "yes";'; bad["javascript"] = 'return p.age <= 18 ? "no" : "yes";'; stop["javascript"] = 'if (p.age < 18) return "no"; throw new Error("broken");'
good["php"] = "return $p['age'] < 18 ? 'no' : 'yes';"; bad["php"] = "return $p['age'] <= 18 ? 'no' : 'yes';"; stop["php"] = "if ($p['age'] < 18) return 'no'; throw new Exception('broken');"
good["oorexx"] = 'if p["age"] < 18 then return "no"; return "yes"'; bad["oorexx"] = 'if p["age"] <= 18 then return "no"; return "yes"'; stop["oorexx"] = 'if p["age"] < 18 then return "no"; return 1 / 0'
do g over .array~of("python", "javascript", "php", "oorexx")
  if \have(g) then do; say "EX04" g "SKIP: not on this machine"; iterate; end
  call runs "EX04" g "right", g, k~examples("check", "", "", "", g), good[g], 0, "6 cases, 0 different, 2 not decided", 0
  call runs "EX04" g "one fault", g, k~examples("check", "", "", "", g), bad[g], 1, "6 cases, 1 different, 2 not decided", 1
  call runs "EX05" g "stops", g, k~examples("check", "", "", "", g), stop[g], 1, "6 cases, 2 different, 2 not decided", 2
  call runs "EX05" g "nothing put in", g, k~examples("check", "", "", "", g), "", 1, "6 cases, 4 different, 2 not decided", 4
end
z = k~examples("check"); n = 0; do x over z["examples"]; if x["open"]~items = 1 & x["result"]~items = 0 then n = n + 1; end; call report "EX06", n = 2, j(z)
/* text that could break a program, several results, a list, a number and a truth value */
odd = "it's ""q"" \ ?> */ é" || "E280A8"x || "$x #{y}"; js = .RulesSay~quoted(odd); k2 = .Open~new(.RulesMemoryStore~new, T0, "t")
call must k2~putRule("o", "", '{"id":"a","rule":"if n > 2.5 then fee -> 7.5"}', ""); call must k2~putRule("o", "", '{"id":"b","rule":"if n <= 2.5 then fee -> 0"}', ""); call must k2~putRule("o", "", '{"id":"c","rule":"if n > 1 then ok -> true"}', ""); call must k2~putRule("o", "", '{"id":"d","rule":"if n <= 1 then ok -> false"}', "")
call must k2~putRule("o", "", '{"id":"e","rule":"if n > 0 then tags -> \"x\""}', ""); call must k2~putRule("o", "", '{"id":"f","rule":"tags -> \"y\""}', "")
call must k2~putEndpoint('{"endpoint":"odd","parameters":[{"name":"n","type":"NUMBER","min":0,"max":9},{"name":"s","type":"STRING","values":['js',"z"]}],"groups":["o"],"returns":[{"name":"fee","type":"NUMBER"},{"name":"ok","type":"BOOLEAN"},{"name":"tags","type":"STRING","combine":"COLLECT"}]}', "")
z = k2~examples("odd"); if z~hasIndex("error") then call report "EX04 odd", .false, j(z)
o = .directory~new; o["python"] = 'return {"fee": 7.5 if p["n"] > 2.5 else 0, "ok": p["n"] > 1, "tags": ["x", "y"] if p["n"] > 0 else ["y"]}'; o["javascript"] = 'return { fee: p.n > 2.5 ? 7.5 : 0, ok: p.n > 1, tags: p.n > 0 ? ["x", "y"] : ["y"] };'
o["php"] = "return ['fee' => $p['n'] > 2.5 ? 7.5 : 0, 'ok' => $p['n'] > 1, 'tags' => $p['n'] > 0 ? ['x', 'y'] : ['y']];"; o["oorexx"] = 'd = .directory~new; d["fee"] = 0; if p["n"] > 2.5 then d["fee"] = 7.5; d["ok"] = p["n"] > 1; d["tags"] = .array~of("y"); if p["n"] > 0 then d["tags"] = .array~of("x", "y"); return d'
do g over .array~of("python", "javascript", "php", "oorexx"); if \have(g) then iterate; call runs "EX04" g "odd text and other types", g, k2~examples("odd", "", "", "", g), o[g], 0, "0 different, 0 not decided", 0; end
/* EX08 */
call must k~putRule("q", "", '{"id":"a","rule":"if fraud then go -> stop"}', ""); call must k~putRule("q", "", '{"id":"b","rule":"if not fraud then go -> on"}', "")
call must k~putEndpoint('{"endpoint":"ask","parameters":[{"name":"text","type":"STRING"}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Fraud?","sends":["text"],"ifNoAnswer":true,"from":{"kind":"LLM"}}],"groups":["q"],"returns":[{"name":"go","type":"STRING"}]}', "")
n = .Never~new; k~answerer = n; z = k~examples("ask"); fine = \z~hasIndex("error"); both = ""; if fine then do x over z["examples"]; if \x~hasIndex("answers") | x["parameters"]~hasIndex("fraud") then fine = .false; else both = both x["result"]["go"]; end
call report "EX08", fine & n~asked = 0 & both~pos("stop") > 0 & both~pos("on") > 0 & j(z["notes"])~pos("nothing was asked") > 0, j(z)
/* EX02, EX03, EX07 on random sets */
wrong = 0; unreleased = 0; cases = 0; quiet = 0; missed = 0; told = .array~new(40)~~fill(0); hush = .array~new(40)~~fill(0); heard = .array~new(40)~~fill(0); limits = 0; faults = 0; seen = 0; same = 0; escaped = .array~new; x = random(1, 9, seed)
do s = 1 to sets
  n = random(2, 9); if s // 10 = 0 then n = 40; if s // 10 = 5 then n = 20; how = word("ANY SEVEREST PRIORITY UNIQUE", random(1, 4)); rs = .array~new; do i = 1 to n; rs~append(rule()); end
  k = desk(rs, how); if k == .nil then iterate; most = 100; if n > 9 then most = 200
  z = k~examples("e", "", most); if z~hasIndex("error") then do; wrong = wrong + 1; say "SET" j(z)~left(300); iterate; end; w = k~madeRules("e"); hits = .set~new; rel = k~release("e", "", ""); can_ = \rel~hasIndex("error"); if \can_ then unreleased = unreleased + 1
  do y over z["examples"]
    cases = cases + 1; do i over y["because"]; hits~put(i); end; if \can_ then iterate; q = k~call("e", .RulesSay~json(y["parameters"]), "", "dev"); if q~hasIndex("error") then do; wrong = wrong + 1; say "CALL" j(q)~left(300); iterate; end
    v = "-"; if y["result"]~hasIndex("ok") then v = j(y["result"]["ok"]); u = "-"; if q["result"]~hasIndex("ok") then u = j(q["result"]["ok"]); if u \== v then do; wrong = wrong + 1; if wrong < 5 then say "DIFFERS" j(y) j(q)~left(300); end
  end
  /* every request that could matter: each limit, beside it and between. Which rule can decide at all? */
  grid = grid(rs, .array~new); judge = .RulesJudge~new(w["endpoint"]); can = .set~new; day = "20261224"
  do g over grid; judge~request(g, day); o = judge~output("ok"); if o["status"] == "VALUE" then do i over o["winners"]; can~put(w["record"]["meta"][i]["rule"]); end; end
  do i over can; if \hits~hasIndex(i) then do; if j(z["notes"])~pos(i || ",") + j(z["notes"])~pos(i || """") > 0 then hush[n] = hush[n] + 1; else do; quiet = quiet + 1; say "NO CASE FOR" i "of" n "rules, not told" how; end; end; else if n > 9 then heard[n] = heard[n] + 1; end
  /* limits met */
  note = j(z["notes"])~pos("not every limit") > 0
  do i = 1 to n; if \can~hasIndex("r"i) then iterate; do t over rs[i][1]; if t[1] == "c" | t[1] == "b1" then iterate; step = 1; if t[1] == "n2" then step = 0.01
    do v over .array~of(t[3], t[3] - step, t[3] + step); if v < 0 | v > 100 then iterate; limits = limits + 1; ok = .false; do y over z["examples"]; if y["parameters"][t[1]]~string = v then do; ok = .true; leave; end; end; if \ok then do; if note then told[n] = told[n] + 1; else missed = missed + 1; end; end; end; end
  /* a planted fault. The old code has it, the rules do not */
  if n > 9 then iterate
  do 3
    f = plant(rs); k3 = desk(f, how); if k3 == .nil then iterate; w3 = k3~madeRules("e"); j3 = .RulesJudge~new(w3["endpoint"]); differ = .false; g2 = grid(rs, f)
    do g over g2; judge~request(g, day); p1 = says(judge); if p1 == "-" then iterate; j3~request(g, day); if says(j3) \== p1 then do; differ = .true; leave; end; end
    if \differ then do; same = same + 1; iterate; end
    faults = faults + 1; found = .false
    do y over z["examples"]; if \y["result"]~hasIndex("ok") then iterate; g = .directory~new; do nn over y["parameters"]~allIndexes; vv = y["parameters"][nn]; if nn == "b1" then vv = j(vv) == "true"; else vv = vv~string; g[nn] = vv; end; j3~request(g, day); if says(j3) \== y["result"]["ok"] then do; found = .true; leave; end; end
    if found then seen = seen + 1; else escaped~append(how n "rules:" words3(rs) "||" words3(f))
  end
end
small = 0; do i = 2 to 9; small = small + told[i] + hush[i]; end
call report "EX02 up to 9 rules; above that what is absent is told", quiet = 0 & missed = 0 & small = 0 & limits > sets, quiet "rules without a case and" missed "limits missed, not told;" small "told"
do i over .array~of(20, 40); say "EX02 with" i "rules:" heard[i] "rules have a case," hush[i] "could have one and are told to have none," told[i] "limit values told as not met"; end
call report "EX03", wrong = 0 & cases > sets * 20 & unreleased = 0, wrong "wrong," unreleased "not released"
call report "EX07", faults > sets * 0.5 & seen >= 0.95 * faults, seen "of" faults
do e over escaped~section(1, 5); say "ESCAPED" e~left(400); end
say "EXAMPLES" sets "rule sets," cases "cases," limits "limit values," faults "faults that change an answer," seen "seen," same "changed nothing"; address system "rm -rf" tmp
exit fail
says: procedure
  use arg ju; o = ju~output("ok"); if o["status"] == "VALUE" then return o["value"]; return "-"
words3: procedure
  use arg a; t = ""; do r over a; t = t || ";"; do c over r[1]; t = t c~makeString("L", " "); end; t = t "->" r[2]; end; return t
/* a rule: tests (field, relation, value) and its answer */
rule: procedure
  t = .array~new; do random(1, 2); t~append(.array~of(word("n1 n2", random(1, 2)), word("< <= > >=", random(1, 4)), random(0, 100))); end; if random(1, 3) = 1 then t~append(.array~of("c", "=", word("A B C", random(1, 3)))); if random(1, 4) = 1 then t~append(.array~of("b1", "=", word("true false", random(1, 2))))
  return .array~of(t, word("yes refer no", random(1, 3)))
desk: procedure expose T0
  use arg rs, how; k = .Open~new(.RulesMemoryStore~new, T0, "t")
  do i = 1 to rs~items; t = .array~new; do c over rs[i][1]; v = c[3]; if c[1] == "c" then v = '\"' || v || '\"'; t~append(c[1] c[2] v); end; p = ""; if how == "PRIORITY" then p = ',"priority":' || i
    z = k~putRule("g", "", '{"id":"r'i'"' || p || ',"rule":"if' t~makeString("L", " and ") "then ok ->" rs[i][2] || '"}', ""); if z~hasIndex("error") then do; say "SETUP" .RulesSay~json(z); return .nil; end; end
  z = k~putEndpoint('{"endpoint":"e","parameters":[{"name":"n1","type":"NUMBER","min":0,"max":100,"whole":true},{"name":"n2","type":"NUMBER","min":0,"max":100},{"name":"c","type":"STRING","values":["A","B","C"]},{"name":"b1","type":"BOOLEAN"}],"groups":["g"],"returns":[{"name":"ok","type":"STRING","values":["yes","refer","no"],"combine":"'how'"}]}', "")
  if z~hasIndex("error") then do; say "SETUP" .RulesSay~json(z); return .nil; end; return k
plant: procedure
  use arg rs; f = .array~new; do r over rs; t = .array~new; do c over r[1]; t~append(c~copy); end; f~append(.array~of(t, r[2])); end
  r = f[random(1, f~items)]; c = r[1][1]
  select case random(1, 3)
    when 1 then do; v = c[3] + word("-1 1", random(1, 2)); if v < 0 then v = 1; if v > 100 then v = 99; c[3] = v; end
    when 2 then c[2] = word("<= < >= >", wordpos(c[2], "< <= > >="))
    otherwise do; v = r[2]; do until r[2] \== v; r[2] = word("yes refer no", random(1, 3)); end; end
  end
  return f
/* all values that matter of each field, crossed */
grid: procedure
  use arg a, b; va = .set~of(0, 100); vb = .set~of(0, 100)
  do s over .array~of(a, b); do r over s; do c over r[1]; if c[1] == "n1" then do v = c[3] - 1 to c[3] + 1; if v >= 0 & v <= 100 then va~put(v); end; if c[1] == "n2" then do v over .array~of(c[3], c[3] - 0.01, c[3] + 0.01, c[3] - 0.5, c[3] + 0.5); if v >= 0 & v <= 100 then vb~put(v / 1); end; end; end; end
  if va~items * vb~items > 900 then do; va = few(va, 30); vb = few(vb, 30); end
  out = .array~new; do x over va; do y over vb; do c over .array~of("A", "B", "C"); do t over .array~of(.true, .false); g = .directory~new; g["n1"] = x; g["n2"] = y; g["c"] = c; g["b1"] = t; out~append(g); end; end; end; end; return out
few: procedure
  use arg s, n; a = s~allItems; out = .set~new; do while out~items < min(n, a~items); out~put(a[random(1, a~items)]); end; return out
have: procedure
  use arg g; c = "python3 node php rexx"~word(wordpos(g, "python javascript php oorexx")); address system "command -v" c with output stem o. error stem e.; return rc = 0
runs: procedure expose fail tmp
  use arg id, g, z, body, want, line, differ
  if z~hasIndex("error") then do; call report id, .false, .RulesSay~json(z); return; end
  t = z["code"]~makeArray("0A"x); if body \== "" then do i = 1 to t~items; if t[i]~pos("put the old code here") > 0 then t[i] = t[i]~left(max(0, t[i]~verify(" ") - 1)) || body; end
  f = tmp || "/" || z["file"]; s = .stream~new(f); s~open("write replace"); s~charOut(t~makeString("L", "0A"x) || "0A"x); s~close; o. = ""; e. = ""
  address system "python3 node php rexx"~word(wordpos(g, "python javascript php oorexx")) f with output stem o. error stem e.; code = rc; n = 0; all = ""; do i = 1 to o.0; if o.i~startsWith("DIFFERENT") then n = n + 1; all = all o.i; end; last = o.0; if last > 0 then last = o.last
  call report id, code = want & last~pos(line) > 0 & n = differ & e.0 = 0, "ended with" code || ":" all~left(600) e.1; return
isT: procedure
  use arg v; if v == .nil then return .false; return .RulesSay~json(v) == "true"
j: procedure
  use arg v; return .RulesSay~json(v)
must: procedure
  use arg r; if r~hasIndex("error") then say "SETUP" .RulesSay~json(r); return
report: procedure expose fail
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
/* the desk, with the made rules in reach of the test */
::class Open subclass RulesDesk
::constant module_version "0.1-dev15"
::constant module_lastChanged "2026-12-24"
::method madeRules; use strict arg n; return self~make(n, "", 0)
::class RulesToday
::constant module_version "0.1-dev15"
::constant module_lastChanged "2026-12-24"
::method pid class; return SysQueryProcess("PID")
::class Never
::constant module_version "0.1-dev15"
::constant module_lastChanged "2026-12-24"
::attribute asked get
::method init; expose asked; asked = 0
::method answer; expose asked; asked = asked + 1; return .nil
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

/* unit_lists.rex -- LI01 to LI09 of tests/expected.txt: parameters that are lists.
 *  rexx tests/unit_lists.rex SETS SEED. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"; parse arg sets seed .; if sets == "" then sets = 60; if seed == "" then seed = 1601
/* LI01: the forms say the same */
P = '"parameters":[{"name":"tags","type":"STRING","list":true,"title":"Tags of the order"},{"name":"n","type":"NUMBER","min":0,"max":9,"whole":true}],"returns":[{"name":"ok","type":"STRING","values":["no","yes"]}]'
l = ""; T = .array~of('[]', '["red"]', '["blue"]', '["green","red"]', '["red","blue"]', '["blue","blue","red","x"]')
do x over .array~of('if tags has "red" then ok -> yes#011011'~changeStr("011011", "010111"), 'if tags has red then ok -> yes#010111', 'if not (tags has "red") then ok -> yes#101000', 'if tags has any ("red", "blue") then ok -> yes#011111', 'if tags has all ("red", "blue") then ok -> yes#000011', 'if not (tags has all ("red","blue")) then ok -> yes#111100', 'if not (tags has any ("red","blue")) then ok -> yes#100000', 'if tags has "red" and not (tags has "blue") or tags has "green" then ok -> yes#010100', 'if tags has red = true then ok -> yes#------')
  parse var x r "#" want; k = one(P, '{"id":"r","rule":' || .RulesSay~quoted(r) || '}'); if k~isA(.String) then do; if want \== "------" then l = l r k; iterate; end; got = ""; do y over T; got = got || (k~call("e", '{"tags":' || y || ',"n":1}', "", "dev")["status"] == "DECIDED"); end; if got \== want then l = l r got
end
do x over .array~of('{"id":"r","when":{"tags has red":true},"then":{"ok":"yes"}}', '{"id":"r","when":{"tags has \"red\"":true},"then":{"ok":"yes"}}', '{"id":"r","rule":"ok -> yes","applies":{"tags has red":true}}', '{"id":"r","language":"DECISION-TABLE","definition":"policy ANY\ntags has red || ok\ntrue || \"yes\""}')
  k = one(P, x); if k~isA(.String) then do; l = l x k; iterate; end; got = ""; do y over T; got = got || (k~call("e", '{"tags":' || y || ',"n":1}', "", "dev")["status"] == "DECIDED"); end; if got \== "010111" then l = l x got
end
q = '"parameters":[{"name":"c","type":"NUMBER","list":true},{"name":"d","type":"DATE","list":true},{"name":"b","type":"BOOLEAN","list":true}],"returns":[{"name":"ok","type":"STRING"}]'
do x over .array~of('c has 7.0#{"c":[1,7],"d":[],"b":[]}', 'c has -2.5#{"c":[-2.50],"d":[],"b":[]}', 'd has 2026-05-01#{"c":[],"d":["2026-05-01"],"b":[]}', 'b has true#{"c":[],"d":[],"b":[false,true]}', 'b has any (true, false)#{"c":[],"d":[],"b":[false]}')
  parse var x r "#" g; k = one(q, '{"id":"r","rule":"if' r 'then ok -> yes"}'); if k~isA(.String) then do; l = l r k; iterate; end; if k~call("e", g, "", "dev")["status"] \== "DECIDED" | k~call("e", '{"c":[],"d":[],"b":[]}', "", "dev")["status"] \== "GAP" then l = l r; end
call report "LI01", l == "", l
/* LI02, LI03 */
k = one(P, '{"id":"r","rule":"if tags has any (\"red\",\"blue\") and n > 4 then ok -> yes"}'); l = ""
do x over .array~of('{"tags":"red","n":5}|also for one value', '{"tags":["red",7],"n":5}|item 2', '{"tags":["red",null],"n":5}|item 2 has no value', '{"tags":{"a":1},"n":5}|a list was expected', '{"tags has red":true,"n":5}|give the list tags', '{"tags":[["red"]],"n":5}|item 1'); parse var x g "|" w; z = k~call("e", g, "", "dev"); if z["status"] \== "INVALID" | j(z["invalid"])~pos(w) = 0 then l = l g j(z["invalid"]); end
b = '"x"'~copies(1000)~changeStr('""', '","'); z = k~call("e", '{"tags":[' || b || '],"n":5}', "", "dev"); if z["status"] \== "GAP" then l = l "1000" z["status"]; z = k~call("e", '{"tags":[' || b || ',"x"],"n":5}', "", "dev"); if j(z["invalid"])~pos("more than 1000") = 0 then l = l "1001"
kv = one('"parameters":[{"name":"c","type":"NUMBER","list":true,"min":1,"max":9},{"name":"s","type":"STRING","list":true,"values":["a","b"]}],"returns":[{"name":"ok","type":"STRING"}]', '{"id":"r","rule":"if c has 3 and s has a then ok -> yes"}'); if j(kv~call("e", '{"c":[3,10],"s":["a"]}', "", "dev")["invalid"])~pos("above 9") = 0 | j(kv~call("e", '{"c":[3],"s":["z"]}', "", "dev")["invalid"])~pos("not one of") = 0 | kv~call("e", '{"c":[3],"s":["b","a"]}', "", "dev")["status"] \== "DECIDED" then l = l "limits"
call report "LI02", l == "", l
z = k~call("e", '{"n":7}', "", "dev"); y = k~call("e", '{"n":2}', "", "dev"); call report "LI03", z["status"] == "CLARIFY" & z["missing"]~items = 1 & z["missing"][1]["parameter"] == "tags" & j(z["missing"][1]["list"]) == "true" & y["status"] == "GAP", j(z["missing"]) y["status"]
/* LI05: every hole of these rules is settled by a choice, in words */
k = one(P, '{"id":"r","rule":"if tags has \"red\" and n > 4 then ok -> no"}', '{"id":"s","rule":"if tags has \"blue\" then ok -> yes"}'); words_ = ""; n = 0
do 12; h = k~holes("e"); if \h~hasIndex("hole") then leave; if h["hole"]["kind"] == "DATA" then leave; words_ = words_ h["says"]; c = h["hole"]["choices"][1]; f = k~fillHole("e", h["hole"]["id"], c["choice"]); if f~hasIndex("error") then do; words_ = words_ "ERROR" j(f); leave; end; n = n + 1; end
z = k~release("e", "", ""); call report "LI05", z["gaps"]~items = 0 & z["findings"]~items = 0 & isT(z["proved"]) & n > 1 & words_~pos('Tags of the order does not have "red"') > 0 & words_~pos('Tags of the order has "blue"') > 0 & words_~pos("ERROR") = 0, n words_
/* LI06 */
k = one(P~changeStr('"list":true', '"list":true,"required":true'), '{"id":"r","rule":"if tags has \"red\" and not (tags has \"blue\") or n > 7 then ok -> no"}', '{"id":"s","rule":"if (not (tags has \"red\") or tags has \"blue\") and n <= 7 then ok -> yes"}')
z = k~examples("e"); extra = 0; turned = 0; wrong = 0; l = ""; if z~hasIndex("error") then l = j(z); else do x over z["examples"]; g = x["parameters"]["tags"]; if \g~isA(.Array) | x["parameters"]~items \= 2 then do; l = l j(x); iterate; end; if g~hasItem("an item that no rule names") then extra = extra + 1; if g~items > 1 then if g[1] == "red" & g[2] == "blue" then turned = turned + 1; q = k~call("e", j(x["parameters"]), "", "dev"); if j(q["result"]) \== j(x["result"]) then wrong = wrong + 1; end
tmp = "/tmp/lists" || SysQueryProcess("PID"); address system "mkdir -p" tmp
do g over .array~of("python", "javascript", "php", "oorexx"); good = .directory~new; good["python"] = 'return "no" if ("red" in p["tags"] and "blue" not in p["tags"]) or p["n"] > 7 else "yes"'; good["javascript"] = 'return (p.tags.includes("red") && !p.tags.includes("blue")) || p.n > 7 ? "no" : "yes";'; good["php"] = "return (in_array('red', $p['tags']) && !in_array('blue', $p['tags'])) || $p['n'] > 7 ? 'no' : 'yes';"; good["oorexx"] = 'if p["tags"]~hasItem("red") & \p["tags"]~hasItem("blue") | p["n"] > 7 then return "no"; return "yes"'
  bad = .directory~new; bad["python"] = 'return "no" if p["tags"] == ["red"] or p["n"] > 7 else "yes"'; bad["javascript"] = 'return (p.tags.length === 1 && p.tags[0] === "red") || p.n > 7 ? "no" : "yes";'; bad["php"] = "return $p['tags'] === ['red'] || $p['n'] > 7 ? 'no' : 'yes';"; bad["oorexx"] = 'if p["tags"]~items = 1 & p["tags"]~hasItem("red") | p["n"] > 7 then return "no"; return "yes"'
  c = "python3 node php rexx"~word(wordpos(g, "python javascript php oorexx")); address system "command -v" c with output stem o. error stem e.; if rc \= 0 then do; say "LI06" g "SKIP: not on this machine"; iterate; end
  y = k~examples("e", "", "", "", g); do v over .array~of(.array~of(good[g], 0), .array~of(bad[g], 1)); t = y["code"]~makeArray("0A"x); do i = 1 to t~items; if t[i]~pos("put the old code here") > 0 then t[i] = t[i]~left(max(0, t[i]~verify(" ") - 1)) || v[1]; end; f = tmp || "/" || y["file"]; s = .stream~new(f); s~open("write replace"); s~charOut(t~makeString("L", "0A"x) || "0A"x); s~close; address system c f with output stem o. error stem e.; code = rc; last = o.0; if last > 0 then last = o.last; if code \= v[2] | e.0 > 0 then l = l g v[2] "ended" code last e.1; end
end; address system "rm -rf" tmp
call report "LI06", l == "" & wrong = 0 & extra > 2 & turned > 0, l wrong extra turned
/* LI07 */
D = P~changeStr('"list":true', '"list":true,"required":true') || ',"data":{"about":"PEOPLE","effect":"SIGNIFICANT","decides":"MACHINE","law":["UK"],"basis":"CONTRACT","purpose":"x","contact":"a@b.example","keepDays":30,"fields":{"tags":"PERSONAL","n":"NONE"},"children":false}'
k = one(D, '{"id":"r","rule":"if tags has \"red\" then ok -> no"}', '{"id":"s","rule":"if not (tags has \"red\") then ok -> yes"}'); l = ""; if k~isA(.String) then do; say k; exit 1; end
z = k~putCase("e", "one", '{"tags":["x","red"],"n":1}', '{"ok":"no"}'); if \isT(z["holds"]) then l = l "case" j(z); z = k~release("e", "", ""); if z["cases"]~string \== "1" | z["casesBroken"]~items > 0 then l = l "kept" j(z)~left(300)
z = k~call("e", '{"tags":["x","red"],"n":1}', "", "dev"); if \z~hasIndex("receipt") then l = l "no receipt" j(z); else do; r = k~checkReceipt(j(z["receipt"])); if \isT(r["unchanged"]) then l = l "receipt" j(r); if j(z["receipt"])~pos("tags has") > 0 & j(z["receipt"]["parameters"])~pos("tags has") > 0 then l = l "inner in receipt"; t = j(z["notice"]); if t~pos("Tags of the order: x, red") = 0 then l = l "notice" t; end
z = k~describe("e", "dev"); t = j(z); if t~pos("tags has red") > 0 | t~pos('"items":{"type":"string"}') = 0 | j(z["parameters"][1])~pos('"list":true') = 0 then l = l "describe" t~left(600)
do g over .array~of("python", "javascript", "php", "curl", "oorexx", "ai", "html"); z = k~snippet("e", g, "", "dev"); if z~hasIndex("error") then l = l g j(z); else if j(z)~pos("tags has") > 0 then l = l g "inner"; else if g == "python" & z["code"]~pos('tags=["text"]') = 0 then l = l z["code"]; end
/* impact: only the old rules, then only the new ones, speak of blue */
call must k~putRule("g", "", '{"id":"s","rule":"if not (tags has \"red\") and not (tags has \"blue\") then ok -> yes"}', ""); call must k~putRule("g", "", '{"id":"t","rule":"if tags has \"blue\" and not (tags has \"red\") then ok -> no"}', ""); call must k~release("e", "", "")
i1 = k~impact("e", "1", "3"); i2 = k~impact("e", "3", "1"); do z over .array~of(i1, i2); if z~hasIndex("error") then do; l = l "impact" j(z); iterate; end; if z["changes"]~items \= 1 | z["notCompared"]~items > 0 then do; l = l "impact" j(z)~left(500); iterate; end; if j(z["changes"][1]["example"]["tags"]) \== '["blue"]' | z["proof"]["ok"]["proof"] \== "PROVED" then l = l "impact" j(z["changes"]); end
if i1["changes"]~items = 1 then if i1["changes"][1]["was"] == i1["changes"][1]["is"] | i1["changes"][1]["was"] \== i2["changes"][1]["is"] then l = l "was and is"
z = k~coverage("e", "dev"); if z~hasIndex("error") then l = l "coverage" j(z); call report "LI07", l == "", l~left(1500)
/* LI08 */
k = one(P || ',"gateway":{"read":{"tags":"query.tag","n":"query.n"},"do":{"yes":{"action":"ANSWER"},"no":{"action":"ANSWER"}}}', '{"id":"r","rule":"if tags has \"red\" and tags has \"blue\" then ok -> yes"}', '{"id":"s","rule":"if not (tags has \"red\" and tags has \"blue\") then ok -> no"}'); l = ""
if k~isA(.String) then l = k; else do x over .array~of("tag=red&tag=blue&n=1 200 yes", "tag=blue&n=1 200 no", "tag=&n=1 200 no", "n=1 422 -", "tag=red&tag=blue&n=1&n=2 400 -"); parse var x qy code says; z = k~gateway(callOf("GET", qy, "")); st = z["status"]~string; if st \== code | (says \== "-" & z["body"]~pos('"ok":"' || says) = 0) then l = l qy st j(z)~left(300); end
k = one(P || ',"gateway":{"read":{"tags":"body.order.tags","n":"body.n"},"do":{"*":{"action":"ANSWER"}}}', '{"id":"r","rule":"if tags has \"red\" then ok -> yes"}'); if k~isA(.String) then l = l k; else do; z = k~gateway(callOf("POST", "", '{"order":{"tags":["x","red"]},"n":1}')); if z["status"]~string \== "200" then l = l "body" j(z)~left(300)
  z = k~putProcess('{"process":"p","parameters":[{"name":"t","type":"STRING","list":true},{"name":"n","type":"NUMBER"}],"steps":[{"id":"one","ask":"e","with":{"tags":"input.t","n":"input.n"},"go":["yes"]}]}', ""); if z~hasIndex("error") then l = l "process" j(z); z = k~runProcess("p", '{"t":["x","red"],"n":1}', "dev"); if z["status"] \== "DONE" & z["status"] \== "FINISHED" then l = l "run" j(z)~left(500); z = k~runProcess("p", '{"t":"red","n":1}', "dev"); if z["status"] \== "INVALID" then l = l "run2" j(z)~left(300); end
call report "LI08", l == "", l
/* LI09 */
l = ""; do x over .array~of('{"id":"r","rule":"if tags = \"red\" then ok -> yes"}#tags has', '{"id":"r","when":{"tags":"red"},"then":{"ok":"yes"}}#tags has', '{"id":"r","rule":"if n has 3 then ok -> yes"}#n is not a list', '{"id":"r","rule":"if x has 3 then ok -> yes"}#not a parameter', '{"id":"r","language":"DECISION-TABLE","definition":"policy ANY\ntags || ok\n\"red\" || \"yes\""}#tags has', '{"id":"r","applies":{"tags":"red"},"rule":"ok -> yes"}#tags has', '{"id":"r","rule":"if s has \"z\" then ok -> yes"}#not one of', '{"id":"r","rule":"if c has \"seven\" then ok -> yes"}#number', '{"id":"r","rule":"if c has 99 then ok -> yes"}#above')
  parse var x r "#" w; k = one(P~changeStr('"parameters":[', '"parameters":[{"name":"s","type":"STRING","list":true,"values":["a"]},{"name":"c","type":"NUMBER","list":true,"max":9},'), r); if \k~isA(.String) then l = l "TAKEN" r; else if k~pos(w) = 0 then l = l r k; end
k = one(P~changeStr('"list":true', '"partOf":"n","item":"3"'), '{"id":"r","rule":"ok -> yes"}'); if \k~isA(.String) then l = l "partOf taken"
call report "LI09", l == "", l
/* LI04: random sets, a separate judge, and every combination of the items for the proof */
x = random(1, 9, seed); calls = 0; wrong = 0; gaps = 0; clash = 0; proved = 0; done = 0
do s = 1 to sets
  how = word("ANY SEVEREST", random(1, 2)); m = random(2, 6); rs = .array~new; a = .array~new
  do i = 1 to m; r = rule(); rs~append(r); a~append('{"id":"r'i'","rule":' || .RulesSay~quoted(r[1]) || '}'); end
  k = many('"parameters":[{"name":"t","type":"STRING","list":true},{"name":"c","type":"NUMBER","list":true},{"name":"n","type":"NUMBER","min":0,"max":9,"whole":true}],"returns":[{"name":"ok","type":"STRING","values":["no","refer","yes"],"combine":"' || how || '"}]', a); if k~isA(.String) then do; wrong = wrong + 1; say "SET" k; iterate; end; done = done + 1
  gap = .false; con = .false
  do i1 over .array~of("", "a", "b", "c", "a b", "a c", "b c", "a b c"); do i2 over .array~of("", "1", "2", "1 2"); do n = 0 to 9
    v = truth(rs, i1, i2, n, how); if v == "GAP" then gap = .true; if v == "CONFLICT" then con = .true
    if random(1, 8) = 1 then do; calls = calls + 1; g = '{"t":' || list(i1, .true) || ',"c":' || list(i2, .false) || ',"n":' || n || '}'; z = k~call("e", g, "", "dev"); u = z["status"]; if u == "DECIDED" then u = z["result"]["ok"]; if u \== v then do; wrong = wrong + 1; if wrong < 5 then say "DIFFERS" g v j(z)~left(300); end; end
  end; end; end
  z = k~found; g2 = z["gaps"]~items > 0; c2 = .false; do f over z["findings"]; if f["code"] == "CONFLICT" then c2 = .true; end
  if gap then gaps = gaps + 1; if con then clash = clash + 1; if isT(z["proved"]) then do; proved = proved + 1; if g2 \= gap | c2 \= con then do; wrong = wrong + 1; say "PROOF" gap g2 con c2; end; end; else if g2 & \gap | c2 & \con then do; wrong = wrong + 1; say "INVENTED"; end
end
call report "LI04", wrong = 0 & done = sets & calls > sets * 20 & proved > sets * 0.9, wrong done proved
say "LISTS" sets "rule sets," calls "calls against the separate judge," gaps "sets with a gap," clash "with a conflict," proved "proved," wrong "differences"
exit fail
callOf: procedure
  use arg v, q, b_; c = .directory~new; c["verb"] = v; c["path"] = "/api/gateway/e"; c["query"] = q; c["body"] = b_; c["headers"] = .array~of(.array~of("decision-stage", "dev"), .array~of("content-type", "application/json")); return c
truth: procedure
  use arg rs, i1, i2, n, how; got = .array~new
  do r over rs; hit = .false; do alt over r[2]; ok = .true; do t over alt; parse var t kind neg what; select; when kind == "t" then y = wordpos(what, i1) > 0; when kind == "c" then y = wordpos(what, i2) > 0; otherwise y = n > what; end; if neg then y = \y; if \y then ok = .false; end; if ok then hit = .true; end; if hit then if \got~hasItem(r[3]) then got~append(r[3]); end
  if got~items = 0 then return "GAP"; if got~items = 1 then return got[1]; if how == "ANY" then return "CONFLICT"; do v over .array~of("no", "refer", "yes"); if got~hasItem(v) then return v; end
/* text, truth as alternatives of tests, answer */
rule: procedure
  alts = .array~new; words_ = .array~new
  do random(1, 2); a = .array~new; w = .array~new
    do random(1, 3); neg = random(0, 1); kind = word("t t c n", random(1, 4)); select; when kind == "t" then do; v = word("a b c", random(1, 3)); x = 't has "' || v || '"'; end; when kind == "c" then do; v = random(1, 2); x = "c has" v; end; otherwise do; v = random(0, 8); x = "n >" v; end; end; if neg then x = "not (" || x || ")"; a~append(kind neg v); w~append(x); end
    alts~append(a); words_~append("(" || w~makeString("L", " and ") || ")"); end
  o = word("no refer yes", random(1, 3)); return .array~of("if" words_~makeString("L", " or ") "then ok ->" o, alts, o)
/* the items in some order, some twice, some with one that no rule names */
list: procedure
  use arg w, text; a = .array~new; do i = 1 to w~words; a~append(w~word(i)); end; if a~items > 0 & random(1, 4) = 1 then a~append(a[1]); if random(1, 3) = 1 then a~insert(word("zz 77", 2 - text), .nil); if random(1, 2) = 1 then do; b = .array~new; do i = a~items to 1 by -1; b~append(a[i]); end; a = b; end
  if a~items = 0 then return "[]"; if text then return '["' || a~makeString("L", '","') || '"]'; return "[" || a~makeString("L", ",") || "]"
one: procedure expose T0
  use arg d; a = .array~new; do i = 2 to arg(); a~append(arg(i)); end; return many(d, a)
/* a desk with the endpoint e in dev, or what was wrong */
many: procedure expose T0
  use arg d, rules; k = .Kept~new(.RulesMemoryStore~new, T0, "t")
  do r over rules; z = k~putRule("g", "", r, ""); if z~hasIndex("error") then return .RulesSay~json(z); end
  z = k~putEndpoint('{"endpoint":"e","groups":["g"],' || d || '}', ""); if z~hasIndex("error") then return .RulesSay~json(z)~changeStr("\", ""); if z["findings"]~items > 0 then return .RulesSay~json(z["findings"])~changeStr("\", "")
  z = k~release("e", "", ""); if z~hasIndex("error") then return .RulesSay~json(z); if \isT(z["released"]) then return .RulesSay~json(z)~changeStr("\", ""); k~found = z; return k
isT: procedure
  use arg v; if v == .nil then return .false; return .RulesSay~json(v) == "true"
j: procedure
  use arg v; return .RulesSay~json(v)
must: procedure
  use arg r; if r~hasIndex("error") then say "SETUP" .RulesSay~json(r); return
report: procedure expose fail
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
/* the desk, and what its first release found */
::class Kept subclass RulesDesk
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-24"
::attribute found
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

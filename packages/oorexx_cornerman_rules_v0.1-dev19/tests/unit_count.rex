/* unit_count.rex -- CN01 to CN07 of tests/expected.txt: how many items a list has.
 *  rexx tests/unit_count.rex SETS SEED. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"; parse arg sets seed .; if sets == "" then sets = 90; if seed == "" then seed = 1701
P = '"parameters":[{"name":"tags","type":"STRING","list":true,"title":"Tags of the order"},{"name":"n","type":"NUMBER","min":0,"max":9,"whole":true}],"returns":[{"name":"ok","type":"STRING","values":["no","yes"]}]'
T = .array~of('[]', '["red"]', '["a","a"]', '["a","b","c"]', '["red","a","b","c"]'); l = ""
do x over .array~of('{"id":"r","rule":"if count(tags) > 2 then ok -> yes"}#00011', '{"id":"r","rule":"if not (count(tags) >= 2) then ok -> yes"}#11000', '{"id":"r","rule":"if count(tags) = 2 or COUNT(tags) = 0 then ok -> yes"}#10100', '{"id":"r","rule":"if count(tags) in (1, 4) then ok -> yes"}#01001', '{"id":"r","rule":"if tags has \"red\" and count(tags) > 1 then ok -> yes"}#00001', '{"id":"r","when":{"count(tags)":"> 2"},"then":{"ok":"yes"}}#00011', '{"id":"r","when":{"count(tags)":2},"then":{"ok":"yes"}}#00100', '{"id":"r","applies":{"count(tags)":"[1..3]"},"rule":"ok -> yes"}#01110', '{"id":"r","language":"DECISION-TABLE","definition":"policy ANY\ncount(tags) || ok\n>= 3 || \"yes\""}#00011')
  parse var x r "#" want; k = many(P, .array~of(r)); if k~isA(.String) then do; l = l r k; iterate; end; got = ""; do y over T; got = got || (k~call("e", '{"tags":' || y || ',"n":1}', "", "dev")["status"] == "DECIDED"); end; if got \== want then l = l r got; end
call report "CN01", l == "", l
/* CN04 */
k = many(P, .array~of('{"id":"r","rule":"if count(tags) > 3 then ok -> no"}', '{"id":"s","rule":"if tags has \"red\" and count(tags) <= 3 then ok -> yes"}')); words_ = ""; n = 0
do 12; h = k~holes("e"); if \h~hasIndex("hole") then leave; if h["hole"]["kind"] == "DATA" then leave; words_ = words_ h["says"]; f = k~fillHole("e", h["hole"]["id"], h["hole"]["choices"][1]["choice"]); if f~hasIndex("error") then do; words_ = words_ "ERROR" j(f); leave; end; n = n + 1; end; z = k~release("e", "", "")
call report "CN04", z["gaps"]~items = 0 & isT(z["proved"]) & n > 0 & words_~pos("the number of items in Tags of the order is") > 0 & words_~pos("ERROR") = 0, n words_
/* CN05 */
k = many(P, .array~of('{"id":"r","rule":"if count(tags) > 3 or tags has \"red\" and tags has \"blue\" then ok -> no"}', '{"id":"s","rule":"if count(tags) <= 3 and not (tags has \"red\" and tags has \"blue\") then ok -> yes"}')); z = k~examples("e"); l = ""; seen = .set~new
do x over z["examples"]; g = x["parameters"]["tags"]; seen~put(g~items); q = k~call("e", j(x["parameters"]), "", "dev"); if j(q["result"]) \== j(x["result"]) then l = l j(x); end; do i over .array~of(3, 4); if \seen~hasIndex(i) then l = l "no list of" i; end
tmp = "/tmp/count" || SysQueryProcess("PID"); address system "mkdir -p" tmp; good = .directory~new; bad = .directory~new
good["python"] = 'return "no" if len(p["tags"]) > 3 or ("red" in p["tags"] and "blue" in p["tags"]) else "yes"'; good["javascript"] = 'return p.tags.length > 3 || (p.tags.includes("red") && p.tags.includes("blue")) ? "no" : "yes";'; good["php"] = "return count($p['tags']) > 3 || (in_array('red', $p['tags']) && in_array('blue', $p['tags'])) ? 'no' : 'yes';"; good["oorexx"] = 'if p["tags"]~items > 3 | p["tags"]~hasItem("red") & p["tags"]~hasItem("blue") then return "no"; return "yes"'
do g over good~allIndexes~sort; bad[g] = good[g]~changeStr("> 3", ">= 3"); c = "python3 node php rexx"~word(wordpos(g, "python javascript php oorexx")); address system "command -v" c with output stem o. error stem e.; if rc \= 0 then do; say "CN05" g "SKIP: not on this machine"; iterate; end
  y = k~examples("e", "", "", "", g); do v over .array~of(.array~of(good[g], 0), .array~of(bad[g], 1)); a = y["code"]~makeArray("0A"x); do i = 1 to a~items; if a[i]~pos("put the old code here") > 0 then a[i] = a[i]~left(max(0, a[i]~verify(" ") - 1)) || v[1]; end; f = tmp || "/" || y["file"]; s = .stream~new(f); s~open("write replace"); s~charOut(a~makeString("L", "0A"x) || "0A"x); s~close; address system c f with output stem o. error stem e.; if rc \= v[2] | e.0 > 0 then l = l g v[2] e.1; end
end; address system "rm -rf" tmp
k = many(P, .array~of('{"id":"r","rule":"if count(tags) > 500 then ok -> no"}', '{"id":"s","rule":"if count(tags) <= 500 then ok -> yes"}')); z = k~examples("e"); if j(z["notes"])~pos("above 100 items") = 0 | j(z)~length > 60000 then l = l "long lists" j(z["notes"]); call report "CN05", l == "", l~left(900)
/* CN06 */
l = ""; k = many(P || ',"gateway":{"read":{"tags":"query.tag","n":"query.n"},"do":{"*":{"action":"ANSWER"}}}', .array~of('{"id":"r","rule":"if count(tags) > 1 then ok -> no"}', '{"id":"s","rule":"if count(tags) <= 1 then ok -> yes"}'))
z = k~putCase("e", "two", '{"tags":["x","x"],"n":1}', '{"ok":"no"}'); if \isT(z["holds"]) then l = l j(z); z = k~call("e", '{"n":1}', "", "dev"); if z["status"] \== "CLARIFY" | z["missing"]~items \= 1 | z["missing"][1]["parameter"] \== "tags" then l = l j(z); c = .directory~new; c["verb"] = "GET"; c["path"] = "/api/gateway/e"; c["query"] = "tag=x&tag=y&n=1"; c["body"] = ""; c["headers"] = .array~of(.array~of("decision-stage", "dev")); z = k~gateway(c); if z["body"]~pos('"ok":"no"') = 0 then l = l "gateway" j(z)~left(300)
if j(k~describe("e", "dev"))~pos("count(") > 0 then l = l "inner name in describe"
z = k~putRule("g", "", '{"id":"r","rule":"if tags has \"red\" then ok -> no"}', ""); z = k~putRule("g", "", '{"id":"s","rule":"if not (tags has \"red\") then ok -> yes"}', ""); z = k~release("e", "", ""); i1 = k~impact("e", "1", "2"); i2 = k~impact("e", "2", "1")
do z over .array~of(i1, i2); if z~hasIndex("error") then do; l = l j(z); iterate; end; if z["changes"]~items = 0 | z["notCompared"]~items > 0 | z["proof"]["ok"]["proof"] \== "PROVED" then l = l "impact" j(z)~left(600); do x over z["changes"]; p1 = k~call("e", all(x["example"]), "", "", "1")["result"]["ok"]; p2 = k~call("e", all(x["example"]), "", "", "2")["result"]["ok"]; if p1 == p2 then l = l "no change:" j(x); end; end
call report "CN06", l == "", l~left(1200)
/* CN07 */
l = ""; do x over .array~of('{"id":"r","rule":"if count(n) > 3 then ok -> yes"}#n is not a list', '{"id":"r","rule":"if count(x) > 3 then ok -> yes"}#not a parameter', '{"id":"r","rule":"if count(tags) > \"b\" then ok -> yes"}#', '{"id":"r","rule":"if count(tags > 3 then ok -> yes"}#bracket', '{"id":"r","rule":"if count(tags) = 1.5 then ok -> yes"}#'); parse var x r "#" w; k = many(P, .array~of(r)); if \k~isA(.String) then do; if r~pos("1.5") > 0 then iterate; l = l "TAKEN" r; end; else if w \== "" & k~pos(w) = 0 then l = l r k; end
k = many(P, .array~of('{"id":"r","rule":"if count(tags) > 3 then ok -> yes"}')); z = k~call("e", '{"tags":[],"count(tags)":9,"n":1}', "", "dev"); if z["status"] \== "INVALID" then l = l j(z); call report "CN07", l == "", l
/* CN02, CN03 */
x = random(1, 9, seed); calls = 0; wrong = 0; proved = 0; done = 0; shown = 0; gaps = 0; clash = 0; mute = 0
do s = 1 to sets
  dom = s // 3; how = word("ANY SEVEREST", random(1, 2)); rs = .array~new; a = .array~new
  do i = 1 to random(2, 5); r = rule(); rs~append(r); a~append('{"id":"r'i'","rule":' || .RulesSay~quoted(r[1]~changeStr("@a", word('"a" 1 "a"', dom + 1))~changeStr("@b", word('"b" 2 "b"', dom + 1))~changeStr("@c", word('"c" 3 "c"', dom + 1))) || '}'); end
  f = .array~of('{"name":"t","type":"STRING","list":true}', '{"name":"t","type":"NUMBER","list":true,"min":1,"max":3,"whole":true}', '{"name":"t","type":"STRING","list":true,"values":["a","b","c"]}')[dom + 1]
  k = many('"parameters":[' || f || ',{"name":"n","type":"NUMBER","min":0,"max":3,"whole":true}],"returns":[{"name":"ok","type":"STRING","values":["no","refer","yes"],"combine":"' || how || '"}]', a); if k~isA(.String) then do; wrong = wrong + 1; say "SET" k~left(300); iterate; end; done = done + 1
  gap = .false; con = .false; won = .set~new
  do i1 over .array~of("", "a", "b", "c", "a b", "a c", "b c", "a b c"); do size = i1~words to 7
    if size > 0 & i1 == "" & dom \= 0 then iterate                      /* nothing else is allowed */
    do n = 0 to 3
      v = truth(rs, i1, size, n, how); if v == "GAP" then gap = .true; if v == "CONFLICT" then con = .true; do w over speaks(rs, i1, size, n); won~put(w); end
      if random(1, 6) = 1 then do; calls = calls + 1; g = '{"t":' || list(i1, size, dom) || ',"n":' || n || '}'; z = k~call("e", g, "", "dev"); u = z["status"]; if u == "DECIDED" then u = z["result"]["ok"]; if u \== v then do; wrong = wrong + 1; if wrong < 5 then say "DIFFERS" g v j(z)~left(300); end; end
    end; end; end
  z = k~found; g2 = z["gaps"]~items > 0; c2 = .false
  do f over z["findings"]; if f["code"] == "CONFLICT" then do; c2 = .true; shown = shown + 1; q = k~call("e", all(f["region"]["example"]), "", "dev"); if q["status"] \== "CONFLICT" then do; wrong = wrong + 1; say "EXAMPLE" j(f)~left(500) q["status"]; end; end
    if f["code"] == "NEVER_SPEAKS" then do; mute = mute + 1; i = f["rule"]~substr(2)~word(1); parse var i i "."; if won~hasIndex(i + 0) then do; wrong = wrong + 1; say "SPEAKS" j(f); end; end; end
  do f over z["gaps"]; shown = shown + 1; q = k~call("e", all(f["example"]), "", "dev"); if q["status"] \== "GAP" then do; wrong = wrong + 1; say "EXAMPLE" j(f)~left(500) q["status"]; end; end
  if gap then gaps = gaps + 1; if con then clash = clash + 1
  if isT(z["proved"]) then do; proved = proved + 1; if g2 \= gap | c2 \= con then do; wrong = wrong + 1; say "PROOF" dom gap g2 con c2 a~makeString("L", " "); end; end; else if g2 & \gap | c2 & \con then do; wrong = wrong + 1; say "INVENTED"; end
end
call report "CN02 CN03", wrong = 0 & done = sets & calls > sets * 15 & proved > sets * 0.9 & shown > sets, wrong done proved shown
say "COUNT" sets "rule sets," calls "calls against the separate judge," shown "examples sent back," gaps "sets with a gap," clash "with a conflict," mute "rules that never speak," proved "proved," wrong "differences"
exit fail
/* a parameter that does not matter for the finding is not in its example; the call then needs none */
all: procedure
  use arg e; return .RulesSay~json(e)
speaks: procedure
  use arg rs, i1, size, n; out = .array~new; do i = 1 to rs~items; if truth(.array~of(rs[i]), i1, size, n, "ANY") \== "GAP" then out~append(i); end; return out
truth: procedure
  use arg rs, i1, size, n, how; got = .array~new
  do r over rs; hit = .false; do alt over r[2]; ok = .true; do t over alt; parse var t kind neg op what; select; when kind == "t" then y = wordpos(what, i1) > 0; otherwise do; m = n; if kind == "k" then m = size; select; when op == ">" then y = m > what; when op == "=" then y = m = what; otherwise y = m <= what; end; end; end; if neg then y = \y; if \y then ok = .false; end; if ok then hit = .true; end; if hit then if \got~hasItem(r[3]) then got~append(r[3]); end
  if got~items = 0 then return "GAP"; if got~items = 1 then return got[1]; if how == "ANY" then return "CONFLICT"; do v over .array~of("no", "refer", "yes"); if got~hasItem(v) then return v; end
rule: procedure
  alts = .array~new; words_ = .array~new
  do random(1, 2); a = .array~new; w = .array~new
    do random(1, 3); neg = random(0, 1); kind = word("t t k k n", random(1, 5)); op = word("> = <=", random(1, 3)); select; when kind == "t" then do; v = word("a b c", random(1, 3)); x = "t has @" || v; end; when kind == "k" then do; v = random(0, 4); x = "count(t)" op v; end; otherwise do; v = random(0, 2); x = "n" op v; end; end; if neg then x = "not (" || x || ")"; a~append(kind neg op v); w~append(x); end
    alts~append(a); words_~append("(" || w~makeString("L", " and ") || ")"); end
  o = word("no refer yes", random(1, 3)); return .array~of("if" words_~makeString("L", " or ") "then ok ->" o, alts, o)
/* these items and as many others as it takes, or some of these again */
list: procedure
  use arg w, size, dom; a = .array~new; do i = 1 to w~words; a~append(w~word(i)); end; do while a~items < size; if dom = 0 & (w == "" | random(1, 2) = 1) then a~append("z" || a~items); else a~append(w~word(random(1, w~words))); end
  b = .array~new; do while a~items > 0; i = random(1, a~items); b~append(a[i]); a~delete(i); end; if b~items = 0 then return "[]"
  if dom = 1 then return "[" || b~makeString("L", ",")~translate("123", "abc") || "]"; return '["' || b~makeString("L", '","') || '"]'
many: procedure expose T0
  use arg d, rules; k = .Kept~new(.RulesMemoryStore~new, T0, "t")
  do r over rules; z = k~putRule("g", "", r, ""); if z~hasIndex("error") then return .RulesSay~json(z); end
  z = k~putEndpoint('{"endpoint":"e","groups":["g"],' || d || '}', ""); if z~hasIndex("error") then return .RulesSay~json(z)~changeStr("\", ""); if z["findings"]~items > 0 then return .RulesSay~json(z["findings"])~changeStr("\", "")
  z = k~release("e", "", ""); if z~hasIndex("error") then return .RulesSay~json(z); if \isT(z["released"]) then return .RulesSay~json(z)~changeStr("\", ""); k~found = z; return k
isT: procedure
  use arg v; if v == .nil then return .false; return .RulesSay~json(v) == "true"
j: procedure
  use arg v; return .RulesSay~json(v)
report: procedure expose fail
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::class Kept subclass RulesDesk
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-24"
::attribute found
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

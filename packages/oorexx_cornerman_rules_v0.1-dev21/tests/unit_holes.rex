/* unit_holes.rex -- HO01 to HO07 of tests/expected.txt. rexx tests/unit_holes.rex SETS SEED
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg sets seed; if sets == "" then sets = 25; if seed == "" then seed = 1223; fail = 0; T0 = "2026-12-23T12:00:00Z"
PAR = '"parameters":[{"name":"age","type":"NUMBER","min":0,"max":120,"whole":true,"title":"the age"},{"name":"place","type":"STRING","values":["UK","EU"]}]'
k = desk('{"id":"a","title":"No sale to minors","rule":"if age < 18 then permitted -> no"}', '{"id":"b","title":"UK sales","rule":"if age > 16 and place = \"UK\" then permitted -> yes","until":"2027-06-30"}'); h = k~holes("e"); o = h["hole"]
call report "HO01", o["says"]~pos('Two rules disagree when the age is 17 and place is UK') = 1 & o["says"]~pos('"No sale to minors" says no, and "UK sales" says yes') > 0 & o["says"]~pos("For example: the age is 17, place is UK") > 0 & o["choices"]~items = 2 & h["left"]~string = 4 & \o~hasIndex("work"), j(h)
/* HO03, HO05 */
r = k~fillHole("e", o["id"], "2", "", "Ann, head of sales"); a = k~call("e", '{"age":17,"place":"UK"}', "", "", "", "main"); b = k~fillHole("e", o["id"], "2"); c = k~fillHole("e", r["hole"]["id"], "9")
call report "HO03", a["result"]["permitted"] == "no" & r["left"]~string = 3 & a["because"][1]["source"] == "Ann, head of sales", j(r)
call report "HO05", b["error"] == "CONFLICT" & c["error"] == "INVALID_ARGUMENT", j(b) j(c)
/* HO02: exactly those cases, those dates */
g = r["hole"]; r = k~fillHole("e", g["id"], "1"); l = ""; do t over .array~of("18 EU 2027-06-30", "120 EU 2026-12-23", "17 EU 2027-01-01", "18 EU 2027-07-01", "18 UK 2027-01-01"); parse var t a1 a2 a3; a = k~call("e", '{"age":'a1',"place":"'a2'"}', "", "", "", "main", a3); l = l a["status"] || ":" || a["result"]["permitted"]; end
call report "HO02", g["says"]~pos("Nothing says what permitted is when the age is 18 to 120 and place is EU and the day is up to 2027-06-30") = 1 & l == " DECIDED:yes DECIDED:yes DECIDED:no GAP:The NIL object DECIDED:yes", g["says"] l
/* a choice for everything, and a choice that cannot be made into one rule */
g = r["hole"]; r = k~fillHole("e", g["id"], "all-2"); a = k~call("e", '{"age":18,"place":"EU"}', "", "", "", "main", "2027-07-01"); call report "HO02 all", a["result"]["permitted"] == "no" & a["byOtherwise"]~items = 1, j(a)
u = desk('{"id":"a","rule":"if age < 18 then permitted -> no"}', '{"id":"b","rule":"if age > 16 then permitted -> yes"}', '"combine":"UNIQUE",'); o = u~holes("e")["hole"]; b4 = u~book~storeOf~entries~items; r2 = u~fillHole("e", o["id"], "1"); call report "HO02 refused", r2["error"] == "CONFLICT" & r2["detail"]~pos("Nothing was changed") > 0 & u~book~storeOf~entries~items = b4, j(r2)
/* HO04 */
l = r["hole"]["choices"][1]["choice"]; r = k~fillHole("e", r["hole"]["id"], "PEOPLE"); w = ""; say_ = .directory~new; do x over .array~of("SIGNIFICANT", "MACHINE", "UK", "CONTRACT", "NO", "PERSONAL"); say_[x] = 1; end
do 20 while r~hasIndex("hole"); q = r["hole"]; c = "value"; do x over q["choices"]; if say_~hasIndex(x["choice"]) then c = x["choice"]; end; w = w c; r = k~fillHole("e", q["id"], c, "30"); if r~hasIndex("error") then do; say j(r); leave; end; end
e = k~release("e", "", ""); e = k~promote("e", "live", .false, ""); call report "HO04", l == "PEOPLE" & r["left"]~string = 0 & e["stage"] == "live" & e["asks"]~items = 0, w j(r) j(e)
/* HO07 */
k~effort = 1; z = desk('{"id":"a","rule":"if x1 > 3 and x2 > 4 and x3 > 5 and x4 > 6 and x5 > 7 and x6 > 8 and place = \"UK\" then permitted -> no"}', '{"id":"b","rule":"if x1 < 3 and x2 < 9 and x6 < 2 then permitted -> yes"}', "", '{"name":"x1","type":"NUMBER"},{"name":"x2","type":"NUMBER"},{"name":"x3","type":"NUMBER"},{"name":"x4","type":"NUMBER"},{"name":"x5","type":"NUMBER"},{"name":"x6","type":"NUMBER"},'); z~effort = 60; h = z~holes("e"); o = h["hole"]; sum = 0; if o \== .nil then do x over o["choices"]; if x["everywhere"] == .nil then sum = sum + 1; end
call report "HO07", \h["proved"]~value & isT(o["sampled"]) & sum = 0 & o["says"]~pos("Only some values were tried") > 0, j(h)
/* HO06: random rules, random choices, every filled example keeps its answer unless a later choice was wider */
x = random(1, 9, seed); steps = 0; most = 0; bad = 0; stuck = 0; ties = 0
do i = 1 to sets
  rs = .array~new
  do n = 1 to random(1, 5)
    w = "if age" word(">= < = >", random(1, 4)) random(0, 100); if random(1, 2) = 1 then w = w 'and place = \"' || word("UK EU", random(1, 2)) || '\"'
    d = ""; if random(1, 4) = 1 then d = ',"until":"2027-0' || random(4, 9) || '-15"'; if random(1, 4) = 1 then d = d || ',"from":"202' || random(6, 7) || '-0' || random(1, 3) || '-10"'
    rs~append('{"id":"r' || n || '","rule":"' || w 'then permitted ->' word("yes no refer", random(1, 3)) || '"' || d || '}')
  end
  k = many(rs); h = k~holes("e"); m = 0
  do while h~hasIndex("hole") & m < 60
    o = h["hole"]; if o["kind"] == "DATA" then leave; m = m + 1; n = random(1, 3); if o["kind"] == "GAP" & random(1, 12) = 1 then ch = "all-"n; else ch = n
    do y over o["choices"]; if y["choice"] == ch then want = y["value"]; end
    h2 = k~fillHole("e", o["id"], ch, "", "set" i); if h2~hasIndex("error") then do; if h2["detail"]~pos("on the same day") > 0 then do; ties = ties + 1; leave; end; stuck = stuck + 1; say "STUCK" i j(h2)~left(300) o["says"] j(rs); leave; end
    a = k~call("e", j(o["example"]), "", "", "", "main", o["asOf"]); if a["result"]["permitted"] \== want then do; bad = bad + 1; say "WRONG" i o["says"] want j(a); end; h = h2
  end
  steps = steps + m; most = max(most, m); if m >= 60 then do; bad = bad + 1; say "NO END" i j(rs); end
  if h~hasIndex("hole") then if h["hole"]["kind"] == "DATA" then do; e = k~release("e", "", ""); if e["status"] \== "COMPATIBLE" then do; bad = bad + 1; say "NOT CLEAN" i e["status"]; end; end
end
call report "HO06", bad = 0 & stuck = 0, bad stuck; say "HO06" sets "rule sets," steps "holes filled, at most" most "in one set, wrong" bad "stuck" stuck "left to a person because of the same day" ties
exit fail
desk: procedure expose T0 PAR
  use arg r1, r2, how = "", more = ""
  k = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom"); do r over .array~of(r1, r2); e = k~putRule("g", "", r, ""); if e~hasIndex("error") then say .RulesSay~json(e); end
  e = k~putEndpoint('{"endpoint":"e",' || PAR~changeStr('[{', '[' || more || '{') || ',"groups":["g"],"returns":[{' || how || '"name":"permitted","type":"STRING","values":["yes","no"]}]}', ""); if e~hasIndex("error") then say .RulesSay~json(e); return k
many: procedure expose T0 PAR
  use arg rs; k = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom"); do r over rs; e = k~putRule("g", "", r, ""); if e~hasIndex("error") then say .RulesSay~json(e) r; end
  e = k~putEndpoint('{"endpoint":"e",' || PAR || ',"groups":["g"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no","refer"]}]}', ""); return k
isT: procedure
  use arg v; if v == .nil then return .false; return v~value
j: procedure
  use arg v; return .RulesSay~json(v)
report:
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

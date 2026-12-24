/* unit_rules.rex -- BR01 to BR23 of tests/expected.txt, through the service.
 *  BR24 and BR25 run in the real Cornerman core: tests/run_core.sh.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
fail = 0; svc = .RulesService~new(.RulesMemoryStore~new, "2026-12-23"); nl = "0A"x
AGE = '{"name":"age","type":"NUMBER","min":0,"max":120,"whole":true}'; CTY = '{"name":"country","type":"STRING","values":["UK","IE","FR"]}'
INC = '{"name":"income","type":"NUMBER","min":0,"max":1000000}'; BR = '{"name":"bankrupt","type":"BOOLEAN"}'
DEC = '{"name":"decision","type":"STRING","values":["REJECT","REFER","APPROVE"]'

/* BR01 */
r = svc~check(ep(AGE, DEC"}", rule("a", "DROOLS", "x")","rule("b", "FEEL", "1", '"version":"9"')))
f = r["findings"]; m = f[1]["message"]
call report "BR01", r["status"] == "INCOMPATIBLE" & f[1]["code"] == "LANGUAGE" & f[1]["rule"] == "a" & m~pos("DROOLS") > 0 & m~pos("DATALOG positive-2") > 0 & m~pos("DECISION-TABLE 1") > 0 & f[2]["rule"] == "b" & f[2]["code"] == "LANGUAGE", say_(r)

/* BR02: a fault in each language that has one, at its true place */
t1 = "age || decision" || nl || '< x18 || "REJECT"'; bad = ""
do c over .array~of(.array~of("DECISION-TABLE", t1, t1~pos("x18")), .array~of("FEEL", 'if age > then "REJECT" else "NONE"', 10), .array~of("NUMERIC-DECISION", "WHEN age GE ten THEN REJECT ELSE NONE", 13), .array~of("DATALOG", "external age(", 1), .array~of("NORMATIVE", "oblige pay from x", 17), .array~of("LITERAL-DECISION", "MAYBE", 1))
  r = svc~check(ep(AGE, DEC"}", rule("r", c[1], c[2])))
  f = r["findings"]; e = .nil; do x over f; if x["rule"] == "r" & x~hasIndex("start") then e = x; end
  if e == .nil then bad = bad c[1] "no place:" say_(r)
  else if c[1] \== "DATALOG" & e["start"]~value \= c[3] then bad = bad c[1] "at" e["start"]~value "not" c[3]
  else if e["length"]~value < 1 then bad = bad c[1] "no length"
end
call report "BR02", bad == "", bad

/* BR03 */
r = svc~check(ep(AGE","CTY","BR, DEC"}", rule("a", "FEEL", 'if country = 1 then "REJECT" else "NONE"')","rule("b", "FEEL", 'if agee > 1 then "REJECT" else "NONE"')","rule("c", "DECISION-TABLE", "town || decision" || nl || '- || "REJECT"')","rule("d", "FEEL", 'if bankrupt then "REJECT" else "NONE"')))
k = codes(r)
call report "BR03", k == "a:FIELD_TYPE b:UNKNOWN_FIELD c:UNKNOWN_FIELD d:BOOLEAN_REQUIRED", k

/* BR04 */
r = svc~check(ep(AGE, DEC"}", rule("a", "DECISION-TABLE", "age || decision" || nl || '- || "MAYBE"')","rule("b", "FEEL", 'if age > 1 then "REJECT" else "NO"')","rule("c", "FEEL", "age + 1")","rule("d", "LITERAL-DECISION", "ACCEPT", '"map":{"ACCEPT":"APPROVE","MAYBE":"REFER"}')))
k = codes(r)
call report "BR04", k == "a:VALUE b:VALUE c:VALUE d:MAP", k

/* BR05, BR06: two languages that can disagree; the request that shows it */
two = ep(AGE","INC, DEC"}", rule("table", "DECISION-TABLE", "age || decision" || nl || '< 18 || "REJECT"' || nl || '>= 18 || "APPROVE"')","rule("feel", "FEEL", 'if income < 5000 then "REFER" else "NONE"'))
r = svc~check(two); c = .nil; n = 0; do f over r["findings"]; if f["code"] == "CONFLICT" then do; c = f; n = n + 1; end; end
ok = r["status"] == "INCOMPATIBLE" & n = 2; if ok then ok = c["region"]["example"]~items = 2
call report "BR05", ok & \isTrue(svc~publish(two, .true)["published"]), say_(r)
bad = ""
do f over r["findings"]; if f["code"] == "CONFLICT" then do; a = svc~decide("", "", .RulesSay~json(f["region"]["example"]), f["region"]["asOf"], two); if a["status"] \== "CONFLICT" then bad = bad a["status"]; end; end
fixed = two~changeStr(DEC"}", DEC',"combine":"SEVEREST"}'); r2 = svc~check(fixed)
call report "BR06", n > 0 & bad == "" & r2["status"] == "COMPATIBLE" & codes(r2) == "", bad say_(r2)

/* BR07 */
r = svc~check(ep(AGE, DEC',"combine":"PRIORITY"}', rule("a", "DECISION-TABLE", "policy FIRST" || nl || "age || decision" || nl || '< 50 || "REJECT"' || nl || '< 20 || "REFER"' || nl || '- || "APPROVE"', '"priority":5')","rule("quiet", "FEEL", 'if age > 200 then "REJECT" else "NONE"')","rule("under", "FEEL", 'if age > 60 then "REFER" else "NONE"')))
k = codes(r); rows = ""; do f over r["findings"]; if f["code"] == "ROW_NEVER_USED" then rows = rows f["message"]~word(2); end
call report "BR07", k == "a:ROW_NEVER_USED quiet:NEVER_SPEAKS under:ALWAYS_OUTVOTED" & rows == " R2", k rows

/* BR08 */
d = '"derived":[{"name":"p","type":"NUMBER","rule":"rp"},{"name":"q","type":"NUMBER","rule":"rq"}]'
r = svc~check(ep(AGE, DEC"}", rule("rp", "FEEL", "q + 1", '"output":""')","rule("rq", "FEEL", "p + age", '"output":""')","rule("z", "FEEL", 'if p > 3 then "REJECT" else "APPROVE"'), d))
call report "BR08", codes(r)~pos("CYCLE") > 0 & r["status"] == "INCOMPATIBLE", codes(r)

/* BR09 */
r1 = svc~check(ep(AGE","INC, DEC"}", rule("a", "FEEL", 'if income / 100 - age > 3 then "REJECT" else "APPROVE"')))
r2 = svc~check(ep('{"name":"links","type":"RELATION","columns":["a","b"]}', '{"name":"ok","type":"BOOLEAN"}', rule("g", "DATALOG", "external links. path(X,Y) :- links(X,Y). path(X,Z) :- links(X,Y), path(Y,Z). ?- path(paris,rome).")))
r3 = svc~check(two); r4 = svc~check(ep(AGE, DEC"}", rule("a", "DROOLS", "x")))
r5 = svc~check(ep(INC","CTY, '{"name":"fee","type":"NUMBER","max":100}', rule("a", "FEEL", "income / 100")))
wide = ""; tests = ""; do i = 1 to 9; wide = wide || ',{"name":"n'i'","type":"NUMBER"}'; end
many = ""; do i = 1 to 8; many = many || "," || rule("m"i, "DECISION-TABLE", "n"i "| n"i+1 "|| decision" || nl || '[1..'i+1'] | > 5 || "REJECT"' || nl || '> 40 | <= 'i' || "REFER"' || nl || '(20..30) | - || "APPROVE"'); end
r6 = svc~check(ep(wide~substr(2), DEC',"combine":"PRIORITY"}', many~substr(2)))
k = r1["proof"]["decision"]["proof"] r2["proof"]["ok"]["proof"] r3["proof"]["decision"]["proof"] r4["proof"]["decision"]["proof"] r5["proof"]["fee"]["conflicts"] r6["proof"]["decision"]["conflicts"]
call report "BR09", k == "SAMPLED NOT_ANALYSED PROVED NOT_ANALYSED SAMPLED SAMPLED", k

/* BR10, BR11 */
one = ep(AGE","CTY, DEC"}", rule("in", "FEEL", 'if age >= 0 then "APPROVE" else "NONE"')","rule("fr", "FEEL", 'if age >= 0 then "APPROVE" else "NONE"', '"applies":{"country":"\"FR\""}')","rule("old", "FEEL", 'if age >= 0 then "APPROVE" else "NONE"', '"until":"2026-06-30"')","rule("next", "FEEL", 'if age >= 0 then "APPROVE" else "NONE"', '"from":"2027-01-01","until":"2027-01-31"'))
a = svc~select("", "", '{"age":3,"country":"UK"}', "", one); b = svc~select("", "", '{"age":3}', "", one); k = stand(a) "/" stand(b)
why = 0; do x over a["rules"]; if x["reason"] \== "" then why = why + 1; end
call report "BR10", k == "in:SELECTED fr:OUT_OF_SCOPE old:NOT_IN_FORCE next:NOT_IN_FORCE / in:SELECTED fr:SCOPE_UNKNOWN old:NOT_IN_FORCE next:NOT_IN_FORCE" & why = 3, k
k = ""; do day over .array~of("2026-06-30", "2026-07-01", "2026-12-31", "2027-01-01", "2027-01-31", "2027-02-01"); x = stand(svc~select("", "", '{"age":3,"country":"UK"}', day, one)); k = k (x~pos("old:SELECTED") > 0)(x~pos("next:SELECTED") > 0); end
call report "BR11", k == " 10 00 00 01 01 00", k

/* BR12 */
s2 = .RulesService~new(.RulesMemoryStore~new, "2026-12-23")
p1 = s2~publish(ep(AGE, DEC"}", rule("a", "DECISION-TABLE", "age || decision" || nl || '- || "APPROVE"'),, "loan")); p2 = s2~publish(ep(AGE","CTY, DEC"}", rule("a", "DECISION-TABLE", "age || decision" || nl || '- || "REFER"'),, "visa"))
a = s2~decide("", "", '{"age":3,"country":"UK"}'); b = s2~decide("", "", '{"age":3}'); c = s2~decide("", "", '{"height":3}'); d = s2~decide("loan", "", '{"age":3}')
call report "BR12", a["endpoint"] == "visa" & a["status"] == "DECIDED" & b["status"] == "WHICH_ENDPOINT" & b["endpoints"]~items = 2 & c["status"] == "NO_ENDPOINT" & d["status"] == "DECIDED", say_(a) say_(b) say_(c)

/* BR13: six languages in one request */
six = ep(AGE","INC","BR',{"name":"links","type":"RELATION","columns":["a","b"]},{"name":"due","type":"DATE"},{"name":"paid","type":"DATE"}', DEC',"combine":"SEVEREST"}', -
  rule("t", "DECISION-TABLE", "age | score || decision" || nl || '>= 18 | > 3 || "APPROVE"')","rule("score", "FEEL", "income / 1000", '"output":""')","rule("n", "NUMERIC-DECISION", "WHEN income GE 100 THEN APPROVE ELSE REFER")","rule("l", "LITERAL-DECISION", "ACCEPT", '"map":{"ACCEPT":"APPROVE"}')"," -
  || rule("g", "DATALOG", "external links. ?- links(ann,fraud).", '"map":{"true":"REJECT"}')","rule("o", "NORMATIVE", "oblige repay from 20260101 until 20261231 asof due when always unless never by 20260630 observed paid", '"map":{"VIOLATED":"REFER"}'), '"derived":[{"name":"score","type":"NUMBER","rule":"score"}]')
r = svc~check(six); a = svc~decide("", "", '{"age":30,"income":9000,"bankrupt":false,"links":[["bob","fraud"]],"due":"2026-03-01","paid":"2026-02-01"}', "", six); b = svc~decide("", "", '{"age":30,"income":9000,"links":[["ann","fraud"]],"due":"2026-03-01","paid":"2026-02-01"}', "", six)
call report "BR13", codes(r)~pos("ERROR") = 0 & a["status"] == "DECIDED" & val(a) == "APPROVE" & a["outputs"]["decision"]["by"]~makeString("L", ",") == "t,n,l" & val(b) == "REJECT" & b["outputs"]["decision"]["by"]~makeString("L", ",") == "g", codes(r) say_(a) say_(b)

/* BR14 */
m1 = ep(AGE, DEC',"combine":"SEVEREST"}', rule("law", "FEEL", 'if age > 10 then "APPROVE" else "NONE"', '"mandatory":true')","rule("house", "FEEL", 'if age > 5 then "REJECT" else "NONE"'))
m2 = m1~changeStr('SEVEREST', 'ANY')~changeStr('"id":"house"', '"mandatory":true,"id":"house"')
a = svc~decide("", "", '{"age":20}', "", m1); b = svc~decide("", "", '{"age":7}', "", m1); c = svc~decide("", "", '{"age":20}', "", m2)
call report "BR14", val(a) == "APPROVE" & val(b) == "REJECT" & c["status"] == "CONFLICT", val(a) val(b) c["status"]

/* BR15 */
k = ""; num = '{"name":"n","type":"NUMBER"'; rr = rule("a", "FEEL", "age + 1", '"priority":1')","rule("b", "FEEL", "age * 3", '"priority":2')","rule("c", "FEEL", "abs(age - 9)")
do h over "ANY UNIQUE PRIORITY SUM MIN MAX"~makeArray(" "); a = svc~decide("", "", '{"age":4}', "", ep(AGE, num',"combine":"'h'"}', rr)); k = k h"="show(a, "n"); end
a = svc~decide("", "", '{"age":4}', "", ep(AGE, num',"combine":"COLLECT","list":true}', rr)); k = k "COLLECT="show(a, "n")
a = svc~decide("", "", '{"age":4}', "", ep(AGE, DEC',"combine":"SEVEREST"}', rule("a", "FEEL", 'if age > 1 then "APPROVE" else "REJECT"')","rule("b", "FEEL", 'if age > 1 then "REFER" else "REJECT"'))); k = k "SEVEREST="show(a, "decision")
a = svc~decide("", "", '{"age":4}', "", ep(AGE, DEC',"combine":"UNIQUE"}', rule("a", "FEEL", 'if age > 1 then "REFER" else "REJECT"')","rule("b", "FEEL", 'if age > 1 then "NONE" else "REJECT"'))); k = k "UNIQUE1="show(a, "decision")
call report "BR15", k == ' ANY=CONFLICT UNIQUE=CONFLICT PRIORITY=12 SUM=22 MIN=5 MAX=12 COLLECT=[5,12,5] SEVEREST="REFER" UNIQUE1="REFER"', k

/* BR16 */
q = ep(AGE","CTY","INC, DEC',"combine":"SEVEREST"}', rule("t", "DECISION-TABLE", "policy FIRST" || nl || "age | country || decision" || nl || '< 18 | - || "REJECT"' || nl || '- | "UK" || "APPROVE"' || nl || '- | - || "REFER"')","rule("i", "FEEL", 'if income < 0 then "REFER" else "NONE"'))
a = svc~decide("", "", '{"age":30}', "", q); b = svc~decide("", "", '{"age":10}', "", q); ok = a["status"] == "CLARIFY" & a["ask"]~items = 1
if ok then ok = a["ask"][1]["field"] == "country" & a["ask"][1]["values"] == '"UK", "IE", "FR"' & a["ask"][1]["rules"]~makeString("L", ",") == "t"
call report "BR16", ok & a["notNeeded"]~makeString("L", ",") == "income" & b["status"] == "DECIDED" & val(b) == "REJECT" & b["notNeeded"]~makeString("L", ",") == "country,income", say_(a) say_(b)

/* BR17 */
a = s2~decide("loan", "1", '{"age":3}'); b = s2~decide("loan", "1", '{"age":3}')
call report "BR17", a["version"] == "1" & a["digest"] == p1["digest"] & a["digest"]~length = 64 & a["rules"][1]["said"]["decision"] == "APPROVE" & isTrue(a["rules"][1]["counted"]) & say_(a) == say_(b), say_(a)

/* BR18 */
a = svc~decide("", "", '{"age":"18"}', "", q); b = svc~decide("", "", '{"age":18.5}', "", q); c = svc~decide("", "", '{"age":121,"country":"DE"}', "", q); d = svc~decide("", "", '{"age":10,"shoe":9,"pet":{"name":"Rex"}}', "", q); e = svc~decide("", "", '[1]', "", q)
call report "BR18", a["status"] == "INVALID" & a["wrong"][1]["field"] == "age" & b["status"] == "INVALID" & c["wrong"]~items = 2 & d["status"] == "DECIDED" & d["ignored"]~makeString("L", ",") == "pet.name,shoe" & e["error"] == "INVALID_ARGUMENT", say_(a) say_(b) say_(c) say_(d)

/* BR19 to BR21 */
g = ep(AGE","CTY, DEC"}", rule("t", "DECISION-TABLE", "age | country || decision" || nl || '< 18 | - || "REJECT"' || nl || '[18..65) | "UK" || "APPROVE"' || nl || '>= 80 | "IE" || "REFER"'))
a = svc~decide("", "", '{"age":70,"country":"UK"}', "", g); ok = a["status"] == "GAP" & \a["outputs"]["decision"]~hasIndex("value")
if ok then do; near = a["gaps"][1]["nearest"]; ok = near~items = 2; if ok then ok = near[2]["row"] == "R2" & near[2]["failed"]~items = 1 & near[2]["failed"][1] == "age is 70 and the row needs [18..65)"; end
call report "BR19", ok, say_(a)
r = svc~check(g); bad = ""; do x over r["gaps"]; y = svc~decide("", "", .RulesSay~json(x["example"]), x["asOf"], g); if y["status"] \== "GAP" then bad = bad y["status"]; end
w = ""; do x over r["gaps"]; w = w || x["when"] || ";"; end
call report "BR20", r["status"] == "COMPATIBLE_WITH_GAPS" & bad == "" & w == 'age in [18..64] and country one of "IE", "FR";age in [65..79];age >= 80'~left(0) || w & r["gaps"]~items >= 2, bad w
o = g~changeStr('"version":"1"', '"version":"1","otherwise":{"decision":"REFER"}'); r = svc~check(o); a = svc~decide("", "", '{"age":70,"country":"UK"}', "", o); b = svc~decide("", "", '{"age":7,"country":"UK"}', "", o)
call report "BR21", r["status"] == "COMPATIBLE" & val(a) == "REFER" & isTrue(a["outputs"]["decision"]["otherwise"]) & \isTrue(b["outputs"]["decision"]["otherwise"]) & a["gaps"]~items = 1, say_(a)

/* BR22 */
r = svc~check(ep(AGE, DEC"}", rule("now", "DECISION-TABLE", "age || decision" || nl || '- || "APPROVE"', '"until":"2027-03-31"')","rule("next", "DECISION-TABLE", "age || decision" || nl || '- || "REFER"', '"from":"2027-04-02"')))
call report "BR22", r["gaps"]~items = 1 & r["gaps"][1]["when"] == "as-of date = 2027-04-01", say_(r)

/* BR23 */
s3 = .RulesService~new(.RulesMemoryStore~new, "2026-12-23")
a = s3~publish(two); b = s3~publish(g); c = s3~publish(g, .true); d = s3~publish(g, .true); e = s3~publish(o, .true); l = s3~list
call report "BR23", \isTrue(a["published"]) & \isTrue(b["published"]) & isTrue(c["published"]) & \isTrue(c["already"]) & isTrue(d["already"]) & e["error"] == "CONFLICT" & l["endpoints"]~items = 1 & l["endpoints"][1]["digest"] == c["digest"], say_(a["reason"]) say_(b["reason"]) say_(e) say_(l)
exit fail

/* ---------------------------------------------------------------- */
report:
  use arg id, ok, detail
  if ok then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end
  return
ep: procedure
  use arg fields, outputs, rules, extra = "", name = "e"
  if extra \== "" then extra = "," || extra
  return '{"endpoint":"'name'","version":"1","fields":['fields'],"outputs":['outputs'],"rules":['rules']'extra'}'
rule: procedure
  use arg id, lang, text, extra = ""
  if extra \== "" then extra = "," || extra
  return '{"id":"'id'","language":"'lang'","definition":' || .RulesSay~quoted(text) || extra'}'
say_: procedure
  use arg x
  return .RulesSay~json(x)
codes: procedure
  use arg r
  a = .array~new; do f over r["findings"]; if f["severity"] \== "NOTE" then a~append(f["rule"]":"f["code"]); end
  return a~makeString("L", " ")
stand: procedure
  use arg a
  l = .array~new; do x over a["rules"]; l~append(x["rule"] || ":" || x["standing"]); end
  return l~makeString("L", " ")
val: procedure
  use arg a
  if \a~hasIndex("outputs") then return "none"
  if \a["outputs"]["decision"]~hasIndex("value") then return "none"
  return a["outputs"]["decision"]["value"]
show: procedure
  use arg a, o
  if a~hasIndex("error") then return a["detail"] .RulesSay~json(a["findings"])
  x = a["outputs"][o]; if x~hasIndex("value") then return .RulesSay~json(x["value"]); return x["status"]
isTrue: procedure
  use arg v
  if v == .nil then return .false
  return v~value
::requires "RulesCrypto.cls"
::requires "RulesService.cls"

/* unit_shelf.rex -- CA01 to CA07 of tests/expected.txt.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"; S = .RulesShelf
a = desk("yes"); S~clear; r = ask(a[1]); c0 = S~compiled; do 5; r = ask(a[1]); end
call report "CA01", S~compiled = c0 & r == "yes", S~compiled c0 r
/* CA03 */
k = a[1]; l = ""; e = k~putRule("g", "", '{"id":"a","rule":"if n >= 0 then ok -> no"}', ""); if ask(k) \== "yes" then l = l "prod moved without a release"; e = k~release("e", "", ""); if ask(k, "dev") \== "no" then l = l "rule not seen"
e = k~branch("g", "x", "main", ""); e = k~putRule("g", "x", '{"id":"a","rule":"if n >= 0 then ok -> maybe"}', ""); e = k~release("e", "x", ""); if ask(k, "dev") \== "maybe" then l = l "branch not seen"
e = k~rollback("e", "dev", "2", ""); if e~hasIndex("error") then l = l e["detail"]; if ask(k, "dev") \== "no" then l = l "rollback not seen"
e = k~putEndpoint(def("CHANGED"), ""); e = k~release("e", "", ""); d = k~describe("e", "dev"); if .RulesSay~json(d)~pos("CHANGED") = 0 then l = l "definition not seen"; if ask(k, "prod") \== "yes" then l = l "prod changed"
call report "CA03", l == "", l
/* CA04: the same names, the same day, the same author, other rules */
b = desk("yes"); c = desk("no"); l = ""; do 3; if ask(b[1]) \== "yes" then l = l "one"; if ask(c[1]) \== "no" then l = l "two"; end
call report "CA04", l == "", l
/* CA05 */
S~clear; do i = 1 to 60; e = S~endpoint('{"endpoint":"e'i'","version":"1","fields":[{"name":"n","type":"NUMBER"}],"outputs":[{"name":"ok","type":"NUMBER","combine":"ANY"}],"rules":[{"id":"a","language":"FEEL","definition":"n","output":"ok"}]}'); end; h1 = S~holds("E")
c0 = S~compiled; e = S~endpoint(text(60)); c1 = S~compiled; e = S~endpoint(text(1)); c2 = S~compiled
S~clear; do i = 1 to 9; e = S~endpoint(text(i, copies("t", 600000))); end; h2 = S~holds("E"); e = S~endpoint(text(99, copies("t", 2100000))); h3 = S~holds("E")
call report "CA05", h1[1] = 48 & c1 = c0 & c2 = c0 + 1 & h2[2] <= 4000000 & h2[1] = 6 & h3[1] = h2[1], h1[1] c1 - c0 c2 - c1 h2[1] h2[2] h3[1]
/* CA06 */
S~clear; e = S~endpoint('{"endpoint":"bad"}'); n = S~holds("E")[1]; k = desk("yes")[1]; m0 = S~holds("M")[1]; e = k~putRule("g", "", '{"id":"z","rule":"if nosuch > 1 then ok -> no"}', ""); call report "CA06", n = 0 & e["findings"]~items > 0 & S~holds("M")[1] = m0, n e["findings"]~items m0 S~holds("M")[1]
/* CA07: the release is altered on the disk after it was used */
a = desk("yes"); r1 = ask(a[1]); st = a[2]; o = st~get("L|e|1"); x = st~put("L|e|1", o~changeStr('"yes\"', '"no\"')); changed = st~get("L|e|1") \== o; r2 = ask(a[1]); x = st~put("L|e|1", o); r3 = ask(a[1])
call report "CA07", r1 == "yes" & changed & r2~pos("digest differs") > 0 & r3 == "yes", r1 changed r2 r3
/* CA02, a short walk; the long one is in MEASUREMENTS.md */
one = .array~new; two = .array~new; address system "rexx tests/walk_same.rex 12 90210" with output using (one); address system "rexx tests/walk_same.rex 12 90210 off" with output using (two); same = one~items = two~items & one~items > 300; do i = 1 to one~items while same; same = one[i] == two[i]; end
call report "CA02", same, one~items two~items
/* SP02 */
S~clear; a = desk("yes"); k = a[1]; c0 = S~compiled; e = k~putEndpoint(def("T")~changeStr('"groups"', '"data":{"about":"PEOPLE"},"groups"'), ""); call report "SP02", \e~hasIndex("error") & S~compiled = c0, S~compiled c0 .RulesSay~json(e)~left(200)
/* QK02 */
S~clear; k = desk("yes")[1]; e = k~putRule("g", "", '{"id":"a","rule":"if n >= 0 then ok -> maybe"}', ""); c0 = S~compiled; e = k~release("e", "", ""); c1 = S~compiled; r = ask(k, "dev"); e = k~release("e", "", ""); call report "QK02", c1 = c0 & S~compiled = c0 & r == "maybe" & e["release"]~string == 3, c0 c1 S~compiled r .RulesSay~json(e)~left(200)
/* SP03 */
st = .Counted~new; k = .RulesDesk~new(st, T0, "t"); e = k~putRule("g", "", '{"id":"a","rule":"if n >= 0 then ok -> yes"}', ""); e = k~putEndpoint(def("T"), ""); l = ""
st~n = 0; e = k~putRule("g", "", '{"id":"b","rule":"if n > 9 then ok -> no"}', ""); n1 = st~n; st~n = 0; e = k~stagesOf(""); m1 = st~n
do i = 1 to 2000; x = st~put("R|other|r"i"|1", "{}"); end
st~n = 0; e = k~putRule("g", "", '{"id":"b","rule":"if n > 8 then ok -> no"}', ""); n2 = st~n; st~n = 0; e = k~stagesOf(""); m2 = st~n
do i = 1 to 3; e = k~putEndpoint(def("T")~changeStr('"endpoint":"e"', '"endpoint":"e'i'"'), ""); end; if names(k) \== "e e1 e2 e3" then l = l names(k)
/* a store of dev9: no list */
o = st~kept; x = o~remove("I|endpoints"); if names(k) \== "e e1 e2 e3" then l = l "old store:" names(k); st~n = 0; x = names(k); if st~n > 100 then l = l "the list was not kept"
/* a name on the list whose definition was never written */
x = st~put("I|endpoints", '{"names":["e","e1","e2","e3","lost"]}'); e = k~putRule("g", "", '{"id":"c","rule":"if n > 7 then ok -> no"}', ""); if e~hasIndex("error") then l = l e["detail"]; if names(k) \== "e e1 e2 e3" then l = l "lost name:" names(k)
call report "SP03", l == "" & n2 <= n1 + 2 & m2 = m1, n1 n2 m1 m2 l
exit fail
names: procedure
  use arg k; a = .array~new; do x over k~stagesOf("")["endpoints"]; a~append(x["endpoint"]~string); end; return a~makeString("L", " ")
text: procedure
  use arg i, t = ""; if t == "" then return '{"endpoint":"e'i'","version":"1","fields":[{"name":"n","type":"NUMBER"}],"outputs":[{"name":"ok","type":"NUMBER","combine":"ANY"}],"rules":[{"id":"a","language":"FEEL","definition":"n","output":"ok"}]}'
  return '{"endpoint":"e'i'","title":"'t'","version":"1","fields":[{"name":"n","type":"NUMBER"}],"outputs":[{"name":"ok","type":"NUMBER","combine":"ANY"}],"rules":[{"id":"a","language":"FEEL","definition":"n","output":"ok"}]}'
def: procedure
  use arg t; return '{"endpoint":"e","title":"'t'","parameters":[{"name":"n","type":"NUMBER","min":0,"max":9}],"groups":["g"],"returns":[{"name":"ok","type":"STRING","values":["yes","maybe","no"]}]}'
desk: procedure expose T0
  use arg w; st = .RulesMemoryStore~new; k = .RulesDesk~new(st, T0, "t"); e = k~putRule("g", "", '{"id":"a","rule":"if n >= 0 then ok -> 'w'"}', ""); e = k~putEndpoint(def("T"), ""); e = k~release("e", "", ""); do to over .array~of("live", "prod"); e = k~promote("e", to, .true, ""); if e~hasIndex("error") then say .RulesSay~json(e); end; return .array~of(k, st)
ask: procedure
  use arg k, stage = "prod"; r = k~call("e", '{"n":3}', "", stage); if r~hasIndex("error") then return r["detail"]; return r["result"]["ok"]~string
report:
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

::class Counted subclass RulesMemoryStore
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-24"
::attribute n
::attribute kept get
::method init; expose n kept; n = 0; kept = .directory~new
::method get; expose n kept; use strict arg key; n = n + 1; return kept[key]
::method put; expose kept; use strict arg key, value; kept[key] = value; return .true
::method entries; expose n kept; a = .array~new; do k over kept~allIndexes; f = .directory~new; f["key"] = k; f["value"] = kept[k]; a~append(f); n = n + 1; end; return a

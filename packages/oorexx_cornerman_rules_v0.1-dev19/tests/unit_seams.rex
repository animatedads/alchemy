/* unit_seams.rex -- SE01, SE03, SE05 and SE06 of tests/expected.txt, from Gemini's questions of 24 December 2026.
 *  rexx tests/unit_seams.rex SETS SEED. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"; parse arg sets seed .; if sets == "" then sets = 80; if seed == "" then seed = 1801
R0 = '"returns":[{"name":"ok","type":"STRING","values":["no","yes"]}]'; acute = "CC81"x
k = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom"); L = .Said~new; k~answerer = L; k~carrier = L
call must k~putRule("g", "", '{"id":"a","rule":"if age < 18 then ok -> no"}', ""); call must k~putRule("g", "", '{"id":"b","rule":"if age >= 18 then ok -> yes"}', "")
call must k~putEndpoint('{"endpoint":"e","parameters":[{"name":"age","type":"NUMBER"},{"name":"café","type":"STRING"}],"groups":["g"],"gateway":{"read":{"age":"body.age"},"do":{"*":{"action":"ANSWER"}}},' || R0 || '}', ""); call must k~release("e", "", "")
/* SE01 */
l_ = ""
do x over .array~of('{"age":17,"age":40}', '{"age":17,"\u0061ge":40}', '{"café":"x","cafe' || acute || '":"y"}', '{"x":{"b":1,"b":2}}', '{"x":[{"b":1,"b":2}]}'); z = k~call("e", x, "", "dev"); if z["detail"] == .nil then l_ = l_ x; else if z["detail"]~pos("twice in one object") = 0 then l_ = l_ x z["detail"]; end
z = k~call("e", '{"age":17}', '{"q":1,"q":2}', "dev"); if \z~hasIndex("error") then l_ = l_ "answers"
do z over .array~of(k~putRule("g", "", '{"id":"c","id":"d","rule":"ok -> yes"}', ""), k~putEndpoint('{"endpoint":"e","groups":["g"],"groups":["h"]}', ""), k~putCase("e", "x", '{"age":1,"age":20}', '{"ok":"no"}'), k~putProcess('{"process":"p","process":"q","steps":[]}', "")); if \z~hasIndex("error") then l_ = l_ j(z); else if z["detail"]~pos("twice") = 0 then l_ = l_ j(z); end
z = k~bodyFor("POST", "/api/decide/e", '{"parameters":{"age":17,"age":40},"stage":"dev"}'); if z[1] \= 400 | z[2]~pos("twice") = 0 then l_ = l_ "door" z[1] z[2]~left(200); z = k~bodyFor("POST", "/api/decide/e", '{"parameters":{"age":17},"parameters":{"age":40},"stage":"dev"}'); if z[1] \= 400 then l_ = l_ "door 2"
c = .directory~new; c["verb"] = "POST"; c["path"] = "/api/gateway/e"; c["query"] = ""; c["body"] = '{"age":17,"\u0061ge":40}'; c["headers"] = .array~of(.array~of("decision-stage", "dev")); z = k~gateway(c); if z["status"]~string \== "400" then l_ = l_ "gateway" j(z)
call must k~putRule("q", "", '{"id":"f","rule":"if fraud then ok -> no"}', ""); call must k~putRule("q", "", '{"id":"h","rule":"if not fraud then ok -> yes"}', "")
D = '{"endpoint":"ask","parameters":[{"name":"text","type":"STRING"}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Is this a fraud?","sends":["text"],"ifNoAnswer":true,"from":{"kind":"LLM"}}],"groups":["q"],' || R0 || ',"data":{"about":"PEOPLE","effect":"SIGNIFICANT","decides":"@","law":["UK"],"basis":"CONTRACT","contact":"a at example.org","purpose":"p"}}'
call must k~putEndpoint(D~changeStr("@", "MACHINE"), ""); call must k~release("ask", "", ""); L~text = '{"answer":true,"answer":false}'; z = k~call("ask", '{"text":"x"}', "", "dev"); if \isT(z["questions"][1]["assumed"]) then l_ = l_ "LLM" j(z["questions"])
call must k~putProcess('{"process":"p","targets":{"t":{"url":"https://t.example.org/x"}},"steps":[{"id":"one","get":"t","take":{"n":{"type":"NUMBER"}}},{"id":"two","ask":"e","with":{"age":"one.n"},"go":["yes"]}]}', ""); L~text = '{"n":17,"n":40}'; z = k~runProcess("p", "{}", "dev"); if z["status"] \== "COULD_NOT_CHECK" then l_ = l_ "API" j(z)~left(300)
if k~call("e", '{"age":17,"x":{"age":3},"y":[{"b":1},{"b":2}]}', "", "dev")["status"] \== "DECIDED" then l_ = l_ "good JSON refused"; call report "SE01", l_ == "", l_
/* SE02: values, items, names, what comes back */
l_ = ""; w = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom"); call must w~putRule("g", "", '{"id":"a","rule":"if café = \"Zo' || "C3AB"x || '\" or tags has \"Zoe' || "CC88"x || '\" then ok -> \"o' || "CC88"x || '\""}', "")
call must w~putEndpoint('{"endpoint":"e","parameters":[{"name":"cafe' || acute || '","type":"STRING"},{"name":"tags","type":"STRING","list":true}],"groups":["g"],"otherwise":{"ok":"none"},"returns":[{"name":"ok","type":"STRING"}]}', ""); call must w~release("e", "", "")
do x over .array~of('{"café":"Zoë","tags":[]}', '{"cafe' || acute || '":"Zoe' || "CC88"x || '","tags":[]}', '{"café":"Zo\u0065\u0308"~,"tags":[]}'~changeStr('Zo\u0065', "Zoe")~changeStr('e\u0308"~', 'e\u0308"'), '{"café":"x","tags":["Zoe' || "CC88"x || '"]}', '{"caf\u00e9":"x","tags":["Zo\u00eb"]}'); z = w~call("e", x, "", "dev"); if z["result"] == .nil then l_ = l_ x j(z); else if z["result"]["ok"] \== "C3B6"x then l_ = l_ x j(z)~left(300); end
if w~call("e", '{"café":"zoë","tags":["ZOË"]}', "", "dev")["result"]["ok"] \== "none" then l_ = l_ "case was changed"; call report "SE02 in rules", l_ == "", l_
/* SE03 */
l_ = ""; L~text = '{"answer":false,"why":"w"}'; z = k~call("ask", '{"text":"x"}', "", "dev"); n = z["notice"]; if n~pos("with the help of an AI model") = 0 | n~pos('The model m-1 of acme answered the question "Is this a fraud?" with: no') = 0 | n~pos("with fixed rules. No person") > 0 then l_ = l_ n; y = k~checkReceipt(j(z["receipt"])); if y["notice"] \== n | \isT(y["same"]) then l_ = l_ "again"
L~text = "no JSON"; n = k~call("ask", '{"text":"x"}', "", "dev")["notice"]; if n~pos("AI model") > 0 | n~pos("was assumed") = 0 then l_ = l_ "assumed" n
call must k~putEndpoint(D~changeStr("@", "PERSON"), ""); call must k~release("ask", "", ""); L~text = '{"answer":false}'; n = k~call("ask", '{"text":"x"}', "", "dev")["notice"]; if n~pos("with the help of an AI model. A person decides.") = 0 then l_ = l_ "person" n
call report "SE03", l_ == "", l_
/* SE05 */
P = '"parameters":[{"name":"place","type":"STRING"},{"name":"age","type":"NUMBER","min":0,"max":9,"whole":true}],"groups":["g"],"regions":{"parameter":"place","areas":{"UK":["England","Wales","Scotland"],"GB":["England","Wales"]}},'
l_ = ""; z = desk(P || R0, .array~of('{"id":"w","title":"Wales","from":"2026-02-01","regions":["Wales"],"rule":"ok -> no"}', '{"id":"u","title":"All of the UK","from":"2027-06-01","regions":["UK"],"rule":"ok -> yes"}')); f = over_(z[2]); if f~items \= 1 then l_ = l_ j(z[2]["findings"]); else if f[1]["message"]~pos('"All of the UK" is newer (from 2027-06-01) and for a wider area, so it overrules "Wales" for Wales') = 0 | f[1]["message"]~pos("exceptRegions") = 0 | f[1]["asOf"]~string << "2027-06-01" then l_ = l_ j(f)
if \isT(z[2]["released"]) then l_ = l_ "it stopped the release"; if j(z[1]~holes("e")["notes"])~pos("so it overrules") = 0 then l_ = l_ "not in the notes of the holes" j(z[1]~holes("e")["notes"])
v = z[1]~coverage("e", "dev"); if j(v["rules"])~pos("so it overrules") = 0 | j(v["periods"])~pos('"state":"CONFLICT"') > 0 then l_ = l_ "coverage"
do x over .array~of('"exceptRegions":["Wales"],"rule":"ok -> yes"', '"rule":"ok -> no"', '"mandatory":true,"rule":"ok -> yes"'); z = desk(P || R0, .array~of('{"id":"w","from":"2026-02-01","regions":["Wales"],"rule":"ok -> no"}', '{"id":"u","from":"2026-06-01","regions":["UK"],' || x || '}')); if over_(z[2])~items > 0 then l_ = l_ "false alarm" x; end
z = desk(P || R0~changeStr("]}]", '],"combine":"PRIORITY"}]'), .array~of('{"id":"w","from":"2026-02-01","regions":["Wales"],"priority":1,"rule":"ok -> no"}', '{"id":"u","from":"2026-06-01","regions":["UK"],"priority":2,"rule":"ok -> yes"}')); if over_(z[2])~items > 0 then l_ = l_ "priority"
call report "SE05", l_ == "", l_~left(1500)
/* random sets against every request */
x = random(1, 9, seed); wrong = 0; warned = 0; pairs = 0; days = .array~of("20261224", "20270101", "20270301", "20270401", "20270601"); from_ = .array~of("", "2026-01-01", "2026-06-01", "2027-01-01", "2027-03-01", "2027-06-01"); areas = .array~of("Wales", "England", "Scotland", "GB", "UK", ""); in_ = .array~of("Wales", "England", "Scotland", "England Wales", "England Wales Scotland", "England Wales Scotland")
do s = 1 to sets
  n = random(2, 6); a = .array~new; rs = .array~new
  do i = 1 to n; q = random(1, 6); fr = from_[random(1, 6)]; un = ""; if random(1, 4) = 1 then un = word("2026-12-01 2027-03-31", random(1, 2)); ex = ""; if q > 3 & random(1, 4) = 1 then ex = "Wales"; lo = random(0, 6); hi = lo + random(0, 5); v = word("no yes", random(1, 2)); if fr \== "" & un \== "" & fr >> un then un = ""
    t = '{"id":"r'i'","rule":"if age >= 'lo' and age <= 'hi' then ok -> 'v'"'; if fr \== "" then t = t || ',"from":"'fr'"'; if un \== "" then t = t || ',"until":"'un'"'; if areas[q] \== "" then t = t || ',"regions":["'areas[q]'"]'; if ex \== "" then t = t || ',"exceptRegions":["Wales"]'
    a~append(t || "}"); pl = in_[q]; if ex \== "" then pl = pl~changeStr("Wales", "")~space; rs~append(.array~of(fr~changeStr("-", ""), un~changeStr("-", ""), pl, lo, hi, v)); end
  z = desk(P || R0, a); if z[2]["findings"] == .nil then do; wrong = wrong + 1; say "SET" j(z[2])~left(300); iterate; end; got = .set~new; do f over over_(z[2]); got~put(f["overrules"] f["rule"]~makeArray(".")[1]); end
  want = .set~new
  do i = 1 to n; do m = 1 to n; o1 = rs[i]; o2 = rs[m]; if i = m | o2[1] == "" | \(o2[1] >> o1[1]) then iterate; if o1[3]~words >= o2[3]~words then iterate; sub = .true; do q = 1 to o1[3]~words; if wordpos(o1[3]~word(q), o2[3]) = 0 then sub = .false; end; if \sub | o1[6] == o2[6] then iterate
    do d over days; do g = 0 to 9; if applies(o1, d, g) & applies(o2, d, g) then want~put("r"i "r"m); end; end; end; end
  pairs = pairs + want~items; if want~items > 0 then warned = warned + 1
  do y over want; if \got~hasIndex(y) then do; wrong = wrong + 1; if wrong < 5 then say "MISSED" y a~makeString("L", " "); end; end; do y over got; if \want~hasIndex(y) then do; wrong = wrong + 1; if wrong < 5 then say "INVENTED" y a~makeString("L", " "); end; end
end
call report "SE05 random", wrong = 0 & warned > sets % 5, wrong warned; say "SEAMS" sets "rule sets," pairs "pairs that overrule," wrong "differences"
exit fail
applies: procedure
  use arg r, d, g; return (r[1] == "" | \(d << r[1])) & (r[2] == "" | \(d >> r[2])) & g >= r[4] & g <= r[5]
over_: procedure
  use arg z; a = .array~new; do f over z["findings"]; if f["code"] == "OVERRULES_PLACE" then a~append(f); end; return a
desk: procedure expose T0
  use arg d, rules; k = .RulesDesk~new(.RulesMemoryStore~new, T0, "t"); do r over rules; call must k~putRule("g", "", r, ""); end; call must k~putEndpoint('{"endpoint":"e",' || d || '}', ""); return .array~of(k, k~release("e", "", ""))
isT: procedure
  use arg v; if v == .nil then return .false; return .RulesSay~json(v) == "true"
j: procedure
  use arg v; return .RulesSay~json(v)
must: procedure
  use arg r; if r~hasIndex("error") then say "SETUP" .RulesSay~json(r); else if r["findings"] \== .nil then do f over r["findings"]; if f["severity"] == "ERROR" & f["code"] \== "CONFLICT" & f["code"] \== "GROUP" then say "SETUP" .RulesSay~json(f); end; return
report: procedure expose fail
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
/* an LLM and a target that say what they are told to say */
::class Said
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-24"
::attribute text
::method answer; expose text; use strict arg p; d = .directory~new; d["by"] = "m-1 of acme"; d["text"] = text; return d
::method carry; expose text; use strict arg p; d = .directory~new; d["status"] = 200; d["body"] = text; return d
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

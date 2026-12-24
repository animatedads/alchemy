/* unit_kept.rex -- KC01 to KC12 of tests/expected.txt.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"; parse arg sets seed .; if sets == "" then sets = 60; if seed == "" then seed = 2412
k = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom"); call must k~putRule("g", "", '{"id":"young","title":"Adults only","rule":"if age < 18 then permitted -> no"}', ""); call must k~putRule("g", "", '{"id":"old","rule":"if age >= 18 then permitted -> yes"}', "")
D = '{"endpoint":"check","parameters":[{"name":"age","type":"NUMBER","min":0,"max":120,"required":true},{"name":"place","type":"STRING","values":["UK","FR"]}],"groups":["g"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no"]},{"name":"fee","type":"NUMBER","min":0}],"otherwise":{"fee":7.5},"data":{"about":"PEOPLE","effect":"MINOR","law":["UK"],"basis":"CONTRACT","contact":"a@example.org","purpose":"x"}}'
call must k~putEndpoint(D, "")
a = k~putCase("check", "17 in the UK", '{"age":17,"place":"UK"}', '{"permitted":"no"}', "", "", "Licence, page 2"); b = k~putCase("check", "adult", '{"age":18}', '{"permitted":"yes","fee":7.50}')
c = k~putCase("check", "wish", '{"age":17}', '{"permitted":"yes"}'); call report "KC01", isT(a["holds"]) & a["action"] == "kept" & isT(b["holds"]) & \isT(c["holds"]) & c["says"]~pos('should be "yes" and is "no", because of young (Adults only)') > 0 & c["count"]~string == 3, j(a) j(b) j(c)
call report "KC12", a["note"]~pos("invented") > 0, j(a)
l = ""; do t over .array~of('{"age":17,"plaice":"UK"}|{"permitted":"no"}|plaice', '{"age":170}|{"permitted":"no"}|above', '{"place":"UK"}|{"permitted":"no"}|required', '{"age":1}|{"allowed":"no"}|gives no result', '{"age":1}|{"permitted":"maybe"}|permitted', '{"age":1}|{}|says what must come', '{"age":1}|[1]|JSON object', '{"age":1}|{"permitted":null}|no value')
  parse var t p '|' r '|' w; z = k~putCase("check", "x", p, r); if z["error"] \== "INVALID_ARGUMENT" | z["detail"]~pos(w) = 0 then l = l t j(z); end
z = k~putCase("check", " ", '{"age":1}', '{"permitted":"no"}'); if \z~hasIndex("error") then l = l "no name"; z = k~putCase("none", "x", "{}", "{}"); if z["error"] \== "NOT_FOUND" then l = l "no endpoint"; z = k~putCase("check", "x", '{"age":1}', '{"permitted":"no"}', "tomorrow"); if \z~hasIndex("error") then l = l "date"; z = k~putCase("check", "x", '{"age":1}', '{"permitted":"no"}', "", '{"fraud":true}'); if z["detail"]~pos("not a question") = 0 then l = l j(z)
call report "KC02", l == "" & k~casesOf("check")["count"]~string == 3, l
/* KC03, KC04 */
r = k~release("check", "", ""); p = k~promote("check", "live", .true, "", .true); call report "KC03", isT(r["released"]) & r["casesBroken"]~items = 1 & r["casesBroken"][1]["case"] == "wish" & r["casesBroken"][1]["expected"]["permitted"] == "yes" & r["casesBroken"][1]["got"]["permitted"] == "no" & r["casesBroken"][1]["because"][1] == "young", j(r)~left(900)
z = k~takeCase("check", "wish", "a mistake of mine"); q = k~promote("check", "live", .false, ""); q2 = k~promote("check", "prod", .false, "")
call must k~putRule("g", "", '{"id":"young","rule":"if age < 16 then permitted -> no"}', ""); call must k~putRule("g", "", '{"id":"old","rule":"if age >= 16 then permitted -> yes"}', ""); r = k~release("check", "", ""); s = k~promote("check", "live", .true, "", .true)
call report "KC04", p["error"] == "CONFLICT" & p["detail"]~pos("1 of 3 kept cases is broken") > 0 & \q~hasIndex("error") & \q2~hasIndex("error") & s["error"] == "CONFLICT" & s["detail"]~pos("17 in the UK") > 0, j(p) j(q) j(q2) j(s)
/* the user changes the case, because the law changed */
z = k~putCase("check", "17 in the UK", '{"age":17,"place":"UK"}', '{"permitted":"yes"}', "", "", "The law changed"); s = k~promote("check", "live", .false, ""); h = k~casesOf("check", "", .true); pr = k~casesOf("check", "prod")
w1 = ""; do y over h["history"]; w1 = w1 y["action"]; end
call report "KC10", z["action"] == "changed" & \s~hasIndex("error") & w1 == " kept kept kept removed changed" & h["history"][5]["was"]["result"]["permitted"] == "no" & h["history"][5]["by"] == "tom" & h["history"][4]["reason"] == "a mistake of mine" & h["broken"]~string == 0 & pr["broken"]~string == 1 & pr["cases"]~items = 2, j(z) j(s) w1 j(pr)
z = k~rollback("check", "live", "1", ""); call report "KC05", \z~hasIndex("error"), j(z)
/* KC07: nothing was counted */
call report "KC07", k~book~load("U|check|prod|1") == .nil & k~book~load("U|check|live|1") == .nil & k~book~load("U|check|dev|1") == .nil & k~work["decisions"] = 0, ""
/* KC06 */
call must k~putRule("q", "", '{"id":"a","rule":"if fraud then go -> stop"}', ""); call must k~putRule("q", "", '{"id":"b","rule":"if not fraud then go -> on"}', "")
call must k~putEndpoint('{"endpoint":"ask","parameters":[{"name":"text","type":"STRING"}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Fraud?","sends":["text"],"ifNoAnswer":true,"from":{"kind":"LLM"}}],"groups":["q"],"returns":[{"name":"go","type":"STRING","values":["stop","on"]}]}', "")
n = .Never~new; k~answerer = n; a = k~putCase("ask", "said", '{"text":"x"}', '{"go":"on"}', "", '{"fraud":false}'); b = k~putCase("ask", "not said", '{"text":"x"}', '{"go":"stop"}'); z = k~release("ask", "", ""); k~answerer = .nil
call report "KC06", isT(a["holds"]) & \isT(b["holds"]) & b["says"]~pos("needs fraud: put the answer in answers") > 0 & n~asked = 0 & z["casesBroken"]~items = 1, j(a) j(b) n~asked
/* KC08 */
call must k~putRule("d", "", '{"id":"a","rule":"rate -> 10"}', ""); call must k~putRule("d", "", '{"id":"a","from":"2027-04-01","rule":"rate -> 12"}', ""); call must k~putEndpoint('{"endpoint":"rate","groups":["d"],"returns":[{"name":"rate","type":"NUMBER"}]}', "")
a = k~putCase("rate", "in April", "{}", '{"rate":12}', "2027-04-01"); b = k~putCase("rate", "now", "{}", '{"rate":10}'); call must k~release("rate", "", ""); m = .RulesDesk~new(k~book~storeOf, "2027-05-01T12:00:00Z", "tom"); c = m~casesOf("rate", "dev"); call report "KC08", isT(a["holds"]) & isT(b["holds"]) & c["broken"]~string == 1 & c["cases"][2]["case"] == "now" & \isT(c["cases"][2]["holds"]), j(a) j(b) j(c)
/* KC09 */
ps = ''; do i = 0 to 9; if i < 6 then p = '{"name":"n'i'","type":"NUMBER","min":0,"max":1000}'; else if i < 8 then p = '{"name":"n'i'","type":"STRING","values":["A","B","C"]}'; else p = '{"name":"n'i'","type":"BOOLEAN"}'; ps = ps || ',' || p; end
do i = 1 to 60; a1 = 'n' || (i // 6); if i // 2 = 1 then c8 = a1 '>' (500 + i * 7) 'and n' || (8 + i // 4 % 2) '= true then permitted -> no'; else c8 = a1 '<' (i * 4) 'and n' || (6 + i // 4 % 2) '= "A" then permitted -> refer'; call must k~putRule("big", "", '{"id":"r'i'","rule":"if' c8~changeStr('"', '\"')'"}', ""); end
call must k~putEndpoint('{"endpoint":"big","parameters":['ps~substr(2)'],"groups":["big"],"otherwise":{"permitted":"yes"}}', ""); z = .nil
do i = 1 to 50; z = k~putCase("big", "case" i, '{"n0":'i',"n1":'random(0,1000,seed+i)',"n2":500,"n3":600,"n4":7,"n5":8,"n6":"B","n7":"C","n8":true,"n9":false}', '{"permitted":"yes"}'); if z~hasIndex("error") then leave; end
over = k~putCase("big", "one more", '{"n0":1}', '{"permitted":"yes"}'); again = k~putCase("big", "case 1", '{"n0":1,"n1":1,"n2":500,"n3":600,"n4":7,"n5":8,"n6":"B","n7":"C","n8":true,"n9":false}', '{"permitted":"yes"}'); k~effort = 7000; w = k~casesOf("big"); t = time("R"); r = k~release("big", "", ""); t1 = time("R"); p = k~promote("big", "live", .true, ""); t2 = time("E")
call report "KC09", over["error"] == "CONFLICT" & \again~hasIndex("error") & r["cases"]~string == 50 & r["casesBroken"]~items = 10 & r["casesBrokenCount"]~string == 50 & p["detail"]~pos("50 of 50 kept cases are broken") > 0, j(over) j(again); say "TIME 50 cases over 60 rules: release" t1 "promotion" t2 "broken" r["casesBrokenCount"]~string
/* KC11 */
wrong = 0; seen = 0; hit = 0; x = random(1, 9, seed)
do s = 1 to sets
  k = .RulesDesk~new(.RulesMemoryStore~new, T0, "t"); how = word("ANY LATEST SEVEREST PRIORITY UNIQUE COLLECT", random(1, 6)); n = random(2, 9); do i = 1 to n; call must k~putRule("g", "", rule("r"i, how), ""); end
  e = '{"endpoint":"e","parameters":[{"name":"n1","type":"NUMBER","min":0,"max":100,"whole":true},{"name":"n2","type":"NUMBER","min":0,"max":100},{"name":"c","type":"STRING","values":["A","B","C"]},{"name":"b1","type":"BOOLEAN"}],"groups":["g"],"returns":[{"name":"ok","type":"STRING","values":["yes","refer","no"],"combine":"'how'"}]' || word(',"otherwise":{"ok":"no"} .', random(1, 2) + (how == "COLLECT") * 0)~strip("T", ".") || '}'
  z = k~putEndpoint(e, ""); if z["findings"]~items > 0 then iterate; call must k~release("e", "", ""); m = 0
  do 6; p = ask(); r = k~call("e", p, "", "dev"); if \r["result"]~hasIndex("ok") then iterate; m = m + 1; z = k~putCase("e", "c"m, p, '{"ok":' || .RulesSay~json(r["result"]["ok"]) || '}'); if z~hasIndex("error") then do; say "PUT" j(z) p how; wrong = wrong + 1; iterate; end; if \isT(z["holds"]) then do; wrong = wrong + 1; say "NOW" j(z); end; end
  do 3; call must k~putRule("g", "", rule("r"random(1, n), how), ""); end; z = k~release("e", "", ""); if \isT(z["released"]) then iterate
  d = k~casesOf("e", "dev"); do y over d["cases"]; q = k~call("e", .RulesSay~json(y["parameters"]), "", "dev"); same = .false; if q["result"]~hasIndex("ok") then same = .RulesSay~json(q["result"]["ok"]) == .RulesSay~json(y["expected"]["ok"]); seen = seen + 1; if \isT(y["holds"]) then hit = hit + 1; if same \= isT(y["holds"]) then do; wrong = wrong + 1; say "DIFFERS" j(y) j(q)~left(400); end; end
end
call report "KC11", wrong = 0 & seen > sets & hit > 0, wrong; say "KEPT" sets "rule sets," seen "cases after changes," hit "broken," wrong "different from a call"
exit fail
ask: procedure
  p = '"n1":' || random(0, 100) || ',"n2":' || random(0, 100); if random(1, 5) > 1 then p = p || ',"c":"' || word("A B C", random(1, 3)) || '"'; if random(1, 5) > 1 then p = p || ',"b1":' || word("true false", random(1, 2)); return "{" || p || "}"
rule: procedure
  use arg id, how; t = .array~new; do random(1, 2); t~append(word("n1 n2", random(1, 2)) word("< <= > >=", random(1, 4)) random(0, 100)); end; if random(1, 3) = 1 then t~append("c =" '\"' || word("A B C", random(1, 3)) || '\"'); if random(1, 4) = 1 then t~append("b1 =" word("true false", random(1, 2)))
  f = ""; if how == "LATEST" then f = ',"from":"' || word("2026-01-01 2026-06-01 2027-01-01", random(1, 3)) || '"'; return '{"id":"' || id || '"' || f || ',"rule":"if' t~makeString("L", " and ") 'then ok ->' word("yes refer no", random(1, 3)) || '"}'
isT: procedure
  use arg v; if v == .nil then return .false; return .RulesSay~json(v) == "true"
j: procedure
  use arg v; return .RulesSay~json(v)
must: procedure
  use arg r; if r~hasIndex("error") then say "SETUP" .RulesSay~json(r); return
report:
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::class Never
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-24"
::attribute asked get
::method init; expose asked; asked = 0
::method answer; expose asked; asked = asked + 1; return .nil
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

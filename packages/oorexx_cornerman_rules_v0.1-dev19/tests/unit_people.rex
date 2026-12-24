/* unit_people.rex -- DA01 to DA09 and RC01 to RC07 of tests/expected.txt.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
fail = 0; T0 = "2026-12-23T12:00:00Z"
P = '"parameters":[{"name":"income","type":"NUMBER","min":0,"title":"Your income"},{"name":"ill","type":"BOOLEAN","title":"Long illness"},{"name":"shoe","type":"NUMBER"}]'
F = '"fields":{"income":"PERSONAL","ill":"SPECIAL","shoe":"PERSONAL"}'
FULL = '"about":"PEOPLE","effect":"SIGNIFICANT","decides":"MACHINE","law":["UK"],"basis":"CONTRACT","condition":"EXPLICIT_CONSENT","purpose":"To decide on your loan","contact":"rights@bank.example.org","keepDays":400,"children":false,' || F
/* DA01 to DA04 */
call report "DA01", code(FULL~changeStr('"condition":"EXPLICIT_CONSENT",', "")) == "SPECIAL_DATA" & code(FULL) == "" & code(FULL~changeStr('EXPLICIT_CONSENT', "PUBLIC_INTEREST")) == "" & code(FULL~changeStr('EXPLICIT_CONSENT', "PUBLIC_INTEREST")~changeStr('CONTRACT', 'LEGITIMATE_INTERESTS')) == "SPECIAL_DATA" & code(FULL~changeStr('"condition":"EXPLICIT_CONSENT",', "")~changeStr('"ill":"SPECIAL"', '"ill":"PERSONAL"')) == ""
call report "DA02", code(FULL~changeStr("CONTRACT", "RECOGNISED_INTERESTS")) == "BASIS_NOT_ALLOWED" & code(FULL~changeStr("CONTRACT", "LEGITIMATE_INTERESTS")) == ""
call report "DA03", code(FULL~changeStr('["UK"]', '["UK","EU"]')~changeStr("CONTRACT", "LEGITIMATE_INTERESTS")) == "BASIS_NOT_ALLOWED" & code(FULL~changeStr('["UK"]', '["EU"]')) == "" & code(FULL~changeStr('["UK"]', '["EU"]')~changeStr("CONTRACT", "EXPLICIT_CONSENT")) == ""
call report "DA04", code(FULL~changeStr('"contact":"rights@bank.example.org",', "")) == "NO_CONTACT" & code(FULL~changeStr('"contact":"rights@bank.example.org",', "")~changeStr("SIGNIFICANT", "MINOR")) == ""
/* DA05: the gateway */
G = ',"gateway":{"read":{"income":"query.i"},"do":{"yes":{"action":"ANSWER"},"refer":{"action":"ANSWER"},"no":{"action":"REFUSE"}}}'
PD = FULL~changeStr('"MACHINE"', '"PERSON"'); call report "DA05 gateway", code(PD, G) == "NO_PERSON" & code(PD, G~changeStr("REFUSE", "ANSWER")) == "" & code(FULL, G) == ""
/* DA07, DA08, DA09 */
k = make(FULL, "", '"questions":[{"name":"fraud","ask":"Is it fraud?","sends":["ill"],"from":{"kind":"LLM"},"ifNoAnswer":false}],'); f = duties(k)
call report "DA07", wordpos("NOT_USED", f) > 0 & wordpos("SENSITIVE_DATA_LEAVES", f) > 0 & msg(k, "NOT_USED")~word(1) == "shoe" & msg(k, "SENSITIVE_DATA_LEAVES")~pos("LLM") > 0, f
k = make('"about":"PEOPLE"'); r = k~promote("loan", "live", .true, ""); k2 = make(""); r2 = k2~promote("loan", "live", .true, ""); a2 = k2~call("loan", '{"income":5}', "", "dev")
call report "DA08", r["asks"]~items = 10 & r2["asks"]~items = 1, j(r["asks"])
call report "DA09", \r2~hasIndex("error") & a2["receipt"] == .nil & a2["notice"] == .nil, j(r2)

/* RC01, RC02 */
Q = '"questions":[{"name":"fraud","ask":"Is it fraud?","from":{"kind":"PERSON"},"callerMayAnswer":true},{"name":"safe","ask":"Is the house safe?","from":{"kind":"API"},"ifNoAnswer":true}],'
k = make(FULL || ',"withhold":["trick"]', "", Q); a = k~call("loan", '{"income":900,"shoe":44}', '{"fraud":{"value":false,"why":"looked","by":"Ann"}}', "dev"); n = a["notice"]; n2 = k~call("loan", '{"income":2000,"ill":false}', '{"fraud":false}', "dev")["notice"]
call report "RC01", a["result"]["permitted"] == "no" & n~pos("Your income: 900") > 0 & n~pos("Income too low (Policy 3)") > 0 & n~pos("No person looked at your case") > 0 & n~pos("rights@bank.example.org") > 0 & n~pos("a person looks at the decision") > 0 & n~pos("challenge") > 0 & n~pos("shoe") = 0 & n~pos("within one month") > 0 & n~pos("Ann") = 0 & n~pos("assumed") = 0 & n2~pos("was assumed") > 0 & n2~pos("Is the house safe? yes") > 0, n n2
s = k~book~storeOf; all = ""; hex_ = .RulesSay~read(s~get("Y|seal"))["key"]~string; do e over s~entries; all = all e["value"]~changeStr(hex_, ""); end;      /* the seal key is chance, and chance can hold 900 */ call report "RC02", all~pos("900") = 0 & all~pos(a["receipt"]["nonce"]) = 0 & all~pos("Ann") = 0 & s~get("Y|seal") \== .nil
/* RC03 */
t = j(a["receipt"]); c = k~checkReceipt(t); bad = 0
do w over .array~of('"income":900|"income":901', '"permitted":"no"|"permitted":"yes"', '"release":"1"|"release":"2"', '2026-12-23"|2026-12-22"', '"value":false|"value":true'); parse var w x "|" y; if t~pos(x) = 0 then say "not there" x; z = k~checkReceipt(t~changeStr(x, y)); if z["error"] \== "INVALID_ARGUMENT" then do; bad = bad + 1; say x j(z)~left(200); end; end
other = make(FULL); z = other~checkReceipt(t); e = k~putRule("g", "", '{"id":"low","title":"Income too low","rule":"if income < 10 then permitted -> no"}', ""); e = k~release("loan", "", ""); c2 = k~checkReceipt(t)
call report "RC03", isT(c["same"]) & c["decisions"][1]["because"]~items = 1 & bad = 0 & z["error"] == "INVALID_ARGUMENT" & isT(c2["same"]) & c["notice"] == n, j(c) j(z)
/* RC04 */
a4 = k~call("loan", '{"income":13}', '{"fraud":false}', "dev"); call report "RC04", a4["because"][1]["rule"] == "trick" & a4["notice"]~pos("secret") = 0 & a4["notice"]~pos("not described here") > 0 & n~pos("not described here") = 0, a4["notice"]
/* RC05, RC06, RC07 */
v = k~openReview(t); v1 = k~openReview(t); v2 = k~openReview(j(a4["receipt"]), "2026-11-30"); w = k~delayReview("1", "2", "waiting for papers"); w1 = k~delayReview("1", "1", "x"); w2 = k~delayReview("2", "3", "x"); m = .RulesRights~month("20270131") .RulesRights~month("20280131") .RulesRights~month("20261130", 3)
call report "RC05", v["due"] == "2027-01-23" & v1["error"] == "CONFLICT" & v2["due"] == "2026-12-30" & w["due"] == "2027-03-23" & w1["error"] == "CONFLICT" & w2["error"] == "INVALID_ARGUMENT" & m == "20270228 20280229 20270228", j(v) j(v2) j(w) m
k~agent = "claude"; x1 = k~closeReview("1", "UPHELD", "I looked at everything"); k~agent = ""; x2 = k~closeReview("1", "MAYBE", "I looked at everything"); x3 = k~closeReview("1", "UPHELD", "ok"); x4 = k~closeReview("1", "CHANGED", "New payslips were sent, income is enough"); x5 = k~closeReview("1", "UPHELD", "again and again")
call report "RC06", x1["error"] == "INVALID_ARGUMENT" & x2["error"] == "INVALID_ARGUMENT" & x3["error"] == "INVALID_ARGUMENT" & x4["state"] == "CHANGED" & x5["error"] == "CONFLICT", j(x1) j(x4)
late = .RulesDesk~new(k~book~storeOf, "2027-01-02T12:00:00Z", "tom"); l = late~reviews(.true); l2 = late~reviews
call report "RC07", l["reviews"]~items = 1 & isT(l["reviews"][1]["late"]) & l["late"]~string == 1 & l2["totals"][1]["changed"]~string == 1 & l2["totals"][1]["open"]~string == 1, j(l) j(l2["totals"])
/* the gateway hands the receipt over; a try makes none */
kg = make(FULL, G); c = .directory~new; c["verb"] = "GET"; c["path"] = "/api/gateway/loan"; c["query"] = "i=900"; c["body"] = ""; c["headers"] = .array~of(.array~of("Decision-Stage", "dev")); g = kg~gateway(c); h = ""; do y over g["headers"]; if y[1] == "decision-receipt" then h = y[2]; end; b4 = kg~gateway(c, .true)
call report "RC01 gateway", g["status"] = 403 & isT(kg~checkReceipt(h~decodeBase64)["same"]) & j(b4)~pos("decision-receipt") = 0, g["status"] j(b4)
exit fail

make: procedure expose P T0
  use arg data, gate = "", questions = ""
  k = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom")
  do r over .array~of('{"id":"low","title":"Income too low","source":"Policy 3","rule":"if income < 1000 then permitted -> no"}', '{"id":"ok","rule":"if income >= 1000 then permitted -> yes"}', '{"id":"sick","rule":"if ill then permitted -> refer"}', '{"id":"trick","from":"2026-12-01","title":"secret check","rule":"if income = 13 then permitted -> no"}'); e = k~putRule("g", "", r, ""); end
  if questions \== "" then do; e = k~putRule("g", "", '{"id":"fr","rule":"if fraud then permitted -> no"}', ""); if questions~pos('"safe"') > 0 then e = k~putRule("g", "", '{"id":"sf","rule":"if not safe then permitted -> refer"}', ""); end
  d = ""; if data \== "" then d = ',"data":{' || data || '}'
  if questions~pos('"PERSON"') > 0 then e = k~takeRule("g", "", "low", ""); if questions~pos('"PERSON"') > 0 then e = k~putRule("g", "", '{"id":"low","title":"Income too low","source":"Policy 3","rule":"if income < 1000 and income != 13 then permitted -> no"}', "")
  e = k~putEndpoint('{"endpoint":"loan",' || questions || P || ',"groups":["g"]' || gate || d || '}', ""); if e~hasIndex("error") then say .RulesSay~json(e); e = k~release("loan", "", ""); if e~hasIndex("error") then say .RulesSay~json(e)
  return k
code: procedure expose P T0
  use arg data, gate = ""
  k = make(data, gate); r = k~promote("loan", "live", .true, ""); if \r~hasIndex("error") then return ""; if r["findings"] == .nil then return r["detail"]; return r["findings"][1]["code"]
duties: procedure
  use arg k; r = k~coverage("loan", "dev"); t = ""; do f over k~dataOf("loan", "dev")["findings"]; t = t f["code"]; end; return t
msg: procedure
  use arg k, c; do f over k~dataOf("loan", "dev")["findings"]; if f["code"] == c then return f["message"]; end; return ""
isT: procedure
  use arg v; if v == .nil then return .false; return v~value
j: procedure
  use arg v; return .RulesSay~json(v)
report:
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

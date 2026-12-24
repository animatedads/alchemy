/* unit_chain.rex -- CH01 to CH10, DA05 and DA06 of tests/expected.txt. The carrier
 *  is a stand-in that keeps what it was given.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
fail = 0; T0 = "2026-12-23T12:00:00Z"; s = .RulesMemoryStore~new; k = .RulesDesk~new(s, T0, "tom"); f = .Line~new; k~carrier = f
do r over .array~of('age|{"id":"a","title":"Adults only","source":"Terms 2","rule":"if years < 18 then ok -> no"}', 'age|{"id":"b","rule":"if years >= 18 then ok -> yes"}', 'open|{"id":"c","title":"Score too low","rule":"if score < 300 then may -> no"}', 'open|{"id":"d","rule":"if score >= 300 then may -> yes"}'); parse var r g "|" r; e = k~putRule(g, "", r, ""); end
e = k~putEndpoint('{"endpoint":"checkAge","parameters":[{"name":"years","type":"NUMBER","min":0,"max":130,"required":true}],"groups":["age"],"returns":[{"name":"ok","type":"STRING","values":["yes","no"]}]}', ""); e = k~release("checkAge", "", "")
e = k~putEndpoint('{"endpoint":"mayOpen","parameters":[{"name":"score","type":"NUMBER","min":0,"max":999}],"groups":["open"],"returns":[{"name":"may","type":"STRING","values":["yes","no"]}]}', ""); e = k~release("mayOpen", "", "")
S1 = '{"id":"age","ask":"checkAge","with":{"years":"input.age"},"go":["yes"]}'; S2 = '{"id":"credit","get":"bureau","with":{"who":"input.customer"},"take":{"score":{"from":"data.score","type":"NUMBER","min":0,"max":999}}}'
S3 = '{"id":"decide","ask":"mayOpen","with":{"score":"credit.score"},"go":["yes"]}'; S4 = '{"id":"open","do":"accounts","with":{"customer":"input.customer","kind":{"is":"current"}},"take":{"number":{"type":"STRING"}}}'; S5 = '{"id":"tell","do":"mail","with":{"account":"open.number"}}'
SP = '{"id":"look","person":"Is this the person in the picture?","with":{"customer":"input.customer"},"go":["yes"],"days":3}'
TG = '"targets":{"bureau":{"url":{"dev":"https://dev.bureau.example.org/v1/{who}","prod":"https://bureau.example.org/v1/{who}"},"credential":"bureau-key"},"accounts":{"url":"https://core.example.org/accounts","credential":"core"},"mail":{"url":"https://mail.example.org/send"}}'
IN = '"parameters":[{"name":"customer","type":"STRING","required":true},{"name":"age","type":"NUMBER","required":true},{"name":"secret","type":"STRING"}]'; ME = '{"customer":"C 1/é","age":44,"secret":"hush"}'
OK2 = '{"data":{"score":720,"address":"x"}}'

r = k~putProcess(def(S1, S2, S3, S4, S5), ""); if r~hasIndex("error") then say j(r)
f~say(.array~of(200, OK2), .array~of(201, '{"number":"A-7"}'), .array~of(202, "")); a = k~runProcess("account", ME, "dev")
call report "CH01", a["status"] == "DONE" & a["steps"]~items = 5 & a["steps"][1]["release"] == "1" & a["steps"][2]["gave"]["score"]~string == 720 & a["done"]~makeString("L", " ") == "open tell" & f~n = 3, j(a)
/* CH02 */
f~say; a = k~runProcess("account", ME~changeStr("44", "15"), "dev"); f~say(.array~of(200, '{"data":{"score":120}}')); b = k~runProcess("account", ME, "dev")
call report "CH02", a["status"] == "STOPPED" & a["at"] == "age" & b["status"] == "STOPPED" & b["at"] == "decide" & f~n = 1 & a["done"]~items = 0, j(a) j(b)
/* CH03 */
l = ""; do t over .array~of('200|{"data":{}}', '200|{"data":{"score":"720x"}}', '200|{"data":{"score":1000}}', '200|not json', '404|{"data":{"score":720}}', '302|', '200|{"data":{"score":null}}', '200|{"data":{"score":[720]}}', '200|{"data":{"score":"720"}}'); parse var t c "|" t; f~say(.array~of(c, t)); a = k~runProcess("account", ME, "dev"); l = l a["status"]; if f~n \= 1 then l = l "CALLS" f~n; end
call report "CH03", l == copies(" COULD_NOT_CHECK", 9), l
/* CH04 */
f~say(.array~of(200, OK2), .array~of(201, '{"number":"A-7"}'), .array~of(202, "")); a = k~runProcess("account", ME, "dev"); p = f~sent
call report "CH04", p[1]["url"] == "https://dev.bureau.example.org/v1/C%201%2F%C3%A9" & p[1]["credential"] == "bureau-key" & p[2]["body"] == '{"customer":"C 1/é","kind":"current"}' & p[3]["body"] == '{"account":"A-7"}' & j(p)~pos("hush") = 0 & r["whoGetsWhat"][3]["gets"]~makeString("L", " ") == "credit.score" & p[1]["publicOnly"] & \p[1]["followRedirects"], j(p)
/* CH05, CH08 */
l = ""; m = ""
do t over .array~of(def(S1, S4, S2, S3), def(S1, S4, SP), def(S1~changeStr("checkAge", "nobody")), def(S3), def(S1~changeStr("input.age", "input.old")), def(S1~changeStr('["yes"]', '["maybe"]')), def(S1~changeStr('["yes"]', '["yes","no"]')), def(S1~changeStr(',"go":["yes"]', "")), def(S1~changeStr('"years":"input.age"', '"year":"input.age"')), def(S1~changeStr('"with":{"years":"input.age"},', "")), def(S1, S1), def(S2~changeStr("bureau", "elsewhere")), def(S2)~changeStr("https://dev.bureau.example.org/v1/{who}", "https://{who}/x"), def(S2)~changeStr("https://dev.bureau.example.org", "http://dev.bureau.example.org"), def(S2)~changeStr("v1/{who}", "v1/{age}"), def('{"id":"x"}'), def(SP~changeStr('"days":3', '"days":3,"answers":["yes"]')), def(S1~changeStr('"id"', '"extra":1,"id"')))
  r = k~putProcess(t, ""); if r["error"] == "INVALID_ARGUMENT" then l = l || "r"; else do; l = l || "-"; m = m j(r); end; end
do n over .array~of("p", "q"); o = "p"; if n == "p" then o = "q"; e = k~putRule("g"n, "", '{"id":"x'n'","rule":"if z then ok -> yes"}', ""); e = k~putEndpoint('{"endpoint":"'n'","groups":["g'n'"],"returns":[{"name":"ok","type":"STRING","values":["yes","no"]}],"questions":[{"name":"z","ask":"?","from":{"kind":"ENDPOINT","endpoint":"'o'"}}]}', ""); e = k~release(n, "", ""); end
r = k~putProcess(def('{"id":"p","ask":"p","go":["yes"]}'), "")
call report "CH05 CH08", l == copies("r", 18) & r["detail"]~pos("circle") > 0, l m j(r)
/* CH06 */
l = ""; do t over .array~of("TIMEOUT 1", "CONNECT 0", "500", "409", "none", "break"); f~say(.array~of(200, OK2), t); a = k~runProcess("account", ME, "dev"); l = l a["status"] || f~n; end
f~say(.array~of(200, OK2), .array~of(201, '{"number":"A"}'), .array~of(500, "")); a = k~runProcess("account", ME, "dev"); f~say(.array~of(200, OK2), .array~of(201, '{"number":"A"}'), .array~of(403, "")); b = k~runProcess("account", ME, "dev"); f~say(.array~of(200, OK2), .array~of(201, "{}")); c = k~runProcess("account", ME, "dev")
call report "CH06", l == " UNSURE2 NOT_DONE2 UNSURE2 NOT_DONE2 UNSURE2 UNSURE2" & a["status"] == "UNSURE" & b["status"] == "PARTLY_DONE" & b["done"]~makeString("L", " ") == "open" & c["status"] == "PARTLY_DONE", l a["status"] j(b) j(c)
f~say(.array~of(200, OK2), .array~of(201, '{"number":"A"}'), .array~of(202, "")); a = k~runProcess("account", ME, "dev", "order 7"); h1 = head(f~sent[2]); f~say(.array~of(200, OK2)); b = k~runProcess("account", ME, "dev", "order 7"); f~say(.array~of(200, OK2), .array~of(201, '{"number":"A"}'), .array~of(202, "")); c = k~runProcess("account", ME, "dev", "order 8"); h2 = head(f~sent[2]); h3 = head(f~sent[3])
call report "CH06 key", a["status"] == "DONE" & b["status"] == "ALREADY_SENT" & c["status"] == "DONE" & h1~length = 64 & h1 \== h2 & h2 \== h3, j(b) h1 h2
/* CH07 */
r = k~putProcess(def(S1, SP, S4), ""); f~say(.array~of(201, '{"number":"A"}')); a = k~runProcess("account", ME, "dev"); t = j(a["state"]); n0 = f~n
x1 = k~continueProcess(t~changeStr("C 1", "C 2"), "yes"); x2 = k~continueProcess(t, "perhaps"); k~agent = "claude"; x3 = k~continueProcess(t, "yes"); k~agent = ""; late = .RulesDesk~new(s, "2026-12-27T12:00:01Z", "ann"); x4 = late~continueProcess(t, "yes")
b = k~continueProcess(t, "yes", "looked"); c = k~continueProcess(t, "yes"); d = k~runProcess("account", ME, "dev"); d = k~continueProcess(j(d["state"]), "no")
call report "CH07", a["status"] == "WAITING" & n0 = 0 & a["person"]["sees"]~items = 1 & x1["error"] == "INVALID_ARGUMENT" & x2["error"] == "INVALID_ARGUMENT" & x3["error"] == "INVALID_ARGUMENT" & x4["error"] == "CONFLICT" & b["status"] == "DONE" & b["steps"]~items = 3 & b["steps"][2]["by"] == "tom" & c["error"] == "CONFLICT" & d["status"] == "STOPPED" & f~n = 1 & all(s)~pos("hush") = 0, j(a) j(x1) j(x2) j(x4) j(b) j(c) j(d)
/* CH09 */
r1 = k~promoteProcess("account", "live", ""); e = k~promote("checkAge", "live", .true, ""); r2 = k~promoteProcess("account", "live", ""); r3 = k~runProcess("account", ME, ""); r4 = k~processOf("account", "live"); r5 = k~processOf("", "")
call report "CH09", r1["error"] == "CONFLICT" & r2["stage"] == "live" & r3["error"] == "NOT_FOUND" & r4["definition"]~hasIndex("steps") & r5["processes"]~items = 1, j(r1) j(r2) j(r3)
/* CH10 */
r = k~putProcess(def(S1, S2, S3, S4, S5), ""); f~say(.array~of(200, OK2)); a = k~runProcess("account", ME, "dev", "", .true)
call report "CH10", a["status"] == "WOULD_DO" & f~n = 1 & a["steps"][4]["wouldSend"]["body"]["kind"] == "current" & j(a)~pos("core.example.org") = 0, j(a)
/* who gets what; DA05, DA06; the notice and the receipt of a chain */
PP = ',"data":{"about":"PEOPLE","effect":"SIGNIFICANT","decides":"PERSON","law":["UK"],"basis":"CONTRACT","purpose":"To open an account","contact":"rights@bank.example.org","keepDays":400,"children":false,"fields":{"customer":"PERSONAL","age":"PERSONAL","secret":"SPECIAL"},"condition":"EXPLICIT_CONSENT"}}'
r1 = k~putProcess(more(def(S1, S4), PP), ""); x = k~promoteProcess("account", "live", ""); r2 = k~putProcess(more(def(S1, SP, S4), PP), ""); y = codes(r2); z = k~promoteProcess("account", "live", "")
call report "DA05 DA06", codes(r1)~pos("NO_PERSON") > 0 & x["error"] == "CONFLICT" & y~pos("MACHINE_CAN_END_IT") > 0 & y~pos("NO_PERSON") = 0 & y~pos("NOT_USED") > 0 & z["stage"] == "live" & r2["whoGetsWhat"]~items = 3, j(r1["findings"]) j(x) y j(z)
a = k~runProcess("account", ME~changeStr("44", "15"), "dev"); f~say(.array~of(201, '{"number":"A"}')); b = k~runProcess("account", ME, "dev"); b = k~continueProcess(j(b["state"]), "yes"); c = k~checkReceipt(j(b["receipt"])); d = k~checkReceipt(j(a["receipt"])~changeStr("STOPPED", "DONE"))
call report "RC01 chain", a["notice"]~pos("No person looked") > 0 & a["notice"]~pos("Adults only (Terms 2)") > 0 & a["notice"]~pos("age: 15") > 0 & b["notice"]~pos("A person decides") > 0 & a["notice"]~pos("hush") = 0 & isT(c["same"]) & c["decisions"]~items = 1 & d["error"] == "INVALID_ARGUMENT", a["notice"] b["notice"] j(c)
exit fail

def: procedure expose TG IN
  a = .array~new; do i = 1 to arg(); a~append(arg(i)); end; return '{"process":"account","title":"Open an account",' || IN || ',"steps":[' || a~makeString("L", ",") || '],' || TG || '}'
more: procedure
  use arg t, u; return t~left(t~length - 1) || u
codes: procedure
  use arg r; t = ""; do f over r["findings"]; t = t f["code"]; end; return t
head: procedure
  use arg p; do y over p["headers"]; if y[1] == "idempotency-key" then return y[2]; end; return ""
all: procedure
  use arg s; t = ""; do e over s~entries; t = t e["value"]; end; return t
isT: procedure
  use arg v; if v == .nil then return .false; return v~value
j: procedure
  use arg v; return .RulesSay~json(v)
report:
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
/* gives set answers one after the other: array(status, body), "WHY sent", a status, none or break */
::class Line
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-23"
::attribute sent get
::method n
  expose sent
  return sent~items
::method init
  expose sent list
  sent = .array~new; list = .array~new
::method say
  expose sent list
  list = arg(1, "A"); sent = .array~new
::method carry
  expose sent list
  use strict arg p
  sent~append(p); d = .directory~new; if list~items < sent~items then return .nil; x = list[sent~items]
  if x~isA(.Array) then do; d["status"] = x[1]; d["body"] = x[2]; return d; end
  if x == "none" then return .nil; if x == "break" then raise syntax 88.900 array("broke")
  if x~words = 2 then do; d["failed"] = x~word(1); d["sent"] = x~word(2); return d; end
  d["status"] = x; d["body"] = ""; return d

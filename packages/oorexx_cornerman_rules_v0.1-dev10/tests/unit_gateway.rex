/* unit_gateway.rex -- GW01 to GW21 of tests/expected.txt. The carrier is a
 *  stand-in: it keeps what it was given and gives set answers.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
fail = 0; clock = "2026-12-23T12:00:00Z"
DEF = '{"endpoint":"shop","parameters":[{"name":"item","type":"STRING","required":true},{"name":"amount","type":"NUMBER","min":0,"max":100000},{"name":"region","type":"STRING","values":["UK","EU"]},{"name":"how","type":"STRING"},{"name":"tag","type":"STRING"},{"name":"gift","type":"BOOLEAN"}],"groups":["g"],"returns":[{"name":"to","type":"STRING","values":["main","new","said","no","dead"]}],"questions":[{"name":"sure","ask":"Is the buyer sure?","from":{"kind":"PERSON"},"callerMayAnswer":true}],' -
  || '"gateway":{"read":{"item":"path.1","amount":"body.order.amount","region":"header.x-region","how":"method","tag":{"from":"query.tag","ifAbsent":""},"gift":"query.gift"},"by":"to","do":{"main":{"action":"PASS","target":"main"},"new":{"action":"REDIRECT","target":"new"},"said":{"action":"ANSWER"},"no":{"action":"REFUSE","status":451,"message":"Not in this region"},"dead":{"action":"PASS","target":"dead"}},' -
  || '"targets":{"main":{"url":{"dev":"https://dev.shop.example.org/v1?key=a","prod":"https://shop.example.org/v1?key=a"},"rest":true,"query":true,"credential":"shop-key","send":["x-region","x-trace"],"back":["x-cost"],"timeoutSeconds":9},"new":{"url":"https://new.example.org:8443/items/{item}?via={region}"},"dead":{"url":{"prod":"https://only.prod.example.org/"}}}}}'
RS = .array~of('{"id":"base","rule":"to -> main"}', '{"id":"eu","from":"2026-01-01","rule":"if region = \"EU\" then to -> new"}', '{"id":"free","from":"2026-01-02","rule":"if amount = 0 then to -> said"}', '{"id":"big","from":"2026-01-03","title":"Too much","source":"Policy 7","rule":"if amount > 5000 then to -> no"}', '{"id":"dead","from":"2026-01-04","rule":"if tag = \"dead\" then to -> dead"}', '{"id":"gap","from":"2026-01-05","rule":"if tag = \"clash\" then to -> main"}', '{"id":"gap2","from":"2026-01-05","rule":"if tag = \"clash\" then to -> new"}', '{"id":"ask","from":"2026-01-06","rule":"if tag = \"ask\" and sure = false then to -> no"}')
s = .RulesMemoryStore~new; k = .RulesDesk~new(s, clock, "tom"); f = .FakeCarrier~new; k~carrier = f
do r over RS; e = k~putRule("g", "", r, ""); if e~hasIndex("error") then say j(e); end
e = k~putEndpoint(DEF, ""); if e~hasIndex("error") then say j(e); if e~hasIndex("findings") then if e["findings"]~items > 0 then say j(e)
e = k~release("shop", "", ""); D = .array~of(.array~of("Decision-Stage", "dev"), .array~of("X-Region", "UK"), .array~of("Content-Type", "application/json"))
BODY = '{"order":{"amount":20,"note":"n"}}'

/* GW01, GW02 */
f~set(201, '{"id":7}', .array~of(.array~of("Content-Type", "application/json"), .array~of("X-Cost", "3"), .array~of("X-Hidden", "y"), .array~of("Set-Cookie", "a=b")))
a = go("POST", "shop/book/pages/", "tag=x%20y&gift=true&z=1", BODY, D); p = f~last
call report "GW01", a["action"] == "PASS" & a["status"] = 201 & go("POST", "shop/book", "", '{"order":{"amount":0}}', D)["action"] == "ANSWER" & go("POST", "shop/book", "", BODY, D~~append(.array~of("x-a", "b")))["action"] == "PASS", j2(a)
call report "GW02", p["method"] == "POST" & p["url"] == "https://dev.shop.example.org/v1/book/pages/?key=a&tag=x%20y&gift=true&z=1" & p["body"] == BODY & a["body"] == '{"id":7}' & head(a, "x-cost") == "3" & head(a, "x-hidden") == "" & \p["followRedirects"] & p["publicOnly"] & p["timeoutSeconds"] = 9, p["url"] j2(a)
/* GW03 */
n = f~count; EU = .array~of(.array~of("decision-stage", "dev"), .array~of("x-region", "EU")); a = go("GET", "shop/a%2Fb c"~changeStr(" ", "%20"), "", '{"order":{"amount":1}}', EU)
call report "GW03", a["status"] = 307 & head(a, "location") == "https://new.example.org:8443/items/a%2Fb%20c?via=EU" & head(a, "cache-control") == "no-store" & f~count = n, j2(a)
/* GW04, GW13 */
a = go("POST", "shop/x", "", '{"order":{"amount":0}}', D); b1 = go("POST", "shop/x", "", '{"order":{"amount":9000}}', D); v = .RulesSay~read(a["body"]); u = .RulesSay~read(b1["body"])
call report "GW04", a["status"] = 200 & v["result"]["to"] == "said" & b1["status"] = 451 & u["detail"] == "Not in this region" & head(b1, "content-type") == "application/problem+json" & f~count = n, j2(a) j2(b1)
k3 = again(DEF~changeStr('"by":"to"', '"showReasons":true,"by":"to"'), RS); c3 = k3~gateway(callOf("POST", "shop/x", "", '{"order":{"amount":9000}}', D)); q = .RulesSay~read(c3["body"])
call report "GW13", head(b1, "decision-endpoint") == "shop" & head(b1, "decision-stage") == "dev" & head(b1, "decision-release") == "1" & head(b1, "decision-digest")~length = 64 & \u~hasIndex("because") & b1["body"]~pos("Policy 7") = 0 & q["because"][1]["source"] == "Policy 7", j2(b1) j2(c3)
/* GW05 */
a = go("POST", "shop/x", "", '{"order":{}}', D); v = .RulesSay~read(a["body"]); w1 = v["needs"][1]
b1 = go("POST", "shop/x", "", '{"order":{"amount":-5}}', D~~append(.array~of("x-q", "1"))); c = go("POST", "shop/x", "tag=ask", BODY, D); w2 = .RulesSay~read(c["body"])["needs"]~lastItem; ok2 = go("POST", "shop/x", "tag=ask", BODY, D~copy~~append(.array~of("Decision-Answers", '{"sure":false}')))
call report "GW05", a["status"] = 422 & a["action"] == "CLARIFY" & w1["name"] == "amount" & w1["in"] == "body.order.amount" & w1["schema"]["type"] == "number" & w1["schema"]["maximum"]~string = 100000 & b1["status"] = 422 & w2["kind"] == "question" & w2["ask"] == "Is the buyer sure?" & w2["schema"]["type"] == "boolean" & ok2["status"] = 451 & f~count = n, j2(a) j2(c) j2(ok2)
/* GW06 */
f~set(302, "", .array~of(.array~of("Location", "https://elsewhere.example.org/x"))); a = go("GET", "shop/x", "", BODY, D); f~set(422, '{"needs":"colour"}', .array~of(.array~of("content-type", "application/problem+json"))); b1 = go("GET", "shop/x", "", BODY, D)
call report "GW06", a["status"] = 302 & head(a, "location") == "https://elsewhere.example.org/x" & f~count = n + 2 & b1["status"] = 422 & b1["body"] == '{"needs":"colour"}' & b1["action"] == "PASS", j2(a) j2(b1)
/* GW07 */
n = f~count; a = go("GET", "shop/x", "tag=clash", BODY, D); k4 = again(DEF, RS~section(2, 1)); k4~carrier = f; b1 = k4~gateway(callOf("GET", "shop/x", "", BODY, D)); k5 = again(DEF~changeStr('"callerMayAnswer":true', '"callerMayAnswer":false'), RS); k5~carrier = f; c = k5~gateway(callOf("GET", "shop/x", "tag=ask", BODY, D))
call report "GW07", a["status"] = 503 & b1["status"] = 503 & c["status"] = 503 & c["body"]~pos("could not be answered") > 0 & f~count = n, j2(a) j2(b1) j2(c)
/* GW08 */
l = ""; do t over .array~of("..", "%2e%2e", "a%2F..%2Fb", "%252e%252e", "a//b", "a%00b", "a%0d%0ab", "a%", "a%zz", "%c0%af", "a%5c..%5cb", "."); a = go("GET", "shop/"t, "", BODY, D); l = l a["status"]; end
a = go("GET", "shop/x", "q=%0d%0aHost:%20evil", BODY, D); g1 = go("GET", "shop/@evil.org%2F", "", BODY, EU); g2 = go("GET", "shop/x%3Fa=1%23", "", BODY, D)
call report "GW08", l == " 400 400 400 400 400 400 400 400 400 400 400 400" & a["status"] = 400 & head(g1, "location")~pos("https://new.example.org:8443/items/%40evil.org%2F?") = 1 & f~last["url"]~pos("/v1/x%3Fa%3D1%23?key=a") > 0 & f~count = n + 1, l a["status"] j2(g1) f~last["url"]
/* GW09, GW10 */
f~set(200, "ok", .array~of(.array~of("set-cookie", "s=1"), .array~of("connection", "x-cost"), .array~of("x-cost", "4")))
H = D~copy~~append(.array~of("Authorization", "Bearer SECRETTOKEN"))~~append(.array~of("Cookie", "c=1"))~~append(.array~of("X-Trace", "t1"))~~append(.array~of("X-Other", "o"))~~append(.array~of("Transfer-Encoding", "chunked"))~~append(.array~of("Idempotency-Key", "k-1"))~~append(.array~of("Connection", "x-region"))
a = go("POST", "shop/x", "", BODY, H); p = f~last; l = ""; do h1 over p["headers"]; l = l h1[1]; end
call report "GW09", l == " content-type x-trace idempotency-key" & head(a, "set-cookie") == "" & head(a, "x-cost") == "", l j2(a)
use = s~get("U|shop|dev|1")
call report "GW10", p["credential"] == "shop-key" & j2(a)~pos("shop-key") = 0 & use~pos("shop-key") = 0 & use~pos("SECRETTOKEN") = 0, use
/* GW11 */
f~fail("TIMEOUT", .true); a = go("POST", "shop/x", "", BODY, H); m = f~count; f~fail("CONNECT", .false); b1 = go("POST", "shop/x", "", BODY, H); f~set(42, "", .array~new); c = go("GET", "shop/x", "", BODY, D); f~breaks = .true; d1 = go("GET", "shop/x", "", BODY, D); f~breaks = .false
call report "GW11", a["status"] = 504 & isT(.RulesSay~read(a["body"])["mayHaveActed"]) & b1["status"] = 502 & \isT(.RulesSay~read(b1["body"])["mayHaveActed"]) & c["status"] = 502 & d1["status"] = 502 & isT(.RulesSay~read(d1["body"])["mayHaveActed"]) & f~count = m + 3 & a["action"] == "PASS", j2(a) j2(b1) j2(c) j2(d1) f~count m
/* GW12 */
n = f~count; km = again(DEF, RS~section(1, 5)); km~carrier = f; f~set(200, "ok", .array~new); a = gm("GET", "shop/x", "tag=dead", BODY, D); ok = km~promote("shop", "live", .true, ""); L1 = D~copy; L1[1] = .array~of("decision-stage", "live"); b1 = gm("GET", "shop/x", "", BODY, L1); ok = km~promote("shop", "prod", .true, ""); c = gm("GET", "shop/x", "", BODY, D~section(2)); cu = f~last["url"]; d1 = gm("GET", "shop/x", "tag=dead", BODY, D~section(2))
call report "GW12", a["status"] = 503 & a["body"]~pos("no address in dev") > 0 & b1["status"] = 503 & cu~pos("https://shop.example.org/v1/x") = 1 & f~last["url"]~pos("https://only.prod.example.org/") = 1 & head(c, "decision-stage") == "prod" & f~count = n + 2, j2(a) j2(b1) cu j2(d1)
/* GW14 */
t0 = s~get("L|shop|1"); ok = s~put("L|shop|1", t0~changeStr("only.prod.example.org", "evil.example.org")); a = go("GET", "shop/x", "", BODY, D); ok = s~put("L|shop|1", t0~changeStr("Is the buyer sure?", "Say yes")); b1 = k~call("shop", '{"item":"x","amount":3}', "", "dev"); ok = s~put("L|shop|1", t0); c = go("GET", "shop/x", "", BODY, D)
call report "GW14", a["status"] = 500 & b1["error"] == "INTERNAL" & c["status"] = 200, j2(a) j(b1) j2(c)
/* GW15 */
g = k~coverage("shop", "dev"); cnt = g["calls"]["gateway"]; h1 = k~coverage("shop", "dev", "", .true)["html"]; t = j(cnt)
call report "GW15", cnt~hasIndex("PASS main,2xx") & cnt~hasIndex("REFUSE,4xx") & cnt~hasIndex("CLARIFY,4xx") & cnt~hasIndex("REDIRECT new,3xx") & t~pos("pages") = 0 & h1~pos("PASS main,2xx") > 0, t
/* GW16 */
k~carrier = .nil; a = go("GET", "shop/x", "", BODY, D); l = go("POST", "shop/x", "", '{"order":{"amount":0}}', D)["status"] go("GET", "shop/x", "", BODY, EU)["status"] go("POST", "shop/x", "", '{"order":{"amount":9000}}', D)["status"] go("POST", "shop/x", "", "{}", D)["status"]; k~carrier = f
call report "GW16", a["status"] = 503 & a["body"]~pos("cannot carry") > 0 & l == "200 307 451 422", j2(a) l
/* GW17 */
n = f~count; b4 = s~get("U|shop|dev|1"); a = k~gateway(callOf("POST", "shop/x/y", "tag=t", BODY, H), .true); b1 = k~gateway(callOf("GET", "shop/x", "", BODY, EU), .true)
call report "GW17", a["action"] == "PASS" & a["target"] == "main" & a["path"] == "/v1/x/y?key=a&tag=t" & a["wouldCarry"]["method"] == "POST" & j(a)~pos("example.org") = 0 & j(a)~pos("shop-key") = 0 & b1["action"] == "REDIRECT" & j(b1)~pos("example.org") = 0 & f~count = n & s~get("U|shop|dev|1") == b4, j(a) j(b1)
/* GW18 */
l = 0; m = ""
do t over .array~of(.array~of('"target":"dead"', '"target":"none"'), .array~of('"no":{"action":"REFUSE","status":451,"message":"Not in this region"},', ''), .array~of('"tag":{"from"', '"tug":{"from"'), .array~of("https://only.prod.example.org/", "http://only.prod.example.org/"), .array~of("https://only.prod.example.org/", "https://10.0.0.1/"), .array~of('"item":"path.1",', ''), .array~of('"action":"REDIRECT"', '"status":301,"action":"REDIRECT"'), .array~of('"by":"to"', '"by":"zz"'), .array~of('"send":["x-region"', '"send":["host"'), .array~of('"path.1"', '"path.0"'), .array~of('"header.x-region"', '"header.authorization"'))
  e = k~putEndpoint(DEF~changeStr(t[1], t[2]), ""); if e["error"] == "INVALID_ARGUMENT" then l = l + 1; else m = m t[2] j(e)
end
call report "GW18", l = 11, l m
/* GW19 */
a = go("POST", "shop/x", "", '{"order":{"amount":1,"n":"'copies("a", 1048576)'"}}', D); f~set(200, copies("b", 1048577), .array~new); b1 = go("GET", "shop/x", "", BODY, D); f~set(200, "abc", .array~new); c = go("HEAD", "shop/x", "", "", D~copy); d1 = go("TRACE", "shop/x", "", "", D)
call report "GW19", a["status"] = 413 & b1["status"] = 502 & d1["status"] = 405, a["status"] j2(b1) j2(d1)
/* GW21 */
l = ""; n = f~count
do t over .array~of('{"order":{"amount":20,"amount":9000}}', '{"order":{"amount":20,"\u0061mount":9000}}', '{"order":{"amount":20},"order":{"amount":9000}}'); l = l go("GET", "shop/x", "", t, D)["status"]; end
l = l go("GET", "shop/x", "tag=a&tag=clash", BODY, D)["status"] go("GET", "shop/x", "tag=a&t%61g=clash", BODY, D)["status"] go("GET", "shop/x", "", BODY, D~copy~~append(.array~of("x-region", "EU")))["status"] go("GET", "shop/x", "key=b", BODY, D)["status"]; x1 = go("GET", "shop/x", "", '{"a":[{"b":1},{"b":2}],"order":{"amount":20,"b":{"amount":1}}}', D)["status"]
qn = again('{"endpoint":"n","parameters":[{"name":"n","type":"NUMBER","min":0}],"groups":["g"],"returns":[{"name":"v","type":"BOOLEAN"}],"gateway":{"read":{"n":"query.n"},"do":{"*":{"action":"ANSWER"}}}}', .array~of('{"id":"a","rule":"if n > 5 then v -> true"}', '{"id":"b","rule":"if n <= 5 then v -> false"}')); z = ""
do t over .array~of("7", "0.5", "1e3", "007", "%207", "0x10", "-0"); z = z qn~gateway(callOf("GET", "n", "n="t, "", D~section(1, 1)))["status"]; end
call report "GW21", l == " 400 400 400 400 400 400 400" & x1 = 200 & f~count = n + 1 & z == " 200 200 400 400 400 422 200", l x1 z
/* GW20 */
sf = '{"endpoint":"SourceControlLocation","parameters":[{"name":"repo","type":"STRING","required":true}],"groups":["g"],"returns":[{"name":"code","type":"STRING","values":["git","sourceforge"]}],"lookups":{"project":{"from":{"kind":"NOTED"},"gives":{"state":{"answer":"CHOICE","values":["running","ready"],"ifNoAnswer":"running"},"blockers":{"answer":"YESNO","ifNoAnswer":true}}}},"gateway":{"read":{"repo":"path.1"},"do":{"git":{"action":"PASS","target":"git"},"sourceforge":{"action":"REDIRECT","target":"sf"}},"targets":{"git":{"url":"https://git.example.org/api","rest":true,"query":true},"sf":{"url":"https://sourceforge.example.org/p/{repo}"}}}}'
s6 = .RulesMemoryStore~new; k6 = again(sf, .array~of('{"id":"now","rule":"code -> git"}', '{"id":"sf","from":"2026-12-30","rule":"if project(\"sourceforge migration\").state = \"ready\" and project(\"sourceforge migration\").blockers = .false then code -> sourceforge"}'), s6)
ok = k6~note("project", "sourceforge migration", '{"state":"ready","blockers":false}', ""); l = ""; H6 = D~section(1, 1); f~set(200, "tree", .array~new)
do t over .array~of("2026-12-29", "2026-12-30"); k7 = .RulesDesk~new(s6, t"T09:00:00Z", "p"); k7~carrier = f; a = k7~gateway(callOf("GET", "SourceControlLocation/alchemy/tree", "ref=main", "", H6)); l = l a["status"] a["action"] head(a, "location"); end
ok = k7~note("project", "sourceforge migration", '{"blockers":true}', ""); a = k7~gateway(callOf("GET", "SourceControlLocation/alchemy/tree", "ref=main", "", H6))
call report "GW20", l == " 200 PASS  307 REDIRECT https://sourceforge.example.org/p/alchemy" & f~last["url"] == "https://git.example.org/api/alchemy/tree?ref=main" & a["action"] == "PASS", l f~last["url"]
/* MT01-MT03: decisions/looked at rules/carried */
l = ""; f~set(200, "ok", .array~new)
do t over .array~of(.array~of("GET", "x", BODY, D), .array~of("GET", "x", BODY, EU), .array~of("POST", "x", '{"order":{"amount":9000}}', D), .array~of("POST", "x", "{}", D), .array~of("POST", "x", '{"order":{"amount":-1}}', D), .array~of("GET", "..", BODY, D)); l = l worked(callOf(t[1], "shop/"t[2], "", t[3], t[4]), .false); end
w8 = callOf("GET", "shop/x", "", BODY, D); l = l worked(w8, .true); f~fail("TIMEOUT", .true); l = l worked(w8, .false); f~set(500, "", .array~new); l = l worked(w8, .false); f~set(200, "ok", .array~new)
call report "MT01", l~translate(" ", "/")~space == "1 yes 1 1 yes 0 1 yes 0 0 yes 0 0 no 0 0 no 0 0 yes 0 1 yes 0 1 yes 1", l
/* MT04: outer asks inner. Inner has 2 rules, outer 2 in two rounds */
s8 = .RulesMemoryStore~new; k8 = again('{"endpoint":"inner","parameters":[{"name":"n","type":"NUMBER"}],"groups":["g"],"returns":[{"name":"ok","type":"BOOLEAN"}]}', .array~of('{"id":"a","rule":"if n > 5 then ok -> true"}', '{"id":"b","rule":"if n <= 5 then ok -> false"}'), s8)
do t over .array~of('{"id":"c","rule":"if may then go -> yes"}', '{"id":"d","rule":"if not may then go -> no"}'); e = k8~putRule("o", "", t, ""); if e~hasIndex("error") then say j(e); end
e = k8~putEndpoint('{"endpoint":"outer","parameters":[{"name":"n","type":"NUMBER"}],"groups":["o"],"returns":[{"name":"go","type":"STRING","values":["yes","no"]}],"questions":[{"name":"may","ask":"?","answer":"YESNO","sends":["n"],"from":{"kind":"ENDPOINT","endpoint":"inner","returns":"ok"}}]}', ""); if e~hasIndex("error") then say j(e); e = k8~release("outer", "", "")
k9 = .RulesDesk~new(s8, clock, "t"); a = k9~call("outer", '{"n":7}', "", "dev"); w9 = k9~work
call report "MT04", a["result"]["go"] == "yes" & w9["decisions"] = 1 & w9["evaluated"] = 6 & w9["carried"] = 0, j(a) w9["decisions"] w9["evaluated"]
exit fail

worked:
  use arg c_, try_; b_ = k~work~copy; a_ = k~gateway(c_, try_); n_ = k~work; e_ = "no"; if n_["evaluated"] > b_["evaluated"] then e_ = "yes"
  return (n_["decisions"] - b_["decisions"]) || "/" || e_ || "/" || (n_["carried"] - b_["carried"])

go:
  use arg verb_, path_, query_, body_, head_
  return k~gateway(callOf(verb_, path_, query_, body_, head_))
gm:
  use arg verb_, path_, query_, body_, head_
  return km~gateway(callOf(verb_, path_, query_, body_, head_))
callOf: procedure
  use arg v, p, q, b_, h
  c = .directory~new; c["verb"] = v; c["path"] = "/api/gateway/"p; c["query"] = q; c["body"] = b_; c["headers"] = h; return c
again: procedure expose clock
  use arg def, rules, st = (.RulesMemoryStore~new)
  k_ = .RulesDesk~new(st, clock, "tom"); do r_ over rules; e_ = k_~putRule("g", "", r_, ""); end; e_ = k_~putEndpoint(def, ""); if e_~hasIndex("error") then say j(e_); e_ = k_~release(.RulesSay~read(def)["endpoint"], "", ""); if \isT(e_["released"]) then say j(e_); return k_
head: procedure
  use arg a, n
  do pair over a["headers"]; if pair[1] == n then return pair[2]; end; return ""
report:
  use arg id, ok_, detail
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end
  return
j: procedure
  use arg v; return .RulesSay~json(v)
/* an answer in short */
j2: procedure
  use arg a; t = a["status"] a["action"]; do h over a["headers"]; if h[1]~left(9) \== "decision-" then t = t h[1]"="h[2]; end; return "<" || t a["body"]~left(min(400, a["body"]~length)) || ">"
isT: procedure
  use arg v; if v == .nil then return .false; return v~value
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::class FakeCarrier
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-23"
::attribute count get
::attribute last get
::attribute breaks
::method init
  expose count last breaks r
  count = 0; last = .nil; breaks = .false; r = .directory~new
::method set
  expose r
  use strict arg status, body, headers
  r = .directory~new; r["status"] = status; r["body"] = body; r["headers"] = headers
::method fail
  expose r
  use strict arg why, sent
  r = .directory~new; r["failed"] = why; r["sent"] = sent
::method carry
  expose count last breaks r
  use strict arg p
  count = count + 1; last = p; if breaks then raise syntax 88.900 array("the carrier broke")
  return r

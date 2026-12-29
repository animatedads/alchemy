/* unit_paste.rex -- PA01 to PA08 of tests/expected.txt, but for what needs a server
 *  (client_server.py) or a browser (browser_decide.mjs).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
fail = 0; T0 = "2026-12-23T12:00:00Z"
D = '{"endpoint":"check","parameters":[{"name":"from","type":"STRING","title":"It''s \"odd\" <b>"},{"name":"n","type":"NUMBER","min":2,"max":9,"required":true},{"name":"day","type":"DATE"}],"groups":["g"],"returns":[{"name":"ok","type":"STRING","values":["O''Brien <&>","no"]},{"name":"limit","type":"NUMBER"}],"public":{"sites":["https://shop.example"],"results":["ok"]}}'
k = make(D); all = ""; xx = .directory~new; do l over .RulesPaste~languages~makeArray(" "); s = k~snippet("check", l, "https://eu.example.org/"); all = all || s["code"]; xx[l] = s["code"]; end; bad = k~snippet("check", "cobol")
call report "PA01", xx["python"]~pos('decide("check", {"from": "text", "n": 2, "day": "2026-12-23"})["ok"] == "O''Brien <&>"') > 0 & xx["php"]~pos("=== 'O\'Brien <&>'") > 0 & xx["html"]~pos('data-show="ok = O''Brien &lt;&amp;&gt;"') > 0 & bad["error"] == "INVALID_ARGUMENT" & k~snippet("check", "curl", "javascript:alert(1)")["error"] \== .nil & all~pos("eu.example.org/api") > 0, xx["python"] xx["php"] xx["html"]
call report "PA05 PA06", all~pos("secret-title") = 0 & all~pos("n >") = 0 & all~pos("n >=") = 0 & xx["ai"]~pos("Do not write its rules into the code") > 0 & xx["html"]~pos("YOUR-PUBLIC-KEY") > 0 & xx["html"]~pos("Bearer") = 0 & j(k~snippet("check", "html")["notes"])~pos("server must ask again") > 0, xx["ai"]
/* PA04 */
a = k~publicFor("POST", "/api/public/check", "https://shop.example", '{"parameters":{"n":5}}'); b1 = k~publicFor("POST", "/api/public/check", "https://shop.example.evil", '{"parameters":{"n":5}}'); c = k~publicFor("OPTIONS", "/api/public/check", "https://shop.example", ""); d1 = k~publicFor("POST", "/api/public/none", "https://shop.example", "{}"); e = k~publicFor("POST", "/api/public/check", "https://shop.example", '{"parameters":{"n":5},"stage":"dev"}'); f = k~publicFor("POST", "/api/public/check", "https://shop.example", '{"parameters":{}}')
k2 = make(D~changeStr(',"public":{"sites":["https://shop.example"],"results":["ok"]}', "")); g = k2~publicFor("POST", "/api/public/check", "https://shop.example", '{"parameters":{"n":5}}')
call report "PA04", a[1] = 200 & a[3] == '{"result":{"ok":"no"},"status":"DECIDED"}' & b1[1] = 403 & b1[2]~items = 0 & c[1] = 204 & d1[1] = 404 & e[1] = 400 & f[3] == '{"needs":["n"],"result":{},"status":"INVALID"}' & g[1] = 404, a[3] b1[1] c[1] d1[1] e[1] f[3] g[1]
l = ""; do t over .array~of('["https://*.x.org"]', '["http://x.org"]', '["https://x.org/a"]', '[]', '["https://u@x.org"]'); r = k~putEndpoint(D~changeStr('["https://shop.example"]', t), ""); if r~hasIndex("error") then l = l || "r"; else l = l t; end; call report "PA04 sites", l == "rrrrr", l
/* PA07 */
r1 = k~call("check", '{"n":5}', "", "dev"); r2 = k~call("check", '{"n":5}', "", "dev", "", "", "2027-03-01"); r3 = k~call("check", '{"n":5}', "", "dev", "", "", "2028-01-01")
call report "PA07", r1["rulesChangeOn"] == "2027-02-01" & r2["rulesChangeOn"] == "2027-04-01" & r3["rulesChangeOn"] == .nil, r1["rulesChangeOn"] r2["rulesChangeOn"] r3["rulesChangeOn"]
/* PA08 */
l = ""
do t over .array~of('"max":9|"max":8', '"min":2|"min":1', '"name":"n"|"name":"m"', '{"name":"day","type":"DATE"}|{"name":"day","type":"DATE","required":true}', '{"name":"day","type":"DATE"}|{"name":"day","type":"DATE"},{"name":"new","type":"DATE"}', '"no"]|"no","later"]', ',{"name":"limit","type":"NUMBER"}|', '"results":["ok"]|"results":["limit"]', '"title":"It''s|"title":"That''s', '"type":"STRING","title"|"type":"STRING","values":["a"],"title"', '{"name":"limit","type":"NUMBER"}|{"name":"limit","type":"NUMBER"},{"name":"more","type":"NUMBER"}')
  parse var t x1 "|" y1; q = make(D); if D~pos(x1) = 0 then say "not there" x1; r = D~changeStr(x1, y1); if x1 == '"name":"n"' then do; r = q~putRule("g", "", '{"id":"a","rule":"if m > 3 then ok -> no"}', ""); r = q~putRule("g", "", '{"id":"b","from":"2027-02-01","until":"2027-03-31","rule":"if m < 4 then ok -> no"}', ""); r = D~changeStr(x1, y1); end
  if x1~left(2) == ',{' then e = q~takeRule("g", "", "c", "")
  e = q~putEndpoint(r, ""); if e~hasIndex("error") then say j(e); e = q~release("check", "", ""); e = q~promote("check", "live", .true, ""); if e~hasIndex("error") then say j(e); e = q~promote("check", "prod", .true, ""); if e~hasIndex("error") then do; l = l "breaks"; z = q~promote("check", "prod", .true, "", .true); if z["breaks"]~items = 0 then l = l "?"; end; else l = l "goes"
end
call report "PA08", l == " breaks goes breaks breaks goes breaks breaks breaks goes breaks goes", l
/* TL01 */
q = .RulesDesk~new(.RulesMemoryStore~new, T0, "t"); e = q~putRule("n", "", '{"id":"a","rule":"if bad then go -> no"}', ""); e = q~putEndpoint('{"endpoint":"m","parameters":[{"name":"text","type":"STRING"}],"questions":[{"name":"bad","answer":"YESNO","ask":"Is it?","sends":["text"],"from":{"dev":{"kind":"NOTED"},"prod":{"kind":"LLM"}}}],"groups":["n"],"returns":[{"name":"go","type":"STRING","values":["yes","no"]}]}', ""); if e~hasIndex("error") then say j(e); e = q~release("m", "", ""); do to over .array~of("live", "prod"); e = q~promote("m", to, .true, ""); end
l = ""; do t over .array~of("javascript|90000|15000", "php|TIMEOUT => 90|TIMEOUT => 15", "curl|--max-time 90|--max-time 15"); parse var t lg "|" w "|" v; c = q~snippet("m", lg)["code"]; if c~pos(w) = 0 then l = l lg c; if k~snippet("check", lg)["code"]~pos(v) = 0 then l = l lg "no 15"; end
call report "TL01", l == "" & j(q~snippet("m", "python")["notes"])~pos("ask an LLM") > 0 & j(k~snippet("check", "python")["notes"])~pos("ask an LLM") = 0, l
/* WI01 to WI04 */
q = .RulesDesk~new(.RulesMemoryStore~new, T0, "t"); e = q~putRule("n", "", '{"id":"a","rule":"price -> 7.5"}', ""); e = q~putEndpoint('{"endpoint":"price","parameters":[{"name":"n","type":"NUMBER","required":true}],"groups":["n"],"returns":[{"name":"price","type":"NUMBER"}]}', ""); if e~hasIndex("error") then say j(e); e = q~release("price", "", ""); e = q~promote("price", "live", .true, ""); e = q~promote("price", "prod", .true, "")
l = ""; do t over .array~of("python|value = decide(", "javascript|const value = (await decide(", "php|$value = decide(", "oorexx|answer = d[", "html|data-text="); parse var t lg "|" w; c = q~snippet("price", lg)["code"]; if c~pos(w) = 0 | c~pos("==") > 0 & lg \== "javascript" & lg \== "php" then l = l lg c; end
call report "WI03", l == "", l
l = ""; do t over .array~of("python cornerman_rules.py", "oorexx decide.cls", "html decide.js"); parse var t lg f; x = k~snippet("check", lg)["files"]; if x~items \= 1 then l = l lg "no file"; else do; s = .stream~new("clients/"f); s~open("read"); y = s~charIn(1, s~chars); s~close; if x[1]["name"] \== f | x[1]["text"] \== y then l = l f "differs"; end; end
call report "WI01", l == "" & k~snippet("check", "curl")["files"]~items = 0, l
n = j(k~snippet("check", "html")["notes"]); call report "WI02 WI04", n~pos("NOT YET") > 0 & j(k~snippet("check", "python")["notes"])~pos("/programs") > 0, n
exit fail
make: procedure expose T0
  use arg d; k = .RulesDesk~new(.RulesMemoryStore~new, T0, "t"); e = k~putRule("g", "", '{"id":"a","title":"secret-title","rule":"if n > 3 then ok -> no"}', ""); e = k~putRule("g", "", '{"id":"b","from":"2027-02-01","until":"2027-03-31","rule":"if n < 4 then ok -> no"}', "")
  e = k~putRule("g", "", '{"id":"c","rule":"limit -> 1"}', ""); e = k~putEndpoint(d, ""); if e~hasIndex("error") then say .RulesSay~json(e); e = k~release("check", "", ""); e = k~promote("check", "live", .true, ""); e = k~promote("check", "prod", .true, ""); if e~hasIndex("error") then say .RulesSay~json(e); return k
j: procedure
  use arg v; return .RulesSay~json(v)
report:
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

/* unit_words.rex -- what rules.words says is what the code takes, and its example works. WD01 to WD05. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0; f = .RulesWords~all["fields"]
call same "endpoint", .RulesMake~known; call same "rule", .RulesBook~known; call same "data", .RulesDuty~known; call same "parameter", .RulesField~known~changeStr(" partOf item counts sums", "")~changeStr(" default", "") "required"
k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-29T12:00:00Z", "test"); st = ""
do c over .RulesWords~example; a = c["arguments"]
  select case c["tool"]; when "rules.rule_put" then r = k~putRule(a["group"], "", a["rule"], ""); when "rules.endpoint_put" then r = k~putEndpoint(a["definition"], ""); when "rules.release" then r = k~release(a["endpoint"], "", ""); when "rules.promote" then r = k~promote(a["endpoint"], a["to"], .false, ""); otherwise r = k~call(a["endpoint"], a["parameters"]); end
  call ok "WD02" c["tool"], \r~hasIndex("error"), .RulesSay~json(r)~left(300); if r~hasIndex("findings") then if c["tool"] \== "rules.promote" then call ok "WD02 nothing to correct", r["findings"]~items = 0, .RulesSay~json(r)~left(300); end
call ok "WD02 it decides in prod, without gaps and questions", r["status"] == "DECIDED" & r["result"]["room"] == "STUDIO", .RulesSay~json(r)~left(300)
/* WD03 the parameter is wrong: said so, and not that the rule is */
k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-29T12:00:00Z", "test"); e = '{"endpoint":"E","parameters":[{"name":"days","type":"NUMBER"@}],"groups":["g"],"returns":[{"name":"r","type":"STRING","values":["yes","no"]}]}'
r = k~putRule("g", "", '{"id":"a","rule":"if days > 14 then r -> no"}', ""); r = k~putEndpoint(e~changeStr("@", ',"colour":"red"'), ""); t = .RulesSay~json(r["findings"]); call ok "WD03 the parameter is named", t~pos("parameter days has a property that is not known: colour") > 0 & t~pos("UNKNOWN_FIELD") = 0, t
r = k~putRule("g", "", '{"id":"b","rule":"if days <= 14 then r -> yes"}', ""); t = .RulesSay~json(r["findings"]); call ok "WD03 after a rule too", t~pos("not known: colour") > 0 & t~pos("UNKNOWN_FIELD") = 0, t
r = k~putEndpoint(e~changeStr("@", ',"description":"since delivery"'), ""); call ok "WD03 a description is allowed", r["findings"]~items = 0, .RulesSay~json(r); call ok "WD04 it asks about people at once", r["asks"]~items = 1
r = k~putEndpoint(e~changeStr("@", "")~changeStr('"groups"', '"data":{"about":"NOBODY"},"groups"'), ""); call ok "WD04 and not when it was said", \r~hasIndex("asks")
/* WD05 a declaration is no endpoint */
s = .RulesMemoryStore~new; v = .RulesService~new(s, "2026-12-29"); r = v~publish('{"endpoint":"P","version":"1","fields":[{"name":"n","type":"NUMBER"}],"outputs":[{"name":"r","type":"STRING"}],"rules":[{"id":"a","language":"DECISION-TABLE","version":"1","definition":"policy UNIQUE\nn || r\n- || \"x\""}]}', .true)
k = .RulesDesk~new(s, "2026-12-29T12:00:00Z", "test"); r2 = k~release("P", "", ""); call ok "WD05 told which way to go", r~hasIndex("published") & r2["detail"]~pos("rules.publish") > 0, .RulesSay~json(r)~left(300) .RulesSay~json(r2); r2 = k~release("Q", "", ""); call ok "WD05 and not otherwise", r2["detail"] == "no endpoint Q"
say "WORDS" bad "FAIL"; exit bad > 0
same: procedure expose bad f; use arg k, want
  a = .set~new; do w over want~makeArray(" "); a~put(w); end; b = .set~new; do w over f[k]~allIndexes; b~put(w); end; call ok "WD01 the fields of" k a~items, a~difference(b)~items = 0 & b~difference(a)~items = 0, a~difference(b)~allItems~makeString("L", " ") "/" b~difference(a)~allItems~makeString("L", " "); return
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad += 1; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::requires "RulesService.cls"
::requires "RulesWords.cls"

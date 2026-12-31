/* t_rules.rex -- one gateway call of the rules plugin with 1 target and a carrier that answers at once, with 60 rules and with 1,000, the most that
 *  one list of rules may hold. The set-up is that of tests/time_gateway.rex of the rules plugin, by Claude (Opus 5.6), 2026-12-23.
 *  Architecture: Tom Dyer. This program: Claude (Sonnet 5.6), 2026-12-31. */
do rules over .array~of(60, 1000)
  k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-23T12:00:00Z", "t"); k~carrier = .Quick~new; k~effort = 9000 * (rules % 60)
  do i = 1 to rules; e = k~putRule("g", "", '{"id":"r'i'","rule":"if n >=' (i * 10) 'and n <' (i * 10 + 10) 'then go -> x"}', ""); end
  e = k~putEndpoint('{"endpoint":"e","parameters":[{"name":"n","type":"NUMBER"}],"groups":["g"],"otherwise":{"go":"x"},"returns":[{"name":"go","type":"STRING","values":["x"]}],"gateway":{"read":{"n":"query.n"},"do":{"x":{"action":"PASS","target":"t"}},"targets":{"t":{"url":"https://api.example.org/f"}}}}', ""); e = k~release("e", "", "")
  if rules = 60 then usual = 100; else usual = 20
  c = .Clock~new("rules gateway call," rules "rules")
  do i = 1 to .Calls~of(usual) + 3
    d = .directory~new; d["verb"] = "GET"; d["path"] = "/api/gateway/e/"; d["query"] = "n=" || (i // rules + 1) * 10; d["body"] = ""; d["headers"] = .array~of(.array~of("decision-stage", "dev"))
    c~start; a = k~gateway(d); if a["status"] \= 200 then say a["body"]~left(300); c~stop(a["status"] = 200, a["body"]~length)
    if c~worst > 2 & i >= 8 then leave
  end
  c~say
end
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::class Quick
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::method carry
  use strict arg p
  r = .directory~new; r["status"] = 200; r["body"] = ""; r["headers"] = .array~new; return r

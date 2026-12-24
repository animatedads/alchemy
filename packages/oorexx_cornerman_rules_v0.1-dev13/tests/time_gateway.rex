/* time_gateway.rex -- how long one gateway call takes with Cornerman's own OpenSSL:
 *  60 rules, 1 target, a carrier that answers at once. Run by run_core.sh.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-23T12:00:00Z", "t"); k~carrier = .Quick~new; k~effort = 9000
do i = 1 to 60; e = k~putRule("g", "", '{"id":"r'i'","rule":"if n >=' (i * 10) 'and n <' (i * 10 + 10) 'then go -> x"}', ""); end
e = k~putEndpoint('{"endpoint":"e","parameters":[{"name":"n","type":"NUMBER"}],"groups":["g"],"otherwise":{"go":"x"},"returns":[{"name":"go","type":"STRING","values":["x"]}],"gateway":{"read":{"n":"query.n"},"do":{"x":{"action":"PASS","target":"t"}},"targets":{"t":{"url":"https://api.example.org/f"}}}}', ""); e = k~release("e", "", "")
worst = 0; call time "R"
do i = 1 to 100
  d = .directory~new; d["verb"] = "GET"; d["path"] = "/api/gateway/e/"; d["query"] = "n=" || i * 6; d["body"] = ""; d["headers"] = .array~of(.array~of("decision-stage", "dev")); t = time("E"); a = k~gateway(d); worst = max(worst, time("E") - t)
  if a["status"] \= 200 then do; say "FAIL time_gateway" a["status"] a["body"]; exit 1; end
end
say "TIME gateway call, 60 rules: mean" format(time("E") * 10, , 1) "ms, slowest" format(worst * 1000, , 1) "ms"
exit 0
::requires "RulesDesk.cls"
::class Quick
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-23"
::method carry
  use strict arg p
  r = .directory~new; r["status"] = 200; r["body"] = ""; r["headers"] = .array~new; return r

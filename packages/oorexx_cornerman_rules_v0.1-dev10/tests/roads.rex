/* roads.rex -- the Rexx half of M5: a line in is path, query, value in hex; a line
 *  out is action, status and the address that would be carried or given.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg in out
k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-23T12:00:00Z", "t"); c = .Keeper~new; k~carrier = c
do t over .array~of(.array~of("pass", '"PASS","target":"t"'), .array~of("move", '"REDIRECT","target":"m"'))
  e = k~putRule(t[1], "", '{"id":"a","rule":"go -> x"}', "")
  e = k~putEndpoint('{"endpoint":"'t[1]'","parameters":[{"name":"v","type":"STRING"},{"name":"p","type":"STRING"}],"groups":["'t[1]'"],"returns":[{"name":"go","type":"STRING","values":["x"]}],"gateway":{"read":{"v":{"from":"header.x-v","ifAbsent":"none"},"p":{"from":"path.1","ifAbsent":"none"}},"do":{"x":{"action":'t[2]'}},"targets":{"t":{"url":"https://api.example.org:8443/fixed/part?own=1","rest":true,"query":true},"m":{"url":"https://move.example.org/to/{v}/end?w={v}&p={p}","query":true}}}}', "")
  if e~hasIndex("error") then say .RulesSay~json(e); e = k~release(t[1], "", "")
end
s = .stream~new(in); call SysFileDelete out; o = .stream~new(out)
do while s~lines > 0
  parse value s~lineIn with name path query value; c~url = ""
  d = .directory~new; d["verb"] = "GET"; d["path"] = "/api/gateway/"name || path~strip("L", "-")~x2c; d["query"] = query~strip("L", "-")~x2c; d["body"] = ""; d["headers"] = .array~of(.array~of("decision-stage", "dev"), .array~of("x-v", value~strip("L", "-")~x2c))
  a = k~gateway(d); u = c~url; if a["status"] = 307 then do h over a["headers"]; if h[1] == "location" then u = h[2]; end
  o~lineOut(a["status"] u)
end
o~close
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::class Keeper
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-23"
::attribute url
::method carry
  expose url
  use strict arg p
  url = p["url"]; r = .directory~new; r["status"] = 200; r["body"] = ""; r["headers"] = .array~new; return r

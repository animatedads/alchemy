/* fuzz_gateway.rex -- damaged gateway definitions and calls: each is answered,
 *  and what is carried goes to a host of the definition as it was accepted.
 *  rexx tests/fuzz_gateway.rex N. Architecture: Tom Dyer. Code: Claude (Opus
 *  5.6), 2026-12-23. */
parse arg n; if n == "" then n = 60; z0 = random(1, 9, 1223); stopped = 0; seen = .directory~new; got = 0
bits = .array~of('"', "{", "}", "[", "]", ":", ",", "null", "true", "7", "*", "..", "@", "https://", "//", "%", "&", "=", "path.1", "header.host", "é", "\\", "a.b", "dev")
G = '{"endpoint":"e","parameters":[{"name":"v","type":"STRING"},{"name":"n","type":"NUMBER"}],"groups":["g"],"returns":[{"name":"go","type":"STRING","values":["x","y","z"]}],"gateway":{"read":{"v":{"from":"path.1","ifAbsent":"q"},"n":"body.a.n"},"by":"go","do":{"x":{"action":"PASS","target":"t"},"y":{"action":"REDIRECT","target":"m","status":302},"z":{"action":"REFUSE","status":403,"message":"no"}},"targets":{"t":{"url":{"dev":"https://api.example.org/f/{v}?o=1"},"rest":true,"query":true,"send":["x-a"],"methods":["GET","POST"]},"m":{"url":"https://move.example.org/{v}"}},"showReasons":true}}'
do i = 1 to n
  k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-23T12:00:00Z", "f"); c = .Odd~new; k~carrier = c; k~effort = 3000
  do r over .array~of('{"id":"a","rule":"go -> x"}', '{"id":"b","from":"2026-02-01","rule":"if n > 5 then go -> y"}', '{"id":"c","from":"2026-03-01","rule":"if n > 9 then go -> z"}'); e = k~putRule("g", "", r, ""); end
  d = G; if i // 2 = 0 then do random(1, 3); d = harm(d); end
  e = .nil; call try "define"
  if e~hasIndex("error") then iterate
  e = k~release("e", "", "")
  do 4
    q = .directory~new; q["verb"] = word("GET POST HEAD PUT", random(1, 4)); q["path"] = "/api/gateway/e/one/two"; q["query"] = "a=1&b=2"; q["body"] = '{"a":{"n":' || random(0, 12) || '}}'; q["headers"] = .array~of(.array~of("decision-stage", "dev"), .array~of("x-a", "1"))
    t = random(1, 4); if t = 1 then q["path"] = harm(q["path"]); if t = 2 then q["query"] = harm(q["query"]); if t = 3 then q["body"] = harm(q["body"]); if t = 4 then q["headers"][2][2] = harm("abcd")
    c~url = ""; call try "call"; if c~url \== "" then do; got = got + 1; parse value c~url with "https://" host "/"; if d~pos("https://" || host) = 0 then do; stopped = stopped + 1; say "HOST" host d~left(300); end; end
  end
end
do k_ over seen~allIndexes~sort; say k_ seen[k_]; end
say "FUZZ" n "rounds," got "calls carried, program stopped or host changed" stopped "times"; exit stopped > 0
harm: procedure expose bits
  parse arg s; p = random(1, max(1, s~length)); y = random(1, 3); piece = bits[random(1, bits~items)]
  if y = 1 then return s~delStr(p, random(1, 6)); if y = 2 then return s~insert(piece, p); return s~overlay(piece, p)
try:
  parse arg what; signal on syntax name broke
  if what == "define" then do; e = k~putEndpoint(d, ""); w = "define ok"; if e~hasIndex("error") then w = "define" e["error"]; end
  else do; a = k~gateway(q); w = "call" a["action"] a["status"]; a = k~gateway(q, .true); w2 = .RulesSay~json(a); if w2~pos("example.org") > 0 then do; stopped = stopped + 1; say "SHOWN" w2~left(300); end; end
  if seen~hasIndex(w) then seen[w] = seen[w] + 1; else seen[w] = 1
  return
broke:
  stopped = stopped + 1; x = condition("O"); if stopped < 6 then do; say "STOPPED" x~message; do u over x~traceBack~section(1, 4); say "   " u~strip~left(170); end; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::class Odd
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-23"
::attribute url
::method carry
  expose url
  use strict arg p
  url = p["url"]; r = .directory~new; select case random(1, 5); when 1 then return .nil; when 2 then r["failed"] = "TIMEOUT"; when 3 then r["status"] = "abc"; otherwise r["status"] = random(200, 599); end
  r["body"] = "x"; r["headers"] = .array~of(.array~of("etag", "1")); return r

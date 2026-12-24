/* fuzz_people.rex -- damaged processes, data statements, receipts, states and choices: each is
 *  answered, no damaged receipt or state is taken, and no call leaves for a host that the accepted
 *  definition does not have. rexx tests/fuzz_people.rex N. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg n; if n == "" then n = 100; x = random(1, 9, 1223); bad = 0; seen = .directory~new; T0 = "2026-12-23T12:00:00Z"
bits = .array~of('"', "{", "}", "[", "]", ":", ",", "null", "true", "7", "*", "..", "@", "https://", "//", "input.a", "one.ok", "SPECIAL", "PERSON", "é", "\", "yes", "-1", "9999999", "{who}")
E1 = '{"endpoint":"one","parameters":[{"name":"a","type":"NUMBER","min":0,"max":9}],"groups":["g"],"returns":[{"name":"ok","type":"STRING","values":["yes","no"]}],"data":{"about":"PEOPLE","effect":"SIGNIFICANT","decides":"MACHINE","law":["UK"],"basis":"CONTRACT","contact":"c","keepDays":3,"fields":{"a":"SPECIAL"},"withhold":["r"]},"public":{"sites":["https://a.example"],"results":["ok"]}}'
P1 = '{"process":"p","parameters":[{"name":"a","type":"NUMBER"},{"name":"who","type":"STRING"}],"steps":[{"id":"one","ask":"one","with":{"a":"input.a"},"go":["yes"]},{"id":"get","get":"t","with":{"who":"input.who"},"take":{"s":{"from":"d.s","type":"NUMBER"}}},{"id":"see","person":"Sure?","go":["yes"]},{"id":"do","do":"u","with":{"s":"get.s","k":{"is":1}}}],"targets":{"t":{"url":"https://api.example.org/{who}"},"u":{"url":"https://pay.example.org/x"}},"data":{"about":"PEOPLE","decides":"PERSON"}}'
do i = 1 to n
  k = .RulesDesk~new(.RulesMemoryStore~new, T0, "f"); k~effort = 3000; c = .Odd2~new; k~carrier = c; e = k~putRule("g", "", '{"id":"r","rule":"if a > 4 then ok -> yes"}', "")
  D = E1; if i // 3 = 0 then do random(1, 3); D = harm(D); end; r = .nil; call try "put"; if r~hasIndex("error") then e = k~putEndpoint(E1, ""); e = k~release("one", "", "")
  if e~hasIndex("error") then iterate; call try "promote"; call try "call"; if r \== .nil then if r~hasIndex("receipt") then do; g = .RulesSay~json(r["receipt"]); do 3; t = harm(g); if .RulesSay~read(t)~isA(.Directory) then if .RulesSay~json(.RulesSay~read(t)) == g then iterate; call try "receipt"; if r \== .nil then if \r~hasIndex("error") then do; bad = bad + 1; say "TAKEN" t~left(300); end; call try "review"; end; end
  call try "holes"; if r \== .nil then if r~hasIndex("hole") then do 2; h = r["hole"]; id = h["id"]; ch = h["choices"][random(1, h["choices"]~items)]["choice"]; if random(1, 4) = 1 then ch = harm(ch); w = harm("30"); call try "fill"; if r == .nil then leave; if \r~hasIndex("hole") then leave; end
  Q = P1; if i // 3 = 1 then do random(1, 3); Q = harm(Q); end; call try "process"; if r == .nil then iterate; if r~hasIndex("error") then iterate
  do 2; g = '{"a":' || random(3, 9) || ',"who":"x"}'; if random(1, 3) = 1 then g = harm(g); c~sent = .array~new; call try "run"; if r == .nil then leave
    if r~hasIndex("state") then do; g = .RulesSay~json(r["state"]); t = harm(g); same = .false; if .RulesSay~read(t)~isA(.Directory) then same = .RulesSay~json(.RulesSay~read(t)) == g; if \same then do; call try "state"; if r \== .nil then if \r~hasIndex("error") then do; bad = bad + 1; say "STATE TAKEN" t~left(300); end; end; t = g; call try "state"; end
    do y over c~sent; u = y["url"]; parse var u "https://" h1 "/"; if Q~pos("https://" || h1) = 0 | h1~pos("@") > 0 then do; bad = bad + 1; say "HOST" u Q; end; end; end
end
do z over seen~allIndexes~sort; say z seen[z]; end
say "FUZZ" n "rounds, program stopped, damage taken or host changed" bad "times"; exit bad > 0
harm: procedure expose bits
  parse arg s; p = random(1, max(1, s~length)); y = random(1, 3); piece = bits[random(1, bits~items)]
  if y = 1 then return s~delStr(p, random(1, 6)); if y = 2 then return s~insert(piece, p); return s~overlay(piece, p)
try:
  parse arg what; signal on syntax name broke; r = .nil
  select case what
    when "put" then r = k~putEndpoint(D, ""); when "promote" then r = k~promote("one", "live", .true, ""); when "call" then r = k~call("one", '{"a":7}', "", "dev"); when "receipt" then r = k~checkReceipt(t); when "review" then r = k~openReview(t)
    when "holes" then r = k~holes("one"); when "fill" then r = k~fillHole("one", id, ch, w, ""); when "process" then r = k~putProcess(Q, ""); when "run" then r = k~runProcess("p", g, "dev"); when "state" then r = k~continueProcess(t, "yes")
  end
  m = what "ok"; if r~hasIndex("error") then m = what r["error"]; else if r~hasIndex("status") then m = what r["status"]; if seen~hasIndex(m) then seen[m] = seen[m] + 1; else seen[m] = 1; return
broke:
  bad = bad + 1; o = condition("O"); if bad < 6 then do; say "STOPPED" what o~message; do u over o~traceBack~section(1, 5); say "   " u~strip~left(190); end; end; r = .nil; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::class Odd2
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-23"
::attribute sent
::method init
  self~sent = .array~new
::method carry
  use strict arg p
  self~sent~append(p); r = .directory~new; select case random(1, 5); when 1 then return .nil; when 2 then r["failed"] = "TIMEOUT"; otherwise do; r["status"] = 200; r["body"] = '{"d":{"s":5}}'; end; end; return r

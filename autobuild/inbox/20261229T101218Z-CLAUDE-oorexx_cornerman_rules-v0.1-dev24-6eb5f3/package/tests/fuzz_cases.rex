/* fuzz_cases.rex -- DM01: damaged cases. Each is answered, and what was kept before stays as it was.
 *  rexx tests/fuzz_cases.rex N [SEED]. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse arg n seed .; if n == "" then n = 200; if seed == "" then seed = 1624; x = random(1, 9, seed); bad = 0; seen = .directory~new; T0 = "2026-12-24T12:00:00Z"
bits = .array~of('"', "{", "}", "[", "]", ":", ",", "null", "true", "7", "1e999", "-0", "..", "a", "b", "ok", "fraud", "é", "\", "yes", "9999999999", "00"x, "0A"x, "|")
k = .RulesDesk~new(.RulesMemoryStore~new, T0, "f"); call must k~putRule("g", "", '{"id":"r","rule":"if a > 4 and not fraud then ok -> yes"}', ""); call must k~putRule("g", "", '{"id":"s","rule":"if a <= 4 or fraud then ok -> no"}', "")
call must k~putEndpoint('{"endpoint":"one","parameters":[{"name":"a","type":"NUMBER","min":0,"max":9,"required":true},{"name":"b","type":"STRING"}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Fraud?","sends":["b"],"from":{"kind":"LLM"}}],"groups":["g"],"returns":[{"name":"ok","type":"STRING","values":["yes","no"]}]}', "")
call must k~putCase("one", "anchor", '{"a":7,"b":"x"}', '{"ok":"yes"}', "2027-01-01", '{"fraud":false}', "why"); was = kept("anchor")
do i = 1 to n
  t = "case" random(1, 40); p = '{"a":7,"b":"x"}'; r = '{"ok":"yes"}'; d = word("2027-01-01 .", random(1, 2))~strip("T", "."); w = '{"fraud":false}'; e = "one"
  do random(1, 2); select case random(1, 6); when 1 then t = harm(t); when 2 then p = harm(p); when 3 then r = harm(r); when 4 then d = harm(d); when 5 then w = harm(w); otherwise e = harm(e); end; end
  if t~strip == "anchor" then iterate
  call try "put"; if i // 7 = 0 then do; t = harm(t); if t~strip \== "anchor" then call try "take"; end; if i // 25 = 0 then do; call try "list"; call try "release"; end
  if kept("anchor") \== was then do; bad = bad + 1; say "ANCHOR CHANGED" i t; leave; end
end
c = k~casesOf("one", "", .true); if c["count"]~string > 50 | \c["cases"][1]~hasIndex("says") then do; bad = bad + 1; say "LIST" c["count"]; end
do z over seen~allIndexes~sort; say z seen[z]; end; say "FUZZ" n "rounds," c["count"]~string "cases kept, program stopped or a kept case changed" bad "times"; exit bad > 0
kept:
  parse arg name_; do y_ over k~casesOf("one")["cases"]; if y_["case"] == name_ then return .RulesSay~json(y_); end; return ""
harm: procedure expose bits
  parse arg s; p = random(1, max(1, s~length)); y = random(1, 3); piece = bits[random(1, bits~items)]
  if y = 1 then return s~delStr(p, random(1, 6)); if y = 2 then return s~insert(piece, p); return s~overlay(piece, p)
must: procedure
  use arg r; if r~hasIndex("error") then say "SETUP" .RulesSay~json(r); return
try:
  parse arg what; signal on syntax name broke; z = .nil
  select case what; when "put" then z = k~putCase(e, t, p, r, d, w, "f"); when "take" then z = k~takeCase("one", t); when "list" then z = k~casesOf("one"); otherwise z = k~release("one", "", ""); end
  j_ = .RulesSay~json(z); m = what "ok"; if z~hasIndex("error") then m = what z["error"]; if seen~hasIndex(m) then seen[m] = seen[m] + 1; else seen[m] = 1; return
broke:
  bad = bad + 1; o = condition("O"); if bad < 6 then do; say "STOPPED" what o~message "|" t "|" p "|" r "|" d "|" w; do u over o~traceBack~section(1, 4); say "   " u~strip~left(190); end; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

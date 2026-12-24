/* walk_same.rex -- one walk through random rule sets, printed as the SHA-256 of each answer. Two
 *  programs, or one with and without its shelf, do the same when they print the same.
 *  rexx tests/walk_same.rex SETS SEED [off]
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse arg sets seed how .
if how == "off" then .RulesShelf~on = .false
x = random(1, 10, seed); T0 = "2026-12-24T12:00:00Z"
do s = 1 to sets
  k = .RulesDesk~new(.RulesMemoryStore~new, T0, "t"); k~effort = word("7000 1750 900", random(1, 3))
  how_ = word("ANY LATEST SEVEREST PRIORITY UNIQUE", random(1, 5)); comb = ',"combine":"' || how_ || '"'; dated = how_ == "LATEST"
  n = random(3, 14); do i = 1 to n; r = k~putRule("g", "", rule("r"i, dated), ""); call out s, "put", r; end
  d = '{"endpoint":"e","parameters":[{"name":"n1","type":"NUMBER","min":0,"max":100,"whole":true},{"name":"n2","type":"NUMBER","min":0,"max":100},{"name":"c","type":"STRING","values":["A","B","C"]},{"name":"b1","type":"BOOLEAN"}],"groups":["g"],"returns":[{"name":"ok","type":"STRING","values":["yes","refer","no"]' || comb || '}]' || word(',"otherwise":{"ok":"no"} .', random(1, 2))~strip("T", ".") || '}'
  call out s, "endpoint", k~putEndpoint(d, ""); call out s, "release", k~release("e", "", ""); call out s, "live", k~promote("e", "live", .true, "")
  do 4; call ask s, k, "dev", ""; end
  call out s, "branch", k~branch("g", "x", "main", ""); call out s, "put x", k~putRule("g", "x", rule("r1", dated), ""); call out s, "release x", k~release("e", "x", "")
  do 3; call ask s, k, "dev", ""; call ask s, k, "live", ""; end
  call out s, "impact", k~impact("e", "live", "dev"); call out s, "coverage", k~coverage("e", "dev"); call out s, "coverage live", k~coverage("e", "live"); call out s, "describe", k~describe("e", "live")
  do 3; h = k~holes("e", ""); call out s, "holes", h; if h~hasIndex("error") then leave; if h["hole"] == .nil then leave; if h["hole"]["choices"]~items = 0 then leave; c = h["hole"]["choices"][1]; v = ""; if c["needsValue"]~value then v = "x"; call out s, "fill", k~fillHole("e", h["hole"]["id"], c["choice"], v, ""); end
  call out s, "release again", k~release("e", "", ""); call out s, "back", k~rollback("e", "live", "1", ""); do 3; call ask s, k, "dev", ""; call ask s, k, "live", ""; end
  call out s, "remove", k~takeRule("g", "", "r2", ""); call out s, "release less", k~release("e", "", ""); do 2; call ask s, k, "dev", "2027-06-01"; end
  call out s, "history", k~history("g", "")
end
exit 0
ask: procedure
  use arg s, k, stage, day
  p = '"n1":' || random(0, 100) || ',"n2":' || random(0, 100); if random(1, 4) > 1 then p = p || ',"c":"' || word("A B C", random(1, 3)) || '"'; if random(1, 4) > 1 then p = p || ',"b1":' || word("true false", random(1, 2))
  call out s, "call" stage, k~call("e", "{" || p || "}", "", stage, "", "", day, .true); return
rule: procedure
  use arg id, dated
  t = .array~new; do random(1, 2); t~append(word("n1 n2", random(1, 2)) word("< <= > >=", random(1, 4)) random(0, 100)); end; if random(1, 3) = 1 then t~append("c =" '\"' || word("A B C", random(1, 3)) || '\"'); if random(1, 4) = 1 then t~append("b1 =" word("true false", random(1, 2)))
  f = ""; if dated then f = ',"from":"' || word("2026-01-01 2026-06-01 2027-01-01 2027-03-01", random(1, 4)) || '"'
  return '{"id":"' || id || '"' || f || ',"rule":"if' t~makeString("L", " and ") 'then ok ->' word("yes refer no", random(1, 3)) || '"}'
out: procedure
  use arg s, what, r
  if r~hasIndex("receipt") then do; r = r~copy; r~remove("receipt"); end   /* it holds a random number */
  t = .RulesSay~json(r); say s what .RulesBook~digest(t)~left(24) r~hasIndex("error"); return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

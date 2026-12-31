/* unit_not.rex -- "not in" and "is not", and the mark of a decision. NW01 to NW04. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0
do t over .array~of('p not in ("A", "B") | not (p in ("A", "B"))', 'p is not "A" | p != "A"', 'not p not in ("A", "B") | p in ("A", "B")', 'p not in ["A"] and n > 1 | p != "A" and n > 1', 'n > 1 or p not in ("A") | not (n <= 1 and p = "A")', 'sum(b.q where c not in ("X", "Y")) > 2 | sum(b.q where not c in ("X", "Y")) > 2', 'sum(b.q where c is not "X") > 2 | sum(b.q where c != "X") > 2')
  parse var t a "|" b; a = a~strip; b = b~strip; same = .true; yes = 0; n1 = 0
  da = desk(a); db = desk(b); if da == .nil | db == .nil then do; call ok "NW01" a, .false, "refused"; iterate; end
  do p over .array~of("A", "B", "C"); do n over .array~of(0, 1, 2); do c over .array~of("X", "Y", "Z")
    j = '{"p":"'p'","n":'n',"b":[{"q":'n',"c":"'c'"},{"q":2,"c":"Z"}]}'; x = da~call("E", j)["result"]["r"]; y = db~call("E", j)["result"]["r"]; if x \== y then same = .false; if x == "yes" then yes = yes + 1; else n1 = n1 + 1
  end; end; end
  call ok "NW01" a "is" b, same & yes > 0 & n1 > 0, yes n1
end
do t over .array~of('p not "A"', 'p not in "A"', 'p not not in ("A")', 'not in ("A")'); call ok "NW02 still refused:" t, desk(t) == .nil; end
call ok "NW02 a text that says not", desk('p is "not"') \== .nil
d = desk('p = "A"'); j = '{"p":"A","n":1,"b":[]}'; m = d~call("E", j)["mark"]; call ok "NW03 the same call, the same mark", m == d~call("E", j)["mark"] & m~length = 26 & m~left(2) == "D-" & m~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-") = 0, m; call ok "NW03 another call, another mark", m \== d~call("E", '{"p":"B","n":1,"b":[]}')["mark"]; call ok "NW03 also when nothing was decided", d~call("E", '{"p":"Q","n":1,"b":[]}')["mark"]~left(2) == "D-"
o = .RulesSay~json(d~describe("E", "")); call ok "NW04 the description names it", o~pos('"mark"') > 0, o~left(200)
say "NOT" bad "FAIL"; exit bad > 0
desk: procedure
  use arg cond
  k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-29T12:00:00Z", "test"); r = k~putRule("g", "", '{"id":"a","rule":"if' cond~changeStr('"', '\"') 'then r -> yes"}', "x"); if r~hasIndex("error") then return .nil
  r = k~putEndpoint('{"endpoint":"E","parameters":[{"name":"p","type":"STRING"},{"name":"n","type":"NUMBER"},{"name":"b","type":"ROWS","columns":[{"name":"q","type":"NUMBER"},{"name":"c","type":"STRING"}]}],"groups":["g"],"returns":[{"name":"r","type":"STRING","values":["yes","no"]}],"otherwise":{"r":"no"}}', "x"); if r~hasIndex("error") then do; say r["detail"]; return .nil; end
  r = k~release("E", "", "x"); if r~hasIndex("error") then do; say r["detail"]; return .nil; end; r = k~promote("E", "live", .true, "x"); r = k~promote("E", "prod", .true, "x"); if r~hasIndex("error") then say r["detail"]; return k
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad += 1; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

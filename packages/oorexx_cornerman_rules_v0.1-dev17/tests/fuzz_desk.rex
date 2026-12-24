/* fuzz_desk.rex -- damaged rules, sentences, endpoints, calls and tasks: every
 *  one must be answered. rexx tests/fuzz_desk.rex N
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg n; if n == "" then n = 60
x = random(1, 9, 23122026); stopped = 0; seen = .directory~new; CLOCK = "2026-12-30T10:00:00Z"
bits = .array~of('"', "{", "}", "[", "]", "(", ")", ",", "->", "null", "true", "-1", ".false", "not", "or", "|", "||", "\\", "#", "..", "0", "<", "é", "id", "from", "2026-13-40", "project", '\"')
R1 = '{"id":"a","rule":"if project(\"move\").state = \"ready\" and not (n < 3 or place = \"UK\") then v -> yes","from":"2026-12-30","regions":["B"]}'
R2 = '{"id":"b","when":{"n":[1,2],"likely_":">= \"likely\""},"then":{"v":"no"},"until":"2027-01-01"}'
E1 = '{"endpoint":"e","parameters":[{"name":"n","type":"NUMBER","min":0,"max":9},{"name":"place","type":"STRING"}],"groups":["g",{"group":"g2","applies":{"n":"> 1"}}],"returns":[{"name":"v","type":"STRING","values":["yes","no"]}],"regions":{"parameter":"place","areas":{"A":["UK"],"B":["FR","A"]}},"lookups":{"project":{"from":{"kind":"NOTED"},"gives":{"state":{"answer":"CHOICE","values":["ready"]}}}},"questions":[{"name":"likely_","ask":"?","answer":"LIKELIHOOD","from":{"dev":{"kind":"LLM"}},"sends":["n"],"ifNoAnswer":"likely"}],"otherwise":{"v":"no"}}'
C1 = '{"n":4,"place":"FR"}'; TA = '{"id":"t","on":"2026-12-30","until":"2027-01-02","instruction":"look","whenYes":{"group":"g","endpoint":"e","upTo":"prod","rule":{"id":"z","rule":"v -> no"}},"whenNo":{"againInDays":2}}'; NO = '{"state":"ready"}'
do i = 1 to n
  s = .RulesMemoryStore~new; k = .RulesDesk~new(s, CLOCK, "f"); k~effort = 2000; w = random(1, 8)
  call try "rule", "k~putRule('g', '', a, '')", pick(1, R1); call try "rule", "", pick(2, R2)
  call try "rule2", "", R2; call try "endpoint", "", pick(3, E1); call try "note", "", pick(4, NO); call try "release", "", ""; call try "call", "", pick(5, C1); call try "task", "", pick(6, TA); call try "report", "", "YES"; call try "coverage", "", ""; call try "history", "", ""; call try "impact", "", ""; call try "http", "", pick(7, '{"parameters":' || C1 || ',"stage":"dev"}')
end
do k_ over seen~allIndexes~sort; say k_ seen[k_]; end
say "FUZZ" n "rounds, program stopped" stopped "times"
exit stopped > 0
pick: procedure expose w bits
  use arg m, t
  if w \= m then return t
  do random(1, 3)
    p = random(1, max(1, t~length)); z = random(1, 4)
    if z = 1 then t = t~delStr(p, random(1, 9)); else if z = 2 then t = t~insert(bits[random(1, bits~items)], p); else if z = 3 then t = t~overlay(bits[random(1, bits~items)], p); else t = t~left(p) || t~substr(random(1, max(1, t~length)))
  end
  return t
try:
  use arg what, unused, t
  signal on syntax name broke
  select
    when what == "rule" then r_ = k~putRule("g", "", t, "")
    when what == "rule2" then r_ = k~putRule("g2", "", t~changeStr('"b"', '"c"'), "")
    when what == "endpoint" then r_ = k~putEndpoint(t, "")
    when what == "note" then r_ = k~note("project", "move", t, "")
    when what == "release" then do; r_ = k~release("e", "", ""); y = k~promote("e", "live", .true, ""); y = k~promote("e", "prod", .true, ""); end
    when what == "call" then r_ = k~call("e", t, "", "dev")
    when what == "task" then r_ = k~putTask(t)
    when what == "report" then r_ = k~reportTask("t", t, "seen it")
    when what == "coverage" then r_ = k~coverage("e", "dev", "", .true)
    when what == "history" then r_ = k~history("g", "a")
    when what == "impact" then r_ = k~impact("e", "prod", "dev")
    otherwise r_ = .RulesSay~read(k~bodyFor("POST", "/api/decide/e", t)[2])
  end
  z = .RulesSay~json(r_); q = what "answered"; if r_~hasIndex("error") then q = what r_["error"]; else if r_~hasIndex("status") then q = what r_["status"]
  if seen~hasIndex(q) then seen[q] = seen[q] + 1; else seen[q] = 1
  return
broke:
  stopped = stopped + 1; c_ = condition("O")
  if stopped < 7 then do; say "STOPPED" what c_~message; say "   " t~left(600)~strip; do u over c_~traceBack~section(1, 5); say "     " u~left(170)~strip; end; end
  return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

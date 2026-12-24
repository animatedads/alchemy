/* unit_example.rex -- SourceControlLocation, Tom Dyer's example of 23 December
 *  2026: SC01 to SC06 and TK01 to TK05 of tests/expected.txt.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
fail = 0; s = .RulesMemoryStore~new; RET = '"returns":[{"name":"code","type":"STRING","values":["git","sourceforge"]}]'
LOOK = '"lookups":{"project":{"from":{"kind":"NOTED","maxAgeDays":7},"gives":{"state":{"answer":"CHOICE","values":["planned","running","ready","done"]},"blockers":{"answer":"YESNO"}}}}'
SAFE = LOOK~changeStr('"done"]}', '"done"],"ifNoAnswer":"running"}')~changeStr('"YESNO"}', '"YESNO","ifNoAnswer":true}')
IFREADY = 'if project(\"sourceforge migration\").state = \"ready\" and project(\"sourceforge migration\").blockers = .false then code -> sourceforge'

/* SC01 */
k = on(s, "2026-12-23"); r = k~putRule("source control", "", '{"id":"now","rule":"code -> git"}', "today"); r = k~putRule("source-control", "", '{"id":"now","title":"We use git","rule":"code -> git"}', "today")
e = k~putEndpoint('{"endpoint":"SourceControlLocation","title":"Where is our source code?","groups":["source-control"],'RET','LOOK'}', ""); r = k~release("SourceControlLocation", "", "first"); a = ask(s, "2026-12-23", "dev")
call report "SC01", r["status"] == "COMPATIBLE" & code(a) == "git" & a["because"][1]["sentence"] == "code -> git", j(r) j(a)

/* SC02 */
b1 = k~putRule("source-control", "", '{"id":"sf","from":"2026-12-30","rule":"if (project(\"sourceforge migration\").state = \"ready\") and project(\"sourceforge migration\").blockers = .false) code -> sourceforge"}', "")
b2 = k~putRule("source-control", "", '{"id":"sf","from":"2026-12-30","rule":"if project(\"x\").colour = \"red\" then code -> sourceforge"}', ""); ok = k~takeRule("source-control", "", "sf", ""); b3 = k~putRule("source-control", "", '{"id":"sf","from":"2026-12-30","rule":"if project(\"x\").state = \"red\" then code -> svn"}', "")
g = k~putRule("source-control", "", '{"id":"sf","title":"Move to SourceForge","from":"2026-12-30","rule":"'IFREADY'"}', "the move"); r = k~release("SourceControlLocation", "", "with the move")
call report "SC02", b1["error"] == "INVALID_ARGUMENT" & b1["detail"]~pos("character 109: a closing bracket without") > 0 & b2["findings"][1]["message"]~pos("does not give colour") > 0 & b3["findings"][1]["code"] == "VALUE" & g["findings"]~items = 0 & isT(r["released"]) & r["status"] == "COMPATIBLE", j(b1) j(b2) j(b3) j(g) j(r)

/* SC03, SC06 */
a = ask(s, "2026-12-29", "dev"); u = ask(s, "2026-12-30", "dev"); l = code(a) a["questions"]~items u["status"]
n = on(s, "2026-12-30", "ci-robot")~note("project", "sourceforge migration", '{"state":"running","blockers":false}', "nightly"); l = l code(ask(s, "2026-12-30", "dev"))
n = on(s, "2026-12-30", "ci-robot")~note("project", "sourceforge migration", '{"state":"ready","blockers":true}', "nightly"); l = l code(ask(s, "2026-12-30", "dev"))
n = on(s, "2026-12-31", "ci-robot")~note("project", "sourceforge migration", '{"blockers":false}', "last one closed"); l = l code(ask(s, "2026-12-31", "dev")); a = ask(s, "2026-12-31", "dev")
call report "SC03", l == "git 0 QUESTIONS git git sourceforge" & a["because"]~items = 1 & a["because"][1]["rule"] == "sf", l j(a)
q = a["questions"][1]; old = ask(s, "2027-01-08", "dev")
call report "SC05", q["by"] == "note by ci-robot at 2026-12-31T08:00:00Z" & q["why"] == "last one closed" & old["status"] == "QUESTIONS" & old["open"][1]["why"]~pos("older than 7 days") > 0, j(a) j(old)
s2 = .RulesMemoryStore~new; k2 = set(s2, RET, SAFE, IFREADY); a = ask(s2, "2026-12-30", "dev")
as = 0; do x over a["questions"]; as = as + isT(x["assumed"]); end; w = ask(s, "2027-01-08", "dev")
call report "SC06", code(a) == "git" & as > 0 & isT(a["restsOnAnswers"]) & w["status"] == "QUESTIONS" & \w["result"]~hasIndex("code"), j(a)

/* SC04 */
k = on(.RulesMemoryStore~new, "2026-12-23"); ok = k~putRule("g", "", '{"id":"a","rule":"v -> 1"}', ""); ok = k~putRule("g", "", '{"id":"b","from":"2027-01-01","rule":"if n > 5 then v -> 2"}', ""); ok = k~putRule("g", "", '{"id":"c","from":"2027-02-01","rule":"if n > 8 then v -> 3"}', "")
ok = k~putEndpoint('{"endpoint":"e","parameters":[{"name":"n","type":"NUMBER","min":0,"max":10,"whole":true}],"groups":["g"],"returns":[{"name":"v","type":"NUMBER"}]}', ""); r = k~release("e", "", ""); l = ""
do d over .array~of("2026-12-31", "2027-01-01", "2027-02-01"); do n over .array~of(3, 7, 9); y = k~call("e", '{"n":'n'}', "", "dev", "", "", d); l = l y["result"]["v"]~string; end; end
ok = k~putRule("g", "", '{"id":"d","from":"2027-02-01","rule":"if n > 9 then v -> 4"}', ""); r2 = k~release("e", "", "")
call report "SC04", l == " 1 1 1 1 2 2 1 2 3" & r["status"] == "COMPATIBLE" & r2["status"] == "INCOMPATIBLE", l j(r) j(r2)

/* TK01 to TK05 */
TASK = '{"id":"sf-check","on":"2026-12-30","until":"2027-01-03","instruction":"Check that the project sourceforge migration is ready and has no blockers.","whenYes":{"group":"source-control","endpoint":"SourceControlLocation","upTo":"prod","rule":{"id":"move","title":"Moved to SourceForge","rule":"code -> sourceforge"}},"whenNo":{"againInDays":1}}'
s = .RulesMemoryStore~new; k = on(s, "2026-12-23"); ok = k~putRule("source-control", "", '{"id":"now","rule":"code -> git"}', ""); ok = k~putEndpoint('{"endpoint":"SourceControlLocation","groups":["source-control"],'RET'}', ""); ok = k~release("SourceControlLocation", "", ""); ok = k~promote("SourceControlLocation", "live", .false, ""); ok = k~promote("SourceControlLocation", "prod", .false, "")
t = k~putTask(TASK); d1 = k~tasks(.true)["tasks"]~items; early = k~reportTask("sf-check", "YES", "looks ready"); d2 = on(s, "2026-12-30")~tasks(.true)["tasks"]
call report "TK01", t["state"] == "WAITING" & d1 = 0 & early["error"] == "CONFLICT" & d2~items = 1 & d2[1]["do"]~pos("rules.task_report") > 0 & \d2[1]~hasIndex("whenYes"), j(t) j(early) j(d2)
llm = on(s, "2026-12-30", "tom, through claude"); r = llm~reportTask("sf-check", "NO", "2 blockers are open: SM-14, SM-19"); again = llm~reportTask("sf-check", "YES", "changed my mind"); g = code(ask(s, "2026-12-30", "prod"))
r2 = on(s, "2026-12-31", "tom, through claude")~reportTask("sf-check", "CANNOT_TELL", "the project page does not load"); h = on(s, "2027-01-01")~group("source-control", "")["rules"]~items
call report "TK03", r["due"] == "2026-12-31" & again["error"] == "CONFLICT" & g == "git" & r2["due"] == "2027-01-01" & h = 1, j(r) j(again) j(r2)
bare = on(s, "2027-01-01")~reportTask("sf-check", "YES", " "); y = on(s, "2027-01-01", "tom, through claude")~reportTask("sf-check", "YES", "state ready, 0 blockers"); a = ask(s, "2027-01-01", "prod"); z = on(s, "2027-01-01")~history("source-control", "move")["history"][1]
call report "TK02", bare["error"] == "INVALID_ARGUMENT" & y["state"] == "DONE" & code(a) == "sourceforge" & code(ask(s, "2026-12-31", "prod")) == "git" & z["by"] == "tom, through claude" & z["reason"] == "task sf-check set by tom. Evidence: state ready, 0 blockers" & z["rule"]["from"] == "2027-01-01", j(bare) j(y) j(a) j(z)
rep = on(s, "2027-01-02")~tasks["tasks"][1]["reports"]; l = ""; do x over rep; l = l x["outcome"] x["at"]~left(10); end
call report "TK05", l == " NO 2026-12-30 CANNOT_TELL 2026-12-31 YES 2027-01-01" & rep[1]["evidence"]~pos("SM-14") > 0 & rep[3]["did"]~pos("and in prod") > 0, l j(rep)
/* something else is waiting: the task may not carry it to prod */
ok = on(s, "2027-01-02")~putRule("source-control", "", '{"id":"other","rule":"if 1 then code -> git"}', ""); ok = on(s, "2027-01-02")~putRule("source-control", "", '{"id":"other","from":"2028-01-01","rule":"code -> git"}', "not released")
ok = on(s, "2027-01-02")~putTask(TASK~changeStr("sf-check", "back")~changeStr('"until":"2027-01-03",', "")~changeStr('"id":"move"', '"id":"back"')~changeStr("code -> sourceforge", "code -> git")); y = on(s, "2027-01-02")~reportTask("back", "YES", "decided"); m = on(s, "2027-01-02")~stagesOf("SourceControlLocation")["endpoints"][1]["stages"]
ok = on(s, "2027-01-02")~putTask(TASK~changeStr("sf-check", "late")); late = on(s, "2027-01-03")~reportTask("late", "NO", "not yet")
call report "TK04", y["did"]~pos("not promoted: other changes are waiting") > 0 & m["dev"]~string = 3 & m["prod"]~string = 2 & late["state"] == "STOPPED", j(y) j(m) j(late)
exit fail

report:
  use arg id, ok_, detail
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end
  return
on: procedure
  use arg st, d, who = "tom"; return .RulesDesk~new(st, d"T08:00:00Z", who)
ask: procedure
  use arg st, d, stage; return on(st, d)~call("SourceControlLocation", "{}", "", stage)
set: procedure
  use arg st, RET, LOOK, IFREADY
  k = on(st, "2026-12-23"); ok = k~putRule("source-control", "", '{"id":"now","rule":"code -> git"}', ""); ok = k~putRule("source-control", "", '{"id":"sf","from":"2026-12-30","rule":"'IFREADY'"}', "")
  ok = k~putEndpoint('{"endpoint":"SourceControlLocation","groups":["source-control"],'RET','LOOK'}', ""); ok = k~release("SourceControlLocation", "", ""); return k
code: procedure
  use arg a; if a~hasIndex("error") then return a["error"]; if \a["result"]~hasIndex("code") then return a["status"]; return a["result"]["code"]
j: procedure
  use arg v; return .RulesSay~json(v)
isT: procedure
  use arg v; if v == .nil then return .false; return v~value
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"

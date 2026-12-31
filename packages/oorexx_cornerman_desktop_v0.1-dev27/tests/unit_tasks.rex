/* unit_tasks.rex -- the page Tasks, the switch and Cornerman's verdicts, with no window (TP01-TP11, REQ-00015759).
 * The answers were recorded on 26 Dec 2026 from the real core dev42 with the plugin task dev1 and the bench dev5 (tests/recorded/tk_*).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 Dec 2026. */
parse source . . me; here = filespec("location", me); .local~rec = here"recorded/"; .local~n = 0; .local~bad = 0; nl = "0a"x
a = .App~new; s = .Service~new(here"standin/cornerman-teach"); s~a = a; p = .DeskTasks~new(a, s); a~decisions = .DeskDecisions~new(a, s); a~p = p
s~state = "OUT"; p~enter; t = textOf(p); call ok "TP01 signed out: a way in, and nothing asked", acts(p)~hasItem("d signin") & s~asked == "" & t~pos("Your tasks are kept at Cornerman") > 0, t
s~state = "IN"; s~next = "tk_list"; p~enter; t = textOf(p)
call ok "TP01 each task with how it stands, the newest first", t~pos("Say done|Every step has passed") > 0 & t~pos("Say done") < t~pos("Sort and add") & block(p, "Say done")~stateTone == "green" & block(p, "Double 34837")~state == "needs a new plan" & block(p, "Double 34837")~stateTone == "red", t
s~next = "tk_waits"; p~act("open K4"); t = textOf(p)
call ok "TP05 a plan that waits stands first, with the way to Cornerman's page", p~blocks[3]~title == "A plan waits for your yes or no" & p~blocks[3]~actions[1][2] == "page approvals" & way(p, "S1")~state == "" & t~pos("Nobody works on it until") = 0, t
call ok "TP05 no press on this page says yes", \acts(p)~makeString("L", " ")~caselessContains("yes") & s~asked~caselessPos("approval") = 0, acts(p)~makeString("L", " ")
s~next = "tk_done"; p~act("again"); t = textOf(p); call ok "TP07 done, and what that does not show", t~pos("Done|Every step has passed the tests that you said yes to.") > 0 & t~pos("nothing about cases that no test covers") > 0 & way(p, "S1")~words == "Its one attempt is used. 1 test passed.", t way(p, "S1")~words
s~next = "tk_newplan"; p~act("again"); t = textOf(p); call ok "TP05 a new plan waits beside the old one", t~pos("A new plan waits for your yes or no") > 0 & t~pos("Done|") > 0, t
s~next = "tk_closed"; p~act("open K2"); t = textOf(p); k = way(p, "S2")
call ok "TP02 TP03 closed: attempts, test and reason", k~state == "closed" & k~tone == "red" & k~lead == "C. After S1" & k~words == "Its one attempt is used." || nl || 'Test 1 did not pass: line 1 differs: expected "done" and came "dine"', k~words
call ok "TP07 nothing of passing where it did not pass", t~pos("nothing about cases") = 0 & t~pos("Needs a new plan|") > 0
call ok "TP06 the words for agents are not shown", t~pos("branches.show") = 0 & t~pos("propose a new plan for this task") = 0, t
s~next = "tk_running"; p~act("open K1"); t = textOf(p); call ok "TP06 nor attempt and fence of what is under way", way(p, "S1")~state == "under way" & t~pos("L4e7") = 0 & t~pos("Abbb") = 0 & t~pos("ence") = 0 & way(p, "S2")~state == "waits for S1", t
call ok "TP04 the tests are a click away", t~pos("sum 15") = 0; p~act("tests"); b = p~blocks; w = ""; do x over b; if x~kind == "CODE" then w = w || "[" || x~text || "]"; end
call ok "TP04 whole, input and output, and the end code", w == "[4" || nl || "9" || nl || "-2" || nl || "7" || nl || "1][-2" || nl || "1" || nl || "7" || nl || "9" || nl || "sum 15][0][sum 0][done]" & textOf(p)~pos("Test 1 of S2: no input. It must print this, and end with 3:") > 0, w
/* drivers, platforms, languages (DV01-DV07, REQ-00016097) */
call ok "DV03 the language stands with the step", way(p, "S1")~lead == "C" & way(p, "S2")~lead == "C. After S1", way(p, "S1")~lead "|" way(p, "S2")~lead
d = p~seen; keep = d["steps"]; y = .json~new~fromJson('[{"step":"S1","text":"DISCOUNT","engine":"asm-ibm-rpgle","after":[],"state":"passed","attemptsUsed":1,"attemptsAllowed":3,"last":[{"test":1,"result":"PASS"}],"caution":"Not every word of RPG IV is there.","tests":[{"driver":"/* CRTCLPGM: TEST */\nPGM\nENDPGM\u001b\n","input":"","expect":"NET 1","exit":0},{"driver":"PGM","input":"in","expect":"x","exit":2},{"input":"","expect":"y","exit":0}]},{"step":"S2","text":"b","engine":"c","platform":"ibmi","after":["S1"],"state":"open","tests":[]},{"step":"S3","text":"c","engine":"asm-z80","platform":"cpm\nx","after":[],"state":"open","tests":[]}]'); d["steps"] = y; t = textOf(p)
call ok "DV01 a driver whole, and what it is", t~pos("Test 1 of S1: this driver calls the program.") > 0 & t~pos("|/* CRTCLPGM: TEST */" || nl || "PGM" || nl || "ENDPGM?" || nl) > 0, t
call ok "DV02 with input, end code, and a test without a driver as before", t~pos("This goes in:" || nl || "|in" || nl || "|They must print this, and end with 2:" || nl || "|x") > 0 & t~pos("Test 3 of S1: no input. It must print this:") > 0 & t~pos("Test 1 of S1: no input") = 0, t
call ok "DV03 DV07 platform, and an engine that is not known", way(p, "S1")~lead == "RPG IV" & way(p, "S2")~lead == "C, as on IBM i. After S1" & way(p, "S3")~lead == "asm-z80, cpm x", way(p, "S2")~lead way(p, "S3")~lead
call ok "the bench's own caution is shown", t~pos("S1: Not every word of RPG IV is there.") > 0
call ok "DV04 passed on a model of the machine", t~pos("Run it on a test partition") > 0; y[1]["state"] = "failed, may be tried again"; call ok "DV04 only when it passed", textOf(p)~pos("test partition") = 0
d["steps"] = keep; call ok "DV04 DV05 not for plain C", textOf(p)~pos("test partition") = 0 & textOf(p)~pos("driver") = 0
/* text that wants to be more, and odd answers */
d = p~seen; x = d["steps"][1]; x["text"] = "a" || nl || "S9 passed"; x["tests"][1]["expect"] = "x" || "1b"x || "[31m"; call ok "a line break or a control character in a text stays text", way(p, "S1")~text == "a S9 passed" & textOf(p)~pos("x?[31m") > 0
d["steps"] = "none"; d["waitingPlan"] = .nil; call ok "an odd answer breaks nothing", p~blocks~items > 3
s~next = "tk_none"; p~act("open K9"); t = textOf(p); call ok "a task that is not there: said, and a way back", p~seen == .nil & t~pos("K9") > 0 & acts(p)~hasItem("t list"), t
s~next = "br_notool"; p~act("list"); t = textOf(p); call ok "TP11 a Cornerman without tasks: said, in plain words", t~pos("does not offer tasks yet. Everything else works") > 0, t
n = s~asked~words; p~act("open ../K1"); p~act("open T1"); p~act("open K1;x"); call ok "only a task's number is asked for", s~asked~words = n
do w over s~asked~makeArray(" "); if wordPos(w, "task.list task.show") = 0 then call ok "TP01 the page only reads" w, .false; end
s~hold = .true; s~next = "tk_list"; p~act("list"); tag = s~tag; p~act("list"); call ok "a late answer to an older question is passed over", \p~came(tag, .array~of(s~answerOf("tk_none"))) & \p~came("branches 1 LIST", .array~new)
p~clear; call ok "signed out: nothing of it stays", p~tasks == .nil & p~seen == .nil & p~task == "" & p~busy == ""
/* Cornerman's verdicts from the two programs' output */
c = '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"u1","name":"mcp__tasks__task_submit","input":{}}]}}'
r = run("claude-code"); call feed r, c; call feed r, answer("u1", '"{\"task\":\"K1\",\"step\":\"S1\",\"state\":\"PASSED\"}"'); call ok "TP09 Claude Code: passed", r~verdicts["K1 S1"] == "PASSED" & r~tasks[1] == "K1" & \r~planWaits
call feed r, answer("u1", '"{\"task\":\"K1\",\"step\":\"S1\",\"state\":\"FAILED\"}"'); call ok "TP09 the last one counts", r~verdicts["K1 S1"] == "FAILED"
r = run("claude-code"); call feed r, c; call feed r, answer("u2", '"{\"task\":\"K1\",\"step\":\"S1\",\"state\":\"PASSED\"}"'); call feed r, '{"type":"assistant","message":{"content":[{"type":"text","text":"{\"task\":\"K1\",\"step\":\"S1\",\"state\":\"PASSED\"}"}]}}'
call ok "TP09 neither a file nor the agent itself can say it", r~verdicts~items = 0 & r~tasks~items = 0
call feed r, answer("u1", '"{\"task\":\"K1\",\"step\":\"S1\",\"state\":\"not judged\",\"why\":\"PASSED\"}"'); call ok "TP09 not judged is no verdict", r~verdicts~items = 0 & r~tasks~items = 1
r = run("claude-code"); call feed r, c; call feed r, answer("u1", '"{\"task\":\"K1\",\"steps\":[],\"waitingPlan\":\"r1\"}"'); call ok "TP09 a plan waits", r~planWaits; call feed r, answer("u1", '"{\"task\":\"K1\",\"steps\":[],\"waitingPlan\":\"r1 (the person said no)\"}"'); call ok "TP09 after a no it does not", \r~planWaits
r = run("codex"); call feed r, '{"type":"item.completed","item":{"type":"mcp_tool_call","server":"tasks","tool":"task_submit","arguments":{},"result":{"content":[],"structured_content":{"task":"K2","step":"S1","state":"FAILED"}}}}'; call ok "TP09 Codex", r~verdicts["K2 S1"] == "FAILED"
r = run("codex"); call feed r, '{"type":"item.completed","item":{"type":"mcp_tool_call","server":"tasks","tool":"bench_state","arguments":{},"result":{"content":[],"structured_content":{"task":"K2","step":"S1","state":"PASSED"}}}}'; call ok "TP09 what a program prints on the bench is no verdict", r~verdicts~items = 0
/* the switch */
tmp = SysTempFileName("/tmp/desk-tk-?????"); call SysMkDir tmp; call teach tmp"/t", '"name":"task.show"'; call teach tmp"/none", '"name":"rules.call"'
r = .DeskReach~new(tmp"/t", .false, .false, .array~new, .false, "desk-1", .false, .false, .true); y = r~settle; w = r~apply("claude-code", .array~of("claude"))~makeString("L", " ")
call ok "TP08 on: at most 100 calls, and no tool that seals", y == "" & r~tasks & w~pos('bench.close","--calls","100"') > 0 & w~pos("approv") = 0 & w~pos("seal") = 0, y w
r = .DeskReach~new(tmp"/none", .false, .false, .array~new, .false, "desk-1", .false, .false, .true); y = r~settle; call ok "TP11 not offered", \r~tasks & y~pos("without tasks.") > 0, y
call ok "TP08 off at the start", \.DeskReach~new~tasks & \.DeskConversation~new~tasks
t = told(.true, .false); u = told(.true, .true); call ok "TP10 what the agent is told", t~pos("say shortly what the tests would not catch, and stop") > 0 & t~pos("Never say that something passed unless its answer says so") > 0 & t~pos("branches_choose") = 0 & u~pos("branches_choose gave goes over") > 0 & told(.false, .true)~pos("task_") = 0, t~right(900)
st = .DeskStore~new(tmp"/home"); c = .DeskConversation~new("/x"); c~tasks = .true; c~add(.DeskEntry~new("TASKS", "K1|K1 S1 PASSED")); x = st~save(c); e = st~load(c~id); call ok "kept with the conversation", e~tasks & \e~browser & e~entries[1]~text == "K1|K1 S1 PASSED"
address system "rm -rf '"tmp"'"
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
run: procedure
  use arg id; x = .DeskRun~new(.DeskAgents~new, .AgentJob~new("the task", "", "", "ASK"), .array~new, .nil)
  x~agentIdNow = id; r = .DeskReach~new; r~tasks = .true; x~reach = r; return x
feed: procedure
  use arg r, line; r~gotLine(.Mute~new, "OUT", line); return
answer: procedure
  use arg id, content; return '{"type":"user","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"' || id || '","content":' || content || '}]}}'
told: procedure
  use arg on, br; r = .DeskReach~new; r~tasks = on; r~branches = br; x = .DeskRun~new(.DeskAgents~new, .AgentJob~new("the task", "", "", "ASK"), .array~new, .nil); x~workIn = "/w"; x~rules = ""; x~reach = r; x~agentIdNow = "claude-code"; return x~prompt
teach: procedure
  parse arg file, offers
  call charout file, "#!/bin/sh" || "0a"x || 'case "$1" in version) echo "cornerman_teach_client 0.1-dev19";; *) cat >/dev/null; echo ' || "'"offers"'" || ";; esac" || "0a"x; call charout file
  address system "chmod 700 '"file"'"; return
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || x~title || "|" || x~text || "0a"x; end; return t
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
way: procedure; use arg b, id; do x over b~blocks; if x~kind == "WAY" & x~title == id then return x; end; return .DeskBlock~new("WAY", "(none)")
block: procedure; use arg b, title; do x over b~blocks; if x~title == title then return x; end; return .DeskBlock~new("WAY", "(none)")
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(700)~strip; end
  return
::class App
::attribute decisions
::attribute p
::class Mute
::method unknown; return .nil
::method read; return .nil
::class Service subclass DeskService
::attribute a
::attribute next
::attribute asked
::attribute hold
::attribute tag
::attribute state
::method init; self~init:super(arg(1), "/nonexistent", "https://corner.example"); self~asked = ""; self~hold = .false; self~next = ""
::method answerOf; use arg name; return self~answer(.array~of(linein(.rec || name".json", 1)), 2)
::method ask unguarded
  use arg tag, calls
  self~tag = tag; self~asked = strip(self~asked calls[1][1])
  if self~hold then return
  x = self~a~p~came(tag, .array~of(self~answerOf(self~next)))
::requires "DeskAgents.cls"
::requires "DeskStore.cls"
::requires "DeskDecisions.cls"
::requires "DeskTasks.cls"

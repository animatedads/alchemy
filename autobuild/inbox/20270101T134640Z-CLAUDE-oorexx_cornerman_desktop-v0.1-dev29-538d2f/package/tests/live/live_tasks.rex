/* live_tasks.rex -- TP01-TP11 (REQ-00015759) with a REAL agent program, the real Teach bridge, a real Cornerman core dev42 with the real
 * plugin task (engine ChatGPT), the real bench in Cornerman's plugin host and the real C interpreter. The model is a stand-in and thinks nothing.
 * rexx live_tasks.rex AGENT TEACH SCRIPT LOG NODEWORK PORT      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 Dec 2026. */
parse arg agent teach script log node port .
.local~bad = 0; .local~n = 0; .local~home = value("HOME", , "ENVIRONMENT"); .local~l.teach = teach; .local~l.script = script; .local~l.log = log; .local~l.agent = agent
here = filespec("location", .context~package~name); q = '"'; nl = "0a"x
if value("WITHOUT", , "ENVIRONMENT") \== "" then do
  r = go('[".*task_list",{}]'); call ok "TP11 no such plugin: given up, said, and it answered", \r~reach~tasks & r~without~pos("without tasks") > 0 & r~state == "DONE" & whole(log)~pos("mcp__tasks") = 0, r~without r~state
  say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
end
call SysMkDir .home"/deskhome"
app = .TestApp~new; sv = .DeskService~new(teach, .home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState
page = .DeskTasks~new(app, sv); app~p = page; app~decisions = .DeskDecisions~new(app, sv)
plan = '{"title":"Double' random(10000, 99999)'","scope":"Doubles a number.","steps":[{"id":"S1","text":"Read a digit and print its double.","engine":"c","attempts":2,"tests":[{"input":"4\n","expect":"8"},{"input":"0\n","expect":"0"}]},{"id":"S2","text":"Print done.","engine":"c","after":["S1"],"attempts":1,"tests":[{"expect":"done"}]}]}'
title = plan~substr(11, 12)
/* the plan */
r = go('[".*bench_engines",{}],[".*task_propose",{"plan":' || quoted(plan) || '}]'); all = whole(log); s = .Local~heard~steps; first = linein(log); call stream log, "C", "CLOSE"
call ok "TP08 the tools of tasks and bench are there in the first turn, none that seals, nothing else", first~pos("task_propose") > 0 & first~pos("bench_why") > 0 & first~pos("approv") = 0 & first~pos("seal") = 0 & first~pos("mcp__browser") = 0, first~left(900)
call ok "TP08 steps in plain words", s~hasItem("Proposes a plan with tests") & s~hasItem("Asks which languages the bench runs"), s~makeString("L", " | ")
call ok "TP09 a plan waits, and there is no verdict", r~planWaits & r~tasks~items = 1 & r~verdicts~items = 0 & \r~waits, r~planWaits r~tasks~makeString("L", " ") all~right(600)
id = r~tasks[1]; page~open(id); t = look(page)
call ok "TP05 the page: it waits, with the way to /approvals, and shows the steps", t~pos("A plan waits for your yes or no") > 0 & acts(page)~hasItem("page approvals") & way(page, "S1")~text == "Read a digit and print its double." & way(page, "S2")~lead == "C. After S1", t
x = person(here, node, port, "yes" id"_"); call ok "    (the person says yes at Cornerman)", x~pos("The plan of" id "is sealed") > 0, x~right(300)
/* a wrong program: right for 4, wrong for 0 */
head = '#include <stdio.h>' || nl || 'int main(void){ int c = getchar() - 48; '
r = go('[".*task_show",{"task":"' || id || '"}],[".*task_claim",{"task":"' || id || '","step":"S1"}],[".*task_submit",{"task":"' || id || '","step":"S1","attempt":"@ATTEMPT","fence":"@FENCE","program":' || quoted(head || 'printf("%d\n", c + 4); return 0; }') || '}]')
call ok "TP09 Cornerman's verdict, not the agent's", r~verdicts[id "S1"] == "FAILED" & \r~planWaits, r~verdicts[id "S1"] whole(log)~right(900)
page~task = id; t = look(page); k = way(page, "S1")
call ok "TP02 TP03 the step failed, once of twice, with the test and the reason", k~state == "failed" & k~words~pos("1 of 2 attempts used.") = 1 & k~words~pos("Test 2 did not pass:") > 0 & k~words~pos("Test 1") = 0, k~state k~words
/* a right one, then a step that is closed */
r = go('[".*task_claim",{"task":"' || id || '","step":"S1"}],[".*task_submit",{"task":"' || id || '","step":"S1","attempt":"@ATTEMPT","fence":"@FENCE","program":' || quoted(head || 'printf("%d\n", c * 2); return 0; }') || '}],[".*task_claim",{"task":"' || id || '","step":"S2"}],[".*task_submit",{"task":"' || id || '","step":"S2","attempt":"@ATTEMPT","fence":"@FENCE","program":' || quoted('#include <stdio.h>' || nl || 'int main(void){ printf("dine\n"); return 0; }') || '}]')
call ok "TP09 both verdicts of one answer", r~verdicts[id "S1"] == "PASSED" & r~verdicts[id "S2"] == "FAILED", r~verdicts[id "S1"] r~verdicts[id "S2"] whole(log)~right(900)
t = look(page); call ok "TP02 passed, and closed", way(page, "S1")~state == "passed" & way(page, "S1")~tone == "green" & way(page, "S2")~state == "closed" & way(page, "S2")~tone == "red" & t~pos("Needs a new plan") > 0, t
page~act("tests"); t = textOf(page); call ok "TP04 the tests, whole", t~pos("|4" || nl) > 0 & t~pos("|8" || nl) > 0 & t~pos("|done" || nl) > 0, t
call ok "TP06 no word for agents, no fence, no attempt number", t~pos("task.") = 0 & t~pos("Claim") = 0 & t~pos("branches.show") = 0 & t~pos("fence") = 0, t
page~act("list"); call until page; t = textOf(page); call ok "TP01 in the list", t~pos(title) > 0 & stateOf(page, title) == "needs a new plan", title "|" t
/* DV08: a program in RPG IV that a CL driver calls (task dev2). The job is that of the task plugin's own test, by the Cornerman chat */
if value("RPG", , "ENVIRONMENT") \== "" then do
  drv = "/* CRTCLPGM: TEST */"nl"PGM"nl"DCL VAR(&AMT) TYPE(*DEC) LEN(9 2) VALUE(@A)"nl"DCL VAR(&CLS) TYPE(*CHAR) LEN(1) VALUE('A')"nl"DCL VAR(&NET) TYPE(*DEC) LEN(9 2) VALUE(0)"nl"DCL VAR(&TXT) TYPE(*CHAR) LEN(12)"nl"CALL PGM(DISCOUNT) PARM(&AMT &CLS &NET)"nl"CHGVAR VAR(&TXT) VALUE(&NET)"nl"SNDPGMMSG MSG('NET' *BCAT &TXT)"nl"ENDPGM"nl
  rpg = "/* CRTBNDRPG: DISCOUNT */"nl"     D Amount          S              9P 2"nl"     D Class           S              1A"nl"     D Net             S              9P 2"nl"     C     *ENTRY        PLIST"nl"     C                   PARM                    Amount"nl"     C                   PARM                    Class"nl"     C                   PARM                    Net"nl
  rpg = rpg || "     C                   SELECT"nl"     C                   WHEN      Class = 'A' AND Amount >= 1000"nl"     C                   EVAL(H)   Net = Amount * 0.90"nl"     C                   WHEN      Class = 'A'"nl"     C                   EVAL(H)   Net = Amount * 0.95"nl"     C                   OTHER"nl"     C                   EVAL      Net = Amount"nl"     C                   ENDSL"nl"     C                   EVAL      *INLR = *ON"nl
  tt = "Discount" random(10000, 99999)
  plan = '{"title":"' || tt || '","scope":"The discount of an invoice.","steps":[{"id":"S1","text":"Program DISCOUNT with amount, class and net.","engine":"asm-ibm-rpgle","attempts":3,"tests":[{"driver":' || quoted(drv~changeStr("@A", "1500.00")) || ',"expect":"NET 000001350.00"},{"driver":' || quoted(drv~changeStr("@A", "1000.00")) || ',"expect":"NET 000000900.00"}]}]}'
  r = go('[".*task_propose",{"plan":' || quoted(plan) || '}]'); id = "?"; if r~tasks~items > 0 then id = r~tasks[1]
  page~tests = .false; page~act("list"); call until page; page~act("open" id); call until page; page~act("tests"); t = textOf(page)
  call ok "DV01 before the yes: both drivers, whole", t~pos("Test 1 of S1: this driver calls the program.") > 0 & t~pos(drv~changeStr("@A", "1500.00")~strip("T", nl)) > 0 & t~pos(drv~changeStr("@A", "1000.00")~strip("T", nl)) > 0, t whole(log)~right(700)
  call ok "DV03 its language", way(page, "S1")~lead == "RPG IV", way(page, "S1")~lead
  x = person(here, node, port, "yes" id"_"); call ok "    (the person says yes at Cornerman)", x~pos("The plan of" id "is sealed") > 0, x~right(300)
  submit = '[".*task_claim",{"task":"' || id || '","step":"S1"}],[".*task_submit",{"task":"' || id || '","step":"S1","attempt":"@ATTEMPT","fence":"@FENCE","program":'
  r = go(submit || quoted(rpg~changeStr(">= 1000", "> 1000")) || '}]'); t = look(page); k = way(page, "S1")
  call ok "DV08 > in place of >=: the second test fails", r~verdicts[id "S1"] == "FAILED" & k~words~pos("Test 2 did not pass:") > 0 & k~words~pos("Test 1") = 0 & t~pos("test partition") = 0, k~words whole(log)~right(900)
  r = go(submit || quoted(rpg) || '}]'); t = look(page)
  call ok "DV08 DV04 the sound one passes, and what that means", r~verdicts[id "S1"] == "PASSED" & way(page, "S1")~state == "passed" & t~pos("Run it on a test partition") > 0, t whole(log)~right(900)
end
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
go: procedure                           -- one answer of the agent, with a script for its model
  use arg calls
  call SysFileDelete .l.log; s = .stream~new(.l.script); s~open("write replace"); s~lineout("[" || calls || "]"); s~close
  l = .Heard~new; .local~heard = l
  r = .DeskAgents~new~askIn("Go on.", "", .home"/work", "", .l.agent, l, .DeskReach~new(.l.teach, .false, .false, .array~new, .false, "desk-1", .false, .false, .true))
  do 1500 while l~over == 0; call SysSleep 0.1; end
  a = ""; if r~outcome \== .nil then a = r~outcome["ANSWER"]
  if r~state \== "DONE" | a~pos("stand-in answer") = 0 then call ok "the answer itself arrives", .false, r~state "[" || a || "]"      -- dev17 lost it once, and no test saw it
  return r
look: procedure; use arg p; p~enter; call until p; return textOf(p)
until: procedure; use arg p; do 600 while p~busy \== ""; call SysSleep 0.1; end; return
quoted: procedure; parse arg t; return '"' || t~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0a"x, "\n") || '"'
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || x~title || "|" || x~text || "0a"x; end; return t
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
way: procedure; use arg b, id; do x over b~blocks; if x~kind == "WAY" & x~title == id then return x; end; return .DeskBlock~new("WAY", "(none)")
stateOf: procedure; use arg b, title; do x over b~blocks; if x~title == title then return x~state; end; return ""
person: procedure
  use arg here, node, port, what; o = .array~new
  address system "sh '"here"person_answers.sh' '"node"'" port what with output using (o)
  return o~makeString("L", " ")
whole: procedure; use arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class TestApp
::attribute p
::attribute decisions
::attribute faults
::method init; self~faults = .array~new
::method serviceCame unguarded; use arg tag, a; x = self~p~came(tag, a)
::method serviceChanged unguarded
::method usageCame unguarded
::method wentWrong unguarded; use arg o; self~faults~append(o~program o~position o~message)
::class Heard
::attribute steps
::attribute over
::method init; self~steps = .array~new; self~over = 0
::method agentLine unguarded; use arg run, text; self~steps~append(text)
::method agentEnded unguarded; use arg run; self~over = 1
::requires "DeskAgents.cls"
::requires "DeskStore.cls"
::requires "DeskDecisions.cls"
::requires "DeskTasks.cls"

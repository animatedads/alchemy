/* live_branches.rex -- BW01, BW02, BW05-BW08 (REQ-00015413) with a REAL agent program, the real Teach bridge, a real Cornerman core
 * and the real branches plugin. The model is a stand-in: it calls what the script says and thinks nothing.
 * rexx live_branches.rex AGENT TEACH SCRIPT LOG NODEWORK PORT      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
parse arg agent teach script log node port .
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); without = value("WITHOUT", , "ENVIRONMENT") \== ""
call SysMkDir home"/deskhome"; call SysFileDelete log
app = .TestApp~new; sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState
b = .DeskBranches~new(app, sv); app~b = b; app~decisions = .DeskDecisions~new(app, sv)
b~enter; call until b
if \without then do                      -- the number that the next book gets, and an idea that no book has yet
  idea = "Live test" agent time("S") || random(1000, 9999)
  x = sv~askNow(.array~of(.array~of("branches.start", args("idea", idea)))); id = x[1]["DATA"]["book"]~string
end
else do; idea = "none"; id = "T1"; end
u = .array~new
u~append('[".*branches_start",{"idea":"' || idea || '"}]')
u~append('[".*branches_add",{"book":"' || id || '","what":"plan","text":"the short way","agent":"stand-in"}]')
u~append('[".*branches_add",{"book":"' || id || '","what":"plan","text":"the long way","agent":"stand-in"}]')
u~append('[".*branches_add",{"book":"' || id || '","what":"blocker","under":"P1","text":"the bridge is closed","basis":"TESTED","source":"went there","agent":"stand-in"}]')
u~append('[".*branches_show",{"book":"' || id || '","all":true}]')
u~append('[".*branches_forget",{"book":"' || id || '","idea":"' || idea || '"}]')
s = .stream~new(script); s~open("write replace"); s~lineout("[" || u~makeString("L", ",") || "]"); s~close
c = .DeskConversation~new(home"/work", agent); c~branches = .true
r = .DeskReach~new(teach, .false, .false, .array~new, .false, "desk-1", c~branches)
l = .Heard~new; run = .DeskAgents~new~askIn("Which way?", "", home"/work", "", agent, l, r)
do 900 while l~over == 0; call SysSleep 0.1; end
say "    " l~steps~makeString("L", " | ")~left(900)~strip
all = whole(log)
if without then do
  call ok "BW08 no such plugin: given up, said, and it answered", \r~branches & run~without~pos("without thought branches") > 0 & run~state == "DONE" & all~pos("mcp__branches") = 0 & \run~branched, run~without run~state
  call ok "BW08 the page says it", b~said~pos("does not have thought branches yet") > 0, b~said
  say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
end
call ok "BW06 its tools are there in the first turn", linein(log)~pos("branches_show") > 0; call stream log, "C", "CLOSE"
call ok "BW06 forget is not among them, nor decisions, lessons, Sleeper Hold", all~pos('branches_forget"') + all~pos("|branches_forget") + all~pos("mcp__decisions") + all~pos("mcp__lessons") + all~pos("mcp__hold") = 0
call ok "BW07 each use is a step in plain words", l~steps~hasItem("Opens thought branches for an idea") & l~steps~hasItem("Notes something in the thought branches") & l~steps~hasItem("Looks at your thought branches"), l~steps~makeString("L", " | ")
call ok "BW07 the app knows which book", run~branched & run~books~items = 1 & run~books[1] == id, run~branched run~books~makeString("L", " ")
b~act("list"); call until b; call ok "BW01 the book is in the person's list", pos("|" || idea || "|", textOf(b)) > 0, textOf(b)
b~act("open" id); call until b; w = ""
do x over b~blocks; if x~kind == "WAY" then w = w x~depth || x~title x~state "(" || x~words || ")"; end
call ok "BW02 its tree, and it was not deleted by the agent", w == " 1P1 blocked (B1 the bridge is closed) 1P2 open ()", w
b~act("delete"); b~act("deleteyes"); do 20 until b~busy == ""; call SysSleep .5; end
call ok "BW05 deleted by the person", b~said == "It is deleted." & pos(idea, textOf(b)) = 0, b~said
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
until: procedure; use arg b; do 300 while b~busy \== ""; call SysSleep 0.1; end; return
args: procedure; d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end; return d
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; end; return t
whole: procedure; use arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(700)~strip; end
  return
::class TestApp
::attribute b
::attribute decisions
::attribute faults
::method init; self~faults = .array~new
::method serviceCame unguarded; use arg tag, a; x = self~b~came(tag, a)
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
::requires "DeskBranches.cls"

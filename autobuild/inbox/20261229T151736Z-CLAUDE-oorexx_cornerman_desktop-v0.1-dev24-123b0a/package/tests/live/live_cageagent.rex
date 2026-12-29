/* live_cageagent.rex -- DG10 with a REAL agent program, the real Teach bridge, core and cage plugin. The model is a stand-in.
 * rexx live_cageagent.rex AGENT TEACH SCRIPT LOG NODEWORK PORT      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg agent teach script log node port .
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); nl = "0a"x; g = "s" || time("S") || random(100, 999); e = "ask" || g
call SysMkDir home"/deskhome"; call SysFileDelete log
app = .TestApp~new; sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState; app~service = sv
u = .array~new; u~append('[".*cage_kinds",{}]'); u~append('[".*cage_open",{"from":"pair"}]'); u~append('[".*cage_designs",{}]'); u~append('[".*cage_delete",{"design":"d1"}]')
s = .stream~new(script); s~open("write replace"); s~lineout("[" || u~makeString("L", ",") || "]"); s~close
r = .DeskReach~new(teach, .false, .false, .array~new, .false, "desk-1", .false, .false, .false, .false, .true)
l = .Heard~new; run = .DeskAgents~new~askIn("Build a network.", "", home"/work", "", agent, l, r)
do 900 while l~over == 0; call SysSleep 0.1; end
all = whole(log); st = l~steps~makeString("L", " | "); say "    " st~left(700)~strip
call ok "DG10 it may build", r~cage & run~without == "" & l~steps~hasItem("Looks at your networks") & l~steps~hasItem("Draws the network"), st run~without
call ok "DG10 it is given no tool that deletes a network", all~pos('cage_delete"') + all~pos("|cage_delete|") = 0
x = sv~askNow(.array~of(.array~of("cage.designs", .directory~new))); call ok "DG10 the person sees its network", x[1]["DATA"]["designs"]~items > 0
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
until: procedure; use arg e; do 400 while e~data~isA(.directory); if \e~data["ASKING"] then leave; call SysSleep 0.05; end; return
groups: procedure; use arg sv, g; x = sv~askNow(.array~of(.array~of("rules.groups", args("group", g)))); if \x[1]["OK"] then return ""; return .JSON~new~toJSON(x[1]["DATA"])
args: procedure; d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end; return d
whole: procedure; use arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class TestApp
::attribute p
::attribute talk
::attribute service
::attribute faults
::method init; self~faults = .array~new
::method keep unguarded; use arg c
::method serviceCame unguarded; use arg tag, a; signal on syntax; self~p~came(tag~word(2), tag~word(4), self~talk, a); return
syntax: self~faults~append(condition("O")~program condition("O")~position condition("O")~message); return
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
::requires "DeskPut.cls"
::requires "DeskChanges.cls"
::requires "DeskStore.cls"

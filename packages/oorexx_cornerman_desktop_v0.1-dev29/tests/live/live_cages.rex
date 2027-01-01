/* live_cages.rex -- DG01-DG09, DG11: a person at the page Cages, with the real Teach bridge, a real Cornerman core, the real cage plugin
 * in a host of its own, its keeper, and real networks. rexx live_cages.rex TEACH PORT [WITHOUT]
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg teach port without .
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); nl = "0a"x
call SysMkDir home"/deskhome"
app = .TestApp~new; sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState; c = .DeskCages~new(app, sv); app~c = c
c~enter; call until c
if without \== "" then do; call ok "DG11 no plugin: said, and nothing breaks", textOf(c)~pos("does not have the plugin for Steel Cage") > 0 & app~faults~items = 0, textOf(c); say .local~n "checks," .local~bad "failed"; exit .local~bad > 0; end
call ok "DG01 the ways to begin", acts(c)~hasItem("c new pair") & acts(c)~hasItem("c new empty") & acts(c)~hasItem("c paste"), textOf(c)
/* draw */
c~act("new empty"); call until c; call ok "DG01 an empty one", c~view == "NET" & c~id2 \== "", c~said; mine = c~id2
call ok "DG03 the palette of the plugin; what is not ready says why", acts(c)~hasItem("c kind linux") & \acts(c)~hasItem("c kind os3xx") & textOf(c)~pos("Not yet. Mainframe") > 0, textOf(c)
c~act("kind switch"); call until c; c~act("kind switch"); call until c; call ok "DG03 one choice: placed at once", c~net["things"]~items = 2, c~said
c~act("kind as400"); call ok "DG03 several: asked which, and as a pair", acts(c)~hasItem("c place as400 1") & acts(c)~hasItem("c place as400 1 PAIR") & c~net["things"]~items = 2; c~act("place as400 1 PAIR"); call until c
call ok "DG03 a pair, with a shared address", c~net["things"]~items = 4 & textOf2(c)~pos("partner") > 0, c~said; as = names(c, "as400"); sw = names(c, "switch")
c~act("kind terminal"); call until c; c~act("kind linux"); c~act("place linux 1"); call until c; call ok "DG03 a terminal and a computer", c~net["things"]~items = 6, c~said; li = names(c, "linux")[1]; te = names(c, "terminal")[1]
b = c~board; call ok "DG02 the board has what Cornerman gave", b~rows~items = 6 & c~net["cables"]~items >= 4
c~act("moved" li "610 410"); call until c; call ok "DG03 dragged: kept at Cornerman", c~thing(li)["x"] = 610 & c~thing(li)["y"] = 410, c~said
old = cableOf(c, li); other = sw[1]; if old == other then other = sw[2]; call ok "DG04 a machine that is clicked", textOf(c)~pos("|"li"|") > 0 & acts(c)~hasItem("c wire" li other) & \acts(c)~hasItem("c wire" li old), acts(c)~makeString("L", "|")
c~act("wire" li other); call until c; call ok "DG04 another cable", cableOf(c, li) == other, c~said
c~act("edit" li); call ok "DG04 its fields in the box", app~box~pos("name:" li) = 1 & app~box~pos("address: 10.") > 0, app~box
c~pressed("name: WEB" || nl || "address: 10.0.10.400"); call until c; call ok "DG04 refused in the plugin's words", c~said \== "" & c~thing("WEB") == .nil & c~thing(li) \== .nil, c~said
c~pressed("name: WEB" || nl || "address: 10.0.10.44"); call until c; call ok "DG04 changed; the picked one goes with its new name", c~thing("WEB")["address"] == "10.0.10.44" & c~pick == "thing WEB", c~said c~pick
c~act("remove WEB"); call ok "DG04 removing asks first", c~busy == "" & textOf(c)~pos("Remove WEB?") > 0; c~act("net"); c~act("remove WEB"); call ok "DG04 and again after a no", c~busy == "" & c~thing("WEB") \== .nil; c~act("remove WEB"); call until c; call ok "DG04 removed", c~thing("WEB") == .nil; c~act("undo"); call until c; call ok "DG04 undone", c~thing("WEB") \== .nil, c~said
c~act("text"); call until c; t = app~box; call ok "DG05 the text", t~pos("switch") > 0 & c~boxHeight > 200, t; c~pressed(t || nl || "linux BAD 10.0.10"); call until c; call ok "DG05 a refusal names the line", c~said~caselessPos("line 18") = 1 & c~view == "TEXT", c~said
c~pressed(t || nl || "mac MACBOOK 10.0.10.77 vlan 10 port" sw[1] || ":9 macOS 15 with zsh."); call until c; call ok "DG05 put in", c~thing("MACBOOK") \== .nil & c~view == "NET", c~said
/* run */
c~act("at WEB"); call ok "DG06 nothing to work at while it is off", c~boxHeight = 0 & textOf(c)~pos("Switch the network on first") > 0; c~act("net")
c~act("start"); call time "R"; do 90 while c~runs \== "UP" & c~runs \== "FAILED"; call SysSleep .5; end; call ok "DG06 it stands, after" time("E")~format(, 1) "s, without being asked", c~runs == "UP", c~said c~runs
call ok "DG06 a running one cannot be dragged", \c~mayMove
c~act("at WEB"); app~box = ""; c~pressed("hostname; echo hello | tr a-z A-Z"); call until c; t = textOf(c); call ok "DG07 a shell", t~pos("HELLO") > 0 & app~box == "", t; c~pressed("ping -c 1 10.0.10.77"); call until c; t = textOf(c); call ok "DG07 what it showed stays, and one machine reaches another", t~pos("HELLO") > 0 & t~pos("1 received") > 0, t
c~act("net"); c~act("at" sw[1]); call ok "DG07 what one can try", acts(c)~hasItem("c try show vlan brief"); c~act("try show vlan brief"); call until c; call ok "DG07 a switch", textOf(c)~pos("active") > 0, textOf(c); c~act("net"); c~act("at WEB"); call ok "DG07 each machine keeps its own", textOf(c)~pos("HELLO") > 0
c~act("net"); c~act("at" as[1]); c~pressed("DSPCLUINF"); call until c; call ok "DG07 CL at an AS/400 of the pair", textOf(c)~pos("ACTIVE") > 0, textOf(c)
c~act("net"); c~act("at" te); call until c; call ok "DG08 a terminal asks which system", acts(c)~hasItem("c connect" as[1]) & c~boxHeight = 0, textOf(c)
c~act("connect" as[1]); call until c; call ok "DG08 the sign-on screen, its fields in the box", rowsOf(c)~pos("Sign On") > 0 & app~box~pos("1 User:") = 1 & app~box~pos("2 Password (hidden):") > 0, app~box
app~box = app~box~changeStr("1 User:", "1 User: QSECOFR")~changeStr("(hidden):", "(hidden): SESAME"); f = c~typedFields(app~box); call ok "DG08 only what was written is typed", f~items = 2, f~items; c~pressed(app~box); call until c; t = rowsOf(c); do 3 while t~pos("===>") = 0; c~pressed(app~box); call until c; t = rowsOf(c); end
call ok "DG08 signed on", t~pos("===>") > 0, t; say t~substr(1, 81)
c~act("key F3"); call until c; call ok "DG08 a function key", c~screen \== .nil & c~said == "", c~said
/* break */
c~act("net"); cb = ""; do x over c~net["cables"]; if x["from"] == as[1] then cb = x["cable"]; end; c~act("cable" cb); call ok "DG09 a cable that is clicked", acts(c)~hasItem("c cut" cb), textOf(c)
c~act("cut" cb); call until c; call ok "DG09 cut", c~cableState(cb) \== "" & acts(c)~hasItem("c mend" cb), c~said; c~act("mend" cb); call until c; call ok "DG09 mended", c~cableState(cb) == "", c~said
c~act("off" as[1]); call until c; call ok "DG09 no power", c~isOff(as[1]), c~said; c~act("pick" as[1]); call ok "DG09 it can be given back", acts(c)~hasItem("c on" as[1]) & \acts(c)~hasItem("c at" as[1])
c~act("back 1"); call settle c; call ok "DG09 one step back: it has power again", \c~isOff(as[1]) & c~runs == "UP", c~said c~runs
c~act("back"); call ok "DG09 all asks first", c~busy == "" & textOf(c)~pos("Wind") + acts(c)~items > 0 & c~state["steps"]~items > 0; c~act("back"); call settle c; call ok "DG09 all wound back", c~state["steps"]~items = 0 & c~output["WEB"] == .nil, c~said
c~act("stop"); call ok "DG06 switching off asks first", c~busy == "" & c~runs == "UP"; c~act("stop"); call until c; call ok "DG06 off; the drawing stays", c~runs == "OFF" & c~net["things"]~items = 7, c~said
c~act("delete"); c~act("net"); c~act("delete"); call ok "DG01 deleting asks first, each time", c~busy == ""; c~act("delete"); call settle c; call ok "DG01 deleted", c~view == "LIST" & \acts(c)~hasItem("c open" mine), c~said
c~act("paste"); c~pressed("switch A" || nl || "vlan 10 X" || nl || "linux L 10.0.10.5 vlan 10 port A:1 Debian 12 with bash."); call until c; call ok "DG01 from the text of a model", c~view == "NET" & c~net["things"]~items = 2, c~said; c~act("delete"); c~act("delete"); call settle c
c~act("open d99"); call until c; call ok "one that is not there", c~said~pos("no design") > 0, c~said
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
until: procedure; use arg c; do 1200 while c~busy \== ""; call SysSleep 0.05; end; return
settle: procedure; use arg c; do 90; call until c; if c~runs \== "STARTING" then leave; call SysSleep .3; end; return
names: procedure; use arg c, k; o = .array~new; do x over c~net["things"]; if x["kind"]~string == k then o~append(x["name"]~string); end; return o
cableOf: procedure; use arg c, n; do x over c~net["cables"]; if x["from"]~string == n then return x["to"]~string; end; return ""
rowsOf: procedure; use arg c; if c~screen == .nil then return ""; return c~screen["rows"]~makeString("L", "0a"x)
textOf2: procedure; use arg c; return .JSON~new~toJSON(c~net)
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; end; return t
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(1000)~strip; end
  return
::class TestApp
::attribute c
::attribute box
::attribute faults
::method init; self~faults = .array~new; self~box = ""
::method boxText unguarded; return self~box
::method fillBox unguarded; use arg t, atEnd = .false; self~box = t
::method serviceCame unguarded; use arg tag, a; signal on syntax; x = self~c~came(tag, a); return
syntax: self~faults~append(condition("O")~program condition("O")~position condition("O")~message); return
::method serviceChanged unguarded
::method usageCame unguarded
::method wentWrong unguarded; use arg o; self~faults~append(o~program o~position o~message)
::requires "DeskCages.cls"

/* unit_cages.rex -- the page Cages with no window and no network (DG01-DG11, REQ-00016983). recorded/cage.json was taken on 29 Dec 2026 from the
 * real plugin cage v0.1-dev2. The way against real networks is live/live_cages.rex. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse source . . me; here = filespec("location", me); .local~n = 0; .local~bad = 0; nl = "0a"x
s = .stream~new(here"recorded/cage.json"); s~open("read"); rec = .JSON~new~fromJSON(s~charIn(1, s~chars)); s~close
app = .App~new; sv = .Service~new(rec); sv~app = app; c = .DeskCages~new(app, sv); app~c = c; W = "cage.delete cage.remove cage.stop cage.rewind"
sv~state = "OUT"; c~enter; c~act("new pair"); call ok "signed out: nothing is asked", sv~asked~items = 0 & acts(c)~hasItem("mode DECIDE"); sv~state = "IN"
c~enter; c~act("open d1"); call ok "DG02 opened", c~view == "NET" & c~board~rows~items = 5
do v over "stop delete back"~makeArray(" ") ; c~act(v); end; c~act("remove NODEA"); call ok "nothing is lost at the first press, nor when another button came between", sv~count(W) = 0
c~act("remove NODEA"); call ok "DG04 the second press of the same", sv~count("cage.remove") = 1 & sv~last("cage.remove")["name"] == "NODEA"
c~act("moved CLERK 12 34"); call ok "DG03 a drag is two changes, one after the other", sv~count("cage.change") = 2 & sv~last("cage.change")["field"] == "y"
sv~refuse = "cage.change"; c~act("moved CLERK 12 34"); call ok "a refused change ends those behind it", sv~count("cage.change") = 3 & c~said == "no such place"; sv~refuse = ""
n = sv~asked~items; c~act("edit CLERK"); c~pressed(app~box); call ok "DG04 nothing changed: nothing is sent", sv~asked~items = n & c~editing == ""
c~act("edit CLERK"); c~pressed("name: DESK" || nl || "address: 10.0.10.31"); call ok "DG04 the address first, then the name", sv~last("cage.change")["field"] == "name" & sv~asked[sv~asked~items - 1][2]["name"] == "CLERK"
p = c~freePlace(.true); q = c~freePlace(.false); call ok "DG03 a free place: switches above, the rest below, on nothing that stands there", p[2] = 60 & q[2] >= 250 & clear(c, p) & clear(c, q), p[1] p[2] q[1] q[2]
c~act("kind as400"); call ok "DG03 a pair only where the plugin makes one", acts(c)~hasItem("c place as400 1 PAIR"); c~act("kind linux"); call ok "and not for a computer", \acts(c)~hasItem("c place linux 1 PAIR") & acts(c)~hasItem("c place linux 5")
c~act("place linux 3"); call ok "DG03 the words of the choice", sv~last("cage.place")["words"]~string~pos("openSUSE") = 1 & sv~last("cage.place")["pair"] == .nil
/* running */
sv~run = "STARTING"; c~act("start"); call ok "DG06 it asks again by itself", c~busy \== ""; sv~run = "UP"; call SysSleep 2; call ok "DG06 until it stands", c~runs == "UP" & c~busy == "", c~runs c~busy
call ok "DG06 no palette and no drag while it runs", \acts(c)~hasItem("c kind linux") & \c~mayMove; c~act("at NODEA"); call ok "DG07 a box at a console", c~boxHeight = 118
sv~text = "x"~copies(20000); do 3; c~pressed("a"); end; call ok "DG07 what is kept of a console has a limit", c~output["NODEA"]~length <= c~MOST_SHOWN & c~output["NODEA"]~length > 15000, c~output["NODEA"]~length
f = "SESAME-X"; c~act("net"); c~act("at CLERK"); c~act("connect NODEA"); call ok "DG08 fields as lines, the hidden one said", app~box == "1 User: old" || nl || "2 Password (hidden): ", app~box
t = c~typedFields("1 User: old" || nl || "2 Password (hidden): a:b" || nl || "9 X: y" || nl || "junk" || nl || "0 : z"); call ok "DG08 only what is new, with a colon in it", t~items = 1 & t[1]["text"]~string == "a:b" & t[1]["row"] = 9, t~items
t = c~typedFields("1 User:" || nl || "2 Password (hidden):"); call ok "DG08 an emptied field is typed empty", t~items = 1 & t[1]["text"]~string == ""
c~act("key F3"); call ok "DG08 a key", sv~last("cage.key")["key"] == "F3"
sv~refuse = "cage.type"; sv~code = "CONFLICT"; c~act("net"); c~act("at NODEA"); c~pressed("x"); call ok "DG06 it was switched off meanwhile: said and shown", c~runs == "OFF" & textOf(c)~pos("Switch the network on first") > 0, c~runs; sv~refuse = ""
/* text */
c~act("text"); call ok "DG05 the text", app~box~pos("switch LEFT") > 0; sv~refuse = "cage.write"; app~box = "mine"; c~pressed("mine"); call ok "DG05 refused: what was typed stays", app~box == "mine" & c~view == "TEXT"; sv~refuse = ""
/* odd answers, no plugin */
do o over .array~of("{}", '{"designs":"x","things":[1,{"name":2}],"cables":[3],"problems":4,"screen":5,"off":6,"steps":7,"kinds":[8]}'); sv~next = o; do v over .array~of("list", "open d1", "at NODEA", "net", "text", "back 1", "again"); c~act(v); x = textOf(c); end; end; sv~next = ""
call ok "odd answers break nothing", app~faults~items = 0, app~faults~makeString("L", " | ")
sv~refuse = "cage.designs"; sv~code = "NO_RULES"; c~clear; c~enter; call ok "DG11 no plugin", textOf(c)~pos("does not have the plugin for Steel Cage") > 0
r = .DeskReach~new; call ok "DG10 all tools but the one that deletes", r~CAGE_TOOLS~words = 21 & wordPos("cage.delete", r~CAGE_TOOLS) = 0 & \r~cage
tmp = SysTempFileName("/tmp/desk-ca-?????"); call SysMkDir tmp; st = .DeskStore~new(tmp); v = .DeskConversation~new("/x"); was = v~cage; v~cage = .true; v~add(.DeskEntry~new("YOU", "x")); x = st~save(v); e = st~load(v~id); call ok "DG10 off at first, and kept with the conversation", \was & e~cage & \e~ready; address system "rm -rf '"tmp"'"
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
clear: procedure; use arg c, p; do t over c~net["things"]; if abs(t["x"] - p[1]) < 118 & abs(t["y"] - p[2]) < 46 then return .false; end; return .true
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; end; return t
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class App
::attribute c
::attribute box
::attribute faults
::method init; self~faults = .array~new; self~box = ""
::method boxText; return self~box
::method fillBox; use arg t, atEnd = .false; self~box = t
::class Service
::attribute rec
::attribute app
::attribute state
::attribute asked
::attribute next
::attribute refuse
::attribute code
::attribute run
::attribute text
::method init; use arg rec; self~rec = rec; self~state = "IN"; self~asked = .array~new; self~next = ""; self~refuse = ""; self~code = "INVALID_ARGUMENT"; self~run = "OFF"; self~text = "out"
::method last unguarded; use arg tool; do i = self~asked~items to 1 by -1; if self~asked[i][1] == tool then return self~asked[i][2]; end; return .directory~new
::method count unguarded; use arg tools; n = 0; do x over self~asked; if wordPos(x[1], tools) > 0 then n = n + 1; end; return n
::method ask unguarded
  use arg tag, calls
  out = .array~new
  do x over calls
    self~asked~append(x); a = .directory~new; a["OK"] = .true; a["CODE"] = ""; a["WORDS"] = ""; t = x[1]
    select
      when t == self~refuse then do; a["OK"] = .false; a["CODE"] = self~code; a["WORDS"] = "no such place"; end
      when self~next \== "" then a["DATA"] = .JSON~new~fromJSON(self~next)
      when t == "cage.kinds" then a["DATA"] = self~rec["kinds"]
      when t == "cage.designs" then a["DATA"] = .JSON~new~fromJSON('{"designs":[{"design":"d1","running":false,"things":5,"title":""}]}')
      when wordPos(t, "cage.start cage.state cage.stop") > 0 then a["DATA"] = .JSON~new~fromJSON('{"state":"' || self~run || '","steps":["a"],"off":[],"cables":{},"connected":{"CLERK":"NODEA"}}')
      when wordPos(t, "cage.type cage.screen cage.key cage.break") > 0 then a["DATA"] = .JSON~new~fromJSON('{"steps":["a"],"off":[],"cables":{},"connected":{"CLERK":"NODEA"},"text":"' || self~text || '","screen":{"rows":["","","","","","","","   User . . . :  ","   Password . . "],"fields":[{"row":8,"col":17,"length":10,"hidden":false,"text":"old  "},{"row":9,"col":17,"length":10,"hidden":true,"text":""}]}}')
      otherwise a["DATA"] = self~rec["read"]
    end
    out~append(a)
  end
  signal on syntax
  x = self~app~c~came(tag, out); return
syntax: self~app~faults~append(tag condition("O")~program condition("O")~position condition("O")~message); return
::requires "DeskCages.cls"
::requires "DeskReach.cls"
::requires "DeskStore.cls"

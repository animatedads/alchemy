/* live_matters.rex -- MS01-MS09: a person at the page Matters, with the real Teach bridge, a real Cornerman core and the real plugins
 * sheet and grounds. rexx live_matters.rex TEACH PORT      The node must be new: no time is set and no sheet is kept yet.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg teach port .
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); nl = "0a"x
call SysMkDir home"/deskhome"
app = .TestApp~new; sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState
d = .DeskDecisions~new(app, sv); app~d = d; app~decisions = d; c = d~matters
d~enter; call until d; d~act("matters"); call until d; t = textOf(d); call ok "MS07 no time set yet", t~pos("How long are sheets kept?") > 0 & t~pos("None is kept.") > 0, d~said t
d~act("matterexample"); d~pressed(app~box); call until d; call ok "MS07 nothing is kept before", d~said~pos("First somebody has to say for how long") > 0 & c~view == "NEW", d~said
d~act("mattertime"); d~pressed("days: 30" || nl || "count: last change"); call until d; call ok "MS07 set", d~said~pos("kept for 30 days") > 0, d~said
d~act("matterexample"); d~pressed(app~box || nl || "fact: LAB | the lab has passed it | | no | record" || nl || "decision: SELL | sell it | LAB"); call until d; t = textOf(d)
call ok "MS06 kept", c~view == "SHEET" & t~pos("|Send the parcel|Everything that it needs holds.") > 0 & t~pos("it was kept.") > 0, d~said t
d~act("matterout STOCK"); d~pressed("by: count sheet of 4 May" || nl || "have: none left"); call until d; t = textOf(d)
call ok "MS03 what fell, along the whole chain", t~pos("|This falls now|Pack the order `PACK`; send the parcel `SHIP`; send the invoice `INVOICE`.") > 0 & t~pos("Said by: count sheet of 4 May.") > 0, d~said t
d~act("matterholds STOCK"); d~pressed("by: delivery note 77"); call until d; t = textOf(d); call ok "MS03 what stands again", t~pos("|This stands again|") > 0 & t~pos("Said by: delivery note 77.") > 0, d~said t
d~act("matterholds LAB"); d~pressed("by: Ann" || nl || "record: no"); call ok "MS04 a word is not taken", d~said~pos("holds only on a record") > 0 & c~fact \== "", d~said
d~pressed("by: report 12" || nl || "record: yes"); call until d; call ok "MS04 a record is", textOf(d)~pos("|This stands again|Sell it `SELL`.") > 0, d~said textOf(d)
/* somebody else writes between */
x = sv~askNow(.array~of(.array~of("sheet.set", args("request", '{"matter":"order-812","facts":[{"id":"PAID","holds":false,"by":"somebody else"}]}')))); call ok "     (somebody else did)", x[1]["OK"], x[1]["WORDS"]
d~act("matterout ADDRESS"); d~pressed("by: me"); call until d; t = textOf(d)
call ok "MS05 not written over: said, and read again", d~said~pos("Somebody changed this sheet meanwhile") = 1 & t~pos("Said by: somebody else.") > 0 & t~pos("Said by: me.") = 0 & t~pos("|The address is confirmed|We have: Mail of the customer.") > 0, d~said t
d~act("matternew"); d~act("matterexample"); d~pressed(app~box); call until d; call ok "MS06 never over one that is there", d~said~pos("is kept already") > 0, d~said
d~act("matters"); call until d; t = textOf(d); call ok "MS01 in the list, with what falls", t~pos("|order-812|3 decisions fall, 1 decision stands.") > 0, t
d~act("mattertime"); d~pressed("days: 60" || nl || "count: last change"); call ok "MS07 a change asks", c~asking \== ""; d~act("mattertimeyes"); call until d; call ok "MS07 and is made", d~said~pos("kept for 60 days") > 0, d~said
/* grounds: kept by a program, read here */
x = sv~askNow(.array~of(.array~of("grounds.policy_put", args("request", '{"keepDays":30,"countFrom":"LAST_CHANGE"}')), .array~of("grounds.words", .directory~new))); e = x[2]["DATA"]["examples"]["keep"]~string
x = sv~askNow(.array~of(.array~of("grounds.keep", args("request", e)))); call ok "     (a program keeps one)", x[1]["OK"], x[1]["WORDS"]
d~act("matters"); call until d; d~act("matterargued refund-4471"); call until d; t = textOf(d)
call ok "MS09 read: claims, evidence, decision", t~pos("- Against it: mail of the customer of 9 March (somebody says so).") > 0 & t~pos("the claim is disputed, and this decision needs it settled.") > 0, d~said t
d~act("matterone nosuch"); call until d; call ok "a sheet that is not there: said", d~said~pos("There is no sheet nosuch") > 0, d~said
d~act("matterone order-812"); call until d; d~act("matterforget"); d~act("matterforgetyes"); call until d; call ok "MS07 forgotten", d~said~pos("is gone") > 0 & textOf(d)~pos("|order-812|") = 0, d~said textOf(d)
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
args: procedure; d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end; return d
until: procedure; use arg d; do 600 while d~busy \== ""; call SysSleep 0.05; end; return
args: procedure; d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end; return d
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; end; return t
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(1300)~strip; end
  return
::class TestApp
::attribute d
::attribute p
::attribute decisions
::attribute talk
::attribute lose                       -- the next answer is lost on its way, after Cornerman did the work
::attribute box
::attribute faults
::method init; self~faults = .array~new; self~box = ""; self~lose = .false
::method fillBox unguarded; use arg t, atEnd = .false; self~box = t
::method keep unguarded; use arg c
::method taskFromPage unguarded; use arg t, use = ""
::method serviceCame unguarded; use arg tag, a; signal on syntax
  if self~lose then do; self~lose = .false; a[1]["OK"] = .false; a[1]["CODE"] = "UNCERTAIN"; a[1]["WORDS"] = "The connection ended."; a[1]["DATA"] = .nil; end
  if tag~word(1) == "put" then self~p~came(tag~word(2), tag~word(4), self~talk, a); else x = self~d~came(tag, a)
  return
syntax: self~faults~append(condition("O")~program condition("O")~position condition("O")~message); return
::method serviceChanged unguarded
::method usageCame unguarded
::method wentWrong unguarded; use arg o; self~faults~append(o~program o~position o~message)
::requires "DeskDecisions.cls"
::requires "DeskPut.cls"
::requires "DeskChanges.cls"
::requires "DeskStore.cls"

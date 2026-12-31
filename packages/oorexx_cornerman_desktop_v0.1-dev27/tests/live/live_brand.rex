/* live_brand.rex -- BD01-BD07: a person at the page Brands, with the real Teach bridge, a real Cornerman core and the real plugin brand.
 * rexx live_brand.rex TEACH PORT      The node must be new: it has no brand yet. NODE in the environment is its folder, for the yes at /approvals.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. */
parse arg teach port .
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); node = value("NODE", , "ENVIRONMENT"); desk = value("DESK", , "ENVIRONMENT"); nl = "0a"x
call SysMkDir home"/deskhome"
app = .TestApp~new; sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState
d = .DeskDecisions~new(app, sv); app~d = d; app~decisions = d; c = d~brand
d~enter; call until d; d~act("brands"); call until d; t = textOf(d); call ok "BD01 no brand yet", t~pos("No brand yet") > 0, d~said t
d~act("brandexample"); call until d; t = textOf(d); call ok "BD02 the example as a book", c~view == "BOOK" & t~pos("Harbour Bikes") > 0 & t~pos("**Readers:**") > 0, d~said t
call ok "BD03 what is wrong with it", t~pos("3 claim(s) wait for a person's yes.") > 0, t
call ok "BD04 no claim is approved by itself", t~pos("may be said in") = 0 & acts(d)~hasItem("page approvals"), t
d~act("brandcheck"); d~pressed("channel: sms" || nl || "country: GB" || nl || "text: Dear users, unfortunately your cheap bike is late." || nl || "Delivered in 48 hours."); call until d; t = textOf(d)
call ok "BD05 the findings", t~pos("|users|") > 0 & t~pos("|unfortunately|") > 0 & t~pos("|cheap|") > 0 & t~pos("|48 hours|This is claim c1: it is draft") > 0 & t~pos("|Reply STOP to end|") > 0, d~said t
d~pressed("channel: pigeon" || nl || "text: Your bike is late."); call until d; t = textOf(d); call ok "BD06 a channel that the book does not have is no green card", t~pos("This brand has no channel pigeon") > 0 & t~pos("as far as this check") = 0, d~said t
d~pressed("country: Scotland" || nl || "text: Your bike is late."); call until d; call ok "BD05 a country that is not two letters: said", d~said \== "" & c~verdict == .nil, d~said
/* the person says yes at Cornerman's page */
address system 'sh "'desk'/tests/live/approve.sh" "'node'" 'port 'brand b1-c1 yes' with output stem o.; call ok "BD04 yes on the page /approvals", o.1~word(1) == 200, o.1
d~act("brandbook"); call until d; t = textOf(d); call ok "BD04 the page shows it as approved", t~pos("clause 4. Good until 2027-03-31. May be said in: GB.") > 0, t
d~act("brandcheck"); d~pressed("channel: sms" || nl || "country: GB" || nl || "text: Your bike is late. Delivered in 48 hours. Reply STOP to end"); call until d; t = textOf(d); call ok "BD06 now the claim may be said", t~pos("as far as this check can tell") > 0 & t~pos("not meanings") > 0, d~said t
d~pressed("channel: sms" || nl || "country: FR" || nl || "text: Your bike is late. Delivered in 48 hours. Reply STOP to end"); call until d; t = textOf(d); call ok "BD05 but not in France", t~pos("|48 hours|") > 0, d~said t
i = 0; do x over acts(d); end; d~act("brandbook"); call until d; do k = 1 to c~book["occasions"]~items; if c~book["occasions"][k]~string == "welcome" then i = k; end
d~act("brandbrief" i); call until d; t = textOf(d); call ok "BD07 the brief of an occasion", t~pos("Thank the rider by name.") > 0, d~said t
d~act("brandfor 1"); call until d; t = textOf(d); call ok "BD07 on a channel, with its limit", t~pos("At most 160 characters.") > 0, d~said t
d~act("brandone b9"); call until d; call ok "a brand that is not there: said", d~said \== "", d~said
d~act("brands"); call until d; t = textOf(d); call ok "BD01 it is in the list", t~pos("|Harbour Bikes|3 claims, 3 stories.") > 0, t
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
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

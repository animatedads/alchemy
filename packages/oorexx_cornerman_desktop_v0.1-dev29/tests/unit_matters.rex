/* unit_matters.rex -- the page Matters with no window and no network (MS01-MS10, REQ-00018661). The answers are those of the real
 * plugins, sheet v0.1-dev3 and grounds v0.1-dev12, in tests/recorded/. The way against the plugins themselves is live/live_matters.rex.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
.local~n = 0; .local~bad = 0; nl = "0a"x
s = read("sheet.json"); g = read("grounds.json"); app = .App~new; sv = .Service~new; sv~app = app; d = .DeskDecisions~new(app, sv); app~d = d; c = d~matters
WRITES = "sheet.keep sheet.set sheet.forget sheet.policy_put"
sv~state = "OUT"; d~act("matters"); call ok "signed out: nothing is asked", sv~asked~items = 0; sv~state = "IN"
sv~give("sheet.sheets", s[2]); sv~give("sheet.policy", s[1]); sv~give("grounds.matters", g[2]); d~act("matters"); t = textOf(d)
call ok "MS07 nothing is kept before somebody said how long", t~pos("How long are sheets kept?") > 0 & \acts(d)~hasItem("d matternew") & acts(d)~hasItem("d mattertime"), t
d~act("mattertime"); d~pressed("days: many" || nl || "count: last change"); d~pressed("days: 0" || nl || "count: last change"); d~pressed("days: 90" || nl || "count: sometimes"); call ok "MS07 a time that is none is not sent", sv~wrote(WRITES) = 0, d~said
sv~give("sheet.policy_put", s[4]); sv~give("sheet.policy", s[5]); sv~give("sheet.sheets", s[8]); sv~give("grounds.matters", g[5]); d~pressed("days: 90" || nl || "count: last change"); r = sv~last("sheet.policy_put")
call ok "MS07 the first time is set by one press", r["keepDays"] == 90 & r["countFrom"] == "LAST_CHANGE" & d~said~pos("kept for 90 days") > 0, d~said
t = textOf(d); call ok "MS01 the sheets, and what was argued", t~pos("|order-812|3 decisions stand. Changed 2027-01-01, kept until 2027-04-01.") > 0 & t~pos("|refund-4471|0 decisions stand, 1 falls.") > 0, t
n = sv~wrote(WRITES); d~act("mattertime"); d~pressed("days: 10" || nl || "count: first day"); call ok "MS07 a change asks first", sv~wrote(WRITES) = n & textOf(d)~pos("taken away, and that cannot be undone") > 0, textOf(d)
d~act("matters"); d~act("mattertimeyes"); call ok "MS07 not after leaving", sv~wrote(WRITES) = n
d~act("mattertime"); d~pressed("days: 10" || nl || "count: first day"); d~act("mattertimeyes"); r = sv~last("sheet.policy_put"); call ok "MS07 then it is changed", sv~wrote(WRITES) = n + 1 & r["keepDays"] == 10 & r["countFrom"] == "FIRST_KEPT"
/* MS02 */
sv~give("sheet.read", s[12]); d~act("matterone order-812"); t = textOf(d)
call ok "MS02 decisions first, and why", t~pos("|Decisions|") < t~pos("|Facts|") & t~pos("|Pack the order|It falls, because this does not hold: the goods are in stock `STOCK`.") > 0 & t~pos("|Send the parcel|It falls, because this does not hold: pack the order `PACK`.") > 0, t
call ok "MS02 facts, and what we have", t~pos("|The goods are in stock|Last written down: Count sheet: none left.") > 0 & acts(d)~hasItem("d matterholds STOCK") & acts(d)~hasItem("d matterout PAID"), t
call ok "MS02 who said so", t~pos("2027-01-01 13:15 UTC: the goods are in stock `STOCK` does not hold any more. Said by: count sheet of the warehouse of 4 May.") > 0, t
call ok "MS02 the sheet says that nothing checks it", t~pos("Nothing here checks a fact") > 0; x = sv~wrote(WRITES)
/* MS03 */
do z over .array~of("matterout NOSUCH", "matterout"); d~act(z); d~pressed("by: me"); end; call ok "MS03 only a fact that is there", sv~wrote(WRITES) = x & c~fact == ""
sv~give("sheet.read", s[9]); d~act("matterone order-812"); d~act("matterout STOCK"); call ok "MS03 the form", app~box == "have: " || nl || "by: " & d~boxHeight > 0, app~box
d~pressed("have: nothing"); call ok "MS03 not without who said so", sv~wrote(WRITES) = x & d~said~pos("Say who or what said so") = 1, d~said
sv~give("sheet.set", s[10]); sv~give("sheet.read", s[12]); d~pressed("by: count sheet of 4 May" || nl || "have: none left"); r = sv~last("sheet.set"); f = r["facts"][1]; t = textOf(d)
call ok "MS03 sent, with the version that was seen", f["id"] == "STOCK" & \f["holds"]~value & f["by"] == "count sheet of 4 May" & f["have"] == "none left" & r["expectedVersion"] == 1 & f["record"] == .nil
call ok "MS03 what fell, in words, on top", t~pos("|This falls now|Pack the order `PACK`; send the parcel `SHIP`; send the invoice `INVOICE`.") > 0 & t~pos("This falls now") < t~pos("|Decisions|"), t
call ok "MS03 the history is there too", t~pos("|What happened|") > 0
/* MS04 */
rec1 = s[14]; sv~give("sheet.read", rec1); d~act("matterone rec-1"); t = textOf(d); call ok "MS04 it says so", t~pos("It holds only on a record.") > 0, t; x = sv~wrote(WRITES); d~act("matterholds LAB"); call ok "MS04 the form asks", app~box~pos("record: ") > 0 & app~box~right(4) == "by: "
d~pressed("by: Ann said so" || nl || "record: no"); call ok "MS04 a word is not sent", sv~wrote(WRITES) = x & d~said~pos("holds only on a record") > 0, d~said
sv~give("sheet.set", s[16]); sv~give("sheet.read", s[18]); d~pressed("by: report 12" || nl || "record: yes"); r = sv~last("sheet.set"); t = textOf(d); call ok "MS04 a record is", r["facts"][1]["record"]~value & t~pos("|This stands again|We sell it `SELL`.") > 0 & t~pos("Said by: report 12, a record.") > 0, t
d~act("matterout LAB"); call ok "MS04 falling needs no record", app~box~pos("record") = 0
/* MS05 */
sv~give("sheet.set", s[17]); d~pressed("by: x"); call ok "MS05 somebody else was first: said, read again, form gone", d~said~pos("Somebody changed this sheet meanwhile. Nothing of yours was written") = 1 & c~fact == "" & c~view == "SHEET", d~said
/* MS06 */
d~act("matterexample"); call ok "MS06 the example in the form, and the warning", app~box~pos("decision: PACK | pack the order | PAID STOCK") > 0 & textOf(d)~pos("cannot be changed afterwards") > 0; x = sv~wrote(WRITES); k = app~box
do z over .array~of("", "matter: a b", "matter: a", "matter: a" || nl || "fact: PAID", "matter: a" || nl || "fact: PAID | x | y" || nl || "decision: S | s | PAID", "matter: a" || nl || "fact: PAID | x | y | perhaps" || nl || "decision: S | s | PAID", "matter: a" || nl || "fact: PAID | x | y | yes" || nl || "decision: S | s", "matter: a" || nl || "fact: TWO WORDS | x | y | yes" || nl || "decision: S | s | PAID", "matter: a" || nl || "fact: PAID | x | y | yes | maybe" || nl || "decision: S | s | PAID")
  d~pressed(z); if sv~wrote(WRITES) \= x then do; call ok "MS06 not whole, not sent:" z, .false; x = sv~wrote(WRITES); end
end
call ok "MS06 what is not whole is not sent", sv~wrote(WRITES) = x; sv~give("sheet.keep", s[6]); sv~give("sheet.read", s[9]); d~pressed(k || nl || "fact: lab | the lab passed it | | no | record"); r = sv~last("sheet.keep")
call ok "MS06 the form as Cornerman takes it", r["matter"] == "order-812" & r["facts"]~items = 4 & r["facts"][1]["holds"]~value & r["facts"][1]["needsRecord"] == .nil & r["facts"][4]["id"] == "LAB" & \r["facts"][4]["holds"]~value & r["facts"][4]["needsRecord"]~value & r["decisions"][2]["needs"]~makeString("L", "+") == "PACK+ADDRESS", d~said
call ok "MS06 kept, and shown", d~said == "It is kept." & c~view == "SHEET", d~said; d~act("matterexample"); sv~give("sheet.keep", s[7]); d~pressed(k); call ok "MS06 one of that name is there: not written over, and the form stays", d~said~pos("is kept already") > 0 & c~view == "NEW" & c~written~pos("PACK") > 0, d~said
/* MS07 forgetting */
d~act("matterone order-812"); x = sv~wrote(WRITES); d~act("matterforgetyes"); d~act("matterforget"); call ok "MS07 forgetting asks", sv~wrote(WRITES) = x & textOf(d)~pos("This cannot be undone.") > 0; d~act("matterno"); d~act("matterforgetyes"); call ok "MS07 not after a no", sv~wrote(WRITES) = x
sv~give("sheet.forget", s[19]); d~act("matterforget"); d~act("matterforgetyes"); call ok "MS07 then it is gone", sv~wrote(WRITES) = x + 1 & c~view == "LIST" & d~said~pos("is gone") > 0, d~said
/* MS09 */
sv~give("grounds.matter", g[6]); d~act("matterargued refund-4471"); t = textOf(d)
call ok "MS09 a claim with both sides", t~pos("- For it: agent note of 3 March (somebody says so).") > 0 & t~pos("- Against it: mail of the customer of 9 March (somebody says so).") > 0 & t~pos("It would be settled with one more piece for it: a dated record.") > 0, t
call ok "MS09 the decision and why", t~pos("|Refuse the refund|") > 0 & t~pos("- The customer was told of the price rise before the renewal: the claim is disputed, and this decision needs it settled.") > 0, t
call ok "MS09 no likelihood, and to read only", t~pos("It is not a chance that the claim is true.") > 0 & \hasWrite(acts(d)), acts(d)~makeString("L", " ")
sv~give("grounds.matter", g[8]); d~act("matterargued refund-4471"); call ok "MS09 settled is green", tones(d)~word(1) == "green" & textOf(d)~pos("mail log: notice sent on 1 February (a dated record)") > 0, tones(d)
/* MS08 */
r = .DeskReach~new~READY_TOOLS; x = ""; do t over "sheet.keep sheet.set sheet.forget sheet.policy_put grounds.keep grounds.add grounds.forget grounds.policy_put"~makeArray(" "); if wordPos(t, r) > 0 then x = x t; end; call ok "MS08 no writing tool for the agent", x == "" & wordPos("sheet.read", r) > 0 & wordPos("grounds.weigh", r) > 0, x
p = .DeskPut~new(app, sv); app~p = p; v = .DeskConversation~new("/x", "codex"); app~talk = v; m = "@@MATTER" || nl || s[6]["arguments"]["request"] || nl || "@@END"
q = .DeskChanges~read("Here it is." || nl || m || nl || "Look at it."); call ok "MS08 a suggestion is found in the answer", q~items = 3 & q[2][1] == "RULE", q~items
v~entries~append(.DeskEntry~new("RULE", q[2][2], "WAITING")); k = p~block(v~entries[1], 1); x = sv~wrote(WRITES); call ok "MS08 shown in words, not written", k~text~pos("Fact `PAID`: the order is paid. It holds, we have: bank statement of 2 May.") > 0 & k~text~pos("It needs `PACK`, `ADDRESS`.") > 0 & k~text~pos("cannot be changed afterwards") > 0, k~text
sv~give("sheet.keep", s[3]); p~act("put", 1, v); call ok "MS08 no time set: said, and still there to put in", v~entries[1]~who == "WAITING" & v~entries[1]~said~pos("for how long sheets are kept") > 0, v~entries[1]~said
sv~give("sheet.keep", s[6]); p~act("put", 1, v); call ok "MS08 put in by a press", v~entries[1]~who == "IN" & sv~wrote(WRITES) = x + 2 & p~block(v~entries[1], 1)~text~pos("under Decisions, Matters") > 0, v~entries[1]~who v~entries[1]~said
v~entries~append(.DeskEntry~new("RULE", m, "WAITING")); sv~give("sheet.keep", s[7]); p~act("put", 2, v); call ok "MS08 never over one that is there", v~entries[2]~who == "WAITING" & v~entries[2]~said~pos("is kept already") > 0, v~entries[2]~said
/* MS10 and odd answers */
sv~none = "sheet."; sv~give("grounds.matters", g[5]); d~act("matters"); t = textOf(d); call ok "MS10 no sheets, but what was argued", d~said~pos("does not have the plugin for sheets") > 0 & t~pos("refund-4471") > 0 & \acts(d)~hasItem("d matternew"), t
sv~none = "grounds."; sv~give("sheet.sheets", s[8]); sv~give("sheet.policy", s[5]); d~act("matters"); t = textOf(d); call ok "MS10 no grounds, but the sheets", d~said == "" & t~pos("order-812") > 0 & t~pos("argued") = 0, t
sv~none = "sheet. grounds."; d~act("matters"); call ok "MS10 neither: said", d~said~pos("does not have the plugin for matters") > 0, d~said; sv~none = ""
do o over .array~of("{}", '{"status":"DONE","sheets":[1,"x"],"matters":"m","facts":[2,{}],"decisions":"d","history":[3,{"facts":[4]}],"fell":5,"standAgain":[{}],"state":6,"now":[7]}', '{"status":"DONE","state":{"claims":[{}],"evidence":[{},1]},"now":{"claims":[{},2],"decisions":[{}]}}')
  sv~odd = .JSON~new~fromJSON(o); do z over "matters;matterone a;matterout x;matterargued b;matternew;mattertime;matterforget;matterforgetyes"~makeArray(";"); d~act(z); d~pressed("by: x"); t = textOf(d); end
end
call ok "odd answers break nothing", app~faults~items = 0, app~faults~makeString("L", " | "); sv~odd = .nil
sv~give("sheet.read", s[9]); d~act("matters"); d~act("matterone order-812"); d~act("signout"); call ok "signed out: the sheet is gone", c~sheet == .nil & c~sheets == .nil
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
read: procedure; use arg f; f = "tests/recorded/"f; return .JSON~new~fromJSON(charin(f, 1, chars(f)))
hasWrite: procedure; use arg l; do x over l; if wordPos(x~word(2), "matterout matterholds matterforget matterforgetyes") > 0 then return .true; end; return .false
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
tones: procedure; use arg b; t = ""; do x over b~blocks; if x~kind == "CARD" then t = t x~tone; end; return t~space
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; end; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(1200)~strip; end
  return
::class App
::attribute d
::attribute p
::attribute talk
::attribute box
::attribute task
::attribute faults
::method init; self~faults = .array~new; self~box = ""; self~task = ""
::method fillBox; use arg t, atEnd = .false; self~box = t
::method keep
::method sendTask
::method taskFromPage; use arg t, u = ""; self~task = t
::class Service
::attribute app
::attribute state
::attribute asked
::attribute none
::attribute odd
::attribute host
::attribute ready
::method init; self~state = "IN"; self~asked = .array~new; self~none = ""; self~odd = .nil; self~host = "corner.example"; self~ready = .directory~new
::method give; use arg tool, x; self~ready[tool] = x["answer"]
::method readUsage
::method signOut
::method last; use arg tool; do i = self~asked~items to 1 by -1; if self~asked[i][1] == tool then return self~asked[i][2]; end; return .directory~new
::method wrote; use arg tools; n = 0; do x over self~asked; if wordPos(x[1], tools) > 0 then n = n + 1; end; return n
::method ask
  use arg tag, calls
  out = .array~new
  do c over calls
    r = .directory~new; if c[2]["request"] \== .nil then r = .JSON~new~fromJSON(c[2]["request"]~string)
    self~asked~append(.array~of(c[1], r)); a = .directory~new; a["OK"] = .true; a["CODE"] = ""; a["WORDS"] = ""; a["DATA"] = self~ready[c[1]]
    if a["DATA"] == .nil then a["DATA"] = .directory~new; if self~odd \== .nil then a["DATA"] = self~odd
    do w over self~none~makeArray(" "); if c[1]~startsWith(w) then do; a["OK"] = .false; a["CODE"] = "NO_RULES"; a["DATA"] = .nil; end; end
    out~append(a)
  end
  signal on syntax
  if tag~word(1) == "put" then self~app~p~came(tag~word(2), tag~word(4), self~app~talk, out); else x = self~app~d~came(tag, out)
  return
syntax: self~app~faults~append(tag condition("O")~program condition("O")~position condition("O")~message); return
::requires "DeskDecisions.cls"
::requires "DeskPut.cls"
::requires "DeskChanges.cls"
::requires "DeskReach.cls"
::requires "DeskStore.cls"

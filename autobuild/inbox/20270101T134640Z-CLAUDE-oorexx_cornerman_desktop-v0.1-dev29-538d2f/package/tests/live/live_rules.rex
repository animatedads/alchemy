/* live_rules.rex -- DR01-DR07, DR09, DR11: the person at the Decisions page, with the real Teach bridge, a real Cornerman core and the
 * real plugins rules, effects and vat. No agent and no model take part.
 * rexx live_rules.rex TEACH PORT [WITHOUT]      WITHOUT: this Cornerman has no plugins effects and vat
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg teach port without .
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); nl = "0a"x; mark = time("S") || random(100, 999); g = "g" || mark; e = "may" || mark
call SysMkDir home"/deskhome"
app = .TestApp~new; sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState
d = .DeskDecisions~new(app, sv); app~d = d
if without \== "" then do
  d~act("ready vat.digital"); call until d; app~box = "buyerIn: AU"; d~pressed(app~box); call until d; call ok "DR11 no VAT plugin: said, and the rest stays", textOf(d)~pos("does not offer the VAT questions") > 0 & sv~state == "IN", textOf(d)
  d~act("ready effects.legal"); call until d; d~act("cases"); call until d; call ok "KC10 no cases plugin: said", textOf(d)~pos("does not have the plugin for cases") > 0, textOf(d); d~act("matters"); call until d; call ok "MS10 no plugin for matters: said", textOf(d)~pos("does not have the plugin for matters") > 0, textOf(d); d~act("brands"); call until d; call ok "BD09 no brand plugin: said", textOf(d)~pos("does not have the plugin for brands") > 0, textOf(d); d~act("ready effects.legal"); call until d; call ok "DR11 no effects plugin: said", textOf(d)~pos("does not offer the questions about effects") > 0, textOf(d)
  d~act("list"); call until d; call ok "DR11 the decisions are there", d~names~isA(.array), textOf(d)
  say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
end
x = sv~askNow(.array~of(.array~of("rules.rule_put", args("group", g, "rule", '{"id":"small","title":"Small ones, caf' || "c3a9"x || ' too","source":"Policy, part 2","rule":"if amount <= 50 then permitted -> yes","owner":"Shop","priority":3}')),,
  .array~of("rules.rule_put", args("group", g, "rule", '{"id":"large","title":"Large ones","source":"Policy, part 3","rule":"if amount > 500 then permitted -> no"}')),,
  .array~of("rules.endpoint_put", args("definition", '{"endpoint":"' || e || '","title":"May the desk pay it?","parameters":[{"name":"amount","title":"Amount in pounds","type":"NUMBER","min":0,"max":5000,"required":true}],"groups":["' || g || '"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no","ask a manager"]}]}'))))
do y over x; if \y["OK"] then do; say "FAIL the test's own decision:" y["WORDS"]; exit 1; end; end
d~enter; call until d; d~act("one" e); call until d; t = textOf(d)
call ok "a decision that is not released: the way to its rules and to a release", t~pos("Not released") > 0 & acts(d)~hasItem("d rules") & acts(d)~hasItem("d release"), t
/* rules */
d~act("rules"); call until d; t = textOf(d)
call ok "DR01 each rule with its sentence, source and state", t~pos("if amount <= 50 then permitted -> yes") > 0 & t~pos("In force. Source: Policy, part 2. Owner: Shop.") > 0 & t~pos("|Large ones|") > 0, t
call ok "DR03 what no rule covers, with an example, as a person says it", t~pos("When amount above 50, up to 500. For example: amount 275.") > 0 & t~pos("1 kind of case has no rule") > 0, t
d~act("change" g "small"); call ok "DR02 the box holds the rule as it is", app~box~pos("rule: if amount <= 50 then permitted -> yes") = 1 & app~box~pos("source: Policy, part 2") > 0, app~box
t = textOf(d); call ok "DR02 what stays as it is, and the values one can use", t~pos("This stays as it is: owner Shop, priority 3.") > 0 & t~pos("`amount` Amount in pounds (a number from 0 to 5000)") > 0, t
app~box = "rule: if amount <= 50 than permitted yes" || nl || "source: Policy"; b = app~box; d~pressed(b); call until d
call ok "DR02 Cornerman's refusal in its own words; what was typed stays", d~said~pos("at character") > 0 & app~box == b & d~desk~edit \== .nil, d~said
/* somebody else is faster */
x = sv~askNow(.array~of(.array~of("rules.rule_put", args("group", g, "rule", '{"id":"small","title":"Small ones, caf' || "c3a9"x || ' too","source":"Policy, part 2","rule":"if amount <= 60 then permitted -> yes","owner":"Shop","priority":3}'))))
app~box = "rule: if amount <= 100 then permitted -> yes" || nl || "title: Small ones, caf" || "c3a9"x || " too" || nl || "source: Policy, part 2" || nl || "why: more of them now"
d~pressed(app~box); call until d; call ok "DR02 nobody's change is written over: said, with what stands there now", d~said~pos("changed this rule meanwhile. It now says: `if amount <= 60") > 0 & rule(sv, g, "small")["rule"]~string~pos("<= 60") > 0, d~said
d~pressed(app~box); call until d; r = rule(sv, g, "small")
call ok "DR02 the second press writes it, and what the page does not show stays", r["rule"]~string~pos("<= 100") > 0 & r["owner"] == "Shop" & r["priority"] = 3 & r["title"]~string == "Small ones, caf" || "c3a9"x || " too", r~allIndexes~makeString("L", " ") d~said
call ok "DR03 said, and what the check finds now", d~said~pos("It counts after the next release") > 0 & textOf(d)~pos("above 100, up to 500") > 0, textOf(d)
d~act("new" g); app~box = "rule: if amount > 400 and amount <= 600 then permitted -> ask a manager"
d~pressed(app~box); call ok "a rule without a source is not sent", d~busy == "" & d~said~pos("Say where the rule comes from") = 1, d~said
app~box = 'rule: if amount > 400 and amount <= 600' || nl || '  then permitted -> "ask a manager"' || nl || "title: The Middle, for a manager!" || nl || "source: Ann, 29 December"; d~pressed(app~box); call until d
t = textOf(d); call ok "a new rule gets a name of its own; the lines of a sentence belong together", rule(sv, g, "the-middle-for-a-manager") \== .nil, d~said t
call ok "DR03 a conflict is shown first, in red, with an example", tones(d)~hasItem("red") & t~pos("Rules disagree or cannot be read") > 0 & t~pos("For example: amount") > 0 & t~pos(".r1") = 0, t
/* a release with a conflict stops at dev */
d~act("release"); call until d; d~act("todev"); call until d; t = textOf(d)
call ok "DR04 into dev, and no further with a conflict", d~said == "Release 1 is in dev." & t~pos("so it cannot go further") > 0 & \acts(d)~hasItem("d on live"), d~said t
d~act("rules"); call until d; d~act("away" g "the-middle-for-a-manager"); t = textOf(d)
call ok "DR03 taking away asks first", t~pos("Take this rule away?") > 0 & rule(sv, g, "the-middle-for-a-manager") \== .nil, t
d~act("awayyes"); call until d; call ok "DR03 taken away", rule(sv, g, "the-middle-for-a-manager") == .nil & d~said~pos("taken away") > 0, d~said
d~act("release"); call until d; t = textOf(d)
call ok "DR04 what dev would answer differently, before it is put there", t~pos("What dev would answer differently") > 0 & t~pos("no answer, because rules disagree") > 0, t
d~act("todev"); call until d; call ok "release 2", d~said == "Release 2 is in dev.", d~said
call ok "that dev answers in the same way is said", \(textOf(d)~pos("Ready to try?") > 0) & textOf(d)~pos("answers every case in the same way") > 0, textOf(d)
d~act("on live"); call until d; t = textOf(d)
call ok "DR04 to live: asked first; holes need a press of their own", t~pos("Put release 2 into live?") > 0 & acts(d)~hasItem("d movegaps") & \acts(d)~hasItem("d moveyes") & stage(sv, e, "live") == "", t
call ok "DR06 what data protection asks", t~pos("Is this decision about a person?") > 0, t
d~act("movegaps"); call ok "then it can be put there", acts(d)~hasItem("d moveyes") & stage(sv, e, "live") == ""
/* another release comes into dev between the look and the press */
x = sv~askNow(.array~of(.array~of("rules.release", args("endpoint", e)))); d~act("moveyes"); call until d
call ok "DR04 another release came into dev meanwhile: nothing was released, and that is said", d~said~pos("meanwhile. Nothing was released") > 0 & stage(sv, e, "live") == "", d~said
d~act("release"); call until d; d~act("on live"); call until d; d~act("movegaps"); d~act("moveyes"); call until d
call ok "DR04 in live", d~said == "Release 3 is in live." & stage(sv, e, "live") = 3, d~said
d~act("on prod"); call until d; d~act("movegaps"); d~act("moveyes"); call until d; call ok "DR04 in prod", stage(sv, e, "prod") = 3, d~said
/* fill the hole, release, go back */
d~act("rules"); call until d; d~act("change" g "large"); app~box = "rule: if amount > 100 then permitted -> no" || nl || "source: Policy, part 3"; d~pressed(app~box); call until d
call ok "every case has one answer", textOf(d)~pos("Every case that was looked at has one answer") > 0 & rule(sv, g, "large")["title"] == "Large ones", textOf(d)
d~act("release"); call until d; d~act("todev"); call until d; d~act("on live"); call until d; t = textOf(d)
call ok "DR04 what live will answer differently", t~pos("What live will answer differently") > 0 & t~pos('permitted was no answer, then "no". For example: amount') > 0 & acts(d)~hasItem("d moveyes"), t
d~act("moveyes"); call until d; call ok "in live", stage(sv, e, "live") = 4, d~said
call ok "DR05 the way back is offered", acts(d)~hasItem("d return live 3"), acts(d)~makeString("L", "|")
d~act("return live 3"); call until d; t = textOf(d); call ok "DR05 asked first, with what changes", stage(sv, e, "live") = 4 & t~pos("Put release 3 back into live?") > 0 & t~pos("What live will answer differently") > 0, t
d~act("moveno"); call ok "left as it is", stage(sv, e, "live") = 4; d~act("return live 3"); call until d; d~act("moveyes"); call until d
call ok "DR05 back", stage(sv, e, "live") = 3 & d~said == "Release 3 is back in live." & textOf(d)~pos("rolled back in live") > 0, d~said textOf(d)
/* reviews */
q = "loan" || mark
x = sv~askNow(.array~of(.array~of("rules.rule_put", args("group", q, "rule", '{"id":"low","source":"Loan policy","rule":"if income < 1000 then grant -> no"}')), .array~of("rules.rule_put", args("group", q, "rule", '{"id":"rest","rule":"if income >= 1000 then grant -> yes"}')),,
 .array~of("rules.endpoint_put", args("definition", '{"endpoint":"' || q || '","parameters":[{"name":"income","type":"NUMBER","min":0,"max":100000,"required":true}],"groups":["' || q || '"],"returns":[{"name":"grant","type":"STRING","values":["yes","no"]}],"data":{"about":"PEOPLE","effect":"SIGNIFICANT","decides":"MACHINE","law":["UK"],"basis":"CONTRACT","purpose":"loans","contact":"rights@example.org","keepDays":400,"children":false,"fields":{"income":"PERSONAL"}}}')),,
 .array~of("rules.release", args("endpoint", q)), .array~of("rules.call", args("endpoint", q, "stage", "dev", "parameters", '{"income":500}'))))
rc = .JSON~new~toJSON(x[5]["DATA"]["receipt"])~changeStr("0a"x, "")
x = sv~askNow(.array~of(.array~of("rules.review_open", args("receipt", rc, "received", .DateTime~new~addDays(-45)~isoDate~left(10))))); no = x[1]["DATA"]["review"]~string
d~act("list"); call until d; d~act("reviews"); call until d; t = textOf(d)
call ok "DR07 a review that is late, in red", t~pos("Review" no || ":" q) > 0 & t~pos("It is late.") > 0 & tones(d)~hasItem("red"), t
d~act("close" no "UPHELD"); call ok "DR07 the reason is asked for", d~boxHeight > 0 & d~boxLabel == "Close it"; d~pressed("  "); call ok "DR07 not without one", d~busy == "" & d~said~pos("Say first") = 1, d~said
d~pressed("Read the payslips again."); call until d; t = textOf(d); call ok "DR07 closed by the person", d~said~pos("The review is closed") = 1 & t~pos("Review" no || "," q || ": the decision stands.") > 0, d~said t
/* VAT */
d~act("readylist"); call ok "DR09 eight ready questions", acts(d)~makeString("L", "|")~countStr("d ready ") = 8
d~act("ready vat.sale"); d~pressed("sellerInBusiness: yes" || nl || "supply: goods" || nl || "supplied: 2027-01-15" || nl || "prices: gross" || nl || "line: 2 x 45 standard" || nl || "line: 35 CHILD_CLOTHES"); call until d; t = textOf(d)
call ok "DR09 a missing fact is asked for, in the box too", t~pos("It depends on more facts") > 0 & app~box~pos("deliveredTo:") > 0, t
do 6 while textOf(d)~pos("It depends on more facts") > 0
  b = app~box
  do k over "deliveredTo=GB goodsAt=ELSEWHERE exciseOrGift=no value=80 marketplace=no customerVatNumber=no customerIsBusiness=no"~makeArray(" "); parse var k n "=" v; b = b~changeStr(n || ": " || nl, n || ":" v || nl); if b~right(n~length + 2) == n || ": " then b = b || v; end
  d~pressed(b); call until d
end
t = textOf(d); call ok "DR09 the sale is worked out", t~pos("|VAT 15.00 pounds: 110.00 without it, 125.00 with it|") > 0 & t~pos("Who accounts for it: seller.") > 0, t
call ok "DR09 who has checked the rules stays in sight", t~pos("Checked by nobody with knowledge of VAT yet") > 0 & t~pos("It is not tax advice") > 0
d~act("ready vat.digital"); d~pressed("sellerInBusiness: yes" || nl || "buyerIn: au" || nl || "viewerIn: gb"); call until d; t = textOf(d); call ok "DR09 a digital product: what is missing, by the names of this form", t~pos("`buyerIsBusiness` yes or no") > 0 & t~pos("customerIsBusiness") = 0, t
d~act("ready vat.invoice"); d~pressed("country: de" || nl || "prices: net" || nl || "line: 3 x 10.55 19%" || nl || "statedVat: 6.02"); call until d; t = textOf(d); call ok "DR09 an invoice is checked", t~pos("|The amount is not right|") > 0 & t~pos("Right would be: VAT 6.01") > 0 & t~pos("rounded always up") > 0, t
d~pressed("line: 45"); call ok "a line that is not whole is said, and nothing is asked", d~busy == "" & d~said~pos("A line is a price") = 1, d~said
d~act("sources"); call until d; call ok "the rules and their sources", textOf(d)~pos("GOV.UK") > 0
/* effects */
do w over "customer reputation legal security intervention"~makeArray(" ")
  d~act("ready effects." || w); call until d; d~pressed(app~box); call until d; t = textOf(d); say "    " w || ":" t~substr(max(1, t~pos("GB:") - 60), 400)~changeStr(nl, " / ")
  call ok "DR09 effects." || w || ": its example is answered in words", d~ready~answer \== .nil & t~pos("Show the whole answer") > 0 & d~said == "", d~said t
end
d~act("ready effects.legal"); call until d; call ok "DR09 no legal advice, from the start", textOf(d)~pos("gives no legal advice") > 0
d~pressed("{not json"); call ok "a case that cannot be read is said", d~said~pos("The case cannot be read") = 1 & d~busy == "", d~said
d~pressed('{"action":"X","facts":{},"rules":[{"id":"a","about":"X","effect":"FORBIDDEN"}]}'); call until d; call ok "DR09 a word that it does not know is refused in its own words", textOf(d)~pos("Something is missing or not right") > 0 & textOf(d)~pos("`rules[1].effect` is not one of the words that count here. One of: PROHIBITED") > 0, d~said textOf(d)
call ok "nothing of a question is on this computer", \inHome(home, "CHILD_CLOTHES")
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
inHome: procedure; use arg home, t; address system "grep -rl '"t"' '"home"/deskhome'" with output using (.array~new~~append("")) error stem e.; return rc = 0
rule: procedure; use arg sv, g, id; x = sv~askNow(.array~of(.array~of("rules.groups", args("group", g)))); out = .nil; do r over x[1]["DATA"]["rules"]; if r["rule"]["id"]~string == id then out = r["rule"]; end; return out
stage: procedure; use arg sv, e, s; x = sv~askNow(.array~of(.array~of("rules.endpoints", args("endpoint", e)))); v = x[1]["DATA"]["endpoints"][1]["stages"][s]; if v == .nil then return ""; return v~string
until: procedure; use arg d; do 600 while d~busy \== ""; call SysSleep 0.05; end; return
args: procedure; d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end; return d
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; do y over x~actions; t = t || " [" || y[1] || "]"; end; end; return t
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
tones: procedure; use arg b; o = .array~new; do x over b~blocks; o~append(x~tone); end; return o
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(1100)~strip; end
  return
::class TestApp
::attribute d
::attribute box
::attribute faults
::method init; self~faults = .array~new; self~box = ""
::method fillBox unguarded; use arg t, atEnd = .false; self~box = t
::method taskFromPage unguarded; use arg t, use = ""
::method serviceCame unguarded; use arg tag, a; signal on syntax; x = self~d~came(tag, a); return
syntax: self~faults~append(condition("O")~program condition("O")~position condition("O")~message); return
::method serviceChanged unguarded
::method usageCame unguarded
::method wentWrong unguarded; use arg o; self~faults~append(o~program o~position o~message)
::requires "DeskDecisions.cls"

/* live_cases.rex -- KC01-KC10, DL01-DL08: a person at the page Cases, with the real Teach bridge, a real Cornerman core and the real plugin cases.
 * rexx live_cases.rex TEACH PORT      The node must be new: it has no policy yet.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg teach port .
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); nl = "0a"x; no = random(1000, 9999)
call SysMkDir home"/deskhome"
app = .TestApp~new; sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState
d = .DeskDecisions~new(app, sv); app~d = d; app~decisions = d
d~enter; call until d; d~act("cases"); call until d; t = textOf(d); c = d~cases
call ok "KC09 no policy yet: a way to write one, and the examples", c~view == "POLICIES" & t~pos("No policy yet") > 0, t
d~act("casepolicies"); call until d; d~act("caseexample COMPLAINTS"); call ok "KC01 who, before anything is put in", c~box == "WHO" & c~policies~items = 0
d~pressed("me: Tom Dyer"); call ok "KC01 a name is not taken", c~who == "" & d~said~pos("No name") > 0, d~said; d~pressed("me: s-1"); call until d
do n over .array~of("COMPLAINTS", "REFERRALS"); d~act("casepolicies"); call until d; d~act("caseexample" n); call until d; end; t = textOf(d)
call ok "KC09 examples put in", c~policies~items = 2 & d~said~pos("REFERRALS is in, version 1") > 0, d~said
call ok "KC01 the roles of the policies, on trust", c~roles~makeString("L", " ") == "COMPLAINTS SERVICE SPECIALIST" & t~pos("on trust") > 0 & acts(d)~hasItem("d caserole SERVICE"), t
d~act("caserole COMPLAINTS"); call until d; t = textOf(d); call ok "KC02 an empty list says so; new ones may be opened", t~pos("No case waits") > 0 & acts(d)~hasItem("d casenew COMPLAINTS COMPLAINT"), t
/* open, attach, step */
k = "K-"no; d~act("casenew COMPLAINTS COMPLAINT"); d~pressed("case: Mrs Miller"); call ok "KC06 a name is not a number", d~said~pos("new number") > 0, d~said
d~pressed("case:" k); call until d; t = textOf(d); call ok "KC06 opened", c~view == "CASE" & t~pos("It is now: **new**") > 0, d~said t
call ok "KC03 what is missing, by name", t~pos("Missing: subject, conversation. It is then: looking.") > 0 & t~pos("Missing: conversation (withdrawal)") > 0 & \acts(d)~hasItem("d casestep TAKE_UP"), t
d~act("caseattach SUBJECT"); call ok "KC05 the form knows what", app~box~pos("what: SUBJECT") = 1; b = "what: SUBJECT" || nl || "sort: CUSTOMER" || nl || "system: CRM" || nl || "ref: a@b.example"
d~pressed(b); call until d; call ok "KC05 an address is refused, with its field; the form stays", d~said~pos("Nothing was changed. `ref`") = 1 & c~box~word(1) == "ATTACH" & c~sent == .nil, d~said
d~pressed("what: SUBJECT" || nl || "sort: CUSTOMER" || nl || "system: CRM" || nl || "ref: C-77"); call until d; t = textOf(d); call ok "KC05 attached and shown", d~said == "Attached." & t~pos("Subject (customer): `CRM C-77`") > 0, d~said t
d~act("caseattach CONVERSATION"); d~pressed("what: CONVERSATION" || nl || "sort: LETTER" || nl || "system: CRM" || nl || "ref: M-5"); call until d
call ok "KC03 now the step is open", acts(d)~hasItem("d casestep TAKE_UP") & textOf(d)~pos("What you can do now") > 0, textOf(d)
/* somebody else is faster */
x = sv~askNow(.array~of(.array~of("cases.step", args("request", '{"case":"' || k || '","by":"B-9","role":"COMPLAINTS","do":"TAKE_UP","key":"o' || no || '"}'))))
d~act("casestep TAKE_UP"); call until d; call ok "KC04 moved meanwhile: said, and shown as it is now", d~said~pos("The case has moved meanwhile") > 0 & textOf(d)~pos("It is now: **looking**") > 0, d~said textOf(d)
do z over .array~of("ASSESSMENT REPORT", "ANSWER SENT"); d~act("caseattach" z); d~pressed("what:" z~word(1) || nl || "sort:" z~word(2) || nl || "system: CRM" || nl || "ref: X-1"); call until d; end
d~act("casestep JUDGE"); call until d; call ok "KC04 one press, one step", d~said == "Done. The case is now: judged.", d~said
d~act("casepromise"); d~pressed("what: CALLBACK" || nl || "by:" ahead(2)); call until d
d~act("casestep CLOSE"); call ok "KC04 a step that ends the case asks first", d~busy == "" & textOf(d)~pos("End this case?") > 0; d~act("casestep CLOSE"); call until d; t = textOf(d); call ok "DL05 it ended with a promise open: said", d~said~pos("1 promise is still open.") > 0, d~said; call ok "KC04 then it is finished", t~pos("It is finished.") > 0 & t~pos("Judged") + t~pos("judge") > 0, d~said t
call ok "KC03 the history, with who and as what", t~pos(": attached subject, by S-1 as complaints") > 0 & t~pos(": close, now closed, by S-1 as complaints") > 0 & t~pos("by B-9 as complaints") > 0 & t~pos("does not fit") = 0, t
d~act("caselist"); call until d; call ok "KC02 finished ones only when wanted", textOf(d)~pos(k) = 0; d~act("caseended"); call until d; call ok "KC02 finished ones", textOf(d)~pos(k) > 0, textOf(d); d~act("caseended"); call until d
/* another role */
d~act("casewho"); d~pressed("me: S-2"); d~act("caserole SERVICE"); call until d; r = "R-"no
d~act("casenew REFERRALS SENSITIVE_REFERRAL"); d~pressed("case:" r); call until d; t = textOf(d); call ok "KC02 opened, and this role may not see it", d~said~pos("may not see it") > 0 & \acts(d)~hasItem("d caseone" r), d~said t; d~act("caseended"); call until d; t = textOf(d); call ok "KC02 that there is one is said", t~pos("1 case is there that this role may not see") > 0 & \acts(d)~hasItem("d caseone" r), t; d~act("caseended"); call until d
d~act("casenew REFERRALS REFERRAL"); d~pressed("case:" r || "B"); call until d; t = textOf(d); call ok "KC03 whose step it is", t~pos("Start: that is for specialist.") > 0, t
/* erase */
d~act("caseerase"); t = textOf(d); call ok "KC08 asked first, by its number", t~pos("Everything in case" r || "B") > 0 & acts(d)~hasItem("d caseeraseyes") & t~pos("cannot be brought back") > 0, t; d~act("caseno"); d~act("caseeraseyes"); call ok "KC08 not after a no", d~busy == ""
d~act("caseerase"); d~act("caseeraseyes"); call until d; call ok "KC08 erased", d~said~pos("is erased") > 0 & textOf(d)~pos(r || "B|") = 0, d~said
/* deadlines and promises */
d~act("casewho"); d~pressed("me: S-1"); d~act("caserole COMPLAINTS"); call until d; p1 = "P-"no; d~act("casenew COMPLAINTS COMPLAINT"); d~pressed("case:" p1); call until d; t = textOf(d)
call ok "DL05 the deadlines of the policy", t~pos("Taken up, by ") > 0 & t~pos(": still running.") > 0, t
d~act("casepromise"); call ok "DL06 the form knows what the policy lets promise", app~box~pos("what: CALLBACK") = 1, app~box
d~pressed("what: CALLBACK" || nl || "by:" ahead(90)); call until d; call ok "DL08 too far ahead: the rule says so, and the form stays", d~said~pos("Nothing was changed. The rule") = 1 & c~box == "PROMISE", d~said
d~pressed("what: CALLBACK" || nl || "by: 2020-01-01"); call until d; call ok "DL08 a day that is over", d~said~pos("Nothing was changed. `due`") = 1, d~said
d~pressed("what: CALLBACK" || nl || "by:" ahead(2)); call until d; t = textOf(d); call ok "DL06 promised", d~said == "Promised, by" ahead(2) || "." & t~pos("|Callback|By" ahead(2) || ", promised by S-1.") > 0, d~said t
i = 0; do x over acts(d); if x~startsWith("d casekept ") then i = x~word(3); end
d~act("casemove" i); d~pressed("by:" ahead(3)); call until d; t = textOf(d); call ok "DL07 moved, and the first day stays", d~said~pos("is moved to" ahead(3)) > 0 & t~pos("the first day was" ahead(2)) > 0, d~said t
d~act("casedue"); call until d; t = textOf(d); call ok "DL01 it stands in the list", c~view == "DUE" & t~pos("|" || p1 || "|Promised: callback, by" ahead(3)) > 0 & t~pos("|" || p1 || "|Deadline: taken up") > 0 & t~pos("|Late|") = 0, t
d~act("caseone" p1); call until d; d~act("casekept" i); call until d; t = textOf(d); call ok "DL07 kept", d~said == "The promise is kept." & \acts(d)~hasItem("d casekept" i) & t~pos("promise kept") > 0, d~said t
soon = .DateTime~new~toUtcTime~addSeconds(8)~isoDate~left(19) || "Z"; d~act("casepromise"); d~pressed("what: CALLBACK" || nl || "by:" soon); call until d; call ok "DL06 a time of the day", d~said == "Promised, by" soon~left(10) "at" soon~substr(12, 5) "UTC.", d~said
call SysSleep 9; d~act("casedue"); call until d; t = textOf(d); call ok "DL02 what is late stands on top", t~pos("|Late|") > 0 & t~pos("|" || p1 || "|Promised") > t~pos("|Late|") & t~pos("|" || p1 || "|Promised") < t~pos("|Later|"), t
d~act("caseone" p1); call until d; i = 0; do x over acts(d); if x~startsWith("d casekept ") then i = x~word(3); end; d~act("casekept" i); call until d; call ok "DL07 kept, but late", d~said == "The promise is kept, but late.", d~said
d~act("casepromise"); d~pressed("what: CALLBACK" || nl || "by:" ahead(2)); call until d; do x over acts(d); if x~startsWith("d casecancel ") then i = x~word(3); end; d~act("casecancel" i); d~act("casecancelyes" i); call until d; call ok "DL07 cancelled", d~said == "The promise is cancelled.", d~said
/* reminders: the policy reminds of a promise on its day */
d~act("casepromise"); d~pressed("what: CALLBACK" || nl || "by:" ahead(0)); call until d; d~act("casedue"); call until d; t = textOf(d); m = c~tells~items; say "     to tell:" m c~view d~said
call ok "RS01 somebody should be told today", t~pos("|Tell these people|") > 0 & t~pos("|" || p1 || "|For the role complaints: the promise callback is due on" ahead(0) || ".") > 0, t
d~act("caselist"); call until d; d~act("casedue"); call until d; call ok "RS03 looking marks nothing", c~tells~items = m, c~tells~items m
i = 0; do x over c~tells; if x["case"]~string == p1 then i = x["id"]~string; end; d~act("casetold" i); call until d; call ok "RS02 told: it does not come again", d~said~pos("does not come again") > 0 & c~tells~items = m - 1 & c~view == "DUE", d~said c~tells~items m
d~act("casewho"); d~pressed("me: S-2"); d~act("caserole SERVICE"); call until d
/* the same call twice */
d~act("casenew REFERRALS REFERRAL"); app~lose = .true; d~pressed("case:" r || "C"); call until d; t = textOf(d); call ok "KC07 not certain: the same can be sent again", acts(d)~hasItem("d caseagain") & d~said~pos("not certain") > 0, t
d~act("caseagain"); call until d; t = textOf(d); call ok "KC07 done once", c~sent == .nil & d~said~pos("is open") > 0 & t~pos("Case" r || "C") > 0, d~said t
d~act("casepolicy COMPLAINTS"); t = textOf(d); call ok "KC09 a policy in sentences", t~pos("Complaints may `TAKE_UP` from new to looking, once there is subject, conversation.") > 0 & t~pos("Service may not attach answer.") > 0 & t~pos("Everybody sees up to internal, and learns that there is more.") > 0, t
/* a suggested policy */
p = .DeskPut~new(app, sv); app~p = p; v = .DeskConversation~new("/x", "codex"); app~talk = v
bad = '{"name":"RETURNS","title":"Returns","ends":["DONE"],"opens":[{"id":"o","kind":"RETURN","state":"NEW","by":"SHOP"}],"attach":[{"id":"any"}],"steps":[{"id":"s","from":"NEW","do":"LOOK","to":"STUCK","by":"SHOP"}],"views":[{"id":"v","upTo":"INTERNAL"}]}'
do z over .array~of(bad, bad~changeStr("STUCK", "DONE")); v~entries~append(.DeskEntry~new("RULE", .DeskChanges~read("@@POLICY" || nl || z || nl || "@@END")[1][2], "WAITING")); i = v~entries~items; p~act("put", i, v); do 200 while v~entries[i]~data["ASKING"]; call SysSleep .05; end; end
x = p~block(v~entries[1], 1); say "    " x~text~changeStr(nl, " / "); call ok "KC09 one that cannot work is not published, and why", v~entries[1]~who == "WAITING" & x~text~pos("It was not published.") > 0 & x~actions~items = 3, x~text
call ok "KC09 one that can is", v~entries[2]~who == "IN" & p~block(v~entries[2], 2)~text~pos("Shop may `LOOK` from new to done.") > 0, v~entries[2]~said
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
ahead: procedure; use arg n; return .DateTime~new~toUtcTime~addDays(n)~isoDate~left(10)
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

/* unit_cases.rex -- the page Cases with no window and no network (KC01-KC10, REQ-00016825; DL01-DL10, REQ-00018159): every writing call is counted.
 * The way against the real plugin is live/live_cases.rex. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
.local~n = 0; .local~bad = 0; nl = "0a"x
P = '{"name":"RETURNS","title":"Returns","ends":["DONE"],"opens":[{"id":"o","kind":"RETURN","state":"NEW","by":"SHOP","owner":"DESK"}],"attach":[{"id":"a","what":"PHOTO","by":"SHOP","allow":false}],"steps":[{"id":"s","from":"NEW","do":"LOOK","to":"SEEN","by":"DESK","needs":[{"what":"PHOTO","sort":"BACK"}]},{"id":"t","from":"SEEN","do":"PAY_BACK","to":"DONE"}],"views":[{"id":"v","role":"DESK","upTo":"SECRET","above":"SHELL"}]}'
app = .App~new; sv = .Service~new(P); sv~app = app; d = .DeskDecisions~new(app, sv); app~d = d; c = d~cases
sv~state = "OUT"; d~act("cases"); call ok "signed out: nothing is asked", sv~asked~items = 0; sv~state = "IN"
d~act("cases"); d~pressed("me: x y"); call ok "KC01 a code", c~who == "" & d~said~pos("No name") > 0
d~pressed("me: u1"); call ok "KC01 roles from every part of a policy", c~who == "U1" & c~roles~makeString("L", " ") == "DESK SHOP", c~roles~makeString("L", " ")
d~act("caserole DESK"); r = sv~last("cases.find"); call ok "KC02 only open ones at first", r["notEnded"]~value & r["role"] == "DESK"
d~act("casestep PAY_BACK"); call ok "no step without a case", sv~writes = 0
sv~next = '{"case":"K-1","state":"SEEN","policy":"RETURNS","kind":"RETURN","open":[{"do":"PAY_BACK","to":"DONE"},{"do":"BACK","to":"NEW"}],"blocked":[],"othersMay":[]}'; d~act("caseone K-1")
d~act("casestep NOT_THERE"); call ok "KC04 only a step that Cornerman offers", sv~writes = 0
d~act("casestep PAY_BACK"); call ok "KC04 the last step asks first", sv~writes = 0 & c~asking == "STEP PAY_BACK"; d~act("caseno"); d~act("casestep PAY_BACK"); call ok "KC04 and asks again after a no", sv~writes = 0; d~act("casestep PAY_BACK"); r = sv~last("cases.step")
call ok "KC04 sent with the state that was shown", sv~writes = 1 & r["ifState"] == "SEEN" & r["by"] == "U1" & r["role"] == "DESK" & r["key"] \== .nil
sv~policyGone = .true; sv~next = '{"case":"K-2","state":"SEEN","policy":"OTHER","open":[{"do":"GO","to":"X"}]}'; d~act("caseone K-2"); d~act("casestep GO"); call ok "KC04 a policy that is not known: it asks rather than not", sv~writes = 1 & c~asking == "STEP GO"
keys = .stringTable~new; do 2000; keys[c~aKey] = 1; end; call ok "KC07 keys: a code, and not the same twice", keys~items > 1990 & c~aKey~verify(xrange("UPPER") || xrange("DIGIT") || "-") = 0, keys~items c~aKey
d~act("caseno"); d~act("caseattach"); n = sv~writes; do b over .array~of("what: A" || nl || "sort: B" || nl || "system: C", "hello", ""); d~pressed(b); end; call ok "KC05 not sent while something is empty", sv~writes = n
sv~next = '{"status":"INVALID","invalid":[{"field":"ref","problem":"must be a code"}]}'; d~pressed("what: a" || nl || "sort: b" || nl || "system: c" || nl || "ref: d"); call ok "KC05 refused: the field, and the form stays", d~said~pos("`ref` must be a code") > 0 & c~box == "ATTACH" & sv~writes = n + 1, d~said
d~act("caseeraseyes"); call ok "KC08 not without the question", sv~last("cases.erase")~items = 0
sv~next = "{}"; do t over "cases caselist casedue casenextdue caseone caseended casepolicies"~makeArray(" "); do o over .array~of("{}", '{"cases":"x","open":"y","blocked":[1],"policies":[1],"attached":3,"history":[2],"due":"x","more":true,"next":"n","deadlines":[1,{}],"promises":[2,{"due":"x"}]}'); sv~next = o; d~act(t "K-1"); x = textOf(d); end; end; call ok "odd answers break nothing", app~faults~items = 0, app~faults~makeString("L", " | ")
/* DL: the answers are those of the real plugin, cases v0.1-dev5, in recorded/cases_due.json */
rec = .JSON~new~fromJSON(charin("tests/recorded/cases_due.json", 1, chars("tests/recorded/cases_due.json")))
d~act("cases"); sv~next = asText(rec[7]["answer"]); d~act("casedue"); r = sv~last("cases.due"); t = textOf(d)
call ok "DL01 what is due, for the role", c~view == "DUE" & r["role"] == "DESK" & r["from"] == .nil & c~dueRows~items = 5, c~dueRows~items t
call ok "DL03 a promise and a deadline in words", t~pos("|K-1|Promised: callback, by 2027-01-01. With: complaints.") > 0 & t~pos("|K-2|Deadline: taken up, by 2027-01-04. With: complaints. The policy names no holidays") > 0 & acts(d)~hasItem("d caseone K-2"), t
call ok "DL09 only where the plugin says so", t~pos("answered, by 2027-02-25. With: complaints.|") > 0, t
x = asText(rec[7]["answer"])~changeStr('"asOf":"2026-12-31', '"asOf":"2027-01-01'); q = x~pos('"overdue":false', x~pos('2027-02-25')); x = x~left(q - 1) || '"overdue":true' || x~substr(q + 15); sv~next = x; d~act("casedue"); t = textOf(d)
call ok "DL02 late, today, later; by Cornerman's day", t~pos("|Late|") > 0 & t~pos("|Late|") < t~pos("|Today|") & t~pos("|Today|") < t~pos("|Later|") & tones(d)~pos("red amber") > 0, tones(d) t
sv~next = asText(rec[8]["answer"]); d~act("casedue"); call ok "DL04 there is more", acts(d)~hasItem("d casenextdue") & c~dueRows~items = 1; d~act("casenextdue"); r = sv~last("cases.due"); call ok "DL04 the next page is added", r["from"] == rec[8]["answer"]["next"] & c~dueRows~items = 2, r["from"]
sv~next = asText(rec[9]["answer"]); d~act("casedue"); call ok "DL01 nothing due is said", textOf(d)~pos("Nothing is due") > 0 & \acts(d)~hasItem("d casenextdue")
n = sv~writes; do z over .array~of("casepromise", "casekept p1", "casemove p1", "casecancel p1", "casecancelyes p1"); d~act(z); end; call ok "DL06 nothing is written without a case", sv~writes = n & c~box == ""
sv~next = asText(rec[12]["answer"]); d~act("caseone K-1"); t = textOf(d)
call ok "DL05 the case shows both", t~pos("Taken up, by 2027-01-04: still running. The policy names no holidays") > 0 & t~pos("|Callback|By 2027-01-01, promised by S-1.") > 0 & acts(d)~hasItem("d casekept p1"), t
do z over .array~of("casekept p9", "casemove p9", "casecancelyes p1"); d~act(z); end; call ok "DL07 only a promise that is shown, and no cancelling without the question", sv~writes = n & c~box == ""
d~act("casecancel p1"); call ok "DL07 cancelling asks", sv~writes = n & textOf(d)~pos("Cancel this promise?") > 0; d~act("caseno"); d~act("casecancelyes p1"); call ok "DL07 not after a no", sv~writes = n
d~act("casecancel p1"); d~act("casecancelyes p1"); r = sv~last("cases.settle"); call ok "DL07 then it is cancelled, with a key", sv~writes = n + 1 & r["do"] == "CANCEL" & r["id"] == "p1" & r["by"] == "U1" & r["key"] \== .nil & r["due"] == .nil
sv~next = asText(rec[12]["answer"]); d~act("caseone K-1"); d~act("casemove p1"); d~pressed("by:"); call ok "DL07 no day, nothing sent", sv~writes = n + 1; sv~next = asText(rec[13]["answer"]); d~pressed("by: 2027-01-08"); r = sv~last("cases.settle")
call ok "DL07 moved", r["do"] == "MOVE" & r["due"] == "2027-01-08" & d~said == "The promise is moved to 2027-01-08." & c~box == "", d~said
sv~next = asText(rec[12]["answer"]); d~act("caseone K-1"); d~act("casepromise"); d~pressed("what: callback"); call ok "DL06 a promise without a day is not sent", sv~last("cases.promise")~items = 0
sv~next = asText(rec[5]["answer"]); d~pressed("what: callback" || nl || "by: 2027-03-31"); r = sv~last("cases.promise"); call ok "DL06 sent as a code", r["what"] == "CALLBACK" & r["due"] == "2027-03-31" & r["id"] \== .nil & r["key"] \== .nil
call ok "DL08 forbidden: the rule's words, and the form stays", d~said~pos("Nothing was changed. The rule CALL-BACK allows") = 1 & c~box == "PROMISE", d~said
sv~next = "{}"; r = .DeskReach~new; call ok "DL10 the agent may look", wordPos("cases.due", r~READY_TOOLS) > 0 & wordPos("cases.reminders", r~READY_TOOLS) > 0
/* RS01-RS04: cases dev6, in recorded/case_reminders.json */
f = "tests/recorded/case_reminders.json"; rem = .JSON~new~fromJSON(charin(f, 1, chars(f))); sv~next = asText(rem[1]["answer"]); n = sv~writes; d~act("casedue"); r = sv~last("cases.reminders"); t = textOf(d)
call ok "RS01 who should be told, above what is due", r["role"] == c~role & t~pos("|Tell these people|") > 0 & t~pos("|K-1|For the role complaints: the promise callback is due on 2027-01-01.") > 0 & c~tells~items = 2, t
call ok "RS02 the app tells nobody, and says so", t~pos("Cornerman tells nobody: you do") > 0; i1 = rem[1]["answer"]["reminders"][1]["id"]
d~act("caseone K-1"); d~act("casedue"); d~act("caselist"); d~act("casedue"); call ok "RS03 looking marks nothing", sv~writes = n; d~act("casetold nosuch"); d~act("casetold"); call ok "RS02 only a reminder that is shown", sv~writes = n
sv~next = asText(rem[4]["answer"]); d~act("casetold" i1); r = sv~last("cases.reminded"); call ok "RS02 one, as the person", sv~writes = n + 1 & r["reminders"]~items = 1 & r["reminders"][1]["id"] == i1 & r["reminders"][1]["case"] == "K-1" & r["by"] == "U1" & d~said == "Written down. This reminder does not come again.", d~said
sv~next = asText(rem[1]["answer"]); d~act("casedue"); sv~next = asText(rem[5]["answer"]); d~act("casetold" i1); call ok "RS02 told before: no false success", d~said~pos("was not open any more") > 0, d~said
sv~next = asText(rem[2]["answer"]); d~act("casedue"); call ok "RS01 there are more", textOf(d)~pos("There are more.") > 0
x = asText(rem[1]["answer"])~changeStr('"overdue":false', '"overdue":true'); sv~next = x; d~act("casedue"); call ok "RS01 late is red", tones(d)~word(1) == "red" & textOf(d)~pos("is late. It was due on 2027-01-01") > 0, tones(d)
sv~noTool = "cases.reminders"; sv~next = asText(rec[7]["answer"]); d~act("casedue"); call ok "RS01 a plugin without reminders: the rest is there", c~tells~items = 0 & c~dueRows~items = 5 & d~said == "", d~said; sv~noTool = ""
/* KC09 */
o = .DeskPut~parse("@@POLICY" || nl || P || nl || "@@END"); x = ""; do b over .DeskCases~sentences(o["DATA"]); x = x "/" b~text; end
call ok "KC09 a policy in sentences", x == " / Desk may `LOOK` from new to seen, once there is photo (back). / Anybody may `PAY_BACK` from seen to done. / Shop may not attach photo. / Desk sees up to secret, and learns that there is more.", x
call ok "KC09 one without a name is not usable", .DeskPut~parse("@@POLICY" || nl || '{"title":"x"}' || nl || "@@END")~isA(.string)
call ok "KC09 read from an answer", .DeskChanges~read("a" || nl || "@@POLICY" || nl || P || nl || "@@END")[2][1] == "RULE"
/* KC10 */
r = .DeskReach~new; bad = ""; do t over "open attach step erase policy_put promise settle reminded"~makeArray(" "); if wordPos("cases." || t, r~READY_TOOLS) > 0 then bad = bad t; end; call ok "KC10 the agent gets no tool that changes a case", bad == "", bad
sv~none = .true; d~act("cases"); call ok "KC10 no plugin: said", d~said~pos("does not have the plugin for cases") > 0, d~said
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
asText: procedure; use arg o; return .JSON~new~toJSON(o)~changeStr("0a"x, "")~changeStr('": ', '":')
tones: procedure; use arg b; t = ""; do x over b~blocks; if x~kind == "CARD" then t = t x~tone; end; return t~space
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; end; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class App
::attribute d
::attribute faults
::method init; self~faults = .array~new
::method fillBox; use arg t, atEnd = .false
::method taskFromPage; use arg t, use = ""
::class Service
::attribute noTool
::attribute policy
::attribute app
::attribute state
::attribute asked
::attribute next
::attribute none
::attribute policyGone
::attribute host
::method init; self~noTool = ""; use arg p; self~policy = p; self~state = "IN"; self~asked = .array~new; self~next = "{}"; self~none = .false; self~policyGone = .false; self~host = "corner.example"
::method readUsage
::method last; use arg tool; do i = self~asked~items to 1 by -1; if self~asked[i][1] == tool then return self~asked[i][2]; end; return .directory~new
::method writes; n = 0; do x over self~asked; if wordPos(x[1], "cases.open cases.attach cases.step cases.erase cases.policy_put cases.promise cases.settle cases.reminded") > 0 then n = n + 1; end; return n
::method ask
  use arg tag, calls
  out = .array~new
  do c over calls
    r = .directory~new; if c[2]["request"] \== .nil then r = .JSON~new~fromJSON(c[2]["request"]~string)
    self~asked~append(.array~of(c[1], r)); a = .directory~new; a["OK"] = \self~none; a["CODE"] = ""; a["WORDS"] = ""; if self~none then a["CODE"] = "NO_RULES"; if c[1] == self~noTool then do; a["OK"] = .false; a["CODE"] = "NO_RULES"; end
    t = self~next; if c[1] == "cases.policies" & t == "{}" then if r["policy"] == .nil then t = '{"policies":[{"policy":"RETURNS"}]}'; else t = '{"policy":"RETURNS","text":' || self~policy || '}'
    a["DATA"] = .JSON~new~fromJSON(t); out~append(a)
  end
  signal on syntax
  x = self~app~d~came(tag, out); return
syntax: self~app~faults~append(tag condition("O")~program condition("O")~position condition("O")~message); return
::requires "DeskDecisions.cls"
::requires "DeskPut.cls"
::requires "DeskChanges.cls"
::requires "DeskReach.cls"

/* unit_cases.rex -- the page Cases with no window and no network (KC01-KC10, REQ-00016825): every writing call is counted.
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
sv~next = "{}"; do t over "cases caselist caseone caseended casepolicies"~makeArray(" "); do o over .array~of("{}", '{"cases":"x","open":"y","blocked":[1],"policies":[1],"attached":3,"history":[2]}'); sv~next = o; d~act(t "K-1"); x = textOf(d); end; end; call ok "odd answers break nothing", app~faults~items = 0, app~faults~makeString("L", " | ")
/* KC09 */
o = .DeskPut~parse("@@POLICY" || nl || P || nl || "@@END"); x = ""; do b over .DeskCases~sentences(o["DATA"]); x = x "/" b~text; end
call ok "KC09 a policy in sentences", x == " / Desk may `LOOK` from new to seen, once there is photo (back). / Anybody may `PAY_BACK` from seen to done. / Shop may not attach photo. / Desk sees up to secret, and learns that there is more.", x
call ok "KC09 one without a name is not usable", .DeskPut~parse("@@POLICY" || nl || '{"title":"x"}' || nl || "@@END")~isA(.string)
call ok "KC09 read from an answer", .DeskChanges~read("a" || nl || "@@POLICY" || nl || P || nl || "@@END")[2][1] == "RULE"
/* KC10 */
r = .DeskReach~new; bad = ""; do t over "open attach step erase policy_put"~makeArray(" "); if wordPos("cases." || t, r~READY_TOOLS) > 0 then bad = bad t; end; call ok "KC10 the agent gets no tool that changes a case", bad == "", bad
sv~none = .true; d~act("cases"); call ok "KC10 no plugin: said", d~said~pos("does not have the plugin for cases") > 0, d~said
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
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
::attribute policy
::attribute app
::attribute state
::attribute asked
::attribute next
::attribute none
::attribute policyGone
::attribute host
::method init; use arg p; self~policy = p; self~state = "IN"; self~asked = .array~new; self~next = "{}"; self~none = .false; self~policyGone = .false; self~host = "corner.example"
::method readUsage
::method last; use arg tool; do i = self~asked~items to 1 by -1; if self~asked[i][1] == tool then return self~asked[i][2]; end; return .directory~new
::method writes; n = 0; do x over self~asked; if wordPos(x[1], "cases.open cases.attach cases.step cases.erase cases.policy_put") > 0 then n = n + 1; end; return n
::method ask
  use arg tag, calls
  out = .array~new
  do c over calls
    r = .directory~new; if c[2]["request"] \== .nil then r = .JSON~new~fromJSON(c[2]["request"]~string)
    self~asked~append(.array~of(c[1], r)); a = .directory~new; a["OK"] = \self~none; a["CODE"] = ""; a["WORDS"] = ""; if self~none then a["CODE"] = "NO_RULES"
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

/* unit_decide.rex -- rules, releases, reviews, VAT and effects on the Decisions page, and rules that an agent suggests, with no
 * window and no network (DR01-DR11, REQ-00016653). The answers in recorded/ru_all.json were taken on 29 Dec 2026 from the real core
 * dev44 with the plugins rules dev23, effects dev2 and vat dev7. The whole way against those is live/live_rules.rex.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse source . . me; here = filespec("location", me); .local~n = 0; .local~bad = 0; nl = "0a"x
s = .stream~new(here"recorded/ru_all.json"); s~open("read"); rec = .JSON~new~fromJSON(s~charIn(1, s~chars)); s~close
app = .App~new; sv = .Service~new(rec); sv~app = app; d = .DeskDecisions~new(app, sv); app~d = d
WRITES = "rules.rule_put rules.rule_remove rules.release! rules.promote rules.rollback rules.review_close rules.endpoint_put"
d~enter; d~act("one mayRefund")
/* DR01-DR03 */
d~act("rules"); t = textOf(d)
call ok "DR01 the rules, their sources and state", t~pos("if amount > 500 then permitted -> no") > 0 & t~pos("In force. Source: Refund policy, part 3.") > 0, t
call ok "DR03 the hole in plain words", t~pos("When amount above 50, up to 500. For example: amount 275.") > 0, t
d~act("change refunds large"); d~pressed("rule: if amount > 700 then permitted -> no" || nl || "source: Ann" || nl || "from: tomorrow")
call ok "a day that is none is not sent", d~said~pos("`from` is a day") = 1 & sv~wrote(WRITES) = 0, d~said
do w over .array~of("2027-02-30", "2027-1-1", "20270101", "2027-13-01", "abcd-ef-gh", "0000-00-00"); if .DeskRules~isDay(w) then call ok "not a day:" w, .false; end; call ok "days", .DeskRules~isDay("2028-02-29") & \.DeskRules~isDay("2027-02-29")
d~pressed("rule: if amount > 700 then permitted -> no" || nl || "source:"); call ok "no rule without a source", sv~wrote(WRITES) = 0 & d~said~pos("Say where") = 1
d~pressed("just text"); call ok "text without a name is said", sv~wrote(WRITES) = 0 & d~said~pos("has no name before it") > 0, d~said
d~pressed("rule: if amount > 700 then permitted -> no" || nl || "title:" || nl || "source: Ann"); r = .JSON~new~fromJSON(sv~last("rules.rule_put")["rule"])
call ok "DR02 written once: changed, emptied and kept fields", sv~wrote(WRITES) = 1 & r["rule"]~string~pos("700") > 0 & r["title"] == .nil & r["source"] == "Ann" & r["id"] == "large" & sv~last("rules.rule_put")["agent"] == .nil, sv~last("rules.rule_put")["rule"]
d~act("rules"); n = sv~wrote(WRITES); d~act("awayyes"); call ok "DR03 nothing is taken away without the question", sv~wrote(WRITES) = n; d~act("away refunds large"); d~act("awayno"); d~act("awayyes"); call ok "and not after a no", sv~wrote(WRITES) = n
d~act("away refunds large"); d~act("awayyes"); call ok "taken away by the second press", sv~wrote(WRITES) = n + 1 & sv~last("rules.rule_remove")["rule"] == "large"
/* a plugin that says odd things */
sv~odd = .true; d~act("rules"); t = textOf(d); d~act("release"); t = t textOf(d); d~act("reviews"); t = t textOf(d); call ok "odd answers break nothing", app~faults~items = 0, app~faults~makeString("L", " | "); sv~odd = .false
/* DR04, DR05 */
d~act("list"); d~act("one mayRefund"); n = sv~wrote(WRITES); d~act("release"); t = textOf(d)
call ok "DR04 the page only checks", sv~wrote(WRITES) = n & t~pos("Release 1 of 2026-12-29.") > 0 & acts(d)~hasItem("d on live"), t
d~act("moveyes"); d~act("movegaps"); call ok "DR04 no step without the step being shown", sv~wrote(WRITES) = n & app~faults~items = 0, app~faults~makeString("L", " | ")
d~act("on live"); call ok "DR04 the holes wait for a press of their own", \acts(d)~hasItem("d moveyes") & acts(d)~hasItem("d movegaps") & sv~wrote(WRITES) = n
d~act("movegaps"); d~act("moveyes"); c = sv~last("rules.promote"); call ok "DR04 then one release, with the holes accepted and nothing else", sv~wrote(WRITES) = n + 1 & c["to"] == "live" & c["accept_gaps"]~value & c["accept_breaks"] == .nil
call ok "DR04 refused: in plain words, and the step stays open", d~said~pos("Not released.") = 1 & d~said~pos("accept_gaps") = 0 & d~desk~move \== .nil, d~said
d~act("moveno"); d~act("moveyes"); call ok "left as it is", sv~wrote(WRITES) = n + 1
/* DR07 */
d~act("reviews"); d~pressed("x"); call ok "DR07 nothing is closed that was not chosen", sv~wrote("rules.review_close") = 0
d~act("close 1 CHANGED"); d~pressed("Looked at it."); c = sv~last("rules.review_close"); call ok "DR07 closed as the person, no agent named", c["outcome"] == "CHANGED" & c["review"] == "1" & c["agent"] == .nil
/* DR09 */
d~act("ready vat.sale"); d~pressed("supply: goods" || nl || "sellerInBusiness: NO" || nl || "line: 3 X 1,045.50 food" || nl || "line: +.5 BOOK_PRINTED" || nl || "supplied: 2027-01-15"); q = sv~last("vat.sale")["request"]~string
call ok "DR09 the form as Cornerman takes it", q == '{"lines":[{"category":"FOOD","price":1045.50,"quantity":3},{"category":"BOOK_PRINTED","price":0.5}],"sellerInBusiness":false,"supplied":"2027-01-15","supply":"GOODS"}', q
call ok "DR09 what is missing comes into the form", app~box~pos("sellerInBusiness") > 0 & textOf(d)~pos("`supply` GOODS, SERVICES") > 0, app~box
n = sv~asked~items; do b over .array~of("line: abc STANDARD", "line: 1e5 STANDARD", "sellerInBusiness: maybe", "nothing here"); d~pressed(b); end; call ok "DR09 what cannot be meant is not sent", sv~asked~items = n & app~faults~items = 0, sv~asked~items - n
d~act("ready effects.legal"); call ok "DR09 the example as a person can change it", app~box~pos('"action": "RATE_CHANGE"') > 0 & app~box~makeArray(nl)~items > 5, app~box
d~pressed(app~box); t = textOf(d); call ok "DR09 a refused word with its place", t~pos("`sources` is needed: a list [ ].") > 0, t
d~act("words"); call ok "the words that it knows", textOf(d)~pos("CONTRACT_BREACH  the action breaks a contract") > 0
d~act("agentready"); call ok "DR10 to the agent, with the switch", app~use == "READY" & app~task~pos("effects.words first") > 0 & app~task~pos("codes only") > 0, app~task
/* RS05-RS07: effects dev8, in recorded/security*.json */
w1 = read("security_words.json"); a1 = read("security.json"); d~ready~init(d); sv~words = w1; d~act("ready effects.security"); call ok "RS05 it starts with the plugin's example", app~box~pos("PLACE_JUMP") > 0 & app~box~makeArray(nl)~items > 8, app~box
d~ready~came("ANSWER", .array~of(good(a1[1]["answer"]))); t = textOf(d)
call ok "RS06 held: rule, reason, what first", t~pos("|Purchase|A very serious concern: stop until a person has decided.") > 0 & t~pos("Your rule `large` says hold: Large sums only when it is surely the customer. (found: jump)") > 0 & t~pos("**First:** confirm by known channel.") > 0, t
call ok "RS06 open: what is not known", t~pos("Open: your rule `phone` would say hold. Not known: whether device is so: NEW_DEVICE") > 0, t
call ok "RS06 allowed is no proof, and not green", t~pos("|Read booking|") > 0 & t~pos("That is no proof that all is well.") > 0 & tones(d)~pos("green") = 0 & tones(d)~pos("red amber steel") > 0, tones(d)
call ok "RS06 words that met nothing, and the limit", t~pos("Details that no rule asks for: paid with.") > 0 & t~pos("This says nothing about the person.") > 0, t
d~ready~came("ANSWER", .array~of(good(a1[3]["answer"]))); t = textOf(d); call ok "RS06 no rule is no permission, and amber", t~pos("This is not a permission.") > 0 & tones(d)~word(1) == "amber", tones(d) t
d~ready~came("ANSWER", .array~of(good(a1[2]["answer"]))); t = textOf(d); call ok "RS06 no rules at all: said", t~pos("`rules` must have 1 to 60 entries.") > 0, t
d~act("agentready"); call ok "RS07 the agent is told the limits", app~task~pos("Say in no call who the person is") > 0 & app~task~pos("you do not carry out the action") > 0, app~task
sv~none = "effects vat"; d~act("ready vat.invoice"); d~pressed("country: DE" || nl || "line: 1 19"); call ok "DR11 a Cornerman without them", textOf(d)~pos("does not offer the VAT questions. The rest of this page works") > 0, d~said; sv~none = ""
/* DR08 */
p = .DeskPut~new(app, sv); app~p = p; c = .DeskConversation~new("/x", "codex"); app~talk = c
do x over .array~of("@@RULE" || nl || '{"id":"a","rule":"x"}', "@@RULE a b" || nl || '{"id":"a","rule":"x"}', "@@RULE g" || nl || '{"rule":"x"}', "@@RULE g" || nl || '{"id":"a b","rule":"x"}', "@@RULE g" || nl || '["id"]', "@@RULE g" || nl || '{"id":"a"}', "@@RULE g", "@@DECISION" || nl || '{"title":"x"}', "@@RULE g" || nl || '{"id":"a","rule":"x"} and more')
  if \.DeskPut~parse(x || nl || "@@END")~isA(.string) then call ok "DR08 not usable:" x, .false
end
r = .DeskChanges~read("a" || nl || "@@RULE g" || nl || '{"id":"a",' || nl || ' "rule":"x"}' || nl || "@@END" || nl || "@@CHANGE f" || nl || "@@FIND" || nl || "x" || nl || "@@WITH" || nl || "y" || nl || "@@END" || nl || "@@RULE g" || nl || "no end")
k = ""; do x over r; k = k x[1]; end; call ok "DR08 rules and changes in one answer", k == " TEXT RULE CHANGE BROKEN", k
n = sv~wrote(WRITES); c~entries~append(.DeskEntry~new("RULE", r[2][2], "WAITING")); x = p~block(c~entries[1], 1); p~act("putleave", 1, c); p~act("put", 1, c); call ok "DR08 left: nothing is written, not even by a later press", sv~wrote(WRITES) = n & c~entries[1]~who == "LEFT"
c~entries~append(.DeskEntry~new("RULE", "@@RULE refunds" || nl || '{"id":"large","rule":"if amount > 600 then permitted -> no"}' || nl || "@@END", "WAITING"))
p~act("put", 2, c); call ok "DR08 what stands there is shown first, and nothing written", sv~wrote(WRITES) = n & p~block(c~entries[2], 2)~text~pos("> 500") > 0
p~act("put", 2, c); call ok "DR08 the second press writes, and names the agent", sv~wrote(WRITES) = n + 1 & sv~last("rules.rule_put")["agent"] == "codex"
sv~state = "OUT"; c~entries~append(.DeskEntry~new("RULE", r[2][2], "WAITING")); call ok "DR08 signed out: no button", p~block(c~entries[3], 3)~actions~items = 0; sv~state = "IN"
sv~state = "IN"; n = sv~wrote(WRITES); c~entries~append(.DeskEntry~new("RULE", r[2][2], "WAITING")); k = c~entries~items; sv~press = .true; p~act("put", k, c); sv~press = .false; call ok "DR08 a second press while the first is on its way writes nothing more", sv~wrote(WRITES) = n + 1 & c~entries[k]~who == "IN", sv~wrote(WRITES) - n c~entries[k]~who
/* DR10 the switch and what the agent is told */
tmp = SysTempFileName("/tmp/desk-de-?????"); call SysMkDir tmp
call teach tmp"/all", '"name":"rules.call" "name":"effects.words" "name":"effects.legal" "name":"vat.sale"'; call teach tmp"/none", '"name":"rules.call"'
r = .DeskReach~new(tmp"/all", .false, .true, .array~new, .false, "d", .false, .false, .false, .true); y = r~settle; w = r~apply("claude-code", .array~of("claude"))~makeString("L", " ")
call ok "DR10 only those that this Cornerman has", y == "" & r~readyTools == "effects.words effects.legal vat.sale" & w~pos('"effects.words,effects.legal,vat.sale"') > 0, y r~readyTools
bad = ""; do x over WRITES~changeStr("!", "")~makeArray(" "); if wordPos(x, r~DECISION_TOOLS) > 0 | w~pos(x) > 0 | w~pos(x~changeStr(".", "_")) > 0 then bad = bad x; end; call ok "DR08 no agent is given a tool that writes", bad == "", bad
do x over "rules.hole_fill rules.case_put rules.process_run rules.merge rules.publish"~makeArray(" "); if wordPos(x, r~DECISION_TOOLS) > 0 then call ok "DR08" x, .false; end
r = .DeskReach~new(tmp"/none", .false, .true, .array~new, .false, "d", .false, .false, .false, .true); y = r~settle; call ok "DR11 without the plugins: given up and said", \r~ready & r~decisions & y~pos("without VAT, effects, cases, brands and matters.") > 0, y
call ok "DR10 off at the start, and kept with the conversation", kept(tmp)
t = told(.true, .false); u = told(.false, .true); v = told(.false, .false)
call ok "DR08 told how to suggest a rule, and who puts it in", t~pos("@@RULE name-of-the-group") > 0 & t~pos("No tool here writes a rule") > 0 & t~pos("the person does both") > 0 & t~pos("never make one up") > 0
call ok "DR10 told about effects and VAT only with the switch", u~pos("effects_words") > 0 & u~pos("never what somebody wrote") > 0 & u~pos("@@RULE") = 0 & t~pos("effects_words") = 0 & v~pos("@@RULE") + v~pos("effects_") = 0
address system "rm -rf '"tmp"'"
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
kept: procedure; use arg tmp; st = .DeskStore~new(tmp"/home"); c = .DeskConversation~new("/x"); was = c~ready; c~ready = .true; c~add(.DeskEntry~new("RULE", "@@RULE g", "IN BAD")); x = st~save(c); e = st~load(c~id); return \was & e~ready & \e~tasks & e~entries[1]~who == "IN BAD" & e~history~pos("The person put it in.") > 0
told: procedure
  use arg dec, rdy
  r = .DeskReach~new; r~decisions = dec; r~ready = rdy; x = .DeskRun~new(.DeskAgents~new, .AgentJob~new("the task", "", "", "ASK"), .array~new, .nil); x~workIn = "/w"; x~rules = ""; x~reach = r; x~agentIdNow = "claude-code"
  return x~prompt
teach: procedure
  parse arg file, offers
  call charout file, "#!/bin/sh" || "0a"x || 'case "$1" in version) echo "cornerman_teach_client 0.1-dev19";; *) cat >/dev/null; echo ' || "'"offers"'" || ";; esac" || "0a"x; call charout file
  address system "chmod 700 '"file"'"; return
read: procedure; use arg f; f = "tests/recorded/"f; return .JSON~new~fromJSON(charin(f, 1, chars(f)))
good: procedure; use arg x; a = .directory~new; a["OK"] = .true; a["CODE"] = ""; a["WORDS"] = ""; a["DATA"] = x; return a
tones: procedure; use arg b; t = ""; do x over b~blocks; if x~kind == "CARD" then t = t x~tone; end; return t~space
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; end; return t
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class App
::attribute d
::attribute p
::attribute talk
::attribute box
::attribute task
::attribute use
::attribute faults
::method init; self~faults = .array~new; self~box = ""
::method fillBox; use arg t, atEnd = .false; self~box = t
::method keep; use arg c
::method taskFromPage; use arg t, use = ""; self~task = t; self~use = use
::class Service
::attribute press
::attribute words
::attribute rec
::attribute app
::attribute state
::attribute asked
::attribute odd
::attribute none
::attribute host
::method init; use arg rec; self~rec = rec; self~state = "IN"; self~asked = .array~new; self~odd = .false; self~press = .false; self~words = .nil; self~none = ""; self~host = "corner.example"
::method readUsage
::method last; use arg tool; do i = self~asked~items to 1 by -1; if self~asked[i][1] == tool then return self~asked[i][2]; end; return .directory~new
::method wrote                       -- how many writing calls there were; rules.release counts without "try" only
  use arg tools; n = 0
  do x over self~asked; if x[1] == "rules.release" then do; if wordPos("rules.release!", tools) > 0 & x[2]["try"] == .nil then n = n + 1; end; else if wordPos(x[1], tools) > 0 then n = n + 1; end
  return n
::method ask
  use arg tag, calls
  out = .array~new; do c over calls; self~asked~append(c); out~append(self~answerTo(c[1], c[2])); end
  if self~press & tag~word(2) == "WRITE" then do; self~press = .false; self~app~p~act("put", tag~word(4), self~app~talk); end
  signal on syntax
  if tag~word(1) == "put" then self~app~p~came(tag~word(2), tag~word(4), self~app~talk, out); else x = self~app~d~came(tag, out)
  return
syntax: self~app~faults~append(tag condition("O")~program condition("O")~position condition("O")~message); return
::method answerTo private
  use arg tool, args
  a = .directory~new; a["OK"] = .true; a["CODE"] = ""; a["WORDS"] = ""; a["DATA"] = .nil
  if wordPos(tool~left(tool~pos(".") - 1), self~none) > 0 then do; a["OK"] = .false; a["CODE"] = "NO_RULES"; a["WORDS"] = "x"; return a; end
  if self~odd then do; o = .directory~new; do k over "endpoints rules groups gaps findings reviews changes definition moves"~makeArray(" "); o[k] = "odd"; end; o["stages"] = .directory~new; a["DATA"] = o; return a; end
  if tool == "effects.words" & self~words \== .nil then do; a["DATA"] = self~words; return a; end
  select case tool
    when "rules.endpoints" then k = "ru_info"
    when "rules.endpoint_get" then k = "ru_def"
    when "rules.groups" then k = "ru_book"
    when "rules.coverage" then k = "ru_check"
    when "rules.release" then k = "ru_try"
    when "rules.data" then k = "ru_data"
    when "rules.impact" then k = "ru_impact"
    when "rules.promote" then do; a["OK"] = .false; a["CODE"] = "CONFLICT"; a["WORDS"] = self~rec["ru_refused"]["detail"]~string; return a; end
    when "rules.reviews" then k = "ru_reviews"
    when "effects.words" then k = "rd_words"
    when "vat.sale" then k = "rd_needs"
    when "effects.legal" then k = "rd_legal"
    otherwise do; a["DATA"] = .directory~new; return a; end
  end
  a["DATA"] = self~rec[k]; return a
::requires "DeskDecisions.cls"
::requires "DeskPut.cls"
::requires "DeskChanges.cls"
::requires "DeskStore.cls"
::requires "DeskAgents.cls"

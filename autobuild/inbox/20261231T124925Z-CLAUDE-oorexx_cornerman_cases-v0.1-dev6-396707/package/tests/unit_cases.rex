/* unit_cases.rex -- what the judge does not cover: the model asked directly, texts about people, the chain, keys, versions, erasing, lists.
 *  CA01 to CA14. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0; s = .MemoryStore~new; ex = .CasesWords~examples; tick = 0
do n over ex~allIndexes~sort; call ok "CA01 the example" n "can be sent as it is", is("policy", '{"by":"T","policy":'ex[n]'}') == "PUBLISHED"; end
call ok "CA01 the same again is no new version", is("policy", '{"by":"T","policy":'ex["COMPLAINTS"]'}') == "UNCHANGED"
/* CA02 each problem is named */
base = '{"name":"X","opens":[{"id":"o","state":"A"@}],"attach":[{"id":"a"#}],"steps":[{"id":"s","from":"A","do":"GO","to":"B"$}],"views":[{"id":"v","upTo":"INTERNAL"}],"ends":["%"]}'
call ok "a small policy is fit", trial(base, "", "", "", "B") == "FIT", trial(base, "", "", "", "B")
call ok "CA02 no way to an end", trial(base, "", "", "", "A")~pos("never comes to an end") > 0
call ok "CA02 needs what nobody may attach", trial(base, "", ',"what":"NOTE"', ',"needs":[{"what":"LETTER"}]', "B")~pos("nobody may attach") > 0
call ok "CA02 acts and does not see", trial(base, ',"secrecy":"SECRET"', "", ',"by":"CLERK"', "B")~pos("CLERK") > 0
call ok "CA02 a state that nobody reaches", trial(base, "", ',"state":"Z"', "", "B")~pos("no case reaches the state Z") > 0
call ok "CA02 a word that is not known", trial(base, ',"secrecy":"PRIVATE"', "", "", "B")~pos("422") = 1
/* a complaint from beginning to end */
W = '"case":"K-1","by":"B-1","role":"COMPLAINTS"'
call ok "opened", is("open", '{"case":"K-1","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}') == "OPENED"
a = said("next", '{"case":"k-1","role":"COMPLAINTS"}'); call ok "CA03 what is missing", a["open"]~items = 0 & a["blocked"][1]["missing"]~items = 2 & a["blocked"][1]["do"] == "TAKE_UP"
a = said("next", '{"case":"K-1","role":"SERVICE"}'); call ok "CA03 who may", a["othersMay"][1]["roles"][1] == "COMPLAINTS"
do t over .array~of("e1 SUBJECT CUSTOMER", "e2 CONVERSATION CALL"); parse var t i w1 w2; call ok "attached" i, is("attach", '{'W',"id":"'i'","what":"'w1'","sort":"'w2'","system":"CRM","ref":"C-42"}') == "ATTACHED"; end
call ok "CA04 taken up", is("step", '{'W',"do":"TAKE_UP","ifState":"NEW"}') == "MOVED"; call ok "CA04 not twice by accident", is("step", '{'W',"do":"TAKE_UP","ifState":"NEW"}') == "409"
call ok "CA04 missing", is("step", '{'W',"do":"JUDGE"}') == "MISSING"; call ok "an assessment", is("attach", '{'W',"id":"e3","what":"ASSESSMENT","sort":"FAULT_OURS","standing":"ASSESSMENT","system":"FILES","ref":"F-1"}') == "ATTACHED"; call ok "judged", is("step", '{'W',"do":"JUDGE"}') == "MOVED"
call ok "CA04 forbidden by a rule", is("attach", '{"case":"K-1","by":"S-1","role":"SERVICE","id":"e4","what":"ANSWER","sort":"SENT","system":"MAIL","ref":"M"}') == "FORBIDDEN"
call ok "an answer", is("attach", '{'W',"id":"e4","what":"ANSWER","sort":"SENT","system":"MAIL","ref":"M"}') == "ATTACHED"; a = said("step", '{'W',"do":"CLOSE"}'); call ok "closed", a["state"] == "CLOSED" & a["ended"]~string = 1
/* CA12 the model asked directly */
p = .CasesDesk~new(s, now())~policy("COMPLAINTS"); c = .RelationshipCase~new("Q", "COMPLAINT", "NEW", .DateTime~new, "HIGH", "INTERNAL"); r = .RelationshipCaseEngine~new(.CasesRelease~new(p, "x"))~transition(c, .RelationshipCaseCommand~new("1", "TAKE_UP", "B", "COMPLAINTS")); call ok "CA12 the model says the same", r~code == "CASE_TRANSITION_REQUIREMENT_MISSING", r~code
/* CA07 */
do t over .array~of('"ref":"tom@example.com","sort":"CALL"', '"ref":"Tom Dyer","sort":"CALL"', '"ref":"P","sort":"CALL","text":"he was angry"'); call ok "CA07 refused:" t, is("attach", '{'W',"id":"e9","what":"CONVERSATION","system":"PHONE",'t'}') == "422"; end
/* CA08 the chain: a changed entry is noticed */
a = said("get", '{"case":"K-1","role":"COMPLAINTS"}'); call ok "CA08 the history", a["history"]~items = 8 & a["chainWhole"]~string = 1 & a["history"][4]["by"] == "B-1" & a["history"][4]["do"] == "TAKE_UP" & a["history"][4]["policyVersion"] = 1, a["history"]~items
k = "C|K-1"; keep_ = s~get(k); x = s~put(k, keep_~changeStr('"do":"JUDGE"', '"do":"FORGE"')); call ok "CA08 a change is noticed", said("get", '{"case":"K-1","role":"COMPLAINTS"}')["chainWhole"]~string = 0; x = s~put(k, keep_)
/* CA05 a new version: open cases go on by the old steps, views follow the new one at once */
call ok "a second case", is("open", '{"case":"K-2","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}') == "OPENED"
v2 = ex["COMPLAINTS"]~changeStr('"do":"TAKE_UP"', '"do":"START"')~changeStr('"views":[', '"views":[{"id":"no-service","role":"SERVICE","upTo":"PUBLIC","above":"HIDE"},'); a = said("policy", '{"by":"T","policy":'v2'}'); call ok "CA05 version 2", a["status"] == "PUBLISHED" & a["version"] = 2, .RulesSay~json(a)
a = said("next", '{"case":"K-2","role":"COMPLAINTS"}'); call ok "CA05 the old step", a["blocked"][1]["do"] == "TAKE_UP" & a["policyVersion"] = 1; call ok "CA05 the new view", is("get", '{"case":"K-2","role":"SERVICE"}') == "404"
call ok "CA06 not seen is not there", ask("get", '{"case":"K-2","role":"SERVICE"}')["body"]~changeStr("K-2", "K-7") == ask("get", '{"case":"K-7","role":"SERVICE"}')["body"]
call ok "CA06 who opens and does not see", said("open", '{"case":"K-3","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}')~hasIndex("state") = 0; a = said("next", '{"case":"K-3","role":"COMPLAINTS"}'); call ok "CA05 a new case has the new steps", a["blocked"][1]["do"] == "START"
/* CA11 */
a = said("find", '{"role":"COMPLAINTS","system":"CRM","ref":"C-42"}'); call ok "CA11 by subject", a["cases"]~items = 1 & a["cases"][1]["case"] == "K-1"; call ok "CA11 not finished", said("find", '{"role":"COMPLAINTS","notEnded":true}')["cases"]~items = 2; call ok "CA11 by state", said("find", '{"role":"COMPLAINTS","state":"closed"}')["cases"]~items = 1; call ok "CA11 by role", said("find", '{"role":"SERVICE"}')["cases"]~items = 0
call ok "CA11 erased", is("erase", '{'W'}') == "ERASED"; left_ = ""; do z over s~d~allIndexes; if s~get(z)~pos("C-42") + z~pos("C-42") + s~get(z)~pos("B-1") > 0 then left_ = left_ z; end; call ok "CA11 nothing is left", left_ == "", left_; call ok "CA11 the number is gone", is("open", '{"case":"K-1","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"COMPLAINTS"}') == "409"
call ok "CA14 whose word the role is", said("words", "")["role"]~pos("what the caller says") > 0
/* every status that can come has its word */
l = said("words", "")["words"]["status"]; call ok "the words of the statuses", l~hasIndex("MISSING") & l~hasIndex("FORBIDDEN") & l~hasIndex("RESTRICTED")
/* ---- promises and deadlines, dev3 */
s = .MemoryStore~new; tick = 0; P0 = '{"by":"T","policy":'; V = '"case":"P-1","by":"S-1","role":"SERVICE"'; W = '"case":"P-1","by":"B-1","role":"COMPLAINTS"'
x = is("policy", P0 || ex["COMPLAINTS"]'}'); x = is("open", '{"case":"P-1","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}')
a = said("next", '{"case":"P-1","role":"SERVICE"}'); call ok "CA15 two deadlines run by themselves", a["due"]~items = 2 & a["due"][1]["id"] == "TAKEN-UP" & a["due"][1]["due"] == "2026-12-31T23:59:59Z" & a["due"][2]["due"] == "2027-02-23T23:59:59Z", .RulesSay~json(a)
call ok "CA16 it says that it knows no holidays there", a["due"][1]["beyondHolidays"]~string = 1
a = said("promise", '{'V',"id":"p1","what":"CALLBACK","due":"2026-12-30","key":"k1"}'); call ok "CA17 a callback", a["status"] == "PROMISED" & a["due"] == "2026-12-30T23:59:59Z", .RulesSay~json(a)
a = said("promise", '{'V',"id":"p1","what":"CALLBACK","due":"2026-12-30","key":"k1"}'); call ok "CA09 the same key again", a["again"]~string = 1
o = ask("promise", '{'V',"id":"p2","what":"CALLBACK","due":"2027-03-01"}'); a = o["said"]; call ok "CA17 too far ahead", a["status"] == "FORBIDDEN" & a["latest"] == "2027-01-05T23:59:59Z" & o["decided"], o["body"]
o = ask("promise", '{'V',"id":"p2","what":"REFUND","due":"2027-03-01"}'); call ok "CA17 not this role", o["said"]["status"] == "OTHER_ROLE" & \o["decided"], o["body"]
call ok "CA17 the past", is("promise", '{'V',"id":"p2","what":"CALLBACK","due":"2026-12-28"}') == "422"; call ok "CA17 no text", is("promise", '{'V',"id":"p2","what":"Ring Mrs Smith","due":"2026-12-30"}') == "422"; call ok "CA17 no such day", is("promise", '{'V',"id":"p2","what":"CALLBACK","due":"2027-02-30"}') == "422"
/* CA30 within and unit: 29 December, two working days, a policy without holidays */
a = said("promise", '{'V',"id":"w1","what":"CALLBACK","within":2,"unit":"WORKDAYS"}'); call ok "CA30 two working days", a["status"] == "PROMISED" & a["due"] == "2026-12-31T23:59:59Z", .RulesSay~json(a); a = said("promise", '{'V',"id":"w2","what":"CALLBACK","within":9,"unit":"WORKDAYS"}'); call ok "CA30 the limit of a rule holds for it too", a["status"] == "FORBIDDEN", .RulesSay~json(a)
do t over .array~of('"within":2', '"unit":"DAYS"', '"within":2,"unit":"DAYS","due":"2026-12-30"', '"within":0,"unit":"DAYS"', '"within":2,"unit":"FORTNIGHTS"'); call ok "CA30 refused" t, is("promise", '{'V',"id":"w3","what":"CALLBACK",'t'}') == "422"; end; call ok "CA30 not with KEEP", is("settle", '{'V',"id":"w1","do":"KEEP","within":1,"unit":"DAYS"}') == "422"
a = said("settle", '{'W',"id":"w1","do":"MOVE","within":3,"unit":"DAYS"}'); call ok "CA30 moved so too", a["due"] == "2027-01-01T23:59:59Z", .RulesSay~json(a); x = is("settle", '{'W',"id":"w1","do":"CANCEL"}')
a = said("settle", '{'W',"id":"P1","do":"MOVE","due":"2027-01-04T12:00:00Z"}'); call ok "CA18 moved", a["status"] == "MOVED"; a = said("get", '{"case":"P-1","role":"SERVICE"}')["promises"][1]; call ok "CA18 the first date stays", a["firstDue"] == "2026-12-30T23:59:59Z" & a["due"] == "2027-01-04T12:00:00Z" & a["moved"] = 1 & \a~hasIndex("movedLate"), .RulesSay~json(a)
late = "2027-01-04T12:00:01Z"; o = .CasesDoor~ask(s, late, "due", '{"role":"SERVICE","overdue":true}'); call ok "CA19 overdue", o["said"]["due"]~items = 2 & o["body"]~pos('"sort":"PROMISE"') > 0, o["body"]
o = .CasesDoor~ask(s, late, "settle", '{'V',"id":"p1","do":"KEEP"}'); call ok "CA18 kept late, and nothing to pay", o["said"]["status"] == "KEPT_LATE" & \o["decided"], o["body"]; o = .CasesDoor~ask(s, late, "settle", '{'V',"id":"p1","do":"KEEP"}'); call ok "CA18 once only", o["status"] = 409
a = said("get", '{"case":"P-1","role":"SERVICE"}'); call ok "CA18 the history", a["history"][7]["what"] == "PROMISE_KEPT_LATE" & a["history"][6]["what"] == "PROMISE_MOVED" & a["history"][2]["due"] == "2026-12-30T23:59:59Z" & a["chainWhole"]~string = 1, .RulesSay~json(a["history"])
k = "C|P-1"; keep_ = s~get(k); x = s~put(k, keep_~changeStr('"due":"2026-12-30T23:59:59Z","from"', '"due":"2027-12-30T23:59:59Z","from"')); y = keep_ \== s~get(k); call ok "CA18 a changed date in the history is noticed", y & said("get", '{"case":"P-1","role":"SERVICE"}')["chainWhole"]~string = 0, y; x = s~put(k, keep_)
/* an end stops the deadline, and an open promise is said */
x = is("promise", '{'W',"id":"p3","what":"LETTER","due":"2027-01-20","secrecy":"RESTRICTED"}'); x = is("promise", '{'W',"id":"p4","what":"LETTER","due":"2027-01-21"}'); x = is("attach", '{'W',"id":"e1","what":"CONVERSATION","sort":"WITHDRAWAL","system":"CRM","ref":"1"}'); a = said("step", '{'W',"do":"WITHDRAW"}'); call ok "an end with an open promise", a["ended"]~string = 1 & a["openPromises"] = 1, .RulesSay~json(a)
a = said("due", '{"role":"SERVICE"}'); call ok "CA19 the promise stays, the deadline is over, the hidden one is not named", a["due"]~items = 1 & a["due"][1]["id"] == "p4" & a["more"]~string = 0, .RulesSay~json(a)
call ok "CA19 a hidden promise is not there", is("settle", '{'V',"id":"p3","do":"KEEP"}') == "404"
/* CA20 by name */
base = '{"name":"X","opens":[{"id":"o","state":"A"}],"attach":[{"id":"a"}],"steps":[{"id":"s","from":"A","do":"GO","to":"B"}],"views":[{"id":"v","upTo":"INTERNAL"}],"ends":["B"]@}'
do t over .array~of('"deadlines":[{"id":"d","within":3,"unit":"DAYS"}]|FIT', '"deadlines":[{"id":"d","within":3,"unit":"DAYS","stops":["A"]}]|stops where it starts', '"deadlines":[{"id":"d","within":3,"unit":"DAYS","starts":"Q"}]|no case reaches the state Q', '"deadlines":[{"id":"d","within":3,"unit":"DAYS","stops":["Q"]}]|no case reaches the state Q', '"deadlines":[{"id":"d","unit":"DAYS"}]|422', '"deadlines":[{"id":"d","within":3}]|422', '"deadlines":[{"id":"d","within":3,"unit":"YEARS"}]|422', '"promises":[{"id":"m","do":"MAKE"}]|nobody may keep', '"promises":[{"id":"m","what":"CALLBACK","do":"MAKE"},{"id":"k","what":"CALBACK","do":"KEEP"}]|nobody may', '"promises":[{"id":"m","do":"MAKE","by":"AUDIT"},{"id":"k","do":"KEEP"}]|FIT', '"calendar":{"holidays":["25 December"]}|422', '"calendar":{"workdays":["MONDAY"]}|422')
  parse var t q "|" w; g = trial(base, ","q, "", "", ""); call ok "CA20" q, g~pos(w) > 0, g; end
/* CA22 what dev1 stored: no promises in the case, eight words in its line */
s = .MemoryStore~new; old = .json~new~fromJson(ex["REFERRALS"]); x = is("policy", P0 || ex["REFERRALS"]'}'); x = is("open", '{"case":"R-1","policy":"REFERRALS","kind":"REFERRAL","by":"S","role":"SERVICE"}')
do k over s~d~allIndexes; if k~left(2) == "X|" then x = s~put(k, s~get(k)~subword(1, 8)); end; call ok "CA22 the list", said("due", '{"role":"SERVICE"}')["due"]~items = 0; call ok "CA22 a step", is("step", '{"case":"R-1","by":"E","role":"SPECIALIST","do":"START"}') == "MOVED"; call ok "CA22 no word on promises", is("promise", '{"case":"R-1","by":"E","role":"SPECIALIST","id":"p","what":"CALLBACK","due":"2027-01-05"}') == "NO_RULE"
/* many cases: how long the list takes */
s = .MemoryStore~new; x = is("policy", P0 || ex["COMPLAINTS"]'}'); do i = 1 to 1000; x = is("open", '{"case":"M-'i'","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}'); end
call time "R"; a = said("due", '{"role":"SERVICE","limit":50}'); e = time("E"); say "LIST over 1,000 cases with 2,000 deadlines:" format(e, , 2) "s"; call ok "CA19 fifty of many, in time", a["due"]~items = 50 & a["more"]~string = 1 & e < 1.5, e
say "UNIT" bad "FAIL"; exit bad > 0
trial: procedure expose s tick; use arg p, a, b, c, d; o = said("policy", '{"by":"T","try":true,"policy":' || p~changeStr("@", a)~changeStr("#", b)~changeStr("$", c)~changeStr("%", d) || '}'); if o~hasIndex("invalid") then return "422" o["invalid"][1]["field"]; if o~hasIndex("problems") then if o["problems"]~items > 0 then return o["problems"]~makeString("L", "; "); return o["status"]
now: procedure expose tick; tick = tick + 1; return "2026-12-29T10:" || (tick % 60)~right(2, 0) || ":" || (tick // 60)~right(2, 0) || "Z"
ask: procedure expose s tick; use arg op, b; o = .CasesDoor~ask(s, now(), op, b); if o~hasIndex("fault") then say "FAULT" op b o["fault"]; return o
said: procedure expose s tick; use arg op, b; return .json~new~fromJson(ask(op, b)["body"])
is: procedure expose s tick; use arg op, b; o = ask(op, b); if o["status"] \= 200 then return o["status"]; return o["said"]["status"]
ok: procedure expose bad; use arg what, is_, more = ""; if is_ then say "PASS" what; else do; say "FAIL" what more; bad += 1; end; return
::requires "RulesCrypto.cls"
::requires "MemoryStore.cls"
::requires "CasesDoor.cls"

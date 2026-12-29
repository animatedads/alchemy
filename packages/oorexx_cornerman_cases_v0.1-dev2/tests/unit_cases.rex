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

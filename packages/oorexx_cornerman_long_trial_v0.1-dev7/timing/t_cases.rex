/* t_cases.rex -- the time of one call of a plugin, at the plugin and without the core. Needs the plugin and RulesCrypto on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
s = .MemoryStore~new; ex = .CasesWords~examples; now = "2027-01-04T09:00:00Z"; o = .CasesDoor~ask(s, now, "policy_put", '{"by":"T","policy":'ex["COMPLAINTS"]'}'); if o["status"] \= 200 then o = .CasesDoor~ask(s, now, "policy", '{"by":"T","policy":'ex["COMPLAINTS"]'}')
if o["status"] \= 200 then do; say "no policy:" o["status"] o["body"]~left(200); exit 1; end
c = .Clock~new("cases.open"); do i = 1 to 103; c~start; o = .CasesDoor~ask(s, now, "open", '{"case":"K-'i'","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}'); c~stop(o["status"] = 200, o["body"]~length); end; c~say
c = .Clock~new("cases.attach"); do i = 1 to 103; c~start; o = .CasesDoor~ask(s, now, "attach", '{"case":"K-1","by":"B-1","role":"COMPLAINTS","id":"e'i'","what":"CONVERSATION","sort":"CALL","system":"CRM","ref":"C-'i'"}'); c~stop(o["status"] = 200, o["body"]~length); end; c~say
c = .Clock~new("cases.next (case with 100 pieces)"); do i = 1 to 103; c~start; o = .CasesDoor~ask(s, now, "next", '{"case":"K-1","role":"COMPLAINTS"}'); c~stop(o["status"] = 200, o["body"]~length); end; c~say
c = .Clock~new("cases.next (new case)"); do i = 1 to 103; c~start; o = .CasesDoor~ask(s, now, "next", '{"case":"K-2","role":"COMPLAINTS"}'); c~stop(o["status"] = 200, o["body"]~length); end; c~say
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "CasesDoor.cls"
::requires "MemoryStore.cls"

/* l_cases.rex -- cases.next and cases.get on a case with 300 things attached, the most that a case holds.
 *  Architecture: Tom Dyer. This program: Claude (Sonnet 5.6), 2026-12-31. */
s = .MemoryStore~new; ex = .CasesWords~examples; now = "2027-01-04T09:00:00Z"
o = .CasesDoor~ask(s, now, "policy_put", '{"by":"T","policy":'ex["COMPLAINTS"]'}'); if o["status"] \= 200 then o = .CasesDoor~ask(s, now, "policy", '{"by":"T","policy":'ex["COMPLAINTS"]'}')
if o["status"] \= 200 then do; say "FAIL no policy:" o["status"] o["body"]~left(200); exit 1; end
o = .CasesDoor~ask(s, now, "open", '{"case":"K-1","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}')
do i = 1 to 300
  o = .CasesDoor~ask(s, now, "attach", '{"case":"K-1","by":"B-1","role":"COMPLAINTS","id":"e'i'","what":"CONVERSATION","sort":"CALL","system":"CRM","ref":"C-'i'"}')
  if o["status"] \= 200 then do; say "FAIL attach" i o["body"]~left(200); exit 1; end
end
do op over .array~of("next", "get")
  c = .Clock~new(op": a case with 300 things")
  do i = 1 to .Calls~of(20) + 3
    c~start; o = .CasesDoor~ask(s, now, op, '{"case":"K-1","role":"COMPLAINTS"}'); c~stop(o["status"] = 200, o["body"]~length)
    if c~worst > 2 & i >= 8 then leave
  end
  c~say
end
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "CasesDoor.cls"
::requires "MemoryStore.cls"

/* l_grounds.rex -- grounds.weigh at its limits: 200 claims, 200 decisions, and as much evidence as 1,000 pieces or the 64 KB of a request allow.
 *  Architecture: Tom Dyer. This program: Claude (Sonnet 5.6), 2026-12-31. */
now = "2027-01-04T09:00:00Z"
cl = .MutableBuffer~new; de = .MutableBuffer~new
do i = 1 to 200; cl~append(',{"id":"C'i'"}'); de~append(',{"id":"D'i'","restsOn":["C'i'"]}'); end
head = '{"claims":['cl~string~substr(2)'],"decisions":['de~string~substr(2)'],"evidence":['
ev = .MutableBuffer~new; n = 0
do i = 1 to 1000
  c = (i - 1) // 200 + 1
  one = ',{"id":"E'i'","claim":"C'c'","kind":"'word("SUPPORT SUPPORT REBUT", 1 + i // 3)'","source":"s'i'","class":"'word("TESTIMONY DOCUMENTARY", 1 + i // 2)'"}'
  if length(head) + ev~length + one~length + 2 > 65536 then leave
  ev~append(one); n = n + 1
end
big = head || ev~string~substr(2)']}'
c = .Clock~new("weigh: 200 claims," n "evidence")
do i = 1 to .Calls~of(20) + 3
  c~start; o = .GroundsDoor~ask(now, "weigh", big); if o["status"] \= 200 then say o["body"]~left(300); c~stop(o["status"] = 200, o["body"]~length)
  if c~worst > 2 & i >= 8 then leave
end
c~say
say "SIZE request" big~length "bytes; the 64 KB of a request stop before 1,000 pieces of evidence"
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "GroundsDoor.cls"

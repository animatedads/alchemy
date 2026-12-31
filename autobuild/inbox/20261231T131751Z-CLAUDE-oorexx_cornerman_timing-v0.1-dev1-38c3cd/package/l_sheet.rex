/* l_sheet.rex -- sheet.keep, set and read on the largest sheet: 200 facts and 200 decisions in one chain.
 *  Architecture: Tom Dyer. This program: Claude (Sonnet 5.6), 2026-12-31. */
now = "2027-01-04T09:00:00Z"; st = .MemoryStore~new; ex = .SheetWords~examples; x = .SheetDoor~ask(st, now, "policy_put", ex["policy_put"])
f = .MutableBuffer~new; d = .MutableBuffer~new
do i = 1 to 200
  f~append(',{"id":"F'i'","says":"fact' i'","have":"record' i'","holds":true}')
  d~append(',{"id":"D'i'","says":"decision' i'","needs":["F'i'"'); if i > 1 then d~append(',"D'i - 1'"'); d~append(']}')
end
body = '"facts":['f~string~substr(2)'],"decisions":['d~string~substr(2)']}'
c = .Clock~new("keep: 200 facts, 200 decisions")
do i = 1 to .Calls~of(20) + 3
  big = '{"matter":"big-'i'",'body
  c~start; o = .SheetDoor~ask(st, now, "keep", big); if o["status"] \= 200 then say o["body"]~left(300); c~stop(o["status"] = 200, o["body"]~length)
  x = .SheetDoor~ask(st, now, "forget", '{"matter":"big-'i'"}')
  if c~worst > 2 & i >= 8 then leave
end
c~say; say "SIZE request" big~length "bytes"
o = .SheetDoor~ask(st, now, "keep", '{"matter":"big",'body)
c = .Clock~new("set: first fact of the chain")
do i = 1 to .Calls~of(20) + 3
  b = '{"matter":"big","facts":[{"id":"F1","holds":'word("false true", 1 + i // 2)',"by":"x"}]}'
  c~start; o = .SheetDoor~ask(st, now, "set", b); if o["status"] \= 200 then say o["body"]~left(300); c~stop(o["status"] = 200, o["body"]~length)
  if c~worst > 2 & i >= 8 then leave
end
c~say
c = .Clock~new("read: the same sheet")
do i = 1 to .Calls~of(20) + 3
  c~start; o = .SheetDoor~ask(st, now, "read", '{"matter":"big"}'); if o["status"] \= 200 then say o["body"]~left(300); c~stop(o["status"] = 200, o["body"]~length)
  if c~worst > 2 & i >= 8 then leave
end
c~say
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "SheetDoor.cls"
::requires "MemoryStore.cls"

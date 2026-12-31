/* t_sheet.rex -- the time of one call of a plugin, at the plugin and without the core. Needs the plugin and RulesCrypto on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
call time "R"; st = .MemoryStore~new; ex = .SheetWords~examples; now = "2027-01-04T09:00:00Z"; x = .SheetDoor~ask(st, now, "policy_put", ex["policy_put"]); N = 200
c = .Clock~new("sheet.keep (3 facts, 3 decisions)"); do i = 1 to N + 3; b = ex["keep"]~changeStr("order-812", "o-"i); c~start; o = .SheetDoor~ask(st, now, "keep", b); c~stop(o["status"] = 200, o["body"]~length); x = .SheetDoor~ask(st, now, "forget", '{"matter":"o-'i'"}'); end; c~say
x = .SheetDoor~ask(st, now, "keep", ex["keep"])
c = .Clock~new("sheet.set (1 fact)"); do i = 1 to N + 3; b = '{"matter":"order-812","facts":[{"id":"STOCK","holds":'word("false true", 1 + i // 2)',"by":"count sheet"}]}'; c~start; o = .SheetDoor~ask(st, now, "set", b); c~stop(o["status"] = 200, o["body"]~length); end; c~say
c = .Clock~new("sheet.read"); do i = 1 to N + 3; c~start; o = .SheetDoor~ask(st, now, "read", ex["read"]); c~stop(o["status"] = 200, o["body"]~length); end; c~say
f = ""; d = ""; do i = 1 to 100; f = f',{"id":"F'i'","says":"fact number' i 'of the matter","have":"record' i'","holds":true}'; d = d',{"id":"D'i'","says":"decision' i'","needs":["F'i'"'; if i > 1 then d = d',"D'i - 1'"'; d = d']}'; end
big = '{"matter":"big","facts":['f~substr(2)'],"decisions":['d~substr(2)']}'; o = .SheetDoor~ask(st, now, "keep", big); if o["status"] \= 200 then say o["body"]~left(300)
c = .Clock~new("sheet.set (100 facts, chain of 100)"); do i = 1 to 53; b = '{"matter":"big","facts":[{"id":"F1","holds":'word("false true", 1 + i // 2)',"by":"x"}]}'; c~start; o = .SheetDoor~ask(st, now, "set", b); c~stop(o["status"] = 200, o["body"]~length); end; c~say
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "SheetDoor.cls"
::requires "MemoryStore.cls"

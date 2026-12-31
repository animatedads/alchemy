/* t_grounds.rex -- the time of one call of a plugin, at the plugin and without the core. Needs the plugin and RulesCrypto on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
st = .MemoryStore~new; ex = .GroundsWords~examples; now = "2027-01-04T09:00:00Z"; x = .GroundsJournal~ask(st, now, "policy_put", ex["policy_put"]); N = 200
do k over .array~of("weigh", "revise", "compare"); c = .Clock~new("grounds."k "(the example)"); do i = 1 to N + 3; c~start; o = .GroundsDoor~ask(now, k, ex[k]); c~stop(o["status"] = 200, o["body"]~length); end; c~say; end
c = .Clock~new("grounds.keep (the example)"); do i = 1 to N + 3; b = ex["keep"]~changeStr("refund-4471", "r-"i); c~start; o = .GroundsJournal~ask(st, now, "keep", b); c~stop(o["status"] = 200, o["body"]~length); x = .GroundsJournal~ask(st, now, "forget", '{"matter":"r-'i'"}'); end; c~say
x = .GroundsJournal~ask(st, now, "keep", ex["keep"]); c = .Clock~new("grounds.matter"); do i = 1 to N + 3; c~start; o = .GroundsJournal~ask(st, now, "matter", '{"matter":"refund-4471"}'); c~stop(o["status"] = 200, o["body"]~length); end; c~say
cl = ""; ev = ""; de = ""; do i = 1 to 50; cl = cl',{"id":"C'i'"}'; de = de',{"id":"D'i'","restsOn":["C'i'"]}'; do j = 1 to 6; ev = ev',{"id":"E'i'_'j'","claim":"C'i'","kind":"'word("SUPPORT SUPPORT REBUT", 1 + j // 3)'","class":"'word("TESTIMONY DOCUMENTARY", 1 + j // 2)'","source":"s'i'_'j'"}'; end; end
big = '{"claims":['cl~substr(2)'],"evidence":['ev~substr(2)'],"decisions":['de~substr(2)']}'
c = .Clock~new("grounds.weigh (50 claims, 300 ev.)"); do i = 1 to 23; c~start; o = .GroundsDoor~ask(now, "weigh", big); c~stop(o["status"] = 200, o["body"]~length); end; c~say
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "GroundsJournal.cls"
::requires "MemoryStore.cls"

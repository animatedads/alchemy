/* gold.rex -- the right reading of each story, kept and changed in a store in memory, against the answer by hand.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
bad = 0; n = 0; id = ""; want = ""; about = ""; k = ""
do z over .stream~new("jobs/matters.txt")~makeArray
  if z~left(3) == "== " then parse var z "== " id " | " about " | " want
  if z~left(3) == "-K " then k = z~substr(4)
  if z~left(3) \== "-A " then iterate
  st = .MemoryStore~new; x = .GroundsJournal~ask(st, .MattersBench~day1, "policy_put", '{"keepDays":90,"countFrom":"LAST_CHANGE"}')
  o1 = .GroundsJournal~ask(st, .MattersBench~day1, "keep", k); first = .MattersBench~falls(st, .MattersBench~day1, id~strip)
  o2 = .GroundsJournal~ask(st, .MattersBench~day2, "add", z~substr(4)); got = .MattersBench~falls(st, .MattersBench~day2, id~strip); n = n + 1
  w = want~strip~makeArray(" ")~sort~makeString("L", " "); g = got~makeArray(" ")~sort~makeString("L", " ")
  ok = (o1["status"] = 200 & o2["status"] = 200 & first == "NONE" & g == w); if \ok then bad = bad + 1
  say id~strip~left(5) word("DIFFERS same", 1 + ok)~left(8) w~left(16) about
  if \ok then say "    " o1["status"] o2["status"] first "/" g o2["body"]~left(300)
end
say "GOLD" bad "differ of" n; exit bad > 0
::requires "MattersBench.cls"
::requires "MemoryStore.cls"

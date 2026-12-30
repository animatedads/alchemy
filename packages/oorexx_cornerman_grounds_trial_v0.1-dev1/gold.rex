/* gold.rex -- what the plugin says to the right reading, against the answer by hand. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
bad = 0; n = 0
do z over .stream~new("jobs/grounds.txt")~makeArray
  if z~left(3) == "== " then parse var z "== " id " | " about " | " want
  if z~left(3) \== "-- " then iterate
  parse var z "-- " q; o = .GroundsDoor~ask("2026-12-30T22:00:00Z", "weigh", q); got = .GroundsBench~verdict(o["body"]); n = n + 1
  if got \== want~strip then bad = bad + 1
  say id~left(6) word("DIFFERS same", 1 + (got == want~strip))~left(8) want~left(8) about
  if got \== want~strip then say "    " o["body"]~left(500)
end
say "GOLD" bad "differ of" n; exit bad > 0
::requires "GroundsBench.cls"

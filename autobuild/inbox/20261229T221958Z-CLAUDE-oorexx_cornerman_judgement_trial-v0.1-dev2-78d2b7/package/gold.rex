/* gold.rex -- what the plugin says to the right facts, against the answer by hand. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0; do z over .stream~new("jobs/judge.txt")~makeArray
  if z~left(3) == "== " then parse var z "== " id " | " about " | " want; if z~left(3) \== "-- " then iterate; parse var z "-- " kind q; o = .EffectsDoor~ask("2026-12-29T17:30:00Z", kind, q); st = o["said"]["status"]; got = "?"
  if wordpos(st, "ADMISSIBLE ALLOW") > 0 then got = "YES"; if wordpos(st, "CONDITIONAL CAUTION") > 0 then got = "YES-IF"; if wordpos(st, "BLOCKED HOLD REJECT") > 0 then got = "NO"; if wordpos(st, "REVIEW_REQUIRED NO_RULE") > 0 then got = "OPEN"
  if got \== want~strip then bad = bad + 1; say id~left(6) word("DIFFERS same", 1 + (got == want~strip))~left(8) want~left(8) st about; if got \== want~strip then say "    " o["body"]~left(500); end
say "GOLD" bad "differ"; exit bad > 0
::requires "JudgeBench.cls"

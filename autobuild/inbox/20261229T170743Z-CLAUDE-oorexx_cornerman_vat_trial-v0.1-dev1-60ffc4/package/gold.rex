/* gold.rex -- what the plugin says to the right facts, against the answer worked out by hand. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0; do z over .stream~new("jobs/vat.txt")~makeArray
  if z~left(3) == "== " then parse var z "== " id " | " about " | " want; if z~left(3) \== "-- " then iterate; parse var z "-- " kind q; o = .VatDoor~ask("2027-01-28T10:00:00Z", kind, q); d = o["said"]; got = d["vat"]; if d["permitted"] \== .nil then do; got = ""; do m over d["permitted"]; do v over m["vat"]; if wordpos(v~string, got) = 0 then got = strip(got v); end; end; end; if got == .nil then got = d["status"]; if kind == "digital" then got = d["countries"][1]["answer"]
  same = got~string == want~strip | (want~strip == "OPEN" & wordpos(d["status"]~string, "NEEDS GAP") > 0) | (want~strip == "0.00" & got == "NO_UK_VAT"); if \same then bad = bad + 1; miss = ""; if d["missing"] \== .nil then do m over d["missing"]; miss = miss m["parameter"]; end; say id~left(5) word("DIFFERS same", same + 1)~left(8) want~left(6) got~string~left(12) d["accounts"] miss; if \same then say "     " o["body"]~left(500); end
say "GOLD" bad "differ"; exit bad > 0
::requires "VatBench.cls"

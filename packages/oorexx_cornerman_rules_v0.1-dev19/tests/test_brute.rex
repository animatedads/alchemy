/* test_brute.rex -- M1 in small: the 70 fixed rule sets of tests/cases.jsonl,
 *  by both searches, against the separate judge brute.py (python3, on purpose:
 *  another program in another language). Architecture: Tom Dyer. Code: Claude
 *  (Opus 5.6), 2026-12-23. */
bad = 0; out = "/tmp/rules_brute." || time("S") || ".jsonl"
do first over .array~of("20000", "1")
  address system "rexx tests/brute.rex tests/cases.jsonl" out first
  a = .array~new; address system "python3 -I tests/brute.py judge tests/cases.jsonl" out with output using (a)
  l = a~lastItem; say l; if a~items = 0 then bad = 1; else if l~pos("| disagreements 0 |") = 0 then bad = 1
end
call SysFileDelete out
if bad then say "FAIL test_brute"; else say "PASS test_brute"
exit bad

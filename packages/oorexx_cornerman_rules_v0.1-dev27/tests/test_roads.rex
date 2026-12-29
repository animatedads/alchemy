/* test_roads.rex -- M5 in small: 600 fixed calls against the separate judge
 *  roads.py (python3, on purpose). Architecture: Tom Dyer. Code: Claude (Opus
 *  5.6), 2026-12-23. */
out = "/tmp/rules_roads." || time("S"); address system "rexx tests/roads.rex tests/roads.txt" out
a = .array~new; address system "python3 -I tests/roads.py judge tests/roads.txt" out with output using (a); call SysFileDelete out
l = ""; if a~items > 0 then l = a~lastItem; say l; ok = l~left(10) == "calls 600 " & l~right(24) == "broken out or changed 0"~right(24)
if ok then say "PASS test_roads"; else say "FAIL test_roads"; exit \ok

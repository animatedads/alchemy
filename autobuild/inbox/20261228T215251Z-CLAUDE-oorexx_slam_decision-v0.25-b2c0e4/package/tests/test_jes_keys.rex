/* test_jes_keys.rex -- SLAM's JCL verdicts against the keys a real JES2 gave.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-22.
 *  Keys: fixtures/repair/jes_keys.jsonl, written by bin/jcl_oracle.rex from
 *  JES2 of MVS 3.8j under Hercules; no emulator is needed here. Each row:
 *  id, set, in, verdict (ACCEPT, REJECT, MISREAD, NO_JOB), messages, and for
 *  a deck SLAM repaired the repair JES judged and its verdict on it.
 *  A row must agree: SLAM finds the deck right exactly when JES accepted it
 *  as written. "known" on a row says why it does not agree; a known
 *  difference that has gone is a failure too, so the list stays true.
 *  A repair JES accepted must still be the repair SLAM makes.
 */
here = filespec("location", .context~package~name)
s = .stream~new(here || "fixtures/repair/jes_keys.jsonl")
if s~open("read") \= "READY:" then do; say "FAIL no jes_keys.jsonl"; exit 1; end
n = 0; fails = 0; known = 0; repairs = 0
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  d = .json~new~fromJson(.JsonText~utf8(line))
  n = n + 1
  p = .JclRepair~repair(d["in"])
  agree = ((d["verdict"] == "ACCEPT") = (p["valid"] = 1))
  if d~hasIndex("known") then do
    known = known + 1
    if agree then do; fails = fails + 1; say "FAIL" d["set"] d["id"] "agrees now: take it off the known list"; end
  end
  else if \agree then do
    fails = fails + 1
    say "FAIL" d["set"] d["id"] "JES" d["verdict"] "SLAM valid" p["valid"]
  end
  if d~hasIndex("repaired") then do
    repairs = repairs + 1
    if p["text"] \== d["repaired"] then do; fails = fails + 1; say "FAIL" d["set"] d["id"] "the repair is not the one JES accepted"; end
  end
end
s~close
if n < 1000 then do; fails = fails + 1; say "FAIL only" n "keys"; end
if fails = 0 then say "PASS test_jes_keys:" n - known "of" n "agree with JES2," known "known differences," repairs "repairs JES2 accepted"
else say "FAIL test_jes_keys:" fails
exit (fails > 0)
::requires "RepairJcl.cls"
::requires "SlamDecisionRun.cls"

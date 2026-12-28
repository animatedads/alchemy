/* FCVS judge harness. Architecture: Tom Dyer.
   Muse (Muse Spark 1.3), 27 December 2026.

   Runs every FM*.f in a directory through FtEngine and
   classifies each by the program's own self-check summary:
   PASS (0 errors / 0 tests failed), FAIL (ran, errors
   reported), REFUSE (engine refused, construct named).
   The judge is NIST's, not ours: expected values are the
   suite's, written against ANSI X3.9-1978.

   Usage, from the package root:
     rexx judge/fcvs_run.rex /path/to/fcvs21_f95 [limit]
   Fetch the suite as judge/FCVS.md describes. */
parse arg dir limit
if dir = "" then do
  say "usage: rexx judge/fcvs_run.rex DIR [limit]"
  exit 2
end
/* list via a temporary manifest written by the shell is not
   available here; use the directory listing from stream */
files = .array~new
do i = 1 to 999
  do prefix over .array~of("FM")
    name = prefix || right(i, 3, "0") || ".f"
    path = dir"/"name
    if stream(path, "C", "QUERY EXISTS") \= "" then files~append(path)
  end
end
pass = 0; fail = 0; refuse = 0; n = 0
do f over files
  n = n + 1
  if limit \= "" & n > limit then leave
  src = charin(f, 1, chars(f))
  e = .FtEngine~new
  e~stepBudget = 2000000
  r = e~run(src)
  name = f~substr(f~lastPos("/") + 1)
  select
    when r["outcome"] = "RETURN" & -
         (r["output"]~pos("0 ERRORS ENCOUNTERED") > 0 | -
          r["output"]~pos("0 TESTS FAILED") > 0) then do
      say name "PASS"; pass = pass + 1
    end
    when r["outcome"] = "RETURN" then do
      say name "FAIL"; fail = fail + 1
    end
    otherwise do
      say name "REFUSE" r["what"]; refuse = refuse + 1
    end
  end
end
say "FCVS:" pass "PASS," fail "FAIL," refuse "REFUSE, of" pass + fail + refuse
::requires "FtEngine.cls"

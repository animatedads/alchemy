/* run_rows.rex -- run the SLAM decision engine over decision rows (JSONL:
 * one row a line with id, state, questions and expected) and score them.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Usage:  rexx bin/run_rows.rex ROWS.jsonl OUT.jsonl [LOG]
 *  Writes one line per row to OUT (id, answers, hang_on, evidence, right,
 *  wrong question roles) and prints the summary the board uses for this
 *  kind of benchmark: case exact accuracy (every question in the row right)
 *  and field accuracy, with time per row, time per decision and resident
 *  memory. Progress goes through the estate logging framework.
 *  Exit 0 when the run completes (whatever the score), 1 on a failure.
 *  SlamDecisionRun~run answers the summary as a Directory (.nil on failure).
 */
parse arg rowsFile outFile logFile .
if rowsFile = "" | outFile = "" then do
  say "usage: rexx bin/run_rows.rex ROWS.jsonl OUT.jsonl [LOG]"
  exit 1
end
here = filespec("location", .context~package~name)
pkg = here || ".." || .File~separator
logging = .SlamDecisionLogging~new(logFile, .true)
run = .SlamDecisionRun~new(pkg || "home_concepts.src", logging)
summary = run~run(rowsFile, outFile)
logging~close
exit (summary == .nil)

::requires "SlamDecisionRun.cls"

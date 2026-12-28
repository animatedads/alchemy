/* test_home.rex -- the Home skill on the public kit's own rows.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 *
 * fixtures/home_dev.jsonl     80 dev rows (households 0-7), built with the
 *                             kit's generator (seed 2026091807); the only
 *                             rows the code was developed on.
 * fixtures/home_test88.jsonl  the board's 88 Home appliance test rows
 *                             (160 test rows less the 72 the 0.2.1 edition
 *                             dropped as duplicates or copies of dev rows).
 * Case exact accuracy is the board's metric: a row counts only when every
 * question in it is right. v0.1 expects every row right on both sets.
 * A run's progress goes through the estate logging framework (echo off
 * here; the summary lines are printed).
 */
here = filespec("location", .context~package~name)
pkg = here || ".." || .File~separator
fails = 0
logging = .SlamDecisionLogging~new("", .false)
run = .SlamDecisionRun~new(pkg || "home_concepts.src", logging)
tmp = pkg || "tests" || .File~separator || "out_"
do set over .array~of("home_dev", "home_test88")
  s = run~run(pkg || "tests/fixtures/" || set || ".jsonl", tmp || set || ".jsonl")
  call check s \== .nil, set "ran"
  if s == .nil then iterate
  say set || ":" s["cases_right"] || "/" || s["rows"] "cases right," s["fields_right"] || "/" || s["fields"] "questions right," s["hang_on"] "with hang_on," format(s["ms_per_row"],, 2) "ms per row," format(s["ms_per_decision"],, 3) "ms per decision, rss" s["rss_kb"] "kB"
  call check s["cases_right"] = s["rows"], set "every case right"
  call check s["fields_right"] = s["fields"], set "every question right"
  call SysFileDelete tmp || set || ".jsonl"
end
call check run~run(pkg || "tests/fixtures/no_such_file.jsonl", tmp || "none.jsonl") == .nil, "a missing rows file fails"
call SysFileDelete tmp || "none.jsonl"
if fails = 0 then say "PASS test_home"
else say "FAIL test_home:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say "FAIL" label
  end
  return

::requires "SlamDecisionRun.cls"

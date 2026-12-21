/* test_home_more.rex -- the Home skill beyond the generator's wording.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * Rewordings and harder questions: ChatGPT, as an independent author
 * (the fixtures ending _chatgpt.jsonl, as delivered).
 *
 * reworded_set1.jsonl  60 board test requests said three other ways by
 *        ChatGPT. First run on the unchanged v0.2 reader: 45/60, every miss
 *        flagged HANG_ON. Since learnt from (new words and reading rules),
 *        so development data now: 60/60 expected.
 * harder_set1_dev.jsonl / _test.jsonl  60 harder questions in five homes
 *        (6 + 6 question kinds). Held-out half on its one run: 13/30 right,
 *        10 HANG_ON, 7 confidently wrong; the faults (an ordered relative
 *        step, a bare state word, the row flag) are fixed, so both halves
 *        are development data now: 60/60 expected, none confidently wrong.
 * Fresh held-out sets (rewording job 2, harder set 2) are with ChatGPT.
 */
here = filespec("location", .context~package~name)
sep = .File~separator
pkg = here || ".." || sep
fx = pkg || "tests" || sep || "fixtures" || sep || "home" || sep
fails = 0
logging = .SlamDecisionLogging~new("", .false)
run = .SlamDecisionRun~new(pkg || "home_concepts.src", logging)
do set over .array~of("reworded_set1", "harder_set1_dev", "harder_set1_test")
  out = pkg || "tests" || sep || "out_" || set || ".jsonl"
  s = run~run(fx || set || ".jsonl", out)
  call check s \== .nil, set "ran"
  if s == .nil then iterate
  say set || ":" s["cases_right"] || "/" || s["rows"] "right," s["fields_right"] || "/" || s["fields"] "questions"
  call check s["cases_right"] = s["rows"], set "every row right"
  call SysFileDelete out
end
if fails = 0 then say "PASS test_home_more"
else say "FAIL test_home_more:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say "FAIL" label
  end
  return

::requires "SlamDecisionRun.cls"

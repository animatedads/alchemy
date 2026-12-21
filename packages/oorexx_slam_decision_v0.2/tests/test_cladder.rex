/* test_cladder.rex -- the Causal skill on CLadder rows.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * CLadder: CausalNLP, MIT licence. Rows built with the Decision Index
 * kit's adapter (github.com/apolinario/decision-index, commit 25c6ec7b).
 *
 * fixtures/cladder_dev1000.jsonl  the first 1,000 of the 5,112 rows the
 *                                 board does not use (its 5,000 are chosen
 *                                 by sha256("20260919:44:" id)); developed on.
 * v0.2 on these rows: 913 computed right, 54 HANG_ON OUTSIDE (an even spread
 * whose choice is a guess). The floors below catch regressions.
 * Board run (once, code frozen by hash, 2026-12-21): 4,571/5,000 computed
 * right (0.914); 4,686 counting OUTSIDE guesses that landed (0.937).
 */
here = filespec("location", .context~package~name)
sep = .File~separator
pkg = here || ".." || sep
fails = 0
logging = .SlamDecisionLogging~new("", .false)
run = .SlamDecisionRun~new(pkg || "home_concepts.src", logging)
out = pkg || "tests" || sep || "out_cladder.jsonl"
s = run~run(pkg || "tests" || sep || "fixtures" || sep || "cladder_dev1000.jsonl", out)
call check s \== .nil, "cladder rows ran"
if s \== .nil then do
  computed = 0; outside = 0
  j = .json~new
  o = .stream~new(out)
  o~open("read")
  do while o~lines > 0
    r = j~fromJson(o~linein)
    if r["hang_on"] = "OUTSIDE" then outside = outside + 1
    else if r["right"] then computed = computed + 1
  end
  o~close
  say "cladder:" computed || "/" || s["rows"] "computed right," outside "OUTSIDE," s["cases_right"] "right counting guesses," format(s["ms_per_row"],, 2) "ms per row"
  call check s["rows"] = 1000, "1,000 rows"
  call check computed >= 913, "at least 913 computed right"
  call check outside <= 54, "at most 54 OUTSIDE"
  call SysFileDelete out
end

/* by hand: a back-door question and a text that is not causal */
t = "Imagine a self-contained, hypothetical world with only the following conditions, and without any unobserved factors or causal relationships: X has a direct effect on Y. Z has a direct effect on X and Y. Method 1: We look directly at how X correlates with Y in general. Method 2: We look at this correlation case by case according to Z. To understand how X affects Y, is it more correct to use the Method 1 than Method 2?"
call check .CausalAnswer~applies(t), "a causal story is recognised"
call check \.CausalAnswer~applies("The sky is green."), "plain text is not causal"

if fails = 0 then say "PASS test_cladder"
else say "FAIL test_cladder:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say "FAIL" label
  end
  return

::requires "SlamDecisionRun.cls"
::requires "CausalAnswer.cls"
::requires "json.cls"

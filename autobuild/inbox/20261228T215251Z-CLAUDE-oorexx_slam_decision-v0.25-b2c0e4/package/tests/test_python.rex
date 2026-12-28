/* test_python.rex -- the Python sector (Decision Python SLAM).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 *
 * fixtures/python/semantics.jsonl   120 cases written by Claude to test
 *        Python's rules (mutation while iterating, slices, str methods,
 *        float rounding, set order, formatting, exceptions...); each
 *        "output" was computed by CPython 3.13 (the oracle). Every case must
 *        give CPython's repr exactly.
 * fixtures/python/cruxeval_dev_rows.jsonl   the 230 CRUXEval functions the
 *        board does not use (the kit drops them: no wrong distractors), as
 *        rows with two invented distractors; developed on. 229 right: one
 *        uses a bytes literal, which the sector refuses (HANG_ON OUTSIDE).
 * Board run (once, code frozen by hash, 2026-12-21): 564/570 computed
 * right, 0 answered wrong, 6 HANG_ON OUTSIDE.
 * bin/py_oracle.rex checks any case file against live CPython through
 * Josep Maria Blasco's ooRexx/Python bridge; it is not run here because
 * the bridge needs a newer ooRexx than 5.3.0 release.
 */
here = filespec("location", .context~package~name)
sep = .File~separator
pkg = here || ".." || sep
fails = 0
j = .json~new
s = .stream~new(pkg || "tests" || sep || "fixtures" || sep || "python" || sep || "semantics.jsonl")
s~open("read")
n = 0; same = 0
do while s~lines > 0
  r = j~fromJson(.JsonText~utf8(s~linein))
  n = n + 1
  got = slam(r["code"], r["input"])
  if got == r["output"] then same = same + 1
  else say "DIFFER" r["id"] "CPython" r["output"]~left(60) "SLAM" got~left(60)
end
s~close
say "semantics:" same || "/" || n "give CPython's repr"
call check n = 120, "120 semantics cases"
call check same = n, "every semantics case gives CPython's repr"

logging = .SlamDecisionLogging~new("", .false)
run = .SlamDecisionRun~new(pkg || "home_concepts.src", logging)
out = pkg || "tests" || sep || "out_python.jsonl"
sm = run~run(pkg || "tests" || sep || "fixtures" || sep || "python" || sep || "cruxeval_dev_rows.jsonl", out)
call check sm \== .nil, "dev rows ran"
if sm \== .nil then do
  say "cruxeval dev:" sm["cases_right"] || "/" || sm["rows"] "right," sm["hang_on"] "HANG_ON," format(sm["ms_per_row"],, 2) "ms per row"
  call check sm["rows"] = 230, "230 dev rows"
  call check sm["cases_right"] >= 229, "at least 229 right"
  call check sm["hang_on"] <= 1, "at most 1 HANG_ON"
  call SysFileDelete out
end

/* what the sector refuses, it refuses: no file, import or bytes */
call check slam("import os" || "0a"x || "def f(x):" || "0a"x || "    return x", "1")~left(8) == "OUTSIDE:", "import is refused"
call check slam("def f(x):" || "0a"x || "    return open(x).read()", "'/etc/passwd'")~left(8) == "OUTSIDE:", "open() is refused"
call check slam("def f(x):" || "0a"x || "    while True:" || "0a"x || "        x += 1", "1")~left(8) == "OUTSIDE:", "a runaway loop is stopped"

if fails = 0 then say "PASS test_python"
else say "FAIL test_python:" fails "check(s) failed"
exit (fails > 0)

slam: procedure
  use arg code, input
  signal on syntax name bad
  return .PyOps~repr(.PyInterp~new~run(code, input))
bad:
  return "OUTSIDE:"

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say "FAIL" label
  end
  return

::requires "SlamDecisionRun.cls"
::requires "PyInterp.cls"
::requires "json.cls"

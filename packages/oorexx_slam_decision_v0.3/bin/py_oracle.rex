/* py_oracle.rex -- differential test of Decision Python SLAM against
 * CPython, through Josep Maria Blasco's ooRexx/Python bridge (python.cls).
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *  Bridge: github.com/JosepMariaBlasco/oorexxpython (Apache 2.0).
 *
 *  Usage:  rexx bin/py_oracle.rex CASES.jsonl [all]
 *  CASES.jsonl: one {"id", "code", "input"} per line (any "output" is
 *  ignored: CPython computes it now). For each case CPython runs the code
 *  and repr(f(input)); SLAM's evaluator does the same; the reprs must be
 *  identical. Prints AGREE / DIFFER / SLAM-OUTSIDE / CPYTHON-ERROR counts,
 *  each difference, and one PASS or FAIL line (PASS: no DIFFER).
 *
 *  The bridge checks SLAM; it never answers a question. Board rows are
 *  refused, so no board answer is ever computed here.
 */
parse arg file mode .
if file = "" then do; say "usage: rexx bin/py_oracle.rex CASES.jsonl [all]"; exit 2; end
j = .json~new
s = .stream~new(file)
if s~open("read") \= "READY:" then do; say "cannot read" file; exit 2; end
agree = 0; differ = 0; outside = 0; cpyErr = 0; n = 0
do while s~lines > 0
  line = s~linein
  if line~strip = "" then iterate
  r = j~fromJson(.JsonText~utf8(line))
  if r["id"]~pos("CRUXEval-output-choice") > 0 | \r~hasIndex("code") then do
    say "REFUSED: board rows are never run against CPython (" || r["id"] || ")"
    exit 2
  end
  n = n + 1
  want = cpython(r["code"], r["input"])
  if want~left(6) == "ERROR:" then do
    cpyErr = cpyErr + 1
    if mode = "all" then say "CPYTHON-ERROR" r["id"] want
    iterate
  end
  got = slam(r["code"], r["input"])
  select
    when got == want then agree = agree + 1
    when got~left(8) == "OUTSIDE:" then do
      outside = outside + 1
      if mode = "all" then say "SLAM-OUTSIDE" r["id"] got
    end
    otherwise do
      differ = differ + 1
      say "DIFFER" r["id"] "CPython" want "SLAM" got
    end
  end
end
s~close
say n "cases:" agree "agree," differ "differ," outside "SLAM outside," cpyErr "CPython errors"
ok = n > 0 & agree > 0 & differ = 0 & cpyErr = 0
if ok then say "PASS py_oracle"
else say "FAIL py_oracle:" differ "difference(s)," cpyErr "CPython error(s)," n "case(s)"
exit (\ok)

cpython: procedure
  use arg code, input
  signal on syntax name cpyFail
  .py~exec(code)
  return .py~eval("repr(f(" || input || "))")~string
cpyFail:
  return "ERROR:" condition("O")["MESSAGE"]

slam: procedure
  use arg code, input
  signal on syntax name slamFail
  return .PyOps~repr(.PyInterp~new~run(code, input))
slamFail:
  co = condition("O")
  m = ""
  if co~hasIndex("ADDITIONAL") then if co["ADDITIONAL"]~isA(.Array) then if co["ADDITIONAL"]~items > 0 then m = co["ADDITIONAL"][1]~string
  if m = "" then m = co["MESSAGE"]
  return "OUTSIDE:" m

::requires "python.cls"
::requires "PyInterp.cls"
::requires "SlamDecisionRun.cls"
::requires "json.cls"

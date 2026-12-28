/* eng_run.rex -- run SLAM's engineering sector over a question set.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Usage:  rexx bin/eng_run.rex QUESTIONS.jsonl ANSWERS.jsonl odd|even|all [LOGFILE]
 *  Rows: {"id", "question", "options"}; answers: {"id", "answer"}.
 *  odd  = development rows (odd id numbers); even = held-out rows, run once on
 *  frozen code; all = both. Each row is read, built into a construction, run
 *  through Units and Maths, and matched to an option. Computed answers,
 *  "not enough information" answers and hang-ons are counted separately.
 *  Progress goes through the estate logging framework.
 */
parse arg qfile afile mode logFile .
if mode = "" then do; say "usage: rexx bin/eng_run.rex QUESTIONS.jsonl ANSWERS.jsonl odd|even|all [LOGFILE]"; exit 2; end
pkg = filespec("location", .context~package~name) || "../"
logging = .SlamDecisionLogging~new(logFile, .false)
skill = .EngSkill~new(pkg || "eng_laws.src")
log = logging~loggerFor(skill, "ENG")
j = .json~new
key = .directory~new
s = .stream~new(afile)
if s~open("read") \= "READY:" then do; say "cannot read" afile; exit 2; end
do while s~lines > 0
  line = s~linein; if line~strip = "" then iterate
  a = j~fromJson(.JsonText~utf8(line)); key[a["id"]] = a["answer"]
end
s~close
s = .stream~new(qfile)
if s~open("read") \= "READY:" then do; say "cannot read" qfile; exit 2; end
n = 0; right = 0; wrong = 0; neRight = 0; hang = 0; t0 = .DateTime~new
kinds = .directory~new
log~log(.Log~INFO, "start" qfile "mode" mode)
do while s~lines > 0
  line = s~linein; if line~strip = "" then iterate
  r = j~fromJson(.JsonText~utf8(line))
  num = r["id"]~substr(r["id"]~pos("-") + 1) + 0
  if mode == "odd", num // 2 = 0 then iterate
  if mode == "even", num // 2 = 1 then iterate
  n = n + 1
  o = skill~solve(r["question"])
  sig = skill~reader~read(r["question"])["sigfigs"]
  c = skill~choose(o, r["options"], sig)
  law = "-"
  if o["construct"] \== .nil then law = o["construct"]~law~id
  if c["pick"] = 0 then do
    hang = hang + 1
    verdict = "HANG_ON" c["code"]
  end
  else do
    got = r["options"][c["pick"]]
    if got == key[r["id"]] then do
      verdict = "RIGHT"
      if o["status"] == "NOT_ENOUGH" then neRight = neRight + 1; else right = right + 1
    end
    else do; verdict = "WRONG (key" key[r["id"]] || ")"; wrong = wrong + 1; end
  end
  log~log(.Log~INFO, r["id"] verdict "|" o["status"] "|" c["why"])
  k = (num - 1) % 20
  kinds[k] = kinds~at(k)~string || verdict~word(1)~left(1)
end
s~close
wall = (.DateTime~new - t0)~totalMicroseconds
log~log(.Log~INFO, "rows" n "computed right" right "not-enough right" neRight "wrong" wrong "hang_on" hang "| per row" format(wall / max(1, n) / 1000,, 1) "ms")
do k over kinds~allIndexes~sort
  log~log(.Log~INFO, "kind" k + 1 kinds[k])
end
say "ROWS" n "RIGHT" right + neRight "(computed" right || ", not enough" neRight || ") WRONG" wrong "HANG_ON" hang
logging~close
if wrong > 0 then exit 1
exit 0

::requires "SlamDecisionRun.cls"
::requires "EngSkill.cls"

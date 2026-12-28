/* shell_run.rex -- run SLAM's shell sector over a question set.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Usage:  rexx bin/shell_run.rex QUESTIONS.jsonl ANSWERS.jsonl [LOGFILE]
 *  Rows: {"id", "question", "request", "context", "options"}; answers: {"id", "answer"}.
 *  Every row runs on SLAM's virtual bash; nothing touches a real machine.
 *  Prints one line per wrong or hung row, a count per skill, and totals.
 *  Progress goes through the estate logging framework.
 */
parse arg qfile afile logFile .
if afile = "" then do; say "usage: rexx bin/shell_run.rex QUESTIONS.jsonl ANSWERS.jsonl [LOGFILE]"; exit 2; end
pkg = filespec("location", .context~package~name) || "../"
logging = .SlamDecisionLogging~new(logFile, .false)
skill = .ShellSkill~new(pkg || "shell_intents.src")
log = logging~loggerFor(skill, "SHELL")
j = .json~new
key = .directory~new; kind = .directory~new
s = .stream~new(afile); s~open("read")
do while s~lines > 0
  line = s~linein; if line~strip = "" then iterate
  a = j~fromJson(.JsonText~utf8(line)); key[a["id"]] = a["answer"]; kind[a["id"]] = a~at("skill")~string
end
s~close
s = .stream~new(qfile)
if s~open("read") \= "READY:" then do; say "cannot read" qfile; exit 2; end
n = 0; right = 0; wrong = 0; hang = 0; t0 = .DateTime~new
per = .directory~new
log~log(.Log~INFO, "start" qfile)
do while s~lines > 0
  line = s~linein; if line~strip = "" then iterate
  r = j~fromJson(.JsonText~utf8(line))
  n = n + 1
  d = skill~decide(r)
  sk = kind~at(r["id"])~string
  if per~at(sk) == .nil then per[sk] = .array~of(0, 0, 0)
  if d["pick"] = 0 then do
    hang = hang + 1; per[sk][3] = per[sk][3] + 1
    log~log(.Log~INFO, r["id"] "HANG_ON" d["code"] "|" d["why"]~left(200))
    say r["id"] "HANG_ON" d["code"] "|" sk "|" d["why"]~left(160)
    iterate
  end
  got = r["options"][d["pick"]]
  if got == key[r["id"]] then do; right = right + 1; per[sk][1] = per[sk][1] + 1; end
  else do
    wrong = wrong + 1; per[sk][2] = per[sk][2] + 1
    say r["id"] "WRONG" "|" sk "| got" got "| key" key[r["id"]] "|" d["why"]~left(120)
  end
  log~log(.Log~INFO, r["id"] "|" d["why"]~left(200))
end
s~close
wall = (.DateTime~new - t0)~totalMicroseconds
do sk over .ShellPath~sortC(per~allIndexes)
  say left(sk, 20) "right" per[sk][1] "wrong" per[sk][2] "hang_on" per[sk][3]
end
say "ROWS" n "RIGHT" right "WRONG" wrong "HANG_ON" hang "| per row" format(wall / max(1, n) / 1000,, 1) "ms"
log~log(.Log~INFO, "rows" n "right" right "wrong" wrong "hang_on" hang)
logging~close
if wrong > 0 then exit 1
exit 0

::requires "SlamDecisionRun.cls"
::requires "ShellSkill.cls"

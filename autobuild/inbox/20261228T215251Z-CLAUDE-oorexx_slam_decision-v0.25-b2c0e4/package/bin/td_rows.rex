/* td_rows.rex -- turn a question set (id, context, request, question,
 * options) and its answer key (id, skill, answer) into decision rows the
 * engine runs: state {context, request}, one choice question, expected key.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Usage:  rexx bin/td_rows.rex QUESTIONS.jsonl ANSWERS.jsonl OUT.jsonl
 *  Options become keys A, B, C, ... in the order given. The answer key
 *  is joined by id and never shown to the engine: it is only written to
 *  "expected" and the skill to metadata.question_roles, for scoring.
 *  An answer that is not one of the options is counted and reported.
 */
parse arg qFile aFile outFile .
if outFile = "" then do
  say "usage: rexx bin/td_rows.rex QUESTIONS.jsonl ANSWERS.jsonl OUT.jsonl"
  exit 1
end
json = .json~new
answers = .directory~new
s = .stream~new(aFile)
if s~open("read") <> "READY:" then do; say "cannot read" aFile; exit 1; end
do while s~lines > 0
  l = s~linein
  if l~strip = "" then iterate
  a = json~fromJson(l)
  answers[a["id"]] = a
end
s~close
call SysFileDelete outFile
o = .stream~new(outFile)
o~open("write replace")
q = .stream~new(qFile)
if q~open("read") <> "READY:" then do; say "cannot read" qFile; exit 1; end
made = 0; unmatched = 0
do while q~lines > 0
  l = q~linein
  if l~strip = "" then iterate
  r = json~fromJson(l)
  state = .directory~new
  state["context"] = r["context"]; state["request"] = r["request"]
  crit = .directory~new
  gold = ""
  do i = 1 to r["options"]~items
    k = d2c(64 + i)
    crit[k] = r["options"][i]
    if answers~hasIndex(r["id"]) then if r["options"][i] = answers[r["id"]]["answer"] then gold = k
  end
  if gold = "" then unmatched = unmatched + 1
  qd = .directory~new
  qd["type"] = "choice"; qd["instructions"] = r["question"]; qd["criteria"] = crit
  qs = .directory~new; qs["q1"] = qd
  ex = .directory~new; ex["q1"] = gold
  roles = .directory~new
  skill = ""
  if answers~hasIndex(r["id"]) then skill = answers[r["id"]]["skill"]
  roles["q1"] = skill
  meta = .directory~new; meta["question_roles"] = roles; meta["scenario_family"] = skill
  row = .directory~new
  row["id"] = r["id"]; row["state"] = state; row["questions"] = qs; row["expected"] = ex; row["metadata"] = meta
  o~lineout(json~toJson(row)~changeStr("0a"x, "")~changeStr("0d"x, ""))
  made = made + 1
end
q~close; o~close
say "rows made" made || "; answers not among the options" unmatched
exit (made = 0)

::requires "json.cls"

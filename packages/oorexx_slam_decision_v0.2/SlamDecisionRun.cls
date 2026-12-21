/* SlamDecisionRun.cls -- runs the SLAM decision engine over decision rows
 * (JSONL: one row a line with id, state, questions and expected), scores
 * them and measures them. Used by bin/run_rows.rex and the tests.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  run(rowsFile, outFile) writes one line per row to outFile (id, answers,
 *  hang_on, evidence, right, wrong question roles) and answers a summary
 *  Directory: rows, cases_right (the board's case exact accuracy counts a
 *  row only when every question is right), fields, fields_right, hang_on,
 *  ms_per_row, ms_per_decision, rss_kb. It answers .nil when it cannot read
 *  the rows. Progress goes through the estate logging framework.
 */

::class SlamDecisionRun public
::constant module_version "0.2"
::constant module_lastChanged "2026-12-21"
::attribute decider get
::attribute logging get

::method init
  expose decider logging
  use strict arg vocabFile, logging
  decider = .SlamDecider~new(vocabFile, logging)

::method run
  expose decider logging
  use strict arg rowsFile, outFile
  log = logging~loggerFor(self, "RUN")
  s = .stream~new(rowsFile)
  if s~open("read") <> "READY:" then do
    log~log(.Log~ERROR, "cannot read" rowsFile)
    return .nil
  end
  call SysFileDelete outFile
  o = .stream~new(outFile)
  o~open("write replace")
  json = .json~new
  rows = 0; casesRight = 0; fields = 0; fieldsRight = 0; hang = 0
  started = .DateTime~new
  decideTime = 0
  log~log(.Log~INFO, "start" rowsFile "rss" self~rss "kB")
  do while s~lines > 0
    line = s~linein
    if line~strip = "" then iterate
    row = json~fromJson(line)
    rows = rows + 1
    t0 = .DateTime~new
    res = decider~decide(row["state"], row["questions"])
    decideTime = decideTime + (.DateTime~new - t0)~totalMicroseconds
    right = 0; wrong = .array~new
    roles = .directory~new
    if row~hasIndex("metadata") then if row["metadata"]~hasIndex("question_roles") then roles = row["metadata"]["question_roles"]
    do q over row["questions"]~allIndexes
      fields = fields + 1
      if res["answers"][q]["choice"] = row["expected"][q] then do
        right = right + 1
        fieldsRight = fieldsRight + 1
      end
      else do
        role = q
        if roles~hasIndex(q) then role = roles[q]
        wrong~append(role)
      end
    end
    allRight = (wrong~items = 0)
    if allRight then casesRight = casesRight + 1
    if res["hang_on"] <> "" then hang = hang + 1
    rec = .directory~new
    rec["id"] = row["id"]
    rec["answers"] = res["answers"]
    rec["hang_on"] = res["hang_on"]
    rec["evidence"] = res["evidence"]
    rec["right"] = allRight
    rec["wrong"] = wrong
    if row~hasIndex("metadata") then rec["scenario"] = row["metadata"]["scenario_family"]
    o~lineout(json~toJson(rec)~changeStr("0a"x, "")~changeStr("0d"x, ""))
    self~row(row["id"], allRight, wrong, res["hang_on"])
  end
  s~close
  o~close
  wall = (.DateTime~new - started)~totalMicroseconds
  decisions = fields
  log~log(.Log~INFO, "rows" rows "case exact" casesRight || "/" || rows "=" format(casesRight / max(1, rows),, 4) "field accuracy" fieldsRight || "/" || fields "=" format(fieldsRight / max(1, fields),, 4) "hang_on" hang)
  log~log(.Log~INFO, "time per row" format(decideTime / max(1, rows) / 1000,, 2) "ms; per decision" format(decideTime / max(1, decisions) / 1000,, 3) "ms; wall" format(wall / 1000000,, 2) "s; rss" self~rss "kB")
  summary = .directory~new
  summary["rows"] = rows; summary["cases_right"] = casesRight
  summary["fields"] = fields; summary["fields_right"] = fieldsRight
  summary["hang_on"] = hang
  summary["ms_per_row"] = decideTime / max(1, rows) / 1000
  summary["ms_per_decision"] = decideTime / max(1, decisions) / 1000
  summary["rss_kb"] = self~rss
  return summary

::method row
  expose logging
  use strict arg id, allRight, wrong, hangOn
  log = logging~loggerFor(self, "ROW")
  verdict = "RIGHT"
  if \allRight then verdict = "WRONG" wrong~makeString("L", ",")
  log~log(.Log~INFO, id verdict "hang_on=" || hangOn)

/* resident memory of this process, from /proc (Linux) */
::method rss
  f = "/proc/self/status"
  s = .stream~new(f)
  if s~open("read") <> "READY:" then return "?"
  v = "?"
  do forever
    l = s~linein
    if s~state <> "READY" then leave
    if l~word(1) = "VmRSS:" then v = l~word(2)
  end
  s~close
  return v

::requires "SlamDecision.cls"
::requires "json.cls"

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
::constant module_version "0.25"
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
    row = json~fromJson(.JsonText~utf8(line))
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


/* JsonText: json.cls (ooRexx 5.3) decodes \u00XX to one Latin-1 byte and
   leaves \uXXXX above 00FF undecoded. utf8 turns every \uXXXX escape in
   JSON text (surrogate pairs too) into UTF-8 bytes before json.cls reads
   it; an escaped backslash (\\u) stays as it is. */
::class JsonText public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::method utf8 class
  use strict arg text
  if text~pos("\u") = 0 then return text
  out = .mutableBuffer~new
  i = 1; n = text~length
  do while i <= n
    c = text~subchar(i)
    if c \= "\" then do; out~append(c); i = i + 1; iterate; end
    d = text~subchar(i + 1)
    if d \= "u" | \text~substr(i + 2, 4)~datatype("X") then do
      out~append(c || d); i = i + 2; iterate
    end
    cp = text~substr(i + 2, 4)~x2d
    i = i + 6
    if cp >= 55296 & cp <= 56319 & text~substr(i, 2) = "\u" & text~substr(i + 2, 4)~datatype("X") then do
      lo = text~substr(i + 2, 4)~x2d
      if lo >= 56320 & lo <= 57343 then do
        cp = 65536 + (cp - 55296) * 1024 + (lo - 56320)
        i = i + 6
      end
    end
    /* quotes, backslash and control characters stay escaped for json.cls */
    if cp < 32 | cp = 34 | cp = 92 then do
      out~append("\u" || cp~d2x(4))
      iterate
    end
    out~append(.JsonText~encode(cp))
  end
  return out~string
::method encode class
  use strict arg cp
  if cp < 128 then return cp~d2c
  if cp < 2048 then return (192 + cp % 64)~d2c || (128 + cp // 64)~d2c
  if cp < 65536 then return (224 + cp % 4096)~d2c || (128 + cp % 64 // 64)~d2c || (128 + cp // 64)~d2c
  return (240 + cp % 262144)~d2c || (128 + cp % 4096 // 64)~d2c || (128 + cp % 64 // 64)~d2c || (128 + cp // 64)~d2c

/* reword_rows.rex -- make reworded copies of decision rows: same home, same
 * questions, same expected answers, the request said by another author.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Usage:  rexx bin/reword_rows.rex ROWS.jsonl REWORDS.jsonl OUT.jsonl
 *  REWORDS holds one JSON object a line: {"id": row id, "n": 1, "request":
 *  "..."}. Each becomes a row with id "<row id>:rw<n>" and the new request.
 *  Lines that are not JSON, or name a row that is not there, are counted and
 *  reported, never silently dropped. Exit 0 when at least one row was made.
 */
parse arg rowsFile rewordsFile outFile .
if outFile = "" then do
  say "usage: rexx bin/reword_rows.rex ROWS.jsonl REWORDS.jsonl OUT.jsonl"
  exit 1
end
json = .json~new
rows = .directory~new
s = .stream~new(rowsFile)
if s~open("read") <> "READY:" then do; say "cannot read" rowsFile; exit 1; end
do while s~lines > 0
  line = s~linein
  if line~strip = "" then iterate
  r = json~fromJson(line)
  rows[r["id"]] = line
end
s~close
call SysFileDelete outFile
o = .stream~new(outFile)
o~open("write replace")
made = 0; bad = 0; missing = 0
w = .stream~new(rewordsFile)
if w~open("read") <> "READY:" then do; say "cannot read" rewordsFile; exit 1; end
do while w~lines > 0
  line = w~linein~strip
  if line = "" then iterate
  if line~left(1) <> "{" then do; bad = bad + 1; iterate; end
  rw = parseJson(json, line)
  if rw == .nil then do; bad = bad + 1; iterate; end
  if \rw~hasIndex("id") | \rw~hasIndex("request") then do; bad = bad + 1; iterate; end
  if \rows~hasIndex(rw["id"]) then do; missing = missing + 1; iterate; end
  row = json~fromJson(rows[rw["id"]])
  n = 0
  if rw~hasIndex("n") then n = rw["n"]
  row["id"] = rw["id"] || ":rw" || n
  row["state"]["request"] = rw["request"]
  o~lineout(json~toJson(row)~changeStr("0a"x, "")~changeStr("0d"x, ""))
  made = made + 1
end
w~close
o~close
say "reworded rows made" made || "; lines not read" bad || "; ids not found" missing
exit (made = 0)

::routine parseJson
  use strict arg json, line
  signal on syntax name notJson
  return json~fromJson(line)
notJson:
  return .nil

::requires "json.cls"

/* repair_run.rex -- run a repair sector over cases and write what it did.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *  Usage:  rexx bin/repair_run.rex json|xml|edi|format IN.jsonl OUT.jsonl [LOG]
 *  IN: one case a line, with id and in. OUT: one line a case with id,
 *  text, hang_on and the edit codes. Progress goes through the estate
 *  logging framework, one line per 100 cases and a summary.
 */
parse arg fmt inFile outFile logFile .
if fmt = "" | inFile = "" | outFile = "" then do
  say "usage: rexx bin/repair_run.rex json|xml|edi|format IN.jsonl OUT.jsonl [LOG]"
  exit 1
end
logging = .SlamDecisionLogging~new(logFile, .true)
log = logging~loggerFor(.RepairSectors~new, "RUN")
s = .stream~new(inFile); s~open("read")
o = .stream~new(outFile); o~open("write replace")
n = 0; hangs = 0
call time "R"
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  c = .json~new~fromJson(.JsonText~utf8(line))
  r = .RepairSectors~repair(fmt, c["in"])
  n = n + 1
  if r["hang_on"] \== "" then hangs = hangs + 1
  d = .directory~new
  d["id"] = c["id"]; d["text"] = r["text"]; d["hang_on"] = r["hang_on"]
  codes = .array~new
  do e over r["edits"]
    codes~append(e["code"])
  end
  d["edits"] = codes~makeString("L", " ")
  o~lineout(.json~new~toJson(d))
  if n // 100 = 0 then log~log(.Log~INFO, fmt n "cases")
end
s~close; o~close
log~log(.Log~INFO, fmt n "cases," hangs "with hang_on," format(time("E") / max(1, n) * 1000,, 2) "ms a case")
logging~close
exit 0

::requires "RepairSectors.cls"
::requires "SlamDecisionMcp.cls"

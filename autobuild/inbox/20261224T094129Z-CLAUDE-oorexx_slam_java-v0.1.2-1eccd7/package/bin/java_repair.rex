/* java_repair.rex -- check and fix one Java file from the command line.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-22.
 *  Usage: rexx bin/java_repair.rex FILE [RELEASE]
 *  Prints what was found and the repaired text. FILE is not changed.
 *  RELEASE (8, 11, 17, 21 ...) is the Java to judge by; default this JDK's.
 *  Exit 0: nothing to do or repaired; 1: refused; 2: usage.
 */
parse arg file release .
if file = "" | \SysFileExists(file) then do; say "usage: rexx bin/java_repair.rex FILE [RELEASE]"; exit 2; end
t = charin(file, 1, chars(file))
j = .JavaRepair~new(.JavaOracle~new(release))
r = j~repair(t)
j~close
say "hang_on:" r["hang_on"] "| valid:" r["valid"]
do e over r["edits"]; say "fixed  " e["code"] "line" e["line"] || ":" e["what"]; end
do e over r["warnings"]; say "warning" e["code"] "line" e["line"] || ":" e["what"]; end
say
if r["hang_on"] == "REFUSED" then do; say "-- as far as it got --"; say r["partial"]; exit 1; end
say r["text"]
if r~hasIndex("suggested") then do; say "-- suggested (what the warnings think was meant) --"; say r["suggested"]; end
exit 0
::requires "RepairJava.cls"

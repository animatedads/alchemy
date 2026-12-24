/* csharp_repair.rex -- check and fix one C# file from the command line.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *  Usage: rexx bin/csharp_repair.rex FILE [LANGUAGE [noimplicit]]
 *  Prints what was found and the repaired text. FILE is not changed.
 *  LANGUAGE (7.3, 8, 10, 12 ...) is the C# to judge by; default this SDK's newest.
 *  noimplicit: judge without .NET 6's implicit usings.
 *  Exit 0: nothing to do or repaired; 1: refused; 2: usage.
 */
parse arg file release implicit .
if release = "" then release = "latest"
if file = "" | \SysFileExists(file) then do; say "usage: rexx bin/csharp_repair.rex FILE [LANGUAGE [noimplicit]]"; exit 2; end
t = charin(file, 1, chars(file))
j = .CSharpRepair~new(.CsOracle~new(release, implicit <> "noimplicit"))
r = j~repair(t)
say "hang_on:" r["hang_on"] "| valid:" r["valid"]
do e over r["edits"]; say "fixed  " e["code"] "line" e["line"] || ":" e["what"]; end
do e over r["warnings"]; say "warning" e["code"] "line" e["line"] || ":" e["what"]; end
say
if r["hang_on"] == "REFUSED" then do; say "-- as far as it got --"; say r["partial"]; exit 1; end
say r["text"]
if r~hasIndex("suggested") then do; say "-- suggested (what the warnings think was meant) --"; say r["suggested"]; end
exit 0
::requires "RepairCSharp.cls"

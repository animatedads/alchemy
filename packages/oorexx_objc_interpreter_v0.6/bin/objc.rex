/* objc.rex -- run one Objective-C file.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *  Usage: rexx bin/objc.rex FILE [arc|mrc] [input=FILE]   (input=- : standard input)
 *  The program's own output goes to standard output. Standard error takes what
 *  NSLog wrote and what the interpreter has to say. Exit 0 returned, 1 refused, 3 exception, 2 usage.
 */
parse arg file rest
mode = ""; input = ""
do w over rest~makeArray(" ")
  if w~startsWith("input=") then do
    f = w~substr(7); if f == "-" then f = "/dev/stdin"; q = .stream~new(f); q~open("read binary")
    do while q~chars > 0; x = q~charin(, 65536); if x == "" then leave; input = input || x; end; q~close
  end
  else mode = w
end
if file = "" | \SysFileExists(file) then do; say "usage: rexx bin/objc.rex FILE [arc|mrc] [input=FILE]"; exit 2; end
e = .OcEngine~new; e~input = input; r = e~run(charin(file, 1, chars(file)), mode)
call charout , r["output"]
do l over r["log"]; call tell "NSLog:" l; end
do n over r["notes"]; call tell "note   " n[1] "line" n[2] || ":" n[3]; end
if r["outcome"] == "RETURN" then do; call tell "return " r["value"] "(" || r["mode"] || "," r["steps"] "steps)"; exit 0; end
if r["outcome"] == "REFUSE" then do; call tell "refused" r["code"] "line" r["line"] || ":" r["what"]; exit 1; end
call tell "uncaught exception, line" r["line"] || ":" r["what"]; exit 3
tell: .error~say(arg(1)); return
::requires "OcEngine.cls"

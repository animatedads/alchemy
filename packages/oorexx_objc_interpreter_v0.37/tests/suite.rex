/* suite.rex LIST OUT [STEPS] -- C or Objective-C programs of other people, one name a line, through the
 *  interpreter. A program is right when main gives 0 and, where FILE.expected is there, prints that.
 *  OUT gets a line for each: RIGHT, WRONG or REFUSED, code, line, words, name.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-26. */
parse arg list out most; if most == "" then most = 200000
call SysFileDelete out; n. = 0
do while lines(list) > 0
  f = linein(list); s = charin(f, 1, chars(f)); call stream f, "c", "close"
  e = .OcEngine~new; e~stepLimit = most; r = e~run(s, "mrc"); how = "RIGHT"; why = ""
  if r["outcome"] == "REFUSE" then do; how = "REFUSED"; why = r["what"]; if r["code"] == "INTERNAL" then how = "BROKEN"; end
  else if r["outcome"] \== "RETURN" then do; how = "WRONG"; why = r["what"]; end
  else if r["value"] \= 0 then do; how = "WRONG"; why = "gives" r["value"]; end
  else if SysFileExists(f".expected") then do; want = charin(f".expected", 1, chars(f".expected")); call stream f".expected", "c", "close"; if want \== r["output"] then do; how = "WRONG"; why = "prints something else"; end; end
  n.how = n.how + 1; c = r["code"]; if c == .nil then c = "-"; at = r["line"]; if at == .nil then at = 0
  call lineout out, how c"|"at"|"why~string~changeStr("0a"x, " ")~left(170)~strip"|"f; call lineout out
end
say n.right "right," n.wrong "wrong," n.refused "refused," n.broken "broke the interpreter"
::requires "OcEngine.cls"

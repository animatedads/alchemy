/* gnustep.rex LISTFILE OUT -- GNUstep's own test files (libs-base, Tests/base) through the
 *  interpreter, each after gnustep_shim.h. LISTFILE names one .m a line; OUT gets a line for
 *  each: outcome, checks passed, checks failed, code, words, file.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-25. */
parse arg list out; parse source . . me; h = me~left(me~lastPos("/"))"gnustep_shim.h"; shim = slurp(h); call SysFileDelete out
do while lines(list) > 0
  f = linein(list); s = slurp(f); call stream f, "c", "close"
  e = .OcEngine~new; e~stepLimit = 30000; r = e~run(shim || s, "")
  at = 0; if r["line"] \== .nil then at = r["line"] - 39; why = r["what"]; if why == .nil then why = ""
  t = "0a"x || r["output"]; ok = t~countStr("0a"x"ok"); bad = t~countStr("0a"x"FAIL")
  call lineout out, r["outcome"] ok bad r["code"] || "|" || at || "|" || why~string~changeStr("0a"x, " ")~left(150)~strip || "|" || f
end
::requires "OcEngine.cls"
::routine slurp                                  /* a file read whole and closed: autobuild allows 1,024 open files */
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t

/* horrors.rex -- the programs that go wrong: each names on its first line what
 *  must be said and on which line. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
 */
parse source . . me
here = me~left(me~lastPos("/")); bad = 0; n = 0
do kind over .array~of("notes", "refuse")
  call SysFileTree here || kind || "/*.m", "f.", "FO"
  do i = 1 to f.0
    src = slurp(f.i); parse var src . "expect" code line mode "0a"x
    en = .OcEngine~new; en~input = "12 x abcdefghijkl"; r = en~run(src, mode~strip)
    if kind == "notes" then do
      got = ""
      do x over r["notes"]; got = got x[1] x[2]; end
      if code == "NOTHING" then ok = got == "" & r["outcome"] == "RETURN"
      else ok = (got || " ")~pos(" " || code line || " ") > 0 & r["outcome"] == "RETURN"
      if \ok then got = got r["outcome"] r["code"] r["what"]
    end
    else do
      if r["outcome"] == "EXCEPTION" then got = r["name"] r["line"]
      else got = r["code"] r["line"]
      ok = got == code line
    end
    n = n + 1
    if \ok then do; bad = bad + 1; say "WRONG" f.i~substr(here~length + 1) "wants" code line "got" got; end
    else if arg(1) == "-v" then do
      say f.i~substr(f.i~lastPos("/") + 1)
      if kind == "refuse" then say "   " r["what"]
      else do x over r["notes"]; say "   " x[1] x[2] x[3]; end
    end
  end
end
say (n - bad) "of" n "horrors told right"
/* a code that no program here expects is a code that nobody would miss */
seen = .set~new; do kind over .array~of("notes", "refuse"); call SysFileTree here || kind || "/*.m", "f.", "FO"; do i = 1 to f.0; call stream f.i, "c", "close"; parse value linein(f.i) with . "expect" code .; call stream f.i, "c", "close"; seen~put(code); end; end
elsewhere = "INTERNAL MEMORY STACK_DEPTH FLOAT_RANGE UNREACHABLE STEP_LIMIT STOPPED CHANGE_NOT_LIVE CHANGE_DOES_NOT_FIT STATIC_IN_HEADER LIBRARY THREADS_ROOM CLOCK_READINGS PROGRAM_ANSWERS PROCESS WEB_ANSWERS HTTP_STATUS"      /* the ends of the interpreter itself, and what faults.rex, projects.rex and library.rex look at */
call SysFileTree here || "../Oc*.cls", "f.", "FO"; none = 0
do i = 1 to f.0
  t = slurp(f.i); call stream f.i, "c", "close"
  do how over .array~of('note("', 'refuse("')
    p = t~pos(how); do while p > 0; parse value t~substr(p + how~length, 60) with code '"' .; if code \== "" & code~verify(xrange("A", "Z") || "_") = 0 then if \seen~hasIndex(code) & wordpos(code, elsewhere) = 0 then do; seen~put(code); none = none + 1; say "NO TEST expects" code; end; p = t~pos(how, p + 1); end
  end
end
bad = bad + none
exit bad > 0
::requires "OcEngine.cls"
::routine slurp                                  /* a file read whole and closed: autobuild allows 1,024 open files */
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t

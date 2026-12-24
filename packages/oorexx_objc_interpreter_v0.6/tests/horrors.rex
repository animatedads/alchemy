/* horrors.rex -- the programs that go wrong: each names on its first line what
 *  must be said and on which line. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
 */
parse source . . me
here = me~left(me~lastPos("/")); bad = 0; n = 0
do kind over .array~of("notes", "refuse")
  call SysFileTree here || kind || "/*.m", "f.", "FO"
  do i = 1 to f.0
    src = charin(f.i, 1, chars(f.i)); parse var src . "expect" code line mode "0a"x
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
exit bad > 0
::requires "OcEngine.cls"

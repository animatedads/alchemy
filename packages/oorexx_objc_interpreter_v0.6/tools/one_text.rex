/* one_text.rex [FILE] -- the interpreter as one source text without a file
 *  beside it, for a µMI. Run as a program it takes a request as its argument
 *  and answers the recording; as a package it has the routine ocRun.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse arg file; if file == "" then file = "umi/objc_run.rex"
parse source . . me; here = me~left(me~lastPos("/tools/"))
b = .array~of("/* objc_run.rex -- made by tools/one_text.rex: change the classes, not this.", " *  Architecture: Tom Dyer. Code: Claude (Opus 5.6). */", "return ocRun(arg(1))", "::options digits 60")
do n over .array~of("OcLex", "OcParse", "OcRuntime", "OcFoundation", "OcMore", "OcEvery", "OcRegex", "OcEveryNS", "OcRecord", "OcEngine", "OcRun")
  f = here || n".cls"; t = charin(f, 1, chars(f)); call stream f, "c", "close"
  do l over t~makeArray("0a"x)
    if l~upper~left(10) == "::REQUIRES" | l~upper~left(9) == "::OPTIONS" then do
      if l~upper~left(9) == "::OPTIONS" & l \== "::options digits 60" then do; say "another ::options in" n; exit 1; end
      iterate
    end
    b~append(l)
  end
end
t = b~toString("L", "0a"x) || "0a"x
call SysFileDelete file; call charout file, t; call stream file, "c", "close"
say file t~length "bytes"

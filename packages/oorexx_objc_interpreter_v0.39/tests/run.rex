/* run.rex -- the programs whose compiled output is kept beside them.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6). FILE.expected was written
 *  by clang 18, libobjc2 and gnustep-base (tests/compare.sh -s). In apple/ GNUstep differs from Apple
 *  or has no answer: checked against the documentation. In mac/ the facts are clang's for a Mac (mac.py).
 */
parse source . . me
here = me~left(me~lastPos("/")); bad = 0; n = 0
do dir over .array~of("same", "random_kept", "every", "apple", "mac")
  call SysFileTree here || dir || "/*.m", "f.", "FO"
  do i = 1 to f.0
    if dir == "mac" & \f.i~endsWith(".run.m") then iterate
    en = .OcEngine~new; if SysFileExists(f.i".input") then en~input = slurp(f.i".input")
    r = en~run(slurp(f.i), "")
    e = f.i || ".expected"; want = slurp(e)
    got = r["output"]
    if dir \== "every" then do l over r["log"]
      l = l~makeArray("0a"x)~firstItem; if l == .nil then iterate
      if "({"~pos(l~left(1)) = 0 then got = got || l || "0a"x
    end
    n = n + 1
    if got == want & r["outcome"] == "RETURN" then iterate
    if r["outcome"] == "REFUSE" then if r["code"]~left(3) == "UB_" then if want~startsWith(got) then do; say "refused, rightly:" f.i~substr(here~length + 1) r["code"] "line" r["line"]; iterate; end
    bad = bad + 1; say "WRONG" f.i~substr(here~length + 1) r["outcome"] r["code"] r["what"]
  end
end
say (n - bad) "of" n "programs do what the compiled ones do"
exit bad > 0
::requires "OcEngine.cls"
::routine slurp                                  /* a file read whole and closed: autobuild allows 1,024 open files */
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t

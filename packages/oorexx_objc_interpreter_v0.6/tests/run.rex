/* run.rex -- the programs whose compiled output is kept beside them.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6). FILE.expected was written
 *  by clang 18, libobjc2 and gnustep-base (tests/compare.sh -s).
 */
parse source . . me
here = me~left(me~lastPos("/")); bad = 0; n = 0
do dir over .array~of("same", "random_kept", "every")
  call SysFileTree here || dir || "/*.m", "f.", "FO"
  do i = 1 to f.0
    en = .OcEngine~new; if SysFileExists(f.i".input") then en~input = charin(f.i".input", 1, chars(f.i".input"))
    r = en~run(charin(f.i, 1, chars(f.i)), "")
    e = f.i || ".expected"; want = charin(e, 1, chars(e))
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

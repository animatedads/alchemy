/* keep.rex -- FILE ..: write what the interpreter gives as FILE.expected.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6). Only for programs whose answer was
 * checked another way: against clang's output for a Mac (tests/mac), or Apple's documentation (tests/apple). */
parse arg files
do f over files~makeArray(" ")
  if f == "" then iterate
  e = .OcEngine~new; r = e~run(slurp(f), ""); got = r["output"]
  if f~pos("every/") = 0 then do l over r["log"]; l = l~makeArray("0a"x)~firstItem; if l == .nil then iterate; if "({"~pos(l~left(1)) = 0 then got = got || l || "0a"x; end
  if r["outcome"] \== "RETURN" then do; say f r["outcome"] r["code"] r["what"]; iterate; end
  call SysFileDelete f".expected"; call charout f".expected", got; call charout f".expected"
end
::requires "OcEngine.cls"
::routine slurp                                  /* a file read whole and closed: autobuild allows 1,024 open files */
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t

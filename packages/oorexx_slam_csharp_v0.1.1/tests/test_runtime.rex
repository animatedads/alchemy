/* test_runtime.rex -- the claims about run time, tested by running.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *  SLAM never runs what it is given. This test does run C#, but only the
 *  fixtures in tests/fixtures/runtime, which are this package's own.
 *  1. Each *_fails.cs throws the exception named in its first line; after
 *     SLAM's repair it runs and prints what its second line says.
 *  2. Submitted code is not run by a repair: a source whose static field,
 *     static constructor and module initialiser would write a file leaves none.
 */
here = filespec("location", .context~package~name)
tmp = SysTempFileName("/tmp/slamcsrt?????"); call SysMkDir tmp
j = .CSharpRepair~new
n = 0; fails = 0
call SysFileTree here || "fixtures/runtime/*_fails.cs", "F.", "FO"
do i = 1 to f.0
  n = n + 1
  t = charin(f.i, 1, chars(f.i)); call stream f.i, "C", "CLOSE"
  L = t~makeArray("0a"x)
  parse value L[1] with "// throws" ex .
  parse value L[2] with "// then prints" want
  a = run(t)
  if a~pos(ex) = 0 then do; fails = fails + 1; say "FAIL" filespec("name", f.i) "does not throw" ex || ":" a~left(120); end
  r = j~repair(t)
  if r["edits"]~items \= 1 then do; fails = fails + 1; say "FAIL" filespec("name", f.i) r["edits"]~items "edits"; end
  b = run(r["text"])
  if b~strip \== want~strip then do; fails = fails + 1; say "FAIL" filespec("name", f.i) "repaired prints" b~left(120) "not" want; end
end
if f.0 < 6 then do; fails = fails + 1; say "FAIL only" f.0 "runtime fixtures"; end
/* 2. nothing submitted is run */
n = n + 1
mark = tmp || "/was_run"
evil = 'using System.IO; public class Evil { static readonly int o = Mark(); static Evil() { Mark(); } public static int Mark() { File.WriteAllText("' || mark || '", "x"); return 1 } [System.Runtime.CompilerServices.ModuleInitializer] public static void Init() { Mark(); } }'
r = j~repair(evil)
if r["hang_on"] \== "" then do; fails = fails + 1; say "FAIL the marker source was not repaired" r["hang_on"]; end
if SysFileExists(mark) then do; fails = fails + 1; say "FAIL submitted code was run"; end
/* the same source, run on purpose, does write it: the test can fail */
call run r["text"] || " class M { static void Main() { } }"
if \SysFileExists(mark) then do; fails = fails + 1; say "FAIL the marker source would not have shown a run"; end
call SysFileDelete mark
call SysFileDelete tmp || "/T.cs"; call SysRmDir tmp
if fails = 0 then say "PASS runtime" n "checks"
else say "FAIL runtime:" fails "of" n
exit fails > 0

run: procedure expose tmp
  use arg t
  p = tmp || "/T.cs"
  s = .stream~new(p); s~open("write replace"); s~charout(t); s~close
  /* to a file, not a pipe: the compiler server that dotnet leaves running
     would hold a pipe open, and this test would wait for it */
  out = tmp || "/out.txt"
  address system .CsOracle~sdkRoot || "/dotnet run" p ">" out "2>&1 </dev/null"
  t = charin(out, 1, chars(out)); call stream out, "C", "CLOSE"; call SysFileDelete out
  return t~changeStr("0a"x, " ")

::requires "RepairCSharp.cls"

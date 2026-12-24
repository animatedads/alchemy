/* test_runtime.rex -- the claims about run time, tested by running.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-22.
 *  SLAM never runs what it is given. This test does run Java, but only the
 *  fixtures in tests/fixtures/runtime, which are this package's own.
 *  1. Each *_fails.java throws the exception named in its first line; after
 *     SLAM's repair it runs and prints what its second line says.
 *  2. Submitted code is not run by a repair: a source whose static block, and
 *     constructor, would write a file leaves no file; no class file appears.
 */
here = filespec("location", .context~package~name)
tmp = SysTempFileName("/tmp/slamjavart?????"); call SysMkDir tmp
j = .JavaRepair~new
n = 0; fails = 0
call SysFileTree here || "fixtures/runtime/*_fails.java", "F.", "FO"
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
evil = 'import java.nio.file.*; public class Evil { static { mark(); } static final Object o = mark(); Evil() { mark(); } static Object mark() { try { Files.writeString(Path.of("' || mark || '"), "x"); } catch (Exception e) { } return null } }'
r = j~repair(evil)
if r["hang_on"] \== "" then do; fails = fails + 1; say "FAIL the marker source was not repaired" r["hang_on"]; end
if SysFileExists(mark) then do; fails = fails + 1; say "FAIL submitted code was run"; end
/* the same source, run on purpose, does write it: the test can fail */
call run r["text"]~changeStr("public class Evil {", "public class Evil { public static void main(String[] a) { }")
if \SysFileExists(mark) then do; fails = fails + 1; say "FAIL the marker source would not have shown a run"; end
call SysFileDelete mark
dir = j~oracle~directory
call SysFileTree dir || "/*.class", "K.", "FOS"
n = n + 1
if k.0 > 0 then do; fails = fails + 1; say "FAIL" k.0 "class files were made"; end
j~close
if SysFileExists(dir) then do; fails = fails + 1; say "FAIL the working directory was left behind"; end
call SysFileDelete tmp || "/T.java"; call SysRmDir tmp
if fails = 0 then say "PASS runtime" n "checks"
else say "FAIL runtime:" fails "of" n
exit fails > 0

run: procedure expose tmp
  use arg t
  p = tmp || "/T.java"
  s = .stream~new(p); s~open("write replace"); s~charout(t); s~close
  o = .array~new
  address system "java" p "2>&1" with output using (o)
  return o~makeString("L", " ")

::requires "RepairJava.cls"

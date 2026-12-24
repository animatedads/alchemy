/* test_release.rex - an engine that is disposed of is let go. Architecture: Tom Dyer.
   Code: Claude (Opus 5.6), 24 Dec 2026, lane cornerman-browser. Until v0.9-dev8 every
   engine stayed in memory for as long as its process, about 45 MB each. */
bad = 0
before = .JSMethodDispatch~registeredCount
a = .Rexxmas~new
b = .Rexxmas~new
a~run("function f() { return 7; } var o = { m: function () { return f() + 1; } };")
two = .JSMethodDispatch~registeredCount
b~dispose
call check "the other engine works on", a~eval("o.m()")~string, 8
a~dispose
call check "an engine registers functions", two > before, 1
call check "nothing is held", .JSMethodDispatch~registeredCount, before
c = .Rexxmas~new
call check "a new one after them", c~eval("[3,1,2].sort().join()")~string, "1,2,3"
c~dispose
.JSInterpreter~keptMost(0)
d = .Rexxmas~new
long = "var s = 0;" || copies("s += 1;", 1000)
d~run(long)
d~run(long)
call check "with no store a script still runs twice", d~eval("s")~string, 1000
d~dispose
if bad > 0 then exit 1
say "PASS test_release (5 checks)"
exit 0
check:
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say "FAIL" arg(1) "got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::requires "Rexxmas.cls"

/* test_later.rex - bodies of functions in a large script are read at their first call.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026, lane cornerman-browser. */
bad = 0
fill = copies("/* fill */ ", 500)                           /* 5000 characters: large */
pad = copies("x = x + 1; ", 20)
e = .Rexxmas~new
src = fill || "function outer(a, b = 2) { var x = 0;" pad "function inner(c) { var x = c;" pad "return x + a; } return inner(b) + arguments.length; }" || -
 "var arrow = (n) => { let x = n;" pad "return this === undefined ? -1 : x; };" || -
 "function* gen() { var x = 0;" pad "yield x; yield x + 1; }" || -
 "var K = class { constructor(v) { var x = v;" pad "this.v = x; } get twice() { var x = this.v;" pad "return x + this.v; } }" || -
 "function strict() { 'use strict'; var x = 0;" pad "return typeof this; }" || -
 "function re(s) { var x = 0;" pad "return s.replace(/}/g, '{').length + `${x}}`.length; }" || -
 "var once = (function () { var x = 0;" pad "return x; })();" || -
 "function never() { var x = 0;" pad "var = ; }"
e~run(src)
call check "defaults, a nested function, arguments", e~eval("outer(5)")~string, 28
call check "again, now it is read", e~eval("outer(5, 3) + outer(1)")~string, 54
call check "an arrow function", e~eval("arrow(1)")~string, 21
call check "a generator", e~eval("Array.from(gen()).join()")~string, "20,21"
call check "a class", e~eval("new K(2).twice")~string, 64
call check "strict", e~eval("strict()")~string, "undefined"
call check "brackets in a pattern and a template", e~eval("re('a}}')")~string, 6
call check "called where it stands", e~eval("once")~string, 20
call check "a mistake comes at the call, as a SyntaxError", e~eval("(function () { try { never(); return 'ran'; } catch (x) { return x.name; } })()")~string, "SyntaxError"
call check "and again at the next call", e~eval("(function () { try { never(); return 'ran'; } catch (x) { return x.name; } })()")~string, "SyntaxError"
/* a small script is read as a whole: the mistake is found before anything runs */
e~run("var small = 1;")
call check "a small script with a mistake does not run", runs(e, "small = 2; function n() { var x = 0;" pad "var = ; }") e~eval("small")~string, "0 1"
tree = .JSParser~new(src, 0, 1)~parseProgram
call check "a body waits as text", tree["body"][1]["body"]~hasIndex("later") tree["body"][1]["body"]~hasIndex("body"), "1 0"
e~dispose
if bad > 0 then exit 1
say "PASS test_later (12 checks)"
exit 0
runs: procedure
  use arg e, s
  signal on syntax name no
  e~run(s)
  return 1
  no:
  return 0
check:
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say "FAIL" arg(1) "got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::requires "Rexxmas.cls"

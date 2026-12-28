/* t03_rpg.rex -- the RPG plugin through the designer's plugin host: members,
   lines by fields, colours, completion, check, run, step, tests; and a screen
   tried on the Terminal Machine.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx t03_rpg.rex PLUGINS                                            */
parse arg plugins
.local~checks = 0; .local~fails = 0
here = filespec("location", .context~package~name)
.OodUi~use("en")
host = .OodPluginHost~new(plugins)
rp = host~enable("rpg")
nl = "0a"x; tab = "09"x
c = rp~columns

-- lines by their fields
l = c~blank("rpg", "C")
do x over .RpgColumns~pairs("F1=HOURS OP=MULT F2=RATE RESULT=GROSS LEN=7 DEC=2 EXT=H"); l = c~put("rpg", l, x[1], x[2]); end
call check "RPG III, by fields: every column its own", l == "     C           HOURS     MULT RATE      GROSS   72H", l
l = c~put("rpgle", c~blank("rpgle", "C"), "OP", "EVAL"); l = c~put("rpgle", l, "EXPR", "A = B + 1")
call check "RPG IV: EVAL has an expression from 36", l == "     C                   EVAL      A = B + 1", l
l = c~blank("rpgle", "D")
do x over .RpgColumns~pairs("NAME=TOTAL DEF=S TO=10 TYPE=I DEC=0 KEYWORDS=""INZ(5)"""); l = c~put("rpgle", l, x[1], x[2]); end
call check "a definition", l == "     D TOTAL           S             10I 0 INZ(5)" | l == "     DTOTAL            S             10I 0 INZ(5)", l
p = .RpgColumns~pairs("F2='IT''S ME' OP=MOVEL")
call check "a literal keeps its quotes and blanks", p[1][2] == "'IT''S ME'" & p[2][2] == "MOVEL"
call refused c, "rpg", "     C", "F1", "MUCHTOOLONGNAME", "has 10 columns"
call refused c, "rpg", "     C", "WIDTH", "3", "has no field WIDTH"
kk = rp~kit("rpg")
call check "a line without a slip has none", rpgSlips(kk, "     C           HOURS     MULT RATE      GROSS   72H")~items = 0
o = rpgSlips(kk, "     C           HOURS    MULT RATE      GROSS   72H")
call check "a slip: everything from MULT on one column left", codes(o)~wordPos("OPERATION") > 0, codes(o)
o = c~outside("rpgle", "     DTOTAL            S             10I 0"~left(42)"X")
call check "a slip: column 43 of a definition belongs to nothing", o~items = 1 & o[1] = 43, o~makeString("L", " ")
call check "a slip: a length not at the right", c~askew("rpgle", "     DTOTAL            S          10   I 0")~items = 1

-- colours and state
k = rp~kit("rpgle"); g = k~language
call check "colours: EVAL a keyword, *INLR a directive word", styleAt(g, "     C                   EVAL      *INLR = *ON", 26) == "keyword" & styleAt(g, "     C                   EVAL      *INLR = *ON", 36) == "directive"
call check "  a comment in column 7", styleAt(g, "      * words", 7) == "comment"
call check "  behind **FREE all is free form", g~tokens("dcl-s x int(10);", g~tokens("**FREE", "")[2])[1][1][3] == "keyword"
call check "  behind ** all is data, until another program begins", g~tokens("C EVAL", "rpgle DATA")[1][1][3] == "string" & g~tokens("/* CRTRPGPGM: X */", "rpgle DATA")[2] == "rpg"
cl = rp~kit("clp")~language
call check "  CL: a comment over two lines", cl~tokens("PGM /* a", "")[2] == "clp REM" & cl~tokens("b */ ENDPGM", "clp REM")[2] == "clp"

-- completion knows its column
src = "     D GROSS           S              9P 2" || nl || "     C                   EV" || nl
call check "completion in the operation: EVAL, EVALR; no names", offered(k, src, "EV", .false) == "EVAL EVALR EVAL-CORR", offered(k, src, "EV", .false)
src = "     D GROSS           S              9P 2" || nl || "     C                   EVAL      GR" || nl
call check "  in the expression: the program's GROSS", offered(k, src, "GR", .true)~wordPos("GROSS") > 0, offered(k, src, "GR", .true)
src = "     C                   EVAL      X = %TR" || nl
call check "  functions", offered(k, src, "%TR", .true)~wordPos("%TRIML") > 0, offered(k, src, "%TR", .true)

-- through the host
pr = .OodProject~new("Payroll")
v = host~viewOpen("rpg", "rpg", pr)
call check "nothing yet: how to begin", host~viewData(v, 0)~pos("No programs yet") > 0
a = host~viewAct(v, "new", 0, "HELLO rpgle")
call check "New", a == "1" || tab || "HELLO made, in HELLO.rpgle.", a
a = host~viewAct(v, "line", 1, "+1 D NAME=N DEF=S TO=5 TYPE=P DEC=0 KEYWORDS=INZ(6)")
a = host~viewAct(v, "line", 1, "+2 C OP=EVAL EXPR=""N = N * 7""")
a = host~viewAct(v, "line", 1, "+3 C F1=N OP=DSPLY")
call check "Line: three put in by their fields", a~pos("Line 4 written") > 0, a
call check "  the person stays in the view (the studio would open the source on its own tab)", a~countStr("09"x) = 1, a
a = host~viewAct(v, "check", 1, "")
call check "Check, by the Machine Interface engine", a~pos("HELLO is right") > 0, a
a = host~viewAct(v, "run", 1, "")
d = host~viewData(v, 1)
call check "Run: it prints 42, and N is 42", a~pos("ran to its end") > 0 & d~pos("DSPLY     42\n") > 0 & d~pos("N             PKD(5,0)") > 0, a
a = host~viewAct(v, "step", 1, "start")
call check "Step: back to the first statement", a~pos("Before HELLO line 3") > 0, a
call check "  N is 6 there", shows(host, v, "N") = 6, shows(host, v, "N")
a = host~viewAct(v, "step", 1, "+1")
call check "  one statement on: line 4, N is 42", a~pos("line 4") > 0 & shows(host, v, "N") = 42, a shows(host, v, "N")
a = host~viewAct(v, "step", 1, "-1")
call check "  and back: N is 6 again", a~pos("line 3") > 0 & shows(host, v, "N") = 6, a shows(host, v, "N")
a = host~viewAct(v, "test", 1, "keep seven sixes")
call check "Test: kept, with the advice to read it", a~pos("Read what it expects") > 0, a
a = host~viewAct(v, "test", 1, "")
call check "  it passes, and the view says what a kept test is worth", a~pos("1 of 1 tests pass") > 0 & host~viewData(v, 1)~pos("nothing changed, not that it is what IBM") > 0, a
a = host~viewAct(v, "line", 1, "3 EXPR=""N = N * 8""")
a = host~viewAct(v, "test", 1, "")
call check "  the program changed: the test fails and says how", a~pos("0 of 1") > 0 & host~viewData(v, 1)~pos("should be 'DSPLY     42' and is 'DSPLY     48'") > 0, a
a = host~viewAct(v, "line", 1, "3 EXPR=""M = N * 8""")
a = host~viewAct(v, "check", 1, "")
call check "Check: a name that is not there, at the person's own line", a~pos("HELLO line 3: M is not defined") > 0 & a~makeArray(tab)~items = 4, a
a = host~viewAct(v, "line", 1, "3 EXPR=""N = N / 0""")
a = host~viewAct(v, "run", 1, "")
call check "Run: divided by zero, at line 3", a~pos("HELLO line 3: divides by 0") > 0, a

-- two members, two languages
do n over .array~of("PAY.rpgle", "SHOW.rpg"); pr~addDoc(n~makeArray(".")[1], n, fileText(here"../examples/"n)); end
a = host~viewAct(v, "run", 2, "")
call check "RPG IV calls RPG III of the same project", a~pos("PAY ran to its end") > 0 & host~viewData(v, 2)~pos("DSPLY      41500\n") > 0 & host~viewData(v, 2)~pos("415.00") > 0, a
doc = pr~docNamed("SHOW")
doc~setText(doc~text~changeStr("DSPLY", "DSPLX"), .nil)
a = host~viewAct(v, "check", 2, "")
call check "a mistake in the called member is shown there, not in the caller", a~word(1) == "3" & a~pos("SHOW line") > 0, a
td = pr; do x over pr~docs; if x~file~right(8) == ".rpgtest" then td = x; end
td~setText("tset wrong" || nl, .nil)
a = host~viewAct(v, "test", 1, "")
call check "tests that cannot be read say their line", a~pos("Line 1") > 0, a
host~viewClose(v)

-- a screen tried on the terminal
host~enable("screens")
s = host~viewOpen("screens", "as400", pr)
ig = host~viewAct(s, "new", 0, "X")
sd = pr~addDoc("CUSTMNT", "CUSTMNT.dspf", fileText(here"../examples/CUSTMNT.dspf"))
ig = host~viewRefresh(s)
a = host~viewAct(s, "try", 1, "NAME=Smith; LIMIT=500; F6")
d = host~viewData(s, 1)
call check "Try: typed on the 5250, what the program gets", a~pos("CUSTREC tried, with F6") > 0 & d~pos("* NAME        'Smith'") > 0 & d~pos("*IN06 = 1") > 0, a
call check "  the screen shows it", d~pos("Name:              Smith") > 0
a = host~viewAct(s, "try", 1, "NAME=Smith; F3")
call check "  F3 is a CA key: no fields", host~viewData(s, 1)~pos("sends none of what was typed") > 0, a
a = host~viewAct(s, "try", 1, "F7")
call check "  F7 is no key of this screen", a~pos("F7 is not a key") > 0, a
a = host~viewAct(s, "try", 1, "BALANCE=5")
call check "  an output field takes no input", a~pos("BALANCE takes no input") > 0, a
a = host~viewAct(s, "try", 1, "LIMIT=ABC")
call check "  letters in a number: said", a~pos("LIMIT is a number") > 0, a
say "t03_rpg:" .checks - .fails "of" .checks "checks passed"
exit .fails

::routine check
  use arg what, ok, seen = ""
  .local~checks = .checks + 1
  if ok == .true then do; say "  ok  " what; return; end
  .local~fails = .fails + 1
  say "  FAIL" what "[" || seen || "]"
::routine refused
  use arg c, d, l, n, v, want
  signal on syntax name said
  ig = c~put(d, l, n, v)
  call check "refused:" want, .false, ig
  return
said:
  call check "refused:" want, condition("A")[1]~pos(want) > 0, condition("A")[1]
::routine codes
  use arg a
  o = ""; do x over a; o = o x[3]; end
  return o~strip
::routine styleAt
  use arg g, l, col
  do r over g~tokens(l, "")[1]; if r[1] <= col & r[1] + r[2] > col then return r[3]; end
  return ""
::routine offered
  use arg k, text, prefix, any
  p = text~lastPos(prefix)
  q = .directory~new
  q~text = text; q~caret = p + prefix~length; q~prefix = prefix; q~prefixStart = p
  o = ""
  do x over k~provider~propose(q); o = o x~text; end
  return o~strip
::routine shows
  use arg host, v, name
  d = host~viewData(v, 1)
  p = d~pos("\n" || name~left(14) || "PKD"); if p = 0 then return "?"
  return d~substr(p + 28, 12)~makeArray("\n")[1]~strip
::routine fileText
  use arg f
  s = .stream~new(f); t = s~charIn(1, s~chars); s~close
  return t
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "OodProject.cls"
::requires "RpgColumns.cls"
::requires "RpgLanguage.cls"

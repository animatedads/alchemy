/* t21_cobolstep.rex -- Step for ANS COBOL on MVS: the copy that says where it is, and the walk along what it printed.
   usage: rexx t21_cobolstep.rex PLUGINS
   tests/os3/STEPS.cob says itself what each field holds (SEEN NAME VALUE) and ends by an S0C7 at line 50.  step_steps.prt and
   step_wages.prt are its copy and that of examples/WAGES.cob, run by AlchemyOS3xx dev7 on 1 January 2027; user and password are taken out.
   With AOS_HOME, AOS_VOLUMES and AOS_WORK set, MVS itself is asked again.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).          */
parse arg plugins .
.local~checks = 0; .local~fails = 0; nl = "0a"x
here = filespec("location", .context~package~name); steps = text(here"os3/STEPS.cob"); wages = text(here"../examples/WAGES.cob"); wtax = text(here"../examples/WTAX.cob")
say "the copy"
c = cobolTraced(steps~makeArray(nl), 1); t = c~toString; wide = 0; do l over c; if l~length > 72 then wide += 1; end
call check "no line past 72", wide = 0, wide
call check "nothing in a literal or a comment is taken for a statement", t~pos("DISPLAY THIS. MOVE THAT' TO SAID") > 0 & t~pos("SAYS MOV"nl"      -    'E AND STOP RUN' TO SAID.") > 0, t~substr(t~pos("A LITERAL"), 200)
call check "each statement on a line gets its own mark, and no word of a literal", t~countStr("STEP 01 00045'") = 2 & t~countStr("STEP 01 00032'") = 1, t~countStr("STEP 01 00045'") t~countStr("STEP 01 00032'")
call check "sections: what it adds is a section of its own", t~pos("ZZSTEP-SAYS SECTION.") > 0, "no"
call check "EXIT stays alone", t~pos("       F-9. EXIT.") > 0, "no"
f = ""; do d over cobolFields(cobolWords(steps~makeArray(nl))); f = f d["show"]; end
call check "the fields: no FILLER, no name that stands twice, none over 256, no table in a table", f == " N TOT SHOWN WHO LONG-ONE FL PACKED LOOKS SAID T(1) T(2) T(3)", f
f = ""; do d over cobolFields(cobolWords(wages~makeArray(nl))); f = f d["show"]; end; call check "none of a file's record: it may have no storage yet", f~wordPos("C-NAME") = 0 & f~wordPos("GROSS") > 0, f
bare = "       IDENTIFICATION DIVISION."nl"       PROGRAM-ID. X."nl"       DATA DIVISION."nl"       LINKAGE SECTION."nl"       77  GIVEN PIC X."nl"       77  NOT-GIVEN PIC X."nl"       PROCEDURE DIVISION USING GIVEN."nl
f = ""; do d over cobolFields(cobolWords((bare"           STOP RUN.")~makeArray(nl))); f = f d["show"]; end; call check "of the linkage only what is handed over", f == " GIVEN", f
t = cobolTraced((bare"       A. ALTER B TO PROCEED TO C. GO TO A."nl"       B. GO TO."nl"       C. STOP RUN.")~makeArray(nl), 1)~toString
call check "a GO TO that is altered stays alone in its paragraph", t~pos("B. GO TO.") > 0 & t~countStr("DISPLAY '??STEP 01 00008'") = 1, t
call check "DECLARATIVES: refused, with the reason", refusal(bare"       DECLARATIVES.")~pos("DECLARATIVES") > 0, refusal(bare"       DECLARATIVES.")
say "the walk"
e = .Os3Engine~new; u = .RpgUnit~new("STEPS", "cob", steps)
x = .CobolTrace~new(u, e~tracedLines(text(here"os3/step_steps.prt"), "cob")); s = .ExecSession~new(.nil, u, x); call walked
call check "N is -21 in a table, as a person writes it", ends(s, "T(3)") == "-21" & ends(s, "TOT") == "-42.75", ends(s, "T(3)") ends(s, "TOT")
call check "200 letters over two lines of print", ends(s, "LONG-ONE") == copies("AB", 100), ends(s, "LONG-ONE")
call check "the picture is its type", typeOf(s, "TOT") == "S9(5)V99 COMP-3", typeOf(s, "TOT")
u = .RpgUnit~new("WAGES", "cob", wages, .array~of(.array~of("WTAX", "cob", wtax))); x = .CobolTrace~new(u, e~tracedLines(text(here"os3/step_wages.prt"), "cob")); s = .ExecSession~new(.nil, u, x)
call check "WAGES prints what it always prints, and none of the marks", x~output~items = 4 & x~output~toString~pos("SMITH         420.00      64.00") > 0 & x~output~toString~pos("1,046.00") > 0, x~output~toString
s~start; do while s~forward; if s~statement[1] == "WTAX" then leave; end; w = s~statement; call check "into WTAX", w[2] = 11 & ends(s, "WTAX.GROSS") == "420.00", w[2] ends(s, "WTAX.GROSS")
do 3; s~forward; end; call check "  the tax is worked out there: 64.00", s~statement[2] = 14 & ends(s, "WTAX.TAX") == "64.00", s~statement[2] ends(s, "WTAX.TAX")
s~back; call check "  and one back it is not yet", s~statement[2] = 13 & ends(s, "WTAX.TAX") == "0.00", s~statement[2] ends(s, "WTAX.TAX")

if e~unavailable \== "" then say "MVS itself: not run," e~unavailable
else do
  say "MVS itself"
  .OodUi~use("en"); host = .OodPluginHost~new(plugins); host~enable("screens"); host~enable("rpg")
  pr = .OodProject~new("W"); pr~addDoc("WAGES", "WAGES.cob", wages); pr~addDoc("WTAX", "WTAX.cob", wtax); v = host~viewOpen("rpg", "rpg", pr)
  a = host~viewAct(v, "run", 1, ""); a = host~viewAct(v, "step", 1, "start"); call check "Step in the view: the first statement", a~pos("WAGES line 32") > 0, a
  a = host~viewAct(v, "step", 1, "42"); d = host~viewData(v, 1); call check "  to line 42: the first wage is printed", a~pos("WAGES line 42") > 0 & d~pos("SMITH         420.00") > 0 & d~pos("JONES         546.00") = 0, a d
  u = .RpgUnit~new("STEPS", "cob", steps); r = e~run(u); s = r~session; call check "an S0C7: Run says it", r~code~left(10) == "ABEND S0C7", r~code
  call check "  and Step can go there", s~ready == "", s~ready
  x = e~walk(u); call check "  with the same output", x~output~toString == r~output~toString, x~output~toString; call walked
  long = bare~changeStr(" USING GIVEN", "")~changeStr("       LINKAGE SECTION.", "       WORKING-STORAGE SECTION.")"       A. MOVE 'X' TO GIVEN. GO TO A."
  x = e~walk(.RpgUnit~new("X", "cob", long)); ok = \x~isA(.string); if ok then ok = (x~steps~items > 50); call check "a program without an end can be walked until it was stopped", ok, x
end
say "t21:" .checks "checks," .fails "wrong"
exit (.fails > 0)

walked: procedure expose s steps
  src = steps~makeArray("0a"x); right = 0; wrong = ""; s~start
  do until s~ended
    w = s~statement; n = s~output~items; have = .directory~new; do a over s~values; have[a[1]] = a[3]; end
    s~forward; said = s~output~section(n + 1)~toString("L", "")
    if src[w[2]]~pos("'SEEN ") = 0 | said~pos("SEEN ") \= 1 then iterate
    parse var said "SEEN" name is .; h = have[name]; if h == .nil then h = "?"
    if h == is then right += 1; else if h~datatype("N") & is~datatype("N") then if h = is then right += 1; else wrong = wrong name; else wrong = wrong name
  end
  call check "each of the 6 fields holds what the program says", right = 6 & wrong == "", right wrong
  call check "it ends at the statement that failed, line 50", s~statement[2] = 50, s~statement[2]
  return
ends: procedure
  use arg s, name
  do a over s~values; if a[1] == name then return a[3]; end
  return ""
typeOf: procedure
  use arg s, name
  do a over s~values; if a[1] == name then return a[2]; end
  return ""
refusal: procedure
  use arg source
  signal on syntax name refused
  c = cobolTraced(source~makeArray("0a"x), 1); return "taken"
refused:
  return condition("O")~additional[1]
check: procedure
  use arg name, ok, said = ""
  .local~checks = .checks + 1
  if ok then say "  ok   " name
  else do; say "  WRONG" name "--" said; .local~fails = .fails + 1; end
  return
::routine text
  use strict arg f
  s = .stream~new(f); t = s~charIn(1, s~chars); s~close
  return t~changeStr("0d"x, "")
::requires "OodPlugins.cls"
::requires "OodProject.cls"
::requires "OodUi.cls"
::requires "RpgPlugin.cls"
::requires "Os3Engine.cls"
::requires "CobolTrace.cls"

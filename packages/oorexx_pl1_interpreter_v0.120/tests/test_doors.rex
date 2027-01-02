#!/usr/bin/env rexx
/* test_doors.rex - the doors of the PL/I engine that a bench or an LLM uses  */
/* to look inside a running program: listener, inspect, watch, injectAt,      */
/* coverage, trace, datasets, members, clock, the result of a run.            */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/* The package folder src must be on REXX_PATH. Exit 0 only if all pass.      */
signal on syntax name failed
fails = 0
src = ' T: PROC OPTIONS(MAIN);'                                   || "0A"x ||,
      '   DCL BALANCE FIXED DEC(7,2) INIT(100);'                  || "0A"x ||,
      '   DCL I FIXED BIN(15);'                                   || "0A"x ||,
      '   DO I = 1 TO 3;'                                         || "0A"x ||,
      '     BALANCE = BALANCE - 30;'                              || "0A"x ||,
      '   END;'                                                   || "0A"x ||,
      '   IF BALANCE < 0 THEN'                                    || "0A"x ||,
      '     PUT LIST(''OVERDRAWN'');'                             || "0A"x ||,
      '   PUT SKIP LIST(''DATE'', DATE());'                       || "0A"x ||,
      ' END T;'

call progress "doors: plain run"
e = .PlEngine~new
r = e~run(src)
call check r["outcome"] == "RETURN", "plain run returns"
call check r["output"]~pos("OVERDRAWN") = 0, "plain run is not overdrawn"
call check r["vars"]["BALANCE"] = 10, "vars of the main procedure: BALANCE is 10, got" r["vars"]["BALANCE"]
call check r["coverage"][8] == .nil, "line 8 never ran"
call check r["coverage"][5] = 3, "line 5 ran three times"
call check r["output"]~pos("000101") > 0, "the clock is the fixed clock"

call progress "doors: listener and inspect"
e = .PlEngine~new
w = .Watcher~new
e~listener = w
r = e~run(src)
call check w~seen~items = r["steps"], "the listener saw every statement:" w~seen~items "of" r["steps"]
call check w~atLine5 == "100 70 40", "inspect at line 5 saw BALANCE 100 70 40, got" w~atLine5

/* what the result of a run says of a member of a UNION whose bytes are no number, asked once */
call progress "doors: a UNION member with bad bytes"
e = .PlEngine~new
r = e~run(" M: PROC OPTIONS(MAIN); DCL 1 U UNION UNALIGNED, 2 D FIXED DEC(1), 2 C CHAR(1); D = 1; C = '9'; END M;")
call check r["vars"]["U"]~pos("bad bytes X'39'") > 0, "the first look at U shows the bad bytes, got" r["vars"]["U"]

/* a built-in function that is added later must be refused by the f flavour, or be named here */
call progress "doors: what the f flavour takes for a built-in function"
fHas = ,
        "ABS ADD ADDR ALL ALLOCATION ANY ATAN ATAND ATANH BINARY BIN BIT",
        "BOOL CEIL CHAR CHARACTER COS COSD COSH DATE DECIMAL DEC DIM DIVIDE ERF",
        "ERFC EXP FIXED FLOAT FLOOR HBOUND HIGH INDEX LBOUND LENGTH LINENO LOG LOG10 LOG2",
        "LOW MAX MIN MOD MULTIPLY NULL NULLO ONCHAR ONCODE ONCOUNT ONFILE ONKEY DATAFIELD ONLOC ONSOURCE",
        "PRECISION PREC POLY PROD REPEAT ROUND SIGN SIN SIND SINH SQRT",
        "STRING COUNT COMPLEX CPLX REAL IMAG CONJG EMPTY SUBSTR SUM",
        "TAN TAND TANH TIME TRANSLATE TRUNC UNSPEC VERIFY"
fd = .PlDialectF~new
extra = ""
do w over .PlEngine~new~builtinNames~makeArray(" ")
  if fd~checkBuiltin(w, 1) == "" then if fHas~wordPos(w) = 0 then extra = extra w
end
call check extra == "", "the f flavour takes only the built-in functions of the list; not in it:" extra

/* what inspect says of CONTROLLED storage before, with and after a generation */
call progress "doors: inspect CONTROLLED storage"
e = .PlEngine~new
w = .ControlledWatcher~new
e~listener = w
nl = "0A"x
r = e~run(" C: PROC OPTIONS(MAIN);"nl" DCL A FIXED BIN(31) CONTROLLED;"nl" PUT LIST('X');"nl" ALLOCATE A; A = 7;"nl" PUT LIST(A);"nl" FREE A;"nl" PUT LIST('Y');"nl" END C;")
call check w~said~makeString("L", "/") == "(CONTROLLED, not allocated)/7/(CONTROLLED, not allocated)", "inspect of CONTROLLED storage, got" w~said~makeString("L", "/")

/* to look at a member behind a pointer without a value must not end the program (REQ-00019289) */
call progress "doors: inspect behind a pointer without a value"
e = .PlEngine~new
w = .MemberWatcher~new
e~listener = w
r = e~run(" B: PROC OPTIONS(MAIN);"nl" DCL P POINTER, 1 R BASED(P), 2 KEY FIXED BIN(31);"nl" PUT LIST('X');"nl" ALLOCATE R; KEY = 7;"nl" PUT LIST(KEY);"nl" FREE R;"nl" END B;")
call check r["outcome"] == "RETURN", "the program that is looked at runs to its end, got" r["outcome"]
call check w~said~makeString("L", "/") == "?/7", "inspect of KEY before and after ALLOCATE, got" w~said~makeString("L", "/")

call progress "doors: a note is counted, not repeated"
e = .PlEngine~new
r = e~run(" C: PROC OPTIONS(MAIN);"nl" DCL A CHAR(2), I FIXED BIN(31);"nl" DO I = 1 TO 3; A = 'XYZ'; END;"nl" END C;")
cut = ""
do nt over r["notes"]
  if nt~word(1)~strip("T", ":") == "STRING_CUT" then cut = cut nt
end
call check cut~pos("(3 times)") > 0 & cut~countStr("STRING_CUT") = 1, "one note, three times, got" cut

call progress "doors: watch and trace"
e = .PlEngine~new
e~watch("balance")
e~traceOn = .true
r = e~run(src)
call check r["watch"]~items = 4, "four changes of BALANCE watched, got" r["watch"]~items
call check r["watch"][2] == "line 5: BALANCE 100 -> 70", "second change, got" r["watch"][2]
call check r["trace"]~items = r["steps"], "one trace line per statement"

call progress "doors: inject a fault"
e = .PlEngine~new
e~injectAt(7, "BALANCE = BALANCE - 500;")
r = e~run(src)
call check r["output"]~pos("OVERDRAWN") > 0, "with the injection the overdrawn path runs"
call check r["coverage"][8] = 1, "line 8 ran"
seen = .false
do n over r["notes"]
  if n~word(1) == "INJECTED" then seen = .true
end
call check seen, "the injection is noted in the result"

call progress "doors: inject a condition, once, on the second pass"
e = .PlEngine~new
e~injectAt(5, "SIGNAL ZERODIVIDE;", 2)
r = e~run(src)
call check r["outcome"] == "CONDITION", "the injected ZERODIVIDE ends the program, got" r["outcome"]
call check r["name"] == "ZERODIVIDE" & r["oncode"] = 320 & r["line"] = 5, "condition name, oncode and line:" r["name"] r["oncode"] r["line"]
call check r["vars"]["BALANCE"] = 70, "BALANCE at the fault is 70, got" r["vars"]["BALANCE"]
call check r["calls"][1] == "T line 5", "the call chain names T line 5, got" r["calls"][1]

call progress "doors: the clock, datasets and members"
e = .PlEngine~new
e~clock = "20261228221600000"
e~members["GREET"] = " PUT LIST('INCLUDED');"
e~datasets["IN"] = .array~of("ABC", "DEF")
p2 = ' T: PROC OPTIONS(MAIN);'                                    || "0A"x ||,
     '   DCL IN FILE RECORD INPUT, OUT FILE RECORD OUTPUT;'       || "0A"x ||,
     '   DCL R CHAR(3), MORE BIT(1) INIT(''1''B);'                || "0A"x ||,
     '   ON ENDFILE(IN) MORE = ''0''B;'                           || "0A"x ||,
     '   %INCLUDE GREET;'                                         || "0A"x ||,
     '   READ FILE(IN) INTO(R);'                                  || "0A"x ||,
     '   DO WHILE(MORE);'                                         || "0A"x ||,
     '     R = REVERSE(R);'                                       || "0A"x ||,
     '     WRITE FILE(OUT) FROM(R);'                              || "0A"x ||,
     '     READ FILE(IN) INTO(R);'                                || "0A"x ||,
     '   END;'                                                    || "0A"x ||,
     '   PUT SKIP LIST(DATETIME());'                              || "0A"x ||,
     ' END T;'
r = e~run(p2)
call check r["outcome"] == "RETURN", "records run returns:" r["outcome"] r["what"]
call check r["output"]~pos("INCLUDED") > 0, "the member was included"
call check r["output"]~pos("20261228221600000") > 0, "the clock is what the host set"
call check r["files"]["OUT"]~items = 2, "two records written"
call check r["files"]["OUT"][2] == "FED", "second record is FED, got" r["files"]["OUT"][2]

call progress "doors: every class answers module_version and module_lastChanged"
do c over .array~of(.PlEngine, .PlParser, .PlLexer, .PlType, .PlPic, .PlOutStream, .PlInStream, .PlDialect, .PlDialectEnterpriseZos, .PlDialectF)
  if c == .PlParser | c == .PlLexer then o = c~new(" T: PROC; END;")
  else if c == .PlType then o = c~fixed("DEC", 5, 0)
  else if c == .PlPic then o = c~new("999")
  else if c == .PlOutStream | c == .PlInStream then o = c~new("X")
  else o = c~new
  call check o~module_version == "0.120" & o~module_lastChanged~length = 10, c~id "answers its version"
end

call progress "doors: progress lines go through oorexx_logging when the estate is there"
sink = .ProgressSink~new
pp = .PlProgress~new("pl1-probe", sink)
pp~line("hello")
pp~line("FAIL on purpose, to see the level")
if pp~framework \== "" then do
  call check sink~lines~items = 2 & sink~lines[1]~pos("INFO  pl1-probe: hello") > 0, "an INFO event with the component and the text:" sink~lines[1]
  call check sink~lines[2]~pos("WARN  pl1-probe: FAIL on purpose") > 0, "a line that begins FAIL is a WARN event:" sink~lines[2]
end
else call check pp~why \== "" & pp~lines = 2, "without the estate the lines are plain and the reason is told:" pp~why
if fails = 0 then call progress "PASS doors"
else call progress "FAIL doors:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    call progress "FAIL" label
  end
  return

failed:
  say "test_doors: failed, rc="rc "sigl="sigl "condition("condition("C")")" condition("D")
  exit 4

::requires "PlEngine.cls"

::class ControlledWatcher
::attribute said
::method init
  expose said
  said = .array~new
::method statement
  expose said
  use arg engine, line, kind, frame
  if line = 3 | line = 5 | line = 7 then said~append(engine~inspect("A")~strip)

::class MemberWatcher
::attribute said
::method init
  expose said
  said = .array~new
::method statement
  expose said
  use arg engine, line, kind, frame
  if line = 3 | line = 5 then said~append(engine~inspect("KEY", frame)~strip)

/* a listener: the engine tells it of every statement before it runs */
::class Watcher
::attribute seen
::attribute atLine5
::method init
  expose seen atLine5
  seen = .array~new
  atLine5 = ""
::method statement
  expose seen atLine5
  use arg engine, line, kind, frame
  seen~append(line kind)
  if line = 5 then atLine5 = (atLine5 engine~inspect("BALANCE"))~strip
::requires "PlProgress.cls"

::class ProgressSink
::attribute lines
::method init
  expose lines
  lines = .array~new
::method lineout
  expose lines
  use arg line
  lines~append(line)
  return 0

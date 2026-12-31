/* t19_pli.rex -- PL/I in the view Programs: check, run, faults with their lines, step, New, the editor's kit.
   usage: rexx t19_pli.rex PLUGINS        (needs oorexx_pl1_interpreter_v0.45 in ESTATE_PACKAGES)
   The wages below were worked out by hand: 40 x 12.50, 37.5 x 10, 42 x 15 and their total.
   Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).          */
parse arg plugins .
.local~checks = 0; .local~fails = 0; tab = "09"x; nl = "0a"x
here = filespec("location", .context~package~name); pay = text(here"../examples/PAY.pli")
.OodUi~use("en"); host = .OodPluginHost~new(plugins); host~enable("screens"); host~enable("rpg"); rpg = host~plugin("rpg")
pr = .OodProject~new("Pay"); pr~addDoc("PAY", "PAY.pli", pay)
v = host~viewOpen("rpg", "rpg", pr)
say "check and run"
call check "the engine for pli is the PL/I interpreter", rpg~engine("pli")~id == "rexxmas-pl1", rpg~engine("pli")~id
a = host~viewAct(v, "check", 1, ""); call check "Check: it is right", a~pos("PAY is right") > 0, a
a = host~viewAct(v, "run", 1, ""); d = host~viewData(v, 1); call check "Run: said in statements", a~pos("PAY ran to its end") > 0 & a~pos("statements") > 0, a
call check "  the three wages and the total", d~pos("SMITH       500.00") > 0 & d~pos("JONES       375.00") > 0 & d~pos("BROWN       630.00") > 0 & d~pos("TOTAL      1505.00") > 0, d
a = host~viewAct(v, "test", 1, "keep wages"); a = host~viewAct(v, "test", 1, ""); call check "Test: kept and passed", a~pos("1 of 1") > 0, a
say "faults, with the line the person wrote"
doc = pr~docNamed("PAY")
call fault "   GROSS = H * R;", "   GROSS = H * ;", "line 17", "a statement the parser does not read"
call fault "   TOTAL = 0;", "   TOTAL = 10 / (3 - 3);", "line 8", "a condition no ON-unit takes"
r = rpg~engine("pli")~run(.RpgUnit~new("PAY", "pli", pay~changeStr("   TOTAL = 0;", "   TOTAL = 10 / (3 - 3);")))
call check "  it is ZERODIVIDE", r~status == "REFUSED" & r~code == "ZERODIVIDE", r~status r~code
r = rpg~engine("pli")~run(.RpgUnit~new("PAY", "pli", pay), 5)
call check "  a limit of 5 statements stops it", r~status == "LIMIT" & r~line > 0, r~status r~line
say "step"
a = host~viewAct(v, "run", 1, "")
a = host~viewAct(v, "step", 1, "start"); call check "Step: the first statement that does something", a~pos("PAY line 8") > 0, a
a = host~viewAct(v, "step", 1, "17"); d = host~viewData(v, 1); call check "  to line 17, inside the called procedure", a~pos("PAY line 17") > 0 & d~pos("H ") > 0, a d
a = host~viewAct(v, "step", 1, "-1"); call check "  and back to the CALL", a~pos("PAY line 10") > 0, a
a = host~viewAct(v, "step", 1, "+200"); call check "  forward to the end", a~pos("ended") > 0, a
say "New, Punch, and members that stand alone"
a = host~viewAct(v, "new", 1, "FRESH pli"); f = pr~docNamed("FRESH")
call check "New: a member that is right and runs", f \== .nil & rpg~kit("pli")~slips(f~text)~items = 0 & rpg~engine("pli")~run(.RpgUnit~new("FRESH", "pli", f~text))~output~toString~pos("FRESH RAN") > 0, a
a = host~viewAct(v, "line", 1, "9"); d = host~viewData(v, 1); call check "Line shows a line as it is", d~pos("DO I = 1 TO 3;") > 0, d
call check "  and no sheet of fields", rpg~columns~sheetOf("pli", "     DO I = 1 TO 3;") == .nil & rpg~columns~sheetOf("rpgle", "     D X") \== .nil, "sheet"
a = host~viewAct(v, "punch", 1, ""); call check "Punch says it cannot yet", a~pos("cannot be punched yet") > 0, a
u = .RpgUnit~new("PAY", "pli", pay, .array~of(.array~of("ONE", "rpgle", "x")))
call check "no other member is taken with it", u~members~items = 1 & u~lines~items = 19, u~members~items u~lines~items
say "the editor"
k = rpg~kit("pli")
call check "the example has no slips", k~slips(pay)~items = 0, k~slips(pay)~items
call slip " X = 1; /* A COMMENT" || nl || "    THAT GOES ON */", "", "a comment over two lines"
call slip " C = 'A STRING" || nl || " THAT GOES ON';", "", "a string over two lines"
call slip " X = 1;"~left(72)"00000010", "", "a sequence number in 73 to 80"
call slip " DCL IF FIXED; IF = 1;", "", "a keyword as a name is PL/I"
call slip " C = 'IT''S /* NOT A COMMENT';", "", "a doubled quote and /* in a string"
call slip "X = 1;", "COLUMN_1", "text in column 1"
call slip " X = 1;"~left(72)"+ 2;", "NOT_READ", "text over column 72"
call slip " X = 1; /* NO END", "COMMENT", "a comment without its end"
call slip " C = 'NO END;", "STRING", "a string without its end"
r = k~language~tokens(" DCL X CHAR(3) INIT('A'); /* C */", "")[1]; styles = ""; do x over r; styles = styles x[3]; end
call check "colours", styles~space == "keyword keyword operator number operator keyword operator string operator operator comment", styles
call check "names that are declared or labels are offered, and no words of their types", pliNames(pay)~toString("L", " ") == "GROSS HOURS I NAMES ONE PAY R H RATES TOTAL"~space~makeArray(" ")~sort~toString("L", " "), pliNames(pay)~toString("L", " ")
call check "  of a structure too", pliNames(" DCL 1 EMP, 2 NAME CHAR(5), 2 T(3) FIXED BIN(15);")~toString("L", " ") == "EMP NAME T", pliNames(" DCL 1 EMP, 2 NAME CHAR(5), 2 T(3) FIXED BIN(15);")~toString("L", " ")
say "t19:" .checks "checks," .fails "wrong"
exit (.fails > 0)

fault: procedure expose v host doc pay
  use strict arg was, is, at, name
  doc~setText(pay~changeStr(was, is), .nil)
  a = host~viewAct(v, "check", 1, ""); if a~pos("is right") > 0 then a = host~viewAct(v, "run", 1, "")
  call check name, a~pos(at) > 0, a
  doc~setText(pay, .nil)
  return
slip: procedure expose k
  use strict arg line, code, name
  got = k~slips(line); have = ""; do s over got; have = have s[3]; end
  call check name, have~strip == code, have
  return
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

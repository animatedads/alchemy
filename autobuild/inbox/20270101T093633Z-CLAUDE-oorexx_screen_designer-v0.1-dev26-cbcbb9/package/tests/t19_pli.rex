/* t19_pli.rex -- PL/I in the view Programs: check, run, faults with their lines, step, New, the editor's kit, the deck, and IBM's compiler.
   usage: rexx t19_pli.rex PLUGINS        (needs oorexx_pl1_interpreter_v0.87 in ESTATE_PACKAGES)
   The wages below were worked out by hand: 40 x 12.50, 37.5 x 10, 42 x 15 and their total.
   The printouts tests/os3/pli_*.prt were made by AlchemyOS3xx dev3 on 31 December 2026 from examples/PAY.pli, ORDERS.pli and faults put into
   PAY; user and password are taken out.  With AOS_HOME, AOS_VOLUMES and AOS_WORK set, MVS itself is asked again.
   Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6; the deck and MVS: Opus 5.6).          */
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
a = host~viewAct(v, "punch", 1, ""); j = .nil; do d over pr~docs; if d~file == "PAY.jcl" then j = d; end
call check "Punch: a deck for MVS, a document of the project", j \== .nil & a~pos("AlchemyOS3xx") > 0, a
call check "  compile, link and go, and the source on cards", j~text~pos("EXEC PL1LFCLG,") > 0 & j~text~pos(pay) > 0, j~text~left(200)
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
say "the deck"
orders = text(here"../examples/ORDERS.pli")
u = .RpgUnit~new("ORDERS", "pli", orders); c = os3Deck(u); wide = 0
do l over c; if l~length > 80 | (l~left(2) == "//" & l~length > 71) then wide += 1; end
call check "no card too wide, and the three cards of SYSIN at its end", wide = 0 & c[c~items - 3] == " 'BOLTS' 120 0.25" & c[c~items - 1] == " 'HINGE'  12 4.50" & c[c~items] == "/*", c~toString~right(120)
r = rpg~engine("pli")~run(u); call check "the interpreter reads the same cards: 30.00, 30.00, 54.00, total 114.00", wages(r) == "BOLTS 120 0.25 30.00|NUTS 300 0.10 30.00|HINGE 12 4.50 54.00|TOTAL 114.00", wages(r)
call check "Check compiles only", os3Deck(u, .false)~toString~pos("PL1LFCLG") = 0 & os3Deck(u, .false)~toString~pos("PL1LFC,") > 0, "deck"
t = os3Deck(.RpgUnit~new("X", "pli", " put list('small'); /* small */"nl" c = 'it''s"nl"small' || x;"), .false)~toString
call check "small letters are punched as capitals, but not in strings and comments", t~pos(" PUT LIST('small'); /* small */") > 0 & t~pos(" C = 'it''s"nl"small' || X;") > 0, t
call no "a line that begins with a comment in column 1", "/* TEXT */", "line 1"
call no "a line past column 72", " X = 1;"nl" Y = 2;"~left(75)"3;", "line 2"
call no "a card of data that is JCL", " /*<//SYSIN */", "SYSIN"
call check "a sequence number in 73 to 80 is taken", os3Deck(.RpgUnit~new("X", "pli", " X = 1;"~left(72)"00000010"))~items > 5, "deck"

say "what IBM's compiler printed"
e = .Os3Engine~new; call check "MVS takes pli too, but is not the default", e~takes("pli") & rpg~engine("pli")~id == "rexxmas-pl1", rpg~engine("pli")~id
host~setSetting("rpg", "engine", "os3xx"); call check "  the setting chooses it", rpg~engine("pli")~id == "os3xx", rpg~engine("pli")~id; host~setSetting("rpg", "engine", "")
zero = pay~changeStr("   TOTAL = 0;", "   TOTAL = 10 / (3 - 3);"); fault = pay~changeStr("GROSS = H * R;", "GROSS = H * ;"); lost = pay~changeStr("CALL ONE(", "CALL TWO(")
call reads "pay", pay, "RAN", "", 0
call check "  the wages, and nothing else", wages(r) == "SMITH 500.00|JONES 375.00|BROWN 630.00|TOTAL 1505.00", wages(r)
call check "  the interpreter prints the same, to the column", same(r, rpg~engine("pli")~run(.RpgUnit~new("PAY", "pli", pay))), "not the same"
call reads "orders", orders, "RAN", "", 0
call check "  the interpreter prints the same, to the column", same(r, rpg~engine("pli")~run(u)), "not the same"
call reads "fault", fault, "REFUSED", "IEM0031I", 17
call check "  the severe message is chosen, the warnings are kept beside it", r~hint~pos("PAY 17: IEM0031I") > 0 & r~hint~pos("IEM0227I") > 0, r~hint
call reads "zero", zero, "REFUSED", "IHE330I", 8
call reads "lost", lost, "REFUSED", "UNRESOLVED", 0
call check "  the name that was not found", r~message~pos("TWO") > 0, r~message
call reads "jcl", pay, "REFUSED", "JCL_ERROR", 0
-- the line is claimed only when the listing is this very source
call reads "fault", " OTHER: PROC;"nl||fault, "REFUSED", "IEM0031I", 0
call check "  another source than the listing's: the statement is named, no line", r~message~pos("statement 16:") = 1, r~message

if e~unavailable \== "" then say "MVS itself: not run," e~unavailable
else do
  say "MVS itself"
  host~setSetting("rpg", "engine", "os3xx")
  a = host~viewAct(v, "check", 1, ""); call check "Check: IBM's compiler takes it", a~pos("PAY is right") > 0, a
  doc~setText(fault, .nil); a = host~viewAct(v, "run", 1, ""); call check "a fault: line 17", a~pos("PAY line 17") > 0, a; doc~setText(pay, .nil)
  host~setSetting("rpg", "engine", "")
  r = e~run(.RpgUnit~new("PAY", "pli", pay~lower)); call check "a source in small letters runs", wages(r) == "smith 500.00|jones 375.00|brown 630.00|total 1505.00", wages(r)
  mixed = .RpgUnit~new("MIXED", "pli", text(here"pli/MIXED.pli")); r = e~run(mixed); q = rpg~engine("pli")~run(mixed)
  call check "MIXED: strings, pictures, bits, floating point, sorting, recursion, ON: 11 lines, the same words as the interpreter's", r~output~items = 11 & wages(r) == wages(q), wages(r)
  apart = ""; do i = 1 to 11; if lines(r)[i]~strip("T") \== lines(q)[i]~strip("T") then apart = apart i; end
  call check "  to the column (interpreter v0.87; v0.62 had MOD in line 4 wider)", apart == "", apart
  long = " LONG: PROCEDURE OPTIONS(MAIN);"nl" DCL A FIXED DEC(5);"nl; do i = 3 to 120; if i // 7 = 0 then long = long || nl; else if i // 7 = 1 then long = long" /* LINE" i "*/"nl; else long = long" A = "i";"nl; end
  r = e~run(.RpgUnit~new("LONG", "pli", long" A = 1 / (A - A);"nl" END LONG;")); call check "a listing over several pages: line 121", r~code == "IHE330I" & r~line = 121, r~code r~line
end
say "t19:" .checks "checks," .fails "wrong"
exit (.fails > 0)

reads:
  use arg name, source, status, code, line
  r = e~read(text(here"os3/pli_"name".prt"), .RpgUnit~new("PAY", "pli", source), .true)
  call check name":" status code line, r~status == status & r~code == code & r~line = line & r~member == "PAY", r~status r~code r~member r~line r~message
  return
no: procedure
  use arg what, source, why
  call check "refused:" what, refusal(source)~pos(why) > 0, refusal(source)
  return
refusal: procedure
  use arg source
  signal on syntax name refused
  c = os3Deck(.RpgUnit~new("X", "pli", source)); return "taken"
refused:
  return condition("O")~additional[1]
lines: procedure                           -- what was printed, without empty lines before and behind
  use arg r
  a = r~output~copy
  do while a~items > 0; if a[1]~strip \== "" then leave; a~delete(1); end
  do while a~items > 0; if a~lastItem~strip \== "" then leave; a~delete(a~items); end
  return a
wages: procedure
  use arg r
  t = ""; do l over lines(r); t = t"|"l~space; end
  return t~substr(2)
same: procedure
  use arg r, q
  a = lines(r); c = lines(q); if a~items \= c~items then return .false
  do i = 1 to a~items; if a[i]~strip("T") \== c[i]~strip("T") then return .false; end
  return .true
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
::requires "Decks.cls"
::requires "Os3Engine.cls"

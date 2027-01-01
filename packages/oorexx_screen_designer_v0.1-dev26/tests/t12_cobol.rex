/* t12_cobol.rex -- COBOL: the editor's kits, COBOL/400 on the emulator, the decks, and what MVS printed read back.
   usage: rexx t12_cobol.rex PLUGINS
   The printouts in tests/os3 were made by AlchemyOS3xx on 29 December 2026 from examples/WAGES.cob and WTAX.cob.  With AOS_HOME, AOS_VOLUMES
   and AOS_WORK set, MVS itself is asked again; without them that part says "not run".
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).          */
parse arg plugins .
.local~checks = 0; .local~fails = 0; tab = "09"x; nl = "0a"x
here = filespec("location", .context~package~name); wages = text(here"../examples/WAGES.cob"); wtax = text(here"../examples/WTAX.cob")
.OodUi~use("en"); host = .OodPluginHost~new(plugins); host~enable("screens"); host~enable("rpg"); rpg = host~plugin("rpg")
say "the editor"
old = rpg~kit("cob"); new = rpg~kit("cbl")
call check "the examples have no slips", old~slips(wages)~items = 0 & old~slips(wtax)~items = 0 & new~slips(text(here"../examples/WAGES4.cbl"))~items = 0 & new~slips(text(here"../examples/WTAX4.cbl"))~items = 0
call slip old, "           IF A = B DISPLAY 'X' END-IF.", "LATER", "END-IF is of a later COBOL"
call slip new, "           IF A = B DISPLAY 'X' END-IF.", "", "  COBOL/400 has it"
call slip new, "       MOVE A TO B.", "AREA_B", "a statement in area A"
call slip new, "           01  A PIC X.", "AREA_A", "a level 01 in area B"
call slip new, "     MOVE A TO B.", "INDICATOR", "text that begins in column 6"
call slip new, "           DISPLAY 'ABC.", "LITERAL", "a literal without its end"
call slip new, " "~copies(60)"MOVE ABCDEFGHIJK", "NOT_READ", "a word over column 72"
call slip old, "      * IT'S A COMMENT", "", "a comment may have an apostrophe"
r = old~language~tokens("000010 01  X  PIC 9 VALUE 'A'.", "")[1]; styles = ""; do x over r; styles = styles x[3]; end
call check "colours: number, level, word, digit, word, literal", styles~space == "gutter number keyword number keyword string operator", styles
call check "words: 303 of the compiler's own, and FILLER", rpg~columns~words("cob", "WORD")~items = 304, rpg~columns~words("cob", "WORD")~items
p = .directory~new
call check "names of data, files and paragraphs are offered", cobolNames(wages)~toString("L", " ")~pos("CARD-FILE") > 0 & cobolNames(wages)~hasItem("NEXT-CARD") & cobolNames(wages)~hasItem("L-GROSS")

say "COBOL/400, as AlchemyOS4 compiles it"
pr = .OodProject~new("Wages"); do n over .array~of("WAGES4.cbl", "WTAX4.cbl", "WAGES.cob", "WTAX.cob"); pr~addDoc(n~makeArray(".")[1], n, text(here"../examples/"n)); end
v = host~viewOpen("rpg", "rpg", pr)
a = host~viewAct(v, "check", 1, ""); call check "Check: it is right", a~pos("WAGES4 is right") > 0, a
a = host~viewAct(v, "run", 1, ""); d = host~viewData(v, 1); call check "Run: with the program it calls, 64.00 and 1,046.00", a~pos("ran to its end") > 0 & d~pos("420.00      64.00") > 0 & d~pos("1,046.00") > 0, a
a = host~viewAct(v, "step", 1, "start"); a = host~viewAct(v, "step", 1, "30"); call check "Step to line 30, before the tax is asked for", a~pos("WAGES4 line 30") > 0 & host~viewData(v, 1)~pos("420.00") > 0, a
a = host~viewAct(v, "step", 1, "+1"); call check "  one more: in the called program", a~pos("WTAX4 line") > 0, a
a = host~viewAct(v, "step", 1, "-1"); call check "  and back", a~pos("WAGES4 line 30") > 0, a
a = host~viewAct(v, "run", 1, ""); a = host~viewAct(v, "test", 1, "keep wages"); a = host~viewAct(v, "test", 1, ""); call check "Test: kept and passed", a~pos("1 of 1") > 0, a
doc = pr~docNamed("WTAX4"); was = doc~text; doc~setText(was~changeStr("MOVE ZERO TO TAX.", "MOVE ZERO TO TAXX."), .nil)
a = host~viewAct(v, "check", 1, ""); call check "a fault in the called program: its member, its line", a~pos("WTAX4 line 11") > 0 & a~right(5) == tab"HERE", a
doc~setText(was, .nil)
a = host~viewAct(v, "new", 1, "FRESH cbl"); a = host~viewAct(v, "check", pr~docs~items - 1, ""); f = pr~docNamed("FRESH")
call check "New: a program that is right as it is made", f \== .nil & new~slips(f~text)~items = 0 & rpg~engine("cbl")~check(.RpgUnit~new("FRESH", "cbl", f~text))~status == "OK", a

say "decks"
u = .RpgUnit~new("WAGES", "cob", wages, .array~of(.array~of("WTAX", "cob", wtax), .array~of("WAGES4", "cbl", was)))
c = os3Deck(u); wide = 0; do l over c; if l~length > 80 | (l~left(2) == "//" & l~length > 71) then wide += 1; end
call check "JCL: two compilations, no card too wide, the cards of the run at its end", c~toString~countStr("PGM=IKFCBL00") = 2 & wide = 0 & c~lastItem~abbrev("BROWN") & c~toString~pos(nl"//CARDS DD *") > 0, c~items wide
call no "a source line that the reader of MVS would take for JCL", .RpgUnit~new("X", "cob", "//JUST TEXT"), "line 1"
call no "a card longer than 80", .RpgUnit~new("X", "cob", "X"~copies(81)), "longer than a card"
a = host~viewAct(v, "punch", 3, ""); call check "Punch: a document of the project", a~pos("WAGES.jcl") > 0 & docOf(pr, "WAGES.jcl") \== .nil, a
a = host~viewAct(v, "punch", 1, ""); x = docOf(pr, "WAGES4.jobs"); call check "  for AlchemyOS4 a job stream, the called program first", x \== .nil & x~text~pos("CRTCBLPGM PGM(WTAX4)") < x~text~pos("CRTCBLPGM PGM(WAGES4)") & x~text~pos("CALL PGM(WAGES4)") > 0, a
call check "  without a library the card names none", x~text~makeArray("0a"x)[1] == "//BCHJOB JOB(WAGES4)", x~text~makeArray("0a"x)[1]
host~setSetting("rpg", "os4.library", "shop"); ignore = host~viewAct(v, "punch", 1, ""); call check "  with the setting it is CURLIB, in the same document", x~text~makeArray("0a"x)[1] == "//BCHJOB JOB(WAGES4) CURLIB(SHOP)", x~text~makeArray("0a"x)[1]
host~setSetting("rpg", "os4.library", "MY SHOP"); a = host~viewAct(v, "punch", 1, ""); call check "  what is no name of a library is refused in words", a~string~pos("MY SHOP") > 0 & x~text~makeArray("0a"x)[1]~pos("CURLIB(SHOP)") > 0, a~string
host~setSetting("rpg", "os4.library", "")

say "what MVS printed"
e = .Os3Engine~new
call reads "good", "RAN", "", "", 0
call check "  the four lines of the program and nothing else", r~output~items = 4 & r~output[1]~space == "SMITH 420.00 64.00" & r~output[4]~space == "TOTAL 1,046.00", r~output~toString
call check "  the compiler's warnings, with their lines", r~hint~pos("WAGES 39: IKF5011I-W") > 0, r~hint
call reads "bad_sub", "REFUSED", "IKF3001I-E", "WTAX", 11
call reads "later", "REFUSED", "IKF3001I-E", "WAGES", 42
call reads "nolink", "REFUSED", "UNRESOLVED", "WAGES", 0
call check "  the name that was not found", r~message~pos("WTAXX") > 0, r~message
call reads "jcl", "REFUSED", "JCL_ERROR", "WAGES", 0
call check "  MVS's own word for it", r~hint~pos("IEF605I") > 0, r~hint
call reads "nodd", "REFUSED", "ABEND S0C1 U0000", "WAGES", 0

if e~unavailable \== "" then do
  say "MVS itself: not run," e~unavailable
  a = host~viewAct(v, "run", 3, ""); call check "Run without AlchemyOS3xx says why, and what can be done", a~pos("cannot be used here") > 0 & a~pos("Punch") > 0, a
end
else do
  say "MVS itself"
  a = host~viewAct(v, "check", 3, ""); call check "Check: IBM's compiler takes it", a~pos("WAGES is right") > 0, a
  a = host~viewAct(v, "run", 3, ""); d = host~viewData(v, 3); call check "Run: the same wages as on AlchemyOS4", a~pos("ran to its end") > 0 & d~pos("420.00      64.00") > 0 & d~pos("1,046.00") > 0, a
  doc = pr~docNamed("WTAX"); doc~setText(wtax~changeStr("MOVE ZERO TO TAX.", "MOVE ZERO TO TAXX."), .nil)
  a = host~viewAct(v, "run", 3, ""); call check "a fault in the called program is chosen there", a~pos("WTAX line 11") > 0 & a~right(5) == tab"HERE", a
end
say "t12:" .checks "checks," .fails "wrong"
exit .fails > 0

reads:
  use arg name, status, code, member, line
  r = e~read(text(here"os3/"name".prt"), .RpgUnit~new("WAGES", "cob", wages, .array~of(.array~of("WTAX", "cob", wtax))), .true)
  call check name":" status code, r~status == status & r~code == code & r~member == member & r~line = line, r~status r~code r~member r~line r~message
  return
no:
  use arg what, unit, why
  call check "refused:" what, refusal(unit)~pos(why) > 0, refusal(unit)
  return
refusal: procedure
  use arg unit
  signal on syntax name refused
  c = os3Deck(unit); return "taken"
refused:
  return condition("O")~additional[1]
slip:
  use arg kit, line, code, what
  s = kit~slips(line); got = ""; if s~items > 0 then got = s[1][3]
  call check what, got == code, got
  return
docOf: procedure
  use arg pr, file
  do d over pr~docs; if d~file == file then return d; end
  return .nil
text: procedure
  use arg name
  s = .stream~new(name); s~open("read binary"); t = s~charIn(1, s~chars); s~close
  return t
check: procedure
  use arg what, ok, got = ""
  .local~checks += 1
  if ok then do; say "  ok   " what; return; end
  .local~fails += 1; say "  WRONG" what":" got
  return
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "OodProject.cls"
::requires "OodUi.cls"
::requires "RpgEngine.cls"
::requires "CobolLanguage.cls"
::requires "Decks.cls"
::requires "Os3Engine.cls"

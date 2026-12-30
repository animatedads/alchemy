/* test_characters.rex - letters and signs that are not in ASCII: in the database, in programs, in stream files.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-chr-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("ONE", "QSECOFR")
pound = "C2A3"x; euro = "E282AC"x; e1 = "C3A9"x; zoe = "Zo" || "C3AB"x
say "the table"
all = xrange("00"x, "FF"x); call check "every byte goes to UTF-8 and back", as400To037(as400From037(all)) == all; call check "a pound is B1, an e with an accent 51", as400To037(pound || e1) == "B151"x; call check "a euro is the substitute", as400To037(euro) == "3F"x; call check "half a letter too", as400To037("C3"x) == "3F"x
call check "cut by letters, not by bytes", as400Left(e1 || pound || "x", 2) == e1 || pound; call check "n bytes, or too many", as400CharBytes(pound || pound, 3) == "B1B140"x & as400CharBytes(pound || pound, 1) == .nil; call check "a control character is no text", as400CharText("C101"x) == .nil
say "RPG and the database"
do c over .array~of("CRTLIB C", "CHGCURLIB C", "CRTSRCPF QRPGLESRC", "CRTSRCPF QDDSSRC"); call ok c; end
.s~library("C")~find("QDDSSRC", "*FILE")~put("F", .array~of("     A          R FR", "     A            K1             3S 0", "     A            NAME           8A", "     A            NOTE           8A", "     A            WIDE           6A         CCSID(1208)", "     A          K K1"))
.s~library("C")~find("QDDSSRC", "*FILE")~put("L", .array~of("     A          R FR                        PFILE(F)", "     A            K1", "     A            NAME", "     A          K K1", "     A          S NAME                      COMP(EQ '"zoe"')"))
call ok "CRTPF F QDDSSRC"; call ok "CRTLF L QDDSSRC"; call ok "RUNSQL SQL('INSERT INTO F VALUES(1, ''"zoe"'', ''"pound"12'', '' '')')"; call ok "RUNSQL SQL('INSERT INTO F VALUES(2, ''Ann'', ''"euro"9'', '' '')')"
call rpg "ADDS", "DCL-F F KEYED USAGE(*UPDATE:*OUTPUT);", "K1 = 3;", "NAME = X'E99640';", "NOTE = X'B1F540';", "WRITE FR;", "CHAIN 2 F;", "NAME = 'Beth';", "UPDATE FR;", "CHAIN 1 F;", "IF %SUBST(NOTE:1:1) = X'B1' AND %SUBST(NAME:3:1) = X'53';", "  DSPLY 'pound';", "ENDIF;"
call shows "CALL ADDS", "pound"; r = .s~library("C")~find("F", "*FILE")~rows; call check "a program wrote a pound", r[3][3] == pound || "5" & r[3][2] == "Zo", r[3][3]; call check "it changed a name, and the euro beside it is still there", r[2][2] == "Beth" & r[2][3] == euro || "9", r[2][2] r[2][3]
call rpg "LOSE", "DCL-F F KEYED USAGE(*UPDATE);", "CHAIN 2 F;", "NOTE = %SUBST(NOTE:1:2) + 'x';", "UPDATE FR;"; call refuses "CALL LOSE", "CPF5035"; call check "a change that would lose the euro is refused, and nothing is changed", .s~library("C")~find("F", "*FILE")~rows[2][3] == euro || "9"
call check "a logical file selects by it", .s~library("C")~find("L", "*FILE")~entries~items = 1; call shows "DSPPFM F", pound || "12"
call rpg "LONG", "DCL-F F KEYED USAGE(*UPDATE);", "CHAIN 1 F;", "WIDE = X'B1B1B1B1';", "UPDATE FR;"; call refuses "CALL LONG", "CPF5035"; call check "four pounds are eight bytes in UTF-8, and the field takes six", .s~library("C")~find("F", "*FILE")~rows[1][4] == ""
say "from a stream file"
i = .s~streams; i~keep(i~find("/tmp/p.txt", .j), "Paid" pound || "12" || "0A"x)
call rpg "TAKES", "DCL-F F KEYED USAGE(*OUTPUT);", "DCL-PR openIFS INT(10) EXTPROC('open');", "  path POINTER VALUE OPTIONS(*STRING);", "  oflag INT(10) VALUE;", "END-PR;", "DCL-PR readIFS INT(10) EXTPROC('read');", "  fd INT(10) VALUE;", "  buf POINTER VALUE;", "  bytes UNS(10) VALUE;", "END-PR;", "DCL-S fd INT(10);", "DCL-S n INT(10);", "DCL-S buf CHAR(8);", "fd = openIFS('/tmp/p.txt' : 16777217);", "n = readIFS(fd : %ADDR(buf) : 8);", "K1 = 9;", "NOTE = buf;", "WRITE FR;"
call ok "CALL TAKES"; r = .s~library("C")~find("F", "*FILE")~rows; call check "the pound of a UTF-8 file is in the database", r[r~items][3] == "Paid" pound || "12", r[r~items][3]
.s~powerDown; s = .As400System~new(root); call check "and after a power down", s~library("C")~find("F", "*FILE")~rows[1][3] == pound || "12"; s~powerDown
address system "rm -r '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

rpg: procedure; n = arg(1); l = .array~of("**FREE", "CTL-OPT DFTACTGRP(*NO);"); do i = 2 to arg(); l~append(arg(i)); end; l~append("*INLR = *ON;"); .s~library("C")~find("QRPGLESRC", "*FILE")~put(n, l); call ok "CRTBNDRPG" n; return
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" c, m == arg(2), m o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(400)~strip
  return
::requires "As400Session.cls"
::requires "As400Characters.cls"

/* test_printer.rex - printer files with the examples of IBM i 7.2 "DDS for printer files"; the page is named with each.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; here = filespec("location", .context~package~name)
root = SysTempFileName("/tmp/as400-test-??????"); src = root".src"; call SysMkDir src; s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); .local~j = j; .local~s = s; .local~src = src; ignore = j~do("CRTLIB L"); ignore = j~do("CHGCURLIB L"); .local~q = s~library("QGPL")~find("QPRINT", "*OUTQ")
say "edit words (figure 18, page 77)"
do l over .resources~words
  parse var l w "|" d "|" r "|"; n = d~right(1) == "-"; call check "'"w"' of" d, as400EditWord(d~left(10 + (d~length < 10) * (d~strip("T", "-")~length - 10))~strip("T", "-"), n, w) == r, "["as400EditWord(d~strip("T", "-"), n, w)"]"
end
say "edit codes (table 6, page 75)"
do l over .resources~codes
  c = l~word(1); k = 0; t = ""; do x over .array~of("1234567 2 0", "1234567 0 0", "0000125 3 1", "0000125 0 1", "000000 2 0", "000000 0 0"); parse var x d f g; if "WY"~pos(c) > 0 & d == "000000" then d = "0000000"; if c == "Y" & d == "0000000" then d = "000000"; if d == "000000" & c == "W" then d = "0000000"; r = as400Edited(d, f, g = 1, c)~strip; if r == "" then r = "_"; t = t r; end
  call check "edit code" c, t~strip == l~subWord(2)~space, t
end
call check "asterisk fill, a floating sign", as400Edited("0001234", 2, .false, "1 *") == "****12.34" & as400Edited("0001234", 2, .true, "J $") == "    $12.34-"; call check "a field keeps its width", as400Edited("0000000", 2, .false, "B")~length = 11
say "places on the paper"
call file "TITLER", w("", "R", "TITLER", "", , "SKIPB(3)"), w("", "", "FLD1", "40", 47, "SPACEA(2) UNDERLINE"), w("30", "", "FLD2", "40", 47, "SPACEA(2) UNDERLINE"),,
 w("", "R", "AUTHORR", "", , ""), w("", "", "", "", 66, "'by'"), w("", "", "FIELD1", "40", 47, "SPACEB(1)"), w("", "", "", "", 50, "DFT('Task Force I')"), w("31", "", "", "", , "SPACEA(1)"), w("31", "", "", "", 65, "'and'"), w("31", "", "FIELD2", "40", 47, ""),,
 w("", "R", "PUBR", "", , "SKIPB(58)"), w("", "", "", "", 47, "'Published by Department'"), w("", "", "DEPT", "3 0", "+1", ""), w("", "", "", "", 47, "DATE EDTCDE(Y)"), w("", "", "", "", , "SPACEB(1)"), w("N15"), w("O 32 33 34", "", "", "", 47, "TIME"), w("", "", "", "", , "SPACEB(1)")
call open; call put "TITLER", "FLD1", "A title", "FLD2", "Its second line"; call put "TITLER", "FLD1", "A title", "FLD2", "Its second line", "IN30", 1
call check "figure 1, page 2: SKIPB(3) again is a new page", .o~page = 2 & line(3) == "A title"~left(40)~insert("", 0, 46)~strip("T"), .o~page "["line(3)"]"; call check "  and its second line, with 30", line(5)~strip == "Its second line" & .o~line = 7, line(5) .o~line
call put "AUTHORR", "FIELD1", "First", "FIELD2", "Second", "IN31", 1; call check "  by, and a line further two on one line", line(7)~strip == "by" & line(8)~substr(47)~word(1) == "FirTask" & line(9)~substr(47) == "Second            and", line(7) line(8) "["line(9)"]"
call put "PUBR", "DEPT", 42; t = line(60); call check "  the foot, the date", line(58)~strip == "Published by Department 042" & line(59)~strip == date("U"), line(58) line(59); call check "  the time, 0_:__:__ (N15)", t~strip~pos(":") > 0 & t~strip~countStr(":") = 2, t
call put "PUBR", "DEPT", 42, "IN15", 1, "IN32", 1; call check "15 and only 32: no time", line(60) == "" & .o~page = 3, line(60); call put "PUBR", "DEPT", 42, "IN15", 1, "IN32", 1, "IN33", 1, "IN34", 1; call check "15, and 32 33 34: the time, by the OR line", line(60) \== "", line(60); call check "underlined are both titles", .o~spooled~marks~items = 3 & .o~spooled~marks[1] == "1 3 47 40 U", .o~spooled~marks~toString
call file "P1", w("", "R", "R1", "", , ""), w("", "", "", "", "1 60", "'PAGE:'"), w("", "", "", "", "+1", "PAGNBR"); call open; call put "R1"; call put "R1"; call check "PAGNBR (page 108, example 1): the same line on the next page", line(1)~strip == "PAGE: 0001" & .o~page = 1, line(1)
call file "P2", w("", "R", "R1", "", , "SKIPB(1)"), w("01", "", "", "", "60", "'PAGE'"), w("01", "", "", "", "+1", ""), w("02", "", "", "", , "PAGNBR"), w("", "", "X", "1", "1", "SPACEA(1)"); call open
call put "R1", "IN01", 1; call put "R1", "IN01", 1; call check "example 2: it counts pages", line(1)~strip == "PAGE 0002", line(1); call put "R1"; call check "  01 off: not printed", line(1) == "" & .o~page = 3; call put "R1", "IN01", 1, "IN02", 1; call check "  02 on: back to one", line(1)~strip == "PAGE 0001" & .o~page = 4, line(1); call put "R1", "IN01", 1; call check "  and on from there", line(1)~strip == "PAGE 0002", line(1)
call file "OVER", w("", "R", "R1", "", , ""), w("", "", "A", "5", 1, ""), w("", "", "B", "5", 3, ""); call open; call put "R1", "A", "abcde", "B", "12"; call check "without spacing it prints one over the other (page 118)", line(1) == "ab12e", line(1)
call file "WRAP", w("", "R", "P1", "", , "SKIPB(1)"), w("", "", "F1", "130", 1, ""), w("", "", "F2", "130", "+2", ""), w("", "R", "P2", "", , "SKIPB(1)"), w("", "", "F3", "130", 1, ""), w("", "", "F4", "130", "+2", "SPACEB(1)"), w("", "R", "P3", "", , ""), w("", "", "F5", "130", "1 1", ""), w("", "", "F6", "130", "+2", "")
call open; call put "P1", "F1", "one", "F2", "TWO"; a = line(1); call put "P2", "F3", "one", "F4", "TWO"; b = line(1)"/"line(2); call put "P3", "F5", "one", "F6", "TWO"; call check "figure 2, page 11: the trap and its two solutions", a == "TWO" & b == "one/TWO" & line(1)"/"line(2) == "one/TWO", a b line(1)"/"line(2)
call file "SORT", w("", "R", "R1", "", , ""), w("", "", "A", "1", "5 9", ""), w("", "", "B", "1", "2 9", ""), w("", "", "C", "1", "5 2", ""); call open; call put "R1", "A", "a", "B", "b", "C", "c"; call check "with lines: in the order of the paper", .o~page = 1 & line(2)~strip == "b" & line(5) == " c      a", .o~page line(5); call put "R1", "A", "x", "B", "y", "C", "z"; call check "  a line above the last one: a new page", .o~page = 2 & line(2)~strip == "y"
call file "OUTER", w("50", "", "", "", , "SKIPB(1)"), w("51", "", "", "", , "SKIPA(40)"), w("", "R", "R1", "", , "SPACEB(1) SPACEA(1)"), w("", "", "A", "5 2", 1, "EDTCDE(K)"); call open; call put "R1", "A", -12.5; call check "SPACEB, SPACEA", line(2) == " 12.50-" & .o~line = 3, line(2) .o~line; call put "R1", "A", 1, "IN51", 1; call check "SKIPA of the file, with 51", .o~line = 40; call put "R1", "A", 1, "IN50", 1; call check "SKIPB of the file, with 50", .o~page = 2 & .o~line = 3, .o~page .o~line
call file "BOLD", w("", "R", "R1", "", , ""), w("01", "", "", "", , "HIGHLIGHT"), w("", "", "", "", "4 1", "'HIGHLIGHT IF 01'"), w("", "", "FLD1", "3A", "11 1", "TEXT('HIGHLIGHT IF 02N90 OR 01')"), w("02N90", "", "", "", , "HIGHLIGHT"); call open; call put "R1", "FLD1", "x"; a = .o~spooled~marks~items; call put "R1", "FLD1", "x", "IN02", 1; b = .o~spooled~marks~toString(, ","); call put "R1", "FLD1", "x", "IN02", 1, "IN90", 1; c = .o~spooled~marks~items; call put "R1", "FLD1", "x", "IN01", 1; call check "HIGHLIGHT, page 95", a = 0 & b == "2 11 1 3 B" & c = 1 & .o~spooled~marks~items = 3, a b c
call ok "CRTMSGF MSGS"; call ok "ADDMSGD MSG0001 MSGS 'From a message file'"; call file "MSG", w("", "R", "R1", "", , ""), w("", "", "", "", "2 1", "MSGCON(10 MSG0001 L/MSGS)"); call open; call put "R1"; call check "MSGCON, page 102", line(2) == "From a mes", line(2)
do x over .array~of("MDY *Y 12/27/26", "DMY *Y 27/12/26", "YMD *Y 26/12/27", "JUL *Y 26/361", "DMY *YY 27/12/2026", "JUL *YY 2026/361"); parse var x f y r; call ok "CHGSYSVAL QDATFMT" f; j~date = "261227"; call file "D", w("", "R", "R1", "", , ""), w("", "", "", "", "1 1", "DATE("y") EDTCDE(Y)"), w("", "", "", "", "2 1", "DATE("y")"); call open; call put "R1"; call check "DATE" f y, line(1) == r & line(2) == r~changeStr("/", ""), line(1) line(2); end; call ok "CHGSYSVAL QDATFMT MDY"
say "references"
call write "REFS.pf", w("", "R", "REFR", "", , ""), w("", "", "AMT", "7P 2", , "EDTCDE(J)"), w("", "", "NAME", "10A", , ""); o = s~attach(j, src"/REFS.pf", "L")
call file "RF", w("", "", "", "", , "REF(REFS)"), w("", "R", "R1", "", , ""), ref("AMT", "", "1 1", ""), ref("X", "", "2 1", "REFFLD(AMT) DLTEDT"), ref("Y", "+2", "3 1", "REFFLD(AMT)"), ref("Z", "", "4 1", "REFFLD(AMT) EDTCDE(Z)"), ref("NAME", "", "5 1", ""); call open; call put "R1", "AMT", -5.25, "X", -5.25, "Y", 5.25, "Z", 5.25, "NAME", "n"; call check "R: the editing comes too; DLTEDT; another length; its own (76)", line(1)"/"line(2)"/"line(3)"/"line(4) == "     5.25-/0000525/000000525/    525", line(1)"/"line(2)"/"line(3)"/"line(4)
say "what is refused, by line and position"
call wrong "a line and SPACEB together", "1", w("", "R", "R1", "", , "SPACEB(1)"), w("", "", "A", "1", "1 1", ""); call wrong "a skip of the file without an indicator", "1", w("", "", "", "", , "SKIPB(1)"), w("", "R", "R1", "", , ""); call wrong "one field with a line, one without", "3", w("", "R", "R1", "", , ""), w("", "", "A", "1", "1 1", ""), w("", "", "B", "1", 5, "")
call wrong "no place", "2", w("", "R", "R1", "", , ""), w("", "", "A", "1", , ""); call wrong "EDTCDE and EDTWRD", "2", w("", "R", "R1", "", , ""), w("", "", "A", "3 0", 1, "EDTCDE(1) EDTWRD('   ')"); call wrong "EDTCDE for characters", "2", w("", "R", "R1", "", , ""), w("", "", "A", "3A", 1, "EDTCDE(1)"); call wrong "a bad indicator", "2", w("", "R", "R1", "", , ""), w("AB", "", "A", "3A", 1, "")
call wrong "SPACEA(256)", "1", w("", "R", "R1", "", , "SPACEA(256)"), w("", "", "A", "1", 1, ""); call wrong "input", "2", w("", "R", "R1", "", , ""), w("", "", "A", "1", 1, "")~overlay("I", 38); do x over .array~of("BARCODE(UPCA)", "OVERLAY(X 0 0)", "GDF(X 0 0 5 5 0)", "LINE(1 1 1 *HRZ 1)", "ENDPAGE"); call wrong x, "BARCODE", w("", "R", "R1", "", , x), w("", "", "A", "1", 1, ""), x~word(1)~left(3); end
call wrong "an edit word of another length", "places", w("", "R", "R1", "", , ""), w("", "", "A", "5 0", 1, "EDTWRD('   0 .  ')"); call wrong "a user's edit code", "EDTCDE(5)", w("", "R", "R1", "", , ""), w("", "", "A", "5 0", 1, "EDTCDE(5)")
say "a program prints"
o = s~attach(j, here"../examples/PRINTER", "PRINTER"); call check "the example", o~toString~pos("NOT") = 0, o~toString; call ok "CHGCURLIB PRINTER"
do i = 1 to 60; call ok "RUNSQL SQL('INSERT INTO STOCK VALUES(''P" || i~right(4, 0)"'', ''Thing" i"'', " || i % 3 || ", " || i || ".50)')"; end
o = j~do("CALL STOCKP"); f = last(); t = f~lines; call check "STOCKP: two pages by the overflow indicator", o~ok & f~pages = 2 & o~text~pos("STOCKR") > 0, o~text f~pages; call check "  its heading on both", t[2]~word(6) == "1" | t[2]~word(t[2]~words) == "1"; n = 0; do l over t; if l~pos("Stock list") > 0 then n += 1; end; call check "  twice", n = 2, n
call check "  a line, edited", t[5] == " P0001   Thing 1                      0       1.50            .00   order more" & t[4 + 30] == " P0030   Thing 30                    10      30.50         305.00", "["t[5]"]["t[34]"]"; call check "  60 lines, then the next page", t[60]~word(1) == "P0056" & t[61] == "0C"x, t[60]; sum = 0; do i = 1 to 60; sum += i % 3 * (i + .5); end; call check "  the total", t[t~items]~strip~word(2) == "$" || commas(sum~format(, 2)), t[t~items] sum
call ok "CHGPRTF STOCKR PAGESIZE('20 60') OVRFLW(18) COPIES(3) HOLD(*YES) SPOOLNAME(STOCKS)"; call ok "CALL STOCKP"; f = last(); m = 0; do l over f~lines; m = max(m, l~length); end; call check "CHGPRTF: smaller pages, held, three copies, its name; 61 and more is cut", f~pages = 5 & f~status == "HLD" & f~copies = 3 & f~name == "STOCKS" & m <= 61, f~pages f~status f~name m
call refuses "CHGPRTF STOCKR OVRFLW(21)", "CPF7302", "an overflow line that is not on the page"; call refuses "CHGPRTF STOCK COPIES(2)", "CPF7304", "no printer file"; call ok "CRTOUTQ OTHER"; call ok "CHGPRTF STOCKR OUTQ(OTHER) HOLD(*NO)"; call ok "CALL STOCKP"; call check "OUTQ", s~library("PRINTER")~find("OTHER", "*OUTQ")~files~items = 1
call ok "CRTSRCPF PSRC"; ignore = s~attachSource(j, here"../examples/PRINTER/STOCKR.prtf", .As400Qualified~new("PRINTER/PSRC")); call ok "CRTPRTF WIDE PSRC STOCKR PAGESIZE('66 80') SPOOLNAME(WIDE)"; call ok "OVRPRTF STOCKR WIDE"; call ok "CALL STOCKP"; call check "CRTPRTF, OVRPRTF", last()~name == "WIDE" & last()~pages = 2; p = as400PaperPicture(last()); call check "as a picture: its pages, bold and underlined", p~countStr("<rect class=""sheet""") = 2 & p~countStr("font-weight=""bold""") = 3 & p~countStr("class=""under""") = 8 & p~pos("Stock list") > 0, p~countStr("class=""under"""); call ok "DLTOVR STOCKR"; call check "DSPFD", j~do("DSPFD WIDE")~text~pos("66 lines of 80") > 0; call check "DSPPGMREF knows it", j~do("DSPPGMREF STOCKP")~text~pos("STOCKR") > 0, j~do("DSPPGMREF STOCKP")~text
s~powerDown; s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); .local~j = j; .local~q = s~library("QGPL")~find("QPRINT", "*OUTQ"); .local~s = s; call check "after a restart: the paper and its marks", last()~name == "WIDE" & last()~paper == "66 80 6 10" & last()~marks~items = 11 & last()~pages = 2, last()~paper last()~marks~items; call ok "CHGCURLIB PRINTER"; call ok "CALL STOCKP"; call check "  and the printer file", s~library("PRINTER")~find("OTHER", "*OUTQ")~files~items = 2
call ok "CRTSAVF QGPL/SV"; call ok "SAVLIB PRINTER QGPL/SV"; call ok "CRTDUPOBJ STOCKR PRINTER *FILE TOLIB(QGPL) NEWOBJ(COPYR)"; call check "CRTDUPOBJ", s~library("QGPL")~find("COPYR", "*FILE")~pageLength = 20
say "a program that stays active, RPG III, batch"
call write "ACT.prtf", w("", "R", "R1", "", , "SPACEA(1)"), w("", "", "N", "3 0", 2, "EDTCDE(Z)"); call write "ACT4.rpgle", "     FACT       O    E             PRINTER", "     C                   EVAL      N = N + 1", "     C                   WRITE     R1", "     C                   IF        N = 3", "     C                   EVAL      *INLR = *ON", "     C                   ENDIF", "     C                   RETURN"
call write "ACT3.rpg", "     FACT     O   E                    PRINTER", "     C           N         ADD  7         N", "     C                     WRITER1", "     C                     SETON                     LR"; do x over .array~of("ACT.prtf", "ACT4.rpgle", "ACT3.rpg"); o = s~attach(j, src"/" || x, "L"); call check x, o~toString~pos("NOT") = 0, o~toString; end; call ok "CHGCURLIB L"
call ok "CALL ACT4"; f = last(); call check "LR off: the file stays open", f~status == "OPN" & f~lines[1]~strip == "1", f~status; call ok "CALL ACT4"; call ok "CALL ACT4"; call check "the same file until LR", last() == f & f~status == "RDY" & f~lines~items = 3 & f~lines[3]~strip == "3", f~lines~items f~status; call ok "CALL ACT4"; call check "then another one", last() \== f; call ok "RCLRSC"; call check "RCLRSC closes it", last()~status == "RDY"
call ok "CALL ACT3"; call check "RPG III", last()~lines[1]~strip == "7", last()~lines[1]; b = s~newJob("NIGHT", "QSECOFR", "BATCH"); ignore = b~do("CHGCURLIB L"); o = b~do("CALL ACT3"); call check "a job without a display", o~ok & last()~job~pos("NIGHT") > 0, o~text
call write "BADOF.rpgle", "     FACT       O    E             PRINTER OFLIND(*INOF)", "     C                   WRITE     R1", "     C                   EVAL      *INLR = *ON"; ignore = s~attach(j, src"/BADOF.rpgle", "L"); call refuses "CALL BADOF", "ALC0065", "*INOF is for files that the program describes"
say "files of free-form RPG IV"
p = .As400Program~new("FREE", "", "ibm-rpgle", .array~of("     H DEBUG", "       DCL-F ORDERS USAGE(*INPUT:*UPDATE)", "             KEYED;", "       dcl-f stock;  // only read", "       DCL-F ACT PRINTER OFLIND(*IN77) USAGE(*OUTPUT);", "       DCL-F LOG USAGE(*OUTPUT);", "       DCL-F SCR WORKSTN;"))
d = as400FilesOf(p); call check "DCL-F: what each is opened for", d["ORDERS"] d["STOCK"] d["ACT"] d["LOG"] d["SCR"] == "U I C O C", d["ORDERS"] d["STOCK"] d["ACT"] d["LOG"] d["SCR"]
call write "FREEP.rpgle", "       DCL-F ORDERS KEYED;", "       DCL-F ACT PRINTER OFLIND(*IN77) USAGE(*OUTPUT);", "       READ ORDERS;", "       DOW NOT %EOF(ORDERS);", "         N = N + QTY;", "         WRITE R1;", "         READ ORDERS;", "       ENDDO;", "       *INLR = *ON;"
call write "ORDERS.pf", w("", "R", "ORDERF", "", , ""), w("", "", "QTY", "3S 0", , ""), "     A          K QTY"; do x over .array~of("ORDERS.pf", "FREEP.rpgle"); o = s~attach(j, src"/" || x, "L"); call check x, o~toString~pos("NOT") = 0, o~toString; end
call ok "CHGCURLIB L"; do i = 1 to 3; call ok "RUNSQL SQL('INSERT INTO ORDERS VALUES(" || i || ")')"; end; call ok "CALL FREEP"; f = last(); call check "a free-form program reads and prints", f~lines~items = 3 & f~lines[3]~strip == "6", f~lines~toString
call write "HAIKU.rpgle", "     FORDERS    IF   E           K DISK", "     C                   READ      ORDERS                90", "     C     *IN90         DOWEQ     *OFF", "     C                   READ      ORDERS                90", "     C                   ENDDO", "     C                   EVAL      *INLR = *ON"
o = s~attach(j, src"/HAIKU.rpgle", "L"); call check "an indicator in the result field is refused, and no program is made that never ends", o~toString~pos("NOT") > 0 & o~toString~pos("result field") > 0, o~toString
s~powerDown; address system "rm -rf '"root"' '"src"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
last: return .q~files[.q~files~items]
commas: procedure; parse arg w "." d; do while w~length > 3; d = "," || w~right(3)"."d; w = w~left(w~length - 3); if d~countStr(".") > 1 then d = d~changeStr(".,", ","); end; return w || word("." "", 1 + (d~pos(".") > 0)) || d
w: procedure                               /* indicators, R, name, "length type decimals", "line position", keywords -> a DDS line */
  use arg i = "", k = "", n = "", l = "", at = "", t = ""; y = " "
  if i~left(1) == "O" then do; y = "O"; i = i~substr(2)~strip; end; x = ""; if i == "02N90" then i = "02 N90"; do e over i~makeArray(" "); if e~length > 0 then x = x || e~right(3); end
  parse var l a d; ty = ""; if a~right(1)~datatype("M") then do; ty = a~right(1); a = a~left(a~length - 1); end; p = at~string; if p~words = 2 then p = p~word(1)~right(3) || p~word(2)~right(3); else if p == "" then p = copies(" ", 6); else p = p~right(6)
  return ("     A" || y || x~left(9) || k~left(1)" " || n~left(10)" " || a~right(5) || ty~left(1) || d~strip~right(2)" " || p || t)~strip("T")
ref: procedure; use arg n, l, at, t; r = w("", "", n, "", at, t)~overlay("R", 29); if l \== "" then r = r~overlay(l~right(5), 30); return r
write: procedure; t = .stream~new(.src"/"arg(1)); t~open("write replace"); do i = 2 to arg(); t~lineOut(arg(i)); end; t~close; return
file: procedure; l = .array~new; do i = 2 to arg(); l~append(arg(i)); end; .local~f = .As400PrinterFile~fromDds(arg(1), l, "", .j); return
open: .local~o = .As400PrintOut~new(.j, .f, .nil, .q); return
put: procedure; d = .directory~new; do i = 2 to arg() by 2; d[arg(i)] = arg(i + 1); end; ignore = .o~write(arg(1), d); return
line: procedure; a = .o~spooled~lines; n = 0; do i = a~items to 1 by -1; if a[i]~left(1) == "0C"x then do; n = i - 1; leave; end; end; t = a[n + arg(1)]; if t == .nil then return ""; return t~strip("L", "0C"x)
wrong: procedure
  l = .array~new; do i = 3 to arg(); if arg(i)~left(6) == "     A" then l~append(arg(i)); end; signal on syntax name no; r = .As400DdsReferee~new("W", l); t = ""; do x over r~problems; t = t x~string; end; if r~ok then do; ignore = .As400PrinterFile~fromDds("X", l, "", .j); t = "(taken)"; end; call said arg(1), arg(2), t; return
no: call said arg(1), arg(2), as400Caught(condition("O"))~text; return
said: procedure; good = .false; do x over arg(2)~makeArray("|"); if x~datatype("W") then x = "line" x; else if x~word(1)~datatype("W") then x = "line" x~word(1); if x == "BARCODE" then x = arg(1)~makeArray("(")[1]; if arg(3)~pos(x) > 0 then good = .true; end; call check "refused:" arg(1), good, arg(3); return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), id o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400System.cls"
::resource words
  ,   ,  0.  &CR*|0000000005-|          .05 CR*|
  ,   , $0 .  CR**|0000000005|         $0.05  **|
  ,   ,  $0.  CR**|0034567890-|   $345,678.90CR**|
$  ,   ,  0.  |0000000000|$          .00|
$&  ,   , 0 .  &-&GROSS|1234567890-|$ 12,345,678.90 - GROSS|
  ,   , * .  &-|0000135792|*****1,357.92  |
          |0000000000|          |
          |0000135678|    135678|
          |0000135678-|    135678|
         0|0000135678-|    135678|
0         |0000135678| 000135678|
$          &-&NET|0000135678|$    135678   NET|
$          &-&NET|0000135678-|$    135678 - NET|
$0         -&NET|0000135678|$ 000135678  NET|
       $0  &CR*|0000135678-|    $135678 CR*|
       $0  &CR*|1234567809-|$1234567809 CR*|
         *&CR|0000000000-|********** CR|
       *  &CR|0000000000-|********00 CR|
*         |0000135678-|*000135678|
  ,   ,   .  &CR*&NET|0000135678-|     1,356.78 CR* NET|
  ,   ,   .  &CR*&NET|0000135678|     1,356.78   * NET|
  ,   ,  $0.  |0000000005|          $.05|
  ,   ,  $0.  CR|0001356789-|    $13,567.89CR|
  ,   ,  *.  *CR**|0000135678|*****1,356.78*  **|
  ,   ,   DOLLARS  CENTS|0000135678|     1,356DOLLARS78CENTS|
0  -  -    |095140036| 95-14-0036|
  -  -  &LATER|093076| 9-30-76 LATER|
  &  &  &LATER|093076| 9 30 76 LATER|
  /  /  |100176|10/01/76|
0 &HRS&  &MINS&  &SECS|110645|11 HRS 06 MINS 45 SECS|
::END
::resource codes
1 12,345.67 1,234,567 .125 125 .00 0
2 12,345.67 1,234,567 .125 125 _ _
3 12345.67 1234567 .125 125 .00 0
4 12345.67 1234567 .125 125 _ _
A 12,345.67 1,234,567 .125CR 125CR .00 0
B 12,345.67 1,234,567 .125CR 125CR _ _
C 12345.67 1234567 .125CR 125CR .00 0
D 12345.67 1234567 .125CR 125CR _ _
J 12,345.67 1,234,567 .125- 125- .00 0
K 12,345.67 1,234,567 .125- 125- _ _
L 12345.67 1234567 .125- 125- .00 0
M 12345.67 1234567 .125- 125- _ _
N 12,345.67 1,234,567 -.125 -125 .00 0
O 12,345.67 1,234,567 -.125 -125 _ _
P 12345.67 1234567 -.125 -125 .00 0
Q 12345.67 1234567 -.125 -125 _ _
W 1234/567 1234/567 0/125 0/125 0/000 0/000
Y 123/45/67 123/45/67 0/01/25 0/01/25 0/00/00 0/00/00
Z 1234567 1234567 125 125 _ _
::END

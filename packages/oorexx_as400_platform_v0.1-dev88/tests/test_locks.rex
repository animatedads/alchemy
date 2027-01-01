/* test_locks.rex - two jobs, one object, one record.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); tmp = SysTempFileName("/tmp/as400-test-??????"); call SysMkDir tmp; s = .As400System~new(tmp"/one"); a = s~newJob("ONE", "QSECOFR"); b = s~newJob("TWO", "QSECOFR"); .local~j = a; ignore = s~attach(a, here"../examples/SHOP")
do c over .array~of("CHGCURLIB SHOP", "CALL STOCKRUN", "CRTDTAARA NEXT *DEC (5 0) VALUE(1)", "CRTSAVF QGPL/S", "CRTLIB OTHER", "CRTPF OTHER/T RCDLEN(10)"); call ok c; end
/* the file is read by its key, warehouse and item: BOLT (record 2) is the first, WASHER (record 4) the second.
   Each program reads a record for update by its place, shows a screen, changes it, shows another, ends */
do n over .array~of("EDIT1 1 UF", "EDIT2 2 UF", "LOOK 1 IF", "LATE 1 UF"); parse var n name place way; t = .array~of("     FSTOCK     "way"   E           K DISK", "     FCUSTMNT   CF   E             WORKSTN"); if name == "LATE" then t~append(rpg("EXFMT", "CUSTREC")); if place = 1 then t~append(rpg("READ", "STOCK", 90)); else t~appendAll(.array~of("      /FREE", "        CHAIN ('EDI':'WASHER') STOCK;", "      /END-FREE")); t~append(rpg("EXFMT", "CUSTREC"))
  if way == "UF" then do; t~append(rpg("EVAL", "ONHAND = ONHAND + 1")); t~append(rpg("UPDATE", "STOCKR")); end; t~append(rpg("EXFMT", "CUSTREC")); t~append(rpg("EVAL", "*INLR = *ON")); f = .stream~new(tmp"/"name".rpgle"); do l over t; f~lineOut(l); end; f~close; say "  " s~attach(a, tmp"/"name".rpgle", "SHOP")~toString; end
say "the table of IBM's documentation"
st = "*EXCL *EXCLRD *SHRUPD *SHRNUP *SHRRD"; may = .array~of("", "*SHRRD", "*SHRUPD *SHRRD", "*SHRNUP *SHRRD", "*EXCLRD *SHRUPD *SHRNUP *SHRRD")
do i = 1 to 5; do k = 1 to 5; one = word(st, i); two = word(st, k); .local~j = a; ignore = a~do("ALCOBJ (NEXT *DTAARA" one")"); o = b~do("ALCOBJ (SHOP/NEXT *DTAARA" two")"); call check "  " || one two, o~ok = (wordPos(two, may[i]) > 0), o~text; ignore = b~do("DLCOBJ (SHOP/NEXT *DTAARA" two")"); ignore = a~do("DLCOBJ (NEXT *DTAARA" one")"); end; end
say "ALCOBJ"
call ok "ALCOBJ OBJ((NEXT *DTAARA *EXCLRD) (STOCK *FILE *SHRNUP))"; call shows "WRKOBJLCK NEXT *DTAARA", "ONE"; call ok "CHGDTAARA NEXT 2"; .local~j = b; call ok "CHGCURLIB SHOP"; call refuses "CHGDTAARA NEXT 3", "CPF1002", "the usual way to number things"; call shows "DSPDTAARA NEXT", "'2'"
call refuses "RUNSQL SQL('UPDATE STOCK SET ONHAND = 1')", "CPF3202", "no update"; call ok "RUNSQL SQL('SELECT ITEM FROM STOCK')"; call refuses "ALCOBJ OBJ((OTHER/T *FILE *EXCL) (NEXT *DTAARA *EXCL))", "CPF1002", "all or none"; call check "  none", s~locks~of(s~library("OTHER")~find("T", "*FILE"))~items = 0
.local~j = a; call ok "ALCOBJ (NEXT *DTAARA *EXCLRD)"; call ok "DLCOBJ OBJ((NEXT *DTAARA *EXCLRD))"; .local~j = b; call refuses "CHGDTAARA NEXT 3", "CPF1002", "held twice, given back once"; .local~j = a; call ok "DLCOBJ OBJ((NEXT *DTAARA *EXCLRD) (STOCK *FILE *SHRNUP))"; call ok "DLCOBJ (NEXT *DTAARA *EXCL)"; .local~j = b; call ok "CHGDTAARA NEXT 3"
call refuses "ALCOBJ (NEXT *DTAARA *MINE)", "CPD0084", "no state"; call refuses "ALCOBJ (NEXT *DTAARA)", "CPD0084", "no state at all"; c = s~newJob("THREE", "QSECOFR"); ignore = c~do("ALCOBJ (SHOP/NEXT *DTAARA *EXCL)"); call refuses "DSPDTAARA NEXT", "CPF1002", "*EXCL"; c~end; call ok "DSPDTAARA NEXT"
say "a program at its screen"
one = .As400Session~new(s, "DSP01"); two = .As400Session~new(s, "DSP02"); do w over .array~of(one, two); ignore = w~send("USER=QSECOFR"); ignore = w~send("CMDLINE=CHGCURLIB SHOP"); end
ignore = one~send("CMDLINE=CALL EDIT1"); call check "it waits", one~state == "PROGRAM", one~text; .local~j = a; call shows "WRKOBJLCK STOCK *FILE", "*SHRUPD"; call shows "DSPRCDLCK STOCK", "2 "one~job; call shows "WRKOBJLCK EDIT1 *PGM", "*SHRRD"
first = value()
do x over .array~of("DLTF STOCK CPF3202", "CLRPFM STOCK CPF3202", "DLTPGM EDIT1 CPF1002", "DLTF CUSTMNT CPF3202", "RNMOBJ STOCK *FILE STOCK2 CPF3202", "MOVOBJ STOCK *FILE OTHER CPF3202", "CHGPF STOCK *NO CPF3202"); call refuses x~subWord(1, x~words - 1), x~word(x~words), "in use"; end
call refuses "DLTLIB SHOP", "CPF2113", "nor the library"; call ok "SAVLIB SHOP QGPL/S"; call shows "DSPSAVF QGPL/S", "EDIT1"; call check "a file that is changed is not saved", pos("STOCK      *FILE", a~do("DSPSAVF QGPL/S")~text) = 0
call refuses "RUNSQL SQL('UPDATE STOCK SET PRICE = 1 WHERE ITEM = ''BOLT''')", "CPF5027", "the record that is on the screen"; call refuses "RUNSQL SQL('DELETE FROM STOCK')", "CPF5027", "nor with others together"; call check "  and all of it is as it was", value() == first, value(); call ok "RUNSQL SQL('UPDATE STOCK SET PRICE = 9 WHERE ITEM = ''WIDGET''')"
say "two people"
r = two~send("CMDLINE=CALL EDIT1"); call check "the second is told before he types", two~text~pos("RPG1218") > 0, two~text; ignore = two~send("ENTER"); call check "  and is at his menu", two~text~pos("AlchemyOS4 Main Menu") > 0, two~text; call check "  he holds nothing", s~locks~of(s~library("SHOP")~find("STOCK", "*FILE"))~items = 1; ignore = two~send("CMDLINE=DSPLIBL"); call check "  his screen works", two~text~pos("QSYS") > 0, two~text
ignore = two~send("CMDLINE=CALL LOOK"); call check "who only reads is let in", two~state == "PROGRAM", two~text; ignore = two~send("ENTER"); ignore = two~send("ENTER"); ignore = two~send("CMDLINE=CALL EDIT2"); call check "another record is free", two~state == "PROGRAM", two~text; call shows "DSPRCDLCK STOCK", "4 "two~job
call shows "WRKOBJLCK FILL *PGM", "(no locks)"; ignore = one~send("ENTER"); call check "after UPDATE the record is free, the file is not", s~locks~recordsOf(s~library("SHOP")~find("STOCK", "*FILE"), two~job)~items = 0 & s~locks~of(s~library("SHOP")~find("STOCK", "*FILE"))~items = 2; ignore = one~send("ENTER"); ignore = two~send("ENTER"); ignore = two~send("ENTER")
call check "both changes are there", pos("WASHER|9001", value()) > 0 & pos("BOLT|1201", value()) > 0, value(); call check "nothing is held", s~locks~of(s~library("SHOP")~find("STOCK", "*FILE"))~items = 0; call ok "CLRPFM OTHER/T"
say "what one writes is there for the other, at each screen"
ignore = one~send("CMDLINE=CALL LATE"); call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 5000 WHERE ITEM = ''BOLT''')"; ignore = one~send("ENTER"); call check "a program that waited reads what another job changed meanwhile", one~state == "PROGRAM", one~text; ignore = one~send("ENTER")
call check "  and its own change is seen while it stands at the next screen", one~state == "PROGRAM" & pos("BOLT|5001", value()) > 0, one~state value(); ignore = one~send("ENTER"); call check "  and after its end", pos("BOLT|5001", value()) > 0, value(); call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 1201 WHERE ITEM = ''BOLT''')"
say "code pages"
call ok "CHGJOB CCSID(37)"; call refuses "CHGJOB CCSID(1208)", "ALC0093", "a job is EBCDIC"; call refuses "CHGJOB CCSID(285)", "ALC0093", "only one page here"; call refuses "CHGJOB", "CPD0071", "nothing to change"
f = .stream~new(tmp"/PAGES.pf"); do l over .array~of("     A          R PAGER", "     A            NAME          20A         CCSID(1208)", "     A            KIND           5A         CCSID(37)"); f~lineOut(l); end; f~close; t = s~attach(a, tmp"/PAGES.pf", "SHOP")~toString; call check "a field with UTF-8", t~pos("is created") > 0, t
f = .stream~new(tmp"/PAGEX.pf"); do l over .array~of("     A          R PAGER", "     A            NAME          20A         CCSID(870)"); f~lineOut(l); end; f~close; t = s~attach(a, tmp"/PAGEX.pf", "SHOP")~toString; call check "a page that is not here", t~pos("CCSID(870)") > 0 & t~pos("NOT created") > 0, t
call ok "RUNSQL SQL('INSERT INTO PAGES VALUES(''Kami" || "C584"x || "ski'', ''A'')')"; call shows "DSPPFM PAGES", "Kami" || "C584"x || "ski", "the bytes come back"
say "ends"
ignore = one~send("CMDLINE=CALL EDIT1"); call ok "ENDJOB" one~job; call check "ended by the operator: nothing is held", s~locks~of(s~library("SHOP")~find("STOCK", "*FILE"))~items = 0; ignore = one~send("ENTER"); call check "  the person is told, and goes on", one~text~pos("CPF1240") > 0 & one~state == "COMMAND", one~text; ignore = one~send("CMDLINE=DSPLIBL"); call check "  with his screen", one~text~pos("QSYS") > 0, one~text
call refuses "ENDJOB" one~job, "CPF1317", "a job that runs nothing"; ignore = one~send("CMDLINE=CALL EDIT1"); one~hangUp; call check "a terminal that is gone holds nothing", s~locks~of(s~library("SHOP")~find("STOCK", "*FILE"))~items = 0; call ok "DLTF STOCK"
ignore = s~attach(a, here"../examples/SHOP"); call ok "CALL STOCKRUN"; do l over s~attach(a, here"../examples/CHART", "SHOP"); end; g = .As400Session~new(s, "DSP04"); ignore = g~send("USER=QSECOFR"); ignore = g~send("CMDLINE=CHGCURLIB SHOP"); ignore = g~send("CMDLINE=CALL STOCKCHT"); call check "a program that waits at its picture", g~inPicture & s~locks~of(s~library("SHOP")~find("STOCK", "*FILE"))~items = 1, g~state g~inPicture s~locks~of(s~library("SHOP")~find("STOCK", "*FILE"))~items a~do("WRKOBJLCK STOCK *FILE")~text g~text~strip
call ok "ENDJOB" g~job; ignore = g~send("F3"); call check "  can be ended too: nothing is held, and its person goes on", g~state == "COMMAND" & g~text~pos("CPF1240") > 0 & s~locks~of(s~library("SHOP")~find("STOCK", "*FILE"))~items = 0, g~text
s~powerDown; address system "rm -rf '"tmp"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

value: procedure; t = ""; do r over .j~libraryNamed("SHOP")~find("STOCK", "*FILE")~rows; t = t r~toString("L", "|"); end; return t~strip
rpg: procedure; l = "     C"~left(25) || arg(1)~left(10) || arg(2); if arg(3, "E") then l = l~left(74) || arg(3); return l
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(1500)~strip
  return
::requires "As400Session.cls"

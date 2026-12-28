/* test_everyday.rex - the object types, the commands of a printed sheet, and System Request.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); tmp = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(tmp); a = s~newJob("ONE", "QSECOFR"); .local~j = a; ignore = s~attach(a, here"../examples/SHOP"); call ok "CHGCURLIB SHOP"; call ok "CALL STOCKRUN"
say "object types"
codes = .set~new; do r over .As400Types~rows; codes~put(r[2]); call check r[1], r[2]~length = 4 & r[2]~datatype("X") & r[4] \== "", r[2]; end; call check "102, each with its own code", .As400Types~rows~items = 102 & codes~items = 102, .As400Types~rows~items codes~items
do t over .As400Types~living; call check "a type that lives here is one of the machine:" t, .As400Types~known(t) \== .nil; end; call check "23 live here", .As400Types~living~items = 23, .As400Types~living~items
call shows "DSPOBJD STOCK *FILE", "1901"; call shows "DSPOBJD STOCKRUN *PGM", "0201"; call shows "DSPOBJTYP *HERE", "*JRNRCV   0701"; call shows "DSPOBJTYP *USRIDX", "0E0A  no"; call refuses "WRKOBJ *ALL *USRIDX", "ALC0041", "known, not here"; call refuses "WRKOBJ *ALL *USRSPACE", "CPD0084", "no type"; call refuses "CHKOBJ STOCK *PNLGRP", "ALC0041", "nor to check"
say "the sheet"
s2 = .stream~new(here"sheet.txt"); n = 0; m = 0; do c over s2~arrayIn~toString("L", " ")~makeArray(" "); if c == "" then iterate; have = s~qsys~find(c, "*CMD") \== .nil; said = .As400Types~other(c) \== .nil; n += have; m += said; call check c "is here, or it is said why not", have \= said; end; s2~close; call check "105 commands", n + m = 105, n m; say "  " n "are here," m "are not and say why"
call refuses "PWRDWNSYS", "ALC0040", "known, not here"; call refuses "PWRDWNSYSX", "CPD0030", "nothing"
call shows "WRKSYSSTS", "active"; call shows "WRKSYSVAL", "QCCSID"; call shows "WRKSBS", "QBATCH"; call shows "DSPJOB", "SHOP"; call shows "WRKJOB", "SHOP"; call shows "WRKCFGSTS", "QPACTL01"; call shows "DSPNETA", "127.0.0.1"; call shows "CFGTCP", "127.0.0.1"; call shows "DSPUSRPRF QUSER", "*NONE"; call shows "WRKUSRPRF Q*", "QPGMR"
call ok "SBMJOB CMD(DSPLIBL) JOB(NIGHT)"; call shows "WRKSBMJOB", "NIGHT"; call ok "CRTMSGF TEXTS"; call ok "ADDMSGD USR0001 TEXTS 'Nothing left'"; call shows "WRKMSGD MSGF(TEXTS)", "Nothing left"
call ok "CHGLIBL (QGPL SHOP) QGPL"; call check "the list", a~libraryList[3]~name == "SHOP", a~libraryList~toString; call refuses "CHGLIBL (SHOP SHOP)", "CPF2103", "twice"; call refuses "CHGLIBL (NOWHERE)", "CPF2110", "no library"; call check "  and the list is as it was", a~userList~items = 2; call ok "CHGCURLIB SHOP"
call ok "CRTDUPOBJ STOCKRUN SHOP *PGM QGPL RUN2"; call check "a program", s~library("QGPL")~find("RUN2", "*PGM") \== .nil; call ok "CRTDUPOBJ STOCK SHOP *FILE QGPL"; call shows "DSPPFM QGPL/STOCK", "0 records"; call refuses "CRTDUPOBJ QPRINT QGPL *OUTQ SHOP", "CPF2105", "not a queue"; call refuses "CRTDUPOBJ STOCK SHOP *FILE", "CPF5813", "the same name"
call ok "CRTSRCPF SQLSRC"; f = s~library("SHOP")~find("SQLSRC", "*FILE"); f~put("TWO", .array~of("-- two statements", "UPDATE STOCK SET ONHAND = 1", "  WHERE ITEM = 'A;B';  -- none", "CREATE TABLE T2 (N DECIMAL(3,0));", "INSERT INTO T2 VALUES (5)")); call ok "RUNSQLSTM SQLSRC TWO"; call shows "DSPPFM T2", "5"; f~put("BAD", .array~of("INSERT INTO T2 VALUES (6);", "NONSENSE T2")); o = a~do("RUNSQLSTM SQLSRC BAD"); call check "the number of the bad one", \o~ok & o~text~pos("(statement 2)") > 0, o~text
call ok "CPYSPLF 1 SQLSRC PRINTED"; call check "a spooled file in a member", f~member("PRINTED")~items > 2; call ok "RGZPFM STOCK"; call shows "DSPDBR STOCK", "STOCK"; call ok "CRTLIB SMALL"; call ok "CRTDTAARA SMALL/X"; call ok "CLRLIB SMALL"; call check "empty", s~library("SMALL")~objects~items = 0; call refuses "CLRLIB QSYS", "CPF2110", "not that one"
say "System Request"
f = .stream~new(tmp"/ASKS.rpgle"); do l over .array~of("     FCUSTMNT   CF   E             WORKSTN", rpg("EXFMT", "CUSTREC"), rpg("EVAL", "*INLR = *ON")); f~lineOut(l); end; f~close; say "  " s~attach(a, tmp"/ASKS.rpgle", "SHOP")~toString
w = .As400Session~new(s, "DSP01"); call check "not at the sign on", w~send("SYSREQ") \== ""; ignore = w~send("USER=QSECOFR"); ignore = w~send("CMDLINE=CHGCURLIB SHOP")
ignore = w~send("SYSREQ"); call check "the menu", w~text~pos("System Request") > 0, w~text; ignore = w~send("CMDLINE=2"); call check "nothing to end", w~text~pos("No program") > 0, w~text; ignore = w~send("CMDLINE=80"); call check "honest about 80", w~text~pos("not modelled") > 0, w~text; ignore = w~send("F12"); call check "back", w~state == "COMMAND" & w~text~pos("AlchemyOS4 Main Menu") > 0, w~text
ignore = w~send("CMDLINE=CALL ASKS"); before = w~text; call check "a program waits", w~state == "PROGRAM", before; ignore = w~send("SYSREQ"); ignore = w~send("CMDLINE=3"); call check "its job", w~text~pos("ASKS waits at its screen") > 0, w~text; ignore = w~send("ENTER"); call check "and the program's screen again, as it was", w~state == "PROGRAM" & w~text == before, w~text
ignore = w~send("SYSREQ 2"); call check "ended", w~state == "COMMAND" & w~text~pos("CPF1240") > 0, w~text; ignore = w~send("CMDLINE=DSPLIBL"); call check "and goes on", w~text~pos("SHOP") > 0; ignore = w~send("CMDLINE=CALL ASKS"); ignore = w~send("ENTER"); call check "the program still works", w~state == "COMMAND" & w~text~pos("CPF") = 0, w~text
ignore = w~send("CMDLINE=CALL ASKS"); ignore = w~send("SYSREQ 90"); call check "sign off", w~state == "SIGNON", w~state w~text; ignore = w~send("USER=QUSER"); ignore = w~send("SYSREQ"); ignore = w~send("F3"); call check "F3 there too", w~state == "SIGNON", w~state
s~powerDown; address system "rm -rf '"tmp"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

rpg: procedure; return "     C"~left(25) || arg(1)~left(10) || arg(2)
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(900)~strip
  return
::requires "As400Session.cls"

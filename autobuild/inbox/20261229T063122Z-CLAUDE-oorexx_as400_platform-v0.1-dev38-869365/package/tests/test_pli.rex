/* test_pli.rex - programs of PL/I: CRTPLIPGM, files, keys, commitment, calls to and from CL and RPG.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The engine is oorexx_pl1_interpreter, Claude (Fable 5.2).  No compiler of IBM judged this. */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do c over .array~of("CRTLIB SHOP", "CHGCURLIB SHOP", "CRTSRCPF QPLISRC", "CRTSRCPF QCLSRC", "CRTSRCPF QRPGSRC", "CRTSRCPF QDDSSRC"); call ok c; end
call put "QDDSSRC", "PAX", "     A                                      UNIQUE", "     A          R PAXR", "     A            SEAT           3A", "     A            NAME          20A", "     A            AGE            3S 0", "     A            FARE           7P 2", "     A          K SEAT"
call ok "CRTPF PAX SRCFILE(QDDSSRC)"; do x over .array~of("14C,Craig McAllister,41,120.50", "01D,Alfie Henderson,9,60", "02D,Maya Patel,2,0", "28B,Sofia Roberts,33,99.99"); parse var x a "," b "," c "," d; call ok "RUNSQL SQL('INSERT INTO PAX VALUES(''" || a || "'', ''" || b || "'', " || c || ", " || d || ")')"; end
rec = "  DECLARE 1 P, 2 SEAT CHARACTER(3), 2 NAME CHARACTER(20), 2 AGE PICTURE '999', 2 FARE FIXED DECIMAL(7,2);"
say "a source, a program"
call put "QPLISRC", "PAXREC", rec
call pli "KIDS", " KIDS: PROCEDURE OPTIONS(MAIN);", "  %INCLUDE PAXREC;", "  DECLARE PAX FILE RECORD INPUT;", "  DECLARE MORE BIT(1) INITIAL('1'B);", "  DECLARE SUM FIXED DECIMAL(9,2) INITIAL(0);", "  ON ENDFILE(PAX) MORE = '0'B;", "  READ FILE(PAX) INTO(P);", "  DO WHILE(MORE);", "    SUM = SUM + FARE;", "    IF AGE < 12 THEN PUT SKIP EDIT(SEAT, NAME, AGE)(A(4), A(20), F(3));", "    READ FILE(PAX) INTO(P);", "  END;", "  PUT SKIP EDIT('TOTAL', SUM)(A, F(10,2));", " END KIDS;"
call shows "DSPOBJD KIDS *PGM", "PLI"; call shows "CALL KIDS", "Spooled file KIDS"; t = spooled(); call check "a keyed file comes by its key, packed and zoned fields are numbers", t~pos("01D Alfie Henderson") > 0 & t~pos("01D") < t~pos("02D Maya") & t~pos("280.49") > 0, t
call put "QPLISRC", "BAD", " BAD: PROCEDURE OPTIONS(MAIN);", "  %INCLUDE PAXREC;", "  X = (1 + ;", " END BAD;"; call refuses "CRTPLIPGM BAD", "ALC0095", "a source that is wrong makes no program"; call shows "CRTPLIPGM BAD", "BAD 3"; call check "  the listing has the source", spooled()~pos("X = (1 + ;") > 0; call refuses "CALL BAD", "CPF9801", "  and there is none"
call put "QPLISRC", "LST", " LST: PROCEDURE OPTIONS(MAIN);", "  PUT LIST('HELLO');", " END LST;"; call refuses "CRTPLIPGM LST", "ALC0095", "PL/I of this machine has no PUT LIST"; call ok "CRTPLIPGM LST FLAVOUR(*F)"; call ok "CALL LST"; call check "  that of the mainframe has", spooled()~pos("HELLO") > 0; call shows "DSPOBJD LST *PGM", "*F"
call put "QPLISRC", "NOMEM", " A: PROCEDURE OPTIONS(MAIN);", " %INCLUDE NOWHERE;", " END A;"; call refuses "CRTPLIPGM NOMEM", "ALC0095", "a member that is not there"; call put "QPLISRC", "LOOP", " %INCLUDE LOOP;"; call refuses "CRTPLIPGM LOOP", "ALC0095", "a member that includes itself"
call put "QPLISRC", "CARD", left(" CARD: PROCEDURE OPTIONS(MAIN);", 72)"00010000", left("  PUT EDIT('FROM 1974')(A);", 72)"00020000", left(" END CARD;", 72)"00030000"; call ok "CRTPLIPGM CARD"; call ok "CALL CARD"; call check "a card image with its sequence numbers", spooled()~pos("FROM 1974") > 0
say "keys, REWRITE, DELETE"
call pli "MOVE", " MOVE: PROCEDURE(WHO) OPTIONS(MAIN);", "  DECLARE WHO CHARACTER(3);", "  %INCLUDE PAXREC;", "  DECLARE PAX FILE RECORD KEYED UPDATE;", "  ON KEY(PAX) BEGIN; PUT SKIP EDIT('KEY ', ONKEY(), ONCODE())(A, A, F(4)); GO TO DONE; END;", "  READ FILE(PAX) INTO(P) KEY(WHO);", "  FARE = FARE + 1;", "  REWRITE FILE(PAX) FROM(P);", "  SEAT = '30A';", "  WRITE FILE(PAX) FROM(P) KEYFROM(SEAT);", "  WRITE FILE(PAX) FROM(P) KEYFROM(SEAT);", " DONE:", " END MOVE;"
call ok "CALL MOVE PARM('14C')"; call check "a key that is there already", spooled()~pos("KEY 30A  52") > 0, spooled(); call rows "SELECT SEAT, FARE FROM PAX WHERE NAME = ''Craig McAllister''", "14C 121.50 30A 121.50"; call ok "CALL MOVE PARM('99Z')"; call check "a key that is not", spooled()~pos("KEY 99Z  51") > 0, spooled()
call pli "GONE", " GONE: PROCEDURE OPTIONS(MAIN);", "  %INCLUDE PAXREC;", "  DECLARE PAX FILE RECORD KEYED UPDATE;", "  DECLARE MORE BIT(1) INITIAL('1'B);", "  ON ENDFILE(PAX) MORE = '0'B;", "  READ FILE(PAX) INTO(P);", "  DO WHILE(MORE);", "    IF SEAT = '02D' | SEAT = '30A' THEN DELETE FILE(PAX);", "    ELSE DO; FARE = FARE * 2; REWRITE FILE(PAX) FROM(P); END;", "    READ FILE(PAX) INTO(P);", "  END;", " END GONE;"
call ok "CALL GONE"; call rows "SELECT SEAT, FARE FROM PAX ORDER BY SEAT", "01D 120.00 14C 243.00 28B 199.98"
call pli "FIND", " FIND: PROCEDURE OPTIONS(MAIN);", "  %INCLUDE PAXREC;", "  DECLARE PAX FILE RECORD KEYED INPUT;", "  READ FILE(PAX) INTO(P) KEY('02') OPTIONS(KEYSEARCH(EQLAFT));", "  PUT EDIT(SEAT)(A);", "  READ FILE(PAX) INTO(P);", "  PUT EDIT(SEAT)(A);", " END FIND;"; call ok "CALL FIND"; call check "KEYSEARCH(EQLAFT), and the next one", spooled()~pos("14C28B") > 0, spooled()
say "journal and commitment control"
do c over .array~of("CRTJRNRCV RCV1", "CRTJRN JRN RCV1", "STRJRNPF PAX JRN", "STRCMTCTL LCKLVL(*CHG)"); call ok c; end
call pli "PAY", " PAY: PROCEDURE(HOW) OPTIONS(MAIN);", "  DECLARE HOW CHARACTER(1);", "  %INCLUDE PAXREC;", "  DECLARE PAX FILE RECORD KEYED UPDATE;", "  DECLARE (PLICOMMIT, PLIROLLBACK) ENTRY;", "  READ FILE(PAX) INTO(P) KEY('01D');", "  FARE = 1;", "  REWRITE FILE(PAX) FROM(P);", "  IF HOW = 'C' THEN CALL PLICOMMIT; ELSE CALL PLIROLLBACK;", "  READ FILE(PAX) INTO(P) KEY('01D');", "  PUT EDIT(FARE)(F(8,2));", " END PAY;"
call ok "CALL PAY PARM('R')"; call check "PLIROLLBACK, and the program sees it", spooled()~pos("120.00") > 0, spooled(); call ok "CALL PAY PARM('C')"; call ok "ROLLBACK"; call rows "SELECT FARE FROM PAX WHERE SEAT = ''01D''", "1.00"; call ok "ENDCMTCTL"
say "CL calls PL/I, PL/I calls CL and RPG"
call pli "TAX", " TAX: PROCEDURE(GROSS, RATE, NET, WORD) OPTIONS(MAIN);", "  DECLARE (GROSS, NET) FIXED DECIMAL(9,2), RATE FIXED DECIMAL(5,2), WORD CHARACTER(5);", "  NET = GROSS - GROSS * RATE / 100;", "  WORD = 'DONE';", " END TAX;"
call put "QCLSRC", "ASK", "  PGM", "  DCL &G *DEC (9 2) VALUE(1000)", "  DCL &R *DEC (5 2) VALUE(17.5)", "  DCL &N *DEC (9 2)", "  DCL &W *CHAR 5", "  DCL &T *CHAR 12", "  CALL TAX PARM(&G &R &N &W)", "  CHGVAR &T &N", "  SNDPGMMSG MSG(&T *CAT &W)", "  ENDPGM"; call ok "CRTCLPGM ASK"; call shows "CALL ASK", "825.00DONE"
call put "QCLSRC", "DOUBLE", "  PGM PARM(&N &W)", "  DCL &N *DEC (7 0)", "  DCL &W *CHAR 4", "  CHGVAR &N (&N * 2)", "  CHGVAR &W 'CL'", "  ENDPGM"; call ok "CRTCLPGM DOUBLE"; call put "QRPGSRC", "TRIPLE", "     C           *ENTRY    PLIST", "     C                     PARM           N       70", "     C                     MULT 3         N", "     C                     SETON                     LR"; call ok "CRTRPGPGM TRIPLE"
call pli "BOSS", " BOSS: PROCEDURE OPTIONS(MAIN);", "  DECLARE (DOUBLE, TRIPLE, NOSUCH) ENTRY;", "  DECLARE N FIXED DECIMAL(7) INITIAL(7), W CHARACTER(4) INITIAL('');", "  CALL DOUBLE(N, W);", "  CALL TRIPLE(N);", "  PUT EDIT(N, W)(F(5), X(1), A);", "  CALL NOSUCH(N);", " END BOSS;"; call refuses "CALL BOSS", "ALC0098", "a program that is not there"; call check "7 doubled by CL and tripled by RPG", spooled()~pos("42 CL") > 0, spooled()
call put "QCLSRC", "CATCH", "  PGM", "  CALL BOSS", "  MONMSG ALC0098 EXEC(SNDPGMMSG MSG('CAUGHT'))", "  ENDPGM"; call ok "CRTCLPGM CATCH"; call shows "CALL CATCH", "CAUGHT"; call refuses "CALL TAX PARM(1)", "MCH0802", "too few parameters"; call refuses "CALL TAX PARM('X' 1 1 'W')", "MCH1202", "letters for a number"
call put "QCLSRC", "BOTH", "  PGM", "  RUNSQL SQL('UPDATE PAX SET FARE = 5')", "  CALL KIDS", "  ENDPGM"; call ok "CRTCLPGM BOTH"; call ok "CALL BOTH"; call check "PL/I sees what its caller wrote", spooled()~pos("15.00") > 0, spooled()
say "what ends a program"
call pli "ZERO", " ZERO: PROCEDURE OPTIONS(MAIN);", "  DECLARE (A, B) FIXED DECIMAL(5) INITIAL(0);", "  A = 1 / B;", " END ZERO;"; call refuses "CALL ZERO", "ALC0097", "a division by zero"; call shows "CALL ZERO", "ZERO 3"
call pli "SPIN", " SPIN: PROCEDURE OPTIONS(MAIN);", "  DECLARE I FIXED DECIMAL(5) INITIAL(0);", "  DO WHILE('1'B); I = 1; END;", " END SPIN;"; s~callSteps = 2000; call refuses "CALL SPIN", "ALC0003", "a loop that does not end"; s~callSteps = 5000000
call pli "NOFILE", " NOFILE: PROCEDURE OPTIONS(MAIN);", "  %INCLUDE PAXREC;", "  DECLARE WHAT FILE RECORD INPUT;", "  READ FILE(WHAT) INTO(P);", " END NOFILE;"; call refuses "CALL NOFILE", "ALC0097", "a file that is not there"; call ok "OVRDBF WHAT PAX"; call ok "CALL NOFILE"; call ok "DLTOVR WHAT"
k = s~newJob("K", "QSECOFR"); ignore = k~do("ALCOBJ OBJ((SHOP/PAX *FILE *EXCL)) WAIT(0)"); call refuses "CALL KIDS", "CPF3202", "another job has the file"; ignore = k~do("DLCOBJ OBJ((SHOP/PAX *FILE *EXCL))"); call ok "CALL KIDS"
call ok "CRTUSRPRF BOB"; bob = s~newJob("B", "BOB"); ignore = bob~do("CHGCURLIB SHOP"); call ok "GRTOBJAUT SHOP/PAX *FILE *PUBLIC *EXCLUDE"; call check "who may not read the file", bob~do("CALL KIDS")~text~pos("CPF9802") > 0, bob~do("CALL KIDS")~text
say "kept, saved, restored"
call ok "CRTSAVF KEEP"; call ok "SAVOBJ SHOP/TAX SAVF(SHOP/KEEP) OBJTYPE(*PGM)"; call ok "DLTPGM TAX"; call ok "RSTOBJ TAX SAVLIB(SHOP) SAVF(SHOP/KEEP)"; call shows "CALL ASK", "825.00DONE"
s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call ok "CHGCURLIB SHOP"; call shows "CALL ASK", "825.00DONE"; call ok "CALL KIDS"
s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
put: a = arg(3, "A"); .s~library("SHOP")~find(arg(1), "*FILE")~put(arg(2), a); return
pli: a = arg(2, "A"); .s~library("SHOP")~find("QPLISRC", "*FILE")~put(arg(1), a); call ok "CRTPLIPGM" arg(1); return
spooled: l = .s~library("QGPL")~find("QPRINT", "*OUTQ")~files~lastItem~lines; return l~makeString("L", "0A"x)
rows: o = .j~do("RUNSQL SQL('"arg(1)"')"); w = o~text~makeArray("0A"x); x = ""; do i = 2 to w~items - 1; x = x w[i]; end; call check arg(1), x~space == arg(2), "line" sigl":" x~space; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, "line" sigl":" o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), "line" sigl":" o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400System.cls"
::requires "As400Session.cls"

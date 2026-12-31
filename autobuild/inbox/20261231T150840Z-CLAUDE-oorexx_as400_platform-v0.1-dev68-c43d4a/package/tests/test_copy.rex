/* test_copy.rex - CPYF to the printer and by record numbers, CHKOBJ with a member, CRTBNDCBL, STRDBRDR: what the first rehearsal for a real IBM i missed.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do c over .array~of("CRTLIB SHOP", "CHGCURLIB SHOP", "CRTSRCPF QCBLLESRC", "CRTSRCPF DECKS", "CRTSRCPF EMPTY", "CRTPF FLAT RCDLEN(20)", "RUNSQL SQL('CREATE TABLE SHOP/STOCK (ITEM CHAR(6), QTY DECIMAL(5, 0))')"); call ok c; end
do x over .array~of("PIPE 40", "BOLT 7", "NUT -3", "CLAMP 12"); parse var x a b; call ok "RUNSQL SQL('INSERT INTO SHOP/STOCK VALUES (''" || a || "'', " || b || ")')"; end
say "CPYF TOFILE(*PRINT)"
call ok "CPYF STOCK *PRINT"; t = spooled(); call check "all records with their numbers", t~pos("     1   PIPE") > 0 & t~pos("     4   CLAMP") > 0 & t~pos("4 records copied") > 0 & t~pos("RCDNBR   *...+....") > 0, t
call ok "CPYF FROMFILE(STOCK) TOFILE(*PRINT) OUTFMT(*HEX) FROMRCD(3) NBRRCDS(1)"; t = spooled(); call check "a packed number in hexadecimal, one half above the other", t~pos("     3   NUT") > 0 & t~pos("DEE444") > 0 & t~pos("543000") > 0 & t~pos("PIPE") = 0, t
z = t~makeArray("0A"x); call check "  the bytes are those of the record", z[4]~strip || "/" || z[5]~strip == "DEE444003/54300000D", z[4] z[5]
s~library("SHOP")~find("DECKS", "*FILE")~put("ONE", .array~of("first line", "second line")); call ok "CPYF FROMFILE(DECKS) TOFILE(*PRINT) FROMMBR(ONE)"; t = spooled(); call check "a source member", t~pos("Member ONE") > 0 & t~pos("     2   second line") > 0, t
s~library("SHOP")~find("DECKS", "*FILE")~put("LONG", .array~of(copies("0123456789", 12))); call ok "CPYF DECKS *PRINT FROMMBR(LONG)"; t = spooled()~makeArray("0A"x); call check "a record that is wider than the page goes on in the next line", t[3]~length = 109 & t[4]~strip == copies("0123456789", 2), t[3] t[4]
call refuses "CPYF DECKS *PRINT FROMMBR(TWO)", "CPF9815", "a member that is not there"; call refuses "CPYF STOCK *PRINT FROMMBR(TWO)", "CPF9815", "  of a data file"; call refuses "CPYF EMPTY *PRINT", "CPF9815", "a source file without members"; call refuses "CPYF NOFILE *PRINT", "CPF9801", "no file"; call refuses "CPYF STOCK *PRINT CRTFILE(*YES)", "CPD0084", "CRTFILE for the printer"
call ok "CPYF FLAT *PRINT"; call check "an empty file", spooled()~pos("0 records copied") > 0
say "records by number"
call ok "CPYF STOCK COPY CRTFILE(*YES) FROMRCD(2) TORCD(3)"; call rows "SELECT ITEM FROM SHOP/COPY", "BOLT NUT"; call ok "CPYF STOCK COPY MBROPT(*REPLACE) NBRRCDS(1)"; call rows "SELECT ITEM FROM SHOP/COPY", "PIPE"; call ok "CPYF STOCK COPY MBROPT(*REPLACE) FROMRCD(4) NBRRCDS(9)"; call rows "SELECT ITEM FROM SHOP/COPY", "CLAMP"
do x over .array~of("FROMRCD(5)|CPF2817", "FROMRCD(0)|CPD0084", "FROMRCD(X)|CPD0084", "TORCD(-1)|CPD0084", "FROMRCD(3) TORCD(2)|CPF2817", "TORCD(2) NBRRCDS(1)|CPD0084"); parse var x a "|" b; call refuses "CPYF STOCK COPY MBROPT(*REPLACE)" a, b, a; end; call rows "SELECT ITEM FROM SHOP/COPY", "CLAMP"
say "CHKOBJ with a member"
call ok "CHKOBJ OBJ(SHOP/DECKS) OBJTYPE(*FILE) MBR(ONE)"; call ok "CHKOBJ SHOP/DECKS *FILE MBR(*FIRST)"; call refuses "CHKOBJ SHOP/DECKS *FILE MBR(TWO)", "CPF9815", "no such member"; call refuses "CHKOBJ SHOP/EMPTY *FILE MBR(*FIRST)", "CPF9815", "none at all"; call ok "CHKOBJ SHOP/STOCK *FILE STOCK"; call refuses "CHKOBJ SHOP/STOCK *FILE MBR(ONE)", "CPF9815", "a data file has one"
call refuses "CHKOBJ SHOP *LIB MBR(ONE)", "CPD0084", "a library has none"; call refuses "CHKOBJ SHOP/NOFILE *FILE MBR(ONE)", "CPF9801", "the file is looked for first"
say "CRTBNDCBL"
s~library("SHOP")~find("QCBLLESRC", "*FILE")~put("HELLO", .array~of("       IDENTIFICATION DIVISION.", "       PROGRAM-ID. HELLO.", "       PROCEDURE DIVISION.", "           DISPLAY 'BOUND'.", "           GOBACK."))
ibm = .true; signal on syntax name nochip; o = .j~do("CRTBNDCBL HELLO"); signal off syntax
if o~text~pos("ibm-cobol") > 0 & \o~ok then say "  not run: COBOL is not in this emulator"; else do; call check "CRTBNDCBL takes QCBLLESRC", o~ok, o~text; call shows "CALL HELLO", "BOUND"; end
nochip: signal off syntax
say "STRDBRDR"
f = s~library("SHOP")~find("DECKS", "*FILE"); f~put("DECK", .array~of("//BCHJOB JOB(A) CURLIB(SHOP)", "CRTDTAARA MADE *CHAR 5", "//ENDBCHJOB", "//BCHJOB JOB(B) NOSUCH(1)", "//ENDBCHJOB")); q = s~library("QGPL")~find("QPRINT", "*OUTQ")
call shows "STRDBRDR SHOP/DECKS DECK", "/DECKS is started"; call check "the job of the deck ran", s~library("SHOP")~find("MADE", "*DTAARA") \== .nil; m = said(s~operatorQueue); call check "what the reader says goes to the operator: one job, and one with an error", m~pos("Reader DECKS: One job is submitted") > 0 & m~pos("CPD0043") > 0 & m~pos("SBMDBJOB") = 0, m
call ok "CRTMSGQ SHOP/MINE"; f~put("DECK", .array~of("//BCHJOB JOB(A) CURLIB(SHOP)", "DLTDTAARA MADE", "//ENDBCHJOB")); call shows "STRDBRDR SHOP/DECKS DECK RDR(CARDS) MSGQ(SHOP/MINE)", "/CARDS is started"; call check "a name and a queue of its own", said(s~library("SHOP")~find("MINE", "*MSGQ"))~pos("Reader CARDS:") > 0 & s~library("SHOP")~find("MADE", "*DTAARA") == .nil
f~put("BAD", .array~of("nothing")); call ok "STRDBRDR SHOP/DECKS BAD MSGQ(SHOP/MINE)"; call check "a deck without a job: the reader says so, not the command", s~library("SHOP")~find("MINE", "*MSGQ")~messages~lastItem~string~pos("No job is submitted") > 0
call refuses "STRDBRDR SHOP/DECKS NOMBR", "CPF9815", "no such member"; call refuses "STRDBRDR SHOP/STOCK", "CPF3210", "no source file"; call refuses "STRDBRDR QTEMP/X", "CPF3362", "QTEMP"; call refuses "STRDBRDR SHOP/DECKS DECK MSGQ(SHOP/NOQ)", "CPF9801", "no such queue"
call ok "CRTUSRPRF USRPRF(EVE) PASSWORD(*NONE)"; e = s~newJob("E", "EVE"); f~put("EVIL", .array~of("//BCHJOB JOB(EVIL)", "DLTF SHOP/STOCK", "//ENDBCHJOB")); o = e~do("STRDBRDR SHOP/DECKS EVIL"); call check "the reader has the authority of who starts it", s~library("SHOP")~find("STOCK", "*FILE") \== .nil, o~text
call ok "GRTOBJAUT SHOP/STOCK *FILE *PUBLIC *EXCLUDE"; o = e~do("CPYF SHOP/STOCK *PRINT"); call check "and who may not read a file does not print it", \o~ok & o~message~id == "CPF9802", o~text
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
said: x = ""; do y over arg(1)~messages; x = x || y~string"|"; end; return x
spooled: a = .s~library("QGPL")~find("QPRINT", "*OUTQ")~files; do k = a~items to 1 by -1 while a[k]~name \== "QSYSPRT"; end; return a[k]~lines~toString("L", "0A"x)
rows: o = .j~do("RUNSQL SQL('"arg(1)"')"); w = o~text~makeArray("0A"x); x = ""; do i = 2 to w~items - 1; x = x w[i]; end; call check arg(1), x~space == arg(2), "line" sigl":" x~space; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, "line" sigl":" o~text; return
refuses: o = .j~do(arg(1)); id = "ran"; if \o~ok then id = o~message~id; call check arg(3), id == arg(2), "line" sigl":" o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(900)
  return
::requires "As400System.cls"

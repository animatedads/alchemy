/* test_jobstream.rex - SBMDBJOB: a deck of commands, source and data becomes jobs.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
call ok "CRTLIB SHOP"; call ok "CHGCURLIB SHOP"; call ok "CRTSRCPF DECKS"; .local~f = s~library("SHOP")~find("DECKS", "*FILE"); .local~q = s~library("QGPL")~find("QPRINT", "*OUTQ")
say "source in the deck, and two unnamed files"
call deck "WAGES", .array~of("//BCHJOB JOB(WAGES4) CURLIB(SHOP) ENDSEV(30)", "//DATA FILETYPE(*SRC)", "PGM", "SNDPGMMSG MSG('from /* the */ first')", "ENDPGM", "//", "// DATA  FILETYPE(*SRC)", "PGM", "SNDPGMMSG MSG('from the second')", "ENDPGM", "//", -
  "/* a card with a remark", "   of two lines */", "CRTCLPGM PGM(ONE) SRCFILE(QINLINE)", "CRTCLPGM PGM(TWO) +", "   SRCFILE(QINLINE)", "CALL PGM(ONE)", "CALL TWO", "//ENDBCHJOB")
call ok "SBMDBJOB FILE(SHOP/DECKS) MBR(WAGES)"; l = joblog(); call check "both programs ran", l~pos("from /* the */ first") > 0 & l~pos("from the second") > l~pos("from /* the */ first"), l
call check "the job has the name of the deck and ended normally", lastWord()~pos("WAGES4 ended normally") > 0, lastWord()
call check "the programs are in CURLIB", s~library("SHOP")~find("TWO", "*PGM") \== .nil
call deck "THIRD", .array~of("//BCHJOB JOB(THIRD) CURLIB(SHOP)", "//DATA FILETYPE(*SRC)", "PGM", "ENDPGM", "//", "CRTCLPGM PGM(A1) SRCFILE(QINLINE)", "CRTCLPGM PGM(A2) SRCFILE(QINLINE)", "SNDMSG MSG('too far') TOUSR(QSECOFR)", "//ENDBCHJOB")
call ok "SBMDBJOB SHOP/DECKS THIRD"; l = joblog(); call check "an unnamed file is there once", l~pos("CPF9801") > 0 & s~library("SHOP")~find("A1", "*PGM") \== .nil & s~library("SHOP")~find("A2", "*PGM") == .nil, l
call check "severity 40 ends the job, and the log says what was not done", l~pos("ENDSEV(30). Commands not done: 1") > 0 & l~pos("too far") = 0 & lastWord()~pos("abnormally") > 0, l
say "named files, data, and the delimiter"
call deck "DATA", .array~of("//BCHJOB JOB(LOAD) CURLIB(SHOP)", "//DATA FILE(CARDS)", "SMITH   10", "JONES   20", "//", "//DATA FILE(TEXT) FILETYPE(*SRC) ENDCHAR('ENDTEXT')", "PGM", "//BCHJOB JOB(NOJOB)", "// is data here", "ENDTEXT", -
  "CRTPF PEOPLE RCDLEN(80)", "RUNSQL SQL('INSERT INTO SHOP/PEOPLE SELECT * FROM QTEMP/CARDS')", "CPYF CARDS PEOPLE MBROPT(*ADD) FMTOPT(*NOCHK)", "//ENDBCHJOB")
call deck "DATA2", .array~of("//BCHJOB JOB(LOAD) CURLIB(SHOP) ENDSEV(50)", "//DATA FILE(CARDS)", "SMITH   10", "JONES   20", "//", "//DATA FILE(TEXT) FILETYPE(*SRC) ENDCHAR('ENDTEXT')", "PGM", "//BCHJOB JOB(NOJOB)", "// is data here", "ENDTEXT", -
  "DSPPFM CARDS", "DSPPFM CARDS", "DLTLIB NOWHERE", "CPYSRCF FROMFILE(TEXT) TOFILE(DECKS) FROMMBR(QINLINE) TOMBR(COPIED)", "SNDPGMMSG MSG('went on')", "//ENDBCHJOB")
call ok "SBMDBJOB SHOP/DECKS DATA2"; l = joblog(); call check "a named file is read as often as one likes", l~countStr("JONES   20") = 2, l
call check "ENDSEV(50): the job goes on after an escape message", l~pos("CPF2110") > 0 & l~pos("went on") > l~pos("CPF2110"), l
m = .f~member("COPIED"); call check "with ENDCHAR reader commands are data", m \== .nil & m~toString("L", "|") == "PGM|//BCHJOB JOB(NOJOB)|// is data here", m
call check "the inline files are gone with the job, and nobody else sees them", .j~search("CARDS", "*FILE") == .nil
say "a program reads the cards"
call deck "RPG", .array~of("//BCHJOB JOB(CARDS) CURLIB(SHOP)", "//DATA FILE(SRC) FILETYPE(*SRC)", spec(6, "FQINLINE", 15, "IP", 19, "F", 26, "80", 40, "DISK"), spec(6, "IQINLINE", 15, "NS", 19, "01"), spec(6, "I", 47, "1", 51, "8 NAME"), spec(6, "I", 47, "9", 50, "100QTY"), -
  spec(6, "C", 28, "ADD", 33, "QTY", 43, "TOTAL", 51, "50"), spec(6, "C", 18, "NAME", 28, "DSPLY"), spec(6, "CLR", 18, "TOTAL", 28, "DSPLY"), "//", "//DATA", "SMITH   10", "JONES   20", "//", "//DATA", "BROWN   07", "//", "CRTRPGPGM PGM(READER) SRCFILE(SRC)", "CALL READER", "CALL READER", "//ENDBCHJOB")
call ok "SBMDBJOB SHOP/DECKS RPG"; l = joblog(); call check "RPG III reads QINLINE, and the second CALL gets the second deck", l~pos("SMITH") > 0 & l~pos("JONES") > l~pos("SMITH") & l~pos("BROWN") > l~pos("JONES") & lastWord()~pos("normally") > 0, l
say "several jobs, and faults"
call deck "MANY", .array~of("stray", "//BCHJOB JOB(A) CURLIB(SHOP)", "SNDPGMMSG MSG('job A')", "//BCHJOB JOB(B) NOSUCH(1)", "DLTPGM ONE", "//ENDBCHJOB", "//BCHJOB JOB(C)", "//WRONG", "DLTPGM ONE", "//ENDBCHJOB", "//BCHJOB C2 SYNTAX(20)", "NOSUCHCMD", "//ENDBCHJOB", "//BCHJOB JOB(D) CURLIB(SHOP)", "SNDPGMMSG MSG('job D')", "//ENDINP", "//BCHJOB JOB(E)", "DLTPGM ONE")
n = last(); o = .j~do("SBMDBJOB SHOP/DECKS MANY"); t = o~text; call check "two of five run; three say which line is wrong; after ENDINP nothing is read", o~ok & last() = n + 2 & t~pos("line 4") > 0 & t~pos("Line 8") > 0 & t~pos("line 11") > 0 & t~pos("CPD0030") > 0 & t~pos("1 lines stand outside") > 0, t
call check "what was refused did nothing", s~library("SHOP")~find("ONE", "*PGM") \== .nil
call deck "OPEN", .array~of("//BCHJOB JOB(A)", "//DATA ENDCHAR('END')", "no end", "//BCHJOB JOB(B)", "DLTPGM SHOP/ONE"); call refuses "SBMDBJOB SHOP/DECKS OPEN", "ALC0404", "a deck of which nothing can be submitted"
call deck "BESIDE", .array~of("//BCHJOB JOB(A) CURLIB(SHOP)", "//DATA FILETYPE(*SRC)", "PGM", "//BCHJOB JOB(B) CURLIB(SHOP)", "SNDPGMMSG MSG('job B')")
n = last(); call ok "SBMDBJOB SHOP/DECKS BESIDE"; l = joblog(); call check "without ENDCHAR any // ends the data and is read itself", last() = n + 2 & l~pos("job B") > 0, l
call refuses "SBMDBJOB SHOP/DECKS NOMBR", "CPF9815", "no such member"; call refuses "SBMDBJOB SHOP/NOFILE", "CPF9801", "no such file"; call refuses "BCHJOB JOB(X)", "ALC0401", "BCHJOB at a command line"; call refuses "DATA", "ALC0401", "DATA at a command line"
call deck "TWICE", .array~of("//BCHJOB JOB(A)", "//DATA FILE(X)", "1", "//", "//DATA FILE(X)", "2", "//"); call refuses "SBMDBJOB SHOP/DECKS TWICE", "ALC0404", "two inline files of one name"
say "held, and who may"
call deck "HELD", .array~of("//BCHJOB JOB(LATER) HOLD(*YES) JOBPTY(1) CURLIB(SHOP)", "DLTPGM TWO", "//ENDBCHJOB"); call ok "SBMDBJOB SHOP/DECKS HELD"; call check "HOLD(*YES): it waits", s~library("SHOP")~find("TWO", "*PGM") \== .nil
call ok "RLSJOB LATER"; call check "and runs when it is released", s~library("SHOP")~find("TWO", "*PGM") == .nil
call ok "CRTUSRPRF USRPRF(EVE) PASSWORD(*NONE)"; call ok "GRTOBJAUT OBJ(SHOP/ONE) OBJTYPE(*PGM) USER(*PUBLIC) AUT(*USE)"; e = s~newJob("E", "EVE")
call deck "EVIL", .array~of("//BCHJOB JOB(EVIL) CURLIB(SHOP)", "DLTPGM SHOP/ONE", "//ENDBCHJOB"); o = e~do("SBMDBJOB SHOP/DECKS EVIL"); l = joblog(); call check "the job has the authority of who submits it", s~library("SHOP")~find("ONE", "*PGM") \== .nil & l~pos("CPF9802") > 0, l
call ok "GRTOBJAUT OBJ(SHOP/DECKS) OBJTYPE(*FILE) USER(*PUBLIC) AUT(*EXCLUDE)"; o = e~do("SBMDBJOB SHOP/DECKS EVIL"); call check "a deck that one may not read", \o~ok & o~message~id == "CPF9802", o~text
say "a program that waits in the middle of the deck"
call ok "CRTDTAQ SHOP/DQ MAXLEN(10)"; call deck "WAITS", .array~of("//BCHJOB JOB(WAITS) CURLIB(SHOP)", "//DATA FILE(SRC) FILETYPE(*SRC)", "PGM", "DCL VAR(&L) TYPE(*DEC) LEN(5 0)", "DCL VAR(&D) TYPE(*CHAR) LEN(10)", "DCL VAR(&W) TYPE(*DEC) LEN(5 0) VALUE(-1)", -
  "CALL PGM(QRCVDTAQ) PARM('DQ' 'SHOP' &L &D &W)", "SNDPGMMSG MSG('got' *BCAT &D)", "ENDPGM", "//", "CRTCLPGM PGM(W) SRCFILE(SRC)", "CALL W", "SNDPGMMSG MSG('after it')", "//ENDBCHJOB")
n = last(); call ok "SBMDBJOB SHOP/DECKS WAITS"; call check "it waits at the data queue", last() = n, joblog()
s~library("SHOP")~find("DQ", "*DTAQ")~send("GO"); ignore = s~turn; l = joblog(); call check "and goes on with the next command", last() = n + 1 & l~pos("after it") > 0, l
say .checks "checks," .bad "failed"; exit .bad > 0
spec: r = ""; do k = 1 to arg() by 2; r = r~left(arg(k) - 1) || arg(k + 1); end; return r
deck: .f~put(arg(1), arg(2)); return
last: return .q~files~items
joblog: a = .q~files; do k = a~items to 1 by -1 while a[k]~name \== "QPJOBLOG"; end; return a[k]~lines~toString("L", "0A"x)
lastWord: return .s~queueOf("QSECOFR")~messages~lastItem~string
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
refuses: o = .j~do(arg(1)); id = "ran"; if \o~ok then id = o~message~id; call check arg(3), id == arg(2), o~text; return
check: .local~checks = .checks + 1; if arg(2) then return; .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "  got:" arg(3)~string; return
::requires "As400System.cls"

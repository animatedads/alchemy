/* test_rexx.rex - REXX/400: STRREXPRC, *COMMAND, *EXECSQL, STDIN and STDOUT, a person at a display, and what a procedure cannot reach.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j
do c over .array~of("CRTLIB MYLIB", "CHGCURLIB MYLIB", "CRTSRCPF FILE(MYLIB/QREXSRC)", "CRTUSRPRF ANN", "CRTUSRPRF EVE", "GRTOBJAUT MYLIB *LIB ANN *CHANGE", "GRTOBJAUT MYLIB *LIB EVE *USE", "RUNSQL SQL('CREATE TABLE MYLIB/EMP (NAME CHAR(10), PAY DEC(7,2), DEPT CHAR(3))')", "RUNSQL SQL('INSERT INTO MYLIB/EMP VALUES(''ANN'', 100.50, ''A''), (''BOB'', 200, ''7''), (''CY'', 50, ''A'')')"); o = j~do(c); call check c, o~ok, o~text; end
.local~f = j~locate("QREXSRC", "*FILE", "MYLIB", "*USE")
say "the sample of Tom's order, letter for letter"
call member "MYREXX", "/* Sample REXX/400 procedure */", "parse arg libName", "if libName = '' then do", "    say 'Enter library name:'", "    parse pull libName", "end", "", "say 'Displaying objects in library:' libName", '"DSPLIB LIB("libName")"', "exit"
call runs "STRREXPRC SRCMBR(MYREXX) SRCFILE(MYLIB/QREXSRC) PARM('MYLIB') CMDENV(*COMMAND)", "Displaying objects in library: MYLIB", "it runs"; call check "  and the command shows its objects behind the line of SAY", o~text~pos("QREXSRC") > o~text~pos("Displaying"), o~text
say "the command environment *COMMAND"
call rexx "'CHKOBJ OBJ(MYLIB) OBJTYPE(*LIB)'; say '<'rc'>'", "<0>", "RC is 0 when it went well"
call rexx "'CHKOBJ OBJ(NOLIB) OBJTYPE(*LIB)'; say '<'rc'>'", "<CPF9801>", "  the identifier of the message when not"
call rexx "signal on error; 'CHKOBJ NOLIB *LIB'; say 'no'; error: say 'error' rc condition('D') 'line' sigl", "error CPF9801 CHKOBJ NOLIB *LIB line 1", "SIGNAL ON ERROR"
call rexx "trace off; signal on error; signal on failure; 'NOSUCH'; failure: say 'failure' rc", "failure CPF0001", "a command that is none: FAILURE, CPF0001"
call rexx "call on error; 'CHKOBJ NOLIB *LIB'; say 'goes on'; exit; error: say 'seen' rc; return", "goes on", "CALL ON ERROR"
call rexx "'RTVSYSVAL SYSVAL(QDATE) RTNVAR(&D)'; say '<'length(d)'>'", "<6>", "a CL variable of the command is a variable of the procedure"
call rexx "'RTVJOBA USER(&WHO) NBR(&N)'; say '<'who length(n)'>'", "<QSECOFR 6>", "  two of them"
call rexx "lib = 'MYLIB'; what = '*LIB'; 'CHKOBJ OBJ(&LIB) OBJTYPE(&WHAT)'; say '<'rc'>'", "<0>", "  and going in"
call rexx "t = ""It's (1) & that""; 'CRTDTAARA DTAARA(NOTE) LEN(30) VALUE(&T)'; 'RTVDTAARA DTAARA(NOTE) RTNVAR(&B)'; say '<'strip(b)'>'; 'DLTDTAARA NOTE'", "<It's (1) & that>", "  a text with quotes, brackets and &"
call rexx "result = 'kept'; 'CHKOBJ MYLIB *LIB'; say '<'result'>'", "<kept>", "a command leaves RESULT alone"
call rexx "if 1 then 'CHKOBJ MYLIB *LIB'; else 'NOSUCH'; say '<'rc'>'", "<0>", "behind THEN and ELSE"
call rexx "x = 'CHKOBJ', /* goes on */", "<0>", "over two lines", "    'MYLIB *LIB'; x; say '<'rc'>'"
call rexx "address nowhere 'X'; say '<'rc'>'", "<-3>", "an environment that is not there"
say "the language"
call rexx "parse source s; say s", "OS/400 COMMAND ONE QREXSRC MYLIB", "PARSE SOURCE"
call rexx "say sourceline() sourceline(1)", "1 say sourceline() sourceline(1)", "SOURCELINE gives what was written"
call rexx "interpret 'a = 5; ''CHKOBJ NOLIB *LIB'''; say '<'a rc'>'", "<5 CPF9801>", "INTERPRET, with a command in it"
call rexx "s.0 = 2; s.1 = 'x'; s.2 = 'y'; do i = 1 to s.0; say '<'s.i'>'; end", "<y>", "stems"
call rexx "parse value 'a=b;c' with n '=' v ';' r; say '<'n v r'>'", "<a b c>", "PARSE VALUE"
call rexx "say twice(4) sub(3); exit; twice: return arg(1) * 2; sub: procedure; parse arg n; return n + 1", "8 4", "routines of its own"
call rexx "directory = 3; say '<'directory(1)'>'; exit; directory: return 'mine'", "<mine>", "  with a name that ooRexx has too"
call member "HALF", "parse arg n", "parse source s", "return n / 2 word(s, 2)"; call rexx "say '<'half(10)'>'", "<5 SUBROUTINE>", "another member as a function"; call rexx "call half 8; say '<'result'>'", "<4 SUBROUTINE>", "  and by CALL"
call rexx "push 'one'; queue 'two'; say '<'queued()'>'; parse pull a", "<2>", "the queue"; call rexx "parse pull a; say '<'a queued()'>'", "<two 0>", "  is the job's: the next procedure finds the rest"
call rexx "trace r; a = 1 + 1; 'CHKOBJ MYLIB *LIB'", "*-* 'CHKOBJ MYLIB *LIB'", "TRACE shows the lines as they were written"; call check "  and nothing of the reader's own", o~text~pos("A4_") = 0, o~text
say "how it ends"
call fails "exit 8", "CPF7CFF", "EXIT 8"; call check "  with the code", o~message~text~pos("return code 8.") > 0, o~text
call rexx "say 'fine'; exit 0", "fine", "EXIT 0"; call fails "say 'x'; a = 1 / 0", "CPF7CFD", "an error that nobody takes"; call check "  with its line", o~message~text~pos("line 1:") > 0 & o~text~pos("Error 42.3") > 0, o~text
call fails "a = 'no end", "CPF7CFD", "an error of writing"; call check "  with its line", o~message~text~pos("ine 1") > 0, o~text
o = j~do("STRREXPRC NONE"); call check "no such member: CPF7CF2", o~message~id == "CPF7CF2", o~text; o = j~do("STRREXPRC MYREXX CMDENV(*CPICOMM)"); call check "*CPICOMM says that it is not there", o~message~id == "ALC0100", o~text
s~callSteps = 1000; call fails "do forever; end", "ALC0003", "a loop without an end"; call fails "a: signal a", "ALC0003", "  by SIGNAL"; call fails "signal on syntax; syntax: signal on syntax; x = 1 / 0", "ALC0003", "  by a trap"; s~callSteps = 5000000
say "the command environment *EXECSQL"
call member "REPORT", "address '*EXECSQL'", "select_stmt = 'SELECT NAME, PAY FROM MYLIB/EMP',", "  'WHERE DEPT = ? ORDER BY NAME'", "EXECSQL,", "  'PREPARE S1 FROM :SELECT_STMT'", "EXECSQL,", "  'DECLARE C1 CURSOR FOR S1'", "dept = 'A'", "EXECSQL 'OPEN C1 USING :DEPT'", "do until (sqlcode <> 0)", "  EXECSQL 'FETCH C1 INTO :RPT.NAME, :RPT.PAY'", "  if sqlcode < 0 then signal error", "  if sqlcode = 100 then leave", "  say '<'strip(rpt.name) rpt.pay'>'", "end", "EXECSQL 'CLOSE C1'", "say '<'sqlcode sqlstate'>'", "exit 0", "error: say 'sql' sqlcode sqlerrmc; exit 1"
call runs "STRREXPRC REPORT", "<ANN 100.50>", "PREPARE, DECLARE, OPEN USING, FETCH INTO, in IBM's way of writing"; call check "  the second row, and the end", o~text~pos("<CY 50.00>") > 0 & o~text~pos("<0 00000>") > 0, o~text
call sql "u = 'UPDATE MYLIB/EMP SET PAY = PAY + ? WHERE NAME = ?'; 'PREPARE S2 FROM :U'; a = 5.25; n = 'BOB'; 'EXECUTE S2 USING :A, :N'; say '<'sqlcode sqlerrd.3 rc'>'", "<0 1 0>", "EXECUTE USING"; o = j~do("RUNSQL SQL('SELECT PAY FROM MYLIB/EMP WHERE NAME = ''BOB''')"); call check "  the file has it", o~text~pos("205.25") > 0, o~text
call sql "d = 7; q = 'SELECT NAME FROM MYLIB/EMP WHERE DEPT = ?'; 'PREPARE S FROM :Q'; 'DECLARE C CURSOR FOR S'; 'OPEN C USING :D'; 'FETCH C INTO :N'; say '<'strip(n)'>'", "<BOB>", "a number for a column of characters"
call sql "'DELETE FROM MYLIB/EMP WHERE NAME = ''NOBODY'''; say '<'sqlcode sqlstate rc'>'", "<100 02000 10>", "nothing found: 100, and RC 10"
call sql "'DELETE FROM MYLIB/NOTHERE'; say '<'sqlcode sqlstate rc'>'", "<-204 42704 -10>", "an error: RC -10"
call sql "signal on error; 'SELECT * FROM MYLIB/EMP'; say 'no'; error: say '<'sqlcode rc'>'", "<-84 -10>", "a SELECT without a cursor; SQLCODE is set in the trap"
call sql "n = 'X'; 'DELETE FROM MYLIB/EMP WHERE NAME = :N'; say '<'sqlcode'>'", "<-312>", "a host variable in a statement that is not prepared"
call sql "'FETCH C9 INTO :N'; say '<'sqlcode'>'", "<-504>", "a cursor that was not declared"; call sql "'CONNECT TO X'; say '<'sqlcode'>'", "<-84>", "CONNECT is not for REXX"
call sql "'DECLARE C CURSOR FOR SELECT NAME, PAY FROM MYLIB/EMP'; 'OPEN C'; 'FETCH C INTO :N'; say '<'sqlcode'>'; 'PREPARE S FROM SELECT NAME, PAY FROM MYLIB/EMP'; 'DESCRIBE S INTO :DA'; say '<'da.sqld da.1.sqlname da.1.sqltype da.1.sqllen da.2.sqllen.sqlscale'>' sqlerrmc", "<2 NAME 452 10 2>", "a cursor for a SELECT, and DESCRIBE"
call sql "address '*COMMAND' 'CHKOBJ MYLIB *LIB'; say '<'rc'>'; 'COMMIT'; say '<'sqlcode address()'>'", "<0 *EXECSQL>", "one command for the other environment"
o = j~do("STRREXPRC REPORT CMDENV(*EXECSQL)"); call check "CMDENV(*EXECSQL)", o~ok, o~text
say "STDIN, STDOUT and the printer"
call ok "CRTPF FILE(MYLIB/LINES) RCDLEN(40)"; call ok "OVRDBF FILE(STDOUT) TOFILE(MYLIB/LINES)"; call rexx "say 'first'; say 'second'", "", "SAY into a file"; call check "  not at the display", o~text~pos("first") = 0, o~text; call ok "DLTOVR STDOUT"; o = j~do("RUNSQL SQL('SELECT * FROM MYLIB/LINES')"); call check "  two records", o~text~pos("first") > 0 & o~text~pos("2 records") > 0, o~text
call ok "OVRDBF FILE(STDIN) TOFILE(MYLIB/LINES)"; call rexx "pull a; parse linein b; say '<'strip(a) strip(b)'>'", "<FIRST second>", "PULL and PARSE LINEIN out of a file"; call ok "DLTOVR STDIN"
call ok "SBMJOB CMD(STRREXPRC SRCMBR(MYREXX) PARM('MYLIB')) JOB(NIGHT)"; o = j~do("WRKSPLF"); call check "in a batch job SAY is printed", o~text~pos("MYREXX") > 0, o~text
call rexx "parse pull p; say '<'p'>'", "<>", "with nobody at a display the input is at its end"
say "what a procedure cannot reach"
do x over .array~of("x = .stream~new('/etc/passwd'); say x~linein", "say linein('/etc/passwd')", "say charin('/etc/passwd')", "call lineout '/tmp/a4', 'x'", "say stream('/etc/passwd', 'c', 'query exists')", "say directory()", "call directory '/'", "call 'DIRECTORY' '/'", "say 'DIRECTORY'()", "say value('HOME', , 'ENVIRONMENT')", "call value 'HOME', 'x', 'ENVIRONMENT'", "interpret 'say .stream'", "interpret 'x = y' || d2c(126) || 'z'", "interpret 'interpret ''say directory()'''", "say SysFileTree('/', 'a.')", "call SysFileDelete '/tmp/a4'", "say rxfuncadd('a', 'b', 'c')", "say rxqueue('create')", "call setlocal", "say userid()", "'::requires' 'x'; ::requires 'x'", "reply 1", "raise syntax 1", "use arg x", "say a[1]", "call (x)")
  call member "ONE", x; o = j~do("STRREXPRC ONE"); call check "refused:" x, \o~ok & o~message~id == "CPF7CFD", o~text; end
do x over .array~of("address system 'id'", "address path 'id'", "address sh 'id'", "address value 'system'; 'id'", "interpret 'address sh ''id'''"); call rexx "trace o;" x"; say '<'rc'>'", "<-3>", "no way to the host:" x; call check "  nothing came back", o~text~pos("uid=") = 0, o~text; end
call check "no file was written", \SysFileExists("/tmp/a4"), ""; call check "the directory is as it was", directory() \== "/", directory()
call member "SECRET", "say 'not for everybody'"; call ok "RVKOBJAUT MYLIB/QREXSRC *FILE *PUBLIC"; e = s~newJob("E", "EVE"); o = e~do("STRREXPRC SECRET MYLIB/QREXSRC"); call check "the source file is an object with authorities", o~message~id == "CPF9802", o~text; call ok "GRTOBJAUT MYLIB/QREXSRC *FILE *PUBLIC *USE"
call ok "RVKOBJAUT MYLIB/EMP *FILE *PUBLIC"; call member "GRAB", "'DLTLIB MYLIB'; say '<'rc'>'", "address '*EXECSQL' 'DELETE FROM MYLIB/EMP'; say '<'sqlcode'>'"; o = e~do("STRREXPRC GRAB MYLIB/QREXSRC"); call check "a command has the rights of the user, no more", o~text~pos("<CPF") > 0 & o~text~pos("<-551>") > 0, o~text
say "a person at a display"
call member "ASKS", "say 'Your name?'", "parse pull n", "say 'Hello' n", "'CHKOBJ MYLIB *LIB'; say 'rc' rc", "pull b", "say 'and' b", "exit 0"
w = .As400Session~new(s); .local~w = w; ignore = w~send("USER=ANN"); ignore = w~send("CMDLINE=CHGCURLIB MYLIB")
call turn "CMDLINE=STRREXPRC ASKS", "Your name?", "the procedure asks"; call check "  and waits", w~text~pos("waits for a line") > 0, w~text
call turn "CMD1=Tom Dyer", "Hello Tom Dyer", "the answer arrives, as it was typed"; call check "  a command in between", w~text~pos("rc 0") > 0, w~text; call turn "CMD1=more", "and MORE", "PULL makes it large"; call check "  and it has ended", w~text~pos("has ended") > 0, w~text; call turn "CMD1=", "Main", "Enter goes back"
call turn "CMDLINE=STRREXPRC ASKS", "Your name?", "once more"; call turn "F3", "CPF1240", "F3 ends it"; ignore = w~send("CMD1=")
call member "STEPS", "trace ?r", "a = 1", "b = 2", "say a + b"; call turn "CMDLINE=STRREXPRC STEPS", "a = 1", "TRACE ?R stops behind the first line"; call check "  not at the next", w~text~pos("b = 2") = 0, w~text; call turn "CMD1=", "b = 2", "Enter goes to the next"; call turn "CMD1=a = 40", "40", "a line that is typed is done"; call turn "CMD1=trace off", "42", "TRACE OFF lets it run"; ignore = w~send("CMD1=")
w2 = .As400Session~new(s); ignore = w2~send("USER=ANN"); ignore = w2~send("CMDLINE=CHGCURLIB MYLIB"); ignore = w2~send("CMDLINE=STRREXPRC ASKS"); ignore = w~send("CMDLINE=STRREXPRC ASKS"); ignore = w2~send("CMD1=Two"); ignore = w~send("CMD1=One"); call check "two people, each with an own procedure", w~text~pos("Hello One") > 0 & w~text~pos("Two") = 0 & w2~text~pos("Hello Two") > 0, w2~text
call ok "WRKMBRPDM MYLIB/QREXSRC"; call check "option 16 runs a member of type REXX", j~workList~commandFor("16", 1, "")~pos("STRREXPRC") > 0, j~workList~commandFor("16", 1, "")
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
member: a = arg(1, "A"); n = a[1]; a~delete(1); .f~put(n, a, "REXX"); return
runs: o = .j~do(arg(1)); call check arg(3), o~ok & o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
rexx: a = .array~of(arg(1)); if arg() > 3 then a~append(arg(4)); .f~put("ONE", a, "REXX"); o = .j~do("STRREXPRC ONE"); call check arg(3), o~ok & (arg(2) == "" | o~text~pos(arg(2)) > 0), "line" sigl":" o~text; return
sql: .f~put("ONE", .array~of("address '*EXECSQL'; trace o;" arg(1)), "REXX"); o = .j~do("STRREXPRC ONE"); call check arg(3), o~ok & o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
fails: .f~put("ONE", .array~of(arg(1)), "REXX"); o = .j~do("STRREXPRC ONE"); call check arg(3)":" arg(2), \o~ok & o~message~id == arg(2), "line" sigl":" o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
turn: y = .w~send(arg(1)); call check arg(3), y == "" & .w~text~pos(arg(2)) > 0, "line" sigl":" y "0A"x || .w~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~string~left(1500)~changeStr(copies(" ", 20), "")~strip("T")
  return
::requires "As400System.cls"
::requires "As400Session.cls"

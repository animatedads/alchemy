/* test_qsh.rex - Qshell: STRQSH, db2, liblist, getjobid, and where output and errors go.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; nl = "0A"x
signal on syntax name absent; ignore = .Package~new("ShellAix.cls"); signal off syntax; signal there
absent: say "Qshell: not run, oorexx_steel_cage_machines with ShellAix.cls is not in the path of ooRexx"; exit 0
there:
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j
do c over .array~of("CRTLIB SHOP", "CHGCURLIB SHOP", "RUNSQL SQL('CREATE TABLE STOCK (ITEM CHAR(10) NOT NULL, QTY DECIMAL(5,0))') COMMIT(*NONE)"); call ok c; end
say "STRQSH CMD()"
call shows "QSH CMD('echo one; echo two | tr a-z A-Z')", "one"nl"TWO"nl"QSH0005: Command ended normally with exit status 0."; call shows "STRQSH CMD('nosuch')", "qsh: nosuch:"; call shows "STRQSH CMD('exit 3')", "exit status 3."; call ok "STRQSH"; call shows "QSH CMD('uname -sv; uname -r')", "OS400 7"nl"6"; call ok "CHGSYSVAL QEMURLS V7R2M0"; call shows "QSH CMD('uname -r')", "2"
call ok "ADDENVVAR COLOUR 'dark blue'"; call shows "QSH CMD('echo ""$COLOUR""')", "dark blue"; call shows "CALL QP2SHELL PARM('/QOpenSys/usr/bin/sh' '-c' 'echo ""$COLOUR""; nosuch || true')", "ksh: nosuch:"; call ok "ADDENVVAR 'a b' x"; call ok "QSH CMD('true')"
call ok "ADDENVVAR QIBM_QSH_CMD_ESCAPE_MSG Y"; call refuses "QSH CMD('exit 3')", "QSH0005"; call shows "QSH CMD('exit 0')", "status 0"; call ok "ADDENVVAR QIBM_QSH_CMD_OUTPUT NONE"; o = j~do("QSH CMD('echo loud')"); call check "NONE", o~ok & o~text~pos("loud") = 0, o~text; call ok "CHGENVVAR QIBM_QSH_CMD_OUTPUT 'FILE=/home/out.txt'"; call ok "CRTDIR '/home/x'"; call ok "QSH CMD('echo first')"; call ok "QSH CMD('echo second')"; call ok "CHGENVVAR QIBM_QSH_CMD_OUTPUT 'FILEAPPEND=/home/out.txt'"; call ok "QSH CMD('echo third')"; call check "FILE and FILEAPPEND", text("/home/out.txt") == "second"nl"third"nl, text("/home/out.txt"); call ok "CHGENVVAR QIBM_QSH_CMD_OUTPUT RUBBISH"; call refuses "QSH CMD('echo')", "ALC0115"; call ok "RMVENVVAR *ALL"
say "utilities"
call shows "QSH CMD('getjobid')", "qualified job name is 000001/QSECOFR/H."; call shows "QSH CMD('liblist')", "SHOP        CUR"; call ok "CRTLIB MORE"; call shows "QSH CMD('liblist -a more; liblist')", "MORE        USR"; call shows "DSPLIBL", "MORE"; call ok "QSH CMD('liblist -d more')"; call check "  taken away", j~do("DSPLIBL")~text~pos("MORE") = 0; call shows "QSH CMD('liblist -a nosuch')", "exit status 1"; call shows "QSH CMD('liblist -x')", "usage"; call shows "QSH CMD('liblist ""x) y""')", "no library"; call shows "QSH CMD('system ""DSPDTAARA QGPL/QSS1MRI""')", "V7R2M0"
say "db2"
call shows "QSH CMD('db2 ""insert into stock values(''NAILS'', 12)""')", "DB20000I"; call shows "QSH CMD('db2 ""insert into stock values(''TACKS'', 1400)""')", "exit status 0"
t = nl"ITEM   QTY"nl"----- ----"nl"NAILS   12"nl"TACKS 1400"nl||nl"  2 RECORD(S) SELECTED."; call shows "QSH CMD('db2 ""select * from stock order by item""')", t; call shows "QSH CMD('db2 -S ""select * from stock order by item""')", "NAILS 12"nl"TACKS 1400"; call shows "QSH CMD('db2 -v ""select count(*) as n from stock""')", "select count(*) as n from stock"nl||nl"N"nl"-"nl"2"; call shows "QSH CMD('db2 ""select nullif(qty, 12) as q from stock order by item""')", "-"
o = j~do("QSH CMD('db2 ""select * from none""')"); call check "an error", o~text~pos("SQLSTATE: 42704") > 0 & o~text~pos("NATIVE ERROR CODE: -204") > 0 & o~text~pos("exit status 1") > 0, o~text; do x over .array~of("-z|no option", "-f|needs the name", "-f /none|is not there", "-T|needs a character", "-r X|remote", "|does not ask"); parse var x a "|" w; call shows "QSH CMD('db2" a"')", w; end
call put "/home/a.sql", "-- a comment"nl"echo hello there"nl"select item \"nl"from stock where qty = 12"nl"@DSPDTAARA QGPL/QSS1MRI"nl"!echo from the shell"nl"connect to x"nl"quit"nl"select * from none"nl; o = j~do("QSH CMD('db2 -f /home/a.sql')"); call check "a file", o~text~pos("hello there") > 0 & o~text~pos("NAILS") > 0 & o~text~pos("V7R2M0") > 0 & o~text~pos("from the shell") > 0 & o~text~pos("CLI ERROR") = 0 & o~text~pos("status 0") > 0, o~text
call put "/home/b.sql", "insert into stock"nl" values('A;B', 1); delete from stock where item = 'A;B'; select count(*) as n"nl"from stock;"nl; o = j~do("QSH CMD('db2 -tv -f /home/b.sql')"); call check "options are not run together", o~text~pos("no option") > 0, o~text; o = j~do("QSH CMD('db2 -t -v -f /home/b.sql shop')"); call check "-t: to the semicolon, and not within quotes", o~text~countStr("DB20000I") = 2 & o~text~pos(nl"2"nl) > 0, o~text; call shows "QSH CMD('echo ""select 1 as one from stock"" | db2')", "ONE"; call put "/home/c.sql", "select count(*) as n from stock%"nl; call shows "QSH CMD('db2 -T % -f /home/c.sql')", "1 RECORD"
call ok "CRTUSRPRF ANN"; call ok "GRTOBJAUT STOCK *FILE *PUBLIC *EXCLUDE"; a = s~newJob("A", "ANN"); o = a~do("QSH CMD('db2 ""select * from shop.stock""')"); call check "with the rights of the user", o~text~pos("SQLSTATE: 42501") > 0, o~text
say "a batch job"; call ok "SBMJOB CMD(QSH CMD('echo in batch; exit 2')) JOB(NIGHT)"; ignore = s~turn; call check "its log", printed(s)~pos("in batch") > 0 & printed(s)~pos("exit status 2") > 0, printed(s)~right(900); call ok "SBMJOB STRQSH JOB(EMPTY)"; ignore = s~turn; call check "STRQSH without a command does nothing there", printed(s)~pos("nothing to do") > 0
say "at a display"
t = .As400Session~new(s, "DSP1"); t~authenticator = .Anybody~new; call check "sign on", t~send("USER=QSECOFR; PASSWD=X; ENTER") == ""; call type t, "STRQSH"; call check "the frame", t~text~pos("QSH Command Entry") > 0 & t~text~pos("$") > 0 & t~text~pos("#") = 0, t~text; x = t~send("CMD1=COLOUR=red; ENTER"); x = t~send("CMD1=cd /home"||"1C"x "echo $COLOUR; ENTER"); x = t~send("CMD1=pwd; ENTER"); call check "it keeps its state", t~text~pos("red") > 0 & t~text~pos("/home") > 0, t~text; x = t~send("CMD1=nosuch; ENTER"); call check "its name", t~text~pos("qsh: nosuch:") > 0, t~text
x = t~send("F12"); call check "F12 leaves it", t~text~pos("STRQSH goes back") > 0, t~text; call type t, "CALL QP2TERM"; call check "the Korn shell is another one", t~text~pos("PASE:") > 0 & t~text~pos("red") = 0, t~text; x = t~send("CMD1=nosuch; ENTER"); call check "  with its own name", t~text~pos("ksh: nosuch:") > 0, t~text; x = t~send("F3"); call type t, "QSH"; call check "STRQSH again", t~text~pos("qsh: nosuch:") > 0, t~text; x = t~send("CMD1=echo $COLOUR$COLOUR; ENTER"); call check "  as it was", t~text~pos("redred") > 0, t~text; x = t~send("CMD1=exit; ENTER"); call check "exit ends it", t~text~pos("has ended") > 0, t~text; call type t, "QSH"; call check "  the next one is new", t~text~pos("redred") = 0, t~text
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
type: procedure; use arg t, c; ignore = t~send("CMDLINE="c"; ENTER"); return
text: procedure; i = .s~streams; h = i~find(arg(1), .j); if \h[2] then return ""; return i~bytesOf(h)
put: procedure; i = .s~streams; h = i~find(arg(1), .j); i~keep(h, arg(2)); if \h[2] then i~owned(h, .j); return
printed: procedure; use arg s; t = ""; do f over s~library("QGPL")~find("QPRINT", "*OUTQ")~files; t = t || f~lines~makeString("L", "0A"x) || "0A"x; end; return t
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; parse arg c, id; o = .j~do(c); call check "  refused:" c, \o~ok & o~text~pos(id) > 0, o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(900)~strip
  return
::requires "As400System.cls"
::requires "As400Session.cls"
::class Anybody
::method check
  return .true

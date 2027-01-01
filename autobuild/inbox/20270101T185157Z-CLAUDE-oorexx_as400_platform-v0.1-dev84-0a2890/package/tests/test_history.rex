/* test_history.rex - the history log QHST, DSPLOG, HISTORY_LOG_INFO and logger.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-h-??????"); s = .As400System~new(root); .local~j = s~newJob("H", "QSECOFR"); .local~s = s; nl = "0A"x
say "what stands in it"
call shows "DSPLOG", "CPF1124 000001/QSECOFR/H"; call shows "DSPLOG", "Job 000001/QSECOFR/H started on" date("I"); call ok "CHGSYSVAL QDATFMT DMY"; call shows "DSPLOG MSGID(CPF1806)", "QDATFMT changed from MDY to DMY."; call ok "CHGSYSVAL QDATFMT DMY"; call same "  the same value again is no change", found("CPF1806"), 1; call ok "CHGSYSVAL QDATFMT MDY"
call ok "CRTUSRPRF ANN"; a = s~newJob("A", "ANN"); call same "a job begins", found("CPF1124"), 2; a~end; a~end; call same "  and ends, once", found("CPF1164"), 1; call ok "SBMJOB CMD(CRTLIB NIGHTLY) JOB(NIGHT) HOLD(*YES)"; call same "a job that is only submitted has not begun", found("CPF1124"), 2; call ok "RLSJOB NIGHT"; ignore = s~turn; call shows "DSPLOG JOB(NIGHT)", "in subsystem QBATCH in QGPL"; call same "  it ended", found("CPF1164"), 2
call ok "SNDMSG 'the lorry is here' TOMSGQ(QSYS/QHST)"; call shows "DSPLOG", "the lorry is here"; call check "a job's own messages do not stand there", \text("DSPLOG")~contains("NIGHTLY is created"); call refuses "CLRMSGQ QSYS/QHST", ""
say "DSPLOG"
b = s~newJob("B", "ANN"); call check "anybody may read it", b~do("DSPLOG")~ok; call shows "DSPLOG JOB(ANN/*ALL)", "/ANN/A"; call check "  only his", \text("DSPLOG JOB(ANN/*ALL)")~contains("/QSECOFR/"); call shows "DSPLOG JOB(000001/*ALL/*ALL)", "QSECOFR/H"; call shows "DSPLOG JOB(NI*)", "NIGHT"; call check "  nothing else", \text("DSPLOG JOB(NI*)")~contains("/H"); call shows "DSPLOG JOB(NI* H)", "/H"
call shows "DSPLOG MSGID(CPF1100)", "CPF1164"; call check "CPF1100 is not CPF18", \text("DSPLOG MSGID(CPF1100)")~contains("CPF1806"); call shows "DSPLOG MSGID(CPF0000) MSGIDSLT(*OMIT)", "the lorry"; call check "  without all CPF", \text("DSPLOG MSGID(CPF0000) MSGIDSLT(*OMIT)")~contains("CPF1"); call refuses "DSPLOG MSGID(CPF9999)", "CPF2447"
q = s~qhst; q~entries~insert(.As400HistoryEntry~new("2026-03-04 10:20:30", "*INFO", "XYZ0001", "SYSTEM", "long ago"), .nil); call check "today is the rule", \text("DSPLOG")~contains("long ago"); call shows "DSPLOG PERIOD((*AVAIL *BEGIN))", "long ago"; call shows "DSPLOG PERIOD((1020 030426) (102100 030426))", "long ago"; call refuses "DSPLOG PERIOD((1021 030426) (1030 030426))", "CPF2447"; call refuses "DSPLOG PERIOD((*AVAIL *BEGIN) (102029 030426))", "CPF2447"
do x over .array~of("((2561 *CURRENT))", "((*AVAIL 991399))", "((1 2 3))", "((*AVAIL *BEGIN) (*AVAIL *END) (*AVAIL *END))"); call refuses "DSPLOG PERIOD" || x, "CPD0084"; end; call ok "DSPLOG OUTPUT(*PRINT)"; f = s~library("QGPL")~find("QPRINT", "*OUTQ")~files; call check "printed", f~lastItem~name == "QPDSPLOG" & f~lastItem~lines~items > 5
say "as SQL"
call sql "SELECT MESSAGE_ID, FROM_USER, FROM_JOB, MESSAGE_TYPE FROM TABLE(QSYS2.HISTORY_LOG_INFO()) WHERE MESSAGE_ID = 'CPF1124' ORDER BY ORDINAL_POSITION FETCH FIRST 1 ROW ONLY", "CPF1124|QSECOFR|000001/QSECOFR/H|INFORMATIONAL"
call sql "SELECT MESSAGE_TEXT, MESSAGE_TIMESTAMP FROM TABLE(QSYS2.HISTORY_LOG_INFO('2026-03-04-10.00.00.000000', '2026-03-05'))", "long ago|2026-03-04-10.20.30.000000"; call sql "SELECT MESSAGE_TEXT FROM TABLE(QSYS2.HISTORY_LOG_INFO(END_TIME => '2026-04-01', START_TIME => '2026-01-01'))", "long ago"
do x over .array~of("CURRENT TIMESTAMP - 2 HOURS", "CURRENT DATE", "START_TIME => CURRENT TIMESTAMP - 1 DAY", "CURRENT DATE - 1 DAY, CURRENT TIMESTAMP + 5 MINUTES"); call sql "SELECT COUNT(*) FROM TABLE(QSYS2.HISTORY_LOG_INFO(" || x || ")) WHERE MESSAGE_ID = 'CPF1806'", 2; end
do x over .array~of("CURRENT MOON", "'yesterday'", "CURRENT DATE - 1 YEAR", "'2026-13-01'"); call refuses quoted("SELECT * FROM TABLE(QSYS2.HISTORY_LOG_INFO(" || x || "))"), "SQL0180"; end; call refuses quoted("SELECT NOSUCH FROM TABLE(QSYS2.HISTORY_LOG_INFO())"), "SQL0206"; call refuses quoted("SELECT MESSAGE_ID FROM TABLE(QSYS2.HISTORY_LOG_INFO()) WHERE NOSUCH = 1"), "SQL0206"
say "logger"
call ok "QSH CMD('logger two words')"; call shows "DSPLOG", "/QSECOFR/H "; call shows "DSPLOG", "two words"; call shows "QSH CMD('logger -is -t backup done')", "backup[1]: done"; call shows "DSPLOG", "backup[1]: done"; call ok "QSH CMD('printf ""one line\n\nother line\n"" | logger')"; call shows "DSPLOG", "other line"; call ok "QSH CMD('echo from a file > /tmp/x; logger -f /tmp/x')"; call shows "DSPLOG", "from a file"
do x over .array~of("-f /none|is not there", "-f /tmp|is a directory", "-z|no option", "-f /tmp/x a|one of them"); parse var x c "|" w; call shows "QSH CMD('logger" c"')", w; end
say "who was not let in; since v0.1-dev80"
w = .As400Session~new(s, "DSP7"); w~authenticator = .Only~new; x = w~send("USER=ANN; PASSWD=guess; ENTER"); call check "a wrong password", x~pos("CPF1120") > 0 | w~text~pos("CPF1120") > 0, x w~text; one = said(x w~text); call shows "DSPLOG MSGID(CPF2234)", "Password not correct for user profile ANN at device DSP7."
x = w~send("USER=HUNTER2; PASSWD=guess; ENTER"); call same "the screen says the same of a user who is not there", said(x w~text), one; call shows "DSPLOG", "A user who is not known here tried to sign on at device DSP7."; call check "  what was typed as the user is not written", \text("DSPLOG")~contains("HUNTER2"); call check "  nor the password", \text("DSPLOG")~upper~contains("GUESS")
call ok "CHGSYSVAL QEMURLS V7R4M0"; x = w~send("USER=ANN; PASSWD=guess; ENTER"); call check "before V7R5M0 it says which of them", (x w~text)~contains("CPF1107"), w~text; x = w~send("USER=HUNTER2; ENTER"); call check "  also that there is no such user", (x w~text)~contains("HUNTER2 does not exist"), w~text; call ok "CHGSYSVAL QEMURLS V7R6M0"
ignore = s~network~say("QTFTP00001: user HUNTER2 from 10.0.0.9 was not let in.", "CPF1107", "QTFTP00001:" as400Stranger(s, "HUNTER2") "from 10.0.0.9 was not let in."); call shows "DSPLOG", "a user who is not known here from 10.0.0.9"; call check "a server's operator message has the name, and the log has not", \text("DSPLOG")~contains("HUNTER2"); call same "  one of ours is named", as400Stranger(s, "ann"), "user ANN"
say "over a power down"
n = s~qhst~entries~items; s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call shows "DSPLOG", "the lorry is here"; call check "  all of it, and the ends of the jobs", s~qhst~entries~items > n, s~qhst~entries~items n; call ok "SNDMSG 'second day' TOMSGQ(QSYS/QHST)"; call shows "DSPLOG", "second day"
x = .stream~new(root"/QHST.log"); x~open("write append"); x~charOut("2027-01-01 1"); x~close; k = .As400HistoryLog~new(root); call check "a line that was cut off is passed over", k~entries~items = s~qhst~entries~items
call ok "SNDMSG 'a"||"09"x"tab' TOMSGQ(QSYS/QHST)"; call shows "DSPLOG", "a tab"
k~entries~empty; do i = 1 to 11001; k~entries~append(.As400HistoryEntry~new("2026-01-01 00:00:00", "*INFO", "", "X", i)); end; k~add("*INFO", "", "X", "last"); call same "it is cut at 10,000", k~entries~items, 10000; k = .As400HistoryLog~new(root); call check "  in the file too", k~entries~items = 10000 & k~entries~lastItem~text == "last"
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
said: t = arg(1); return t~substr(t~pos("CPF11"), 60)
text: return .j~do(arg(1))~text
found: n = 0; do e over .s~qhst~entries; if e~id == arg(1) then n += 1; end; return n
quoted: return "RUNSQL SQL('"arg(1)~changeStr("'", "'"||"'")"')"
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; o = .j~do(arg(1)); call check "  refused:" arg(1), \o~ok & o~text~pos(arg(2)) > 0 | \o~ok & arg(2) == "", o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
same: procedure; call check arg(1), arg(2) == arg(3), arg(2) "and not" arg(3); return
sql: procedure; a = .As400SqlSession~new(.j)~execute(arg(1), .array~new); r = ""; do x over a~rows; w = ""; do y over x; if y == .nil then y = "-"; w = w"|"y~strip; end; r = r"/"w~substr(2); end; call check arg(1)~left(90), r~substr(2) == arg(2), r; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(700)~strip
  return
::requires "As400System.cls"
::requires "As400Services.cls"
::requires "As400Session.cls"
::requires "As400Server.cls"
::class Only
::method check
  use strict arg user, password
  return password == "right"

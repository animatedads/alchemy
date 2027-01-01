/* test_commander.rex - programs that use the commands of this platform.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The seam is the emulator's (Claude Fable 5.2). */
.local~checks = 0; .local~bad = 0
tmp = SysTempFileName("/tmp/as400-test-??????"); call SysMkDir tmp; .local~tmp = tmp; s = .As400System~new(tmp"/one"); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j
call ok "CRTLIB T"; call ok "CHGCURLIB T"; call ok "CRTDTAARA NEXT *DEC (5 0) VALUE(41)"; call ok "CRTDTAARA WHO LEN(20) VALUE('Tom Dyer')"; call ok "CRTDTAQ Q"
say "data areas, job and system"
call run "NUMBER", "DCL VAR(&N) TYPE(*DEC) LEN(5 0)", "RTVDTAARA DTAARA(NEXT) RTNVAR(&N)", "CHGVAR VAR(&N) VALUE(&N + 1)", "CHGDTAARA DTAARA(NEXT) VALUE(&N)"; call shows "DSPDTAARA NEXT", "'42'"
call run "NAMES", "DCL VAR(&A) TYPE(*CHAR) LEN(3)", "DCL VAR(&U) TYPE(*CHAR) LEN(10)", "DCL VAR(&M) TYPE(*CHAR) LEN(10)", "RTVDTAARA DTAARA(WHO (1 3)) RTNVAR(&A)", "RTVJOBA USER(&U)", "RTVSYSVAL SYSVAL(QMODEL) RTNVAR(&M)", "SNDPGMMSG MSG(&A *BCAT &U *BCAT &M)"; call check "their values", .last~text~pos("Tom QSECOFR OOREXX") > 0, .last~text
call run "CLOCK", "DCL VAR(&T) TYPE(*CHAR) LEN(6)", "DCL VAR(&L) TYPE(*CHAR) LEN(9)", "DCL VAR(&D) TYPE(*CHAR) LEN(6)", "RTVSYSVAL SYSVAL(QTIME) RTNVAR(&T)", "RTVSYSVAL SYSVAL(QTIME) RTNVAR(&L)", "RTVSYSVAL SYSVAL(QDATE) RTNVAR(&D)", "SNDPGMMSG MSG('T' *CAT &T *BCAT 'L' *CAT &L *BCAT 'D' *CAT &D)"
parse value .last~text with "T" t6 " " "L" l9 " " "D" d6 . ; today = date("S"); call check "QTIME is HHMMSS, or nine digits with the thousandths (v0.1-dev70)", t6~length = 6 & datatype(t6, "W") & l9~length = 9 & datatype(l9, "W") & t6~left(2) < 24, .last~text
call check "QDATE is MMDDYY", d6~left(6) == today~substr(5, 4) || today~substr(3, 2), .last~text
do x over .array~of("DMY 010127", "YMD 270101", "MDY 010127", "JUL 27001"); parse var x f w; call check "  20270101 as" f, s~dateAs("20270101", f) == w, s~dateAs("20270101", f); end; call check "  the last day of a leap year", s~dateAs("20281231", "JUL") == "28366", s~dateAs("20281231", "JUL")
call run "QUEUE", "DCL VAR(&D) TYPE(*CHAR) LEN(20)", "SNDDTAQ DTAQ(Q) DATA('it is here')", "RCVDTAQ DTAQ(Q) DATA(&D)", "SNDPGMMSG MSG(&D)"; call check "a data queue", .last~text~pos("it is here") > 0, .last~text
say "messages of the platform in a program"
call run "WATCH", "DLTDTAARA DTAARA(NONE)", "MONMSG MSGID(CPF9801) EXEC(SNDPGMMSG MSG('not there'))"; call check "MONMSG takes CPF9801", .last~text~pos("not there") > 0, .last~text
call make "FAIL", "DLTDTAARA DTAARA(NONE)"; o = .j~do("CALL FAIL"); call check "without MONMSG it ends the program", o~message \== .nil, o~text; if o~message \== .nil then call check "  with the platform's own identifier", o~message~id == "CPF9801", o~text
say "a name that is no command"
f = write("TYPO", "RTVDTARA DTAARA(NEXT)"); t = s~attach(j, f, "T")~toString; call check "is refused when the program is made", t~pos("is NOT created") > 0, t; f = write("TYPO2", "RTVDTAARA DTAARA(NEXT)", "IF COND(1 = 1) THEN(SNDPGMSG MSG('x'))"); t = s~attach(j, f, "T")~toString; call check "  also beside one that is one, within THEN", t~pos("is NOT created") > 0, t
call run "QUOTED", "SNDPGMMSG MSG('THEN(NOSUCH) is a text')"; call check "  and not within a text", .last~ok, .last~text
say "MQ from CL"
call ok "STRMQM"; call ok "CRTMQMQ 'ORDERS'"
call run "PUTGET", "DCL VAR(&M) TYPE(*CHAR) LEN(30)", "PUTMQMSG QNAME(ORDERS) MSG('two bolts')", "GETMQMSG QNAME(ORDERS) MSG(&M)", "SNDPGMMSG MSG(&M)"; call check "a message there and back through the Queue Fabric", .last~text~pos("two bolts") > 0, .last~text
call run "EMPTY", "DCL VAR(&M) TYPE(*CHAR) LEN(30)", "GETMQMSG QNAME(ORDERS) MSG(&M)", "MONMSG MSGID(AMQ2033) EXEC(SNDPGMMSG MSG('no more'))"; call check "2033 as a message that MONMSG takes", .last~text~pos("no more") > 0, .last~text
call run "HALF", "PUTMQMSG QNAME(ORDERS) MSG('staged') SYNCPOINT(*YES)", "MQBACK"; call shows "CALL AMQSGET4 PARM(ORDERS)", "no more messages"; call run "WHOLE", "PUTMQMSG QNAME(ORDERS) MSG('kept') SYNCPOINT(*YES)", "MQCMIT"; call shows "CALL AMQSGET4 PARM(ORDERS)", "<kept>"
say "RPG by QCMDEXC"
f = .stream~new(tmp"/FROMRPG.rpgle"); do l over .array~of("     D CMD             S             60", "     D LEN             S             15  5", "     C                   EVAL      CMD = 'CHGDTAARA NEXT 77'", "     C                   EVAL      LEN = 60", rpg("CALL", "'QCMDEXC'"), rpg("PARM", "", "CMD"), rpg("PARM", "", "LEN"), "     C                   EVAL      *INLR = *ON"); f~lineOut(l); end; f~close; say "  " s~attach(j, tmp"/FROMRPG.rpgle", "T")~toString; call ok "CALL FROMRPG"; call shows "DSPDTAARA NEXT", "'77'"
say "who may, and what is not there"
call refuses "RTVDTAARA NEXT", "CPD0031", "not at a command line"; call make "OUTER", "DCL VAR(&C) TYPE(*CHAR) LEN(40) VALUE('CALL PGM(NUMBER)')", "CALL PGM(QCMDEXC) PARM(&C 40)"; o = .j~do("CALL OUTER"); call check "QCMDEXC with CALL of a program is refused in words", \o~ok & o~text~pos("its own CALL") > 0, o~text
call ok "CRTUSRPRF ANN"; call ok "GRTOBJAUT NEXT *DTAARA *PUBLIC *EXCLUDE"; a = s~newJob("A", "ANN"); .local~j = a; ignore = a~do("CHGCURLIB T"); o = a~do("CALL NUMBER"); call check "a program gives no right to who calls it", o~message \== .nil, o~text; .local~j = j; call ok "CHGPGM NUMBER *OWNER"; .local~j = a; call ok "CALL NUMBER"; .local~j = j; call shows "DSPDTAARA NEXT", "'78'"
call ok "ALCOBJ (NEXT *DTAARA *EXCL)"; .local~j = a; o = a~do("CALL NUMBER"); call check "a lock stops a program too", o~text~pos("CPF1002") > 0, o~text
s~powerDown; address system "rm -rf '"tmp"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

write: procedure; f = .stream~new(.tmp"/"arg(1)".clp"); f~open("write replace"); f~lineOut("PGM"); do i = 2 to arg(); f~lineOut(arg(i)); end; f~lineOut("ENDPGM"); f~close; return .tmp"/"arg(1)".clp"
make: procedure; f = .stream~new(.tmp"/"arg(1)".clp"); f~open("write replace"); f~lineOut("PGM"); do i = 2 to arg(); f~lineOut(arg(i)); end; f~lineOut("ENDPGM"); f~close; t = .s~attach(.j, .tmp"/"arg(1)".clp", "T")~toString; call check "  made:" arg(1), t~pos("is created") > 0, t; return
run: procedure; f = .stream~new(.tmp"/"arg(1)".clp"); f~open("write replace"); f~lineOut("PGM"); do i = 2 to arg(); f~lineOut(arg(i)); end; f~lineOut("ENDPGM"); f~close; t = .s~attach(.j, .tmp"/"arg(1)".clp", "T")~toString; call check "  made:" arg(1), t~pos("is created") > 0, t; .local~last = .j~do("CALL" arg(1)); call check "  runs:" arg(1), .last~ok, .last~text; return
rpg: procedure; l = "     C"~left(25) || arg(1)~left(10) || arg(2); if arg(3, "E") then l = l~left(49) || arg(3); return l
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(900)~strip
  return
::requires "As400System.cls"

/* test_splitbrain.rex - an old primary node that comes back must never write over the new one.  Each part has a fresh pair of systems.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
say "1  *SYNC, the old primary is idle during the cut, its first command afterwards writes"
call fresh "*SYNC"; call port "shutdown"; call bshow "DSPCLUINF"; call b "CHGCLUNODE PAY" .an "*CHGSTS"; call b "VRYCFG IASP1 *DEV *ON"; call brow "TRUE", 1; call port "no shutdown"
say "   A:" a("RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''LOST'', 100)')")
call btot 11; call after 11; call done
say "2  *ASYNC, a write that was not sent yet when the cable went"
call fresh "*ASYNC"; call port "shutdown"; say "   A:" a("RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''LOST'', 100)')"); call bshow "DSPCLUINF"; call b "CHGCLUNODE PAY" .an "*CHGSTS"; call b "VRYCFG IASP1 *DEV *ON"; call brow "TRUE", 1; call port "no shutdown"; say "   A:" a("DSPCLUINF")~left(60); call btot 11; call after 11; call done
say "3  *SYNC, idle, then only a look (their own tested order)"
call fresh "*SYNC"; call port "shutdown"; call bshow "DSPCLUINF"; call b "CHGCLUNODE PAY" .an "*CHGSTS"; call b "VRYCFG IASP1 *DEV *ON"; call brow "TRUE", 1; call port "no shutdown"; say "   A:" a("DSPCLUINF")~left(60); call btot 11; call after 11; call done
say "4  twenty switchovers with a write at each: nothing lost, nothing twice"
call fresh "*SYNC"; t = 10; do k = 1 to 20; if k // 2 then do; call ck "switch" k, .j~do("CHGCRGPRI PAY PAYCRG")~ok; call brow "R"k, k; end; else do; call b "CHGCRGPRI PAY PAYCRG"; ignore = a("RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''R"k"'', "k")')"); end; t += k; end; call ck "A has it all", a("RUNSQL SQL('SELECT SUM(AMOUNT) FROM PAYLIB/WAGES')")~pos(t) > 0, a("RUNSQL SQL('SELECT SUM(AMOUNT) FROM PAYLIB/WAGES')"); call done
say; say .checks "checks," .bad "failed"; exit .bad > 0
fresh: root = SysTempFileName("/tmp/ha-??????"); .local~root = root; .local~s = .As400System~new(root); .local~j = .s~newJob("H", "QSECOFR"); .local~an = .s~name
do c over .array~of("CRTDEVASP IASP1", "VRYCFG IASP1 *DEV *ON", "CRTLIB PAYLIB ASPDEV(IASP1)", "RUNSQL SQL('CREATE TABLE PAYLIB/WAGES (NAME CHAR(10), AMOUNT DEC(9,2))')", "RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''SMITH'', 10)')", "CRTLINETH ETHLINE", "ADDTCPIFC '10.0.10.10' ETHLINE"); call must c; end
.local~lab = .As400Lab~new(.s, root); ignore = .lab~do("plug ETHLINE 1"); call must "VRYCFG ETHLINE *LIN *ON"; call must "STRTCPIFC '10.0.10.10'"; ignore = .lab~do("twin NODEB 10.0.10.20 2"); call b "CHGNETA ALWADDCLU(*ANY)"; call b "CRTDEVASP IASP1"
do c over .array~of("CRTCLU PAY NODE((".an "'10.0.10.10') (NODEB '10.0.10.20'))", "ADDDEVDMNE PAY D" .an, "ADDDEVDMNE PAY D NODEB", "CRTCRG PAY PAYCRG *DEV *NONE QSECOFR RCYDMN((".an "*PRIMARY) (NODEB *BACKUP 1))", "ADDCRGDEVE PAY PAYCRG CFGOBJ((IASP1 *DEVD *ONLINE))", "CFGGEOMIR IASP1 *CREATE SSN(PAYSSN) DELIVERY("arg(1)")", "STRCRG PAY PAYCRG"); call must c; end; return
must: o = .j~do(arg(1)); if \o~ok then do; say "SETUP" arg(1) o~text; exit 9; end; return
a: return .j~do(arg(1))~text~translate("|", "0A"x)
b: o = .lab~twins["NODEB"]~do(arg(1)); call ck "NODEB:" arg(1), o~ok, o~text; return
bshow: ignore = .lab~twins["NODEB"]~do(arg(1)); return
brow: call b "RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''"arg(1)"'', "arg(2)")')"; return
btot: o = .lab~twins["NODEB"]~do("RUNSQL SQL('SELECT SUM(AMOUNT) FROM PAYLIB/WAGES')"); call ck "NODEB, in memory:" arg(1), o~text~makeArray("0A"x)[2] = arg(1), o~text~translate("|", "0A"x); return
after: call b "VRYCFG IASP1 *DEV *OFF"; call b "VRYCFG IASP1 *DEV *ON"; o = .lab~twins["NODEB"]~do("RUNSQL SQL('SELECT NAME, AMOUNT FROM PAYLIB/WAGES')"); say "   NODEB, read from disk:" o~text~space~translate("|", "0A"x); o = .lab~twins["NODEB"]~do("RUNSQL SQL('SELECT SUM(AMOUNT) FROM PAYLIB/WAGES')"); call ck "NODEB, after vary off and on:" arg(1), o~text~makeArray("0A"x)[2] = arg(1), o~text~translate("|", "0A"x); return
port: ignore = .lab~do("switch configure terminal"); ignore = .lab~do("switch interface Gi0/2"); ignore = .lab~do("switch" arg(1)); ignore = .lab~do("switch end"); return
done: .lab~powerDown; .s~powerDown; address system "rm -rf '".root"'"; return
ck: procedure; .local~checks = .checks + 1; if arg(2) then return; .local~bad = .bad + 1; say "   FAILED" arg(1); if arg(3,"E") then say "       got:" arg(3)~left(300); return
::requires "As400System.cls"
::requires "As400Session.cls"
::requires "As400Wire.cls"

/* test_powerha.rex - two systems at one switch: cluster, independent ASP, mirroring, switchover, failover, partition, administrative domain.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  "Red 79" is a page of IBM Redbook SG24-8401.  Nothing was compared with a real cluster. */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
say "an independent ASP by itself"
call ok "CRTDEVASP IASP1 TEXT('Pay')"; call refuses "CRTDEVASP IASP1", "CPF5813", "twice"; call refuses "CRTLIB PAYLIB ASPDEV(IASP1)", "ALC0376", "a library in an ASP that is off"; call refuses "CRTLIB PAYLIB ASPDEV(NONE)", "CPF2702", "in none"
call ok "VRYCFG IASP1 *DEV *ON"; call shows "WRKCFGSTS", "IASP1"; call ok "CRTLIB PAYLIB TEXT('Wages') ASPDEV(IASP1)"; call ok "CRTDTAARA PAYLIB/X VALUE('kept')"; call ok "RUNSQL SQL('CREATE TABLE PAYLIB/WAGES (NAME CHAR(10), AMOUNT DEC(9,2))')"; call row "SMITH", 10
s~checkpoint; call check "its folder is the ASP", SysIsFile(root"/IASP1.ASP/PAYLIB.LIB/library.txt"); call check "  and not the system", \SysIsFileDirectory(root"/PAYLIB.LIB"); call refuses "DLTDEVD IASP1", "CPF2640", "a device that is on is not deleted"
call ok "ADDLIBLE PAYLIB"; call ok "VRYCFG IASP1 *DEV *OFF"; call refuses "DSPDTAARA PAYLIB/X", "CPF2110", "varied off: the library is gone"; call check "  from the library list too", .j~libraryList~makeString("L", " ")~pos("PAYLIB") = 0 & .j~do("DSPLIBL")~text~pos("PAYLIB") = 0
call refuses "DLTDEVD IASP1", "ALC0376", "nor one that holds libraries"; call ok "CRTLIB PAYLIB"; call refuses "VRYCFG IASP1 *DEV *ON", "ALC0376", "a library of that name is in the system"; call ok "DLTLIB PAYLIB"
call ok "VRYCFG IASP1 *DEV *ON"; call shows "DSPDTAARA PAYLIB/X", "'kept'"; call total 10; call shows "DSPOBJD PAYLIB *LIB", "Wages"
call ok "CRTSRCPF QCLSRC"; s~library("QGPL")~find("QCLSRC", "*FILE")~put("WAITER", .array~of("  PGM", "  DCL &L *DEC (5 0)", "  DCL &D *CHAR 10", "  DCL &W *DEC (5 0) VALUE(-1)", "  CALL QRCVDTAQ PARM('ASK' 'QGPL' &L &D &W)", "  ENDPGM")); call ok "CRTCLPGM WAITER"; call ok "CRTDTAQ ASK MAXLEN(10)"
k = s~newJob("K", "QSECOFR"); ignore = k~do("ADDLIBLE PAYLIB"); o = k~do("CALL WAITER"); call check "a program waits, with a library of the ASP on its list", o~status == "WAITING", o~status; call ok "VRYCFG IASP1 *DEV *OFF"; call check "  it is ended when the ASP goes, and its job stays", k~run == .nil & k~do("DSPLIBL")~ok; call ok "VRYCFG IASP1 *DEV *ON"
s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call refuses "DSPDTAARA PAYLIB/X", "CPF2110", "after an IPL it is off"; call ok "VRYCFG IASP1 *DEV *ON"; call total 10; call ok "VRYCFG IASP1 *DEV *OFF"
say "nodes"
call refuses "DSPCLUINF", "ALC0370", "no cluster"; call refuses "STRCRG PAY PAYCRG", "ALC0370", "nothing to start"
call ok "CRTLINETH ETHLINE"; call ok "ADDTCPIFC '10.0.10.10' ETHLINE"; call ok "ADDTCPIFC '10.0.10.50' ETHLINE ALIASNAME(TAKEOVER) AUTOSTART(*NO)"
lab = .As400Lab~new(s, root); .local~lab = lab; ignore = lab~do("plug ETHLINE 1"); call ok "VRYCFG ETHLINE *LIN *ON"; call ok "STRTCPIFC '10.0.10.10'"
call check "a second system", lab~do("twin NODEB 10.0.10.20 2")~toString~pos("is on") > 0; call check "  not twice", lab~do("twin NODEB 10.0.10.20 2")[1]~left(1) == "%"; call check "  not our name", lab~do("twin" s~name "10.0.10.30 3")[1]~left(1) == "%"; ignore = lab~do("host CLERK 10.0.10.99 5")
a = s~name; two = "NODE(("a "'10.0.10.10') (NODEB '10.0.10.20'))"
call refuses "CRTCLU PAY" two, "ALC0380", "NODEB must want it"; call refuses "DSPCLUINF", "ALC0370", "  and nothing is left of the attempt"; call bok "CHGNETA ALWADDCLU(*ANY)"
call refuses "CRTCLU PAY NODE(("a "'10.0.10.10') (NODEC '10.0.10.20'))", "ALC0371", "another system is at that address"; call refuses "CRTCLU PAY NODE(("a "'10.0.10.11'))", "ALC0371", "an address that is not ours"; call refuses "CRTCLU PAY NODE((NODEB '10.0.10.20'))", "ALC0371", "without ourselves"
call refuses "CRTCLU PAY" two "FLVWAITTIM(SOON)", "CPD0084", "no time"; call ok "CRTCLU PAY" two; call shows "DSPCLUINF", "NODEB      ACTIVE"; call bshows "DSPCLUINF", a"   ACTIVE"; call refuses "CRTCLU PAY" two, "ALC0370", "in a cluster already"
call refuses "DSPCLUINF OTHER", "ALC0370", "another cluster"; call shows "WRKCLU", "NODEB      ACTIVE"
say "a group, a device, its mirror"
call refuses "CRTCRG PAY PAYCRG *DEV *NONE QSECOFR RCYDMN(("a "*PRIMARY) (NODEB *BACKUP 1))", "ALC0375", "no device domain"; call ok "ADDDEVDMNE PAY PAYDMN" a; call ok "ADDDEVDMNE PAY PAYDMN NODEB"; call refuses "ADDDEVDMNE PAY OTHER NODEB", "ALC0375", "one domain for a node"
call refuses "CRTCRG PAY PAYCRG *APP *NONE QSECOFR RCYDMN(("a "*PRIMARY))", "ALC0374", "a type that is not modelled"; call refuses "CRTCRG PAY PAYCRG *DEV *NONE QSECOFR RCYDMN((NODEB *BACKUP 1))", "ALC0374", "no primary node"
call ok "CRTCRG PAY PAYCRG *DEV *NONE QSECOFR RCYDMN(("a "*PRIMARY *LAST SITE1) (NODEB *BACKUP 1 SITE2))"; call refuses "RMVCLUNODE PAY NODEB", "ALC0374", "a node of a group stays"
call refuses "ADDCRGDEVE PAY PAYCRG CFGOBJ((IASP1 *DEVD *ONLINE '10.0.10.50'))", "ALC0376", "the other node lacks the device"; call bok "CRTDEVASP IASP1"; call ok "ADDCRGDEVE PAY PAYCRG CFGOBJ((IASP1 *DEVD *ONLINE '10.0.10.50'))"; call refuses "STRCRG PAY PAYCRG", "ALC0377", "not mirrored yet"
call ok "CFGGEOMIR IASP1 *CREATE SSN(PAYSSN)"; call refuses "CFGGEOMIR IASP1 *CREATE", "ALC0377", "twice"; call refuses "STRCRG PAY PAYCRG", "ALC0381", "the takeover address must be at both"; call bok "ADDTCPIFC '10.0.10.50' LNNODEB ALIASNAME(TAKEOVER) AUTOSTART(*NO)"
call ok "STRCRG PAY PAYCRG"; call total 10; call check "the clerk reaches the takeover address", clerk("10.0.10.50"); call brefuses "VRYCFG IASP1 *DEV *ON", "ALC0376", "the mirror copy is not varied on"; call ok "ENDTCPIFC '10.0.10.50'"; call ok "STRTCPIFC '10.0.10.50'"
call row "JONES", 5; call shows "DSPASPSSN PAYSSN", "out of sync  : 0"; call refuses "CHGCRGPRI PAY NONE", "ALC0374", "no such group"
say "switchover (Red 73)"
call ok "CHGCRGPRI PAY PAYCRG"; call refuses "DSPDTAARA PAYLIB/X", "CPF2110", "gone here"; call btotal 15; call check "the clerk still reaches it", clerk("10.0.10.50"); call shows "DSPASPSSN PAYSSN", "NODEB      PRODUCTION  AVAILABLE"; call shows "DSPASPSSN PAYSSN", a"   MIRROR      ACTIVE     USABLE"
call refuses "VRYCFG IASP1 *DEV *ON", "ALC0376", "ours is the mirror now"; call brow "BROWN", 7; call bok "CHGCRGPRI PAY PAYCRG"; call total 22; call shows "DSPCRGINF PAY PAYCRG", a"   *PRIMARY   *PRIMARY"
say "suspended, detached"
call ok "CHGASPSSN PAYSSN *SUSPEND"; call row "GREEN", 1; call shows "DSPASPSSN PAYSSN", "out of sync  : 1"; call refuses "CHGCRGPRI PAY PAYCRG", "ALC0378", "no switchover to an old copy"; call refuses "CHGASPSSN PAYSSN *REATTACH", "ALC0377", "not detached"; call ok "CHGASPSSN PAYSSN *RESUME"; call shows "DSPASPSSN PAYSSN", "out of sync  : 0"
call refuses "CHGASPSSN PAYSSN *RESUME", "ALC0377", "active"; call refuses "CHGASPSSN PAYSSN *INCR", "ALC0377", "not modelled"; call ok "CHGASPSSN PAYSSN *DETACH"; call bok "VRYCFG IASP1 *DEV *ON"; call btotal 23; call brow "TEST", 1000; call total 23
call refuses "CHGASPSSN PAYSSN *REATTACH", "ALC0376", "the detached copy is in use"; call bok "VRYCFG IASP1 *DEV *OFF"; call ok "CHGASPSSN PAYSSN *REATTACH"; call ok "CHGCRGPRI PAY PAYCRG"; call btotal 23; call ok "CHGCRGPRI PAY PAYCRG"; call total 23
call ok "CRTLIB OLDLIB ASPDEV(IASP1)"; call check "a new library is there", SysIsFileDirectory(root"/lab/NODEB/IASP1.ASP/OLDLIB.LIB"); call ok "DLTLIB OLDLIB"; call check "  and gone when it is deleted", \SysIsFileDirectory(root"/lab/NODEB/IASP1.ASP/OLDLIB.LIB")
call ok "CHGASPSSN PAYSSN *CHGATTR DELIVERY(*ASYNC)"; call row "GREY", 2; call shows "DSPASPSSN PAYSSN", "out of sync  : 1"; call SysSleep 1.1; ignore = lab~turn(0); call shows "DSPASPSSN PAYSSN", "out of sync  : 0"; call ok "CHGASPSSN PAYSSN *CHGATTR DELIVERY(*SYNC) SSPTIMO(60)"; call refuses "CHGASPSSN PAYSSN *CHGATTR SSPTIMO(5)", "CPD0084", "a timeout that is too short"
say "a planned end of the primary node: failover (Red 79)"
call ok "CHGCRGPRI PAY PAYCRG"; call btotal 25; ignore = lab~do("twin NODEB off"); call total 25; call shows "DSPCLUINF", "NODEB      FAILED"; call shows "DSPCRGINF PAY PAYCRG", "NODEB      *BACKUP    *BACKUP    FAILED"; call check "the takeover address is here", clerk("10.0.10.50")
call shows "DSPASPSSN PAYSSN", "SUSPENDED  UNUSABLE"; call row "WHITE", 3; ignore = lab~do("twin NODEB on"); call brefuses "VRYCFG IASP1 *DEV *ON", "ALC0373", "it does not vary on what may be in use elsewhere"; call brefuses "CHGCRGPRI PAY PAYCRG", "ALC0373", "its cluster services are not started"
call refuses "CHGASPSSN PAYSSN *RESUME", "ALC0373", "nor is mirroring"; call ok "STRCLUNOD PAY NODEB"; call refuses "STRCLUNOD PAY NODEB", "ALC0373", "active"; call ok "CHGASPSSN PAYSSN *RESUME"; call ok "CHGCRGPRI PAY PAYCRG"; call btotal 28; call bok "CHGCRGPRI PAY PAYCRG"; call total 28
say "ENDCLUNOD"
call ok "ENDCLUNOD PAY" a; call btotal 28; call refuses "CHGCRGPRI PAY PAYCRG", "ALC0373", "this node is not active"; call ok "STRCLUNOD PAY" a; call shows "DSPCLUINF", a"   ACTIVE"; call bok "CHGASPSSN PAYSSN *RESUME"; call ok "CHGCRGPRI PAY PAYCRG"; call total 28
say "a cable is pulled: partition, and nobody takes over (Red 79 and 80)"
call port "shutdown"; call shows "DSPCLUINF", "NODEB      PARTITION"; call shows "DSPCLUINF", "Consistent . : No"; call bshows "DSPCLUINF", a"   PARTITION"; call bshows "DSPCLUINF", "NODEB      ACTIVE"
call total 28; call brefuses "VRYCFG IASP1 *DEV *ON", "ALC0376", "the backup does not take it by itself"; call refuses "CHGCRGPRI PAY PAYCRG", "ALC0372", "no switchover"; call row "BLACK", 4; call shows "DSPASPSSN PAYSSN", "SUSPENDED"; call refuses "ADDDEVDMNE PAY X NODEB", "ALC0372", "nothing is changed"
call check "the operator is told once", heard("NODEB does not answer") = 1, heard("NODEB does not answer"); call port "no shutdown"
call shows "DSPCLUINF", "NODEB      ACTIVE"; call shows "DSPASPSSN PAYSSN", "ACTIVE     USABLE"; call shows "DSPASPSSN PAYSSN", "out of sync  : 0"; call ok "CHGCRGPRI PAY PAYCRG"; call btotal 32; call ok "CHGCRGPRI PAY PAYCRG"
say "somebody says that the other node has failed, and it had not"
call refuses "CHGCLUNODE PAY NODEB *CHGSTS", "ALC0372", "it answers"; call port "shutdown"; call bshows "DSPCLUINF", a"   PARTITION"; call bok "CHGCLUNODE PAY" a "*CHGSTS"; call bshows "DSPCLUINF", a"   FAILED"; call bshows "DSPCRGINF PAY PAYCRG", "NODEB      *BACKUP    *PRIMARY"
call brefuses "DSPDTAARA PAYLIB/X", "CPF2110", "it is varied on by hand"; call bok "VRYCFG IASP1 *DEV *ON"; call btotal 32; call row "LOST", 100; call total 132; call brow "TRUE", 1; call port "no shutdown"; call bshows "DSPCLUINF", "NODEB      ACTIVE"
call shows "DSPCLUINF", a"   FAILED"; call refuses "DSPDTAARA PAYLIB/X", "CPF2110", "the old primary gives way"; call check "  and says what is lost", heard("only here") = 1; call bok "STRTCPIFC '10.0.10.50'"; call bok "STRCLUNOD PAY" a; call bok "CHGASPSSN PAYSSN *RESUME"
call ok "CHGCRGPRI PAY PAYCRG"; call total 33; call check "the clerk is served", clerk("10.0.10.50")
say "the current fails in the middle of a transaction"
call ok "CHGCRGPRI PAY PAYCRG"; call bok "CRTJRNRCV PAYLIB/RCV1"; call bok "CRTJRN PAYLIB/JRN PAYLIB/RCV1"; call bok "STRJRNPF PAYLIB/WAGES PAYLIB/JRN"; call bok "STRCMTCTL LCKLVL(*CHG)"; call bok "RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''HALF'', 500)')"
ignore = lab~do("twin NODEB crash"); call shows "DSPCLUINF", "NODEB      PARTITION"; call refuses "VRYCFG IASP1 *DEV *ON", "ALC0376", "no failover by itself"; call ok "CHGCLUNODE PAY NODEB *CHGSTS"; call ok "VRYCFG IASP1 *DEV *ON"; call total 33; call ok "STRTCPIFC '10.0.10.50'"
ignore = lab~do("twin NODEB on"); call ok "STRCLUNOD PAY NODEB"; call ok "CHGASPSSN PAYSSN *RESUME"; call shows "DSPASPSSN PAYSSN", "ACTIVE     USABLE"
say "the question before a failover"
c = s~cluster; c~queue = "QSYS/QSYSOPR"; c~wait = "*NOMAX"; c~agree; call ok "CHGCRGPRI PAY PAYCRG"; ignore = lab~do("twin NODEB off"); call check "CPABB02", lastText()~pos("failing over") > 0, lastText(); call refuses "DSPDTAARA PAYLIB/X", "CPF2110", "it waits"
call check "  X is no reply", reply("X") == "CPF2422"; call check "  G", reply("G") == ""; call total 33; ignore = lab~do("twin NODEB on"); call ok "STRCLUNOD PAY NODEB"; call ok "CHGASPSSN PAYSSN *RESUME"; call ok "CHGCRGPRI PAY PAYCRG"; ignore = lab~do("twin NODEB off"); call check "  C", reply("C") == ""
call shows "DSPCRGINF PAY PAYCRG", "INDOUBT"; call refuses "VRYCFG IASP1 *DEV *ON", "ALC0376", "cancelled: the device stays with NODEB"; ignore = lab~do("twin NODEB on"); call ok "STRCLUNOD PAY NODEB"; call ok "STRCRG PAY PAYCRG"; call btotal 33
c~wait = 0; c~action = "*CANCEL"; c~agree; ignore = lab~do("twin NODEB off"); call shows "DSPCRGINF PAY PAYCRG", "INDOUBT"; call check "the time was over, and FLVDFTACN said so", c~question == .nil; ignore = lab~do("twin NODEB on"); call ok "STRCLUNOD PAY NODEB"; call ok "STRCRG PAY PAYCRG"; c~queue = "*NONE"; c~wait = "*NOWAIT"; c~action = "*PROCEED"; c~agree; call ok "CHGCRGPRI PAY PAYCRG"; call total 33
say "the administrative domain"
call ok "CRTUSRPRF ANNA TEXT('Clerk')"; call refuses "ADDCADMRE PAY ADM ANNA *USRPRF", "ALC0379", "no domain"; call refuses "CRTCAD PAY ADM DMNNODL("a "NODEB) SYNCOPT(*ACTDMN)", "ALC0379", "not modelled"; call ok "CRTCAD PAY ADM DMNNODL("a "NODEB)"; call ok "ADDCADMRE PAY ADM ANNA *USRPRF"; call ok "ADDCADMRE PAY ADM QDATFMT *SYSVAL"
call refuses "ADDCADMRE PAY ADM QSECOFR *USRPRF", "ALC0379", "QSECOFR"; call refuses "ADDCADMRE PAY ADM X *JOBD", "ALC0379", "a type that is not modelled"; call shows "WRKCADMRE", "INCONSISTENT"; call ok "STRCAD PAY ADM"; call bshows "DSPUSRPRF ANNA", "Clerk"; call shows "WRKCADMRE", " CONSISTENT"
call bok "CHGUSRPRF ANNA TEXT('Chief clerk')"; call shows "WRKCADMRE", " CONSISTENT"; call shows "DSPUSRPRF ANNA", "Chief clerk"; call refuses "DLTCAD PAY ADM", "ALC0379", "active"
call ok "CHGUSRPRF ANNA STATUS(*DISABLED)"; call shows "WRKCADMRE", " CONSISTENT"; call bshows "DSPUSRPRF ANNA", "*DISABLED"; call ok "RMVCADMRE PAY ADM QDATFMT *SYSVAL"; call ok "ENDCAD PAY ADM"; call ok "DLTCAD PAY ADM"
say "who may, and the end"
call ok "CRTUSRPRF BOB"; bob = s~newJob("B", "BOB"); call check "a user without *IOSYSCFG changes nothing", \bob~do("ENDCRG PAY PAYCRG")~ok; call check "  but may look", bob~do("DSPCLUINF")~ok, bob~do("DSPCLUINF")~text; call refuses "CFGDEVASP IASP1", "ALC0040", "a command that is not here says so"
call ok "CHGCLUNODE PAY NODEB *ADDIFC NEWINTNETA('10.0.10.21')"; call refuses "CHGCLUNODE PAY NODEB *ADDIFC NEWINTNETA('10.0.10.22')", "ALC0371", "three addresses"; call ok "CHGCLUNODE PAY NODEB *RMVIFC OLDINTNETA('10.0.10.21')"
call refuses "DLTCLU PAY", "ALC0374", "it has a group"; call refuses "DLTCRG PAYCRG", "ALC0374", "active"; call refuses "CFGGEOMIR IASP1 *DELETE", "ALC0374", "  so is the mirror"; call ok "ENDCRG PAY PAYCRG"; call ok "CFGGEOMIR IASP1 *DELETE"; call ok "DLTCRG PAYCRG"; call ok "RMVCLUNODE PAY NODEB"; call brefuses "DSPCLUINF", "ALC0370", "NODEB is out"
call ok "ADDCLUNODE PAY NODE((NODEB '10.0.10.20'))"; call bshows "DSPCLUINF", "PAY"; call ok "DLTCLU PAY"; call refuses "DSPCLUINF", "ALC0370", "no cluster"; call brefuses "DSPCLUINF", "ALC0370", "there neither"; call total 33
lab~powerDown; s~powerDown; call check "nobody is left in the process", .As400Interconnect~running~items = 0; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
port: ignore = .lab~do("switch configure terminal"); ignore = .lab~do("switch interface Gi0/2"); ignore = .lab~do("switch" arg(1)); ignore = .lab~do("switch end"); return
row: call ok "RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''"arg(1)"'', "arg(2)")')"; return
brow: call bok "RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''"arg(1)"'', "arg(2)")')"; return
total: o = .j~do("RUNSQL SQL('SELECT SUM(AMOUNT) FROM PAYLIB/WAGES')"); call check "the sum here is" arg(1), o~text~makeArray("0A"x)[2] = arg(1), "line" sigl":" o~text; return
btotal: o = .lab~twins["NODEB"]~do("RUNSQL SQL('SELECT SUM(AMOUNT) FROM PAYLIB/WAGES')"); call check "the sum at NODEB is" arg(1), o~text~makeArray("0A"x)[2] = arg(1), "line" sigl":" o~text; return
clerk: do c over .lab~switch~port(1)~class~package~findClass("NetworkConnector")~allConnectors; if c~name \== "clerk-drop" then iterate; do e over c~ends; if e \== .nil then if e~kind == "endpoint" then return e~owner~ping(arg(1))~abbrev("PING OK"); end; end; return .false
heard: n = 0; do m over .s~operatorQueue~messages; if m~string~pos(arg(1)) > 0 then n += 1; end; return n
lastText: return .s~operatorQueue~messages~lastItem~string
reply: procedure
  use arg a; signal on syntax; m = .s~operatorQueue~messages~lastItem; .s~reply(m, a); return ""
syntax: return as400Caught(condition("O"))~id
bok: o = .lab~twins["NODEB"]~do(arg(1)); call check "NODEB:" arg(1), o~ok, "line" sigl":" o~text; return
bshows: o = .lab~twins["NODEB"]~do(arg(1)); call check "NODEB:" arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
brefuses: o = .lab~twins["NODEB"]~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), "line" sigl":" o~text; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, "line" sigl":" o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), "line" sigl":" o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400System.cls"
::requires "As400Session.cls"
::requires "As400Wire.cls"

/* test_platform.rex - the platform as a person and a program see it.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).   usage: rexx test_platform.rex        */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name)
root = SysTempFileName("/tmp/as400-test-??????"); src = root".src"; call SysMkDir src
s = .As400System~new(root); j = s~newJob("DSP01", "QSECOFR"); .local~j = j

say "objects: a name, a type, a library"
call ok "CRTLIB SHOP TEXT('The shop')"; call ok "CHGCURLIB SHOP"
call ok "CRTDTAARA THING *CHAR LEN(8) VALUE('abc')"; call ok "CRTDTAQ THING MAXLEN(20)"; call ok "CRTMSGQ THING"
call refuses "CRTDTAARA THING", "CPF5813", "the same name and type again"
call refuses "CALL THING", "CPF9801", "a data area is not called"
call refuses "DSPPFM THING", "CPF9801", "and not read as a file"
call shows "DSPDTAARA SHOP/THING", "*CHAR(8) 'abc'"
call refuses "DSPDTAARA NOLIB/THING", "CPF2110", "an unknown library"
call refuses "CRTDTAARA NAMETHATISTOOLONG", "CPD0078", "11 characters are no name"
call ok "CHGDTAARA (THING (2 2)) 'XY'"; call shows "DSPDTAARA THING", "'aXY'"
call refuses "CHGDTAARA THING 'much too long'", "CPF1155", "nothing is cut off silently"
call ok "CRTDTAARA COUNT *DEC LEN(5 2) VALUE(-1.25)"; call shows "DSPDTAARA COUNT", "'-1.25'"
call refuses "CHGDTAARA COUNT 1000", "CPF1155", "too many digits"
call ok "RNMOBJ THING *MSGQ OTHER"; call ok "CHKOBJ OTHER *MSGQ"; call refuses "CHKOBJ THING *MSGQ", "CPF9801", "the old name is gone"
call ok "CRTLIB SPARE"; call ok "MOVOBJ OTHER *MSGQ SPARE"; call ok "CHKOBJ SPARE/OTHER *MSGQ"

say "the library list decides"
call ok "CRTDTAARA SPARE/WHO VALUE('spare')"; call ok "CRTDTAARA SHOP/WHO VALUE('shop')"; call ok "ADDLIBLE SPARE"
call shows "DSPDTAARA WHO", "'shop'"; call ok "CHGCURLIB SPARE"; call shows "DSPDTAARA WHO", "'spare'"; call ok "CHGCURLIB SHOP"
call shows "DSPDTAARA SPARE/WHO", "'spare'"
call refuses "DLTLIB SPARE", "CPF2113", "a library that a job uses"

say "commands"
call refuses "NOSUCH", "CPD0030", "an unknown command"
call refuses "CRTLIB", "CPD0071", "without what is required"
call refuses "CRTLIB LIB(A) FOO(B)", "CPD0043", "an unknown parameter"
call refuses "CRTLIB LIB(A) 'B'", "CPD0044", "a place behind a keyword"
call refuses "SNDMSG 'x", "CPD0014", "an open quote"
call refuses "OVRDBF A B *NO C", "CPD0044", "too many places"
call ok "SNDMSG MSG('It''s (here)') TOUSR(QUSER)"
call check "a quote in a text", s~queueOf("QUSER")~messages[1]~text == "It's (here)"
call ok "CHGDTAARA *LDA 'mine'"; call shows "DSPDTAARA *LDA", "'mine'"

say "data queues"
call ok "CRTDTAQ LIFO SEQ(*LIFO)"; call ok "CRTDTAQ KEYED SEQ(*KEYED) KEYLEN(3)"
do t over .array~of("one", "two", "three"); call ok "CALL QSNDDTAQ PARM(THING SHOP '"t"')"; call ok "CALL QSNDDTAQ PARM(LIFO SHOP '"t"')"; end
call shows "CALL QRCVDTAQ PARM(THING SHOP)", "one"; call shows "CALL QRCVDTAQ PARM(LIFO SHOP)", "three"
do t over .array~of("B second", "A first", "B third", "C last"); parse var t k d; call ok "CALL QSNDDTAQ PARM(KEYED SHOP '"d"' '"k"')"; end
call shows "CALL QRCVDTAQ PARM(KEYED SHOP EQ 'B')", "second"; call shows "CALL QRCVDTAQ PARM(KEYED SHOP GE 'B')", "third"; call shows "CALL QRCVDTAQ PARM(KEYED SHOP)", "first"
call shows "CALL QRCVDTAQ PARM(KEYED SHOP LT 'B')", "(no entry)"

say "files are the database"
call put "STOCK.pf", .array~of("     A                                      UNIQUE", "     A          R STOCKR", "     A            ITEM           8A", "     A            ONHAND         5P 0", "     A            PRICE          7S 2", "     A            BIN            4B 0", "     A          K ITEM")
call put "ADDONE.rpgle", .array~of("     FSTOCK     UF   E             DISK", rpg("READ", "STOCK", , 90), rpg("DOW", "NOT *IN90"), rpg("EVAL", "ONHAND = ONHAND + 1"), rpg("UPDATE", "STOCKR"), rpg("READ", "STOCK", , 90), rpg("ENDDO"), rpg("EVAL", "*INLR = *ON"))
call put "NEW.rpgle", .array~of("     FSTOCK     O    E             DISK", rpg("EVAL", "ITEM = 'NAIL'"), rpg("EVAL", "ONHAND = -7"), rpg("EVAL", "PRICE = -0.05"), rpg("EVAL", "BIN = -300"), rpg("WRITE", "STOCKR"), rpg("EVAL", "*INLR = *ON"))
call put "GONE.rpgle", .array~of("     FSTOCK     UF   E             DISK", rpg("READ", "STOCK", , 90), rpg("DELETE", "STOCKR"), rpg("EVAL", "*INLR = *ON"))
call put "WORK.clp", .array~of("PGM", "CHKOBJ OBJ(SCRATCH) OBJTYPE(*FILE)", "MONMSG MSGID(CPF9801) EXEC(CRTPF FILE(QGPL/SCRATCH) RCDLEN(20))", "SNDPGMMSG MSG('made')", "ENDPGM")
call put "FAILS.clp", .array~of("PGM", "CALL PGM(NEW)", "SNDPGMMSG MSGID(CPF9898) MSGF(QCPFMSG) MSGDTA('No more') MSGTYPE(*ESCAPE)", "ENDPGM")
call put "TAKES.clp", .array~of("PGM PARM(&NAME &N)", "DCL VAR(&NAME) TYPE(*CHAR) LEN(5)", "DCL VAR(&N) TYPE(*DEC) LEN(5 2)", "IF COND(&N > 2) THEN(SNDPGMMSG MSG('Hello' *BCAT &NAME))", "ENDPGM")
call put "BROKEN.rpgle", .array~of(rpg("EVAL", "X = 1"), rpg("EVAL", "*INLR = *ON"))
call put "THING.savf", .array~of("x")
t = s~attach(j, src, "SHOP")~makeString("L", "0A"x)
call check "attached: a file and programs", t~countStr("is created") = 7, t
call check "  what does not compile is no object, and the line is said", t~pos("SHOP/BROKEN is NOT created") > 0 & t~pos("line BROKEN 1") > 0, t
call check "  a save file is left out, with the reason", t~pos("THING.savf is left out") > 0, t
call refuses "CALL BROKEN", "CPF9801", "it cannot be called"
call ok "RUNSQL SQL('INSERT INTO SHOP/STOCK VALUES (''BOLT'', 10, 1.50, 3), (''it''''s'', 2, 99999.99, 9999)')"
call ok "CALL ADDONE"; call ok "CALL NEW"
f = j~locate("STOCK", "*FILE"); t = ""; do r over f~rows; t = t r~makeString("L", "|"); end
call check "RPG changed and added records, SQL sees them, exactly", t == " BOLT|11|1.50|3 it's|3|99999.99|9999 NAIL|-7|-0.05|-300", t
do r over f~rows; call check "  bytes and back:" r[1], f~decode(f~encode(r))~makeString("L", "|") == r~makeString("L", "|"); end
call check "  packed, zoned and binary bytes as IBM lays them out", f~encode(f~rows[3]) == "D5C1C9D34040404000007DF0F0F0F0F0F0D5FED4", f~encode(f~rows[3])
call refuses "CALL NEW", "RPG9001", "the same key again is an error of the program"
call check "  and the table is as it was", f~rows~items = 3
call ok "CALL GONE"; call check "a deleted record", f~rows~items = 2, f~rows~items
call refuses "RUNSQL SQL('SELECT * FROM SHOP/STOCK A JOIN SPARE/X B ON A.ITEM = B.ITEM')", "CPF9801", "a file that is not there"
call ok "RUNSQL SQL('CREATE TABLE SPARE/PRICES (ITEM CHAR(8) NOT NULL, NEWPRICE DECIMAL(7,2), QTY INTEGER, PRIMARY KEY (ITEM))')"
call shows "DSPFFD SPARE/PRICES", "NEWPRICE"
call shows "RUNSQL SQL('DELETE FROM SHOP/STOCK WHERE ITEM IN (SELECT ITEM FROM SPARE/PRICES)')", "0 rows are changed"      /* the other library may be read (v0.1-dev90) */
call refuses "RUNSQL SQL('CREATE TABLE BAD (X BLOB)')", "SQL0204", "a type no program can hold"
call ok "CPYF FROMFILE(STOCK) TOFILE(SPARE/STOCK2) CRTFILE(*YES)"; call shows "DSPPFM STOCK2", "2 records"
call ok "RNMOBJ STOCK2 *FILE STOCK3"; call shows "DSPPFM SPARE/STOCK3", "2 records"
call shows "DSPOBJD STOCK3 *FILE", "(unique)"

say "programs and the platform"
call shows "CALL WORK", "made"; call ok "CHKOBJ SHOP/SCRATCH *FILE"; call ok "CALL WORK"
call ok "DLTF SCRATCH"; call ok "CRTPF QTEMP/SCRATCH RCDLEN(20)"; call ok "CALL WORK"; call refuses "CHKOBJ SHOP/SCRATCH *FILE", "CPF9801", "the program found the one in QTEMP"
call shows "CALL TAKES PARM('Tom' 3)", "Hello Tom"; call refuses "CALL TAKES PARM('Tom')", "MCH0802", "a parameter too few"
call refuses "CALL TAKES PARM('Tom' 'x')", "MCH1202", "letters for a number"
call ok "RUNSQL SQL('DELETE FROM SHOP/STOCK')"; call refuses "CALL FAILS", "CPF9898", "an escape message reaches the caller"
call check "  what was written before it stays, as without commitment control", f~rows~items = 1, f~rows~items
call ok "OVRDBF STOCK SPARE/STOCK3"; call ok "CALL ADDONE"; call shows "RUNSQL SQL('SELECT ONHAND FROM SPARE/STOCK3 WHERE ITEM = ''NAIL''')", "-6"
call check "an override: the program changed the other file", f~rows[1][2] = -7, f~rows[1][2]
call ok "DLTOVR STOCK"; call refuses "DLTOVR STOCK", "CPF9841", "it is gone"
call ok "CRTSRCPF QCLSRC"; say "  " s~attachSource(j, src"/TAKES.clp", .As400Qualified~new("SHOP/QCLSRC"))
call ok "CRTCLPGM PGM(AGAIN) SRCMBR(TAKES)"; call shows "CALL AGAIN PARM('Eve' 9)", "Hello Eve"
call ok "CRTMSGF TEXTS"; call ok "ADDMSGD USR0001 TEXTS 'Item &1 has &2 left' FMT(8 3)"; call ok "SNDUSRMSG USR0001 TEXTS 'BOLT    12 ' QUSER"; call check "a message with its data", s~queueOf("QUSER")~messages[2]~text == "Item BOLT has 12 left", s~queueOf("QUSER")~messages[2]~text

say "who may do what"
do u over .array~of("ANN", "BOB GRPPRF(CLERKS)", "EVE LMTCPB(*YES)", "CLERKS", "APPOWN"); if u~word(1) == "BOB" then iterate; call ok "CRTUSRPRF" u; end
call ok "CRTUSRPRF BOB GRPPRF(CLERKS)"; call ok "GRTOBJAUT SHOP/STOCK *FILE *PUBLIC *EXCLUDE"
ann = s~newJob("A", "ANN"); bob = s~newJob("B", "BOB"); eve = s~newJob("E", "EVE"); op = s~newJob("O", "QSYSOPR"); pg = s~newJob("P", "QPGMR")
do x over .array~of(ann, bob, eve, pg); x~userList~append(s~library("SHOP")); end
call as ann; call refuses "DSPPFM STOCK", "CPF9802", "*PUBLIC *EXCLUDE"; call refuses "CALL ADDONE", "CPF9802", "through a program too"
call refuses "GRTOBJAUT STOCK *FILE ANN *ALL", "CPF9802", "she cannot give it to herself"
call as j; call ok "GRTOBJAUT STOCK *FILE CLERKS *USE"; call as bob; call shows "DSPPFM STOCK", "1 records"
call refuses "RUNSQL SQL('DELETE FROM STOCK')", "CPF9802", "the group has *USE only"; call refuses "CALL ADDONE", "CPF9802", "a program that changes the file"
call as j; call ok "GRTOBJAUT STOCK *FILE BOB *EXCLUDE"; call as bob; call refuses "DSPPFM STOCK", "CPF9802", "his own *EXCLUDE comes before the group"
call as j; call ok "RVKOBJAUT STOCK *FILE BOB"; call ok "GRTOBJAUT STOCK *FILE CLERKS '*USE *UPD'"; call as bob; call ok "CALL ADDONE"
call as j; call ok "RUNSQL SQL('UPDATE SHOP/STOCK SET ITEM = ''SCREW''')"; call as bob
call refuses "CALL GONE", "CPF9802", "*UPD is not *DLT"; call refuses "CALL NEW", "CPF9802", "and not *ADD"
call as j; call check "  nothing was deleted", f~rows~items = 1
call ok "CRTAUTL STAFF AUT(*EXCLUDE)"; call ok "ADDAUTLE STAFF ANN *CHANGE"; call ok "GRTOBJAUT STOCK *FILE AUTL(STAFF)"; call as ann; call ok "DSPPFM STOCK"
call as pg; call refuses "DSPPFM STOCK", "CPF9802", "not on the list, and *PUBLIC is excluded"; call as j; call ok "ADDAUTLE STAFF *PUBLIC *USE"; call as pg; call refuses "DSPPFM STOCK", "CPF9802", "the public of the list counts only with *AUTL"
call as j; call ok "GRTOBJAUT STOCK *FILE *PUBLIC *AUTL"; call as pg; call ok "DSPPFM STOCK"
say "adopted authority"
call as j; call ok "CHGOBJOWN STOCK *FILE APPOWN"; call ok "ADDAUTLE STAFF *PUBLIC *EXCLUDE"; call ok "CHGOBJOWN ADDONE *PGM APPOWN"; call as pg; call refuses "CALL ADDONE", "CPF9802", "without adoption"
call as j; call ok "CHGPGM ADDONE USRPRF(*OWNER)"; call as pg; call ok "CALL ADDONE"; call refuses "DSPPFM STOCK", "CPF9802", "adoption ends with the program"
call refuses "CHGPGM ADDONE USRPRF(*USER)", "CPF9802", "he does not manage it"; call as j; call ok "GRTOBJAUT NEW *PGM QPGMR *ALL"; call as pg
call refuses "CHGPGM NEW USRPRF(*OWNER)", "CPF2292", "*ALL to a program does not lend its owner's authority"
call refuses "CHGOBJOWN NEW *PGM APPOWN", "CPF9802", "no gift to somebody whose profile he has no right to"
call refuses "CRTUSRPRF MALLORY SPCAUT(*ALLOBJ)", "CPF2292", "a programmer makes no users"
say "limited capabilities"
call as eve; call refuses "DSPLIB SHOP", "CPD0032", "at the command line"; call ok "SNDMSG 'help' QSYSOPR"; call ok "DSPMSG"
call refuses "DSPMSG QUSRSYS/ANN", "CPF9802", "another user's messages"
call as j; call ok "CHGUSRPRF EVE STATUS(*DISABLED)"; call check "a disabled profile gets no job", caught(s, "EVE") == "CPF1394"

say "batch"
call as j; call ok "SBMJOB CMD(CALL FAILS) JOB(NIGHT)"; call shows "WRKUSRJOB *ALL", "asks the operator"
call check "the job waits, and keeps its place", s~jobNamed("NIGHT")~status == "MSGW"
call ok "SBMJOB CMD(CALL WORK) JOB(LATER)"; call check "  so the next one waits", s~jobNamed("LATER")~status == "JOBQ"
call ok "SBMJOB CMD(CALL WORK) JOB(URGENT) JOBPTY(1)"; call ok "SBMJOB CMD(CALL WORK) JOB(HELD) JOBPTY(1) HOLD(*YES)"
call as ann; call refuses "SNDRPY 2 C QSYS/QSYSOPR", "CPF9802", "not everybody replies"
call as op; n = s~operatorQueue~messages~items; call shows "DSPMSG", "waits for a reply"; call refuses "SNDRPY" n "X", "CPF2422", "a wrong reply"; call ok "SNDRPY" n "D"
call check "after the reply all others ran", s~jobNamed("LATER")~status s~jobNamed("URGENT")~status s~jobNamed("HELD")~status == "OUTQ OUTQ JOBQ"
q = s~library("QGPL")~find("QPRINT", "*OUTQ")~files; order = ""; do x over q; order = order x~name; end
call check "  the dump, and the logs by priority", order~pos("QPPGMDMP QPJOBLOG QPJOBLOG QPJOBLOG") > 0, order
call check "  URGENT before LATER", q[q~items - 1]~job~pos("URGENT") > 0, q[q~items - 1]~job
call shows "DSPSPLF" q~items, "CALL WORK"; call as ann; call refuses "DSPSPLF" q~items, "CPF2292", "another user's output"
call refuses "SBMJOB CMD(NOSUCH)", "CPD0030", "a wrong command is refused at once"
call as op; call ok "RLSJOB HELD"; call check "released, it runs", s~jobNamed("HELD")~status == "OUTQ"
call ok "ENDSBS QBATCH"; call as j; call ok "SBMJOB CMD(CALL WORK) JOB(WAITS)"; call check "without its subsystem a job waits", s~jobNamed("WAITS")~status == "JOBQ"; call ok "ENDJOB WAITS"

say "over a power down"
call as j; call ok "GRTOBJAUT QSYS/CRTDTAQ *CMD *PUBLIC *EXCLUDE"
before = picture(s); rows = f~rows~items; s~powerDown
call check "QTEMP is gone from the disk", \SysIsFileDirectory(root"/QTEMP."j~number)
s = .As400System~new(root); j = s~newJob("DSP01", "QSECOFR"); .local~j = j; call ok "CHGCURLIB SHOP"
after = picture(s); call check "every object is as it was", after == before, after~substr(max(1, after~compare(before) - 80), 200) "||" before~substr(max(1, after~compare(before) - 80), 200)
call check "and the records", j~locate("STOCK", "*FILE")~rows~items = rows
call shows "DSPDTAARA COUNT", "'-1.25'"; call shows "CALL QRCVDTAQ PARM(THING SHOP)", "two"; call ok "CHKOBJ QGPL/QBATCH *SBSD"
call refuses "CHKOBJ QTEMP/SCRATCH *FILE", "CPF9801", "what was in QTEMP"
pg = s~newJob("P", "QPGMR"); pg~userList~append(s~library("SHOP")); call as pg; call refuses "CRTDTAQ X", "CPF9802", "a command that was closed stays closed"; call ok "CALL ADDONE"; call refuses "DSPPFM STOCK", "CPF9802", "adoption and authorities too"
s~powerDown; o = .stream~new(root"/SHOP.LIB/objects.txt"); t = o~charIn(1, o~chars); o~close; o~open("write replace"); o~charOut(t~left(t~length % 2)); o~close
call check "half a library file is refused, not read", broken(root) == "ALC0006"

address system "rm -rf '"root"' '"src"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0

ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; parse arg c; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
as: procedure; .local~j = arg(1); return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
put: procedure expose src; t = .stream~new(src"/"arg(1)); t~open("write replace"); do l over arg(2); t~lineOut(l); end; t~close; return
rpg: procedure                                    /* a calculation of RPG IV: operation, factor 2 (or expression), result, indicator in 75 */
  l = "     C"~left(25) || arg(1)~left(10) || arg(2)
  if arg(4, "E") then l = l~left(74) || arg(4)
  return l
picture: procedure                                /* every object with its state, but the clock and the sign-ons */
  use arg s; t = ""
  do l over s~libraries; do o over l~objects; if o~type == "*CMD" | o~attribute == "SYS" then iterate; d = o~state; t = t o~string; do k over d~allIndexes~sort; t = t k"="d[k]; end; end; end
  return t
caught: procedure; use arg s, u; signal on syntax name c1; x = s~newJob("X", u); return "none"; c1: return as400Caught(condition("O"))~id
broken: procedure; use arg r; signal on syntax name c2; x = .As400System~new(r); return "none"; c2: return as400Caught(condition("O"))~id
::requires "As400System.cls"

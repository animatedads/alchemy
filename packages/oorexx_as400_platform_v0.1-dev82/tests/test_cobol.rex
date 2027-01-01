/* test_cobol.rex - COBOL/400 on the platform: CRTCBLPGM, COPY, files of the database, and transactions of CICS as IBM writes them.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  The language itself is checked in oorexx_asm_machine, tests/test_cobol.rex. */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do f over .array~of("QLBLSRC", "QMAPSRC", "QDDSSRC"); if f == "QLBLSRC" then do; call ok "CRTLIB SHOP"; call ok "CHGCURLIB SHOP"; end; call ok "CRTSRCPF" f; end; .local~l = s~library("SHOP")
say "a program in batch, with a file"
call put "QDDSSRC", "ACCT", "     A                                      UNIQUE", "     A          R ACCTR", "     A            ID             5A", "     A            NAME          20A", "     A            BAL            7P 2", "     A          K ID"; call ok "CRTPF ACCT SRCFILE(QDDSSRC)"
do x over .array~of("10001 Smith 12.50", "10002 Jones 7"); parse var x a b c; call ok "RUNSQL SQL('INSERT INTO ACCT VALUES(''" || a"'', ''" || b"'', " || c")')"; end
call put "QLBLSRC", "ACCTFD", "       FD  ACCT-FILE.", "       01  ACCT-REC.", "           COPY DDS-ALL-FORMATS OF ACCT."
call cbl "RAISE", "ENVIRONMENT DIVISION.;INPUT-OUTPUT SECTION.;FILE-CONTROL.;SELECT ACCT-FILE ASSIGN TO DATABASE-ACCT ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC RECORD KEY IS ID.;DATA DIVISION.;FILE SECTION.;COPY ACCTFD.;WORKING-STORAGE SECTION.;01 SW PIC X VALUE 'N'.;88 EOF VALUE 'Y'.;01 N PIC 99 VALUE 0.;LINKAGE SECTION.;01 PCT PIC X(2).;01 PN REDEFINE-NOT PIC 9.",,
  "USING PCT", "OPEN I-O ACCT-FILE.;MOVE LOW-VALUES TO ID.;START ACCT-FILE KEY >= ID.;PERFORM UNTIL EOF READ ACCT-FILE NEXT AT END SET EOF TO TRUE NOT AT END ADD 1 TO N MULTIPLY 2 BY BAL REWRITE ACCT-REC END-READ END-PERFORM.;MOVE '10003' TO ID.;MOVE 'New' TO NAME.;MOVE 1 TO BAL.;WRITE ACCT-REC.;CLOSE ACCT-FILE.;DISPLAY 'accounts: ' N.;MOVE 'ok' TO PCT.;STOP RUN."
call check "a clause that is none is refused with its line", .last~pos("REDEFINE-NOT") > 0 & .last~pos("RAISE 17") > 0, .last
m = .l~find("QLBLSRC", "*FILE")~member("RAISE"); x = m~section(1); x[17] = "       01  PCT PIC X(2)."; x~delete(16); .l~find("QLBLSRC", "*FILE")~put("RAISE", x); call ok "CRTCBLPGM RAISE"; call shows "DSPOBJD RAISE *PGM", "CBL"
call shows "CALL RAISE PARM('  ')", "accounts: 02"; call shows "RUNSQL SQL('SELECT ID, BAL FROM ACCT ORDER BY ID')", "25.00"; call shows "RUNSQL SQL('SELECT COUNT(*) FROM ACCT')", "3"; call refuses "CALL RAISE PARM('  ')", "CPF9898", "the second run writes 10003 again, and nothing looks at it"
call shows "DSPJOBLOG", "WRITE of the file ACCT-FILE (ACCT) did not work"; call shows "RUNSQL SQL('SELECT BAL FROM ACCT WHERE ID = ''10001''')", "50.00"
call put "QLBLSRC", "NOCOPY", "       PROCEDURE DIVISION.", "           COPY NOWHERE."; call refuses "CRTCBLPGM NOCOPY", "ALC0385", "COPY of a member that is not there"
call cbl "LOOP", "DATA DIVISION.;WORKING-STORAGE SECTION.;01 N PIC 9.", "", "PERFORM UNTIL N = 5 CONTINUE END-PERFORM."; call ok "CRTCBLPGM LOOP"; .s~callSteps = 5000; call refuses "CALL LOOP", "ALC0003", "a loop that does not end is ended"; .s~callSteps = 5000000
say "a transaction of CICS in COBOL"
call put "QMAPSRC", "ACSET", "ACSET    DFHMSD TYPE=MAP,MODE=INOUT,LANG=COBOL,TIOAPFX=YES", "ACMAP    DFHMDI SIZE=(24,80)", "         DFHMDF POS=(1,30),LENGTH=8,INITIAL='Accounts',ATTRB=PROT", "ID       DFHMDF POS=(3,10),LENGTH=5,ATTRB=(UNPROT,IC)", "         DFHMDF POS=(3,16),LENGTH=0", "NAME     DFHMDF POS=(5,10),LENGTH=20", "MSG      DFHMDF POS=(20,1),LENGTH=40,ATTRB=(PROT,BRT)", "         DFHMSD TYPE=FINAL"
call ok "CRTCICSMAP ACSET LMAPMBR(ACSETS)"; call check "the symbolic map is COBOL", .l~find("QLBLSRC", "*FILE")~member("ACSETS")~toString~pos("02  IDI PIC X(5).") > 0, .l~find("QLBLSRC", "*FILE")~member("ACSETS")~toString
call cbl "ACPGM", "DATA DIVISION.;WORKING-STORAGE SECTION.;COPY ACSETS.;COPY DFHAID.;01 REC.;05 R-ID PIC X(5).;05 R-NAME PIC X(20).;05 R-BAL PIC S9(5)V99 COMP-3.;01 R PIC S9(8) COMP.;01 TEXT-OUT PIC X(20) VALUE 'Good bye'.;01 WS-CA PIC X(5) VALUE 'again'.;LINKAGE SECTION.;01 DFHCOMMAREA PIC X(5).", "",,
  "IF EIBCALEN = 0;EXEC CICS SEND MAP('ACMAP') MAPSET('ACSET') MAPONLY ERASE END-EXEC;ELSE;EXEC CICS RECEIVE MAP('ACMAP') MAPSET('ACSET') INTO(ACMAPI) RESP(R) END-EXEC;IF EIBAID = DFHPF3;EXEC CICS SEND TEXT FROM(TEXT-OUT) ERASE END-EXEC;EXEC CICS RETURN END-EXEC;END-IF;" ||,
  "EXEC CICS READ FILE('ACCT') INTO(REC) RIDFLD(IDI) RESP(R) END-EXEC;IF R = DFHRESP(NORMAL);MOVE R-NAME TO NAMEO;MOVE 'found' TO MSGO;ELSE;IF R = DFHRESP(NOTFND) MOVE 'missing' TO MSGO ELSE MOVE 'error' TO MSGO END-IF;END-IF;MOVE DFHBMBRY TO NAMEA;" ||,
  "EXEC CICS SEND MAP('ACMAP') MAPSET('ACSET') FROM(ACMAPO) DATAONLY END-EXEC;END-IF.;EXEC CICS RETURN TRANSID('ACCT') COMMAREA(WS-CA) END-EXEC."
call ok "CRTCBLPGM ACPGM"
call cbl "CNT", "DATA DIVISION.;WORKING-STORAGE SECTION.;01 N PIC 9 VALUE 0.;01 CA PIC X(8) VALUE 'to sub'.;01 L PIC S9(4) COMP.;01 Q PIC X(8) VALUE 'COBOL'.;01 NO-PGM PIC X(8).", "",,
  "ADD 1 TO N.;MOVE N TO CA(8:1).;EXEC CICS LINK PROGRAM('SUBC') COMMAREA(CA) END-EXEC.;EXEC CICS WRITEQ TS QUEUE(Q) FROM(CA) END-EXEC.;EXEC CICS LINK PROGRAM('NOWHERE') NOHANDLE END-EXEC.;IF EIBRESP = DFHRESP(PGMIDERR) EXEC CICS WRITEQ TS QUEUE('COBOL') FROM('no such') LENGTH(7) END-EXEC.;MOVE 8 TO L.;EXEC CICS READQ TS QUEUE(Q) INTO(CA) ITEM(1) LENGTH(L) END-EXEC.;EXEC CICS WRITEQ TS QUEUE(Q) FROM(L) END-EXEC.;EXEC CICS RETURN END-EXEC."
call ok "CRTCICSCBL CNT"
call cbl "SUBC", "DATA DIVISION.;LINKAGE SECTION.;01 DFHCOMMAREA.;05 FILLER PIC X(3).;05 WORD PIC X(3).;05 FILLER PIC X(2).", "", "IF EIBCALEN = 8 MOVE 'SUB' TO WORD.;EXEC CICS RETURN END-EXEC."; call ok "CRTCBLPGM SUBC"
call cbl "BAD1", "DATA DIVISION.;WORKING-STORAGE SECTION.;01 X PIC X.", "", "EXEC CICS READ FILE('ACCT') INTO(NOWHERE) RIDFLD(X) END-EXEC."; call refuses "CRTCBLPGM BAD1", "ALC0385", "an area that is not declared"
call cbl "BAD2", "DATA DIVISION.", "", "EXEC CICS FLY END-EXEC."; call refuses "CRTCBLPGM BAD2", "ALC0385", "no command of CICS"; call cbl "BAD3", "DATA DIVISION.", "", "EXEC CICS RETURN"; call refuses "CRTCBLPGM BAD3", "ALC0385", "END-EXEC is missing"
call ok "CRTCICSGRP SHOP ACCT"; do x over .array~of("ACCT ACPGM", "CNT CNT"); call ok "ADDCICSPCT SHOP ACCT" x~word(1) "PGMID(" || x~word(2) || ")"; end; do x over .array~of("ACPGM", "CNT", "SUBC"); call ok "ADDCICSPPT SHOP ACCT" x; end; call ok "ADDCICSPPT SHOP ACCT ACSET CICSMAP(*YES)"
call ok "ADDCICSFCT SHOP ACCT ACCT FILE(SHOP/ACCT) RECOVER(*NO)"; call ok "ADDCICSGLT SHOP ACCT SHOP ACCT"; call ok "ADDCICSSIT SHOP ACCT SHOP ACCT"; call ok "STRCICS SAMP"; .local~region = s~commands~regions["SAMP"]
.local~t = .As400Session~new(s, "T1"); ignore = .t~send("USER=QSECOFR"); ignore = .t~send("CMDLINE=CHGCURLIB SHOP"); call types "CMDLINE=STRCICSUSR SAMP", ""; call types "TRAN=acct", "Accounts"; call types "ID=10001", "Smith"; call seen "found"
call check "DFHBMBRY made the name bright", .t~job~temporary~find("QCICSDSP", "*FILE")~dds~toString~pos("DSPATR(HI)") > 0; call types "ID=99999", "missing"; call types "F3", "Good bye"
call types "TRAN=cnt", ""; call queue "COBOL", "to SUB 1|no such|", "LINK with a COMMAREA, a condition of LINK, LENGTH as a binary number"; call types "TRAN=cnt", ""; call check "each task begins with the storage as it was made", fromEbcdic(.region~storage["COBOL"][4])~strip == "to SUB 1", fromEbcdic(.region~storage["COBOL"][4])
call check "LENGTH came back as 8", .region~storage["COBOL"][3] == "0008"x, .region~storage["COBOL"][3]~c2x; call types "TRAN=cesf", "Main Menu"; call ok "ENDCICS SAMP"
call refuses "CALL ACPGM PARM('     ')", "ALC0387", "EXEC CICS outside of CICS"; call refuses "CRTCICSC X", "ALC0040", "C is not here"
s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call ok "CHGCURLIB SHOP"; call refuses "CALL ACPGM PARM('     ')", "ALC0387", "a program of COBOL after an IPL"
say "a record that another job holds"
do c over .array~of("CRTLIB HELD", "CHGCURLIB HELD", "CRTSRCPF QDDSSRC", "CRTSRCPF QLBLSRC"); call ok c; end; h = s~library("HELD"); h~find("QDDSSRC", "*FILE")~put("ACCT", .array~of("     A                                      UNIQUE", "     A          R ACCTR", "     A            ID             5A", "     A            BAL            7P 2", "     A          K ID"))
do way over .array~of("WITH", "SANS"); t = .array~new; do l over .array~of("IDENTIFICATION DIVISION.", "PROGRAM-ID. UPD.", "ENVIRONMENT DIVISION.", "INPUT-OUTPUT SECTION.", "FILE-CONTROL.", "    SELECT AF ASSIGN TO DATABASE-ACCT ORGANIZATION IS INDEXED", "        ACCESS MODE IS RANDOM RECORD KEY IS ID@.", "DATA DIVISION.", "FILE SECTION.", "FD  AF.", "01  AR.", "    COPY DDS-ALL-FORMATS OF ACCT.", "WORKING-STORAGE SECTION.", "77  FS PIC XX VALUE '--'.", "PROCEDURE DIVISION.", "P1.", "    OPEN I-O AF.", "    MOVE '00001' TO ID.", "    READ AF.", "    DISPLAY 'READ ' FS.", "    STOP RUN."); t~append("       "l~changeStr("@", word("|FILE|STATUS|IS|FS", 1 + (way == "SANS"))~changeStr("|", " "))); end; h~find("QLBLSRC", "*FILE")~put(way, t); end
do c over .array~of("CRTPF ACCT QDDSSRC", "RUNSQL SQL('INSERT INTO ACCT VALUES(''00001'', 5)')", "CRTCBLPGM WITH", "CRTCBLPGM SANS", "CRTJRNRCV R", "CRTJRN J JRNRCV(R)", "STRJRNPF FILE(ACCT) JRN(J) IMAGES(*BOTH)"); call ok c; end; call shows "CALL WITH", "READ 00"
b = s~newJob("B", "QSECOFR"); do c over .array~of("STRCMTCTL LCKLVL(*CHG)", "RUNSQL SQL('UPDATE HELD/ACCT SET BAL = 1')"); o = b~do(c); call check "  the other job:" c, o~ok, o~text; end
call shows "CALL WITH", "READ 9D"; call refuses "CALL SANS", "CPF5027", "without FILE STATUS it is an escape"; ignore = b~do("ROLLBACK"); call shows "CALL WITH", "READ 00"; call shows "CALL SANS", "READ --"
say "a program that is assembled once is fresh each time (the assembled program is kept since v0.1-dev55)"
once = .array~of("       IDENTIFICATION DIVISION.", "       PROGRAM-ID. ONCE.", "       DATA DIVISION.", "       WORKING-STORAGE SECTION.", "       01  N PIC 9(3) VALUE 1.", "       01  T PIC X(4) VALUE 'NEW '.", "       PROCEDURE DIVISION.", "           ADD 1 TO N.", "           DISPLAY T N.", "           MOVE 'OLD ' TO T.", "           STOP RUN."); h~find("QLBLSRC", "*FILE")~put("ONCE", once)
call ok "CRTCBLPGM ONCE"; do i = 1 to 3; call shows "CALL ONCE", "NEW 002"; end
other = .As400System~new(SysTempFileName("/tmp/as400-test-??????")); oj = other~newJob("H", "QSECOFR"); do c over .array~of("CRTLIB SHOP", "CHGCURLIB SHOP", "CRTSRCPF QLBLSRC"); ignore = oj~do(c); end
other~library("SHOP")~find("QLBLSRC", "*FILE")~put("ONCE", once); ignore = oj~do("CRTCBLPGM ONCE"); o = oj~do("CALL ONCE"); call check "another system with the same source", o~text~pos("NEW 002") > 0, o~text; r = other~root; other~powerDown; address system "rm -rf '"r"'"
s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
put: a = arg(3, "A"); .l~find(arg(1), "*FILE")~put(arg(2), a); return
cbl: m = .array~of("       IDENTIFICATION DIVISION.", "       PROGRAM-ID." arg(1)"."); do x over arg(2)~makeArray(";"); call fold m, x, 7 + 4 * (x~word(1)~datatype("W") & x~word(1) > 1 | x~word(1) == "SELECT" | x~word(1) == "COPY" & arg(1) \== "RAISE"); end
  m~append("       PROCEDURE DIVISION" || copies(" "arg(3), arg(3) \== "")"."); m~append("       MAIN-PARA."); do x over arg(4)~makeArray(";"); call fold m, x, 11; end; .l~find("QLBLSRC", "*FILE")~put(arg(1), m); o = .j~do("CRTCBLPGM" arg(1)); .local~last = o~text; return
fold: procedure
  use arg m, x, indent; x = x~strip; do while x~length > 60; p = 0; q = .false; do i = 1 to 60; c = x~subchar(i); if c == "'" then q = \q; if c == " " & \q then p = i; end; if p = 0 then leave; m~append(copies(" ", indent) || x~left(p - 1)); x = x~substr(p + 1)~strip("L"); end; m~append(copies(" ", indent) || x); return
types: why = .t~send(arg(1)); w = .t~screen~toString~translate(" ", "00"x); call check arg(1) "->" arg(2), why == "" & (arg(2) == "" | w~pos(arg(2)) > 0), "line" sigl":" why || "0A"x || shortly(w); return
seen: w = .t~screen~toString; call check "  and" arg(1), w~pos(arg(1)) > 0, shortly(w); return
shortly: procedure
  use arg w; out = ""; do x over w~makeArray; if x~strip \== "" then out = out || x~strip("T") || "0A"x; end; return out
queue: q = .region~storage[arg(1)]; w = ""; if q \== .nil then do x over q; w = w"|"fromEbcdic(x~translate("40"x, "00"x))~strip; end; call check arg(3), w~substr(2)~abbrev(arg(2)) & q~items = 3, "line" sigl":" w; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, "line" sigl":" o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), "line" sigl":" o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400System.cls"
::requires "As400Session.cls"

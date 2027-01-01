/* test_s36.rex - the System/36 environment.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * "Ref 3-49" and the like: an example with its result as IBM's System/36 Environment Reference SC41-4731-00 gives it on that page. */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); src = root".src"; call SysMkDir src; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
say "nobody meets it who does not ask"
call check "no library before", s~library("QS36F") == .nil & s~library("#LIBRARY") == .nil
call refuses "// SWITCH 1XXXXXXX", "CPD0078", "OCL without the environment is no command"
call says "DSPS36", "not started", "DSPS36"
call refuses "CRTS36RPG X", "ALC0040", "a command of IBM's environment that is not here says so"
call ok "CRTSRCPF QS36PRC"
say "values in statements"
call proc "P1", "// * '?2? WAS DELETED'", "// * '?3'FILEA'? ?3?'", "// * '?4T'TEMP'?:?4?:'", "// * '?1F'NEW'? ?1?'", "// * '?C2? ?C'?USER?'? ?C5?'", "// * '?1'?2?'? ?5'?2?'? ?5?'"
call shows "STRS36PRC P1 PARM('A,FILEX')", "FILEX WAS DELETED|FILEA FILEA|TEMP::|NEW NEW|005 007 000|NEW FILEX FILEX", "Ref 3-8 to 3-13, 3-25"
call proc "P2", "// * '?PROC? ?CLIB? ?FLIB? ?SFLIB? ?CD? ?DATEFMT?'", "P3 X", "// * '?DATE?'", "* '?1R?' in a comment", "// * 'why? really?'"
call proc "P3", "// * '?PROC? ?1?'"
.j~date = "830214"; call shows "STRS36PRC P2", "P2 QGPL QS36F QS36F 0000 MDY|P2 X|021483|why? really?", "Ref 3-16, 3-22"
call proc "P4", "// * '?1?/?2?/ ?C1? ?C3?'"
call shows "STRS36PRC P4 PARM('''June 17, 1985'',,Mary''s words')", "June 17, 1985// 013 006", "Ref 5-2: 13 and 6 characters"
call proc "P5", "// * '?1R?'"; call shows "STRS36PRC P5 PARM(HERE)", "HERE", "a required parameter that is there"
call refuses "STRS36PRC P5", "ALC0364", "a missing one cannot be asked for"
call proc "P6", "// * '?WS?'"; call refuses "STRS36PRC P6", "ALC0360", "?WS?"
call proc "P7", "// * '?1X?'"; call refuses "STRS36PRC P7", "ALC0361", "no expression"
say "EVALUATE"
call sum "P1=123 P2=00456 P3=''", "123/456/", "Ref 3-48, 1"
call sum "P1,5=123", "00123//", "Ref 3-48, 2"
call sum "P1='EXAMPLE DATA'", "EXAMPLE DATA//", "Ref 3-48, 3"
call sum "P3,2=12345", "//45", "Ref 3-47"
call sum "P1,2=-12-1 P2,4=-13", "13/-013/", "Ref 3-48: no room for the sign"
call sum "P1=-4+-5", "-9//", "Ref 3-49"
call sum "P1=17/5 P2=17-(?1?*5)", "3/2/", "Ref 3-49: a later one sees an earlier one"
call sum "P1=123+123 P2=0001+2-4", "246/-1/", "Ref 3-50, 1"
call sum "P1=3 P2=7 P3=4+?1?*?2?", "3/7/25", "Ref 3-50, 4"
call sum "P1=5 P2=3*(?1?+5)", "5/30/", "Ref 3-50, 5"
call sum "?3'MYLIB'? ?2'PROC'? (EVERYTHING IS FINE)", "/PROC/MYLIB", "Ref 3-51"
call sum "P1=-7/2", "-3//", "a remainder is dropped"
call proc "P8", "// EVALUATE P1=1/0"; call refuses "STRS36PRC P8", "ALC0361", "division by zero"
call proc "P8", "// EVALUATE P1=999999999999999+1"; call refuses "STRS36PRC P8", "ALC0361", "more than 15 digits"
call proc "P9", "// EVALUATE CD=1008", "// IF ?CD?=1008 * 'ERROR'"; call shows "STRS36PRC P9", "ERROR", "Ref 3-51: the return code"
say "conditions"
call cond "ABCD='ABC '", "no", "Ref 3-40"; call cond "ABC='ABC '", "yes", "padded"; call cond "13=1", "no", "Ref 3-40"; call cond "007=7", "yes", "numbers"; call cond "'007'=7", "no", "in apostrophes: characters"
call cond "-0=0", "yes", "Ref 3-40"; call cond "-3>-5", "yes", "signed"; call cond "9>10", "no", "numbers"; call cond "'9'>10", "yes", "characters"; call cond "A>1", "no", "EBCDIC: letters before digits"; call cond "?1?/", "yes", "Ref 3-41: no value"
call cond "SWITCH-XXXXXXXX", "yes", "switches"; call cond "SWITCH3-1", "no", "a switch"; call cond "JOBQ-NO", "yes", "JOBQ"; call cond "FILELIBL-NO", "yes", "FILELIBL: Prog 3-5"; call cond "DATAF1-QGPL", "yes", "a library"; call cond "DATAF1-'QS,ALL'", "yes", "the beginning of a name"; call cond "DATAF1-NOFILE", "no", "no file"
call cond "PROC-'P1,QGPL'", "yes", "PROC"; call cond "PROC-P1", "no", "PROC without a library is #LIBRARY"
do x over .array~of("ACTIVE-P1", "BLOCKS-150", "SECURITY-ACTIVE"); call proc "C", "// IF" x "* 'YES'"; call refuses "STRS36PRC C", "ALC0360", x; end
call proc "C", "// IF NONSENSE * 'YES'"; call refuses "STRS36PRC C", "ALC0361", "no condition"
call proc "E1", "// IF ?1?= * 'DAILY'", "// ELSE IF ?1?=YEAREND * 'YEAREND'", "// ELSE * 'WEEKLY'", "// ELSE * 'NEVER'"
call shows "STRS36PRC E1", "DAILY", "Ref 3-43"; call shows "STRS36PRC E1 PARM(YEAREND)", "YEAREND", "Ref 3-43"; call shows "STRS36PRC E1 PARM(X)", "WEEKLY", "Ref 3-43"
call proc "E2", "// IF SWITCH1-1 IF SWITCH2-1 * 'A'", "// ELSE * 'B'", "// * 'C'", "// ELSE * 'NEVER'"
.j~switches = "10000000"; call shows "STRS36PRC E2", "B|C", "Ref 3-44"; .j~switches = "11000000"; call shows "STRS36PRC E2", "A|C", "Ref 3-44"; .j~switches = "00000000"
call proc "E3", "// IFF ?1?=EMPLOY I+", "     FF ?1?=MANAG * '?1?'   ", "// ELSE * 'KNOWN'"; call shows "STRS36PRC E3 PARM(OTHER)", "OTHER", "Ref 2-7: a line goes on inside of a word"; call shows "STRS36PRC E3 PARM(MANAG)", "KNOWN", "Ref 2-7"
say "branches, levels, ends"
call proc "G1", "// GOTO A", "// * 'SKIPPED'", "// TAG B", "// * 'B'", "// RETURN", "// TAG A  a comment", "// * 'A'", "// GOTO B (BACK)"; call shows "STRS36PRC G1", "A|B", "Ref 3-52: behind it, then from the first statement"
call proc "G2", "// GOTO NOWHERE"; call refuses "STRS36PRC G2", "ALC0361", "no TAG"
call proc "G3", "// TAG A", "// GOTO A"; s~callSeconds = 2; call refuses "STRS36PRC G3", "ALC0003", "a loop that never ends is ended"; s~callSeconds = 0
call proc "R1", "R2 A,B", "// * '?1?-?2?'", "// EVALUATE P1=X", "R3 *ALL", "// * '?1?-?2?'"; call proc "R2", "// EVALUATE P1=FILEA P2=INPUT", "// RETURN *ALL", "// * 'NEVER'"; call proc "R3", "// * 'R3 ?1? ?2?'", "// EVALUATE P1=LOST"
call shows "STRS36PRC R1", "FILEA-INPUT|R3 X INPUT|X-INPUT", "Ref 3-56, 5-51: *ALL both ways, and nothing without it"
call proc "R4", "// RESET R3 1,2", "// * 'NEVER'"; call proc "R5", "R4", "// * 'NEVER'"; call shows "STRS36PRC R5", "R3 1 2", "Ref 3-54: nobody comes back"
call proc "R6", "// INCLUDE R3 4,5", "// R3 6,7", "// IF 1=1 R3 8,9"; call shows "STRS36PRC R6", "R3 4 5|R3 6 7|R3 8 9", "Ref 5-50: the forms of a call"
call proc "K1", "// * 'ONE'", "K2", "// * 'NEVER'"; call proc "K2", "* a comment", "", "// CANCEL"; call refuses "STRS36PRC K1", "ALC0365", "CANCEL ends all of them"
o = .j~do("STRS36PRC K1"); call check "the message says where", o~message~text~pos("(procedure K2 of QGPL, line 3: // CANCEL)") > 0, o~text; call check "what it said before is there", o~lines[1] == "ONE", o~text
call proc "K3", "K3"; call refuses "STRS36PRC K3", "ALC0368", "255 levels"
call proc "K4", "NOSUCH A,B"; call refuses "STRS36PRC K4", "ALC0362", "no such procedure"
do x over .array~of("PRINTER NAME-P,DEVICE-P1", "PROMPT MEMBER-A,FORMAT-B", "MEMBER USER1-X", "JOBQ X", "PAUSE 'HERE'", "** 'OPERATOR'", "WAIT X", "EVOKE X"); call proc "N", "// IF 1=1" x; call refuses "STRS36PRC N", "ALC0360", "//" x "is refused, not passed over"; end
say "*LDA and switches"
call proc "L1", "// LOCAL OFFSET-18,DATA-'PAYROLL'", "// LOCAL OFFSET-1,DATA-'IT''S A'", "// * '?L'18,7'?:?L'5,13'?:'", "// LOCAL DATA-'?PROC?',BLANK-8", "// * '?L'1,8'?:?L'500,13'?:'", "// LOCAL OFFSET-3,", "//       BLANK-*ALL       and a comment", "// * '?L'1,512'?:'"
call shows "STRS36PRC L1", "PAYROLL: A:|L1::|L1:", "Ref 5-58, 5-4: over two lines"; .j~localData~value = "KEPT"
call proc "L3", "// LOCAL DATA-'?1?'"; call refuses "STRS36PRC L3 PARM('O''BRIEN')", "ALC0361", "a value with an apostrophe is not cut off without a word"; call ok "STRS36PRC L3 PARM('O''''BRIEN')"; call check "written twice it is right", .j~localData~value(1, 8) == "O'BRIEN "; .j~localData~value = "KEPT"
call proc "L2", "// LOCAL OFFSET-510,DATA-'FOUR'"; call refuses "STRS36PRC L2", "ALC0361", "512 characters"; call check "STRS36PRC does not blank it (Prog 2-2)", .j~localData~value(1, 4) == "KEPT"
call proc "S1", "// SWITCH 01100111", "// SWITCH 1X0110XX", "// IF SWITCH-11011011 * 'RIGHT'"; call shows "STRS36PRC S1", "RIGHT", "Ref 5-98"
call proc "S2", "// SWITCH 111"; call refuses "STRS36PRC S2", "ALC0361", "eight of them"; .j~switches = "00000000"
say "files and programs"
call ok "CRTPF FILE(QS36F/CUSTMAST) RCDLEN(32)"; call ok "CRTPF FILE(QGPL/OTHERF) RCDLEN(32)"
call ok "RUNSQL SQL('INSERT INTO QS36F/CUSTMAST VALUES (''AFIRST 00010'')')"; call ok "RUNSQL SQL('INSERT INTO QS36F/CUSTMAST VALUES (''BREMARK'')')"; call ok "RUNSQL SQL('INSERT INTO QS36F/CUSTMAST VALUES (''ASECOND00032'')')"
call program "LIST", "     FCUST    IP  F      32            DISK", "     FQPRINT  O   F     132            PRINTER", i(1, "A"), i(2, 7, "NAME"), i(8, 12, "0AMT"), i(2, "B"), i(2, 7, "NOTE"),,
 "     C   01      AMT       ADD  TOT       TOT     70", "     OQPRINT  D  1     01", "     O                         NAME      10", "     O                         AMT   Z   20", "     O        D  1     02", "     O                         NOTE      10", "     O        T  1     LR", "     O                         TOT   Z   20"
call program "ADDS", "     FCUST    O   F      32            DISK                      A", "     C                     EXCPT", "     C                     SETON                     LR", "     OCUST    EADD", "     O                                    1 'A'", "     O                                    7 'NEW   '", "     O                                   12 '00005'"
call program "OVER", "     FCUST    O   F      32            DISK", "     C                     EXCPT", "     C                     SETON                     LR", "     OCUST    E", "     O                                    1 'A'"
call proc "RUNLIST", "// LOAD LIST", "// FILE NAME-CUST,LABEL-?1'CUSTMAST'?,DISP-SHR", "// RUN", "// * 'DONE ?F'A,CUSTMAST'? ?CD?'"
o = .j~do("STRS36PRC RUNLIST"); call check "a flat file with two record types, by OCL", o~ok, o~text; t = spool()~lines~makeString; call check "its report", t~pos("FIRST") > 0 & t~pos("REMARK") > 0 & t~pos("42") > 0, t; call check "and the next statement", o~text~pos("DONE 00000003 0000") > 0, o~text
call check "no override is left", .j~overrides~items = 0; call check "no lock is left", s~locks~of(s~library("QS36F")~find("CUSTMAST", "*FILE"))~items = 0; call check "nothing is left on the library list", \.j~libraryList~hasItem(s~library("QS36F"))
call proc "RUNADD", "// LOAD ADDS", "// FILE NAME-CUST,LABEL-CUSTMAST,DISP-SHR", "// RUN"; call ok "STRS36PRC RUNADD"; call says "DSPPFM QS36F/CUSTMAST", "4 records", "a program adds"
call proc "RUNOVER", "// LOAD OVER", "// FILE NAME-CUST,LABEL-CUSTMAST", "// RUN"; call refuses "STRS36PRC RUNOVER", "ALC0367", "writing from the beginning of a file with records"; call says "DSPPFM QS36F/CUSTMAST", "4 records", "nothing was written"; call check "and no lock is left", s~locks~of(s~library("QS36F")~find("CUSTMAST", "*FILE"))~items = 0
call ok "CRTPF FILE(QS36F/NEWF) RCDLEN(32)"; call proc "RUNOVER", "// LOAD OVER", "// FILE NAME-CUST,LABEL-NEWF", "// RUN"; call ok "STRS36PRC RUNOVER"; call says "DSPPFM QS36F/NEWF", "1 records", "into an empty one"
call bad "// FILE NAME-CUST,LABEL-CUSTMAST,DISP-SHRRM", "ADDS", "ALC0367", "a program that writes, and DISP says that it reads"
call bad "// FILE NAME-CUST,LABEL-OTHERF", "LIST", "ALC0363", "the library list is not searched for files (Prog 3-5)"
call bad "// FILE NAME-CUST,LABEL-NOFILE", "LIST", "ALC0363", "no such file"; call bad "* nothing", "LIST", "ALC0363", "a file of the program without a FILE statement"
do x over .array~of("DISP-OLD", "DISP-NEW", "RETAIN-S", "RETAIN-J", "UNIT-I1", "DATE-010183", "WAIT-NO", "DUPKEYS-YES"); call bad "// FILE NAME-CUST,LABEL-CUSTMAST," || x, "LIST", "ALC0360", x; end
call bad "// FILE NAME-CUST,LABEL-CUSTMAST,"'0A'x"* a comment"'0A'x"//      DISP-SHR", "LIST", "ALC0361", "a comma, and the statement does not go on"
call bad "// FILE NAME-CUST,LABLE-CUSTMAST", "LIST", "ALC0361", "a keyword that is no keyword"
call proc "FL", "// FILELIB LIBL-YES", "// LOAD LIST", "// FILE NAME-CUST,LABEL-OTHERF", "// RUN", "// FILELIB NAME-QGPL,LIBL-NO", "// * '?FLIB?'"; call shows "STRS36PRC FL", "QGPL", "FILELIB", .true
call proc "JY", "// FILE NAME-CUST,LABEL-CUSTMAST,DISP-SHR,JOB-YES", "// LOAD LIST", "// RUN", "// LOAD LIST", "// RUN"; n = q()~files~items; call ok "STRS36PRC JY"; call check "JOB-YES: one FILE for two steps (Ref 5-30)", q()~files~items = n + 2
call proc "JN", "// FILE NAME-CUST,LABEL-CUSTMAST", "// LOAD LIST", "// RUN", "// LOAD LIST", "// RUN"; call refuses "STRS36PRC JN", "ALC0363", "without it, for the next step only"
call proc "HALF", "// LOAD LIST"; call refuses "STRS36PRC HALF", "ALC0361", "LOAD without RUN"; call proc "HALF", "// LOAD $MAINT"; call says "STRS36PRC HALF", "utility programs", "$MAINT"
other = s~newJob("OTHER", "QSECOFR"); f = s~library("QS36F")~find("CUSTMAST", "*FILE"); s~locks~take(other, f, "*SHRUPD", "ALCOBJ"); call bad "// FILE NAME-CUST,LABEL-CUSTMAST", "LIST", "CPF3202", "without DISP nobody else has the file"; call proc "SH", "// LOAD LIST", "// FILE NAME-CUST,LABEL-CUSTMAST,DISP-SHR", "// RUN"; call ok "STRS36PRC SH"; ignore = s~locks~give(other, f, "*SHRUPD", "ALCOBJ")
call program "FAILS", "     C                     MOVE '5'       A       1", "     C                     Z-ADD0         Z       10", "     C           5         DIV  Z         B       10", "     C                     SETON                     LR"
call proc "F1", "// LOAD FAILS", "// RUN", "// * 'NEVER'"; o = .j~do("STRS36PRC F1"); call check "a program that fails ends the procedure", \o~ok & o~text~pos("NEVER") = 0 & o~text~pos("line 2: // RUN") > 0, o~text; call check "and the job is free again", \.j~s36~busy; call shows "STRS36PRC P3 PARM(Y)", "P3 Y", "for the next one"
say "a CL command in a procedure"
call proc "CL1", "CRTDTAARA DTAARA(?1?) TYPE(*CHAR) LEN(10) VALUE('small')", "// IF 1=1 DSPDTAARA ?1?", "A:DLTDTAARA ?1?"; call says "STRS36PRC CL1 PARM(ZONE)", "'small", "CL"; call check "a label", s~library("QGPL")~find("ZONE", "*DTAARA") == .nil
call proc "CL2", "DLTDTAARA NOTHERE", "// * 'NEVER'"; call refuses "STRS36PRC CL2", "CPF9801", "one that fails ends it"; call proc "CL3", "// RUN400 CMD-'DSPLIB LIB(QS36F)'"; call says "STRS36PRC CL3", "CUSTMAST", "RUN400"; call proc "CL4", "ENDS36"; call refuses "STRS36PRC CL4", "ALC0366", "ENDS36 in a procedure"
say "libraries"
call ok "CRTLIB PAY"; call ok "CRTSRCPF PAY/QS36PRC"; s~library("PAY")~find("QS36PRC", "*FILE")~put("WHERE", .array~of("// * 'IN PAY ?CLIB? ?SLIB?'")); call proc "WHERE", "// * 'IN QGPL ?CLIB?'"
call proc "LB", "WHERE", "WHERE,PAY", "// LIBRARY NAME-PAY", "WHERE", "// * '?CLIB?'"; call shows "STRS36PRC LB", "IN QGPL QGPL|IN PAY QGPL QGPL|IN PAY PAY QGPL|PAY", "Ref 5-51, 5-54"; call check "the current library is what it was", .j~currentLibrary~name == "QGPL"
call shows "STRS36PRC WHERE CURLIB(PAY)", "IN PAY PAY QGPL", "CURLIB, for the procedure only"; call check "and back", .j~currentLibrary~name == "QGPL"
call proc "LS", "// LIBRARY NAME-PAY,SESSION-YES", "// * '?CLIB?'"; call shows "STRS36PRC LS", "QGPL", "Ref 5-55: SESSION-YES when the job is over"; call check "now", .j~currentLibrary~name == "PAY"; call ok "CHGCURLIB QGPL"
s~library("#LIBRARY")~add(.As400SourceFile~new("QS36PRC")); s~library("#LIBRARY")~find("QS36PRC", "*FILE")~put("SYSPROC", .array~of("// * 'FROM #LIBRARY'")); call shows "STRS36PRC SYSPROC", "FROM #LIBRARY", "#LIBRARY"
say "STRS36: at the command line"
call ok "STRS36"; call check "the *LDA is blank (Prog 2-2)", .j~localData~value = ""; call refuses "STRS36", "ALC0366", "twice"; call shows "P3 TYPED", "P3 TYPED", "a procedure by its name", .true; call says "DSPLIBL", "QS36F", "a command as ever"; call refuses "NOSUCH X", "CPD0030", "neither the one nor the other"
call ok "// SWITCH XXXXXXX1"; call check "kept from line to line", .j~switches == "00000001"; call ok "// LOAD LIST"; call ok "// FILE NAME-CUST,LABEL-CUSTMAST,DISP-SHR"; n = q()~files~items; call ok "// RUN"; call check "a step line by line", q()~files~items = n + 1
call refuses "// IF 1=1 * 'X'", "ALC0361", "IF is for procedures"; call ok "// LIBRARY NAME-PAY"; call shows "WHERE", "IN PAY PAY PAY", "the library of the session", .true; call ok "// LIBRARY NAME-QGPL"
call ok "// FILELIB NAME-QGPL"; call says "DSPS36", "QGPL", "DSPS36"; call check "the files library left the list", \.j~libraryList~hasItem(s~library("QS36F")); call ok "ENDS36"; call check "all of it is gone", \.j~libraryList~hasItem(s~library("#LIBRARY")); call refuses "ENDS36", "ALC0366", "not started"
say "LR off"
call program "STAYS", "     C                     ADD  1         N       30", "     C           N         DSPLY", "     C                     RETRN"; call says "CALL STAYS", "1", "native: it stays"; call says "CALL STAYS", "2", "native: it went on"
call proc "ST", "// LOAD STAYS", "// RUN"; o = .j~do("STRS36PRC ST"); call check "a step begins anew", o~text~pos("2") = 0 & o~text~pos("3") = 0 & o~ok, o~text; call check "and its program does not stay", .j~activePrograms~items = 0
say "a program that waits at its screen"
call attachFile "examples/DISPLAY/ATTD.dspf"; call attachFile "examples/DISPLAY/ATTP.rpgle"
call proc "SCR", "// LOAD ATTP", "// RUN", "// SWITCH 1XXXXXXX", "// LOAD ATTP", "// RUN", "// SWITCH X1XXXXXX"
x = .As400Session~new(s); ignore = x~send("USER=QSECOFR; ENTER"); k = x~job; ignore = x~send("CMDLINE=STRS36PRC SCR; ENTER"); call check "it waits", x~state == "PROGRAM" & k~switches == "00000000", x~text
call leaveProgram x; call check "the procedure went on to the next one", x~state == "PROGRAM" & k~switches == "10000000" & k~s36~busy, x~state k~switches x~text
call leaveProgram x; call check "and to its end", x~state == "COMMAND" & k~switches == "11000000" & \k~s36~busy, x~state k~switches x~text
k~switches = "00000000"; ignore = x~send("CMDLINE=STRS36PRC SCR; ENTER"); ignore = x~send("SYSREQ 2"); call check "ended from outside: the rest is not done", x~state == "COMMAND" & k~switches == "00000000" & \k~s36~busy, x~state k~switches x~text; x~hangUp
say "in batch"
call proc "B1", "// IF JOBQ-YES * 'IN BATCH ?L'1,4'?'", "// IF SWITCH5-1 LOCAL DATA-'X'", "// LOAD LIST", "// FILE NAME-CUST,LABEL-CUSTMAST", "// RUN"; .j~localData~value = "COPY"; .j~switches = "00001000"
n = q()~files~items; call ok "SBMJOB CMD(STRS36PRC PRC(B1)) JOB(NIGHT)"; call check "it ran, with a copy of *LDA and switches", s~operatorQueue~messages~lastItem~text == "IN BATCH COPY" & q()~files~items = n + 2, s~operatorQueue~messages~lastItem~text q()~files~items - n; call check "and the original is as it was", .j~localData~value(1, 4) == "COPY"
call ok "SBMJOB CMD(STRS36PRC PRC(F1)) JOB(BADNIGHT)"; m = s~operatorQueue~messages; call check "a program that fails asks the operator", m~lastItem~type == "*INQ", m~lastItem~string; b = m~lastItem~job; call ok "SNDRPY MSGNBR("m~items") RPY(C)"; call check "C ends the procedure, too", b~status == "OUTQ" & \b~s36~busy, b~status
say "who may what"
call ok "CRTUSRPRF USRPRF(CLERK) LMTCPB(*YES)"; c = s~newJob("CLERK", "CLERK"); c~s36 = .As400S36~new(c); c~s36~enter; o = c~do("// SWITCH 11111111"); call check "limited capabilities: no OCL at the command line", o~text~pos("CPD0032") > 0 & c~switches == "00000000", o~text; o = c~do("P1"); call check "and no procedure", o~text~pos("CPD0032") > 0, o~text
call ok "GRTOBJAUT OBJ(QGPL/LIST) OBJTYPE(*PGM) USER(CLERK) AUT(*EXCLUDE)"; o = s~newJob("CLERK2", "CLERK")~do("STRS36PRC SH"); call check "a program that he may not use", \o~ok, o~text
say "over a power down"
s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call shows "STRS36PRC RUNLIST", "DONE 00000004 0000", "procedures, programs and files are there", .true
s~powerDown; say; say .checks "checks," .bad "failed"; call cleanUp root; call cleanUp src; exit .bad > 0

/* ---- */
proc: a = .array~new; do i_ = 2 to arg(); if arg(i_)~isA(.array) then a~appendAll(arg(i_)); else a~append(arg(i_)); end; .s~library("QGPL")~find("QS36PRC", "*FILE")~put(arg(1), a); return
program: f_ = .stream~new(src"/"arg(1)".rpg"); f_~open("write replace"); do i_ = 2 to arg(); do l_ over arg(i_)~makeArray("0A"x); f_~lineOut(l_); end; end; f_~close; call attachFile src"/"arg(1)".rpg"; return
attachFile: o = .s~attach(.j, arg(1), "QGPL"); call check arg(1), o~toString~pos("NOT created") = 0, o~toString; return
i: if arg() = 2 then return "     ICUST    "word("AA BB", arg(1))"  "arg(1)~right(2, "0")"   1 C"arg(2); d_ = " "; n_ = arg(3); if n_~datatype("M") = 0 & n_~left(1) == "0" then do; d_ = "0"; n_ = n_~substr(2); end; return "     I"~left(43) || arg(1)~right(4) || arg(2)~right(4) || d_ || n_
sum: call proc "V", "// EVALUATE" arg(1), "// * '?1?/?2?/?3?'"; call shows "STRS36PRC V", arg(2), arg(3); return
cond: call proc "C", "// IF" arg(1) "* 'yes'", "// ELSE * 'no'"; call shows "STRS36PRC C", arg(2), "IF" arg(1)":" arg(3); return
bad: call proc "BAD", "// LOAD" arg(2), arg(1)~makeArray("0A"x), "// RUN"; call refuses "STRS36PRC BAD", arg(3), arg(4); return
shows: o = .j~do(arg(1)); t_ = ""; do l_ over o~lines; if l_~pos("Spooled file") = 0 then t_ = t_"|"l_; end; t_ = t_~substr(2); if arg(4) == .true | arg(4) == 1 then g_ = t_~pos(arg(2)) > 0; else g_ = t_ == arg(2); call check arg(3), g_ & o~ok, o~text; return
q: return .s~library("QGPL")~find("QPRINT", "*OUTQ")
spool: return q()~files~lastItem
leaveProgram: ignore = arg(1)~send("F3"); return
says: o = .j~do(arg(1)); call check arg(3), o~text~pos(arg(2)) > 0, o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
cleanUp: procedure
  use arg r; if r~left(15) \== "/tmp/as400-test" then return
  call SysFileTree r"/*", "F.", "FOS"; do i = 1 to f.0; call SysFileDelete f.i; end; call SysFileTree r"/*", "D.", "DOS"; do i = d.0 to 1 by -1; call SysRmDir d.i; end; call SysRmDir r; return
::requires "As400System.cls"
::requires "As400Session.cls"

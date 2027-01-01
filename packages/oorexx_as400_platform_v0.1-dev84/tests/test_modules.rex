/* test_modules.rex - *MODULE, CRTRPGMOD, CRTPGM.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call ok "CRTSRCPF QRPGLESRC"
say "two modules, one program"
call src "UTIL", "**FREE", "CTL-OPT NOMAIN;", "// rules", "DCL-PROC twice EXPORT;", "  DCL-PI *N INT(10);", "    n INT(10) CONST;", "  END-PI;", "  RETURN n * 2;", "END-PROC;", "DCL-PROC hidden;", "  DCL-PI *N INT(10);", "  END-PI;", "  RETURN 1;", "END-PROC;"
call src "MAIN", "**FREE", "DCL-PR twice INT(10) EXTPROC('TWICE');", "  n INT(10) CONST;", "END-PR;", "DCL-S a INT(10);", "a = twice(21);", "DSPLY a;", "*INLR = *ON;"
call ok "CRTRPGMOD UTIL TEXT('Rules')"; call ok "CRTRPGMOD MAIN"; call shows "DSPMOD UTIL", "Exports  . . : TWICE", "exports"; call shows "DSPMOD UTIL", "entry : *NO", "no entry"; call shows "DSPMOD MAIN", "Imports  . . : TWICE", "imports"; call shows "DSPMOD MAIN", "entry : *YES", "entry"
call ok "CRTPGM APP MODULE(MAIN UTIL)"; call shows "CALL APP", "42", "bound, it runs"; call ok "CRTPGM APP MODULE(QGPL/UTIL QGPL/MAIN)"; call shows "CALL APP", "42", "the entry module is found, whatever the order"; call ok "DLTMOD UTIL"; call shows "CALL APP", "42", "the program does not need its modules"
call src "SOLO", "**FREE", "DSPLY 7;", "RETURN;"; call ok "CRTRPGMOD SOLO"; call ok "CRTPGM SOLO"; call shows "CALL SOLO", "7", "MODULE(*PGM)"
say "what is refused"
call refuses "CRTPGM APP MODULE(MAIN)", "CPD5D02", "a symbol that nobody brings"; call refuses "CRTPGM APP MODULE(MAIN NOPE)", "CPF9801", "no such module"; call ok "CRTRPGMOD UTIL"; call refuses "CRTPGM APP MODULE(UTIL)", "CPF3CE4", "no program entry"
call src "KEYW", "**FREE", "CTL-OPT DFTACTGRP(*NO) ACTGRP('X');", "RETURN;"; call refuses "CRTRPGMOD KEYW", "RNF1324", "keywords of a program"; call ok "CRTBNDRPG KEYW"
call src "NOEND", "**FREE", "DCL-PROC p EXPORT;", "  DCL-PI *N;", "  END-PI;", "END-PROC;"; call refuses "CRTRPGMOD NOEND", "ALC0001", "procedures only, and no NOMAIN"
call src "BOTH", "**FREE", "CTL-OPT NOMAIN;", "RETURN;"; call refuses "CRTRPGMOD BOTH", "ALC0094", "NOMAIN with calculations"
call src "WRONG", "**FREE", "CTL-OPT NOMAIN;", "", "DCL-PROC p EXPORT;", "  DCL-PI *N INT(10);", "  END-PI;", "  RETURN nothere;", "END-PROC;"; o = .j~do("CRTRPGMOD WRONG"); call check "a fault in a procedure, with its line", \o~ok & o~text~pos("7)") > 0, o~text
call src "UTIL2", "**FREE", "CTL-OPT NOMAIN;", "", "DCL-PROC twice EXPORT;", "  DCL-PI *N INT(10);", "    n INT(10) CONST;", "  END-PI;", "  RETURN n;", "END-PROC;"; call ok "CRTRPGMOD UTIL2"; call refuses "CRTPGM APP MODULE(MAIN UTIL UTIL2)", "CPD5D03", "two of one name"
call src "GLOB", "**FREE", "CTL-OPT NOMAIN;", "DCL-S count INT(10);", "", "DCL-PROC twice EXPORT;", "  DCL-PI *N INT(10);", "    n INT(10) CONST;", "  END-PI;", "  count = n * 2;", "  RETURN count;", "END-PROC;"; call ok "CRTRPGMOD GLOB"; call refuses "CRTPGM APP MODULE(MAIN GLOB)", "ALC0094", "storage of a module is not shared without a word"
call src "CASE", "**FREE", "DCL-PR twice INT(10) EXTPROC('twice');", "  n INT(10) CONST;", "END-PR;", "DCL-S a INT(10);", "a = twice(1);", "RETURN;"; call ok "CRTRPGMOD CASE"; call refuses "CRTPGM APP MODULE(CASE UTIL)", "CPD5D02", "letter by letter"
call src "FIXED", "     C                   EVAL      *INLR = *ON"; call refuses "CRTRPGMOD FIXED", "ALC0094", "the fixed form"
say "an object like others"
call shows "CALL SOLO", "7", "nothing was harmed"; call ok "CRTSAVF S"; call ok "CRTLIB L2"; call ok "MOVOBJ UTIL *MODULE L2"; call ok "SAVOBJ UTIL LIB(L2) SAVF(S)"; call ok "DLTMOD L2/UTIL"; call ok "RSTOBJ UTIL SAVLIB(L2) SAVF(S)"; call ok "CRTDUPOBJ UTIL FROMLIB(L2) OBJTYPE(*MODULE) TOLIB(QGPL)"; s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call ok "CRTPGM APP2 MODULE(MAIN L2/UTIL)"; call shows "CALL APP2", "42", "over a power down, saved, restored"; call shows "WRKOBJ *ALL *MODULE", "UTIL", "in the lists"
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
src: procedure; a = .array~new; do i = 2 to arg(); a~append(arg(i)); end; .s~library("QGPL")~find("QRPGLESRC", "*FILE")~put(arg(1), a); return
ok: procedure; o = .j~do(arg(1)); call check "ok:" arg(1), o~ok, o~text; return
shows: procedure; o = .j~do(arg(1)); call check arg(3), o~ok & o~text~pos(arg(2)) > 0, o~text; return
refuses: procedure; o = .j~do(arg(1)); m = "nothing"; if o~message \== .nil then m = o~message~id; call check arg(3), m == arg(2), o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(500)~strip; return
::requires "As400Session.cls"

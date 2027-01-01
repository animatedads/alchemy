/* test_joblog.rex - what an agent needs to mend a program that a driver calls: the name of the program on its procedure interface,
 * and the job log behind a refusal.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by the Cornerman chat (REQ-00016045). */
.local~passed=0; .local~failed=0; nl="0A"x
drv="PGM"nl"DCL VAR(&A) TYPE(*DEC) LEN(5 0) VALUE(%)"nl"CALL PGM(ORDERPRC) PARM(&A)"nl"SNDPGMMSG MSG('done')"nl"ENDPGM"nl"/* CRTBNDRPG: ORDERPRC */"nl
free="**free"nl"dcl-pi $;"nl"  a packed(5:0);"nl"end-pi;"nl"dcl-s b packed(5:0);"nl"b = 10 / a;"nl"dsply b;"nl"*inlr = *on;"nl
fixed="     D @@@@@@@@        PI"nl"     D  a                             5P 0"nl"     D b               S              5P 0"nl"     C                   EVAL      b = 10 / a"nl"     C     b             DSPLY"nl"     C                   EVAL      *INLR = *ON"nl
call is "free form: DCL-PI with the name of the program",out(drv~changestr("%",4)free~changestr("$","ORDERPRC")),"DSPLY      2|done"
call is "free form: the name in small letters",out(drv~changestr("%",4)free~changestr("$","OrderPrc")),"DSPLY      2|done"
call is "free form: *N as before",out(drv~changestr("%",4)free~changestr("$","*n")),"DSPLY      2|done"
call is "free form: EXTPGM with the name",out(drv~changestr("%",4)free~changestr("$","ORDERPRC extpgm('ORDERPRC')")),"DSPLY      2|done"
call is "free form: another name is refused, and the refusal says which name is right",refusal(drv~changestr("%",4)free~changestr("$","OTHER")),"NOT_MODELLED DCL-PI OTHER in the program ORDERPRC"
call is "free form: a program that returns a value",refusal(drv~changestr("%",4)free~changestr("$","ORDERPRC packed(5:0)"))~word(1),"NOT_MODELLED"
call is "fixed form: D ORDERPRC PI and its parameters",out(drv~changestr("%",4)fixed~changestr("@@@@@@@@","OrderPrc")),"DSPLY      2|done"
call is "fixed form: PI without a name",out(drv~changestr("%",4)fixed~changestr("@@@@@@@@","        ")),"DSPLY      2|done"
call is "fixed form: another name",refusal(drv~changestr("%",4)fixed~changestr("@@@@@@@@","Other   ")),"NOT_MODELLED the procedure interface OTHER in the program ORDERPRC"
call is "fixed form: the refusal of a later line names its own line",lineOf(drv~changestr("%",4)fixed~changestr("@@@@@@@@","OrderPrc")~changestr("DSPLY","DSPLX")),11
/* the job log */
m=run(drv~changestr("%",0)free~changestr("$","ORDERPRC"))
call is "a failure in the called program still arrives as RPG9001",m~fault~message~word(5),"RPG9001:"
call is "and the hint has what came first, with the program and the statement",logOf(m),"MCH1211 in ORDERPRC, statement 12 C EVAL B = 10 / A: divides by 0"
m=run(drv~changestr("%",0)fixed~changestr("@@@@@@@@","OrderPrc"))
call is "the same from the fixed form",logOf(m),"MCH1211 in ORDERPRC, statement 10 C EVAL B = 10 / A: divides by 0"
call is "the entry goes away with a step back",stepBack(drv~changestr("%",0)free~changestr("$","ORDERPRC")),"1 0"
m=run(drv~changestr("%",4)free~changestr("$","ORDERPRC"))
call is "a run without an error has no job log",m~cpu~jobLog,""
big="**free"nl"dcl-pi *n;"nl"  a packed(5:0);"nl"end-pi;"nl"dcl-s n int(5);"nl"dcl-s t packed(7:0) inz(70000);"nl"n = t;"nl"*inlr = *on;"nl
m=run(drv~changestr("%",4)big)
call is "an error message of RPG that ends the program is in the log too",logOf(m),"RPG0103 in ORDERPRC, statement 13 C EVAL N = T: RPG0103 The result is too large for the integer N."
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
run: procedure; use arg text; m=.AsmMachines~build("ibm-cl",text); m~run(90000); return m
out: procedure; use arg text; signal on syntax name refusedOut; m=run(text); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
refusedOut: f=faultFrom(condition("O")); return f~code f~message
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-cl",text); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
lineOf: procedure; use arg text; signal on syntax name atLine; m=.AsmMachines~build("ibm-cl",text); return 0
atLine: f=faultFrom(condition("O")); return f~line
logOf: procedure; use arg m; h=m~fault~hint; p=h~pos("0A"x); if p=0 then return "no log:" h; return h~substr(p+1)~strip
stepBack: procedure; use arg text; m=.AsmMachines~build("ibm-cl",text); do while m~cpu~jobLog=="" & m~fault==.nil; m~step; end; a=(m~cpu~jobLog\==""); m~back; return a (m~cpu~jobLog\=="")
::requires "AsmMachines.cls"

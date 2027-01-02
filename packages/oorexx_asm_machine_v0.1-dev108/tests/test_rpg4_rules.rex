/* test_rpg4_rules.rex - ILE RPG as IBM's compiler takes it: one statement on a line, free form in its columns; and what the Flylo programs
 * needed: hexadecimal literals, PREFIX of a file, a program called through its prototype.  CL: hexadecimal literals as values.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  From the compiler messages of the AS/400 platform for flylo-green v1.0, written by
 * Muse from a specification alone, 28 December 2026 (REQ-00016329, REQ-00016333, REQ-00016177). */
.local~passed=0; .local~failed=0; nl="0A"x
lr="*inlr = *on;"nl
/* one statement on a line */
call is "two statements on a line are refused, and the refusal shows the second",refusal("**free"nl"dcl-s a char(3);"nl"a = 'one'; dsply a;"nl||lr),"BAD_OPERAND 3 a second statement stands behind the semicolon: 'dsply a;'"
call is "a comment behind the semicolon is right",out("**free"nl"dcl-s a char(3); // a field"nl"a = 'one';   // set"nl"dsply a;"nl||lr),"DSPLY  one"
call is "a semicolon inside a literal ends nothing",out("**free"nl"dcl-s a char(5);"nl"a = 'x; y';"nl"dsply a;"nl||lr),"DSPLY  x; y"
call is "a statement over two lines is one statement",out("**free"nl"dcl-s a char(6);"nl"a = 'ab' +"nl"    'cd';"nl"dsply a;"nl||lr),"DSPLY  abcd"
/* the columns of free form without **FREE */
call is "without **FREE: free form in columns 8 to 80",out("       dcl-s a char(3);"nl"       a = 'one';"nl"       dsply a;"nl"       "lr),"DSPLY  one"
call is "without **FREE: columns 1 to 5 can hold a sequence number",out("00100  dcl-s a char(3);"nl"00200  a = 'one';"nl"00300  dsply a;"nl"00400  "lr),"DSPLY  one"
call is "without **FREE: code that begins in column 1 is refused, with the rule",refusal("dcl-s a char(3);"nl"a = 'one';"nl||lr)~subword(1,13),"BAD_DIRECTIVE 1 this line has ' a' in columns 6 and 7, and"
call is "the hint names **FREE",(hint("dcl-s a char(3);"nl||lr)~pos("**FREE in column 1 of line 1")>0),1
call is "without **FREE: code in column 7 is refused",refusal("      dcl-s a char(3);"nl"       "lr)~word(1),"BAD_DIRECTIVE"
call is "without **FREE: what stands behind column 80 is a comment",out("       dcl-s a char(3);"nl||("       a = 'one';")~left(80)"this is no code"nl"       dsply a;"nl"       "lr),"DSPLY  one"
call is "with **FREE the code can begin in column 1",out("**free"nl"dcl-s a char(3);"nl"a = 'one';"nl"dsply a;"nl||lr),"DSPLY  one"
/* hexadecimal literals */
hx="**free"nl"dcl-s a char(3);"nl"dcl-s b char(1) inz(x'C2');"nl
call is "X'C1' in an expression is the byte, and small letters are the same",out(hx"a = x'C1' + b + X'c3';"nl"dsply a;"nl||lr),"DSPLY  ABC"
call is "a hexadecimal literal in a comparison",out(hx"a = 'ABC';"nl"if %subst(a:2:1) = x'C2';"nl"  dsply 'B';"nl"endif;"nl||lr),"DSPLY  B"
call is "a first value in hexadecimal is filled with blanks",out("**free"nl"dcl-s a char(3) inz(x'C1');"nl"if a = 'A';"nl"  dsply 'A and blanks';"nl"endif;"nl||lr),"DSPLY  A and blanks"
call is "an odd number of digits is refused",refusal(hx"a = x'C1C';"nl||lr)~subword(1,3),"BAD_OPERAND 4 X'C1C'"
call is "a first value that is too long",refusal("**free"nl"dcl-s a char(1) inz(x'C1C2');"nl||lr)~word(1),"DOES_NOT_FIT"
/* PREFIX */
pf="PGM"nl"CALL LOAD"nl"ENDPGM"nl"/* CRTPF: FLIGHTPF */"nl"     A          R FLIGHTR"nl"     A            FLTNO          6A"nl"     A            SEATS          3P 0"nl"     A          K FLTNO"nl"/* CRTBNDRPG: LOAD */"nl
body="dcl-s FLTNO char(6) inz('FL-404');"nl"@FLTNO = FLTNO;"nl"@SEATS = 180;"nl"write FLIGHTR;"nl"chain FLTNO FLIGHTPF;"nl"if %found(FLIGHTPF);"nl"  dsply (@FLTNO + ' ' + %char(@SEATS));"nl"endif;"nl||lr
call is "DCL-F with PREFIX(F_): the fields of the file have it in front",outCl(pf"**free"nl"dcl-f FLIGHTPF usage(*update:*output) keyed prefix(F_);"nl||body~changestr("@FLTNO","F_FLTNO")~changestr("@SEATS","F_SEATS")),"DSPLY  FL-404 180"
call is "PREFIX(XY : 3) puts it in place of the first three characters",outCl(pf"**free"nl"dcl-f FLIGHTPF usage(*update:*output) keyed prefix(XY : 3);"nl||body~changestr("@FLTNO","XYNO")~changestr("@SEATS","XYTS")),"DSPLY  FL-404 180"
call is "fixed form: PREFIX on the file specification",outCl(pf"     FFLIGHTPF  UF A E           K DISK    PREFIX(F_)"nl"     C                   EVAL      F_FLTNO = 'FL-1'"nl"     C                   EVAL      F_SEATS = 9"nl"     C                   WRITE     FLIGHTR"nl"     C     F_SEATS       DSPLY"nl"     C                   EVAL      *INLR = *ON"nl),"DSPLY    9"
call is "the name without the prefix is no field then",refusalCl(pf"**free"nl"dcl-f FLIGHTPF prefix(F_);"nl"SEATS = 1;"nl||lr)~word(1),"UNDEFINED_LABEL"
call is "PREFIX that takes the whole name away",refusalCl(pf"**free"nl"dcl-f FLIGHTPF prefix(F : 5);"nl||lr)~subword(1,3),"BAD_OPERAND 11 PREFIX"
/* a program called through its prototype */
pr="PGM"nl"CALL MENU"nl"ENDPGM"nl"/* CRTBNDRPG: MENU */"nl"**free"nl"dcl-pr flFlights extpgm('FLFLT');"nl"  company char(4) const;"nl"  role char(1) const;"nl"  count packed(5:0);"nl"end-pr;"nl"dcl-pr noArgs extpgm;"nl"end-pr;"nl"dcl-s n packed(5:0) inz(2);"nl"dcl-s c char(3) inz('FLY');"nl
called="/* CRTBNDRPG: FLFLT */"nl"**free"nl"dcl-pi *n;"nl"  company char(4);"nl"  role char(1);"nl"  count packed(5:0);"nl"end-pi;"nl"dsply (company + role);"nl"count += 1;"nl||lr||"/* CRTBNDRPG: NOARGS */"nl"**free"nl"dsply 'no arguments';"nl||lr
call is "NAME(A : B : C) for a prototype with EXTPGM is CALL with PARM; CONST takes an expression",outCl(pr"flFlights(c + 'L' : 'A' : n);"nl"dsply %char(n);"nl||lr||called),"DSPLY  FLYLA|DSPLY  3"
call is "CALLP NAME(...) is the same",outCl(pr"callp flFlights('DRAX' : 'B' : n);"nl"dsply %char(n);"nl||lr||called),"DSPLY  DRAXB|DSPLY  3"
call is "EXTPGM without a name: the program has the name of the prototype",outCl(pr"noArgs();"nl||lr||called),"DSPLY  no arguments"
call is "an expression for a parameter without CONST is refused, with the reason",refusalCl(pr"flFlights('X' : 'A' : n + 1);"nl||lr||called)~subword(1,11),"BAD_OPERAND 15 the parameter 3 of FLFLIGHTS is 'n + 1',"
call is "too few parameters",refusalCl(pr"flFlights('X' : 'A');"nl||lr||called)~subword(1,8),"BAD_OPERAND 15 FLFLIGHTS is called with 2 parameter(s),"
/* a procedure of another module, laid into the same source: EXPORT and EXTPROC with its own name */
md="**free"nl"dcl-pr flAuthority ind extproc('FLAUTHORITY');"nl"  role char(1) const;"nl"end-pr;"nl"if flAuthority('A');"nl"  dsply 'allowed';"nl"endif;"nl||lr||"dcl-proc flAuthority export;"nl"  dcl-pi *n ind;"nl"    role char(1) const;"nl"  end-pi;"nl"  return (role = 'A');"nl"end-proc;"nl
call is "DCL-PROC ... EXPORT in the same source, and its prototype with EXTPROC('NAME')",out(md),"DSPLY  allowed"
call is "a prototype without EXTPROC of something that is not in the source is still refused by name",refusal("**free"nl"dcl-pr other;"nl"end-pr;"nl"other();"nl||lr)~subword(1,5),"NOT_MODELLED 4 the prototype OTHER"
/* CL: hexadecimal literals as values */
cl="PGM"nl"DCL VAR(&F) TYPE(*CHAR) LEN(4) VALUE(X'C1C2')"nl"CALL PGM(SHOW) PARM(X'C8C9' &F)"nl"IF COND(&F *EQ 'AB') THEN(SNDPGMMSG MSG('value as bytes'))"nl"ENDPGM"nl"/* CRTBNDRPG: SHOW */"nl"**free"nl"dcl-pi *n;"nl"  a char(2);"nl"  b char(4);"nl"end-pi;"nl"dsply (a + '/' + b + '/');"nl||lr
call is "CL: X'..' as VALUE of DCL and as a parameter of CALL are the bytes",outCl(cl),"DSPLY  HI/AB  /|value as bytes"
call is "CL: a hexadecimal VALUE that is too long",refusalCl("PGM"nl"DCL VAR(&F) TYPE(*CHAR) LEN(1) VALUE(X'C1C2')"nl"ENDPGM"nl)~subword(1,9),"BAD_DIRECTIVE 2 the VALUE of &F has 2 bytes,"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
out: procedure; use arg text; signal on syntax name refusedOut; m=.AsmMachines~build("ibm-rpgle",text); m~run(300000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
refusedOut: f=faultFrom(condition("O")); return f~code f~line f~message
outCl: procedure; use arg text; signal on syntax name refusedCl; m=.AsmMachines~build("ibm-cl",text); m~run(300000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
refusedCl: f=faultFrom(condition("O")); return f~code f~line f~message
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-rpgle",text); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~line f~message
refusalCl: procedure; use arg text; signal on syntax name norefusalCl; m=.AsmMachines~build("ibm-cl",text); return "accepted"
norefusalCl: f=faultFrom(condition("O")); return f~code f~line f~message
hint: procedure; use arg text; signal on syntax name hinted; m=.AsmMachines~build("ibm-rpgle",text); return "accepted"
hinted: f=faultFrom(condition("O")); return f~hint
::requires "AsmMachines.cls"

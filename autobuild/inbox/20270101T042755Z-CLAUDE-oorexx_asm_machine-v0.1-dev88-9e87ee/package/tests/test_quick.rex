/* test_quick.rex - the short way for arithmetic on plain numbers (dev52) against the general way: the same machine, step for step.
 * Architecture: Tom Dyer ("we can either elect for step for testing or performance", 28 December 2026).  Code: Claude (Fable 5.2).
 * machine~cpu~shortWay=.false sends every instruction the general way: that is the reference.  The digest is the one of AsmState. */
.local~passed=0; .local~failed=0; nl="0A"x
rpg="**free"nl"dcl-s k int(10);"nl"dcl-s t packed(15:2);"nl"dcl-s c char(20);"nl"dcl-s a int(10) dim(50);"nl"dcl-s z zoned(7:2);"nl"for k = 1 to 150;"nl"  t += k * 1.5;"nl"  a(%rem(k : 50) + 1) = k;"nl"  z = k / 7;"nl"  if %rem(k : 7) = 0;"nl"    c = %char(k);"nl"  endif;"nl"endfor;"nl"dsply %char(t);"nl"dsply %char(a(17) + a(50));"nl"dsply c;"nl"dsply %char(z);"nl"*inlr = *on;"nl
proc="**free"nl"dcl-s n int(10);"nl"dcl-s r packed(9:0);"nl"for n = 1 to 12;"nl"  r += twice(n);"nl"endfor;"nl"dsply %char(r);"nl"*inlr = *on;"nl"dcl-proc twice;"nl"  dcl-pi *n packed(9:0);"nl"    v int(10) const;"nl"  end-pi;"nl"  dcl-s w packed(9:0);"nl"  w = v * 2;"nl"  return w;"nl"end-proc;"nl
cl="PGM"nl"DCL VAR(&N) TYPE(*DEC) LEN(5 0) VALUE(0)"nl"DCL VAR(&T) TYPE(*CHAR) LEN(5)"nl"LOOP: CHGVAR VAR(&N) VALUE(&N + 1)"nl"IF COND(&N *LT 40) THEN(GOTO CMDLBL(LOOP))"nl"CHGVAR VAR(&T) VALUE(&N)"nl"SNDPGMMSG MSG(&T)"nl"ENDPGM"nl
cbl="       DATA DIVISION."nl"       WORKING-STORAGE SECTION."nl"       77 N PIC 9(3) VALUE 0."nl"       77 S PIC 9(5) VALUE 0."nl"       77 Q PIC S9(3)V99 VALUE 0."nl"       PROCEDURE DIVISION."nl"       P1."nl"           PERFORM VARYING N FROM 1 BY 1 UNTIL N > 60"nl"               ADD N TO S"nl"               COMPUTE Q ROUNDED = N / 7 - 3"nl"           END-PERFORM."nl"           DISPLAY S ' ' Q."nl"           STOP RUN."nl
bad="**free"nl"dcl-s k int(10);"nl"dcl-s z int(10);"nl"dcl-s a int(10) dim(3);"nl"for k = 1 to 5;"nl"  a(k) = k;"nl"endfor;"nl"*inlr = *on;"nl
big="**free"nl"dcl-s k int(10);"nl"dcl-s s packed(3:0);"nl"for k = 1 to 60;"nl"  s += k;"nl"endfor;"nl"*inlr = *on;"nl
d="DCL DD N PKD(5,2); DCL DD G BIN(2); DCL DD H BIN(4) INIT(7); DCL DD V PKD(7,0) INIT(1234); DCL DD Z ZND(5,1) INIT(P'12.5'); DCL DD A(4) BIN(4); DCL DD I BIN(2) INIT(2); DCL DD F CHAR(1); DCL DD C4 CHAR(3) INIT(X'818283'); DCL DD BAD PKD(5,2) DEF(C4);",
  "DCL SPCPTR Q; DCL DD OVER BIN(4) DEF(Q); DCL DD U CHAR(3) INIT('abc'); DCL DD W CHAR(3) BAS(*); DCL DD E PKD(31,0) INIT(P'9999999999999999999999999999999'); DCL DD E2 PKD(31,2) INIT(P'1.25');"
progs=.array~of(.array~of("ibm-rpgle",rpg,"ILE RPG"),.array~of("ibm-rpgle",proc,"ILE RPG with a procedure (automatic storage)"),.array~of("ibm-cl",cl,"CL"),.array~of("ibm-cobol",cbl,"COBOL"),.array~of("ibm-rpgle",bad,"an element outside its array"),.array~of("ibm-rpgle",big,"a sum that does not fit"))
do l over .array~of("CPYNV N,P'1.5'; ADDN N,N,2; SUBN(S) N,1; MULT G,H,3; NEG H,H; EXTRMAG H,H; REM G,V,7; DIV N,V,100; CPYNV A(I),H; ADDN A(3),A(I),1; CPYNV Z,N","CPYNV(R) G,P'2.5'; ADDN(R) N,V,P'0.005'; DIV(R) G,H,2",,
  "CMPNV(B) H,V / LO(ONE); CPYNV G,1; ONE: CMPNV(B) Z,P'12.5' / NEQ(TWO); CPYNV G,2; TWO: CMPNV(I) H,7 / EQ(F); CMPBLA(B) F,'1' / EQ(END1); CPYNV G,3; END1: CMPBLA(I) U,'abc' / EQ(F), HI(G)","ADDN(B) G,H,-7 / ZER(Z1), POS(Z2); CPYNV N,1; Z1: CPYNV N,2; Z2: SUBN(I) G,H,9 / NEG(F)",,
  "CPYNV N,1000","MULT G,V,-5000","DIV N,V,0","REM G,V,0","CPYNV N,G","CPYNV G,N","CPYNV N,BAD","ADDN N,BAD,1","CMPNV(B) BAD,1 / EQ(X1); X1: CPYNV G,1","CPYNV I,5; CPYNV A(I),1","CPYNV I,0; CPYNV G,A(I)","CPYNV G,A(I)",,
  "SETSPP Q,U; CPYNV OVER,5; CPYBLA U,Q->W","SETSPP Q,U; CPYNV H,OVER","ADDN N,E,E2","CMPNV(B) E,E2 / HI(X2); X2: CPYNV G,1","CPYNV G,40000","CPYNV(R) N,P'999.995'")
  progs~append(.array~of("ibm-mi",d l~changestr(";","; ")"; RTX *; PEND;","MI:" l))
end
do p over progs
  who=p[3]; a=made(p[1],p[2]); b=made(p[1],p[2]); if a==.nil then do; call is who": it is a program","no","yes"; iterate; end
  a~cpu~shortWay=.false; ra=a~run(900000); rb=b~run(900000)
  got=rb b~status b~steps .AsmState~new~freeze(b)~digest b~environment~output~makearray~toString("L","|"); want=ra a~status a~steps .AsmState~new~freeze(a)~digest a~environment~output~makearray~toString("L","|")
  if a~fault\==.nil then want=want a~fault~code a~fault~message a~fault~hint a~fault~line; if b~fault\==.nil then got=got b~fault~code b~fault~message b~fault~hint b~fault~line
  call is who": the same end, machine, output and refusal",got,want
end
/* step for step, and back again: the record of a step is the same on both ways */
a=.AsmMachines~build("ibm-rpgle",rpg); a~cpu~shortWay=.false; b=.AsmMachines~build("ibm-rpgle",rpg); first=.AsmState~new~freeze(b)~digest; same=1
do 400; a~step; b~step; if b~cpu~pc\==a~cpu~pc then same=0; end
call is "400 steps: the same place after every one",same,1
call is "and the same machine",.AsmState~new~freeze(b)~digest,.AsmState~new~freeze(a)~digest
n=0; do 400; n=n+b~back; end
call is "400 steps taken back: the machine of the beginning",n .AsmState~new~freeze(b)~digest,400 first
/* the short way is really taken, and the general way takes what it gives up */
m=.AsmMachines~build("ibm-mi",d "CPYNV N,P'1.5'; ADDN N,N,2; CMPNV(B) N,3 / HI(Y1); CPYNV G,1; Y1: CPYNV G,H; RTX *; PEND;"); m~run(10)
call is "four instructions of five went the short way (RTX is not one of them)",m~cpu~shortTaken m~steps m~status,"4 5 RETURNED"
m=.AsmMachines~build("ibm-mi",d "CPYNV N,G; RTX *; PEND;"); m~run(10)
call is "a number without a value: the short way gives up, the general way refuses",m~cpu~shortTaken m~fault~code,"0 UNINITIALISED"
m=.AsmMachines~build("ibm-rpgle",rpg); m~cpu~shortWay=.false; m~run(900000)
call is "switched off, nothing goes the short way",m~cpu~shortTaken,0
m=.AsmMachines~build("ibm-rpgle",rpg); m~run(900000)
call is "in the ILE RPG loop more than half of the instructions go the short way",m~cpu~shortTaken*2>m~steps,1
/* a sprint with it */
a=.AsmMachines~build("ibm-rpgle",rpg); a~cpu~shortWay=.false; a~run(900000); b=.AsmMachines~build("ibm-rpgle",rpg); b~sprint(900000)
call is "a sprint on the short way against steps on the general way",b~steps .AsmState~new~freeze(b)~digest,a~steps .AsmState~new~freeze(a)~digest
say .passed "passed," .failed "failed"
exit .failed>0
made: procedure; signal on syntax name notMade; return .AsmMachines~build(arg(1),arg(2))
notMade: say condition("O")~additional[1]~message; return .nil
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got~left(400); say "   want" want~left(400); return
::requires "AsmMachines.cls"
::requires "AsmState.cls"

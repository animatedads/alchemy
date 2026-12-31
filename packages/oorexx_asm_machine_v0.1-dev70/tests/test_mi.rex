/* test_mi.rex - IBM's Machine Interface.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6); dev10: Claude (Fable 5.2). */
.local~passed=0; .local~failed=0; nl="0A"x
here=.context~package~name; .local~here=here~left(here~lastPos("/"))
/* The listing of IBM's compiler for its example MI01 ("Compiling a Machine Interface program", IBM i 7.3): all 16 words, with END for PEND. */
s="ENTRY * (L) EXT; DCL SPCPTR A@ PARM; DCL SPCPTR B@ PARM; DCL SPCPTR C@ PARM; DCL OL L (A@, B@, C@) PARM EXT; DCL DD A PKD(15,5) BAS(A@); DCL DD B PKD(15,5) BAS(B@); DCL DD C PKD(15,5) BAS(C@);",
 "CMPNV(B) A,B / LO(TWO); CPYNV C,A; B OUT; TWO: CPYNV C,B; OUT: RTX *; PEND;"
p=.AsmMachines~newAssembler(.AsmMachines~newCpu("ibm-mi"))~assemble(s); w=""; at=""
do l over p~listing; w=w c2x(l~bytes); at=at d2x(l~address-x2d("10000")); end
call is "word for word what IBM's compiler makes",w~strip,"3C462000000600070009 104200080006 1011000A 304200080007 22A10000 0260"
call is "at the same offsets",at~strip,"4 E 14 18 1E 22"
/* The listing in Leif Svalgaard's "MI Programming": a part of a string, and the instruction after CALLI carries the mark (22A1).
   His source is BIN(2), which IBM's compiler refuses (CPF6412), as this one does; the character variable stands for it here. */
d="DCL DD MY-HALFWORD BIN(2) INIT(H'0001'); DCL DD MY-TEXT CHAR(2);"; do k=3 to 10; d=d "DCL DD F"k "CHAR(1);"; end; d=d "DCL DD MSG-TEXT CHAR(8) INIT(' ');"; do k=12 to 26; d=d "DCL DD F"k "CHAR(1);"; end
d=d "DCL INSPTR .SHOW-MESSAGE;"
t=d "CVTHC MSG-TEXT(1:4), MY-TEXT; CALLI SHOW-MESSAGE, *, .SHOW-MESSAGE; RTX *; ENTRY SHOW-MESSAGE INT; B .SHOW-MESSAGE; PEND;"
p=.AsmMachines~newAssembler(.AsmMachines~newCpu("ibm-mi"))~assemble(t); w=""; do l over p~listing; w=w c2x(l~bytes); end
call is "Svalgaard's listing",w~strip,"1086600B200120040002 0293001C0000001B 22A10000 3011001B 0260"
call onPaper "BAD_OPERAND",t~changestr("MY-TEXT;","MY-HALFWORD;"),"character string"
m=.AsmMachines~build("ibm-mi",t~changestr("DCL DD MY-TEXT CHAR(2)","DCL DD MY-TEXT CHAR(2) INIT(X'1AF0')")); m~run(10); call is "and it runs",m~status m~steps m~cpu~people[11]~subword(3),"RETURNED 4 '1AF0    '"
text=file("examples/larger.mi")
do t over .array~of("12.5 7 12.50","7 12.5 12.50","-3 -2.99 -2.99","4 4 4.00","-99999.99 99999.99 99999.99")
  parse var t a b want; m=.AsmMachines~build("ibm-mi",text); m~cpu~setRegister("ARG1",a); m~cpu~setRegister("ARG2",b); m~run(10)
  call is "the larger of" a "and" b,m~status m~cpu~results[3],"RETURNED RESULT =" want
end
call onPaper "NO_SUCH_CONDITION",text~changestr("/ HI(","/ GT("),"Write HI"
m=.AsmMachines~build("ibm-mi",text); m~run(10); call is "an argument that nobody gave",m~fault~code,"UNINITIALISED"
m=.AsmMachines~build("ibm-mi",text); m~memory~poke(.MiJob~arguments,"40404040"x); m~cpu~setRegister("ARG2",1); m~run(10); call is "blanks in a packed number",m~fault~code (m~fault~hint~pos("MCH1202")>0),"DECIMAL_DATA 1"
m=.AsmMachines~build("ibm-mi",file("examples/orders.mi")); m~run(100); call is "orders.mi",m~status m~cpu~results~toString("L",";"),"RETURNED TOTAL = 472.10;TEXT = 'Total 0000472.10        '"
a=snapshot(m); do while m~back; end; m2=.AsmMachines~build("ibm-mi",file("examples/orders.mi")); call is "taken back to the beginning",snapshot(m),snapshot(m2)
do while m~forward; end; call is "and forward",snapshot(m),a
m2~run(12); f=.AsmState~new~freeze(m2); t=.AsmState~new~thaw(f~encoded); call is "frozen in the middle: the same bytes again",.AsmState~new~freeze(t)~digest,f~digest; t~run(100); call is "and thawed it ends the same",snapshot(t),a
m2=.AsmMachines~build("ibm-mi",file("examples/orders.mi")); q=.AsmRecording~request(m2,100); r=.AsmRecording~new(q,asmRun(q))~machine; do while r~forward; end; call is "run as text in, text out",snapshot(r),a
/* exception monitors */
text=file("examples/guarded.mi")
do t over .array~of("1234.56 7 1234.56 0 4","7 1234.56 1234.56 0 5","X'818283' 7 ? 1 3","7 X'01234567' ? 1 3")
  parse var t a b want rc n; if a~left(1)=="X" then a="X'81828340'"
  m=.AsmMachines~build("ibm-mi",text); m~cpu~setRegister("ARG1",a); m~cpu~setRegister("ARG2",b); a0=snapshot(m); m~run(20); x=m~cpu~results
  call is "guarded.mi" t,m~status x[3]~word(3) x[4]~word(3) m~steps,"RETURNED" want "'"rc"'" n
  z=snapshot(m) m~cpu~people~toString("L",";"); do while m~back; end; call is "back over the exception",snapshot(m),a0; do while m~forward; end; call is "and forward again",snapshot(m) m~cpu~people~toString("L",";"),z
end
call ok "the exception is shown",m~cpu~people~toString~pos("MCH1202")>0
fz=.AsmState~new~freeze(m); th=.AsmState~new~thaw(fz~encoded); call is "frozen after an exception",snapshot(th) th~cpu~people~toString("L",";"),z
m=.AsmMachines~build("ibm-mi",text); m~cpu~setRegister("ARG1","X'81828340'"); m~cpu~setRegister("ARG2",1); q=.AsmRecording~request(m,20); r=.AsmRecording~new(q,asmRun(q))~machine; m~run(20); do while r~forward; end
call is "an exception in a recording",snapshot(r) r~cpu~people~toString("L",";"),snapshot(m) m~cpu~people~toString("L",";")
/* monitors | instruction | where it went: 1 or 2, or the refusal */
do l over .array~of("EXCID(H'0C02') BP(ONE)|CPYNV N,BAD|1","EXCID(H'0C00') BP(ONE)|CPYNV N,BAD|1","EXCID(H'0000') BP(ONE) IMD|CPYNV N,BAD|1","EXCID(H'0C0A') BP(ONE)|CPYNV N,BAD|DECIMAL_DATA","EXCID(H'0C0A') BP(ONE)|CPYNV N,1000|1","EXCID(H'0C0B') BP(ONE)|DIV N,1,0|1",-
  "EXCID(H'0C0B') BP(ONE);EXCID(H'0C00') BP(TWO)|DIV N,1,0|1","EXCID(H'0C00') BP(ONE);EXCID(H'0C0B') BP(TWO)|DIV N,1,0|1","EXCID(H'0600') BP(ONE);EXCID(H'0C00') BP(TWO)|DIV N,1,0|2","EXCID(H'0C0B') BP(ONE) SKP;EXCID(H'0000') BP(TWO)|DIV N,1,0|2",-
  "EXCID(H'0C0B') BP(ONE) RSG;EXCID(H'0000') BP(TWO)|DIV N,1,0|DIVIDE_BY_ZERO","EXCID(H'0C0B') BP(ONE) CV('CPF');EXCID(H'0C0B') BP(TWO) CV('MCH')|DIV N,1,0|2","EXCID(H'2401') BP(ONE)|CPYBLA U,Q->W|1","EXCID(H'0603') BP(ONE)|CPYNV G,4;CPYNV A(G),1|1",-
  "EXCID(H'0C01') BP(ONE)|CVTCH U,'C1C2C?'|1","EXCID(H'0601') BP(ONE)|SETSPP Q,U;ADDSPP Q,Q,1000000;CPYBLA U,Q->W|1","EXCID(H'0603') BP(ONE)|CPYNV G,5;CPYBLA U,U(G:3)|1","EXCID(H'0C02', H'0C0A', H'0C0B') BP(ONE) CV('MCH')|DIV N,1,0|1","EXCID(H'0C02', H'0C0A') BP(ONE);EXCID(H'0C0B') BP(TWO) CV(X'00000000')|DIV N,1,0|2","EXCID(H'0C0B') BP(ONE) CV('MCHX1');EXCID(H'0C0B') BP(TWO)|DIV N,1,0|2","EXCID(H'3203') BP(ONE)|SCALE N,1,40|1","EXCID(H'2C02') BP(ONE)|RTX 2|1","EXCID(H'0000') BP(ONE)|CPYNV N,G|UNINITIALISED")
  parse var l mon "|" text "|" want; d=""; do x over mon~makearray(";"); d=d "DCL EXCM *" x";"; end
  m=run("DCL SPCPTR Q; DCL DD W CHAR(3) BAS(*); DCL DD A(3) BIN(2); DCL DD N PKD(5,2); DCL DD G BIN(2); DCL DD U CHAR(3); DCL DD C4 CHAR(3) INIT(X'818283'); DCL DD BAD PKD(5,2) DEF(C4); DCL DD WENT BIN(2) INIT(0);" d,
    text~changestr(";","; ")"; RTX *; ONE: CPYNV WENT,1; RTX *; TWO: CPYNV WENT,2")
  got=m~status; if m~fault\==.nil then got=m~fault~code; else do x over m~cpu~people; if x~word(1)=="WENT" then got=x~subword(3); end
  call is l,got~strip,want
end
do l over .array~of("BAD_DIRECTIVE|EXCM E BP(X)|names no exception","BAD_DIRECTIVE|EXCM E EXCID(H'0C02')|names no place","UNDEFINED_LABEL|EXCM E EXCID(H'0C02') BP(NONE)|NONE","BAD_OPERAND|EXCM E EXCID(H'0C02') BP(K)|no label","BAD_OPERAND|EXCM E EXCID(H'0C02') EXT(X)|system pointer","BAD_OPERAND|EXCM E EXCID(H'0C02') INT(X)|internal entry point","BAD_DIRECTIVE|EXCM E EXCID('MCH1202') BP(X)|H'0C02'")
  parse var l code "|" d "|" hint; call onPaper code,"DCL DD K BIN(2); DCL" d"; ENTRY * EXT; X: RTX *; PEND;",hint
end
call ok "the engine is one text",.AsmEngine~text("ibm-mi")~pos("::requires")=0
/* one instruction each: declarations | instructions | object | what it holds */
o="DCL DD N PKD(5,2); DCL DD S CHAR(6); DCL DD F CHAR(1); DCL DD G BIN(2); DCL DD T CHAR(6) INIT('ABCDEF'); DCL DD U CHAR(3) INIT('XYZ'); DCL DD V PKD(5,2) INIT(P'-7.55');"
do l over .array~of("CPYNV N,V|N|-7.55","CPYNV G,V|G|-7","CPYNV(R) G,V|G|-8","ADDN N,V,10|N|2.45","SUBN(S) V,1|V|-8.55","MULT N,V,P'2.5'|N|-18.87","MULT(R) N,V,P'2.5'|N|-18.88","DIV N,V,3|N|-2.51","REM N,V,3|N|-1.55","NEG N,V|N|7.55",-
  "EXTRMAG N,V|N|7.55","SCALE N,V,1|N|-75.50","SCALE N,V,-1|N|-0.75","SCALE G,3,4|G|48","SCALE G,100,-3|G|12","SCALE(S) V,-2|V|-0.07","CPYBLA T,U|T|'XYZDEF'","CPYBLAP T,U,'*'|T|'XYZ***'","CPYBREP S,U|S|'XYZXYZ'","CAT S,U,'!'|S|'XYZ!  '","SCAN G,T,'DE'|G|4","SCAN G,T,U|G|0","VERIFY G,T,'BAC'|G|4",-
  "EXCHBY T(1:3),U|T|'XYZDEF'","AND S,T,X'BFBFBF'|S|'abc...'","OR U,U,X'00'|U|'XYZ'","XOR U,U,U|U|'...'","NOT U,U|U|'...'","CVTHC S,U|S|'E7E8E9'","CVTCH U,'C1C2C3'|U|'ABC'","CVTHC S,U(1:2)|S|'E7E800'","CVTCH U,'C1C'|U|'A{.'","CVTNC T,-12,X'03000300000000'|T|'..CDEF'","CVTCN G,X'F1F2404040',X'02000300000000'|G|120","CVTCN G,X'012C7777',X'00000200000000'|G|300","CPYBLA S(2:2),T(5:2);CPYBLA S(1:1),'.';CPYBLAP S(4:3),' ',' '|S|'.EF   '",-
  "CMPNV(I) V,0 / HI(F)|F|'0'","CMPNV(I) V,0 / NHI(F),EQ(G)|G|0","CMPNV(I) V,0 / LO(F)|F|'1'","CMPBLA(I) U,'XY' / EQ(F)|F|'1'","CMPBLAP(I) U,'XY',' ' / HI(F)|F|'1'","CMPBLAP(I) 'A','1',' ' / LO(F)|F|'1'","CVTNC S,1234,X'03000B00000000'|S|'.....|'","CVTCN G,X'01234F',X'03000500000000'|G|1234",-
  "CPYNV G,1;X: ADDN(SB) G,G / POS(Y);Y: CMPNV(B) G,100 / LO(X)|G|128","ADDN(SB) V,P'7.55' / ZER(Z);CPYNV V,9;Z: CPYNV G,5|V|0.00","CPYNV G,H'7F'|G|127")
  parse var l code "|" name "|" want; m=run(o code~changestr(";","; ")); got=m~status; if m~fault\==.nil then got=m~fault~code m~fault~message
  if m~status=="RETURNED" then do x over m~cpu~people; if x~word(1)==name then got=x~substr(27); end
  call is code,got~strip("T"),want~strip("T")
end
do l over .array~of("SIZE|CPYNV N,1000","SIZE|MULT G,V,-5000;MULT G,G,2","DIVIDE_BY_ZERO|DIV N,V,0","UNINITIALISED|CPYNV N,G","UNINITIALISED|CPYNV G,N","OUTSIDE_STRING|CPYNV G,5;CPYBLA U,T(G:3)","POINTER_NOT_SET|CPYBLA U,Q->W",-
  "POINTER_NOT_SET|SETSPP Q,T;CPYBLA RQ,X'00';CPYBLA U,Q->W","OUTSIDE_ARRAY|CPYNV G,4;CPYNV A(G),1","UNMAPPED_ADDRESS|SETSPP Q,T;ADDSPP Q,Q,1000000;CPYBLA U,Q->W","RETURNED|CPYNV G,1;CPYNV G,2","SIZE|SCALE N,V,3","SCALAR_VALUE|SCALE G,3,15","NOT_MODELLED|CPYNV G,-5;SCALE(S) G,-1","LENGTH_CONFORMANCE|CVTHC U,T","LENGTH_CONFORMANCE|CVTCH U,S7","SCALAR_VALUE|CVTNC U,1234,X'03000B00000000'","SCALAR_VALUE|CVTCN G,U,X'03000B00000000'",-
  "BOUNDARY_ALIGNMENT|CPYBWP RQ,T","POINTER_NOT_SET|SETSPP Q,T;CPYBWP Q,*;CPYBLA U,Q->W","RETURN_POINT|RTX 1","BAD_OPERAND|EXCHBY T,U","CONVERSION|CVTCH U,'C1C2C?'","POINTER_NOT_SET|B BACK","SCALAR_VALUE|SCALE N,V,40")
  parse var l code "|" text; m=run("DCL SPCPTR Q; DCL DD RQ CHAR(16) DEF(Q); DCL DD W CHAR(3) BAS(*); DCL DD A(3) BIN(2); DCL INSPTR BACK; DCL DD S7 CHAR(7) INIT('C1C2C3C');" o text~changestr(";","; "),code\=="RETURNED"); got=m~status; if m~fault\==.nil then got=m~fault~code; call is "refused:" text,got,code
end
do l over .array~of("UNKNOWN_INSTRUCTION|CPYNX G,1|CPYNV","NOT_ON_THIS_CHIP|ENQ P,*,*|works with queues","NO_SUCH_FORM|CPYNV(S) G,1|form S","NO_SUCH_FORM|CPYBLA(B) S,T / EQ(X)|form B","BAD_OPERAND|CMPNV(B) G,1|needs its conditions","NO_SUCH_CONDITION|CMPNV(B) G,1 / GE(X)|Write NLO",-
  "NO_SUCH_CONDITION|ADDN(B) G,1,1 / HI(X)|POS","UNDEFINED_LABEL|CPYNV G,g|upper and lower","UNDEFINED_LABEL|B NOWHERE|NOWHERE","BAD_OPERAND|CPYNV G,5.5|P'5.5'","BAD_OPERAND|CPYNV G,T|a number","BAD_OPERAND|CPYNV G|2 operand","BAD_OPERAND|CPYNV 5,G|numeric variable","BAD_OPERAND|CPYBLA S,W|PTR->W",-
  "BAD_OPERAND|CPYNV A,1|A(1)","BAD_OPERAND|CPYNV N(1:2),1|no string","LABEL_TWICE|DCL DD G BIN(4)|line","BAD_DIRECTIVE|DCL DD Z1 PKD(40,2)|31","BAD_DIRECTIVE|DCL DD Z1 BIN(3)|2 or 4","OUTSIDE_STRING|DCL DD Z1 CHAR(4) DEF(U)|has 3","NOT_MODELLED|DCL DD Z1 FLT(8)|floating","BAD_LABEL|9X: RTX *|cannot be a name","UNKNOWN_INSTRUCTION|END|PEND","NO_SUCH_FORM|SCALE(R) N,V,1|form R","DOES_NOT_FIT|DCL EXCM E EXCID(1,2,3,4,5,6) BP(X)|5 are the most")
  parse var l code "|" text "|" hint; call onPaper code,"DCL DD W CHAR(3) BAS(*); DCL DD A(3) BIN(2);" o "ENTRY * EXT;" text"; PEND;",hint
end
call onPaper "BAD_OPERAND","DCL INSPTR K; ENTRY * EXT; X: CALLI X,*,K; PEND;","internal entry point"; call onPaper "NO_CODE","ENTRY * EXT; PEND;","no instruction"; call onPaper "BAD_DIRECTIVE","ENTRY * EXT; RTX *;","PEND"; call onPaper "BAD_DIRECTIVE","ENTRY * EXT; RTX *; PEND","no ;"; call onPaper "BAD_DIRECTIVE","ENTRY * EXT; /* RTX *; PEND;","comment"
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0

file: procedure; use arg f; s=.stream~new(.local~here"../"f); s~open("read"); t=s~charin(1,s~chars); s~close; return t
run: procedure; use arg t,rtx=.true; signal on syntax name runNo
  parse var t d "|" .; i=0; do x over .array~of("DCL"); i=t~lastPos("DCL "); end; p=t~pos(";",i)
  if rtx then e="; RTX *; PEND;"; else e="; PEND;"
  m=.AsmMachines~build("ibm-mi",t~left(p) "ENTRY * EXT;" t~substr(p+1)||e); m~run(2000); return m
runNo: f=faultFrom(condition("O")); say "cannot build:" t~right(60) f~message f~hint; return .AsmMachines~build("ibm-mi","ENTRY * EXT; RTX *; PEND;")
onPaper: procedure; use arg code,text,hint
  signal on syntax name yes
  m=.AsmMachines~build("ibm-mi",text); call ok text~right(60) "- it was taken",.false; return
yes: f=faultFrom(condition("O")); call ok code text~right(60) "-" f~code f~message f~hint,f~code==code & (f~message f~hint)~pos(hint)>0; return
snapshot: procedure; use arg m
  t=m~steps m~status m~cpu~pc
  do x over m~memories; do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  return t
ok: procedure; use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
  return
is: procedure; use arg what,got,want
  call ok what,got==want
  if got\==want then do; say "   got " got~left(200)~strip; say "   want" want~left(200)~strip; end
  return
::requires "AsmMachines.cls"
::requires "AsmState.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::options digits 45

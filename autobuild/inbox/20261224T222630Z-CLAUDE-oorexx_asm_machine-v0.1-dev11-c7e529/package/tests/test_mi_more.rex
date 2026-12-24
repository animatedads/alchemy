/* test_mi_more.rex - the Machine Interface: the instructions and creation options of dev11, after IBM's manual.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
.local~passed=0; .local~failed=0
o="DCL DD N PKD(5,2); DCL DD S CHAR(6); DCL DD F CHAR(1); DCL DD G BIN(2); DCL DD H BIN(4); DCL DD T CHAR(6) INIT('ABCDEF'); DCL DD U CHAR(3) INIT('XYZ'); DCL DD V PKD(5,2) INIT(P'-7.55'); DCL DD B2 CHAR(2) INIT(X'81FF'); DCL DD Z CHAR(5) INIT('00120'); DCL SPCPTR P; DCL SPCPTR Q; DCL DD R PKD(5,2);"
do l over .array~of("CPYBRA T,U|T|'ABCXYZ'","CPYBRAP T,U,'*'|T|'***XYZ'","CPYBRA U,T|U|'DEF'","CMPBRA(I) T,'F' / EQ(F)|F|'1'","CMPBRAP(I) U,'Z','X' / HI(F)|F|'1'","CMPBRAP(I) 'Z',U,'X' / LO(F)|F|'1'","CMPBRAP(I) 'Z',U(3:1),'X' / EQ(F)|F|'1'","CPYBOLA T(2:5),T(1:5)|T|'AABCDE'","CPYBOLAP T,U,'-'|T|'XYZ---'",-
  "CPYBLA S,'AB    '; TRIML G,S,' '|G|2","TRIML G,'      ',' '|G|0","XLATE S,T,'ACE','ace'|S|'aBcDeF'","XLATE S,T,'ACE','a'|S|'aBCDEF'","XLATE S,T,*,T|S|'ABCDEF'","CPYBLA S,X'000102030405'; XLATEWT S,S,T|S|'ABCDEF'","CPYBLAP S,' ',' '; XLATEWT S(1:3),X'020100',U|S|'ZYX   '",-
  "TSTRPLC Z,'*'|Z|'**120'","TSTBTS(I) B2,0 / ZER(F)|F|'0'","TSTBTS(I) B2,1 / ZER(F)|F|'1'","TSTBTS(I) B2,15 / NZER(F)|F|'1'","CPYBLAP S,' ',' '; SETBTS B2,1; CVTHC S(1:4),B2|S|'C1FF  '","CPYBLAP S,' ',' '; CLRBTS B2,0; CVTHC S(1:4),B2|S|'01FF  '",-
  "CPYBTL G,B2,0,4|G|8","CPYBTA G,B2,0,4|G|-8","CPYBTL G,B2,4,8|G|31","CPYBTA H,B2,8,8|H|-1","CPYNV G,0; CPYBBTL G,12,4,B2|G|15","CPYNV G,0; CPYBBTA G,0,16,B2(1:1)|G|-127","CPYBTLLS G,B2,4|G|8176","CPYBTRLS G,B2,4|G|2079","CPYBTRAS G,B2,4|G|-2017","CPYBTLLS H,B2,0|H|-2113994752","CPYBTRAS G,B2,X'0001'|G|-16129",-
  "DIVREM N,V,2,R|N|-3.77","DIVREM N,V,2,R|R|-0.01","DIVREM(R) N,V,2,R|N|-3.78","DIVREM(R) N,V,2,R|R|0.01","DIVREM G,17,5,H|H|2","CPYNV H,17; DIVREM(S) H,5,G|G|2","CPYNV H,-17; DIVREM(S) H,5,G|G|-2",-
  "ADDLC(I) B2,B2,X'7F01' / NTZC(F)|F|'1'","ADDLC(SI) B2,X'7E01' / ZC(F)|F|'1'","SUBLC(SI) B2,X'81FF' / ZC(F)|F|'1'","SUBLC(SI) B2,X'8200' / NTZNTC(F)|F|'1'","ADDLC(SI) B2,X'0000' / ZNTC(F), NTZNTC(G)|G|1","SUBLC B2,B2,X'01'; CPYBLAP S,' ',' '; CVTHC S(1:4),B2|S|'80FF  '",-
  "SETSPP P,T; ADDSPP P,P,3; STSPPO G,P; SETSPPO P,0; SETSPPFP Q,P; ADDSPP Q,Q,G; SUBSPPFO H,Q,P; SUBN(S) H,G|H|0","SETSPP P,T; SETSPPFP Q,P; ADDSPP Q,Q,2; SUBSPPFO H,Q,P|H|2","SETSPP P,T; SETSPPFP Q,P; CMPPTRE(I) P,Q / EQ(F)|F|'1'","SETSPP P,T; CMPPTRE(I) P,Q / NEQ(F)|F|'1'","CMPPTRE(I) P,Q / EQ(F)|F|'1'",-
  "SETSPP P,T; CMPPTRT(I) P,X'02' / EQ(F)|F|'1'","CMPPTRT(I) P,* / EQ(F)|F|'1'","SETSPP P,T; CMPPTRT(I) P,X'04' / EQ(F)|F|'0'","CMPSPAD(I) T,U / LO(F)|F|'1'","CMPSPAD(I) T,'A' / UNEQ(F)|F|'1'","CMPSPAD(I) T(3:1),T / HI(F)|F|'1'","SETSPP P,U; CMPPSPAD(I) P,U / EQ(F)|F|'1'","SETSPP P,U; SETSPP Q,T; CMPPSPAD(I) P,Q / HI(F)|F|'1'",-
  "CPYHEXNN T,U|T|'GBCDEF'","CPYHEXNZ T,X'0D'|T|'JBCDEF'","CPYHEXZN T,X'50'|T|'EBCDEF'","CPYHEXZZ T,'5'|T|'1BCDEF'",-
  "CPYNV G,1; CMPNV(B) G,1 / EQ( =+2); CPYNV G,5; ADDN(S) G,10|G|11","CPYNV G,0; ADDN(S) G,1; CMPNV(B) G,3 / LO( =-1)|G|3","B =+2; CPYNV G,7; CPYNV G,9|G|9",-
  "QPRCRTPG: *IGNBIN|CPYNV G,70000|G|4464","QPRCRTPG: *IGNDEC|CPYBLA N,X'1A345B'; CPYNV R,N|R|-103.45","QPRCRTPG: *IGNDEC|CPYBLA N,'ABC'; CPYNV R,N|R|10.20","QPRCRTPG: *CLRPSSA|CPYNV H,G|H|0","QPRCRTPG: *UNCON|CPYNV G,4; CPYNV A(G),7; CPYNV H,A(4)|H|7")
  opt=""; if l~left(9)="QPRCRTPG:" then parse var l opt "|" l
  parse var l code "|" name "|" want; m=run("/*" opt "*/ DCL DD W CHAR(3) BAS(*); DCL DD A(3) BIN(2);" o code~changestr(";","; ")); got=m~status; if m~fault\==.nil then got=m~fault~code m~fault~message
  if m~status=="RETURNED" then do x over m~cpu~people; if x~word(1)==name then got=x~substr(27); end
  call is opt code,got~strip("T"),want~strip("T")
end
/* refusals; and what a monitor finds afterwards */
do l over .array~of("SCALAR_VALUE|TSTBTS(I) B2,16 / ZER(F)","SCALAR_VALUE|SETBTS B2,-1","OPERAND_LENGTH|CPYBTL G,B2,9,8","BAD_OPERAND|CPYBTL G,B2,0,33","BAD_OPERAND|CPYBTL N,T,0,8;CPYBTL S,T,0,8","BAD_OPERAND|XLATE S,U,'A','B'","UNDEFINED_RESULT|XLATEWT S(1:1),'Z','ABC'","BAD_OPERAND|ADDLC S,T,U","DIVIDE_BY_ZERO|DIVREM N,V,0,R","SPACE|SETSPP P,T;SETSPPO P,-1","POINTER_NOT_SET|STSPPO G,P","DECIMAL_POINT_ALIGNMENT|ADDN N,BIG,V","SIZE|CPYNV G,70000",-
  "QPRCRTPG: *NOSUBSTR|UNDEFINED_RESULT|CPYNV G,5;CPYBLA U,T(G:3)","QPRCRTPG: *NOSUBSCR|UNDEFINED_RESULT|CPYNV G,4;CPYNV A(G),1","QPRCRTPG: *IGNBIN|SIZE|CPYNV N,1000","DECIMAL_DATA|CPYBLA N,'ABC';CPYNV R,N")
  opt=""; if l~left(9)="QPRCRTPG:" then parse var l opt "|" l
  parse var l code "|" text; m=run("/*" opt "*/ DCL DD W CHAR(3) BAS(*); DCL DD A(3) BIN(2); DCL DD BIG PKD(31,0) INIT(P'1234567890123456789012345678901');" o text~changestr(";","; ")); got=m~status; if m~fault\==.nil then got=m~fault~code; call is "refused:" opt text,got,code
end
m=run("DCL DD N PKD(5,2) INIT(P'0'); DCL DD G BIN(2) INIT(0); DCL DD WENT BIN(2) INIT(0); DCL EXCM * EXCID(H'0C0A') BP(ONE);","CPYNV N,1234; RTX *; ONE: RTX *")
got=""; do x over m~cpu~people; if wordpos(x~word(1),"N G")>0 then got=got x~word(1)"="||x~subword(3); end; call is "after a size error the receiver has what is left",m~status got,"RETURNED  N=234.00 G=0"
m=run("DCL DD N PKD(5,2) INIT(P'0'); DCL DD G BIN(2) INIT(0); DCL EXCM * EXCID(H'0C0A') BP(ONE); DCL EXCM * EXCID(H'0C03') BP(TWO); DCL DD BIG PKD(31,0) INIT(P'1234567890123456789012345678901'); DCL DD V PKD(5,2) INIT(P'1');","CPYNV G,70000; RTX *; ONE: ADDN N,BIG,V; RTX *; TWO: CPYNV N,5")
got=""; do x over m~cpu~people; if wordpos(x~word(1),"N G")>0 then got=got x~word(1)"="||x~subword(3); end; call is "binary keeps its low bits; the alignment error is taken",m~status got,"RETURNED  N=5.00 G=4464"
do l over .array~of("BAD_DIRECTIVE|/* QPRCRTPG: *FAST */ ENTRY * EXT; RTX *; PEND;|*IGNDEC","BAD_LABEL|ENTRY * EXT; B =+9; PEND;|out of the program","BAD_OPERAND|DCL DD G BIN(2); ENTRY * EXT; TSTBTS G,1; PEND;|needs its conditions","NO_SUCH_CONDITION|DCL DD F CHAR(1); DCL SPCPTR P; ENTRY * EXT; CMPPTRE(I) P,P / HI(F); PEND;|EQ","NOT_ON_THIS_CHIP|ENTRY * EXT; NOOP; PEND;|template","BAD_OPERAND|DCL DD G BIN(2); DCL DD S CHAR(2); ENTRY * EXT; TRIML G,S,5; PEND;|string")
  parse var l code "|" text "|" hint; call onPaper code,text,hint
end
say .local~passed "passed," .local~failed "failed"; exit .local~failed>0
run: procedure; use arg t,more=""; signal on syntax name runNo
  if more\=="" then return go(t "ENTRY * EXT;" more"; PEND;")
  i=t~lastPos("DCL "); p=t~pos(";",i); return go(t~left(p) "ENTRY * EXT;" t~substr(p+1)"; RTX *; PEND;")
go: procedure; use arg t; m=.AsmMachines~build("ibm-mi",t); m~run(2000); return m
runNo: f=faultFrom(condition("O")); say "cannot build:" t~right(70) f~message f~hint; return .AsmMachines~build("ibm-mi","ENTRY * EXT; RTX *; PEND;")
onPaper: procedure; use arg code,text,hint
  signal on syntax name yes
  m=.AsmMachines~build("ibm-mi",text); call ok text~right(60) "- it was taken",.false; return
yes: f=faultFrom(condition("O")); call ok code text~right(60) "-" f~code f~message f~hint,f~code==code & (f~message f~hint)~pos(hint)>0; return
ok: procedure; use arg what,good
  if good then .local~passed=.local~passed+1; else do; .local~failed=.local~failed+1; say "FAILED" what; end
  return
is: procedure; use arg what,got,want
  if want=="?" then do; say "   ?" what "->" got; return; end
  call ok what,got==want
  if got\==want then do; say "   got " got~left(160)~strip; say "   want" want~left(160)~strip; end
  return
::requires "AsmMachines.cls"
::options digits 45

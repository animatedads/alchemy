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
/* ---- dev12: handlers that are routines, exception data, signals ---- */
info="DCL SPCPTR .I INIT(INFO); DCL DD INFO CHAR(304) BDRY(16); DCL DD PROV BIN(4) DEF(INFO) POS(1) INIT(304); DCL DD AVAIL BIN(4) DEF(INFO) POS(5); DCL DD ID CHAR(2) DEF(INFO) POS(9);",
  "DCL DD CMPL BIN(2) DEF(INFO) POS(11); DCL DD CVAL CHAR(32) DEF(INFO) POS(13); DCL DD KEY BIN(4) DEF(INFO) POS(45) INIT(0); DCL DD XD CHAR(16) DEF(INFO) POS(49);",
  "DCL DD PART BIN(2); DCL SPCPTR .V; DCL DD INV CHAR(46) BAS(.V); DCL PTR .SRC DEF(INV) POS(1); DCL DD SI BIN(2) DEF(INV) POS(33);",
  "DCL SPCPTR .R INIT(RET); DCL DD RET CHAR(19) BDRY(16); DCL PTR .RI DEF(RET) POS(1); DCL DD MBZ CHAR(1) DEF(RET) POS(17) INIT(X'00'); DCL DD ACT CHAR(2) DEF(RET) POS(18) INIT(X'0100');"
/* Leif Svalgaard's program for decimal errors ("MI Programming", Return from Exception): his run shows 404040, 00000F, 99999F, 99999F, 99998F */
sv=info 'DCL EXCM DEC-ERROR EXCID(H''0C02'', H''0C0A'', H''0C0B'') INT(ERROR) IMD CV("MCH"); DCL DD DATA CHAR(3); DCL DD NUMBER PKD(5,0) DEF(DATA) POS(1); DCL DD LOG CHAR(30) INIT(" "); DCL DD N BIN(2) INIT(1); DCL DD SAW BIN(2); DCL INSPTR .SHOW; ENTRY * EXT;',
  'CPYBREP DATA, " "; CALLI SHOW, *, .SHOW; ADDN(S) NUMBER, 1; CALLI SHOW, *, .SHOW; DIV(S) NUMBER, 0; CALLI SHOW, *, .SHOW; ADDN(S) NUMBER, 1; CALLI SHOW, *, .SHOW; SUBN(S) NUMBER, 1; CALLI SHOW, *, .SHOW; RTX *;',
  'ENTRY ERROR INT; RETEXCPD .I, X''01''; CMPBLA(B) ID, X''0C02''/NEQ(=+2); CPYNV(B) NUMBER, 00000/ZER(=+2);: CPYNV NUMBER, 99999;: SUBN PART, AVAIL, 46; ADDSPP .V, .I, PART; CPYNV SAW, SI; CPYBWP .RI, .SRC; RTNEXCP .R;',
  'ENTRY SHOW INT; CVTHC LOG(N:6), DATA; ADDN(S) N, 6; B .SHOW; PEND;'
m=go(sv); got=m~status; if m~fault\==.nil then got=m~fault~code m~fault~message; else do x over m~cpu~people; if wordpos(x~word(1),"LOG SAW")>0 then got=got x~subword(3); end
call is "Svalgaard's handler, his five values",got,"RETURNED '40404000000F99999F99999F99998F' 7"
a=snap(m); do while m~back; end; do while m~forward; end; call is "back over handlers and forward",snap(m),a
/* his program for signals: an own exception with data, taken at a branch point */
sig='DCL SPCPTR .MR INIT(MR); DCL DD MR CHAR(16) BDRY(16); DCL PTR .MI DEF(MR) POS(1); DCL SPCPTR .MS INIT(MS); DCL DD MS CHAR(32); DCL DD M1 BIN(4) DEF(MS) POS(1) INIT(1); DCL DD M2 BIN(4) DEF(MS) POS(5) INIT(0); DCL DD M3 BIN(4) DEF(MS) POS(9) INIT(0);',
  'DCL DD M4 BIN(4) DEF(MS) POS(13) INIT(0); DCL DD M5 BIN(4) DEF(MS) POS(17) INIT(1); DCL DD M6 BIN(4) DEF(MS) POS(21) INIT(0); DCL DD M7 BIN(4) DEF(MS) POS(25) INIT(0); DCL DD M8 BIN(4) DEF(MS) POS(29) INIT(16);',
  'DCL SPCPTR .SG INIT(SG); DCL DD SG CHAR(20) BDRY(16); DCL PTR .TO DEF(SG) POS(1); DCL DD OPT CHAR(1) DEF(SG) POS(17) INIT(X''00''); DCL DD O2 CHAR(1) DEF(SG) POS(18) INIT(X''00''); DCL DD FIRST BIN(2) DEF(SG) POS(19) INIT(1);',
  'DCL SPCPTR .D INIT(DAT); DCL DD DAT CHAR(64) BDRY(16); DCL DD DP BIN(4) DEF(DAT) POS(1) INIT(64); DCL DD DID CHAR(2) DEF(DAT) POS(9); DCL DD DCS BIN(2) DEF(DAT) POS(11); DCL DD DCV CHAR(32) DEF(DAT) POS(13); DCL DD DXD CHAR(16) DEF(DAT) POS(49);',
  'DCL DD OUT CHAR(16); DCL DD F CHAR(1) INIT("-"); DCL DD G CHAR(1) INIT("-");' info
do l over .array~of('DCL EXCM MY EXCID(H''7777'') BP(GOT) IMD CV("LSV");|SIGEXCP .SG, .D; GOT: RETEXCPD .I, X''00''; CPYBLA OUT, XD|OUT|''Exception Data  ''',-
  'DCL EXCM MY EXCID(H''7777'') BP(GOT) IMD CV("XYZ");|SIGEXCP .SG, .D; GOT: RTX *|OUT|SIGNALLED',-
  'DCL EXCM MY EXCID(H''7777'') BP(GOT) IMD CV("XYZ");|CPYBLA OPT, X''40''; SIGEXCP(I) .SG, .D / IGN(F); RTX *; GOT: RTX *|F|''1''',-
  'DCL EXCM MY EXCID(H''7700'') BP(GOT) IGN;|SIGEXCP(I) .SG, .D / IGN(F), DFR(G); RTX *; GOT: RTX *|F|''1''',-
  'DCL EXCM MY EXCID(H''7777'') BP(GOT) DFR;|SIGEXCP(I) .SG, .D / IGN(F), DFR(G); RTX *; GOT: RTX *|G|''1''',-
  'DCL EXCM MY EXCID(H''7777'') BP(GOT) DFR;|TESTEXCP(I) .I, MY / SGN(F); SIGEXCP .SG, .D; TESTEXCP(I) .I, MY / SGN(G); CPYBLA OUT, XD; CATX; GOT: RTX *|OUT|''Exception Data  ''',-
  'DCL EXCM MY EXCID(H''7777'') BP(GOT) DFR;|TESTEXCP(I) .I, MY / SGN(F); SIGEXCP .SG, .D; TESTEXCP(I) .I, MY / SGN(G); RTX *; GOT: RTX *|F|''0''',-
  'DCL EXCM A1 EXCID(H''7777'') BP(GOT) IMD; DCL EXCM A2 EXCID(H''7777'') BP(TWO) IMD;|CPYNV FIRST, 2; CPYBLA OPT, X''20''; SIGEXCP .SG, .D; GOT: CPYBLA F, "1"; RTX *; TWO: CPYBLA F, "2"|F|''2''',-
  'DCL EXCM MY EXCID(H''7777'') INT(H) IMD;|SIGEXCP .SG, .D; CPYBLA F, "a"; RTX *; ENTRY H INT; CPYBWP .RI, .TO; RTNEXCP .R|F|''a''',-
  'DCL EXCM MY EXCID(H''7777'') INT(H) IMD;|SIGEXCP .SG, .D; CPYBLA F, "a"; RTX *; ENTRY H INT; CPYBWP .RI, .TO; CPYBLA ACT, X''0200''; RTNEXCP .R; CPYBLA G, "u"|G|''u''')
  parse var l mon "|" code "|" name "|" want
  m=go(sig mon 'ENTRY * EXT; MATINVAT .MR, *, .MS; CPYBWP .TO, .MI; CPYBLA DID, X''7777''; CPYNV DCS, 3; CPYBLAP DCV, "LSV", " "; CPYBLAP DXD, "Exception Data", " ";' code~changestr("CATX;","")'; RTX *; PEND;')
  got=m~status; if m~fault\==.nil then got=m~fault~code; else do x over m~cpu~people; if x~word(1)==name then got=x~subword(3); end
  call is code~left(70),got,want
end
do l over .array~of("RETURNED 234.00 1|EXCID(H'0C0A') BP(X) IGN|CPYNV N, 1234; CPYNV G, 1","DECIMAL_DATA|EXCID(H'0C02') BP(X) IGN|CPYBLA N, 'ABC'; CPYNV G, N","RETURN_INSTRUCTION|EXCID(H'0C02') BP(X)|RTNEXCP .R","NO_EXCEPTION|EXCID(H'0C02') BP(X)|RETEXCPD .I, X'00'","INVOCATION_ADDRESS|EXCID(H'0C0B') INT(H)|DIV N, 1, 0",-
  "RETURNED 0.00 5|EXCID(H'2C01') BP(X)|CPYNV N, 0; RTNEXCP .R")
  parse var l want "|" mon "|" code
  m=go(info "DCL DD N PKD(5,2) INIT(P'0'); DCL DD G BIN(2) INIT(0); DCL EXCM E" mon"; ENTRY * EXT;" code"; RTX *; X: CPYNV G, 5; RTX *; ENTRY H INT; RTNEXCP .R; PEND;")
  got=m~status; if m~fault\==.nil then got=m~fault~code; else do x over m~cpu~people; if wordpos(x~word(1),"N G")>0 then got=got x~subword(3); end
  call is mon code,got,want
end
/* ---- dev13: arguments for routines inside, scalar parameters, MODEXCPD ---- */
pl="DCL DD A PKD(5,2) INIT(P'1.50'); DCL DD B PKD(5,2) INIT(P'2.25'); DCL DD R PKD(7,2); DCL DD R2 PKD(7,2); DCL DD T CHAR(6) INIT('ABCDEF'); DCL DD U CHAR(3); DCL SPCPTR Q; DCL DD G BIN(2) INIT(0);",
  "DCL DD X PKD(5,2) PARM; DCL DD Y PKD(5,2) PARM; DCL DD Z PKD(7,2) PARM; DCL OL PL (X, Y, Z) PARM INT; DCL OL A1 (A, B, R) ARG; DCL OL A2 (B, B, R2) ARG; DCL OL A3 (A, B) ARG; DCL INSPTR .RET;",
  "DCL SPCPTR P PARM; DCL OL PP (P) PARM INT; DCL DD W CHAR(3) BAS(P); DCL OL AQ (Q) ARG; DCL OL AT (T) ARG; DCL EXCM M EXCID(H'0802', H'0C0B') BP(TOOK) IMD;"
do l over .array~of("CALLI SUM, A1, .RET; CALLI SUM, A2, .RET|R|3.75","CALLI SUM, A1, .RET; CALLI SUM, A2, .RET|R2|4.50","CALLI SUM, A1, .RET; CPYNV A, 5; CALLI SUM, A1, .RET|R|7.25","SETSPP Q, T; ADDSPP Q, Q, 2; CALLI FIRST, AQ, .RET|U|'CDE'",-
  "CALLI SUM, A3, .RET|G|5","CALLI SUM, *, .RET|G|PARAMETER_REFERENCE","CALLI FIRST, AT, .RET|G|5","CALLI NONE, A3, .RET|G|5","MODEXCPD M, X'2000', X'01'; CALLI SUM, A3, .RET|G|ARGUMENT_LIST","MODEXCPD M, X'2000', X'01'; MODEXCPD M, X'A000', X'01'; DIV R, A, 0|G|5",-
  "MODEXCPD M, X'0000', X'01'; CALLI SUM, A3, .RET|G|ARGUMENT_LIST","MODEXCPD M, X'6000', X'01'|G|TEMPLATE_VALUE","MODEXCPD M, X'A000', X'02'|G|NOT_MODELLED")
  parse var l code "|" name "|" want
  m=go(pl "ENTRY * EXT;" code"; RTX *; TOOK: CPYNV G, 5; RTX *; ENTRY SUM (PL) INT; ADDN Z, X, Y; B .RET; ENTRY FIRST (PP) INT; CPYBLA U, W; B .RET; ENTRY NONE INT; B .RET; PEND;")
  got=m~status; if m~fault\==.nil then got=m~fault~code; else do x over m~cpu~people; if x~word(1)==name then got=x~subword(3); end
  call is code,got,want
end
m=.AsmMachines~build("ibm-mi","DCL DD N PKD(5,2) PARM; DCL DD S CHAR(4) PARM; DCL OL L (N, S) PARM EXT; ENTRY * (L) EXT; ADDN(S) N, 1; CPYBLA S, 'done'; RTX *; PEND;"); m~cpu~setRegister("N",2); m~run(9)
call is "scalars as parameters of the program",m~status m~cpu~results~toString("L",";"),"RETURNED N = 3.00;S = 'done'"
call onPaper "BAD_OPERAND","DCL DD N PKD(5,2) PARM; ENTRY * EXT; RTX *; PEND;","no parameter list names it"
call onPaper "BAD_OPERAND","DCL DD N BIN(2); DCL OL L (N) PARM INT; ENTRY * EXT; RTX *; PEND;","not declared with PARM"
call onPaper "BAD_OPERAND","DCL DD N BIN(2); DCL INSPTR I; ENTRY * EXT; CALLI F, N, I; ENTRY F INT; PEND;","cannot take"
call onPaper "NO_SUCH_CONDITION","DCL SPCPTR P; DCL DD F CHAR(1); ENTRY * EXT; SIGEXCP(I) P, P / NIGN(F); PEND;","cannot be negated"
call onPaper "BAD_OPERAND","DCL SPCPTR P; DCL DD F CHAR(1); ENTRY * EXT; TESTEXCP(I) P, F / SGN(F); PEND;","exception monitor"
say .local~passed "passed," .local~failed "failed"; exit .local~failed>0
snap: procedure; use arg m
  t=m~steps m~status m~cpu~pc
  do x over m~memories; do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  return t
run: procedure; use arg t,more=""; signal on syntax name runNo
  if more\=="" then return go(t "ENTRY * EXT;" more"; PEND;")
  i=t~lastPos("DCL "); p=t~pos(";",i); return go(t~left(p) "ENTRY * EXT;" t~substr(p+1)"; RTX *; PEND;")
go: procedure; use arg t; signal on syntax name goNo; m=.AsmMachines~build("ibm-mi",t); m~run(2000); return m
goNo: f=faultFrom(condition("O")); say "cannot build: line" f~line f~code f~message f~hint; say "  " f~source; return .AsmMachines~build("ibm-mi","ENTRY * EXT; RTX *; PEND;")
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

/* test_mi_objects.rex - the Machine Interface: numbers laid out as text, arrays searched, options in mid-program, spaces and independent indexes (dev15).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~passed=0; .local~failed=0
/* Leif Svalgaard, "MI Programming", The EDIT MI-Instruction: his masks for six COBOL pictures, and what COBOL shows for -1234567.89 and -1.23; the sixth takes 11 digits, so its number has 11 and not 9 */
do l over .array~of("AF40AE60AEAAB36BAEAAAAAAB36BAEAAAAAAB34BAEAAAA|-1,234,567.89|-0,000,001.23","B14040AE60AEB2B2B06BAEB2B2B2B06BAEB2B2AAB34BAEAAAA|-1,234,567.89|        -1.23",-
  "AAB36BAEAAAAAAB36BAEAAAAAAB34BAEAAAAAF40AE60AE|1,234,567.89-|0,000,001.23-","B140AEAEB2B06BAEB2B2B2B06BAEB2B2AAB34BAEAAAAAF40AE60AE|1,234,567.89-|        1.23-",-
  "AAB340AEAAAAAAB340AEAAAAAAB34BAEAAAAAF4EAE60AE|1 234 567.89-|0 000 001.23-","B15CAEAEB2B2B2B2B2B2B2B2AAB34BAEAAAAAF40AE60AE|**1234567.89-|********1.23-")
  parse var l mask "|" one "|" two; t=""
  do v over .array~of("-1234567.89","-1.23"); m=go("DCL DD N PKD("9+2*(mask~left(4)=="B15C")",2) INIT(P'"v"'); DCL DD R CHAR("one~length"); ENTRY * EXT; EDIT R, N, X'"mask"'; RTX *; PEND;"); t=t"|"value(m,"R"); end
  call is "mask" mask,t,"|'"one"'|'"two"'"
end
/* his MIEDTNBR: edited, then moved to the left; the sample run shows [        -1.23] [-1.23               ] */
m=go("DCL DD RECEIVER CHAR(13); DCL DD NUMBER PKD(9,2); DCL DD PICTURE CHAR(25) INIT(X'B14040AE60AEB2B2B06BAEB2B2B2B06BAEB2B2AAB34BAEAAAA'); DCL DD MSG-TEXT CHAR(39); DCL DD PARM-NBR PKD(15,5) INIT(P'-1.23'); ENTRY * EXT;",
  "CPYNV NUMBER, PARM-NBR; EDIT RECEIVER, NUMBER, PICTURE; CPYBLAP MSG-TEXT, '[', ' '; CPYBLAP MSG-TEXT(2:14), RECEIVER, ']'; DCL DD WHERE BIN(2); DCL DD LENGTH BIN(2); VERIFY(B) WHERE, RECEIVER, ' '/ZER(=+3);",
  "SUBN LENGTH, 14, WHERE; CPYBOLAP RECEIVER, RECEIVER(WHERE:LENGTH), ' ';: CPYBLA MSG-TEXT(18:1), '['; CPYBLAP MSG-TEXT(19:14), RECEIVER, ']'; RTX *; PEND;")
call is "MIEDTNBR",value(m,"MSG-TEXT")~strip("T","'")~strip("T","?")~left(33),"'[        -1.23]  [-1.23        ]"
/* what a mask says, one piece at a time: source | mask | result or refusal */
do l over .array~of("BIN(2)|7|B15CAEAEB2B2B2B2B2|****7","BIN(2)|-7|B1405BAE5BAEB2B2B2B2B2B2|    $7","BIN(2)|0|B140AEAEB2B2B2B2B2|     ","BIN(4)|-12345|AAAAAAAAAAAAAAAAAAAB|000001234N","PKD(3,0)|P'12'|AAAAAA|012",-
  "PKD(4,0)|P'12'|AAAAAAAA|0012","ZND(3,1)|Z'-1.2'|AAAAAD|01K","ZND(3,1)|Z'1.2'|AAAAAC|012","PKD(3,0)|P'0'|B14060AEAEB2B2B2B2|    ","PKD(3,0)|P'0'|B1404EAE60AEB2B2B2B2B34BAE|   +.","PKD(1,0)|P'5'|015B01AA5B01|EDIT_MASK",-
  "PKD(1,0)|P'5'|01AF5B01D001AA|$5","PKD(1,0)|P'-5'|01AF5B01D001AA|}5","PKD(3,0)|P'12'|AAAA|EDIT_DIGITS","PKD(3,0)|P'12'|AAAAAAAA|EDIT_DIGITS","PKD(3,0)|P'12'|AAB2B2|EDIT_MASK","PKD(3,0)|P'12'|B2B140AEAEB2B2|EDIT_MASK",-
  "PKD(3,0)|P'12'|B140AEAEB140AEAEB2B2B2|EDIT_MASK","PKD(3,0)|P'12'|B140AE6060AEB2AAAAAA|LENGTH_CONFORMANCE","PKD(3,0)|P'12'|B34BAAAAAA|EDIT_MASK","PKD(3,0)|P'12'|C1AAAAAA|EDIT_MASK","PKD(3,0)|P'12'|B2B06BAEB2B2|  12","PKD(3,0)|P'123'|B2B06BAEB2B2|1,23")
  parse var l type "|" v "|" mask "|" want
  n=max(1,want~length); if want==want~upper & want~pos("_")>0 then n=3
  m=go("DCL DD N" type "INIT("v"); DCL DD R CHAR("n"); DCL CON M CHAR("mask~length%2") INIT(X'"mask"'); ENTRY * EXT; EDIT R, N, M; RTX *; PEND;")
  got=m~status; if m~fault\==.nil then got=m~fault~code; else do; got=value(m,"R"); want="'"want"'"; end
  call is "EDIT" type v mask,got,want
end
/* the other way: text into a number */
do l over .array~of("'$-1,234.50'|*|-1234.50","'  12-'|*|-12.00","'$ + 12.34'|*|12.34","'-.5'|*|-0.50","'12.'|*|12.00","'1,234,567'|*|1234567.00","'EUR 1.234,5'|*|CONVERSION","'E 1.234,5'|'E.,'|1234.50","'12 '|*|CONVERSION","'1,23'|*|CONVERSION","'1234,567'|*|CONVERSION",-
  "'-12-'|*|CONVERSION","'-$12'|*|CONVERSION","'$'|*|CONVERSION","'.'|*|CONVERSION","'1.2.3'|*|CONVERSION","'1 2'|*|CONVERSION","'99999999'|*|SIZE","'1.999'|*|1.99")
  parse var l t "|" k "|" want; call is "CVTEFN" t k,run("DCL DD N PKD(9,2); DCL DD S CHAR("t~length-2") INIT("t");","CVTEFN N, S," k,"N"),want
end
/* arrays */
arr="DCL DD T(5) CHAR(4) INIT('abcd', 'xbcd', 'abzz', 'ab', 'cdab'); DCL DD Z(0:3) BIN(2) INIT(5, 7, 5, 9); DCL DD R BIN(2); DCL DD Q(3) BIN(2); DCL DD Q1 BIN(2) DEF(Q) POS(1); DCL DD Q2 BIN(2) DEF(Q) POS(3); DCL DD Q3 BIN(2) DEF(Q) POS(5); DCL DD L BIN(2) INIT(3);",
  "DCL DD S CHAR(10) INIT('aXbXXcddXd'); DCL DD F CHAR(1) INIT('-'); DCL DD I BIN(4); DCL DD W CHAR(2) INIT('ab') BDRY(8); DCL DD B1 CHAR(1) INIT(X'0F'); DCL DD B2 CHAR(1) INIT(X'FF'); DCL DD V(2) CHAR(2);"
do l over .array~of("SEARCH R, T, 'ab', 1|R|1","SEARCH R, T, 'cd', L|R|1","SEARCH Q, T, 'ab', 1|Q3|4","SEARCH Q, T, 'ab', 3|Q1|5","SEARCH Q, T, 'ab', 3|Q2|0","SEARCH R, Z, X'0009', 1|R|3","SEARCH R, Z, X'0001', 1|R|-1","SEARCH R, T, 'abcde', 1|R|LENGTH_CONFORMANCE",-
  "SEARCH R, T, 'cd', 4|R|LENGTH_CONFORMANCE","SEARCH R, T, 'a', 5|R|SCALAR_VALUE","SEARCH R, T, 'a', 0|R|SCALAR_VALUE","SEARCH(I) R, T, 'yy', 1 / ZER(F)|F|'1'","SEARCH(I) R, T, W, 1 / POS(F)|F|'1'","SEARCH Q(2), T, 'xb', 1; CPYNV Q(1), 0|Q2|2",-
  "SEARCH R, V, 'a', 1|R|UNINITIALISED","SCAN Q, S, 'X'|Q3|5","SCAN Q, S, 'XX'|Q1|4","SCAN Q, S, 'XX'|Q2|0","SCAN R, W, 'abc'|R|LENGTH_CONFORMANCE","VERIFY Q, S, 'abcd'|Q2|4","VERIFY Q, S, 'abcX'|Q3|10","VERIFY R, S, 'abcdX'|R|0","SCAN(I) Q, S, 'q' / ZER(F)|F|'1'",-
  "CAI I, 3, 4, 10|I|33","CAI I, R, 1, 7|I|UNINITIALISED","TSTBUM(I) B1, X'F0' / ZER(F)|F|'1'","TSTBUM(I) B2, X'81' / ONES(F)|F|'1'","TSTBUM(I) B1, X'81' / MXD(F)|F|'1'","TSTBUM(I) S, X'00' / ZER(F)|F|'1'","TSTBUM(I) S, X'81' / NONES(F)|F|'0'",-
  "CMPSW(I) W, S(1:2), 'pq' / EQ(F)|W|'aX'","CMPSW(I) S(1:2), W, 'pq' / EQ(F)|W|'ab'","CPYBLA S, 'ab'; CMPSW(I) S(1:2), W, 'pq' / EQ(F)|W|'pq'","CPYBLA S, 'ab'; CMPSW(I) S(1:2), W, 'pq' / EQ(F)|F|'1'","CMPSW(I) S(1:3), S(4:3), 'pqr' / EQ(F)|F|OPERAND_LENGTH","CMPSW(I) W, S(2:2), 'pq' / EQ(F)|W|UNDEFINED_RESULT")
  parse var l code "|" name "|" want; call is code~left(60),run(arr,code,name),want
end
/* options from one place of the program to another; IBM: such an instruction is not counted, and nobody may branch to it */
o="DCL DD T(3) BIN(2) INIT(1, 2, 3); DCL DD AFTER BIN(2) INIT(44); DCL DD I BIN(2) INIT(4); DCL DD N BIN(2) INIT(0); DCL DD P PKD(3,0); DCL DD PC CHAR(2) DEF(P); DCL DD B BIN(2); DCL DD S CHAR(4) INIT('abcd'); DCL SPCPTR X; DCL SPCPTR Y; DCL DD F CHAR(1) INIT('-'); DCL DD G CHAR(17) BDRY(16);"
do l over .array~of("CPYNV N, T(I)|N|OUTSIDE_ARRAY","OVRPGATR 1, 3; CPYNV N, T(I)|N|44","OVRPGATR 1, 2; CPYNV N, T(I)|N|UNDEFINED_RESULT","OVRPGATR 1, 3; CPYNV N, T(I); OVRPGATR 1, 4; CPYNV N, T(I)|N|OUTSIDE_ARRAY","OVRPGATR 1, 3; OVRPGATR 1, 1; CPYNV N, T(I)|N|OUTSIDE_ARRAY",-
  "OVRPGATR 2, 2; CPYBLA F, S(5:1)|N|UNDEFINED_RESULT","OVRPGATR 2, 2; OVRPGATR 2, 3; CPYBLA F, S(5:1)|N|OUTSIDE_STRING","CPYNV B, 40000|B|SIZE","OVRPGATR 3, 1; CPYNV B, 40000|B|-25536","OVRPGATR 3, 1; OVRPGATR 3, 2; CPYNV B, 40000|B|SIZE",-
  "CPYBLA PC, 'AB'; CPYNV N, P|N|DECIMAL_DATA","OVRPGATR 4, 1; CPYBLA PC, X'A12F'; CPYNV N, P|N|12","B =+2; CPYNV N, 1; CPYNV N, 2|N|2","B =+2; OVRPGATR 3, 1; CPYNV N, 1; CPYNV B, 5|N|0","CPYBWP G(2:16), G(1:16)|N|BOUNDARY_ALIGNMENT",-
  "CPYBLAP G, 'q', 'r'; CPYBWP G(1:4), G(2:4)|F|BOUNDARY_ALIGNMENT","OVRPGATR 5, 2; CPYBLAP G, 'q', 'r'; CPYBWP G(1:4), G(2:4); CPYBLA F, G|F|'r'","CMPPSPAD(I) X, Y / EQ(F)|F|POINTER_NOT_SET","OVRPGATR 6, 2; CMPPSPAD(I) X, Y / EQ(F)|F|'1'",-
  "OVRPGATR 6, 2; SETSPP X, N; CMPPSPAD(I) X, Y / EQ(F)|F|'0'","OVRPGATR 6, 2; SETSPP X, N; CMPPSPAD(I) X, Y / HI(F)|F|UNDEFINED_RESULT","SETSPPD X, S, 3; SETSPPO X, 0; SETSPP X, S; SETSPPD Y, S, 3; SUBSPPFO N, Y, X|N|3")
  parse var l code "|" name "|" want; call is code~left(60),run(o,code,name),want
end
call onPaper "BAD_LABEL","DCL DD N BIN(2); ENTRY * EXT; B X; X: OVRPGATR 1, 2; CPYNV N, 1; PEND;","may not be branched to"
call onPaper "BAD_OPERAND","DCL DD N BIN(2); DCL DD T(3) BIN(2); ENTRY * EXT; CPYNV N, T; PEND;","is an array"
call onPaper "BAD_OPERAND","DCL DD N PKD(5,0); DCL DD T(3) BIN(2); ENTRY * EXT; SEARCH N, T, 1, 1; PEND;","binary variable"
/* how many arguments; more automatic storage */
sub="/* QPRCRTPG: SUB */ DCL DD N BIN(2) PARM; DCL DD A CHAR(3) PARM; DCL DD B CHAR(3) PARM; DCL OL L (N, A, B) PARM EXT MIN(1); ENTRY * (L) EXT; STPLLEN N; RTX *; PEND;"
two="DCL DD N BIN(2); DCL DD A CHAR(3) INIT('abc'); DCL DD B CHAR(3) INIT('def'); DCL OL L (N, A, B) ARG MIN(1); DCL OL M (N, A) ARG; DCL SYSPTR P INIT('SUB', TYPE(PGM));"
do l over .array~of("CALLX P, L, *|3","SETALLEN L, 2; CALLX P, L, *|2","SETALLEN L, 1; CALLX P, L, *; SETALLEN L, 3; CALLX P, L, *|3","SETALLEN L, 0; CALLX P, L, *|ARGUMENT_LIST","SETALLEN L, 4|SCALAR_VALUE")
  parse var l code "|" want; m=go(two "ENTRY * EXT;" code"; RTX *; PEND;" sub); call is code,outcome(m,"N"),want
end
call onPaper "BAD_OPERAND",two "ENTRY * EXT; SETALLEN M, 1; PEND;","ARG and MIN"
a="DCL DD V CHAR(8) AUTO INIT('12345678'); DCL SPCPTR X; DCL SPCPTR Y; DCL DD W CHAR(4) BAS(X); DCL DD N BIN(4); DCL DD R CHAR(4) INIT('----');"
do l over .array~of("MODASA X, 40; CPYBLA W, 'more'; CPYBLA R, W|R|'more'","MODASA X, 40; CMPBLA(I) W, R / EQ(R)|R|UNINITIALISED","MODASA X, 40; MODASA Y, 8; SUBSPPFO N, Y, X|N|48","MODASA X, 40; MODASA *, -40; MODASA Y, 8; SUBSPPFO N, Y, X|N|0","MODASA *, -16|N|SCALAR_VALUE","MODASA X, 40; MODASA *, -64|N|SCALAR_VALUE",-
  "MODASA X, 7000000|N|AUTOMATIC_STORAGE","MODASA *, 0; CPYNV N, 1|N|1")
  parse var l code "|" name "|" want; call is code~left(60),run(a,code,name),want
end
/* Svalgaard's MICMBSRT, which sorts a table that it declares with one element, called with his random numbers */
srt="/* QPRCRTPG: MICMBSRT */ DCL SPCPTR .PARM1 PARM; DCL DD PARM1 CHAR(5) BAS(.PARM1); DCL DD PARM-NBR-ELEMENTS PKD(7,0) DEF(PARM1) POS(1); DCL DD PARM-DIRECTION CHAR(1) DEF(PARM1) POS(5); DCL SPCPTR .PARM2 PARM; DCL DD ELEMENT(1) CHAR(10) BAS(.PARM2);",
  "DCL DD KEY (1) CHAR(10) BAS(.PARM2); DCL OL PARMS(.PARM1, .PARM2) EXT PARM MIN(2); DCL DD SWAP-FLAG CHAR(1); DCL DD JUMP-SIZE BIN(4); DCL DD SWEEP-END BIN(4); DCL DD ITEM-NBR BIN(4); DCL DD COMP-NBR BIN(4); ENTRY * (PARMS) EXT; OVRPGATR 1, 2;",
  "CPYNV JUMP-SIZE, PARM-NBR-ELEMENTS; SORT-JUMP: CMPNV(B) JUMP-SIZE, 1/HI(SORT-SWEEP); CMPBLA(B) SWAP-FLAG, 'S'/NEQ(RETURN); SORT-SWEEP: MULT(S) JUMP-SIZE, 10; ADDN(S) JUMP-SIZE, 3; DIV(S) JUMP-SIZE, 13; SUBN SWEEP-END, PARM-NBR-ELEMENTS, JUMP-SIZE;",
  "CPYBLA SWAP-FLAG, ' '; CPYNV(B) ITEM-NBR, 0/ZER(SORT-COMPARE); SORT-SWAP: EXCHBY ELEMENT(ITEM-NBR), ELEMENT(COMP-NBR); CPYBLA SWAP-FLAG, 'S'; SORT-COMPARE: ADDN(S) ITEM-NBR, 1; CMPNV(B) ITEM-NBR, SWEEP-END/HI(SORT-JUMP);",
  "ADDN COMP-NBR, ITEM-NBR, JUMP-SIZE; CMPBLA(B) PARM-DIRECTION, 'D'/EQ(DESCENDING-SORT-COMPARE); ASCENDING-SORT-COMPARE: CMPBLA(B) KEY(ITEM-NBR), KEY(COMP-NBR)/HI(SORT-SWAP), NHI(SORT-COMPARE);",
  "DESCENDING-SORT-COMPARE: CMPBLA(B) KEY(ITEM-NBR), KEY(COMP-NBR)/LO(SORT-SWAP), NLO(SORT-COMPARE); RETURN: RTX *; PEND;"
main="DCL SPCPTR .CONTROL INIT(CONTROL); DCL DD CONTROL CHAR(5); DCL DD CTRL-NBR-ELEMENTS PKD(7,0) DEF(CONTROL) POS(1); DCL DD CTRL-DIRECTION CHAR(1) DEF(CONTROL) POS(5); DCL SPCPTR .TABLE INIT(TABLE); DCL DD TABLE(20) ZND(10,0); DCL SYSPTR .COMBSORT INIT('MICMBSRT', TYPE(PGM));",
  "DCL OL COMBSORT(.CONTROL, .TABLE) ARG; DCL DD RND-RESULT PKD(7,0); DCL DD RND-PRODUCT PKD(15,0); DCL DD RND-MODULUS PKD(7,0) INIT(P'+2099863'); DCL DD RND-MULTIPLIER PKD(7,0) INIT(P'+1005973'); DCL DD RND-INCREMENT PKD(7,0) INIT(P'+443771'); DCL DD NBR BIN(4); DCL DD N BIN(4) INIT(20);",
  "ENTRY * EXT; CPYNV RND-RESULT, 314159; CPYNV NBR, 0; NEXT-ELEMENT: MULT RND-PRODUCT, RND-MULTIPLIER, RND-RESULT; ADDN(S) RND-PRODUCT, RND-INCREMENT; REM RND-RESULT, RND-PRODUCT, RND-MODULUS; ADDN(S) NBR, 1; CPYNV TABLE(NBR), RND-RESULT; CMPNV(B) NBR, N/LO(NEXT-ELEMENT);",
  "CPYNV CTRL-NBR-ELEMENTS, N; CPYBLA CTRL-DIRECTION, 'ASCENDING'; CALLX .COMBSORT, COMBSORT, *; RTX *; PEND;"
do way over .array~of("ASCENDING","DESCENDING")
  m=go(main~changestr("ASCENDING",way) srt); x=314159; w=.array~new; do 20; x=(1005973*x+443771)//2099863; w~append(right(x,10,"0")); end
  w=w~sort; if way="DESCENDING" then do; u=.array~new; do j=20 to 1 by -1; u~append(w[j]); end; w=u; end; t=m~status; if m~fault\==.nil then t=t m~fault~code m~fault~message
  p=m~cpu~placeOf("TABLE"); call is "MICMBSRT" way,t p[1]~peek(p[2],200)~left(200)~c2x~translate("","F"," ")~space(0)~changestr("F",""),"RETURNED" w~toString("L","")
end
/* ---- spaces.  T is a creation template: name, options, size, first value ---- */
sp="DCL DD T CHAR(96) BDRY(16) INIT(X'"copies("00",96)"'); DCL DD TSUB CHAR(1) DEF(T) POS(10) INIT(X'EF'); DCL DD TNAME CHAR(30) DEF(T) POS(11) INIT('WORK'); DCL DD TOPT CHAR(4) DEF(T) POS(41) INIT(X'40000000'); DCL DD TSIZE BIN(4) DEF(T) POS(49) INIT(100);",
  "DCL DD TFIRST CHAR(1) DEF(T) POS(53) INIT('.'); DCL DD TPERF CHAR(4) DEF(T) POS(54); DCL SPCPTR .T INIT(T); DCL SYSPTR S; DCL SYSPTR S2; DCL SPCPTR P; DCL SPCPTR Q; DCL DD W CHAR(8) BAS(P); DCL DD V BIN(4) BAS(P); DCL SPCPTR PP BAS(P); DCL DD G CHAR(8) INIT('--------'); DCL DD N BIN(4) INIT(0);",
  "DCL DD M CHAR(28) BDRY(4) INIT(X'"copies("00",28)"'); DCL DD MSEL CHAR(4) DEF(M) POS(1); DCL DD MATT CHAR(4) DEF(M) POS(5); DCL DD MSIZE BIN(4) DEF(M) POS(13) INIT(8192); DCL DD MFIRST CHAR(1) DEF(M) POS(17) INIT('*'); DCL DD OUT CHAR(128) BDRY(16); DCL DD OPROV BIN(4) DEF(OUT) POS(1) INIT(128);",
  "DCL DD OAVAIL BIN(4) DEF(OUT) POS(5); DCL DD OTYPE CHAR(2) DEF(OUT) POS(9); DCL DD ONAME CHAR(8) DEF(OUT) POS(11); DCL DD OSIZE BIN(4) DEF(OUT) POS(49); DCL DD OMAX BIN(4) DEF(OUT) POS(113); DCL DD PTYPE CHAR(1) DEF(OUT) POS(9); DCL DD PNAME CHAR(8) DEF(OUT) POS(44); DCL DD POFF BIN(4) DEF(OUT) POS(74);",
  "DCL SPCPTR .OUT INIT(OUT); DCL INSPTR IP INIT(E); DCL SYSPTR ME INIT('MAIN', TYPE(PGM)); DCL DD F CHAR(1) INIT('-');"
do l over .array~of("CRTS S, .T; SETSPPFP P, S; CPYBLA G, W|G|'........'","CRTS S, .T; SETSPPFP P, S; CPYBLA W, 'abcd'; ADDSPP P, P, 2; CPYBLA G, W|G|'cd......'","CRTS S, .T; SETSPPFP P, S; ADDSPP P, P, 92; CPYBLA W, 'last'; CPYBLA G, W|G|'last....'",-
  "CRTS S, .T; SETSPPFP P, S; ADDSPP P, P, 93; CPYBLA G, W|G|SPACE","CRTS S, .T; SETSPPFP P, S; ADDSPP P, P, 97; CPYNV V, 5|G|SPACE","CRTS S, .T; SETSPPFP P, S; SUBSPP P, P, 1|G|SPACE","CRTS S, .T; SETSPPFP P, S; ADDSPP P, P, 16777184; CPYNV N, 1|N|1","CRTS S, .T; SETSPPFP P, S; ADDSPP P, P, 16777216|G|SPACE",-
  "CPYBLA TOPT, X'40020000'; CRTS S, .T; SETSPPFP P, S; ADDSPP P, P, 97; CPYNV V, 5; MATS .OUT, S|OSIZE|4096","CPYBLA TOPT, X'00020000'; CRTS S, .T|G|TEMPLATE_VALUE","CPYBLA TOPT, X'40040000'; CRTS S, .T; SETSPPFP P, S; CPYNV N, V|N|UNINITIALISED","CPYBLA TOPT, X'60000000'; CRTS S, .T|N|NOT_MODELLED",-
  "CPYBLA TOPT, X'48000000'; CRTS S, .T|N|TEMPLATE_VALUE","CPYBLA TSUB, X'01'; CRTS S, .T|N|TEMPLATE_VALUE","CPYNV TSIZE, 0; CPYBLA TOPT, X'00000000'; CRTS S, .T|N|TEMPLATE_VALUE","CPYNV TSIZE, 16777185; CRTS S, .T|N|TEMPLATE_VALUE","CPYNV TSIZE, 0; CRTS S, .T; SETSPPFP P, S|N|NO_SPACE",-
  "CRTS S, .T; CRTS S2, .T; SETSPPFP P, S; CPYBLA W, 'one'; SETSPPFP P, S2; CPYBLA W, 'two'; SETSPPFP P, S; CPYBLA G, W|G|'one.....'","CRTS S, .T; CRTS S2, .T; SETSPPFP P, S; SETSPPFP Q, S2; CMPPSPAD(I) P, Q / UNEQ(F)|F|'1'","CRTS S, .T; SETSPPFP P, S; SETSPP Q, G; CMPPSPAD(I) P, Q / UNEQ(F)|F|'1'",-
  "CRTS S, .T; SETSPPFP P, S; SETSPPO P, 40; STSPPO N, P|N|40","CRTS S, .T; SETSPPFP P, S; CPYBWP PP, .T; CMPPTRE(I) PP, .T / EQ(F)|F|'1'","CRTS S, .T; SETSPPFP P, S; CPYBWP PP, .T; CPYBLA W, 'x'; CMPPTRT(I) PP, * / EQ(F)|F|'1'",-
  "CRTS S, .T; SETSPPFP P, S; DESS S; CPYBLA G, W|G|OBJECT_DESTROYED","CRTS S, .T; DESS S; MODS S, 5|G|OBJECT_DESTROYED","CRTS S, .T; DESS S; DESS S|G|OBJECT_DESTROYED","CRTS S, .T; DESS S; CRTS S, .T; SETSPPFP P, S; CPYBLA G, W|G|'........'","DESS ME|G|OBJECT_TYPE","CRTS S, .T; CALLX S, *, *|G|OBJECT_TYPE",-
  "CRTS S, .T; MODS S, 8; SETSPPFP P, S; CPYBLA G, W|G|'........'","CRTS S, .T; MODS S, 7; SETSPPFP P, S; CPYBLA G, W|G|SPACE","CRTS S, .T; SETSPPFP P, S; CPYBLA W, 'abcdefgh'; MODS S, 3; MODS S, 300; CPYBLA G, W|G|'abc.....'","CRTS S, .T; MODS S, -1|G|SPACE_EXTENSION","CPYBLA TOPT, X'00000000'; CRTS S, .T; MODS S, 200|G|SPACE_EXTENSION",-
  "CPYBLA TOPT, X'00000000'; CRTS S, .T; CPYBLA MSEL, X'40000000'; MODS S, M|G|SPACE_EXTENSION","CPYBLA TOPT, X'00000000'; CRTS S, .T; CPYBLA MSEL, X'C0000000'; CPYBLA MATT, X'40000000'; MODS S, M; MATS .OUT, S|OMAX|16777184","CRTS S, .T; CPYBLA MSEL, X'C0000000'; MODS S, M; MATS .OUT, S|OMAX|8192",-
  "CRTS S, .T; SETSPPFP P, S; CPYBLA W, 'abc'; CPYBLA MSEL, X'24000000'; MODS S, M; CPYBLA G, W|G|'********'","CRTS S, .T; CPYBLA MSEL, X'20000000'; MODS S, M|G|NOT_MODELLED","CRTS S, .T; CPYBLA MSEL, X'10000000'; MODS S, M|G|SPACE_MODIFICATION","CRTS S, .T; CPYBLA MSEL, X'02000000'; CPYBLA MATT, X'10000000'; MODS S, M; SETSPPFP P, S; ADDSPP P, P, 200; CPYBLA G, W|G|'........'",-
  "CRTS S, .T; MATS .OUT, S; CPYBLA G, ONAME|G|'WORK    '","CRTS S, .T; MATS .OUT, S; CPYNV N, OAVAIL|N|116","CRTS S, .T; MATS .OUT, S; CVTHC G(1:4), OTYPE|G|'19EF----'","CRTS S, .T; CPYNV OPROV, 7; MATS .OUT, S|N|TEMPLATE_LENGTH","CRTS S, .T; CPYNV OPROV, 12; CPYBLAP ONAME, 'x', 'x'; MATS .OUT, S; CPYBLA G, ONAME|G|'WOxxxxxx'",-
  "CRTS S, .T; SETSPPFP P, S; ADDSPP P, P, 20; MATPTR .OUT, P|POFF|20","CRTS S, .T; SETSPPFP P, S; MATPTR .OUT, P; CPYBLA G, PNAME|G|'WORK    '","MATPTR .OUT, ME; CPYBLA G, PNAME|G|'MAIN    '","MATPTR .OUT, ME; CVTHC G(1:2), PTYPE; CVTHC G(3:4), OUT(42:2)|G|'010201--'","MATPTR .OUT, IP|POFF|2","MATPTR .OUT, S|G|POINTER_NOT_SET",-
  "CRTS S, .T; SETSPPFP P, S; SETSPFP S2, P; CMPPTRE(I) S, S2 / EQ(F)|F|'1'","SETSPFP S2, IP; CMPPTRE(I) ME, S2 / EQ(F)|F|'1'","SETSPFP S2, .T|F|NOT_MODELLED","CPYBLAP W, 'x', ' '|G|POINTER_NOT_SET","SETSPP P, T; CRTS S, P|OSIZE|?","ADDSPP P, .T, 8; CRTS S, P|G|BOUNDARY_ALIGNMENT")
  parse var l code "|" name "|" want; if want=="?" then iterate; if pos("IP",code)>0 then k=code"; E: CPYNV N, 7"; else k=code"; E: CPYNV N, N"
  call is code~right(75),run(sp,k,name),want
end
/* a space through the engine: back, forward, frozen, recorded */
t=sp "ENTRY * EXT; CRTS S, .T; SETSPPFP P, S; CPYBLA W, 'abcdefgh'; ADDSPP P, P, 40; CPYNV V, 77; CPYBWP PP, .T; MODS S, 60; CPYBLA TNAME, 'OTHER'; CRTS S2, .T; SETSPPFP Q, S2; DESS S; E: SETSPPFP P, S2; CPYBLA W, 'more'; CPYBLA G, W; RTX *; PEND;"
call engine "spaces",t~changestr("CPYNV V, 77; CPYBWP PP, .T;","CPYNV V, 77; ADDSPP P, P, 8; CPYBWP PP, .T;"),"G","'more....'"
/* ---- independent indexes; the order is that of the bytes, and in EBCDIC letters come before digits ---- */
ix="DCL DD T CHAR(128) BDRY(16) INIT(X'"copies("00",128)"'); DCL DD TNAME CHAR(30) DEF(T) POS(11) INIT('NAMES'); DCL DD TATT CHAR(1) DEF(T) POS(97) INIT(X'00'); DCL DD TLEN BIN(2) DEF(T) POS(98) INIT(4); DCL DD TKEY BIN(2) DEF(T) POS(100) INIT(0); DCL SPCPTR .T INIT(T); DCL SYSPTR X; DCL DD F CHAR(1);",
  "DCL DD O CHAR(200); DCL DD ORULE BIN(2) DEF(O) POS(1); DCL DD OLEN BIN(2) DEF(O) POS(3) INIT(1); DCL DD OOFF BIN(2) DEF(O) POS(5) INIT(4); DCL DD OCNT BIN(2) DEF(O) POS(7) INIT(9); DCL DD ORET BIN(2) DEF(O) POS(9) INIT(-1); DCL DD OENT(20) BIN(2) DEF(O) POS(11); DCL SPCPTR .O INIT(O);",
  "DCL DD I CHAR(100); DCL DD IRULE BIN(2) DEF(I) POS(1) INIT(1); DCL DD IREST CHAR(4) DEF(I) POS(3) INIT(X'00000000'); DCL DD ICNT BIN(2) DEF(I) POS(7) INIT(6); DCL DD IRET BIN(2) DEF(I) POS(9) INIT(-1); DCL DD IENT(12) BIN(2) DEF(I) POS(11) INIT(4, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4); DCL SPCPTR .I INIT(I);",
  "DCL DD E CHAR(28) BDRY(16) INIT('bbbbaaaaccccab12abzzb000'); DCL SPCPTR .E INIT(E); DCL DD A CHAR(8) BDRY(16) INIT('b   c   '); DCL SPCPTR .A INIT(A); DCL DD R CHAR(24) BDRY(16) INIT('------------------------'); DCL SPCPTR .R INIT(R); DCL DD M CHAR(128) BDRY(16); DCL DD MPROV BIN(4) DEF(M) POS(1) INIT(128); DCL SPCPTR .M INIT(M);",
  "DCL DD MA CHAR(1) DEF(M) POS(97); DCL DD MINS BIN(4) UNSGND DEF(M) POS(102); DCL DD MREM BIN(4) UNSGND DEF(M) POS(106); DCL DD MFND BIN(4) UNSGND DEF(M) POS(110); DCL DD MLEN BIN(2) UNSGND DEF(M) POS(98); DCL SPCPTR .NOT;"
fill="CRTINX X, .T; INSINXEN X, .E, .I;"
do l over .array~of("|IRET|6","CPYNV ORULE, 6; FNDINXEN .R, X, .O, .NOT|R|'aaaaabzzab12bbbbb000cccc'","CPYNV ORULE, 7; CPYNV OCNT, 2; FNDINXEN .R, X, .O, .NOT|R|'ccccb000----------------'","CPYNV ORULE, 7; FNDINXEN .R, X, .O, .A|ORET|6",-
  "CPYNV ORULE, 1; FNDINXEN .R, X, .O, .A|R|'bbbbb000----------------'","CPYNV ORULE, 1; CPYNV OLEN, 2; CPYBLA A, 'ab'; FNDINXEN .R, X, .O, .A|R|'abzzab12----------------'","CPYNV ORULE, 2; FNDINXEN .R, X, .O, .A|R|'cccc--------------------'","CPYNV ORULE, 3; FNDINXEN .R, X, .O, .A|R|'ab12abzzaaaa------------'",-
  "CPYNV ORULE, 4; FNDINXEN .R, X, .O, .A|R|'bbbbb000cccc------------'","CPYNV ORULE, 5; FNDINXEN .R, X, .O, .A|R|'b000bbbbab12abzzaaaa----'","CPYNV ORULE, 8; FNDINXEN .R, X, .O, .A|R|'bbbbb000cccc------------'","CPYNV ORULE, 1; CPYBLA A, 'z'; FNDINXEN .R, X, .O, .A|ORET|0",-
  "CPYNV ORULE, 6; FNDINXEN .R, X, .O, .NOT; CPYNV ORET, OENT(4)|ORET|4","CPYNV ORULE, 6; FNDINXEN .R, X, .O, .NOT; CPYNV ORET, OENT(2)|ORET|0","CPYNV ORULE, 9; FNDINXEN .R, X, .O, .A|R|TEMPLATE_VALUE","CPYNV ORULE, 1; CPYNV OLEN, 5; FNDINXEN .R, X, .O, .A|R|TEMPLATE_VALUE","CPYNV ORULE, 6; CPYNV OCNT, 4096; FNDINXEN .R, X, .O, .A|R|TEMPLATE_VALUE",-
  "CPYNV ORULE, 1; RMVINXEN .R, X, .O, .A; CPYNV ORULE, 6; CPYBLA R, '................'; FNDINXEN .R, X, .O, .A|R|'aaaaabzzab12cccc--------'","CPYNV ORULE, 7; CPYNV OCNT, 5; RMVINXEN *, X, .O, .A; CPYNV ORULE, 6; FNDINXEN .R, X, .O, .A|R|'aaaa--------------------'","CPYNV ORULE, 6; RMVINXEN *, X, .O, .A; MATINXAT .M, X|MREM|6",-
  "CPYNV ORULE, 6; FNDINXEN .R, X, .O, .A; CPYNV OCNT, 1; FNDINXEN .R, X, .O, .A; MATINXAT .M, X|MFND|7","CPYNV ORULE, 6; FNDINXEN .R, X, .O, .A; MATINXAT .M, X; MATINXAT .M, X|MFND|0","MATINXAT .M, X|MINS|6","INSINXEN X, .E, .I|IRET|DUPLICATE_KEY","CPYNV IRULE, 2; INSINXEN X, .E, .I|IRET|TEMPLATE_VALUE",-
  "CPYNV IENT(1), 5; INSINXEN X, .E, .I|IRET|UNDEFINED_RESULT","DESINX X; INSINXEN X, .E, .I|IRET|OBJECT_DESTROYED","DESS X|IRET|OBJECT_TYPE","CRTINX X, .T; CPYNV ORULE, 6; FNDINXEN .R, X, .O, .A|ORET|0")
  parse var l code "|" name "|" want; call is "index:" code~right(70),run(ix,fill code,name),want
end
/* with keys, with entries of any length, with pointers */
do l over .array~of("CPYBLA TATT, X'20'; CPYNV TKEY, 1; CPYNV IRULE, 2; CRTINX X, .T; INSINXEN X, .E, .I; CPYNV ORULE, 6; FNDINXEN .R, X, .O, .A|R|'abzzb000cccc------------'","CPYBLA TATT, X'20'; CPYNV TKEY, 1; CPYNV IRULE, 2; CRTINX X, .T; INSINXEN X, .E, .I; MATINXAT .M, X|MINS|3",-
  "CPYBLA TATT, X'20'; CPYNV TKEY, 2; CPYNV IRULE, 3; CRTINX X, .T; INSINXEN X, .E, .I|IRET|DUPLICATE_KEY","CPYBLA TATT, X'20'; CPYNV TKEY, 5; CRTINX X, .T|IRET|TEMPLATE_VALUE","CPYBLA TATT, X'90'; CRTINX X, .T|IRET|TEMPLATE_VALUE","CPYNV TLEN, 2001; CRTINX X, .T|IRET|TEMPLATE_VALUE",-
  "CPYBLA TATT, X'80'; CPYNV IENT(3), 2; CPYNV IENT(5), 7; CPYNV ICNT, 3; CRTINX X, .T; INSINXEN X, .E, .I; CPYNV ORULE, 6; FNDINXEN .R, X, .O, .A|R|'aabbbbccccab1-----------'","CPYBLA TATT, X'80'; CPYNV IENT(5), 7; CPYNV ICNT, 3; CRTINX X, .T; INSINXEN X, .E, .I; MATINXAT .M, X|MLEN|7")
  parse var l code "|" name "|" want; call is "index:" code~left(70),run(ix,code,name),want
end
pt="DCL DD EP CHAR(64) BDRY(16) INIT('beta            ................alfa'); DCL SPCPTR E1 DEF(EP) POS(17); DCL SPCPTR E2 DEF(EP) POS(49); DCL SPCPTR .EP INIT(EP); DCL DD RR CHAR(64) BDRY(16); DCL SPCPTR R1 DEF(RR) POS(17); DCL SPCPTR R2 DEF(RR) POS(49); DCL SPCPTR .RR INIT(RR); DCL DD S1 CHAR(4) INIT('one '); DCL DD S2 CHAR(4) INIT('two '); DCL DD LOOK CHAR(4) BAS(*); DCL DD G CHAR(4);"
get="CPYBLA TATT, X'10'; CPYNV TLEN, 32; CPYNV ICNT, 2; CPYNV IENT(1), 32; CPYNV IENT(3), 32; CPYNV IENT(4), 32; CPYBLAP EP(33:32), 'alfa', ' '; SETSPP E1, S1; SETSPP E2, S2; CRTINX X, .T; INSINXEN X, .EP, .I; CPYNV ORULE, 6; FNDINXEN .RR, X, .O, .NOT;"
call is "pointers in the entries of an index",run(ix pt,get "CPYBLA G, R1->LOOK","G") run(ix pt,get "CPYBLA G, R2->LOOK","G"),"'two ' 'one '"
call is "pointers without their kind of index",run(ix pt,get~changestr("X'10'","X'00'") "CPYBLA G, R1->LOOK","G"),"POINTER_NOT_SET"
call engine "an index",ix "ENTRY * EXT;" fill "CPYNV ORULE, 1; FNDINXEN .R, X, .O, .A; RMVINXEN .R, X, .O, .A; CPYNV ICNT, 1; INSINXEN X, .E, .I; CPYNV ORULE, 6; FNDINXEN .R, X, .O, .A; RTX *; PEND;","R","'aaaaabzzab12bbbbcccc----'"
s=.stream~new(here()"../examples/names.mi"); s~open("read"); names=s~charin(1,s~chars); s~close
call engine "names.mi",names,"LAST","'TOTAL      $2,247.12'"
m=.AsmMachines~build("ibm-mi",names); m~run(500); list=""; do j=0 to 5; list=list"|"fromEbcdic(m~memory~peek(x2d("101000000")+20*j,20)~left(20)); end
call is "the report in its space",list,"|COWLISHAW      $0.07|HOPPER       $999.99|KNUTH          $0.00|LOVELACE   $1,234.56|TURING        $12.50|TOTAL      $2,247.12"
/* the machine's numbers for these refusals, taken by monitors */
do l over .array~of("2202|DESS S; SETSPPFP P, S","2403|DESS ME","0605|CPYNV TSIZE, 0; CRTS S, .T; SETSPPFP P, S","3601|MODS S, -1","3602|CPYBLA MSEL, X'10000000'; MODS S, M","3801|CPYBLA TSUB, X'01'; CRTS S, .T","0601|SETSPPFP P, S; ADDSPP P, P, 100; CPYBLA G, W",-
  "0C04|EDIT G, N, X'AAAAAAAAAAAAAAAA'","0C05|EDIT G, N, X'AAAAAAAAAAAAAAB2'","0C08|EDIT G, N, X'AAAAAAAAAAAAAAAAAAAA'","0C01|CVTEFN N, G, *")
  parse var l id "|" code; call is "exception" id,run(sp "DCL EXCM X EXCID(H'"id"') BP(TOOK) IMD;","CRTS S, .T;" code"; RTX *; TOOK: CPYBLA F, 'y'; E: CPYNV N, N","F"),"'y'"
end
say .local~passed "passed," .local~failed "failed"; exit .local~failed>0
engine: procedure; use arg what,t,name,want; call go t
  m=.AsmMachines~build("ibm-mi",t); start=snap(m); m~run(500); call is what,outcome(m,name),want; n=m~steps
  a=snap(m); do while m~back; end; call is what": back",snap(m),start; do while m~forward; end; call is what": and forward",snap(m),a
  do j=2 to n by 3; m2=.AsmMachines~build("ibm-mi",t); m2~run(j); f=.AsmState~new~freeze(m2); c=.AsmState~new~thaw(f~encoded); c~run(500); if snap(c)\==a then do; call ok what": frozen after" j,.false; return; end; end
  call ok what": frozen and thawed",.true
  q=.AsmRecording~request(.AsmMachines~build("ibm-mi",t),500); r=.AsmRecording~new(q,asmRun(q))~machine; do while r~forward; end; call is what": in a recording",snap(r),a
  return
snap: procedure; use arg m
  t=m~steps m~status m~cpu~pc; do k over m~cpu~stateKeys~sort; if k~left(3)=="OBJ" | k~left(3)=="ORD" | k~left(1)=="X" then t=t k"="m~cpu~at(k); end
  do x over m~memories; do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  return t
here: procedure; parse source . . p; return p~left(p~lastPos("/"))
run: procedure; use arg d,code,name; return outcome(go(d "ENTRY * EXT;" code"; RTX *; PEND;"),name)
outcome: procedure; use arg m,name; if m~fault\==.nil then return m~fault~code; if m~status\=="RETURNED" then return m~status; return value(m,name)
value: procedure; use arg m,name; do x over m~cpu~people; if x~word(1)==name then return x~substr(max(12,name~length)+15); end; return "-"
go: procedure; use arg t; signal on syntax name goNo; m=.AsmMachines~build("ibm-mi",t); m~run(20000); return m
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
::requires "AsmState.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"

/* test_rpg4.rex - RPG IV made into programs of the Machine Interface (dev21, dev22).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * d(...) is a definition, c(...) a calculation with factors, x(...) one with an expression, each laid out in the columns of ILE RPG. */
.local~passed=0; .local~failed=0; nl="0A"x; lr=x("EVAL","*INLR = *ON")
/* arithmetic in expressions; the precision of what lies between follows IBM's table, with 30 digits at most */
n=d("A","S",,5,"P",2,"INZ(12.34)")d("B","S",,3,"P",0,"INZ(7)")d("R","S",,9,"P",4)d("W","S",,5,"P",0)
do l over .array~of("A + B * 2|26.3400","(A + B) * 2|38.6800","A - B - 1|4.3400","-A + B|-5.3400","A / B|1.7628","B / 3 * 3|6.9999","1 / 3|0.3333","(1 / 3) * 3|0.9999","A * A * A|1879.0809","B * (A - 12)|2.3800","%ABS(B - A * 2)|17.6800","A / (B - 7)|MCH1211","10 - 2 - 3|5.0000","2 * 3 + 4 * 5|26.0000","- (A)|-12.3400","B / 4|1.7500","100000 * 100000|RPG0103")
  parse var l e "|" want; call is e,run(n||x("EVAL","R =" e)lr,"R"),want
end
call is "EVAL cuts off, EVAL(H) rounds",run(n||x("EVAL","W = A / B * 10")x("EVAL(H)","R = A / B * 10")x("EVAL(H)","W = R")lr,"W R")run(n||x("EVAL","W = A / B * 10")lr,"W"),"18 17.6286"||"17"
call is "a number that does not fit is an error: RPG0103",run(n||x("EVAL","W = A * 10000")lr,"W"),"RPG0103"
call is "a literal that cannot fit",run(n||x("EVAL","W = 123456")lr,"W"),"RPG0103"
call is "an expression over two lines",run(n||x("EVAL","R = A +")x("","      B")lr,"R"),"19.3400"
/* characters */
s=d("NAME","S",,10,"A",,"INZ('  Ada  ')")d("T","S",,20,"A")d("K","S",,3,"P",0,"INZ(2)")d("BLANK","S",,4,"A")
do l over .array~of("NAME + '!'|  Ada     !","%TRIM(NAME) + '!'|Ada!","%TRIML(NAME) + '!'|Ada     !","%TRIMR(NAME) + '!'|  Ada!","%TRIM(BLANK) + '!'|!","'[' + %TRIM(NAME) + '] ' + %TRIM(NAME)|[Ada] Ada","%SUBST(NAME:3:3)|Ada","%SUBST(NAME:K + 1)|Ada","%SUBST(%TRIM(NAME):K:2)|da","%SUBST(NAME:K:10)|RPG0100","%SUBST(NAME:9:5)|refused OUTSIDE_ARRAY","%EDITC(K * 1000.5:'1') + '.'|    2,001.0.","'it''s'|it's","*BLANKS|","%TRIM(NAME) + %TRIM(NAME) + %TRIM(NAME)|AdaAdaAda")
  parse var l e "|" want; if want~left(7)\=="refused" & want~left(3)\=="RPG" then want="'"want~left(20)"'"; call is e,run(s||x("EVAL","T =" e)lr,"T"),want
end
do l over .array~of("%LEN(NAME)|10","%LEN(%TRIM(NAME))|3","%LEN(K)|3","%SIZE(K)|2","%SIZE(NAME)|10","%SCAN('da':NAME)|4","%SCAN('x':NAME)|0","%LEN(%TRIM(NAME) + 'xy') * 2|10","%ELEM(NAME)|refused BAD_OPERAND","%LEN(%CHAR(K))|1","%DEC(K:5:0)|2","%UPPER(NAME)|refused NOT_MODELLED","K ** 2|refused NOT_MODELLED")
  parse var l e "|" want; call is e,run(s||d("N","S",,5,"P",0)x("EVAL","N =" e)lr,"N"),want
end
/* conditions */
q=d("A","S",,3,"P",0,"INZ(5)")d("B","S",,3,"P",0,"INZ(0)")d("C","S",,3,"A",,"INZ('X')")d("R","S",,1,"A",,"INZ('-')")
do l over .array~of("A = 5|1","A <> 5|0","A > 4 AND A < 6|1","A > 5 OR B = 0|1","NOT (A = 5)|0","NOT A = 4 AND B = 0|1","C = 'X'|1","C = 'X  '|1","C < 'Y'|1","C = *BLANKS|0","B = *ZEROS|1","*IN01|0","NOT *IN01|1","A >= 5 AND (B > 0 OR C <> 'Q')|1","B <> 0 AND A / B > 1|0","B = 0 OR A / B > 1|1","A / B > 1|MCH1211","A + 1 = 2 * 3|1","C + 'Y' = 'X  Y'|1","A|refused BAD_OPERAND","A = C|refused BAD_OPERAND")
  parse var l e "|" want; if want~length=1 then want="'"want"'"; call is "IF" e,run(q||x("EVAL","R = '0'")x("IF",e)x("EVAL","R = '1'")x("ENDIF")lr,"R"),want
end
call is "an indicator takes a condition; an element of *IN",run(q||x("EVAL","*IN21 = A > B")x("EVAL","*IN(A * 4 + 2) = NOT *IN21")x("EVAL","*IN23 = *IN21 AND NOT *IN22")c(,"MOVEA","*IN(21)","T",3)lr,"T"),"'101'"
call is "DOW, DOU, IF and ELSE",run(q||d("S","S",,5,"P",0)x("DOW","B < A")x("EVAL","B = B + 1")x("IF","B = 2 OR B = 4")x("EVAL","S = S + 100")x("ELSE")x("EVAL","S = S + 1")x("ENDIF")x("ENDDO")x("DOU","B > 0")x("EVAL","S = S + 1000")x("ENDDO")lr,"S B"),"1203 5"
do v=1 to 4; call is "SELECT" v,run(d("V","S",,1,"P",0,"INZ("v")")d("R","S",,5,"A")c(,"SELECT")x("WHEN","V = 1")x("EVAL","R = 'one'")x("WHEN","V = 2 OR V = 3")x("EVAL","R = 'few'")c(,"OTHER")x("EVAL","R = 'many'")c(,"ENDSL")lr,"R"),"'"word("one few few many",v)~left(5)"'"; end
/* definitions */
call is "INZ, a constant, LIKE with more digits, a name of 14 characters",run(d("RATE","C",,,,,"CONST(1.5)")d("GREETING","C",,,,,"'hello'")d("N","S",,3,"P",0,"INZ(-7)")d("BIG","S",,"+2",,,"LIKE(N)")d("A_LONGER_NAME1","S",,8,"A",,"INZ")d("Z","S",,3,"S",0,"INZ(5)")d("F","S",,,"N")x("EVAL","BIG = N * 1000 * RATE")x("EVAL","A_LONGER_NAME1 = GREETING")x("EVAL","F = Z > N")lr,"BIG A_LONGER_NAME1 Z F"),"-10500 'hello   ' 5 '1'"
call is "an array with its values behind the program",run(d("DAYS","S",,3,"A",,"DIM(7) CTDATA PERRCD(4)")d("I","S",,3,"P",0)d("T","S",,9,"A")x("EVAL","T = DAYS(1) + DAYS(I + 5) + DAYS(%ELEM(DAYS))")lr||"**"nl"MONTUEWEDTHU"nl"FRISATSUN"nl,"T"),"'MONFRISUN'"
ds=d("ORDER","DS")d("ID",,1,5,,0)d("WHEN",,6,11,,0)d("YEAR",,,2,,0,"OVERLAY(WHEN:5)")d("NOTE",,,6,"A",,"INZ('none')")d("QTY",,,5,"P",0,"INZ(3)")d("ALL",,1,20,"A")
call is "a data structure: places, lengths, OVERLAY and INZ",run(ds||x("EVAL","ID = 123")x("EVAL","WHEN = 123186")x("EVAL","QTY = QTY * YEAR")d("T","S",,17,"A")x("EVAL","T = %SUBST(ALL:1:17)")lr,"T QTY YEAR"),"'00123123186none  ' 258 86"
call is "occurrences",run(d("ROW","DS",,,,,"OCCURS(3)")d("QTY",,,3,,0)d("I","S",,3,"P",0)d("S","S",,5,"P",0)c(,"DO",3,"I")c("I","OCCUR","ROW")x("EVAL","QTY = I * 11")c(,"ENDDO")c(2,"OCCUR","ROW")x("EVAL","S = QTY")lr,"S"),"22"
call is "the calculations with factors, under their new names",run(d("A","S",,5,"P",0)c(,"Z-ADD",40,"A")c("A","ADD",2,"B",5,0)c("*LIKE","DEFINE","A","C")c("B","MULT(H)",1.26,"C")c(,"SETON",,,,,"2122")c(,"SETOFF",,,,,"21")c("A","IFGT",10)c(,"MOVEL(P)","'ok'","T",4)c(,"ENDIF")c(,"MOVEA","*IN(21)","F",2)c(,"RETURN")c(,"Z-ADD",0,"A"),"A B C T F"),"40 42 53 'ok  ' '01'"
call is "a conditioning indicator and a level",run(d("A","S",,5,"P",0)c(,"SETON",,,,,"21")x("EVAL","A = 1","N21")x("EVAL","A = A + 10"," 21")x("EVAL","*INLR = *ON")x("EVAL","A = A + 100",,"LR"),"A"),"110"
/* programs in several languages */
caller="PGM"nl"DCL &N *DEC (5 0) VALUE(20)"nl"DCL &T *CHAR 13"nl"CALL FOUR (&N &T)"nl"ENDPGM"nl"/* CRTBNDRPG: FOUR */"nl
m=.AsmMachines~build("ibm-cl",oneEach(caller)||c("*ENTRY","PLIST")c(,"PARM",,"N",5,0)c(,"PARM",,"T",13)d("W","S",,5,"P",0)c(,"CALL","'THREE'")c(,"PARM",,"N")c(,"PARM",,"W")x("EVAL","T = %EDITC(W:'Z') + ' / ' + %EDITC(N:'Z')")lr||"/* CRTRPGPGM: THREE */"nl"     C           *ENTRY    PLIST"nl"     C                     PARM           A       50"nl"     C                     PARM           B       50"nl"     C           A         MULT 3         B"nl"     C                     SETON                     LR"nl); m~run(5000)
call is "CL calls RPG IV, which calls RPG III",m~status value(m,"&T"),"RETURNED '   60 /    20'"
m=.AsmMachines~build("ibm-rpgle",oneEach(textOf("../examples/quote.rpgle"))); m~run(5000); o=m~environment~output~changestr(nl,"|")
call is "quote.rpgle",m~status o,"RETURNED DSPLY      23988|DSPLY       3427|DSPLY  widget:        34.27 !|DSPLY  ABidg|DSPLY  AB|DSPLY    64|DSPLY  sixty-four|"
t=""; do k=1 to 40; y=.AsmView~new(m)~statementLine(m~tapeAt(k)); if y~pos("EVAL(H)")>0 then t=y; end; call is "the trace has the calculation",t,"--- 18 C EVAL(H) TOTAL = TOTAL / 7"
start=m~steps; do while m~back; end; call is "back over" start "steps",m~steps m~environment~output~length,"0 0"
/* files in RPG IV (dev22): the same files, cycle and output as RPG III has, in the columns of ILE RPG */
m=.AsmMachines~build("ibm-cl",oneEach(textOf("../examples/stock.clp"))); m~run(9000)
call is "stock.clp",m~status m~environment~output~changestr(nl,"|"),"RETURNED          STOCK VALUE ON  6/21/88       1||EDI BOLT      1200         420.00|EDI WASHER    9000         180.00||   WAREHOUSE               600.00|GLA GASKET      25         124.75|GLA WIDGET      40         500.00||   WAREHOUSE               624.75|         ALL             1,224.75|"
k=m~steps; do while m~back; end; call is "back over" k "steps, the file is empty again",m~cpu~at("DB0") m~environment~output~length,"The NIL object 0"
src=textOf("../examples/stock.clp"); head=src~left(src~pos("/* CRTBNDRPG: LISTING */")-1)~changestr("CALL LISTING","CALL WORK")"/* CRTBNDRPG: WORK */"nl
fu="     FSTOCK     UF A E           K DISK"nl
call is "CHAIN, UPDATE, DELETE, WRITE and READE with a key list",jobs(head||fu||d("K1","S",,3,"A",,"INZ('GLA')")d("N","S",,3,"P",0)c("KEY","KLIST")c(,"KFLD",,"K1")c(,"KFLD",,"K2",8)x("EVAL","K2 = 'WIDGET'")c("KEY","CHAIN","STOCKR",,,,"90")x("EVAL","ONHAND = ONHAND + 2")c(,"UPDATE","STOCKR")c("'EDI'","DELETE","STOCKR",,,,"91")x("EVAL","ITEM = 'NUT'")c(,"WRITE","STOCKR")c("K1","SETLL","STOCKR")c("K1","READE","STOCKR",,,,"    92")x("DOW","NOT *IN92")x("EVAL","N = N + ONHAND")c("ITEM","DSPLY")c("K1","READE","STOCKR",,,,"    92")c(,"ENDDO")c("N","DSPLY")lr),"GASKET NUT WIDGET 109"
call is "a file that the program describes, with record types and a field indicator",jobs(head||"     FSTOCK     IP   F   18        DISK"nl||r4("STOCK","01",1,"C","G")i4(4,11,,"THING")r4("STOCK","02")i4(12,14,0,"COUNT","P","21")c("THING","DSPLY",,,,,," 01")c("COUNT","DSPLY",,,,,," 02")),"WIDGET 1200 GASKET 9000"
call is "EXCEPT with a name, a constant of 26 characters, an edit code",jobs("PGM"nl"CALL WORK"nl"ENDPGM"nl"/* CRTBNDRPG: WORK */"nl"     FQSYSPRT   O    F   80        PRINTER"nl||d("AMOUNT","S",,7,"P",2,"INZ(-1234.5)")c(,"EXCEPT","LINE1")lr||"     OQSYSPRT   E            LINE1          1"nl"     O                                           28 'twenty-six characters long'"nl"     O                       AMOUNT        J     40"nl),"  twenty-six characters long   1,234.50-|"
call ok "a file specification with a keyword that is not here",paper("     FSTOCK     IF   E           K DISK    IGNORE(A)"nl||lr)~pos("the keyword IGNORE of a file")>0
/* refused by name */
do l over .array~of("     FSALES     IF   E           K DISK|is described externally","      /COPY QRPGLESRC,M|there is no such copy member",d("P","S",,8,"*")"|the type * of P",d("N","S",,10,"U",0)"|the type U of N",d("F","PR")"|the definition PR of F",d("N","S",,5,"P",0,"VARYING")"|VARYING for N, which is not characters",d("N","S",,5,"A","","TEMPLATE")"|TEMPLATE for N, which is no data structure",x("EVAL(E)","N = 1")"|the operation extender E",x("EVAL","N = %DEC(1:5:0)")"|is not defined","     H DATEDIT(*YMD)|the keyword DATEDIT")
  p=l~lastPos("|"); t=paper(l~left(p-1)~strip("T",nl)nl||lr); call ok "refused:" l~substr(p+1) "-" t,t~pos(l~substr(p+1))>0
end
signal on syntax name three; t="accepted"; m=.AsmMachines~build("ibm-rpg","     C                     IF   A"nl"     C                     SETON                     LR"nl)
three: if t=="accepted" then t=faultFrom(condition("O"))~message; call ok "IF is refused in RPG III:" t,t~pos("which is RPG IV")>0
/* dev25: integers, FOR, ELSEIF, compound assignment, %CHAR, figurative first values */
st=.stream~new("examples/count.rpgle"); st~open("read"); text=st~charin(1,st~chars); st~close
m=.AsmMachines~build("ibm-rpgle",oneEach(text)); m~run(50000)
call is "examples/count.rpgle",m~environment~output~changestr(nl,"|"),"DSPLY  TOTAL 108|DSPLY  10 -70|DSPLY  7 -49|DSPLY  4 -28|DSPLY  -1250.50[    ].00|1|"
i5=d("S","S",,5,"I",0)d("B","S",,10,"I",0)d("T","S",,20,"A")
call is "an integer of 2 bytes takes 32767",run(i5||x("EVAL","S = 32767")x("EVAL","T = %CHAR(S)")lr,"T"),"'"||"32767"~left(20)||"'"
call is "and not 32768: status 103",run(i5||x("EVAL","S = 32767")x("EVAL","S += 1")lr,"S"),"RPG0103"
call is "nor -32769",run(i5||x("EVAL","S = -32768")x("EVAL","S -= 1")lr,"S"),"RPG0103"
call is "an integer of 4 bytes takes -2147483648",run(i5||x("EVAL","B = -2147483647")x("EVAL","B -= 1")x("EVAL","T = %CHAR(B)")lr,"T"),"'"||"-2147483648"~left(20)||"'"
call is "and not 2147483648",run(i5||x("EVAL","B = 2147483647")x("EVAL","B = B + 1")lr,"B"),"RPG0103"
call is "ADD into an integer that is too small is an error too",run(i5||x("EVAL","S = 32000")c(,"ADD","1000","S")lr,"S"),"RPG0103"
call is "an integer of 3 digits is refused by name",paper(d("S","S",,3,"I",0)lr)~pos("the integer S of 3 digits")>0,1
call is "%CHAR of a number with decimals keeps them",run(d("P","S",,7,"P",2,"INZ(-0.5)")d("T","S",,20,"A")x("EVAL","T = '<' + %CHAR(P) + '>'")lr,"T"),"'"||"<-.50>"~left(20)||"'"
call is "%CHAR of zero",run(d("P","S",,7,"P",0)d("T","S",,20,"A")x("EVAL","T = '<' + %CHAR(P) + '>'")lr,"T"),"'"||"<0>"~left(20)||"'"
call is "FOR without a limit ends with LEAVE",run(i5||x("FOR","B = 1")x("IF","B > 4")x("LEAVE")x("ENDIF")x("ENDFOR")x("EVAL","T = %CHAR(B)")lr,"T"),"'"||"5"~left(20)||"'"
call is "FOR that does not start",run(i5||x("EVAL","S = 9")x("FOR","B = 5 TO 4")x("EVAL","S = 0")x("ENDFOR")x("EVAL","T = %CHAR(S) + %CHAR(B)")lr,"T"),"'"||"95"~left(20)||"'"
call is "ENDDO does not end a FOR",paper(i5||x("FOR","B = 1 TO 2")x("ENDDO")lr)~pos("ENDDO stands where")>0,1
call is "ELSEIF behind ELSE is refused",paper(i5||x("IF","B = 1")x("ELSE")x("ELSEIF","B = 2")x("ENDIF")lr)~pos("ELSEIF stands behind the ELSE")>0,1
/* ---- free form (dev26) ---- */
nl="0A"x; free="**FREE"nl
call is "free form: fields, FOR, IF, DSPLY of an expression",shown(free"dcl-s i int(10);"nl"dcl-s t packed(7:2) inz(1.5);"nl"for i = 1 to 3;"nl"  t += i;"nl"endfor;"nl"if t > 7;"nl"  dsply ('t ' + %char(t));"nl"endif;"nl"*inlr = *on;"nl),"t 7.50"
call is "free form: a statement over lines, a comment behind it",shown(free"dcl-s a char(4)"nl"   inz('ab'); // a ; here"nl"dsply"nl"  a;"nl"*inlr = *on;"nl),"ab"
call is "free form: two statements in a line",shown(free"dcl-s a char(4); a = 'x;y'; dsply a; *inlr = *on;"nl),"x;y"
call is "free form: // inside a literal is no comment",shown(free"dcl-s a char(8); a = 'a//b'; dsply a; *inlr = *on;"nl),"a//b"
call is "free form: a constant and a data structure",shown(free"dcl-c TWO 2;"nl"dcl-ds p;"nl"  x zoned(3:0) inz(7);"nl"  y zoned(3:0) inz(8);"nl"end-ds;"nl"dsply %char(x * TWO + y);"nl"dsply p;"nl"*inlr = *on;"nl),"22|007008"
call is "free form: SELECT, subroutine, DOW, LEAVE, ITER",shown(free"dcl-s i int(5);"nl"dow i < 10;"nl" i += 1;"nl" if i = 2;"nl"  iter;"nl" endif;"nl" select;"nl"  when i = 1;"nl"   exsr one;"nl"  when i = 4;"nl"   leave;"nl"  other;"nl"   dsply %char(i);"nl" endsl;"nl"enddo;"nl"*inlr = *on;"nl"begsr one;"nl" dsply 'one';"nl"endsr;"nl),"one|3"
call is "free form: a field with the name of an operation",shown(free"dcl-s other char(3); other = 'abc'; dsply other; *inlr = *on;"nl),"abc"
call is "free form: between /FREE and /END-FREE the code stands in columns 8 to 80 too",refusal(d("K","S","",5,"I",0)"      /FREE"nl"   k = 6 * 7;"nl"      /END-FREE"nl||lr)~subword(1,3),"BAD_DIRECTIVE 3 this"
call is "free form: /FREE in a fixed source",shown(d("K","S","",5,"I",0)"      /FREE"nl"        k = 6 * 7;"nl"        dsply %char(k);"nl"      /END-FREE"nl||lr),"42"
call is "free form: a free line between fixed lines",shown(d("K","S","",5,"I",0)x("EVAL","K = 5")"        k += 1;"nl"        dsply %char(k);"nl||lr),"6"
call is "free form: a refusal names its own line",refusal(free"dcl-s a char(4);"nl||nl"a = 'x';"nl"dump;"nl"*inlr = *on;"nl),"NOT_MODELLED 5 the operation DUMP in free form"
call is "free form: a statement without a semicolon",refusal(free"dcl-s a char(4);"nl"a = 'x'"nl)~word(1),"BAD_DIRECTIVE"
call is "free form: a file that the program describes is refused by name",refusal(free"dcl-f orders disk(80);"nl)~subword(1,7),"NOT_MODELLED 2 DCL-F ORDERS DISK(80): a file"
call is "free form: an unknown type",refusal(free"dcl-s a text(4);"nl)~subword(1,2),"BAD_OPERAND 2"
call is "free form: a name of more than 14 characters is taken since dev46 (this source has no calculation)",refusal(free"dcl-s averyveryverylongname char(4);"nl)~subword(1,2),"NO_CODE 2"
call is "free form: the data at the end stays as it is",shown(free"dcl-s a char(3) dim(2) ctdata;"nl"dsply a(2);"nl"*inlr = *on;"nl"**"nl"x;y"nl"p;q"nl),"p;q"
call is "free form: parameters of the program",paper(free"dcl-pi *n;"nl"  n packed(5:0);"nl"end-pi;"nl"n += 1;"nl"*inlr = *on;"nl),"accepted"
/* ---- characters of varying length ---- */
v=free"dcl-s m varchar(10);"nl"dcl-s o varchar(3) inz('abc');"nl"dcl-s f char(4) inz('xy');"nl
call is "varying: empty at first",shown(v"dsply ('[' + m + ']' + %char(%len(m)));"nl"*inlr = *on;"nl),"[]0"
call is "varying: INZ gives its length",shown(v"dsply ('[' + o + ']' + %char(%len(o)));"nl"*inlr = *on;"nl),"[abc]3"
call is "varying: + keeps no blanks between",shown(v"m = 'He'; m += 'llo' + o; dsply m; dsply %char(%len(m));"nl"*inlr = *on;"nl),"Helloabc|8"
call is "varying: too many characters are cut",shown(v"m = 'Hello'; o = m; dsply ('[' + o + ']' + %char(%len(o)));"nl"*inlr = *on;"nl),"[Hel]3"
call is "varying: a fixed field gives all its places",shown(v"m = f; dsply ('[' + m + ']' + %char(%len(m)));"nl"*inlr = *on;"nl),"[xy  ]4"
call is "varying: %TRIM",shown(v"m = %trim(f) + '!'; dsply ('[' + m + ']' + %char(%len(m)));"nl"*inlr = *on;"nl),"[xy!]3"
call is "varying: compared with blanks behind",shown(v"m = 'xy'; if m = f; dsply 'same'; endif;"nl"*inlr = *on;"nl),"same"
call is "varying: CLEAR, %SIZE",shown(v"m = 'abc'; clear m; dsply (%char(%len(m)) + ' ' + %char(%size(m)));"nl"*inlr = *on;"nl),"0 12"
call is "varying: in fixed form",shown(d("M","S","",10,"A","","VARYING")d("T","S","",20,"A")x("EVAL","M = 'ab' + 'c'")x("EVAL","M = M + M")x("EVAL","T = '[' + M + ']'")c("T","DSPLY")lr),"[abcabc]"
call is "varying: not in an operation of the fixed form",refusal(d("M","S","",10,"A","","VARYING")c("","MOVE","'A'","M")lr)~word(1),"NOT_MODELLED"
call is "varying: a structure with such a subfield is not used whole",refusal(free"dcl-ds p;"nl" a varchar(5);"nl"end-ds;"nl"dsply p;"nl)~word(1),"NOT_MODELLED"
/* ---- qualified data structures ---- */
q=free"dcl-ds pt qualified;"nl" x int(10) inz(3);"nl" y int(10);"nl" nm char(6) inz('org');"nl"end-ds;"nl"dcl-ds pl;"nl" x zoned(3:0) inz(7);"nl"end-ds;"nl
call is "qualified: its subfields by their full names",shown(q"pt.y = pt.x * 2 + x; dsply (%trim(pt.nm) + ' ' + %char(pt.x) + ',' + %char(pt.y));"nl"*inlr = *on;"nl),"org 3,13"
call is "qualified: CLEAR of one subfield",shown(q"clear pt.x; dsply (%char(pt.x) + %char(x));"nl"*inlr = *on;"nl),"07"
call is "qualified: the short name is not defined",refusal(q"y = 1;"nl)~word(1),"UNDEFINED_LABEL"
call is "qualified: needs a name",refusal(free"dcl-ds *n qualified;"nl" a char(1);"nl"end-ds;"nl)~word(1),"BAD_OPERAND"
call is "the example free.rpgle",shown(textOf("../examples/free.rpgle")),"12.5 -3.0 7.5 10.0|low -3.0 high 12.5|sum 27.0 in 18 characters"
/* ---- procedures (dev27) ---- */
pm=free"dcl-s r int(10);"nl"dcl-s g int(10) inz(100);"nl
add="dcl-proc add;"nl" dcl-pi *n int(10);"nl"  a int(10) value;"nl"  b int(10) value;"nl" end-pi;"nl" return a + b;"nl"end-proc;"nl
fact="dcl-proc fact;"nl" dcl-pi *n int(10);"nl"  n int(10) value;"nl" end-pi;"nl" if n <= 1;"nl"  return 1;"nl" endif;"nl" return n * fact(n - 1);"nl"end-proc;"nl
fib="dcl-proc fib;"nl" dcl-pi *n int(10);"nl"  n int(10) value;"nl" end-pi;"nl" dcl-s t int(10);"nl" if n < 2;"nl"  return n;"nl" endif;"nl" t = (fib(n - 1) + 0) + (fib(n - 2) * 1);"nl" return t;"nl"end-proc;"nl
on="*inlr = *on;"nl
call is "procedure: parameters by value, a number back",shown(pm"r = add(10 : 20); dsply %char(r);"nl||on||add),"30"
call is "procedure: a prototype of it says nothing new",shown(free"dcl-pr add int(10);"nl" a int(10) value;"nl" b int(10) value;"nl"end-pr;"nl"dsply %char(add(1 : 2) * add(3 : 4));"nl||on||add),"21"
call is "procedure: it calls itself",shown(pm"dsply %char(fact(5)); dsply %char(fact(10));"nl||on||fact),"120|3628800"
call is "procedure: it calls itself twice in one expression",shown(pm"dsply %char(fib(10));"nl||on||fib),"55"
call is "procedure: a call inside the parameters of a call",shown(pm"dsply %char(add(add(1 : 2) : add(add(3 : 4) : 5)));"nl||on||add),"15"
call is "procedure: characters of varying length back",shown(free"dsply greet('RPG'); dsply %char(%len(greet('')));"nl||on"dcl-proc greet;"nl" dcl-pi *n varchar(30);"nl"  who varchar(10) value;"nl" end-pi;"nl" dcl-s t varchar(30);"nl" t = 'Hello, ' + who + '!';"nl" return t;"nl"end-proc;"nl),"Hello, RPG!|8"
call is "procedure: an indicator back, and two that call each other",shown(pm"if even(10) and not even(7); dsply 'yes'; endif;"nl||on"dcl-proc even;"nl" dcl-pi *n ind;"nl"  n int(10) value;"nl" end-pi;"nl" if n = 0;"nl"  return *on;"nl" endif;"nl" return odd(n - 1);"nl"end-proc;"nl"dcl-proc odd;"nl" dcl-pi *n ind;"nl"  n int(10) value;"nl" end-pi;"nl" if n = 0;"nl"  return *off;"nl" endif;"nl" return even(n - 1);"nl"end-proc;"nl),"yes"
bump="dcl-proc bump;"nl" dcl-pi *n;"nl"  n int(10);"nl" end-pi;"nl" n += 1;"nl"end-proc;"nl
call is "procedure: by reference, called alone and with CALLP",shown(pm"bump(r); callp bump(r); dsply %char(r);"nl||on||bump),"2"
call is "procedure: its own field has its first value at every call",shown(pm"dsply %char(count()); dsply %char(count());"nl||on"dcl-proc count;"nl" dcl-pi *n int(10);"nl" end-pi;"nl" dcl-s k int(10) inz(5);"nl" k += 1;"nl" return k;"nl"end-proc;"nl),"6|6"
call is "procedure: STATIC keeps its value",shown(pm"dsply %char(count()); dsply %char(count());"nl||on"dcl-proc count;"nl" dcl-pi *n int(10);"nl" end-pi;"nl" dcl-s k int(10) inz(5) static;"nl" k += 1;"nl" return k;"nl"end-proc;"nl),"6|7"
call is "procedure: its own name comes before the same name outside",shown(pm"r = 7; dsply %char(mine()); dsply %char(r) ;"nl||on"dcl-proc mine;"nl" dcl-pi *n int(10);"nl" end-pi;"nl" dcl-s r int(10);"nl" dcl-c g 3;"nl" r = g;"nl" return r;"nl"end-proc;"nl),"3|7"
call is "procedure: it sees the fields outside",shown(pm"setg(); dsply %char(g);"nl||on"dcl-proc setg;"nl" g = g + 1;"nl"end-proc;"nl),"101"
call is "procedure: EXPORT changes nothing",shown(pm"dsply %char(add(2 : 2));"nl||on||add~changestr("dcl-proc add;","dcl-proc add export;")),"4"
call is "procedure: a value too large for the parameter",shown(free"dcl-s r packed(3:0);"nl"dcl-s big int(10) inz(1000);"nl"r = small(big);"nl||on"dcl-proc small;"nl" dcl-pi *n packed(3:0);"nl"  n packed(3:0) value;"nl" end-pi;"nl" return n;"nl"end-proc;"nl),"RPG0103"
call is "procedure: deeper than is modelled is an error with a name",shown(pm"r = down(1);"nl||on"dcl-proc down;"nl" dcl-pi *n int(10);"nl"  n int(10) value;"nl" end-pi;"nl" return down(n + 1);"nl"end-proc;"nl),"ASM0001"
call is "procedure: by reference needs a field",refusal(pm"bump(r + 1);"nl||on||bump)~word(1),"BAD_OPERAND"
call is "procedure: by reference needs the same type",refusal(free"dcl-s p packed(5:0);"nl"bump(p);"nl||on||bump)~word(1),"BAD_OPERAND"
call is "procedure: by reference, and the procedure names the field too",refusal(pm"both(g);"nl||on"dcl-proc both;"nl" dcl-pi *n;"nl"  n int(10);"nl" end-pi;"nl" n += g;"nl"end-proc;"nl)~word(1),"NOT_MODELLED"
call is "procedure: too few parameters",refusal(pm"r = add(1);"nl||on||add)~word(1),"BAD_OPERAND"
call is "procedure: too many parameters",refusal(pm"r = add(1 : 2 : 3);"nl||on||add)~word(1),"BAD_OPERAND"
call is "procedure: one that returns nothing in an expression",refusal(pm"r = bump(r);"nl||on||bump)~word(1),"BAD_OPERAND"
call is "procedure: it can end without RETURN",refusal(pm||on"dcl-proc f;"nl" dcl-pi *n int(10);"nl" end-pi;"nl" if g = 1;"nl"  return 1;"nl" endif;"nl"end-proc;"nl)~word(1),"NOT_MODELLED"
call is "procedure: a prototype with EXTPROC of something outside is taken since dev47, for the host",refusal(free"dcl-pr other extproc('X');"nl"end-pr;"nl||on),"accepted"
call is "procedure: a prototype without EXTPROC of something outside",refusal(free"dcl-pr other;"nl"end-pr;"nl||on),"NOT_MODELLED 2 the prototype OTHER of something outside of this source"
call is "procedure: no subroutine inside",refusal(pm||on"dcl-proc f;"nl" begsr s;"nl" endsr;"nl"end-proc;"nl)~word(1),"NOT_MODELLED"
call is "procedure: no END-PROC",refusal(pm||on"dcl-proc f;"nl" g = 1;"nl)~word(1),"BAD_DIRECTIVE"
call is "procedure: a statement behind a procedure",refusal(pm||on"dcl-proc f;"nl"end-proc;"nl"g = 1;"nl)~word(1),"BAD_DIRECTIVE"
call is "procedure: RETURN with a value outside",refusal(pm"return 1;"nl)~word(1),"BAD_OPERAND"
call is "procedure: OPTIONS is refused by name",refusal(pm||on"dcl-proc f;"nl" dcl-pi *n;"nl"  a int(10) value options(*nopass);"nl" end-pi;"nl"end-proc;"nl)~word(1),"NOT_MODELLED"
call is "the example procs.rpgle",shown(textOf("../examples/procs.rpgle")),"4 discs: 15 moves|gcd(1071, 462) = 21|*** *****"
/* ---- MONITOR (dev28) ---- */
mo=free"dcl-s small packed(3:0);"nl"dcl-s zero int(10);"nl"dcl-s r int(10);"nl"dcl-s i int(10);"nl"dcl-s v varchar(10) inz('ABCDE');"nl
call is "monitor: no error, the group is passed",shown(mo"monitor; r = 42; dsply %char(r); on-error; dsply 'error'; endmon; dsply 'on';"nl||on),"42|on"
call is "monitor: a number too large is status 103",shown(mo"monitor; small = 1000; dsply 'not here'; on-error; dsply ('status ' + %char(%status)); endmon;"nl||on),"status 103"
call is "monitor: a division by zero is status 102",shown(mo"monitor; r = 10 / zero; on-error; dsply %char(%status()); endmon;"nl||on),"102"
call is "monitor: decimal data is status 907",shown(free"dcl-ds d;"nl" p packed(5:0);"nl"end-ds;"nl"dcl-s r int(10);"nl"monitor; r = p + 1; on-error; dsply %char(%status); endmon;"nl||on),"907"
call is "monitor: the ON-ERROR with the status takes it",shown(mo"monitor; small = 1000; on-error 102; dsply 'a'; on-error 100 : 103; dsply 'b'; on-error; dsply 'c'; endmon;"nl||on),"b"
call is "monitor: *PROGRAM and *FILE",shown(mo"monitor; r = 1 / zero; on-error *file; dsply 'file'; on-error *program; dsply 'program'; endmon;"nl||on),"program"
call is "monitor: *ALL",shown(mo"monitor; r = 1 / zero; on-error *all; dsply 'all'; endmon;"nl||on),"all"
call is "monitor: no ON-ERROR fits, the group outside takes it",shown(mo"monitor; monitor; r = 1 / zero; on-error 103; dsply 'inner'; endmon; dsply 'not here'; on-error 102; dsply 'outer'; endmon;"nl||on),"outer"
call is "monitor: an error in ON-ERROR goes to the group outside",shown(mo"monitor; monitor; r = 1 / zero; on-error; small = 1000; endmon; on-error; dsply %char(%status); endmon;"nl||on),"103"
call is "monitor: no ON-ERROR fits and nothing is outside",shown(mo"monitor; r = 1 / zero; on-error 103; dsply 'x'; endmon;"nl||on),"MCH1211"
call is "monitor: behind the group an error is an error again",shown(mo"monitor; r = 1; on-error; dsply 'x'; endmon; small = 1000;"nl||on),"RPG0103"
call is "monitor: ITER and LEAVE out of a group",shown(mo"for i = 1 to 4; monitor; if i = 2; iter; endif; if i = 4; leave; endif; r = 6 / (i - 1); dsply ('ok ' + %char(i)); on-error; dsply ('bad ' + %char(i)); endmon; endfor; monitor; r = 1 / zero; on-error; dsply 'still'; endmon;"nl||on),"bad 1|ok 3|still"
half="dcl-proc half;"nl" dcl-pi *n int(10);"nl"  n int(10) value;"nl" end-pi;"nl" return 16 / n;"nl"end-proc;"nl
call is "monitor: an error in a procedure comes back to the group of the caller",shown(mo"monitor; r = half(0); dsply 'not here'; on-error; dsply ('caller ' + %char(%status)); endmon; dsply %char(half(8));"nl||on||half),"caller 102|2"
call is "monitor: through two procedures, and the storage of the calls is right again",shown(mo"monitor; r = twice(0); on-error; dsply 'caught'; endmon; dsply %char(twice(4));"nl||on||half"dcl-proc twice;"nl" dcl-pi *n int(10);"nl"  n int(10) value;"nl" end-pi;"nl" dcl-s k int(10);"nl" k = half(n) + n;"nl" return k * 2;"nl"end-proc;"nl),"caught|16"
call is "monitor: in a procedure that calls itself",shown(mo"dsply %char(deep(3));"nl||on"dcl-proc deep;"nl" dcl-pi *n int(10);"nl"  n int(10) value;"nl" end-pi;"nl" dcl-s k int(10);"nl" monitor;"nl"  k = 12 / n + deep(n - 1);"nl" on-error;"nl"  k = 100;"nl" endmon;"nl" return k + n;"nl"end-proc;"nl),"128"
call is "monitor: a group in the procedure takes the error there",shown(mo"dsply %char(safe(0));"nl||on"dcl-proc safe;"nl" dcl-pi *n int(10);"nl"  n int(10) value;"nl" end-pi;"nl" monitor;"nl"  return 16 / n;"nl" on-error;"nl"  return -1;"nl" endmon;"nl" return 0;"nl"end-proc;"nl),"-1"
call is "monitor: RETURN out of a group, and an error of the caller later",shown(mo"r = safe(4); monitor; r = 1 / zero; on-error; dsply ('main ' + %char(r)); endmon;"nl||on"dcl-proc safe;"nl" dcl-pi *n int(10);"nl"  n int(10) value;"nl" end-pi;"nl" monitor;"nl"  return 16 / n;"nl" on-error;"nl"  return -1;"nl" endmon;"nl" return 0;"nl"end-proc;"nl),"main 4"
call is "monitor: an error in a procedure and no group anywhere",shown(mo"monitor; r = 1; on-error; endmon; r = half(0);"nl||on||half),"MCH1211"
call is "monitor: in fixed form",shown(d("S","S","",3,"P",0)d("R","S","",20,"A")||x("MONITOR")x("EVAL","S = 1000")x("ON-ERROR","103")x("EVAL","R = 'st ' + %CHAR(%STATUS())")x("ENDMON")c("R","DSPLY")lr),"st 103"
call is "monitor: %STATUS without a group",shown(mo"dsply %char(%status);"nl||on),"0"
call is "monitor: ENDMON without ON-ERROR",refusal(mo"monitor; r = 1; endmon;"nl||on)~word(1),"BAD_DIRECTIVE"
call is "monitor: ON-ERROR outside of a group",refusal(mo"on-error; r = 1;"nl||on)~word(1),"BAD_DIRECTIVE"
call is "monitor: no ENDMON",refusal(mo"monitor; r = 1; on-error;"nl||on)~word(1),"BAD_DIRECTIVE"
call is "monitor: an ON-ERROR behind the one for every error",refusal(mo"monitor; r = 1; on-error; on-error 103; endmon;"nl||on)~word(1),"BAD_DIRECTIVE"
call is "monitor: a status that is no number",refusal(mo"monitor; r = 1; on-error oops; endmon;"nl||on)~word(1),"NOT_MODELLED"
call is "monitor: not inside a subroutine",refusal(mo||on"begsr s; monitor; r = 1; on-error; endmon; endsr;"nl)~word(1),"NOT_MODELLED"
/* ---- %SUBST of characters of varying length goes by what they hold (a defect of dev26 and dev27) ---- */
call is "%SUBST of varying: to the end of what it holds",shown(mo"i = 3; dsply ('[' + %subst(v : i) + ']');"nl||on),"[CDE]"
call is "%SUBST of varying: the start behind the end is status 100",shown(mo"i = 6; monitor; dsply ('[' + %subst(v : i) + ']'); on-error; dsply %char(%status); endmon;"nl||on),"100"
call is "%SUBST of varying: a part past the end is status 100",shown(mo"i = 4; r = 3; monitor; dsply %subst(v : i : r); on-error; dsply %char(%status); endmon;"nl||on),"100"
call is "%SUBST of varying: no characters from a place inside",shown(mo"i = 2; r = 0; dsply ('[' + %subst(v : i : r) + ']');"nl||on),"[]"
call is "the example guard.rpgle",shown(textOf("../examples/guard.rpgle")),"stock stays 990, status 103|2 parts of 50.00|1 parts of 100.00|0 parts: no division, status 102"
/* ---- built-in functions of dev29 ---- */
bf=free"dcl-s x int(10) inz(17);"nl"dcl-s y int(10) inz(5);"nl"dcl-s d packed(9:3) inz(-12.345);"nl"dcl-s v varchar(12) inz('  12a45 ');"nl"dcl-s w varchar(12) inz('Banana');"nl"dcl-s e varchar(12);"nl"dcl-s z int(10);"nl
call is "%DIV and %REM",shown(bf"dsply (%char(%div(x : y)) + ' ' + %char(%rem(x : y)) + ' ' + %char(%div(-17 : 5)) + ' ' + %char(%rem(-17 : 5)));"nl||on),"3 2 -3 -2"
call is "%DIV by zero is status 102",shown(bf"monitor; x = %div(x : z); on-error; dsply %char(%status); endmon;"nl||on),"102"
call is "%REM by zero is status 102",shown(bf"monitor; x = %rem(x : z); on-error; dsply %char(%status); endmon;"nl||on),"102"
call is "%DIV takes whole numbers",refusal(bf"x = %div(d : y);"nl||on)~word(1),"BAD_OPERAND"
call is "%INT cuts, %INTH adjusts",shown(bf"dsply (%char(%int(d)) + ' ' + %char(%inth(d)) + ' ' + %char(%inth(12.5)) + ' ' + %char(%inth(-12.5)) + ' ' + %char(%int(-0.9)));"nl||on),"-12 -12 13 -13 0"
call is "%INT of characters is taken since dev43",refusal(bf"x = %int('12');"nl||on)~word(1),"accepted"
call is "%DEC cuts, %DECH adjusts",shown(bf"dsply (%char(%dec(d : 5 : 1)) + ' ' + %char(%dech(d : 5 : 1)) + ' ' + %char(%dech(d : 7 : 2)) + ' ' + %char(%dec(x : 5 : 2)));"nl||on),"-12.3 -12.3 -12.35 17.00"
call is "%DEC with too few whole digits is status 103",shown(bf"monitor; z = %dec(d : 4 : 3); on-error; dsply %char(%status); endmon;"nl||on),"103"
call is "%DEC with digits and no decimal positions is refused",refusal(bf"z = %dec(d : 4);"nl||on)~word(1),"BAD_OPERAND"
call is "%DECPOS",shown(bf"dsply (%char(%decpos(d)) + %char(%decpos(x)) + %char(%decpos(d * 1.5)));"nl||on),"304"
call is "%MAX and %MIN of numbers",shown(bf"dsply (%char(%max(x : y : 20)) + ' ' + %char(%min(x : y : d)) + ' ' + %char(%max(d : -12.3)));"nl||on),"20 -12.345 -12.300"
call is "%MAX and %MIN of characters",shown(bf"dsply (%max(w : 'Apple') + '|' + %min(w : 'Apple' : 'Ab') + '|' + %char(%len(%min('b  ' : w))));"nl||on),"Banana|Ab|3"
call is "%MAX of one value",refusal(bf"x = %max(x);"nl||on)~word(1),"BAD_OPERAND"
call is "%MAX of a number and characters",refusal(bf"x = %max(x : 'a');"nl||on)~word(1),"BAD_OPERAND"
call is "%CHECK",shown(bf"dsply (%char(%check(' 0123456789' : v)) + ' ' + %char(%check(' ' : e)) + ' ' + %char(%check('abc' : 'abcabc')) + ' ' + %char(%check('ab' : 'abcabc')));"nl||on),"5 0 0 3"
call is "%CHECKR",shown(bf"dsply (%char(%checkr(' ' : v)) + ' ' + %char(%checkr('a' : 'aaa')) + ' ' + %char(%checkr(' ' : e)) + ' ' + %char(%checkr('c' : 'abcabc')));"nl||on),"7 0 0 5"
call is "%CHECK takes no fourth value",refusal(bf"x = %check(' ' : v : 2 : 1);"nl||on)~word(1),"BAD_OPERAND"
/* ---- dates (dev30) ---- */
dd=free"dcl-s d date;"nl"dcl-s e date inz(d'2024-03-15');"nl"dcl-s n int(10) inz(10);"nl"dcl-s t varchar(30);"nl
call is "date: the first value, and INZ",shown(dd"dsply %char(d); dsply e;"nl||on),"0001-01-01|2024-03-15"
call is "date: a month more ends at the end of a shorter month",shown(dd"d = d'2024-01-31' + %months(1); dsply %char(d); d = d'2023-01-31' + %months(1); dsply %char(d);"nl||on),"2024-02-29|2023-02-28"
call is "date: years, and months back",shown(dd"d = d'2024-02-29' + %years(1); dsply %char(d); d = d'2024-03-31' - %months(1); dsply %char(d); d = d'2024-05-31' + %months(-14); dsply %char(d);"nl||on),"2025-02-28|2024-02-29|2023-03-31"
call is "date: days over the end of a year, with a field",shown(dd"d = d'2024-12-31' + %days(1); dsply %char(d); d = %days(n) + e; dsply %char(d); d = e - %days(75); dsply %char(d);"nl||on),"2025-01-01|2024-03-25|2023-12-31"
call is "date: the year 1900 was no leap year, 2000 was one",shown(dd"d = d'1900-02-28' + %days(1); dsply %char(d); d = d'2000-02-28' + %days(1); dsply %char(d);"nl||on),"1900-03-01|2000-02-29"
call is "date: %DIFF in days, months and years",shown(dd"d = e + %days(10); dsply (%char(%diff(d : e : *days)) + ' ' + %char(%diff(e : d'2023-12-31' : *months)) + ' ' + %char(%diff(e : d'2000-03-16' : *years)) + ' ' + %char(%diff(d'1900-01-01' : e : *days)) + ' ' + %char(%diff(d'2023-12-31' : e : *months)));"nl||on),"10 2 23 -45364 -2"
call is "date: %SUBDT",shown(dd"dsply (%char(%subdt(e : *years)) + '/' + %char(%subdt(e : *months)) + '/' + %char(%subdt(e : *days)));"nl||on),"2024/3/15"
call is "date: %DATE of characters",shown(dd"t = '1999-12-31'; d = %date(t) + %days(1); dsply %char(d); d = %date('2024-02-29' : *iso); dsply %char(d);"nl||on),"2000-01-01|2024-02-29"
call is "date: what is no date is status 112",shown(dd"t = '2024-02-30'; monitor; d = %date(t); on-error; dsply %char(%status); endmon; monitor; d = %date('2026-13-45'); on-error; dsply %char(%status); endmon; monitor; d = %date('24-01-01'); on-error; dsply %char(%status); endmon;"nl||on),"112|112|112"
call is "date: behind the year 9999 is status 113",shown(dd"monitor; d = d'9999-12-31' + %days(1); on-error; dsply %char(%status); endmon; monitor; d = d'0001-01-31' - %months(1); on-error; dsply %char(%status); endmon;"nl||on),"113|113"
call is "date: comparisons",shown(dd"d = d'2024-03-16'; if d > e and e < d and d <> e and e = d'2024-03-15'; dsply 'yes'; endif;"nl||on),"yes"
call is "date: CLEAR",shown(dd"clear e; dsply %char(e);"nl||on),"0001-01-01"
call is "date: in a procedure, with a first value at every call",shown(dd"dsply nextDay(); dsply nextDay();"nl||on"dcl-proc nextDay;"nl" dcl-pi *n char(10);"nl" end-pi;"nl" dcl-s x date inz(d'2024-02-28');"nl" x = x + %days(1);"nl" return %char(x);"nl"end-proc;"nl),"2024-02-29|2024-02-29"
call is "date: in fixed form",shown(d("D","S","","","D","","INZ(D'2024-01-31')")d("T","S","",10,"A")||x("EVAL","D = D + %MONTHS(1)")x("EVAL","T = %CHAR(D)")c("T","DSPLY")lr),"2024-02-29"
call is "date: a literal that is no date",refusal(dd"d = d'2024-02-30';"nl||on)~word(1),"BAD_OPERAND"
call is "date: characters into a date need %DATE",refusal(dd"d = '2024-01-01';"nl||on)~word(1),"BAD_OPERAND"
call is "date: a date into characters needs %CHAR",refusal(dd"t = e;"nl||on)~word(1),"BAD_OPERAND"
call is "date: two dates are not added",refusal(dd"d = d + e;"nl||on)~word(1),"BAD_OPERAND"
call is "date: a duration alone is no number",refusal(dd"n = %days(3);"nl||on)~word(1),"BAD_OPERAND"
call is "date: the date of the system is refused by name",refusal(dd"d = %date();"nl||on)~word(1),"NOT_MODELLED"
call is "date: another form is refused by name",refusal(free"dcl-s d date(*usa);"nl||on)~word(1),"NOT_MODELLED"
call is "date: not in an operation of the fixed form",refusal(d("D","S","","","D")d("T","S","",10,"A")c("","MOVE","D","T")lr)~word(1),"NOT_MODELLED"
call is "time is refused by name",refusal(free"dcl-s t time;"nl||on)~word(1),"NOT_MODELLED"
call is "the example dates.rpgle",shown(textOf("../examples/dates.rpgle")),"instalment 1 due 2024-02-29|instalment 2 due 2024-03-31|instalment 3 due 2024-04-30|paid 2024-05-17, 17 days late|3 months after the invoice of 2024|2024-02-30 is no date, status 112"
/* ---- string functions of dev31 ---- */
sf=free"dcl-s s varchar(50) inz('Hello World');"nl"dcl-s r varchar(60);"nl"dcl-s t varchar(30) inz('a-b-c-d-e');"nl"dcl-s e varchar(10);"nl"dcl-s f char(6) inz('ab');"nl"dcl-s n int(10);"nl"dcl-s a int(10) dim(4);"nl
call is "%REPLACE with a place and a length",shown(sf"r = %replace('RPG' : s : 7 : 5); dsply ('[' + r + ']'); r = %replace('Goodbye' : s : 1 : 5); dsply ('[' + r + ']'); r = %replace('Big ' : s : 7 : 0); dsply ('[' + r + ']');"nl||on),"[Hello RPG]|[Goodbye World]|[Hello Big World]"
call is "%REPLACE without a length takes as many places as the new characters, and no more than there are",shown(sf"r = %replace('Beautiful ' : s : 7); dsply ('[' + r + ']'); r = %replace('J' : s); dsply ('[' + r + ']'); r = %replace('!' : s : 12 : 0); dsply ('[' + r + ']');"nl||on),"[Hello Beautiful ]|[Jello World]|[Hello World!]"
call is "%REPLACE past the end is status 100",shown(sf"monitor; r = %replace('Earth' : s : 7 : 20); on-error; dsply %char(%status); endmon; monitor; r = %replace('x' : s : 13); on-error; dsply %char(%status); endmon; n = 0; monitor; r = %replace('x' : s : n); on-error; dsply %char(%status); endmon;"nl||on),"100|100|100"
call is "%REPLACE in a field of fixed length keeps its blanks",shown(sf"r = %replace('XY' : f : 2); dsply ('[' + r + ']');"nl||on),"[aXY   ]"
call is "%SCANRPL: all, from a place, in a part",shown(sf"r = %scanrpl('-' : '+' : t); dsply r; r = %scanrpl('-' : '+' : t : 4); dsply r; r = %scanrpl('-' : '+' : t : 3 : 4); dsply r;"nl||on),"a+b+c+d+e|a-b+c+d+e|a-b+c+d-e"
call is "%SCANRPL: shorter, longer, nothing found",shown(sf"r = %scanrpl('-' : '' : t : 1 : 3); dsply r; r = %scanrpl('-' : '<->' : t : 6); dsply r; r = %scanrpl('xy' : '?' : t); dsply r; r = %scanrpl('l' : 'LL' : s); dsply r;"nl||on),"ab-c-d-e|a-b-c<->d<->e|a-b-c-d-e|HeLLLLo WorLLd"
call is "%SCANRPL: what is found does not overlap",shown(sf"r = %scanrpl('aa' : 'b' : 'aaaaa'); dsply r; r = %scanrpl('-b' : '' : t) + '.'; dsply r;"nl||on),"bba|a-c-d-e."
call is "%SCANRPL: a place behind the end, and nothing to look for, are status 100",shown(sf"n = 20; monitor; r = %scanrpl('-' : '+' : t : n); on-error; dsply %char(%status); endmon; monitor; r = %scanrpl(e : '+' : t); on-error; dsply %char(%status); endmon;"nl||on),"100|100"
call is "%SCANR",shown(sf"s = 'Hello World Hello'; dsply (%char(%scanr('Hello' : s)) + ' ' + %char(%scanr('o' : s)) + ' ' + %char(%scanr('xyz' : s)) + ' ' + %char(%scanr('Hello' : s : 10)) + ' ' + %char(%scanr('Hello' : s : 14)) + ' ' + %char(%scanr('o' : s : 1 : 10)) + ' ' + %char(%scanr('Hello' : s : 1 : 16)) + ' ' + %char(%scanr('o' : e)));"nl||on),"13 17 0 13 0 8 1 0"
call is "%SCAN with a place and a length, in characters of varying length",shown(sf"s = 'Hello World Hello'; dsply (%char(%scan('Hello' : s : 2)) + ' ' + %char(%scan('World' : s : 1 : 10)) + ' ' + %char(%scan('o' : s : 6 : 5)) + ' ' + %char(%scan('o' : e)) + ' ' + %char(%scan('lo' : s)));"nl||on),"13 0 8 0 4"
call is "%SCAN and %SCANR: a place behind the end is status 100",shown(sf"monitor; n = %scanr('o' : s : 12); on-error; dsply %char(%status); endmon; monitor; n = %scan('o' : s : 13); on-error; dsply %char(%status); endmon; monitor; n = %scanr('o' : s : 5 : 20); on-error; dsply %char(%status); endmon;"nl||on),"100|100|100"
call is "%CONCAT",shown(sf"r = %concat(', ' : 'Alice' : %trim(f) : t); dsply r; r = %concat('' : 'A' : 'B' : 'C'); dsply r; r = %concat('-' : 'one'); dsply r;"nl||on),"Alice, ab, a-b-c-d-e|ABC|one"
call is "%XFOOT",shown(sf"a(1) = 7; a(2) = 10; a(3) = 7; a(4) = -3; dsply %char(%xfoot(a)); n = %xfoot(a) * 2; dsply %char(n);"nl||on),"21|42"
call is "%XFOOT of something that is no array",refusal(sf"n = %xfoot(n);"nl||on)~word(1),"BAD_OPERAND"
call is "%REPLACE with one argument",refusal(sf"r = %replace('a');"nl||on)~word(1),"BAD_OPERAND"
call is "a literal with the characters -> in it",shown(sf"r = 'a->b' + '->'; dsply r;"nl||on),"a->b->"
/* ---- display files (dev32) ---- */
dspf="/* CRTDSPF: CUSTSCR */"nl"     A                                      CA03(03 'Exit')"nl"     A          R ORDER"nl"     A                                      CF05(05 'Refresh')"nl"     A                                  1 30'Order entry'"nl"     A            NAME          10A  B  3 12"nl"     A            QTY            3S 0B  4 12"nl"     A            PRICE          7Y 2I  5 12"nl"     A  40        MSG           30A  O  7  2"nl"     A          R BYE"nl"     A                                 10 10'Goodbye'"nl
fs="     FCUSTSCR   CF   E             WORKSTN"nl
ord=fs||x("EVAL","NAME = 'Smith'")x("EVAL","QTY = 2")x("EXFMT","ORDER")
call is "display: EXFMT shows the output fields and takes the input fields",screens(ord||x("EVAL","MSG = %TRIM(NAME) + ' ' + %CHAR(QTY * PRICE)")x("WRITE","ORDER")lr||dspf,"ENTER; NAME=Jones; QTY=5; PRICE=12.50"),"CUSTSCR ORDER MSG=[] NAME=[Smith] QTY=[2]|CUSTSCR ORDER MSG=[Jones 62.50] NAME=[Jones] QTY=[5]"
call is "display: a field that the answer leaves out: both keeps what was shown, input is zero",screens(ord||x("EVAL","MSG = %TRIM(NAME) + ' ' + %CHAR(PRICE)")x("WRITE","ORDER")lr||dspf,"ENTER"),"CUSTSCR ORDER MSG=[] NAME=[Smith] QTY=[2]|CUSTSCR ORDER MSG=[Smith .00] NAME=[Smith] QTY=[2]"
call is "display: a CF key sets its indicator and brings the data",screens(ord||x("EVAL","MSG = %CHAR(QTY)")x("WRITE","ORDER")lr||dspf,"F5; QTY=7"),"CUSTSCR ORDER MSG=[] NAME=[Smith] QTY=[2]|CUSTSCR ORDER IN05 MSG=[7] NAME=[Smith] QTY=[7]"
call is "display: a CA key sets its indicator and brings no data",screens(ord||x("EVAL","MSG = %CHAR(QTY)")x("WRITE","ORDER")lr||dspf,"F3; QTY=7"),"CUSTSCR ORDER MSG=[] NAME=[Smith] QTY=[2]|CUSTSCR ORDER IN03 MSG=[2] NAME=[Smith] QTY=[2]"
call is "display: the next answer puts the indicator of a key off again",screens(ord||x("EXFMT","ORDER")x("WRITE","BYE")lr||dspf,"F5"nl"ENTER"),"CUSTSCR ORDER MSG=[] NAME=[Smith] QTY=[2]|CUSTSCR ORDER IN05 MSG=[] NAME=[Smith] QTY=[2]|CUSTSCR BYE"
call is "display: the indicators that are on go to the workstation",screens(fs||x("EVAL","*IN40 = *ON")x("WRITE","BYE")lr||dspf,""),"CUSTSCR BYE IN40"
call is "display: a negative number in and out",screens(ord||x("WRITE","ORDER")lr||dspf,"ENTER; QTY=-12"),"CUSTSCR ORDER MSG=[] NAME=[Smith] QTY=[2]|CUSTSCR ORDER MSG=[] NAME=[Smith] QTY=[-12]"
call is "display: READ of a format takes an answer and shows nothing",screens(fs||x("WRITE","ORDER")x("READ","ORDER")x("EVAL","MSG = NAME")x("WRITE","ORDER")lr||dspf,"ENTER; NAME=Typed"),"CUSTSCR ORDER MSG=[] NAME=[] QTY=[0]|CUSTSCR ORDER MSG=[Typed] NAME=[Typed] QTY=[0]"
call is "display: the workstation is gone, status 1255",screens(fs||x("MONITOR")x("EXFMT","ORDER")x("ON-ERROR","1255")x("EVAL","MSG = 'gone ' + %CHAR(%STATUS)")x("WRITE","ORDER")x("ENDMON")lr||dspf,"*END"),"CUSTSCR ORDER MSG=[] NAME=[] QTY=[0]|CUSTSCR ORDER MSG=[gone 1255] NAME=[] QTY=[0]"
call is "display: the workstation is gone and nothing takes it",screens(ord||lr||dspf,"*END")~word(words(screens(ord||lr||dspf,"*END"))),"RPG1255"
call is "display: no answer left is an error of the run",screens(ord||lr||dspf,"")~word(words(screens(ord||lr||dspf,""))),"END_OF_INPUT"
call is "display: a key that the format does not have",screens(ord||lr||dspf,"F7")~word(words(screens(ord||lr||dspf,"F7"))),"BAD_OPERAND"
call is "display: letters for a numeric field are refused by name",screens(ord||lr||dspf,"ENTER; QTY=abc")~word(words(screens(ord||lr||dspf,"ENTER; QTY=abc"))),"NOT_MODELLED"
call is "display: more characters than the field has",screens(ord||lr||dspf,"ENTER; NAME=ABCDEFGHIJKL")~word(words(screens(ord||lr||dspf,"ENTER; NAME=ABCDEFGHIJKL"))),"BAD_OPERAND"
call is "display: the extender E on an operation of a display file is refused by name (dev68; E is for disk files: tests/test_rpg_error.rex)",refusal(ord||x("WRITE(E)","ORDER")lr||dspf)~word(1),"NOT_MODELLED"
call is "display: in free form",screens(free"dcl-f custscr workstn;"nl,"")~word(1),"refused"
call is "display: EXFMT, WRITE and READ in free form",screens(fs"      /FREE"nl"        name = 'Free'; exfmt order; msg = name; write order; read order; write bye;"nl"      /END-FREE"nl||lr||dspf,"ENTER; NAME=One"nl"ENTER"),"CUSTSCR ORDER MSG=[] NAME=[Free] QTY=[0]|CUSTSCR ORDER MSG=[One] NAME=[One] QTY=[0]|CUSTSCR BYE"
call is "display: a workstation of the host",hosted(ord||x("EVAL","MSG = NAME")x("WRITE","ORDER")lr||dspf),"EXFMT CUSTSCR ORDER NAME=Smith QTY=2|WRITE CUSTSCR ORDER MSG=Host NAME=Host QTY=4"
call is "display: the display file is not in the source",refusal(ord||lr)~word(1),"UNDEFINED_LABEL"
call is "display: EXFMT of a name that is no format",refusal(fs||x("EXFMT","NOPE")lr||dspf)~word(1),"UNDEFINED_LABEL"
call is "display: a workstation file that the program describes",refusal("     FCUSTSCR   CF   F   80        WORKSTN"nl||lr||dspf)~word(1),"NOT_MODELLED"
call is "display: resulting indicators on EXFMT are refused by name",refusal(fs||c("","EXFMT","ORDER","","","","99")lr||dspf)~word(1),"NOT_MODELLED"
call is "display: a subfile record needs its control format (subfiles: tests/test_subfile.rex)",refusal(fs||lr||"/* CRTDSPF: CUSTSCR */"nl"     A          R LINES                     SFL"nl"     A            NAME          10A  O  3 12"nl)~word(1),"BAD_DIRECTIVE"
call is "display: a key with a condition is refused by name",refusal(fs||lr||"/* CRTDSPF: CUSTSCR */"nl"     A  10                                  CA03(03)"nl"     A          R ORDER"nl)~word(1),"NOT_MODELLED"
call is "display: a field twice in a format",refusal(fs||lr||"/* CRTDSPF: CUSTSCR */"nl"     A          R ORDER"nl"     A            NAME          10A  B  3 12"nl"     A            NAME          10A  B  4 12"nl)~word(1),"LABEL_TWICE"
call is "display: the same field in two formats is one field",screens(fs||x("EVAL","NAME = 'Both'")x("WRITE","ONE")x("WRITE","TWO")lr||"/* CRTDSPF: CUSTSCR */"nl"     A          R ONE"nl"     A            NAME          10A  O  3 12"nl"     A          R TWO"nl"     A            NAME          10A  O  5 12"nl,""),"CUSTSCR ONE NAME=[Both]|CUSTSCR TWO NAME=[Both]"
call is "display: the DDS reader gives formats, fields, usage, place and keys",ddsText(dspf),"ORDER 50 NAME.A.10.0.B.3.12 QTY.S.3.0.B.4.12 PRICE.S.7.2.I.5.12 MSG.A.30.0.O.7.2 keys CF05.05|BYE 0 keys|file CA03.03"
call is "the example order.rpgle",screens(textOf("../examples/order.rpgle"),textOf("../examples/order.in")),"CUSTSCR ORDER MSG=[] NAME=[Smith] QTY=[2]|CUSTSCR ORDER MSG=[Total 62.50] NAME=[Jones] QTY=[5]|CUSTSCR ORDER IN05 IN40 MSG=[Total 12.00] NAME=[Jones] QTY=[12]|CUSTSCR BYE IN03 IN40"
call is "display: from an RPG III program",screens("     FCUSTSCR CF  E                    WORKSTN"nl"     C                     MOVEL'Smith'   NAME"nl"     C                     Z-ADD2         QTY"nl"     C                     EXFMTORDER"nl"     C           QTY       MULT 2         QTY"nl"     C                     WRITEORDER"nl"     C                     SETON                     LR"nl"/* CRTDSPF: CUSTSCR */"nl"     A          R ORDER"nl"     A            NAME          10A  B  3 12"nl"     A            QTY            3S 0B  4 12"nl,"ENTER; QTY=21","ibm-rpg"),"CUSTSCR ORDER NAME=[Smith] QTY=[2]|CUSTSCR ORDER NAME=[Smith] QTY=[42]"
say .passed "passed," .failed "failed"
exit .failed>0

is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
ok: procedure; use arg what,good; if good then .local~passed=.passed+1; else do; .local~failed=.failed+1; say "FAILED" what; end; return
d: procedure; use arg name,dt="",from="",to="",ty="",dec="",kw=""; return ("     D"name~left(15)"  "dt~left(2)from~right(7)to~right(7)ty~left(1)dec~right(2)" "kw)~strip("T")||"0A"x
c: procedure; use arg one="",op,two="",res="",len="",dec="",inds="",cond="",level=""; return ("     C"level~left(2)cond~left(3)one~left(14)op~left(10)two~left(14)res~left(14)len~right(5)dec~right(2)inds)~strip("T")||"0A"x
x: procedure; use arg op,e="",cond="",level=""; return ("     C"level~left(2)cond~left(3)copies(" ",14)op~left(10)e)~strip("T")||"0A"x
run: procedure; use arg text,names; signal on syntax name no; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); m~run(50000)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); p=f~hint~pos("MCH"); if p>0 then return f~hint~substr(p,7); return f~code; end
  if m~status\=="RETURNED" then return m~status
  o=""; do n over names~makearray(" "); o=o value(m,n); end; return o~substr(2)
no: return "refused" faultFrom(condition("O"))~code
paper: procedure; use arg text; signal on syntax name no2; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); return "accepted"
no2: return faultFrom(condition("O"))~message
value: procedure; use arg m,name; do y over m~cpu~people; if y~word(1)==name then return y~substr(max(12,name~length)+15); end; return "-"
r4: procedure; use arg name,ind,place="",type="",char=""; t="     I"name~left(10)"NS  "ind~left(2); if place\=="" then t=t||place~right(5)" "type||char; return t||"0A"x
i4: procedure; use arg from,to,dec="",name,format=" ",inds=""; return ("     I"copies(" ",29)format~left(1)from~right(5)to~right(5)dec~right(2)name~left(14)copies(" ",6)inds)~strip("T")||"0A"x
jobs: procedure; use arg text; signal on syntax name nojob; m=.AsmMachines~build("ibm-cl",oneEach(text)); m~run(60000)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); return f~code; end
  o=m~environment~output; if o~pos("DSPLY")=0 then return o~changestr("0A"x,"|"); t=""; do l over o~makearray; if l~left(5)=="DSPLY" then t=t l~substr(6)~strip; else t=t l; end; return t~strip
nojob: return "refused" faultFrom(condition("O"))~message
shown: procedure; use arg text; signal on syntax name noshow; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); m~run(60000)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); return f~code; end
  t=""; do l over m~environment~output~makearray; if l~left(5)=="DSPLY" then t=t"|"l~substr(6)~strip; end; return t~substr(2)
noshow: return "refused" faultFrom(condition("O"))~code faultFrom(condition("O"))~message
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~line f~message
screens: procedure; use arg text,input,chip="ibm-rpgle"; signal on syntax name noscreen; m=.AsmMachines~build(chip,oneEach(text),input); m~run(60000)
  t=""; do l over m~environment~output~makearray; if l~left(7)=="SCREEN " then t=t"|"l~substr(8)~strip; end; t=t~substr(2)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return t f~message~word(5)~strip("T",":"); return t f~code; end
  return t
noscreen: return "refused" faultFrom(condition("O"))~code faultFrom(condition("O"))~message
hosted: procedure; use arg text; signal on syntax name nohost; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); w=.HostScreen~new; m~environment~workstation=w; m~run(60000)
  if m~fault\==.nil then return m~fault~code m~fault~message; return w~seen~substr(2)
nohost: return "refused" faultFrom(condition("O"))~code faultFrom(condition("O"))~message
ddsText: procedure; use arg text; d=.DdsDisplay~new("CUSTSCR",text~makearray~section(2)); t=""
  do x over d~formats; t=t"|"||x~name x~length; do g over x~fields; t=t g~name"."g~type"."g~digits"."g~decimals"."g~usage"."g~row"."g~column; end; t=t "keys"; do k over x~keys; t=t k[1]"."k[2]; end; end
  t=t"|file"; do k over d~keys; t=t k[1]"."k[2]; end; return t~substr(2)
textOf: procedure; use arg n; parse source . . p; s=.stream~new(p~left(p~lastPos("/"))n); s~open("read"); t=s~charin(1,s~chars); s~close; return t
/* the sources of these tests were written with several statements on a line; ILE RPG takes one, so each gets a line of its own here */
oneEach: procedure
  use arg text
  nl="0A"x; out=""; data=.false
  do l over text~makearray(nl)
    if l~left(2)=="**" & l~strip~upper\=="**FREE" then data=.true
    if data then do; out=out||l||nl; iterate; end
    if l~left(5)="" & pos(l~substr(6,1)~upper,"HFDICOPA")>0 & l~substr(7,1)\==" " | l~pos(";")=0 then do; out=out||l||nl; iterate; end
    quote=.false; t=""
    do i=1 to l~length
      c=l~subchar(i); if c=="'" then quote=\quote
      if \quote & c=="/" & l~substr(i+1,1)=="/" then do; t=t||l~substr(i); leave; end
      t=t||c
      if \quote & c==";" then do; r=l~substr(i+1)~strip; if r\=="" & r~left(2)\=="//" then do; out=out||t||nl; t=copies(" ",7); end; end
    end
    out=out||t||nl
  end
  return out
::requires "AsmMachines.cls"
::requires "AsmFrontEnd.cls"
::options digits 45

::class HostScreen                          /* a workstation that the host gives to the job */
::attribute seen
::method init
  expose seen
  seen=""
::method exchange
  expose seen
  use arg file,format,operation,out
  t=""; do n over out~allIndexes~sort; if out[n]~strip\=="" then t=t n"="out[n]~strip; end; seen=seen"|"operation file format||t
  a=.directory~new; if operation=="EXFMT" then do; a["AID"]="ENTER"; a["NAME"]="Host"; a["QTY"]="4"; end; return a

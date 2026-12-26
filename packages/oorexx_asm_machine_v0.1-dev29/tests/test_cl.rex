/* test_cl.rex - Control Language made into programs of the Machine Interface (dev16, dev17).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~passed=0; .local~failed=0
n="DCL &N *DEC (5 2); DCL &I *DEC (3 0); DCL &C *CHAR 10; DCL &S *CHAR 3; DCL &W *INT; DCL &H *INT 2; DCL &L *LGL; DCL &M *LGL VALUE('1'); DCL &A *CHAR 5 VALUE(AB); DCL &B *CHAR 5 'x  y'; DCL &D *DEC (5 2) VALUE(-12.5);"
/* declarations; IBM: a variable without VALUE begins as 0, blank or '0'; *DEC has 15 5, *CHAR 32 */
do l over .array~of("&N|0.00","&L|'0'","&A|'AB   '","&B|'x  y '","&D|-12.50"); parse var l v "|" want; call is "first value" v,run(n,"",v),want; end
call is "*DEC without LEN",run("DCL &X *DEC;","CHGVAR &X 1.234567","&X"),"1.23456"
call is "*CHAR without LEN",run("DCL &X *CHAR;","CHGVAR &X 'a'","&X")~length,34
/* CHGVAR.  IBM's text: a number in characters is right-aligned with leading zeros, its sign leftmost; characters in a number: sign right before it, blanks around it, too many decimals cut off (rounded for an integer), too many digits an error */
do l over .array~of("&N 1.999|&N|1.99","&N 999.99|&N|999.99","&N 1000|&N|MCH1210","&C &D|&C|'-000012.50'","&C 7|&C|'0000000007'","&S 12|&S|'012'","&S -12|&S|'-12'","&S -123|&S|CPF0819","&S 1234|&S|MCH1210","&S &D|&S|MCH1210","&N '12.349'|&N|12.34","&N ' +3 '|&N|3.00","&N ' '|&N|0.00","&N '1,5'|&N|1.50",-
  "&N '- 5'|&N|refused CONVERSION","&W '2.5'|&W|3","&W 2.5|&W|2","&A 'abcdefgh'|&A|'abcde'","&A (&B *TCAT 'z')|&A|'x  yz'","&A (&B !! 'z')|&A|'x  y '","&C (&A *CAT &B)|&C|'AB   x  y '","&C (&A *BCAT &B)|&C|'AB x  y   '","&C (&A !> &B !< '!')|&C|'AB x  y!  '","&C (&A *TCAT %SST(&B 4 1))|&C|'ABy       '",-
  "&C (%SST(&A 2 4) *CAT '.')|&C|'B   .     '","%SST(&A 2 2) 'QRS'|&A|'AQR  '","%SST(&A 1 5) 7|&A|'00007'","%SST(&A 5 2) 'x'|&A|refused OUTSIDE_STRING","&L (1 *EQ 1)|&L|'1'","&L (&A = 'AB')|&L|'1'","&L '1'|&L|'1'","&L 'x'|&L|refused BAD_OPERAND","&L (*NOT &M)|&L|'0'","&N (1 + 2 * 3)|&N|7.00","&N ((1 + 2) * 3)|&N|9.00",-
  "&N (10 - 4 - 3)|&N|3.00","&N (-2 * -3)|&N|6.00","&N (10 / 4)|&N|2.50","&C (2 * 21)|&C|'0000000042'","&C (1 / 3)|&C|refused NOT_MODELLED","&N (&A + 1)|&N|refused BAD_OPERAND","&C X'C1C2'|&C|'AB        '","&C 'don''t'|&C|'don''t     '","&X 1|&N|refused UNDEFINED_LABEL")
  parse var l t "|" v "|" want; if v=="&C" & want~pos("''")>0 then want="'don't     '"; call is "CHGVAR" t,run(n,"CHGVAR" t~changestr("!!","||")~changestr("!>","|>")~changestr("!<","|<"),v),want
end
/* what stands in a variable goes another way than a constant */
do l over .array~of("'12.349'|12.34","' +3'|3.00","'-3'|-3.00","' '|0.00","'1,5'|1.50","'- 5'|CPF0818","'5-'|CPF0818","'1.2.3'|CPF0818","'12A'|CPF0818","'1000'|MCH1210","'.5'|0.50"); parse var l t "|" want; call is "CHGVAR of a variable with" t,run(n,"CHGVAR &C" t"; CHGVAR &N &C","&N"),want; end
do l over .array~of("&I 2 &W|&C (&A *CAT 'x')|2|'AB   x    '","&W 1 &H|&C (%SST(&B &W &H) *CAT '!')|3|'x  !      '"); parse var l . "|" t "|" k "|" want; call is "places in variables:" t,run(n,"CHGVAR &W 1; CHGVAR &H" k"; CHGVAR" t,"&C"),want; end
call is "%BIN",run(n,"CHGVAR &C X'0000012C0005'; CHGVAR &N (%BIN(&C 1 4) + %BIN(&C 5 2))","&N"),"305.00"
/* conditions; the first six are IBM's examples of logical expressions with the values they are shown with */
v="DCL &A *CHAR 3 VALUE('0'); DCL &B *CHAR 3 VALUE('1'); DCL &R *CHAR 1; DCL &LA *LGL VALUE('0'); DCL &LB *LGL VALUE('1'); DCL &LC *LGL VALUE('1'); DCL &N *DEC (5 0) 7; DCL &X *CHAR 3 ABC; DCL &Y *CHAR 3 XYZ;"
do l over .array~of("(&X=&X) *AND (&X=&Y)|n","&LA *OR &LB|y","&LA *OR &LB *OR &LC|y","&LA *AND &LB *AND &LC|n","&LB *AND *NOT &LA|y","&X *EQ &Y|n","&LA *OR &LB *AND &LA|n","(&LA *OR &LB) *AND &LB|y","&N *GT 6|y","&N > 7|n","&N *GE 7|y","&N < 7.5|y","&N *NG 7|y","&N ¬> 6|n","&N *NE 7|n","&N ¬= 7|n","&X *LT ABD|y","&X *EQ 'ABC   '|y",-
  "&X = AB|n","&LA|n","&LB|y","*NOT &LA|y","¬ &LA|y","&LB *EQ '1'|y","&N + 1 *EQ 8|y","&N *EQ '7'|refused BAD_OPERAND","&N *AND &LA|refused BAD_OPERAND","&N|refused BAD_OPERAND","&X *EQ|refused BAD_OPERAND","(&N = 7|refused BAD_OPERAND","&N *IS 7|refused BAD_OPERAND","'x' *CAT 'y' *EQ xy|n","'X' *CAT 'Y' *EQ xy|y")
  parse var l c "|" want; p=l~lastPos("|"); c=l~left(p-1); want=l~substr(p+1); if want=="y" | want=="n" then want="'"want"'"
  call is "IF" c,run(v,"IF COND("c") THEN(CHGVAR &R 'y'); ELSE CMD(CHGVAR &R 'n')","&R"),want
end
/* structure */
s="DCL &I *INT; DCL &J *INT; DCL &R *CHAR 20; DCL &T *CHAR 1;"
do l over .array~of("DOFOR &I 1 5; CHGVAR &R (&R *TCAT 'x'); ENDDO|xxxxx","DOFOR VAR(&I) FROM(9) TO(1) BY(-4); CHGVAR &T &I; CHGVAR &R (&R *TCAT &T); ENDDO|951","DOFOR &I 5 1; CHGVAR &R 'x'; ENDDO|","CHGVAR &I 3; DOWHILE (&I *GT 0); CHGVAR &R (&R *TCAT '.'); CHGVAR &I (&I - 1); ENDDO|...",-
  "CHGVAR &I 0; DOUNTIL (&I *LE 0); CHGVAR &R (&R *TCAT '.'); CHGVAR &I (&I - 1); ENDDO|.","OUT: DOFOR &I 1 3; DOFOR &J 1 3; IF (&J *EQ 2) ITERATE; IF (&I *EQ 2) (LEAVE OUT); CHGVAR &R (&R *TCAT a); ENDDO; ENDDO|AA","DOFOR &I 1 9; IF (&I = 2) THEN(ITERATE); IF (&I = 4) THEN(LEAVE); CHGVAR &T &I; CHGVAR &R (&R *TCAT &T); ENDDO|13",-
  "CHGVAR &I 2; SELECT; WHEN (&I = 1) (CHGVAR &R one); WHEN (&I = 2) THEN(CHGVAR &R two); OTHERWISE (CHGVAR &R many); ENDSELECT|TWO","CHGVAR &I 5; SELECT; WHEN (&I = 1) (CHGVAR &R one); OTHERWISE DO; CHGVAR &R m; CHGVAR &R (&R *TCAT n); ENDDO; ENDSELECT|MN",-
  "IF (1 = 1) THEN(IF (1 = 2) THEN(CHGVAR &R a)); ELSE (CHGVAR &R b)|B","IF (1 = 2) THEN(IF (1 = 1) THEN(CHGVAR &R a)); ELSE (CHGVAR &R b)|","IF (1 = 2) THEN(IF (1 = 1) THEN(CHGVAR &R a)); ELSE (CHGVAR &R b); ELSE (CHGVAR &R c)|C","IF (1 = 2) THEN(DO); CHGVAR &R a; ENDDO; ELSE CMD(IF (1 = 1) THEN(DO)); CHGVAR &R d; ENDDO|D",-
  "CHGVAR &I 1; AGAIN: CHGVAR &R (&R *TCAT x); CHGVAR &I (&I + 1); IF (&I < 4) (GOTO AGAIN)|XXX","CHGVAR &R a; RETURN; CHGVAR &R b|A","CALLSUBR ONE; CALLSUBR ONE; CHGVAR &R (&R *TCAT z); SUBR ONE; CHGVAR &R (&R *TCAT o); IF (&I = 1) RTNSUBR; CHGVAR &I 1; CHGVAR &R (&R *TCAT p); ENDSUBR|OPOZ")
  parse var l code "|" want; call is code~left(70),run(s,code,"&R"),"'"want~left(20)"'"
end
/* what is refused */
do l over .array~of("BAD_DIRECTIVE|DOFOR &I 1 2","BAD_DIRECTIVE|ENDDO","BAD_DIRECTIVE|RETURN; DCL &K *INT","BAD_DIRECTIVE|LEAVE","BAD_DIRECTIVE|SELECT; ENDSELECT","NOT_MODELLED|DSPLIB QGPL","NOT_MODELLED|RTVSYSVAL SYSVAL(QDATE) RTNVAR(&R)","UNDEFINED_LABEL|GOTO NOWHERE","LABEL_TWICE|A: RETURN; A: RETURN","UNDEFINED_LABEL|CALLSUBR NONE","BAD_OPERAND|CHGVAR &R","BAD_OPERAND|CHGVAR &R (a","BAD_OPERAND|CHGVAR VAR(&R) VAR(&R)","BAD_OPERAND|SNDPGMMSG",-
  "NOT_MODELLED|CHGVAR &R %TRIM(&R)","BAD_DIRECTIVE|ELSE (RETURN)","NOT_MODELLED|CALL X (&I + 1)") ; parse var l want "|" code; call is "refused:" code,run(s,code,"&R"),"refused" want
end
do l over .array~of("DCL &X *DEC (16 2)","DCL &X *CHAR 0","DCL &X *CHAR 2 'abc'","DCL X *INT","DCL &X *INT; DCL &X *INT","DCL &X *LGL VALUE('2')"); t=run(l";","","&X"); call ok "refused:" l "-" t,t~left(8)=="refused " ; end
/* text over several lines: + leaves out the blanks in front, - keeps them */
call is "+",run("DCL &R *CHAR 20;","CHGVAR &R 'ab+@   cd'","&R"),"'"left("abcd",20)"'"
call is "-",run("DCL &R *CHAR 20;","CHGVAR &R 'ab-@   cd'","&R"),"'"left("ab   cd",20)"'"
call is "a comment between",run("DCL &R *CHAR 4;","CHGVAR /* to */ VAR(&R) + /* and@ on */ @ VALUE(x)","&R"),"'X   '"
/* messages, and errors that are caught.  Machine exceptions have MCH numbers; the function check CPF9999 catches what nobody else took, and CPF0000 includes it */
m="DCL &N *DEC (3 0) 1; DCL &Z *DEC (3 0); DCL &R *CHAR 20 'none'; DCL &P *CHAR 10 NOPGM;"
do l over .array~of("CHGVAR &N (&N / &Z); MONMSG MCH1211 EXEC(CHGVAR &R div)|DIV","CHGVAR &N (&N / &Z); MONMSG MCH1210 EXEC(CHGVAR &R size); MONMSG MCH0000 EXEC(CHGVAR &R any)|ANY","CHGVAR &N (&N / &Z); MONMSG MCH1200 EXEC(CHGVAR &R c)|C","CHGVAR &N (&N / &Z); MONMSG CPF0000 EXEC(CHGVAR &R f)|F",-
  "CHGVAR &N (&N / &Z); MONMSG CPF9999 EXEC(DO); CHGVAR &R a; CHGVAR &R (&R *TCAT b); ENDDO|AB","CHGVAR &N (&N / &Z); MONMSG MCH1211; CHGVAR &R on|ON","CHGVAR &N (&N / &Z); MONMSG CPF9800 EXEC(CHGVAR &R x)|MCH1211","CALL NOPGM; MONMSG MCH3401 EXEC(CHGVAR &R no)|NO","CALL &P; MONMSG MCH3401 EXEC(CHGVAR &R no)|NO",-
  "CHGVAR &N 5; MONMSG MCH0000 EXEC(CHGVAR &R bad); CHGVAR &N (&N / &Z)|MCH1211","CHGVAR &N 'x'; MONMSG CPF0818 EXEC(CHGVAR &R c)|refused CONVERSION","CHGVAR &N &P; MONMSG CPF0818 EXEC(CHGVAR &R c)|C","CHGVAR &N &P; MONMSG (CPF0817 CPF0819 CPF0818 CPF0101 CPF0102 CPF0103) EXEC(CHGVAR &R c)|C","CHGVAR &N &P|CPF0818",-
  "SNDPGMMSG MSGID(CPF9898) MSGF(QCPFMSG) MSGDTA('gone') MSGTYPE(*ESCAPE)|CPF9898","SNDPGMMSG MSGID(CPF9898) MSGF(QSYS/QCPFMSG) MSGDTA('gone') MSGTYPE(*ESCAPE) TOPGMQ(*SAME); MONMSG CPF9898 EXEC(CHGVAR &R own)|OWN")
  parse var l code "|" want; if want~words=1 & want~datatype("X")=0 & \(want~left(3)=="MCH" | want~left(3)=="CPF") | wordpos(want,"C F AB ANY NO ON OWN DIV")>0 then want="'"want~left(20)"'"
  call is code~left(75),run(m,code,"&R"),want
end
do l over .array~of("MONMSG MCH1211 EXEC(GOTO ERR); CHGVAR &N (&N / &Z); RETURN; ERR: CHGVAR &R err|ERR","MONMSG MCH0000; CHGVAR &N (&N / &Z); CHGVAR &R after|AFTER","MONMSG MCH1211 EXEC(GOTO ERR); CHGVAR &N (&N / &Z); MONMSG MCH0000 EXEC(CHGVAR &R near); RETURN; ERR: CHGVAR &R err|NEAR","MONMSG CPF9999 EXEC(GOTO ERR); CHGVAR &N (&N / &Z); MONMSG MCH1210; RETURN; ERR: CHGVAR &R err|ERR")
  parse var l code "|" want; call is "whole program:" code~left(60),run(m,code,"&R"),"'"want~left(20)"'"
end
call onPaper "MONMSG CPF0000 EXEC(CHGVAR &R x)","whole program can only do GOTO"
/* programs that call each other, in CL and Machine Interface: numbers go as decimal 15 5, characters in 32 bytes, variables as themselves */
tax="@/* CRTCLPGM: TAX */@PGM (&NET &SUM)@DCL &NET *DEC (15 5)@DCL &SUM *DEC (7 2)@IF (&NET < 0) THEN(SNDPGMMSG MSGID(CPF9898) MSGF(QCPFMSG) MSGDTA('Below 0') MSGTYPE(*ESCAPE))@CHGVAR &SUM (&NET * 1.2)@ENDPGM"
c="DCL &S *DEC (7 2); DCL &R *CHAR 20;"
call is "CL calls CL",run(c,"CALL TAX (100 &S)","&S",tax),"120.00"
call is "an escape message ends the program",run(c,"CALL PGM(*LIBL/TAX) PARM(-1 &S)","&S",tax),"CPF9898"
call is "and the caller takes it",run(c,"CALL TAX (-1 &S); MONMSG CPF9898 EXEC(CHGVAR &R caught)","&R",tax),"'CAUGHT              '"
call is "by its class",run(c,"CALL TAX (-1 &S); MONMSG CPF9800 EXEC(CHGVAR &R caught)","&R",tax),"'CAUGHT              '"
call is "too few arguments",run(c,"CALL TAX (1)","&S",tax),"MCH0802"
mi="@/* QPRCRTPG: UPPER */@DCL DD T CHAR(32) PARM; DCL DD N BIN(2) PARM; DCL OL L (T, N) PARM EXT; ENTRY * (L) EXT; TRIML N, T, ' '; RTX *; PEND;"
call is "CL calls Machine Interface",run("DCL &K *INT 2;","CALL UPPER ('four' &K)","&K",mi),"4"
m=.AsmMachines~build("ibm-mi","DCL DD N PKD(15,5) INIT(P'50'); DCL DD S PKD(7,2); DCL OL L (N, S) ARG; DCL SYSPTR T INIT(""TAX"", TYPE(PGM)); ENTRY * EXT; CALLX T, L, *; RTX *; PEND;"tax~changestr("@","0A"x)); m~run(500); call is "Machine Interface calls CL",value(m,"S"),"60.00"
/* commands of the system, by QCMDEXC; the numbers of their messages are IBM's */
do l over .array~of("DLTF QTEMP/X; MONMSG CPF2105 EXEC(CHGVAR &R none)|NONE","DLTF QTEMP/X|CPF2105","CRTPF QTEMP/X RCDLEN(80); CHKOBJ QTEMP/X *FILE; CHGVAR &R there|THERE","CRTPF QTEMP/X RCDLEN(80); CRTPF QTEMP/X RCDLEN(80)|CPF7302","CRTPF QTEMP/X RCDLEN(80); DLTF X; CHKOBJ QTEMP/X *FILE|CPF9801","CRTPF QTEMP/X RCDLEN(80); CHKOBJ QGPL/X *FILE|CPF9801","CRTPF X RCDLEN(80); CHKOBJ QGPL/X *FILE; CHGVAR &R ok|OK",-
  "CHKOBJ MAIN *PGM; CHGVAR &R ok|OK","CHKOBJ NOPE *PGM|CPF9801","CRTPF QTEMP/&P RCDLEN(&N) TEXT('a (b) &P'); CHKOBJ OBJ(QTEMP/&P) OBJTYPE(*FILE); CHGVAR &R var|VAR","DLTF PAYLIB/X|refused","CRTPF QTEMP/X|refused","CHKOBJ X *DTAARA|refused")
  parse var l code "|" want; got=run("DCL &R *CHAR 20; DCL &P *CHAR 10 FILE1; DCL &N *DEC (5 0) 80;",code,"&R"); if want=="refused" then do; if got~word(got~words)=="NOT_MODELLED" then got="refused"; end; else if want~left(3)\=="CPF" then want="'"want~left(20)"'"; call is code~left(75),got,want
end
do l over .array~of("0|0","7|7","-7|-7","0.5|.50","-0.5|-.50","12.5|12.50","-12.5|-12.50","999.99|999.99","0.00|.00"); parse var l v "|" want; call is "%CHAR of" v,run("DCL &N *DEC (5 2); DCL &I *DEC (3 0); DCL &R *CHAR 9;",word("CHGVAR_&N_"v" CHGVAR_&I_"v,1+(want~pos(".")=0))~translate(" ","_")"; CHGVAR &R (x *CAT %CHAR("word("&N &I",1+(want~pos(".")=0))") *CAT y)","&R"),"'"||("X"want"Y")~left(9)"'"; end
/* a program that Gemini wrote for CL, unchanged, and what it says of its second call: that it exercises the path with MONMSG.  IBM: MONMSG sees what is sent to the program itself, and an
 * escape message to the caller ends the sender at once.  So the caller gets CPF9898, ERRHANDLE is not reached, and the file is left behind; with TOPGMQ(*SAME) the trap is reached. */
gem=textOf("testcl.clp"); caller="PGM;CALL PGM(QTEMP/TESTCL) PARM('ALPHA' 'NORM');CALL PGM(QTEMP/TESTCL) PARM('BETA' 'FAIL');MONMSG CPF9898 EXEC(SNDPGMMSG CALLER);CHKOBJ QTEMP/CLTESTF *FILE;MONMSG CPF9801 EXEC(RETURN);SNDPGMMSG LEFT;ENDPGM;/* CRTCLPGM: TESTCL */;"~translate("0A"x,";")
lines="TESTCL start: INPUT=ALPHA MODE=NORM.|TESTCL PASS: RC=0.|TESTCL start: INPUT=BETA MODE=FAIL.|"
m=.AsmMachines~build("ibm-cl",caller||gem); m~run(5000); call is "TESTCL by Gemini",m~status m~environment~output~changestr("0A"x,"|"),"RETURNED" lines"CALLER|LEFT|"
m=.AsmMachines~build("ibm-cl",caller||gem~changestr("MSGTYPE(*ESCAPE)","MSGTYPE(*ESCAPE) TOPGMQ(*SAME)")); m~run(5000); call is "and with *SAME",m~status m~environment~output~changestr("0A"x,"|"),"RETURNED" lines"TESTCL ERROR: trapped CPF0000, RC=99.|LEFT|"
m=.AsmMachines~build("ibm-cl",textOf("../examples/orders.clp")); m~run(3); call is "the command above its first instruction",.AsmView~new(m)~statementLine(m~tapeAt(1))~word(1) .AsmView~new(m)~statementLine(m~tapeAt(1))~word(3),"--- DOFOR"
/* what it prints; and back, forward, frozen, recorded */
t="PGM;DCL &I *INT;DCL &T *CHAR 2;DOFOR &I 1 3;CHGVAR &T &I;SNDPGMMSG ('Line' *BCAT &T);ENDDO;SNDPGMMSG MSGID(CPF9897) MSGF(QCPFMSG) MSGDTA('Done') MSGTYPE(*COMP);ENDPGM"~translate("0A"x,";")
m=.AsmMachines~build("ibm-cl",t); start=snap(m); m~run(2000); call is "printed",m~environment~output~changestr("0A"x,"|"),"Line 01|Line 02|Line 03|Done|"
a=snap(m); n=m~steps; do while m~back; end; call is "back",snap(m),start; do while m~forward; end; call is "forward",snap(m),a
do j=7 to n by 11; m2=.AsmMachines~build("ibm-cl",t); m2~run(j); c=.AsmState~new~thaw(.AsmState~new~freeze(m2)~encoded); c~run(2000); if snap(c)\==a then do; call ok "frozen after" j,.false; leave; end; end; call ok "frozen and thawed",.true
q=.AsmRecording~request(.AsmMachines~build("ibm-cl",t),2000); r=.AsmRecording~new(q,asmRun(q))~machine; do while r~forward; end; call is "in a recording",snap(r),a
m=.AsmMachines~build("ibm-cl",textOf("../examples/orders.clp")); m~run(500); call is "orders.clp",m~status m~environment~output~changestr("0A"x,"|"),"RETURNED Order -2 was left out|Total 0000109.71|"      /* 3*7.95 + 12*7.95*0.9 */
/* Leif Svalgaard, "MI Programming": MIHELLO with SHOWMSG as printed, through entry 4268 of the system entry point table */
hello=textOf("showmsg.mi")
m=.AsmMachines~build("ibm-mi",'ENTRY * EXT; CPYBLAP MSG-TEXT, "Hello World", " "; CALLI SHOW-MESSAGE, *, .SHOW-MESSAGE; RTX *;'"0A"x||hello"PEND;"); m~run(50); call is "MIHELLO",m~status m~environment~output,"RETURNED Hello World"||"0A"x
/* a space with DIR: his layout of the machine attributes, the counter goes on from each item, POS sets it */
d="DCL DD AREA CHAR(64) BDRY(16) INIT('abcdefghijklmnopqrstuvwxyz'); DCL SPCPTR .S INIT(AREA); DCL SPC S BAS(.S); DCL DD P1 BIN(4) DIR; DCL DD P2 CHAR(4) DIR; DCL DD STAMP CHAR(8) DIR POS(9); DCL DD SERIAL CHAR(3) DIR POS(9); DCL DD NEXT CHAR(2) DIR; DCL DD OVER CHAR(3) DEF(S) POS(24); DCL SPCPTR PTR DIR; DCL DD R CHAR(8) INIT('--------');"
do l over .array~of("P2|efgh----","STAMP|ijklmnop","SERIAL|ijk-----","NEXT|lm------","OVER|xyz-----"); parse var l v "|" want; m=.AsmMachines~build("ibm-mi",d "ENTRY * EXT; CPYBLA R," v"; RTX *; PEND;"); m~run(9); call is "SPC" v,value(m,"R"),"'"want"'"; end
do l over .array~of("DCL DD X CHAR(1) DIR;|no space","DCL SPC S BAS(.P); DCL SPCPTR .P; DCL DD X CHAR(1) DIR INIT('x');|INIT","DCL SPC S;|without a pointer"); parse var l t "|" why; m=paper("ibm-mi",t "ENTRY * EXT; RTX *; PEND;"); call ok "refused:" t m,m~pos(why)>0; end
m=.AsmMachines~build("ibm-mi","DCL SYSPTR .SEPT(6440) BAS(P); DCL DD PCO CHAR(80) BASPCO; DCL SPCPTR P DEF(PCO) POS(1); DCL OL L; ENTRY * EXT; CALLX .SEPT(4269), *, *; RTX *; PEND;"~changestr("DCL OL L; ","")); m~run(9); call is "an entry that is not here",m~fault~code,"NOT_MODELLED"
say .local~passed "passed," .local~failed "failed"; exit .local~failed>0
run: procedure; use arg d,code,name,more=""
  signal on syntax name no; t=("PGM;"d||code";ENDPGM")~changestr("; ",";")~translate("0A"x,";")~changestr("@","0A"x)||more~changestr("@","0A"x)
  m=.AsmMachines~build("ibm-cl",t); m~run(5000)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); h=f~hint; p=h~pos("MCH"); if p>0 then return h~substr(p,7); return f~code; end
  if m~status\=="RETURNED" then return m~status
  return value(m,name)
no: return "refused" faultFrom(condition("O"))~code
paper: procedure; use arg chip,t; signal on syntax name no2; m=.AsmMachines~build(chip,t); return "accepted"
no2: return faultFrom(condition("O"))~message
onPaper: procedure; use arg code,why; t=paper("ibm-cl",("PGM;DCL &R *CHAR 2;"code";ENDPGM")~translate("0A"x,";")); call ok "refused:" code "-" t,t~pos(why)>0; return
value: procedure; use arg m,name; do x over m~cpu~people; if x~word(1)==name then return x~substr(max(12,name~length)+15); end; return "-"
textOf: procedure; use arg n; parse source . . p; s=.stream~new(p~left(p~lastPos("/"))n); s~open("read"); t=s~charin(1,s~chars); s~close; return t
snap: procedure; use arg m
  t=m~steps m~status m~cpu~pc m~environment~output; do x over m~memories; do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  return t
ok: procedure; use arg what,good
  if good then .local~passed=.local~passed+1; else do; .local~failed=.local~failed+1; say "FAILED" what; end
  return
is: procedure; use arg what,got,want
  if want=="?" then do; say "   ?" what "->" got; return; end
  call ok what,got==want
  if got\==want then do; say "   got " got~left(160)~strip; say "   want" want~left(160)~strip; end
  return
::requires "AsmMachines.cls"
::requires "AsmFrontEnd.cls"
::requires "AsmState.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::options digits 45

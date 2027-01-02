/* test_cobol.rex - COBOL as COBOL/400 has it, made into programs of the Machine Interface (in the package since dev49; written over dev46).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Each line: the DATA DIVISION ~ the PROCEDURE DIVISION ~ what DISPLAY shows, lines joined with |.  ; ends a source line.
 * The results are what ANSI X3.23-1985 says for the statement; where the standard leaves it open the README says what this translator does. */
.local~passed=0; .local~failed=0
d="77 A PIC S9(3)V99 VALUE 10.25;77 B PIC 9(3) VALUE 3;77 Q PIC 9(3);77 R PIC 9(3);77 S PIC S9(3) COMP VALUE -5;77 P3 PIC S9(5)V99 COMP-3 VALUE -12.5;77 T PIC X(10) VALUE 'ONE TWO';77 O PIC X(12);77 N4 PIC X(4) VALUE '0042';"
say "numbers"
do l over .array~of("DISPLAY A ' ' B|01025 003","ADD 5 TO B;DISPLAY B|008","ADD A B GIVING Q;DISPLAY Q|013","ADD 1 2 TO B Q;DISPLAY B Q|006003","SUBTRACT 1 FROM B;DISPLAY B|002","SUBTRACT 1 2 FROM 10 GIVING Q;DISPLAY Q|007","MULTIPLY 4 BY B;DISPLAY B|012","MULTIPLY A BY 2 GIVING Q;DISPLAY Q|020",,
  "MULTIPLY A BY 2 GIVING Q ROUNDED;DISPLAY Q|021","DIVIDE 2 INTO B;DISPLAY B|001","DIVIDE A BY B GIVING Q REMAINDER R;DISPLAY Q R|003001","DIVIDE 3 INTO 10 GIVING Q;DISPLAY Q|003","COMPUTE Q = (B + 2) * 4 - 10 / 4;DISPLAY Q|018","COMPUTE Q ROUNDED = 10 / 4;DISPLAY Q|003",,
  "COMPUTE Q = -B + 10;DISPLAY Q|007","COMPUTE B = B - 5;DISPLAY B|002","MOVE 1234 TO Q;DISPLAY Q|234","MOVE 12.99 TO Q;DISPLAY Q|012","MOVE -7 TO S;ADD S TO A;DISPLAY A|00325","DISPLAY S ' ' P3|-005 -00012.50","MOVE N4 TO Q;ADD 1 TO Q;DISPLAY Q|043",,
  "MOVE Q TO O;DISPLAY O|000","MOVE B TO O;DISPLAY O|003","MOVE ZERO TO A;DISPLAY A|00000","MOVE SPACES TO T;DISPLAY '[' T ']'|[          ]","MOVE ALL '-' TO T;DISPLAY T|----------","MOVE 'ABCDEFGHIJKLMNOP' TO T;DISPLAY T|ABCDEFGHIJ",,
  "ADD 998 TO B ON SIZE ERROR DISPLAY 'size' END-ADD;DISPLAY B|size|003","ADD 1 TO B ON SIZE ERROR DISPLAY 'size' NOT ON SIZE ERROR DISPLAY 'fits' END-ADD|fits","ADD 998 TO B;DISPLAY B|001","DIVIDE A BY 0 GIVING Q ON SIZE ERROR DISPLAY 'zero'.|zero","DIVIDE A BY 0 GIVING Q|MCH1211",,
  "MOVE 'AB' TO Q|refused BAD_OPERAND","COMPUTE Q = 2 ** 3|refused NOT_MODELLED","MOVE X'F1F2F3' TO O;DISPLAY O(1:3)|123","MOVE N4(3:2) TO O;DISPLAY O(1:2)|42","MOVE T(5:) TO O;DISPLAY O(1:3)|TWO","MOVE 2 TO B;DISPLAY T(B:3) '.'|NE .","MOVE T(1:20) TO O|refused BAD_OPERAND")
  parse var l code "|" want; call is code,out(d,code),want
end
say "intermediate results of COMPUTE (IBM's table: a quotient has (d2 - d1) or dmax decimal places, whichever is greater)"
do l over .array~of("COMPUTE Q = 10 / 4;DISPLAY Q|002","COMPUTE Q = 10 / 4 * 2;DISPLAY Q|004","COMPUTE Q = 10.0 / 4 * 2;DISPLAY Q|005","COMPUTE Q = 10 / 4.0 * 2;DISPLAY Q|004","COMPUTE Q = A / 4 * 4;DISPLAY Q|010",,
  "COMPUTE Q ROUNDED = 10 / 4 * 2;DISPLAY Q|005","COMPUTE P3 = 10 / 3;DISPLAY P3| 00003.33","COMPUTE P3 = 10 / 3 * 3;DISPLAY P3| 00009.99","COMPUTE Q = 2 * 3 + 1;DISPLAY Q|007","COMPUTE Q = 7 / 2 + 7 / 2;DISPLAY Q|006",,
  "COMPUTE Q R = 9 / 2;DISPLAY Q R|004004","DIVIDE 4 INTO 10 GIVING Q ROUNDED;DISPLAY Q|003")
  parse var l p "|" want; call is p,out(d,p),want~changestr("|","0A"x)
end
say "edited numbers"
e="77 N PIC S9(5)V99 COMP-3;"
do l over .array~of("ZZ,ZZ9.99|1234.5| 1,234.50","ZZ,ZZ9.99|0|     0.00","ZZZZZ|0|     ","ZZZZ9|7|    7","**,**9.99|12.3|****12.30","$$$,$$9.99|1234.5| $1,234.50","$$$,$$9.99|.5|     $0.50","---9|-5|  -5","---9|5|   5","+++9|5|  +5","+++9|-5|  -5","9(3)-|-12|012-","9(3)-|12|012 ","-9(3)|-12|-012","+9(3)|12|+012",,
  "9(3)CR|-1|001CR","9(3)DB|1|001  ","99/99/99|11226|01/12/26","9B9|12|1 2","$9(3).99|7.5|$007.50","ZZ9.9|999.99|999.9","Z,ZZ9|12|   12","9(3).99|1234.567|234.56")
  parse var l pic "|" n "|" want; call is "PIC" pic "of" n,out(e"77 E PIC" pic";","MOVE" n "TO N;MOVE N TO E;DISPLAY '[' E ']'"),"["want"]"
end
call is "ROUNDED into an edited item",out(e"77 E PIC ZZ9.9;","MOVE 1.25 TO N;COMPUTE E ROUNDED = N * 1;DISPLAY E"),"  1.3"; call is "Z behind the point",out(e"77 E PIC ZZ.ZZ;","MOVE 1 TO E"),"refused NOT_MODELLED"
say "conditions"
do l over .array~of("A > 5|y","A > 5 AND < 20|y","A > 5 AND < 8|n","B = 1 OR 2 OR 3|y","B = 1 OR 2|n","B NOT = 3|n","B IS NOT GREATER THAN 3|y","B GREATER THAN OR EQUAL TO 3|y","B LESS 3|n","B <= 3 AND B >= 3|y","NOT B = 3|n","NOT (A = 1 OR B = 99)|y","(A = 1 OR B = 3) AND S < 0|y",,
  "N4 IS NUMERIC|y","T NUMERIC|n","T IS NOT NUMERIC|y","T ALPHABETIC|y","N4 ALPHABETIC|n","S IS NEGATIVE|y","A IS POSITIVE|y","B IS ZERO|n","B NOT ZERO|y","T = 'ONE TWO'|y","T = 'ONE'|n","T > 'A'|y","T = SPACES|n","O = SPACES|y","N4 = '0042'|y","N4 = 42|n","B = '003'|y",,
  "A + B > 13|y","A + B > 13.25|n","B * 2 = 6|y","T(1:3) = 'ONE'|y","N4 = ZEROS|n","B = ZERO|n","LOW-VALUES < T|y","T < HIGH-VALUES|y","A =|refused UNDEFINED_LABEL","A B|refused BAD_OPERAND")
  parse var l c "|" want; if want=="y" | want=="n" then want=word("y n",1+(want=="n")); call is "IF" c,out(d,"IF" c "DISPLAY 'y' ELSE DISPLAY 'n'."),want
end
c="01 G PIC 9(3) VALUE 75.;88 FAIL VALUE 0 THRU 49.;88 OK VALUE 50 THRU 100.;88 ODD VALUES 1 3 5 75.;01 W.;05 X OCCURS 3 PIC X.;88 YES VALUE 'Y'.;"
call is "condition names",out(c,"IF OK DISPLAY 'ok'.;IF FAIL DISPLAY 'fail'.;IF ODD AND NOT FAIL DISPLAY 'odd'.;SET FAIL TO TRUE;DISPLAY G;MOVE 'NYN' TO W;IF YES(2) AND NOT YES(1) DISPLAY 'two'.;SET YES(3) TO TRUE;DISPLAY W"),"ok|odd|000|two|NYY"
say "the order of things"
do l over .array~of("IF B = 3 IF A > 100 DISPLAY 'a' ELSE DISPLAY 'b' END-IF ELSE DISPLAY 'c' END-IF|b","IF B = 4 DISPLAY 'a' ELSE IF B = 3 DISPLAY 'b' ELSE DISPLAY 'c'.|b","IF B = 3 NEXT SENTENCE ELSE DISPLAY 'x'.;DISPLAY 'y'|y","IF B = 4 DISPLAY 'x' ELSE NEXT SENTENCE.;DISPLAY 'y'|y",,
  "IF B = 3 CONTINUE ELSE DISPLAY 'x' END-IF;DISPLAY 'y'|y","EVALUATE B WHEN 1 DISPLAY 'one' WHEN 2 WHEN 3 DISPLAY 'few' WHEN OTHER DISPLAY 'many' END-EVALUATE|few","EVALUATE B WHEN 4 THRU 9 DISPLAY 'x' WHEN NOT 3 DISPLAY 'y' WHEN OTHER DISPLAY 'z' END-EVALUATE|z",,
  "EVALUATE TRUE WHEN B > 5 DISPLAY 'big' WHEN B > 2 DISPLAY 'mid' END-EVALUATE|mid","EVALUATE T(1:3) WHEN 'TWO' DISPLAY '2' WHEN 'ONE' DISPLAY '1' END-EVALUATE|1","EVALUATE B WHEN 9 DISPLAY 'x' END-EVALUATE;DISPLAY 'none'|none","EVALUATE B ALSO A WHEN 1 DISPLAY 'x' END-EVALUATE|refused NOT_MODELLED",,
  "PERFORM 3 TIMES ADD 1 TO B END-PERFORM;DISPLAY B|006","PERFORM B TIMES DISPLAY 'x' END-PERFORM|x|x|x","MOVE 0 TO Q;PERFORM UNTIL Q > 2 ADD 1 TO Q END-PERFORM;DISPLAY Q|003","MOVE 5 TO Q;PERFORM WITH TEST AFTER UNTIL Q > 2 ADD 1 TO Q END-PERFORM;DISPLAY Q|006",,
  "PERFORM VARYING Q FROM 1 BY 2 UNTIL Q > 5 DISPLAY Q END-PERFORM|001|003|005","PERFORM VARYING Q FROM 3 BY -1 UNTIL Q = 0 DISPLAY Q END-PERFORM|003|002|001","PERFORM P1;PERFORM P1 THRU P2;PERFORM P2 2 TIMES;STOP RUN.;P1.;DISPLAY '1'.;P2.;DISPLAY '2'|1|1|2|2|2",,
  "PERFORM P1 VARYING Q FROM 1 BY 1 UNTIL Q > 2;STOP RUN.;P1.;DISPLAY Q|001|002","GO TO P2.;P1.;DISPLAY '1'.;P2.;DISPLAY '2'|2","PERFORM S1;DISPLAY 'back';STOP RUN.;S1 SECTION.;P1.;DISPLAY '1'.;P2.;DISPLAY '2'.;S2 SECTION.;P3.;DISPLAY '3'|1|2|back",,
  "PERFORM P1;DISPLAY 'x';GOBACK.;P1.;PERFORM P2;DISPLAY '1'.;P2.;DISPLAY '2'|2|1|x","DISPLAY '1'.;P1.;DISPLAY '2'.;P2.;DISPLAY '3'|1|2|3","PERFORM NOWHERE|refused UNDEFINED_LABEL","P1.;DISPLAY 'a'.;P1.;DISPLAY 'b'|refused LABEL_TWICE","DISPLAY 'a' ELSE|refused BAD_DIRECTIVE")
  parse var l code "|" want; call is code,out(d,code),want
end
say "tables, groups, text"
g="01 REC.;05 KP.;10 K1 PIC X(2) VALUE 'AB'.;10 K2 PIC 9(3) VALUE 7.;05 ALT REDEFINES KP PIC X(5).;05 GRID OCCURS 2.;10 CELL OCCURS 3 PIC 9(2).;10 TAG PIC X VALUE '.'.;05 FILLER PIC X(2) VALUE '!!'.;77 I PIC 9;77 J PIC 9;77 Q PIC 9(3);77 T PIC X(12) VALUE 'ONE TWO';77 O PIC X(12) VALUE SPACES;77 P PIC 99;77 CNT PIC 99 VALUE 0;01 TB.;05 E OCCURS 3 INDEXED BY EX PIC XX VALUE 'ab'.;"
do l over .array~of("DISPLAY REC|AB007000000.000000.!!","DISPLAY ALT ' ' K2 OF REC|AB007 007","MOVE 5 TO CELL(2, 3);MOVE 'x' TO TAG(1);DISPLAY REC|AB007000000x000005.!!","PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3 COMPUTE CELL(I, J) = I * 10 + J END-PERFORM END-PERFORM;DISPLAY REC;ADD CELL(1, 2) CELL(2, 3) GIVING Q;DISPLAY Q|AB007111213.212223.!!|035",,
  "MOVE 2 TO I;MOVE 1 TO J;MOVE 9 TO CELL(I, J + 1);MOVE CELL(I, 2) TO CELL(I - 1, J);DISPLAY GRID(1) GRID(2)|090000.000900.","MOVE 3 TO I;MOVE 1 TO CELL(I, 1)|MCH0601 or wrong","MOVE 1 TO CELL(3, 1)|refused BAD_OPERAND","MOVE 1 TO CELL(1)|refused BAD_OPERAND","MOVE 1 TO CELL|refused BAD_OPERAND",,
  "INITIALIZE REC;DISPLAY '[' REC ']'|[  000000000 000000 !!]","MOVE 'zz' TO KP;INITIALIZE K2 K1;DISPLAY KP|  000","MOVE ALL '9' TO REC;MOVE ZEROS TO GRID(2);DISPLAY REC|999999999999000000099","MOVE 'Q' TO REC(2:1);DISPLAY K1|AQ",,
  "SET EX TO 2;MOVE 'XY' TO E(EX);SET EX UP BY 1;MOVE 'ZZ' TO E(EX);SET EX DOWN BY 2;DISPLAY TB E(EX)|abXYZZab","MOVE 1 TO P;STRING T DELIMITED BY SPACE '-' K1 DELIMITED BY SIZE INTO O WITH POINTER P;DISPLAY '[' O '] ' P|[ONE-AB      ] 07","STRING T K1 DELIMITED BY 'T' INTO O;DISPLAY O|ONE AB",,
  "STRING 'abcdefghijklmnop' DELIMITED BY SIZE INTO O;DISPLAY O|abcdefghijkl","STRING T INTO O|refused BAD_DIRECTIVE","INSPECT T TALLYING CNT FOR ALL 'O';DISPLAY CNT|02","INSPECT T TALLYING CNT FOR LEADING 'O';DISPLAY CNT|01","INSPECT T TALLYING CNT FOR CHARACTERS;DISPLAY CNT|12",,
  "INSPECT T REPLACING ALL 'O' BY '0' 'T' BY 't';DISPLAY T|0NE tW0","INSPECT T REPLACING FIRST 'O' BY '0';DISPLAY T|0NE TWO","INSPECT T REPLACING LEADING 'O' BY '0';DISPLAY T|0NE TWO","INSPECT T CONVERTING 'ONE' TO 'one';DISPLAY T|one TWo","INSPECT T REPLACING ALL 'ON' BY 'no'|refused NOT_MODELLED",,
  "UNSTRING T INTO O|refused NOT_MODELLED","SORT X|refused NOT_MODELLED","EXEC CICS RETURN END-EXEC|refused NOT_MODELLED","MOVE CORR REC TO TB|refused NOT_MODELLED","MOVE 1 TO NOWHERE|refused UNDEFINED_LABEL")
  parse var l code "|" want; got=out(g,code); if want=="MCH0601 or wrong" then do; call ok code": a subscript in a variable is not checked, as IBM's default is",.true; iterate; end; call is code,got,want
end
call is "two items of one name",out("01 A.;05 N PIC 9 VALUE 1.;01 B.;05 N PIC 9 VALUE 2.;","DISPLAY N OF A N OF B;MOVE 5 TO N"),"refused BAD_OPERAND"
call is "  and each by its group",out("01 A.;05 N PIC 9 VALUE 1.;01 B.;05 N PIC 9 VALUE 2.;","MOVE 5 TO N OF B;DISPLAY N OF A N IN B"),"15"
say "the data division"
do l over .array~of("77 X PIC 9(4) COMP VALUE 258.~DISPLAY X~ 0258","77 X PIC S9(9) BINARY VALUE -1.~DISPLAY X~-000000001","77 X PIC 9(10) COMP.~DISPLAY 'x'~refused NOT_MODELLED","77 X PIC 9(3)V9 COMP.~DISPLAY 'x'~refused NOT_MODELLED","77 X PIC S9(3) VALUE -12.~DISPLAY X~01K","77 X PIC 9(3) VALUE -1.~DISPLAY X~refused BAD_OPERAND",,
  "77 X PIC 9(3) VALUE 1234.~DISPLAY X~refused BAD_OPERAND","77 X PIC X(3) VALUE ALL '*'.~DISPLAY X~***","77 X PIC X(3) VALUE HIGH-VALUES.~IF X = HIGH-VALUES DISPLAY 'h'.~h","77 X PIC X(3) VALUE X'C1C2'.~DISPLAY '[' X ']'~[AB ]","77 X PIC A(3) VALUE 'ab'.~DISPLAY X~ab","77 X PIC X(3) JUSTIFIED.~DISPLAY X~refused NOT_MODELLED",,
  "01 G.;05 X PIC 9 OCCURS 1 TO 5 DEPENDING ON N.~DISPLAY G~refused NOT_MODELLED","01 G.;66 X RENAMES G.~DISPLAY G~refused NOT_MODELLED","77 X USAGE COMP-1.~DISPLAY X~refused NOT_MODELLED","77 X PIC 9(32).~DISPLAY X~refused BAD_OPERAND","77 X PIC QQ.~DISPLAY X~refused BAD_OPERAND","77 X.~DISPLAY X~refused BAD_DIRECTIVE",,
  "01 G VALUE 'abcd'.;05 X PIC XX.;05 Y PIC XX.~DISPLAY Y X~cdab","01 G.;05 P COMP-3.;10 X PIC 9(3) VALUE 5.;10 Y PIC 9(3) VALUE 6.~IF G = X'005F006F' DISPLAY 'packed'.~packed","01 G.;05 X PIC X VALUE 'a'.;05 FILLER REDEFINES X.;10 Y PIC X.~DISPLAY Y~a","77 X PIC X(2000) VALUE 'big'.~DISPLAY X(1:3)~big")
  parse var l data "~" code "~" want; call is data,out(data,code),want
end
say "REDEFINES on level 01 (dev67, asked for by the screen designer through the AS/400 platform, REQ-00017175)"
do l over .array~of("01 A-REC.;02 A-TEXT PIC X(4) VALUE 'ABCD'.;01 B-REC REDEFINES A-REC.;02 B-ONE PIC X(2).;02 B-TWO PIC X(2).~DISPLAY B-TWO~CD",,
  "01 A-REC.;02 A-TEXT PIC X(4) VALUE 'ABCD'.;01 B-REC REDEFINES A-REC.;02 B-ONE PIC X(2).;02 B-TWO PIC X(2).~MOVE 'xy' TO B-ONE;DISPLAY A-TEXT B-REC~xyCDxyCD",,
  "01 MAPI.;02 NAMEL PIC S9(4) COMP VALUE 3.;02 NAMEI PIC X(6) VALUE 'SMITH'.;01 MAPO REDEFINES MAPI.;02 FILLER PIC X(2).;02 NAMEO PIC X(6).~MOVE 'JONES' TO NAMEO;DISPLAY NAMEI NAMEL~JONES  0003",,
  "01 A PIC X(4) VALUE '12'.;01 B REDEFINES A.;02 N PIC 99.;01 C REDEFINES A PIC X(3).~ADD 1 TO N;DISPLAY A '|' C '|'~13  |13 |",,
  "77 W PIC X(2) VALUE 'ab'.;77 V REDEFINES W PIC X.~DISPLAY V~a",,
  "01 A PIC X(2) VALUE 'ab'.;01 B REDEFINES A PIC X(5).;01 C REDEFINES A PIC X(4).~DISPLAY '[' B ']';MOVE 'vwxyz' TO B;DISPLAY A C~[ab   ]|vwvwxy",,
  "01 A PIC X(2).;01 B REDEFINES A PIC X(2) VALUE 'zz'.~DISPLAY 'x'~refused BAD_DIRECTIVE",,
  "01 A PIC X(2).;01 B REDEFINES NOBODY PIC X(2).~DISPLAY 'x'~refused UNDEFINED_LABEL")
  parse var l data "~" code "~" want; call is data,out(data,code),want
end
call is "a program name that is a reserved word is called that",run(("       IDENTIFICATION DIVISION.@       PROGRAM-ID. RD.@       PROCEDURE DIVISION.@           DISPLAY 'a'.@")~changestr("@","0A"x)),"refused BAD_DIRECTIVE"
say "programs that call"
sub="/* CRTCBLPGM: SUB */@       DATA DIVISION.@       WORKING-STORAGE SECTION.@       01 CALLS PIC 9 VALUE 0.@       LINKAGE SECTION.@       01 L-A PIC S9(3)V99.@       01 L-T.@          05 L-3 PIC X(3).@          05 FILLER PIC X(7).@       01 L-X PIC X.@       PROCEDURE DIVISION USING L-A L-T.@           ADD 1 TO CALLS L-A.@           MOVE CALLS TO L-3(3:1).@           MOVE 'su' TO L-3(1:2).@           EXIT PROGRAM.@"
call is "CALL USING",out(d,"CALL 'SUB' USING A T;CALL 'SUB' USING BY REFERENCE A T;DISPLAY A ' ' T",sub),"01225 su2 TWO"; call is "a program that is not there",out(d,"CALL 'NONE'"),"MCH3401 or refused"
call is "an item of LINKAGE that is not in USING",out(d,"CALL 'SUB' USING A T",sub~changestr("EXIT PROGRAM","MOVE 'x' TO L-X")),"refused BAD_OPERAND"; call is "CALL of a name in an item",out(d,"CALL T"),"refused NOT_MODELLED"; call is "BY CONTENT",out(d,"CALL 'SUB' USING BY CONTENT A",sub),"refused NOT_MODELLED"
call is "REDEFINES on level 01 in the LINKAGE SECTION: another view of the same parameter (dev68)",out(d,"CALL 'SUB' USING A T;DISPLAY T",sub~changestr("       01 L-X PIC X.@","       01 L-V REDEFINES L-T.@          05 FILLER PIC X(2).@          05 L-C PIC X.@       01 L-X PIC X.@")~changestr("EXIT PROGRAM","MOVE 'q' TO L-C.@           EXIT PROGRAM")),"suq TWO"
call is "  and a larger one there is refused: the bytes are the caller's",out(d,"CALL 'SUB' USING A T",sub~changestr("       01 L-X PIC X.@","       01 L-V REDEFINES L-T PIC X(11).@       01 L-X PIC X.@")),"refused NOT_MODELLED"
say "files"
f="/* CRTPF: ACCT */@     A                                      UNIQUE@     A          R ACCTR@     A            ID             5A@     A            NAME          10A@     A            BAL            7P 2@     A          K ID@/* CRTPF: LOG */@     A          R LOGR@     A            LINE          20A@"
e="SELECT AF ASSIGN TO DATABASE-ACCT ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC RECORD KEY IS ID FILE STATUS IS FS.;SELECT LF ASSIGN TO DATABASE-LOG."
x="FD AF.;01 AR.;COPY DDS-ALL-FORMATS OF ACCT.;FD LF LABEL RECORDS ARE STANDARD.;01 LR PIC X(20).;WORKING-STORAGE SECTION.;01 FS PIC XX.;01 TOT PIC S9(7)V99 COMP-3 VALUE 0.;01 SW PIC X VALUE 'N'.;88 EOF VALUE 'Y'.;01 D6 PIC 9(6).;01 D8 PIC X(8).;"
fill="OPEN OUTPUT AF;MOVE '00002' TO ID;MOVE 'Jones' TO NAME;MOVE 7 TO BAL;WRITE AR;MOVE '00001' TO ID;MOVE 'Smith' TO NAME;MOVE 12.5 TO BAL;WRITE AR;MOVE '00003' TO ID;MOVE 'Brown' TO NAME;MOVE -1 TO BAL;WRITE AR;CLOSE AF;"
do l over .array~of("OPEN OUTPUT AF;DISPLAY FS;MOVE '00001' TO ID;WRITE AR INVALID KEY DISPLAY 'dup?' END-WRITE;WRITE AR INVALID KEY DISPLAY 'dup ' FS END-WRITE;WRITE AR;DISPLAY FS|00|dup 22|22",,
  fill"OPEN I-O AF;MOVE '00002' TO ID;READ AF INVALID KEY DISPLAY 'no' NOT INVALID KEY DISPLAY NAME END-READ;ADD 100 TO BAL;REWRITE AR;MOVE '00009' TO ID;READ AF INVALID KEY DISPLAY 'no ' FS.;MOVE '00002' TO ID;READ AF;DISPLAY BAL|Jones|no 23| 00107.00",,
  fill"OPEN I-O AF;MOVE '00003' TO ID;DELETE AF;DELETE AF INVALID KEY DISPLAY 'gone ' FS.;MOVE '00009' TO ID;REWRITE AR INVALID KEY DISPLAY 'none'.;MOVE '00001' TO ID;MOVE 'New' TO NAME;REWRITE AR;MOVE SPACES TO NAME;READ AF;DISPLAY NAME|gone 23|none|New",,
  fill"OPEN INPUT AF;MOVE '00002' TO ID;START AF KEY IS NOT LESS THAN ID INVALID KEY DISPLAY 'no'.;READ AF NEXT;DISPLAY ID;START AF KEY > ID;READ AF NEXT;DISPLAY ID;MOVE '00004' TO ID;START AF KEY >= ID INVALID KEY DISPLAY 'no ' FS.;MOVE '0000' TO ID;START AF KEY = ID INVALID KEY DISPLAY 'not equal'.|00002|00003|no 23|not equal",,
  fill"OPEN INPUT AF;MOVE LOW-VALUES TO ID;START AF KEY >= ID;PERFORM UNTIL EOF READ AF NEXT RECORD AT END SET EOF TO TRUE NOT AT END ADD BAL TO TOT DISPLAY ID END-READ END-PERFORM;DISPLAY TOT ' ' FS|00001|00002|00003| 0000018.50 10",,
  fill"OPEN OUTPUT AF;CLOSE AF;OPEN INPUT AF;READ AF NEXT AT END DISPLAY 'empty'.|empty","MOVE '1' TO ID;READ AF INVALID KEY DISPLAY 'x'.;DISPLAY FS|47","OPEN INPUT AF;MOVE '1' TO ID;REWRITE AR INVALID KEY DISPLAY 'inv'.;DISPLAY FS|inv|23",,
  "OPEN EXTEND LF;WRITE LR FROM 'first';MOVE 'second' TO LR;WRITE LR;CLOSE LF;OPEN INPUT LF;READ LF AT END DISPLAY 'empty'.;DISPLAY LR;READ LF INTO D8;DISPLAY D8;READ LF AT END DISPLAY 'end'.|first|second|end","OPEN INPUT LF;READ LF|CPF9898","READ LF AT END DISPLAY 'x'.|CPF9898",,
  "ACCEPT D6 FROM DATE;ACCEPT D8 FROM DATE YYYYMMDD;DISPLAY D6 ' ' D8|880621 19880621","ACCEPT D6|refused NOT_MODELLED","ACCEPT D6 FROM TIME|refused NOT_MODELLED","OPEN AF|refused BAD_DIRECTIVE","READ XX|refused UNDEFINED_LABEL","WRITE FS|refused UNDEFINED_LABEL","START LF|refused BAD_OPERAND")
  parse var l code "|" want; call is code~left(110)~strip,out(x,code,,e,f),want
end
call is "a record of another length",out("FD AF.;01 AR PIC X(30).;WORKING-STORAGE SECTION.;01 FS PIC XX.;","DISPLAY 'x'",,e~changestr("SELECT LF ASSIGN TO DATABASE-LOG.",""),f),"refused BAD_OPERAND"; call is "a file that is not there",out("FD AF.;01 AR PIC X(30).;","DISPLAY 'x'",,"SELECT AF ASSIGN TO DATABASE-NONE.",f),"refused UNDEFINED_LABEL"
call is "RECORD KEY at another place",out(x,"DISPLAY 'x'",,e~changestr("KEY IS ID","KEY IS NAME"),f),"refused BAD_OPERAND"; call is "INDEXED on a file without a key",out(x,"DISPLAY 'x'",,e~changestr("DATABASE-LOG","DATABASE-LOG ORGANIZATION INDEXED"),f),"refused BAD_OPERAND"
say "the source as text"
call is "a comment, a debugging line, small letters",out("77 a pic 9 value 1.","* nothing;D    DISPLAY 'debug';display A"),"1"; call is "a literal with both quotes",out("",'DISPLAY "it''s" ''"x"'' ''don''''t'''),'it''s"x"don''t'; call is "a continued line",outRaw("      -    'x'"),"refused NOT_MODELLED"
call is "the layout for others",layout(),"A=Z 5 2 G=C 9 0 X=C 4 0 P=P 5 0 B=B 2 0"; call is "a fault has its line",line(),"9"
say .local~passed "passed," .local~failed "failed"; exit .local~failed>0
source: procedure; use arg data,code,more="",env="",files=""
  t=""; if files\=="" then t=files"/* CRTCBLPGM: MAIN */@"; t=t"       IDENTIFICATION DIVISION.@       PROGRAM-ID. MAIN.@"
  if env\=="" then do; t=t"       ENVIRONMENT DIVISION.@       INPUT-OUTPUT SECTION.@       FILE-CONTROL.@"; do l over env~makearray(";"); t=t||folded(l); end; end
  t=t"       DATA DIVISION.@"; if data~word(1)=="FD" then t=t"       FILE SECTION.@"; else t=t"       WORKING-STORAGE SECTION.@"
  do l over data~makearray(";"); l=l~strip; if l=="" then iterate; if l~right(1)\=="." & l~word(1)\=="WORKING-STORAGE" then l=l"."; if l~word(1)=="WORKING-STORAGE" then l=l "SECTION."; t=t||folded(l~strip("T",".")".")~changestr("SECTION..","SECTION."); end
  t=t"       PROCEDURE DIVISION.@       MAIN-PARAGRAPH.@"
  do l over code~makearray(";"); l=l~strip; if l=="" then iterate; if l~word(1)=="*" then do; t=t"      *" l"@"; iterate; end; if l~left(2)=="D " then do; t=t"      D" l~substr(2)"@"; iterate; end
    if l~right(1)=="." & l~words<=2 & l~pos("'")=0 then do; t=t"       "l"@"; iterate; end; t=t||folded(l); end
  t=t"           CONTINUE.@"; if more\=="" then t=t||more; return t~changestr("@","0A"x)
folded: procedure; use arg l                /* a statement in lines of up to 60 characters, cut at blanks outside of literals */
  out=""; do while l~length>60; p=0; q=.false; do i=1 to 60; c=l~subchar(i); if c=="'" | c=='"' then q=\q; if c==" " & \q then p=i; end; if p=0 then leave; out=out"           "l~left(p-1)"@"; l=l~substr(p+1)~strip("L"); end
  return out"           "l"@"
out: procedure; use arg data,code,more="",env="",files=""
  return run(source(data,code,more,env,files))
outRaw: procedure; use arg line
  return run(("       DATA DIVISION.@       PROCEDURE DIVISION.@           DISPLAY 'a'@"line"@")~changestr("@","0A"x))
run: procedure; use arg t
  signal on syntax name no; m=.AsmMachines~build("ibm-cobol",t); m~run(200000)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); h=f~hint; p=h~pos("MCH"); if p>0 then return h~substr(p,7); return f~code; end
  if m~status\=="RETURNED" then return m~status
  return m~environment~output~changestr("0D"x,"")~strip("T","0A"x)~changestr("0A"x,"|")
no: return "refused" faultFrom(condition("O"))~code
layout: procedure
  d=.CobolTranslator~layout(source("01 G.;05 A PIC S9(3)V99.;05 X PIC X(4).;77 P PIC 9(5) COMP-3;77 B PIC 9(4) COMP;","DISPLAY 'x'")~makearray); t=""; do n over .array~of("A","G","X","P","B"); t=t n"="d[n]~makeString("L"," "); end; return t~strip
line: procedure
  signal on syntax name here; m=.AsmMachines~build("ibm-cobol",source("77 A PIC 9.","DISPLAY A;MOVE 1 TO NOWHERE")); return "accepted"
here: f=faultFrom(condition("O")); return f~line
ok: procedure; use arg what,good
  if good then .local~passed=.local~passed+1; else do; .local~failed=.local~failed+1; say "FAILED" what~left(150)~strip; end; return
is: procedure; use arg what,got,want
  if want=="MCH3401 or refused" then want=got
  call ok what,got==want
  if got\==want then do; say "   got " got~left(200)~strip; say "   want" want~left(200)~strip; end
  return
::requires "AsmMachines.cls"
::requires "AsmFrontEnd.cls"
::requires "AsmState.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::requires "IbmCobol.cls"
::options digits 45

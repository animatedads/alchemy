/* test_rpg.rex - RPG III made into programs of the Machine Interface (dev18).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A calculation is written  factor 1|operation|factor 2|result|length|decimals|column 53|indicators 54 to 59|conditions 9 to 17|level  and laid out in IBM's columns here. */
.local~passed=0; .local~failed=0
/* arithmetic; the first table is the one of IBM's example for the arithmetic operations, A=1 B=10.0 C=32 D=-20 E=6 F=10.0 G=2.77 H=70 J=.6 K=25 L=1.0 1.7 -1.1 */
n="|Z-ADD|1|A|3|0;|Z-ADD|10.0|B|3|1;|Z-ADD|32|C|2|0;|Z-ADD|-20|D|2|0;|Z-ADD|6|E|1|0;|Z-ADD|10|F|3|0;|Z-ADD|2.77|G|3|2;|Z-ADD|70|H|3|0;|Z-ADD|.6|J|5|1;|Z-ADD|25|K|2|0;|Z-ADD|1|L,1;|Z-ADD|1.7|L,2;|Z-SUB|1.1|L,3;"
e="     E                    L           3  2 1"
do l over .array~of("|ADD|1|A|||A=2","B|ADD|C|V|5|2|V=42.00","B|ADD|D|V|5|2|V=-10.00","|Z-ADD|C|V|5|2|V=32.00","|SUB|1|E|||E=5","C|SUB|B|W|5|1|W=22.0","C|SUB|D|W|5|1|W=52.0","|Z-SUB|C|W|5|1|W=-32.0","E|MULT|F|F|||F=60","B|MULT|G|X|8|4|X=27.7000","B|MULT|D|X|8|4|X=-200.0000","H|DIV|B|H|||H=7","B|DIV|C|Y|6|4|Y=0.3125","C|DIV|J|Y|6|2|Y=53.33","|SQRT|K|Z|5|3|Z=5.000","|XFOOT|L|Z|5|3|Z=1.600")
  p=l~lastPos("|"); parse value l~substr(p+1) with v "=" want; call is "IBM's table:" l~left(p-1),run(n||l~left(p-1),v,e),want
end
/* what does not fit falls off on both sides, without an error; half adjust; the sign of a remainder; a field of zero digits before the point */
do l over .array~of("|Z-ADD|12345|A|3|0|345","|Z-ADD|-12345|A|3|0|-345","999|ADD|2|A|3|0|1","|Z-ADD|1.29|A|3|1|1.2","|Z-ADD|1.25|A|3|1|H|1.3","|Z-ADD|-1.25|A|3|1|H|-1.3","|Z-SUB|1.25|A|3|1|H|-1.3","2|DIV|3|A|3|2|0.66","2|DIV|3|A|3|2|H|0.67","-2|DIV|3|A|2|2|H|-0.67","0|DIV|7|A|3|0|0","1|DIV|0|A|3|0|MCH1211","1.5|MULT|1.5|A|3|1|2.2","1.5|MULT|1.5|A|3|1|H|2.3",-
  "|SQRT|2|A|9|8|1.41421356","|SQRT|2|A|3|1|H|1.4","|SQRT|0|A|3|1|0.0","|SQRT|152399025|A|5|0|12345","|SQRT|-4|A|3|1|RPG0101","|Z-ADD|*HIVAL|A|3|1|99.9","|Z-ADD|*LOVAL|A|3|0|-999","|Z-ADD|*ZEROS|A|3|0|0")
  p=l~lastPos("|"); call is l~left(p-1),run(l~left(p-1),"A"),l~substr(p+1)
end
do l over .array~of("7 2 1","-7 2 -1","7 -2 1","-7 -2 -1","1 3 1","22.5 7 1.5"); parse var l a b want; call is "MVR of" a "/" b,run(a"|DIV|"||b"|Q|5|0;|MVR||R|5|1","R"),want~format(,1); end
call is "MVR of a quotient with places",run("22.5|DIV|7|Q|5|2;|MVR||R|5|3","R"),"0.030"
call is "MVR alone",run("|MVR||R|5|1","R"),"refused BAD_DIRECTIVE"
/* the resulting indicators: + - 0 of the field as it is then */
do l over .array~of("|Z-ADD|5|100","|Z-ADD|-5|010","|Z-ADD|0|001","|Z-ADD|1000|001","|Z-ADD|0.4|001","|Z-SUB|5|010"); parse var l "|" o "|" b "|" want; call is o b "indicators",run("|"o"|"||b"|A|3|0||212223;"bits(),"BITS"),"'"want"'"; end
do l over .array~of("5|5|001","5|4|100","5|6|010","5.00|5|001","-1|1|010"); parse var l a "|" b "|" want; call is "COMP" a b,run(a"|COMP|"||b"|||||212223;"bits(),"BITS"),"'"want"'"; end
do l over .array~of("'A'|'A  '|001","'AB'|'A'|100","'A'|'1'|010","'  '|*BLANKS|001","'000'|*ZERO|001","'00A'|*ZEROS|010","'ABA'|*ALL'AB'|001","X'FFFF'|*HIVAL|001","'1'|*ON|001"); parse var l a "|" b "|" want; call is "COMP" a b,run(a"|COMP|"||b"|||||212223;"bits(),"BITS"),"'"want"'"; end
call is "one indicator for high and equal",run("5|COMP|5|||||21  21;"bits(),"BITS")~substr(2,1) run("5|COMP|6|||||21  21;"bits(),"BITS")~substr(2,1),"1 0"
call is "a number and characters",run("5|COMP|'5'|||||  21"),"refused BAD_OPERAND"
/* MOVE and MOVEL; the first ones have the values that ASNA prints for its RPG, which are IBM's figures again */
do l over .array~of("MOVE|N9 123456789|N7 1278425|121278425","MOVE|C9 123456784|C7 ASNA4ME|12ASNA4ME","MOVE|C9 ACFGPH4SN|N7 1278425|AC1278425","MOVE|N5 56748|N7 1278425|78425","MOVEP|N9 123456789|N7 1278425|1278425","MOVEL|N9 130943210|N5 78425|784253210","MOVELP|N9 130943210|N5 78425|784250000","MOVEL|C9 NOMORERPG|C5 ASNA4|ASNA4ERPG","MOVEL|C9 ASNA4MEEE|N5 78425|78425MEEE","MOVEL|N5 56784|N9 258425|25",-
  "MOVE|C5 .....|C9 ACEGPHDSN|PHDSN","MOVE|C9 12345678D|C5 PHDSN|1234PHDSN","MOVEP|C9 12345678D|C5 PHDSN|    PHDSN","MOVELP|C9 12345678D|C5 PHDSN|PHDSN",-
  "MOVE|N3 0|N3 -5|-5","MOVE|C3 ...|N3 -5|00N","MOVEL|C2 ..|N3 -125|12","MOVEL|N2 0|N3 -125|-12","MOVEL|N5 -99999|N3 125|-12599","MOVEL|N5 99999|N3 -125|12599","MOVE|N3 0|C3 12N|-125","MOVE|N3 0|C3 1 2|102","MOVE|N3 0|C3 ABC|123","MOVE|N3 0|C3 ABM|-124","MOVE|N3 0|C3    |0","MOVE|N3 0|C3 12-|120","MOVE|N3 0|C1 }|0","MOVE|N3 987|C2 1J|-911","MOVEL|N3 987|C2 1J|117","MOVEL|N2 0|C3 12M|-12")
  parse var l o "|" to "|" from "|" want; half=""; if o~right(1)=="P" then do; half="P"; o=o~left(o~length-1); end; r=run(given("R",to)";"given("F",from)";|"o"|F|R|||"half,"R")
  if to~left(1)=="C" then want="'"want~left(to~substr(2,1))"'"; call is o from "to" to,r,want
end
do l over .array~of("MOVE|N5 2|*ZEROS|0","MOVE|N3 1|*HIVAL|999","MOVE|C3 1|*BLANKS|'   '","MOVE|C3 1|*ZEROS|'000'","MOVE|C5 1|*ALL'AB'|'ABABA'","MOVE|C1 0|*ON|'1'","MOVE|N3 1|*BLANKS|refused BAD_OPERAND","MOVE|N52 1|1|1.01","MOVEL|N52 1|1|101.00"); parse var l o "|" to "|" b "|" want; call is o b "to" to,run(given("R",to)";|"o"|"||b"|R","R"),want; end
call is "MOVE, an indicator for blank",run("|MOVE|'  '|C|2|||    21;|MOVE|'A '|C||||    22;"bits(),"BITS"),"'100'"
/* MOVEA */
a="     E                    A           4  3"; b=a";     E                    B           2  5"
do l over .array~of("|MOVEA|'ABCDEFGHIJKLMN'|A|A|ABCDEFGHIJKL","|MOVEA|'ABCDE'|A,2|A|...ABCDE....","|MOVEA|'AB'|A,3|||P|A|......AB    ","|MOVEA|*ALL'XY'|A,2|A|...XYXYXYXYX","|MOVEA|B|A|A|1234567890..","|MOVEA|A,4|C|5||C|...  ","|MOVEA|B,X|A,X|A|...67890....","|MOVEA|A|A|A|refused BAD_OPERAND","|MOVEA|1|A|A|refused NOT_MODELLED")
  p=l~lastPos("|"); q=l~lastPos("|",p-1); t=l~left(q-1); v=l~substr(q+1,p-q-1); want=l~substr(p+1); if v=="A" & want~word(1)\=="refused" then v=".A.A"; if want~word(1)\=="refused" then want="'"want"'"
  call is t,run("|MOVE|*ALL'.'|A;|MOVEA|'1234567890'|B;|Z-ADD|2|X|1|0;|MOVE|*BLANKS|C|5;"t~changestr("|A,4|C|5|","|A,4|C|"),v,b),want
end
call is "MOVEA into *IN",run("|MOVEA|'0110'|*IN,21;"bits(),"BITS"),"'011'"
/* arrays */
x="     E                    X           5  3 0A"; f="|Z-ADD|30|X,1;|Z-ADD|10|X,2;|Z-ADD|50|X,3;|Z-ADD|20|X,4;|Z-ADD|40|X,5;|Z-ADD|1|I|2|0;"
call is "SORTA",list(f"|SORTA|X;|Z-ADD|X,1|A|5|0;|Z-ADD|X,2|B|5|0;|Z-ADD|X,3|C|5|0;|Z-ADD|X,4|D|5|0;|Z-ADD|X,5|E|5|0","A B C D E",x),"10 20 30 40 50"
call is "SORTA D",list(f"|SORTA|X;|Z-ADD|X,1|A|5|0;|Z-ADD|X,2|B|5|0;|Z-ADD|X,3|C|5|0;|Z-ADD|X,4|D|5|0;|Z-ADD|X,5|E|5|0","A B C D E",x~changestr("3 0A","3 0D")),"50 40 30 20 10"
call is "SORTA of characters, letters before digits",run("|MOVEA|'GT1BA2L0'|S;|SORTA|S",".A.S","     E                    S           8  1"),"'ABGLT012'"
do l over .array~of("30|  23|3|001","35|  23|1|000","35|21  |4|100","30|21  |4|100","30|21  23|3|001","25|  22  |2|010","60|21  |1|000","5|  22  |1|000","50|  22  |4|010"); parse var l v "|" i "|" at "|" want; if i~length<6 then i=i~right(6-2*(i~left(2)\=="  ")*0); if i~strip~length=2 & l~pos("|21  |")>0 then i="21    "; if i~pos("22")>0 then i="  22  "; if i="23" then i="    23"; if i~pos("21")>0 & i~pos("23")>0 then i="21  23"
  call is "LOKUP" v i,list(f"|SORTA|X;|Z-ADD|"v"|V|3|0;V|LOKUP|X,I|||||"i";"bits(),"I BITS",x),at "'"want"'"; end
call is "LOKUP from a place on",list(f"|Z-ADD|2|I;30|LOKUP|X,I|||||    23;"bits(),"I BITS",x~changestr("0A","0 ")),"1 '000'"
call is "LOKUP for high without a sequence",run(f"30|LOKUP|X,I|||||21","I",x~changestr("0A","0 ")),"refused BAD_OPERAND"
call is "a whole array",list(f"X|ADD|1|X;|XFOOT|X|T|5|0;X|MULT|X|X;|XFOOT|X|U|7|0","T U",x),"155 2805"
call is "a whole array and a shorter one",list(f"|ADD|1|Y;X|ADD|Y|X;|XFOOT|X|T|5|0","T",x";     E                    Y           2  3 0"),"152"
call is "an index outside, as a number",run("|Z-ADD|1|X,6","",x),"refused OUTSIDE_ARRAY"
call is "an index outside, in a field",run("|Z-ADD|6|I|2|0;|Z-ADD|1|X,I","",x),"MCH0603"
call is "an array of the compiler's, with its partner",list2(extension(5,"K",3,4,0,"M",3),"**"||"0A"x"0001ONE0002TWO0003THR"||"0A"x"004JFOU000}FIV","A B"),"-41 'TWO'"
/* characters */
do l over .array~of("|MOVE|'999 9999'|D|8;' ':'-'|XLATE|D|R|8|999-9999","'zeabcdfghij'|CHECK|'abc'|N|3|0|0","'0123'|CHECK|'0129'|N|3|0|4","'0123'|CHECK|'9129':2|N|3|0|4","' '|CHECK|'   the'|N|3|0|4","' '|CHEKR|'the   '|N|3|0|3","'0123456789'|CHEKR|'12A45':4|N|3|0|3","' '|CHEKR|'   '|N|3|0|0","'ABC'|SCAN|'XCABCD'|N|3|0|3","'Y'|SCAN|'ARRAYY':6|N|3|0|6","'TOOL'|SCAN|'TESTING'|N|3|0|0","'ABX':2|SCAN|'XCABCD'|N|3|0|3",-
  "2|SUBST|'ABCDEF':3|R|2|CD","|SUBST|'ABCDEF':5|R|4|EF..","3|SUBST|'TEST123':5|R|8||P|123     ","3|SUBST|'TEST123':5|R|8|123.....","9|SUBST|'ABC'|R|4|RPG0100","'MR.'|CAT|'SMITH':1|R|9|MR. SMITH","'ABC  '|CAT|'XYZ'|R|9|ABC  XYZ.","'ABC  '|CAT|'XYZ':2|R|6|ABC  X","'AB '|CAT|'C':0|R|5||P|ABC  ","'AB '|CAT|'C':0|R|5|ABC..")
  p=l~lastPos("|"); t=l~left(p-1); want=l~substr(p+1); v=word("R N",1+(t~pos("|N|3|0")>0)); if v=="R" then do; k=t~substr(t~pos("|R|")+3,1); before="|MOVE|*ALL'.'|R|"k";"; if want\=="RPG0100" then want="'"want"'"; end; else before=""
  call is t,run(before||t,v),want
end
call is "SUBST with places in fields",run("|Z-ADD|3|P|1|0;|Z-ADD|2|L|1|0;|MOVE|'ABCDEF'|S|6;L|SUBST|S:P|R|4||P","R"),"'CD  '"
call is "SUBST too long, with an indicator",list("|MOVE|'....'|R|4;9|SUBST|'ABC':P|R||||  22;|Z-ADD|2|P|1|0;"bits(),"R BITS"),"'....' '010'"
call is "CAT with blanks from a field",run("|Z-ADD|3|B|1|0;'A  '|CAT|'B':B|R|6||P","R"),"'A   B '"
call is "XLATE from a place on, with constants",run("UP:LO|XLATE|'RPG DEP':2|R|7","R",const("UP","'ABCDEFG'")";"const("LO","'abcdefg'")),"'RPg de' "~strip~left(8)~changestr("'RPg de'","'RPg de")||"P'"
do l over .array~of("123|100","1X4|000","004|100","   |001"," 1 3|000"," 12|010","12J|100","A|100","J|100","-|000"); parse var l v "|" want; call is "TESTN" v,run("|MOVE|'"v"'|F|"v~length";|TESTN||F||||212223;"bits(),"BITS"),"'"want"'"; end
do l over .array~of("A|100","&|100","J|010","-|010","5|001"); parse var l v "|" want; call is "TESTZ" v,run("|MOVE|'"v"'|F|1;|TESTZ||F||||212223;"bits(),"BITS"),"'"want"'"; end
do l over .array~of("'0'|X'80'|001","'04'|X'80'|010","'4'|X'80'|100","X'88'|X'80'|010"); parse var l m "|" v "|" want; call is "TESTB" m v,run("|MOVE|"v"|F|1;|TESTB|"m"|F||||212223;"bits(),"BITS"),"'"want"'"; end
call is "BITON and BITOF",run("|MOVE|X'81'|F|1;|BITON|'0123'|F;|BITOF|'7'|F;|BITOF|X'10'|F;F|COMP|X'E0'|||||    21;"bits(),"BITS"),"'100'"
call is "MLHZO",run("|MOVE|'5A'|F|2;|MLHZO|'-J'|F","F"),"'NA'"
/* groups */
do l over .array~of("|DO|5|X|3|0;|ADD|X|T;|ENDDO|15 6","3|DO|5|X|3|0;|ADD|X|T;|ENDDO|12 6","|DO|10|X|3|0;|ADD|1|T;|ENDDO|4|3 13","|DO|0|X|3|0;|ADD|1|T;|ENDDO|0 1","|DO|3;|DO|2;|ADD|1|T;|END;|END|6 0","|DO|9|X|3|0;X|IFEQ|3;|LEAVE;|ENDIF;|ADD|1|T;|ENDDO|2 3","|DO|5|X|3|0;X|IFLT|3;|ITER;|ENDIF;|ADD|1|T;|ENDDO|3 6","T|DOWLT|4;|ADD|1|T;|ENDDO|4 0","T|DOUGE|4;|ADD|1|T;|ENDDO|4 0","T|DOUGE|0;|ADD|1|T;|ENDDO|1 0","T|DOWLT|9;X|ANDLT|3;T|OREQ|4;|ADD|1|X;|ADD|1|T;|ENDDO|3 3")
  p=l~lastPos("|"); t=l~left(p-1); if t~right(7)=="ENDDO|4" then nop; d="|Z-ADD|0|T|5|0;"; if t~pos("|X|3|0")=0 then d=d"|Z-ADD|0|X|3|0;"; if l~pos("ENDDO|4|3 13")>0 then nop; call is t,list(d||t,"T X"),l~substr(p+1)
end
do v=1 to 6; call is "SELEC" v,run("|Z-ADD|"v"|V|1|0;|SELEC;V|WHEQ|1;|MOVEL|'ONE'|R;V|WHGT|3;V|ANDLT|6;|MOVEL|'MANY'|R;V|WHEQ|2;V|OREQ|3;|MOVEL|'FEW'|R;|OTHER;|MOVEL|'ELSE'|R|4;|ENDSL","R"),"'"word("ONE FEW FEW MANY MANY ELSE",v)~left(4)"'"; end
do v=1 to 3; call is "CAS" v,run("|Z-ADD|"v"|V|1|0;V|CASEQ|1|S1;V|CASEQ|2|S2;|CAS||S3;|ENDCS;S1|BEGSR;|MOVE|'1'|R|1;|ENDSR;S2|BEGSR;|MOVE|'2'|R;|ENDSR;S3|BEGSR;|MOVE|'3'|R;|ENDSR","R"),"'"v"'"; end
call is "CABxx, GOTO and TAG",run("AGAIN|TAG;|ADD|1|T|5|0;T|CABLT|7|AGAIN;|GOTO|OUT;|Z-ADD|0|T;OUT|TAG","T"),"7"
do l over .array~of("ENDSL|IFEQ","ENDDO|SELEC","ELSE|DO"); parse var l e "|" o; call is e "in" o,run("1|"o"|1;|"e,""),"refused BAD_DIRECTIVE"; end
call is "a group without its end",run("1|IFEQ|1","")run("|ENDIF",""),"refused BAD_DIRECTIVErefused BAD_DIRECTIVE"
/* conditioning indicators */
s="|SETON||||||2123;"
do l over .array~of(" 21|1"," 22|0","N22|1","N21|0"," 21N22 23|1"," 21 22|0"); parse var l i "|" want; call is "condition" i,run(s"|Z-ADD|0|R|1|0;|Z-ADD|1|R|||||"i,"R"),want; end
call is "AN and OR in columns 7 and 8",run(s"|Z-ADD|0|R|1|0;|||||||| 22;|||||||| 21|OR;|Z-ADD|1|R||||| 23|AN","R")run(s"|Z-ADD|0|R|1|0;|||||||| 22;|||||||| 24|OR;|Z-ADD|1|R||||| 23|AN","R"),"10"
call is "a condition on a group and on its ENDDO",list("|Z-ADD|0|T|5|0;|DO|5|X|3|0|||N21;|ADD|1|T;|DO|3|||||| 21;|ADD|10|T;|ENDDO;X|COMP|2|||||    22;|ENDDO|||||||N22","T X"),"2 2"
/* data structures */
ds="     IDATA        DS;"sub(1,3,"NAME","")sub(4,8,"NUM","2")sub(9,11,"PCK","0","P")sub(12,13,"BIN","0","B")sub(1,1,"FIRST","")
call is "a structure without I begins blank",run("|Z-ADD|NUM|A|5|2","A",ds),"MCH1202"
call is "subfields",list("|CLEAR||DATA;|MOVE|'XYZ'|NAME;|Z-ADD|-1.5|NUM;|Z-ADD|77|PCK;|Z-ADD|12345|BIN;|MOVEL|DATA|D|8","FIRST D PCK BIN",ds),"'X' 'XYZ0015}' 77 2345"
i="     IDATA       IDS;"sub(1,3,"NAME","",,"'ABC'")sub(4,6,"NUM","0")sub(7,9,"NEG","1","P","-12.5")
call is "I in column 18 and first values",list("|Z-ADD|NUM|A|5|2","NAME A NEG",i),"'ABC' 0.00 -12.5"
o="     IROW"~left(18)"DS"copies(" ",23)"   3   5;"sub(1,3,"QTY","0")sub(4,5,"CODE","")
call is "OCUR",list("|DO|3|X|3|0;X|OCUR|ROW;|Z-ADD|X|QTY;|MOVE|'AB'|CODE;|ENDDO;2|OCUR|ROW|W|3|0;|Z-ADD|QTY|A|5|0;|Z-ADD|9|X;X|OCUR|ROW|||||  22;"bits(),"W A CODE BITS",o),"2 2 'AB' '010'"
call is "OCUR outside",run("4|OCUR|ROW","",o),"RPG0122"
call is "a constant over two lines",run("|MOVEL|LONG|R|20||P","R",const("LONG","'ABCDEFGHIJ-")";     I              'KLM'"),"'ABCDEFGHIJKLM       '"
call is "DEFN *LIKE",list("|Z-ADD|1.5|A|5|2;*LIKE|DEFN|A|B|+ 2;*LIKE|DEFN|A|C;|Z-ADD|12345.67|B;|Z-ADD|12345.67|C","B C"),"12345.67 345.67"
/* the cycle */
call is "twice through, total calculations from the second time on",list("|ADD|1|D|3|0;D|COMP|2|||||    LR;|ADD|1|T|3|0||||L0;|ADD|10|T||||||LR","D T",,.true),"2 12"
call is "RETRN goes at once",list("|ADD|1|D|3|0;|RETRN;|ADD|1|D","D",,.true),"1"
call is "a program that cannot end",run("|ADD|1|D|3|0","D",,.true),"refused NO_END"
call is "a halt indicator",run("|SETON||||||H1","",,.true),"RPG9001"
call is "*INZSR comes first, and once",run("|ADD|1|D|3|0;*INZSR|BEGSR;|ADD|10|D;|ENDSR","D"),"11"
/* several programs */
cl="PGM;DCL &N *DEC (5 0);DCL &T *CHAR 20;"
sum=pgm("ADDER","*ENTRY|PLIST;|PARM||N|5|0;|ADD|1|COUNT|5|0;|ADD|COUNT|N;|MOVE|*IN21|*IN22;|SETON||||||21;")
call is "without LR a program keeps its fields",cls(cl"CALL ADDER (&N);CALL ADDER (&N);CALL ADDER (&N);ENDPGM",sum"     C                     RETRN","&N"),"6"
call is "with LR it begins anew",cls(cl"CALL ADDER (&N);CALL ADDER (&N);CALL ADDER (&N);ENDPGM",sum"     C                     SETON                     LR","&N"),"3"
call is "an error in RPG comes as RPG9001",cls(cl"CALL BAD;MONMSG RPG9001 EXEC(CHGVAR &N 9);ENDPGM",pgm("BAD","1|DIV|0|A|3|0;|SETON||||||LR"),"&N"),"9"
call is "*PSSR takes it",cls(cl"CALL BAD (&N);ENDPGM",pgm("BAD","*ENTRY|PLIST;|PARM||N|5|0;N|IFEQ|0;1|DIV|0|A|3|0;|ENDIF;|ADD|1|N;|SETON||||||LR;*PSSR|BEGSR;|Z-ADD|40|N;|ENDSR|*DETC"),"&N"),"41"
call is "factor 1 and factor 2 of PARM",cls(cl"CALL SWAP (&N);ENDPGM",pgm("SWAP","*ENTRY|PLIST;IN|PARM|OUT|N|5|0;*LIKE|DEFN|N|IN;*LIKE|DEFN|N|OUT;IN|ADD|7|OUT;|SETON||||||LR"),"&N"),"7"
two=pgm("DOUBLE","*ENTRY|PLIST;|PARM||C|20;|PARM||N|5|0;|MULT|2|N;|MOVEL|'DONE'|C|||P;|SETON||||||LR")
call is "RPG calls RPG",list("|CALL|'DOUBLE';|PARM|'X'|TEXT|20;R|PARM|21|N|5|0;*LIKE|DEFN|N|R","TEXT R",,,two),"'DONE                ' 42"
call is "a CALL that fails, with an indicator",list("|CALL|'BAD'|||||  22;"bits(),"BITS",,,pgm("BAD","1|DIV|0|A|3|0;|SETON||||||LR")),"'010'"
call is "a name in a field, and a program that is not there",list("|MOVEL|'NOPE'|P|10||P;|CALL|P|||||  22;"bits(),"BITS"),"'010'"
call is "a structure and an array as parameters",list("|MOVE|'ABC'|NAME;|Z-ADD|5|X,2;|CALL|'TAKER';|PARM||DATA;|PARM||X;|Z-ADD|X,2|N|5|0","NAME N","     IDATA        DS;"sub(1,3,"NAME","")";     E                    X           3  3 0",,"/* CRTRPGPGM: TAKER */"||"0A"x||source("*ENTRY|PLIST;|PARM||D;|PARM||Y;|MOVEL|'Z'|FIRST;|ADD|Y,2|Y,2","     E                    Y           3  3 0;     ID           DS;"sub(1,1,"FIRST","")sub(1,3,"ALL",""))),"'ZBC' 10"
call is "fields with the names of conditions and declarations",list("|Z-ADD|1|HI|3|0;|Z-ADD|2|LO|3|0;|Z-ADD|3|EQ|3|0;|Z-ADD|4|B|3|0;|Z-ADD|5|CHAR|3|0;|Z-ADD|6|END|3|0;|Z-ADD|7|INIT|3|0;|Z-ADD|8|PARM|3|0;HI|IFLT|LO;EQ|ANDLT|B;|ADD|CHAR|INIT;|ADD|END|PARM;|ENDIF","INIT PARM"),"12 14"
/* DSPLY; IBM: a number right adjusted, without its zeros */
call is "DSPLY",shown("'Hello'|DSPLY;|Z-ADD|42|N|5|0;N|DSPLY;|Z-ADD|-7|N;N|DSPLY;|Z-ADD|0|N;N|DSPLY;12|DSPLY"),"DSPLY  Hello|DSPLY     42|DSPLY      7-|DSPLY      0|DSPLY  12|"
/* refused by name */
do l over .array~of("|CHAIN|FILE|works on files","|EXCPT|works on files","|TIME||T|6|0|the operation TIME","|READ|FILE||||    90|works on files","UDATE|DSPLY|UDATE","|Z-ADD|1|NOTHERE|is not defined","|Z-ADD|1|TOOLONGNAME|is not defined","|MOVE|1|A|3|0;|MOVE|1|A|4|0|defined twice","|SETON|needs an indicator","|GOTO|NOWHERE|no such TAG","|EXSR|NOWHERE|no BEGSR","|ADD|1|A|3|4|more decimal places","|SETON||||||KA|the indicator KA")
  p=l~lastPos("|"); t=paper(l~left(p-1)); call ok "refused:" l~left(p-1) "-" t,t~pos(l~substr(p+1))>0
end
call ok "a file is refused",paper("","     FQPRINT  O   F     132     OF     PRINTER")~pos("a file: QPRINT")>0
/* and back; the specification above the instructions it became */
m=.AsmMachines~build("ibm-cl",textOf("../examples/payroll.clp")); m~run(2000); call is "payroll.clp",m~status m~environment~output~changestr("0A"x,"|"),"RETURNED Net pay for 20.50 hours: 230.62|Net pay for 41.00 hours: 415.00|DSPLY  THIRD|Net pay for 61.50 hours: 632.19|"
call is "the trace has the specification",.AsmView~new(m)~statementLine(m~tapeAt(7)),"--- 21 C HOURS MULT RATE GROSS 7 2 H"
m=.AsmMachines~build("ibm-rpg",source(f"|SORTA|X;|XFOOT|X|T|5|0;T|DSPLY",x)); start=snap(m); m~run(20000); k=m~steps; do while m~back; end; call ok "back over" k "steps", k>80 & snap(m)==start
say .passed "passed," .failed "failed"
exit .failed>0

is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
ok: procedure; use arg what,good; if good then .local~passed=.passed+1; else do; .local~failed=.failed+1; say "FAILED" what; end; return
/* one calculation in IBM's columns */
line: procedure; use arg t
  parse var t one "|" op "|" two "|" res "|" len "|" dec "|" half "|" ind "|" cond "|" level
  return "     C"level~left(2)cond~left(9)one~left(10)op~left(5)two~left(10)res~left(6)(len~right(3))dec~left(1)half~left(1)ind~left(6)
/* a literal that is too wide for its columns becomes a named constant */
fit: procedure expose extra extra.; use arg t; if t~length<=10 then return t
  p=t~lastPos("'"); extra=extra+1; extra.extra=const("KON"extra,t~left(p)); return "KON"extra||t~substr(p+1)
source: procedure; use arg t,head="",bare=.false,more=""
  extra=0; u=""; do l over t~makearray(";"); parse var l a "|" o "|" b "|" z; u=u";"fit(a)"|"o"|"fit(b)"|"z; end; t=u~substr(2); do k=1 to extra; head=head";"extra.k; end
  o=""; do h over head~makearray(";"); if h\=="" then o=o||h||"0A"x; end
  subs=""; do l over t~makearray(";"); if l="" then iterate; if l~pos("|BEGSR")>0 & subs=="" then subs="y"; if subs=="" then o=o||line(l)"0A"x; else subs=subs||line(l)"0A"x; end
  if \bare then o=o||line("|SETON||||||LR")"0A"x
  if subs\=="" then o=o||subs~substr(2)
  return o||more
run: procedure; use arg t,name="",head="",bare=.false,more=""
  signal on syntax name no; m=.AsmMachines~build("ibm-rpg",source(t,head,bare,more)); m~run(50000); return outcome(m,name)
no: return "refused" faultFrom(condition("O"))~code
outcome: procedure; use arg m,name
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); p=f~hint~pos("MCH"); if p>0 then return f~hint~substr(p,7); return f~code; end
  if m~status\=="RETURNED" then return m~status
  o=""; do n over name~makearray(" "); o=o value(m,n); end; return o~substr(2)
list: procedure; use arg t,names,head="",bare=.false,more=""; return run(t,names,head,bare,more)
list2: procedure; use arg head,data,names; signal on syntax name no3; m=.AsmMachines~build("ibm-rpg",head||source("|Z-ADD|K,4|A|4|0;|MOVE|M,2|B|3")||data); m~run(5000); return outcome(m,names)
no3: return "refused" faultFrom(condition("O"))~message
cls: procedure; use arg cl,more,name; signal on syntax name no4; m=.AsmMachines~build("ibm-cl",cl~translate("0A"x,";")||"0A"x||more); m~run(50000); return outcome(m,name)
no4: return "refused" faultFrom(condition("O"))~message
pgm: procedure; use arg name,t; return "/* CRTRPGPGM:" name "*/"||"0A"x||source(t,"",.true)
shown: procedure; use arg t; m=.AsmMachines~build("ibm-rpg",source(t)); m~run(50000); return m~environment~output~changestr("0A"x,"|")
paper: procedure; use arg t,head=""; signal on syntax name no2; m=.AsmMachines~build("ibm-rpg",source(t,head)); return "accepted"
no2: return faultFrom(condition("O"))~message
bits: procedure; return "|MOVEA|*IN,21|BITS|3"
/* an E line for a compile-time array and its partner */
extension: procedure; use arg n,a,per,len,dec,b,blen; return copies(" ",5)"E"copies(" ",20)a~left(6)per~right(3)n~right(4)len~right(3)" "dec" "||b~left(6)blen~right(3)||"0A"x
const: procedure; use arg n,t; return "     I              "t~left(22)"C         "n~left(6)
sub: procedure; use arg a,b,n,q,s=" ",v=""; return "     I "word("- I",1+(v\==""))~translate(" ","-")||copies(" ",12)v~left(22)s||a~right(4)||b~right(4)||q~left(1)n~left(6)";"
/* N5 -12 or C3 AB or N52 1: a field with a first value */
given: procedure; use arg n,t; parse var t k v; kind=k~left(1); len=k~substr(2,1); q=k~substr(3,1)~strip; if kind=="N" then do; if q=="" then q=0; if v~length>9 then return "|Z-ADD|"v~left(5)"|"n"|"len"|"q; return "|Z-ADD|"v"|"n"|"len"|"q; end
  v=t~substr(k~length+2); if v~length<=8 then return "|MOVEL|'"v"'|"n"|"len"||P"; return "|MOVEL|'"v~left(4)"'|"n"|"len";|MOVE|'"v~substr(5)"'|"n
value: procedure; use arg m,name; do x over m~cpu~people; if x~word(1)==name then return x~substr(max(12,name~length)+15); end; return "-"
textOf: procedure; use arg n; parse source . . p; s=.stream~new(p~left(p~lastPos("/"))n); s~open("read"); t=s~charin(1,s~chars); s~close; return t
snap: procedure; use arg m
  t=m~steps m~status m~cpu~pc m~environment~output; do x over m~memories; do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  return t
::requires "AsmMachines.cls"
::requires "AsmFrontEnd.cls"
::options digits 45

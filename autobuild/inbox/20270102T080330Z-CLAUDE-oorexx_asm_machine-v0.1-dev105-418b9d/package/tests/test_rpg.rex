/* test_rpg.rex - RPG III made into programs of the Machine Interface (dev18 to dev20).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6); files, output and the cycle with a primary file: Claude (Fable 5.2).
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
do l over .array~of("|MOVEA|'ABCDEFGHIJKLMN'|A|A|ABCDEFGHIJKL","|MOVEA|'ABCDE'|A,2|A|...ABCDE....","|MOVEA|'AB'|A,3|||P|A|......AB    ","|MOVEA|*ALL'XY'|A,2|A|...XYXYXYXYX","|MOVEA|B|A|A|1234567890..","|MOVEA|A,4|C|5||C|...  ","|MOVEA|B,X|A,X|A|...67890....","|MOVEA|A|A|A|refused BAD_OPERAND","|MOVEA|1|A|A|refused BAD_OPERAND")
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
/* ---- files (dev19) ---- */
nl="0A"x
sales=dds("SALES","U","R SALESR","REGION 4 A","REP 6 A","AMOUNT 7 P 2","K REGION","K REP")
rows="WEST SMITH 1200.50;EAST JONES 300;WEST ADAMS -45.25;EAST BROWN 999.99;NORTHCLARK 0"
load=""; do row over rows~makearray(";"); load=load||line("|MOVEL|'"||row~left(4)"'|REGION")nl||line("|MOVEL|'"||row~substr(6,5)"'|REP|||P")nl||line("|Z-ADD|"||row~word(row~words)"|AMOUNT")nl||line("|WRITE|SALESR")nl; end
loader=rpg("LOAD",fs("SALES","O","","E"))load||line("|SETON||||||LR")nl
main="PGM"nl"CALL LOAD"nl"CALL WORK"nl"ENDPGM"nl
/* the example, and the same file read as it was written */
m=.AsmMachines~build("ibm-cl",textOf("../examples/sales.clp")); m~run(5000)
call is "sales.clp",m~status m~environment~output~changestr(nl,"|"),"RETURNED      SALES BY REGION||EAST  BROWN          999.99|EAST  JONES          300.00||       TOTAL       1,299.99||WEST  ADAMS           45.25-|WEST  SMITH        1,200.50||       TOTAL       1,155.25||   4 RECORDS        2,455.24|"
k=m~steps; do while m~back; end; call is "back over" k "steps, the file is empty again",m~cpu~at("DB0") m~environment~output~length,"The NIL object 0"
show=line("REP|DSPLY")nl
call is "by key",files(main||sales||loader||rpg("WORK",fs("SALES","I","F","E","K"))line("|READ|SALESR|||||    90")nl||line("*IN90|DOWEQ|'0'")nl||show||line("|READ|SALESR|||||    90")nl||line("|ENDDO")nl||line("|SETON||||||LR")nl),"BROWN JONES CLARK ADAMS SMITH"
call is "as the records came",files(main||sales||loader||rpg("WORK",fs("SALES","I","F","E"))line("|READ|SALESR|||||    90")nl||line("*IN90|DOWEQ|'0'")nl||show||line("|READ|SALESR|||||    90")nl||line("|ENDDO")nl||line("|SETON||||||LR")nl),"SMITH JONES ADAMS BROWN CLARK"
call is "backwards from the end",files(main||sales||loader||rpg("WORK",fs("SALES","I","F","E","K"))line("*HIVAL|SETLL|SALESR")nl||line("|READP|SALESR|||||    90")nl||line("*IN90|DOWEQ|'0'")nl||show||line("|READP|SALESR|||||    90")nl||line("|ENDDO")nl||line("|SETON||||||LR")nl),"SMITH ADAMS CLARK JONES BROWN"
kl=line("KEY|KLIST")nl||line("|KFLD||KR|4")nl||line("|KFLD||KP|6")nl
work=rpg("WORK",fs("SALES","U","F","E","K"))kl
call is "CHAIN with a key of two fields",files(main||sales||loader||work||line("|MOVEL|'WEST'|KR")nl||line("|MOVEL|'ADAMS'|KP|||P")nl||line("KEY|CHAIN|SALESR|||||91")nl||line("AMOUNT|DSPLY")nl||line("|MOVEL|'NOONE'|KP|||P")nl||line("KEY|CHAIN|SALESR|||||91")nl||line("*IN91|DSPLY")nl||line("|SETON||||||LR")nl),"4525- 1"
call is "SETLL and READE with the first key field",files(main||sales||loader||work||line("'EAST'|SETLL|SALESR|||||    92")nl||line("*IN92|DSPLY")nl||line("'EAST'|READE|SALESR|||||    90")nl||line("*IN90|DOWEQ|'0'")nl||show||line("'EAST'|READE|SALESR|||||    90")nl||line("|ENDDO")nl||line("|SETON||||||LR")nl),"1 BROWN JONES"
call is "SETGT and REDPE with the first key field: backwards (dev61)",files(main||sales||loader||work||line("'EAST'|SETGT|SALESR")nl||line("'EAST'|REDPE|SALESR|||||    90")nl||line("*IN90|DOWEQ|'0'")nl||show||line("'EAST'|REDPE|SALESR|||||    90")nl||line("|ENDDO")nl||line("|SETON||||||LR")nl),"JONES BROWN"
call is "SETLL between two keys, and behind all",files(main||sales||loader||work||line("'F'|SETLL|SALESR|||||9192")nl||line("|MOVEA|*IN,91|T|2")nl||line("T|DSPLY")nl||line("|READ|SALESR|||||    90")nl||show||line("'X'|SETLL|SALESR|||||9192")nl||line("|MOVEA|*IN,91|T")nl||line("T|DSPLY")nl||line("|SETON||||||LR")nl),"00 CLARK 10"
call is "SETGT",files(main||sales||loader||work||line("'EAST'|SETGT|SALESR|||||91")nl||line("|READ|SALESR|||||    90")nl||show||line("'WEST'|SETGT|SALESR|||||91")nl||line("*IN91|DSPLY")nl||line("|SETON||||||LR")nl),"CLARK 1"
call is "UPDAT changes the key, DELET with and without a key",files(main||sales||loader||work||line("|READ|SALESR|||||    90")nl||line("|MOVEL|'ZED'|REP|||P")nl||line("|UPDAT|SALESR")nl||line("'NORTH'|DELET|SALESR|||||91")nl||line("'SOUTH'|DELET|SALESR|||||92")nl||line("*IN92|DSPLY")nl||line("'WEST'|CHAIN|SALESR|||||91")nl||line("|DELET|SALESR")nl||line("*LOVAL|SETLL|SALESR")nl||line("|READ|SALESR|||||    90")nl||line("*IN90|DOWEQ|'0'")nl||show||line("|READ|SALESR|||||    90")nl||line("|ENDDO")nl||line("|SETON||||||LR")nl),"1 JONES ZED SMITH"
call is "WRITE to a file without A in column 66",files(main||sales||loader||work||line("|MOVEL|'EAST'|REGION")nl||line("|MOVEL|'JONES'|REP|||P")nl||line("|WRITE|SALESR")nl||line("|SETON||||||LR")nl~changestr("U","U")),"refused BAD_OPERAND"
workA=rpg("WORK",fs("SALES","U","F","E","K","A"))
call is "a key twice: RPG1021 goes to the caller as RPG9001",files(main||sales||loader||workA||line("|MOVEL|'EAST'|REGION")nl||line("|MOVEL|'JONES'|REP|||P")nl||line("|WRITE|SALESR")nl||line("|SETON||||||LR")nl),"RPG9001"
call is "a key twice, with an indicator",files(main||sales||loader||workA||line("|MOVEL|'EAST'|REGION")nl||line("|MOVEL|'JONES'|REP|||P")nl||line("|WRITE|SALESR|||||  93")nl||line("*IN93|DSPLY")nl||line("|SETON||||||LR")nl),"1"
call is "a key twice, with *PSSR alone: an error of a file does not go there (dev93)",files(main||sales||loader||workA||line("|MOVEL|'EAST'|REGION")nl||line("|MOVEL|'JONES'|REP|||P")nl||line("|WRITE|SALESR")nl||line("|SETON||||||LR")nl||line("*PSSR|BEGSR")nl||line("'PSSR'|DSPLY")nl||line("|SETON||||||LR")nl||line("|ENDSR|*GETIN")nl),"RPG9001"
workK=workA~changestr(fs("SALES","U","F","E","K","A"),fs("SALES","U","F","E","K","A")||"     F"||copies(" ",46)"KINFSR *PSSR"nl)
call is "a key twice, with INFSR *PSSR",files(main||sales||loader||workK||line("|MOVEL|'EAST'|REGION")nl||line("|MOVEL|'JONES'|REP|||P")nl||line("|WRITE|SALESR")nl||line("|SETON||||||LR")nl||line("*PSSR|BEGSR")nl||line("'PSSR'|DSPLY")nl||line("|SETON||||||LR")nl||line("|ENDSR|*GETIN")nl),"PSSR"
call is "UPDAT without a record: RPG1221",files(main||sales||loader||work||line("|UPDAT|SALESR|||||  93")nl||line("*IN93|DSPLY")nl||line("|SETON||||||LR")nl),"1"
call is "DDS under another name than the file",files(main||loader||"/* CRTPF: OTHER */"nl||sales~substr(sales~pos(nl)+1)),"refused UNDEFINED_LABEL"
call is "a file that is not there when the program runs: CPF4101",files("PGM"nl"DLTF QGPL/SALES"nl"CALL LOAD"nl"ENDPGM"nl||sales||loader),"RPG9001"
call is "the same, for the first program of the run",files(loader~substr(loader~pos(nl)+1)||"/* CRTCLPGM: X */"nl"PGM"nl"ENDPGM"nl||sales~changestr("SALES */","SALEZ */"),"ibm-rpg"),"refused UNDEFINED_LABEL"
call is "UC: closed until OPEN",files(main||sales||loader||rpg("WORK",fs("SALES","I","F","E","K",,"UC"))line("|READ|SALESR|||||  9390")nl||line("*IN93|DSPLY")nl||line("|OPEN|SALES")nl||line("|READ|SALESR|||||    90")nl||show||line("|CLOSE|SALES")nl||line("|OPEN|SALES")nl||line("|READ|SALESR|||||    90")nl||show||line("|SETON||||||LR")nl),"1 BROWN BROWN"
nx=rpg("NEXT",fs("SALES","I","F","E","K"))line("|READ|SALESR|||||    90")nl||show
call is "RETRN keeps the place in the file",files("PGM"nl"CALL LOAD"nl"CALL NEXT"nl"CALL NEXT"nl"ENDPGM"nl||sales||loader||nx||line("|RETRN")nl),"BROWN JONES"
call is "LR closes it, and the next call begins anew",files("PGM"nl"CALL LOAD"nl"CALL NEXT"nl"CALL NEXT"nl"ENDPGM"nl||sales||loader||nx||line("|SETON||||||LR")nl),"BROWN BROWN"
/* numbers as keys sort by their value; records that this program describes; output with EXCPT */
nums=dds("NUMS","","R NUMR","N 5 P 0","T 3 S 1","K N")
fill=rpg("LOAD",fs("NUMS","O","","E")); do nn over .array~of(5,-3,12,0,-20); fill=fill||line("|Z-ADD|"nn"|N")nl||line("|Z-ADD|"nn"|T")nl||line("|WRITE|NUMR")nl; end; fill=fill||line("|SETON||||||LR")nl
call is "packed keys below zero",files(main||nums||fill||rpg("WORK",fs("NUMS","I","P","E","K"))line("N|DSPLY")nl),"20- 3- 0 5 12"
call is "a record this program describes, over the same file",files(main||nums||fill||rpg("WORK",fs("NUMS","I","P","F",,,,6))"     INUMS    NS  01"nl||ifd(1,3,0,"NN","","P")ifd(4,6,1,"TT")line("NN|DSPLY")nl||line("TT|DSPLY")nl),"5 50 3- 30- 12 120 0 0 20- 200-"
flat="PGM"nl"CRTPF QTEMP/FLAT RCDLEN(12)"nl"CALL WORK"nl"CALL WORK"nl"ENDPGM"nl
prog=rpg("WORK",fs("FLAT","U","F","F",,"A",,12))"     IFLAT    NS"nl||ifd(1,4,,"NAME")ifd(5,8,2,"PRICE")ifd(9,12,0,"QTY","","B")
outs=orr("FLAT","E","ADD",,"NEW")ofd(,"NAME",,,4)ofd(,"PRICE",,,8)ofd(,"QTY",,,12,"B")orr("FLAT","E",,,"UPD")ofd(,"PRICE",,,8)
call is "EXCPT writes and updates; the second call finds the records",files(flat||prog||line("|READ|FLAT|||||    90")nl||line(" |DOWEQ|'0'"~changestr(" |","*IN90|"))nl||line("|ADD|1|PRICE")nl||line("|EXCPT|UPD")nl||line("QTY|DSPLY")nl||line("PRICE|DSPLY")nl||line("|READ|FLAT|||||    90")nl||line("|ENDDO")nl||line("|MOVEL|'BOLT'|NAME")nl||line("|Z-ADD|2.5|PRICE")nl||line("|ADD|70000|QTY")nl||line("|EXCPT|NEW")nl||line("|SETON||||||LR")nl||outs),"70000 350"
call is "a record length that is not the file's: RPG1216",files(flat||rpg("WORK",fs("FLAT","I","F","F",,,,20))line("|SETON||||||LR")nl),"RPG9001"
call is "a key in a file that this program describes",files(main||sales||loader||rpg("WORK",fs("SALES","I","F","F"," 4AI     1",,,14))"     ISALES   NS"nl||ifd(5,10,,"WHO")line("'WEST'|CHAIN|SALES|||||91")nl||line("WHO|DSPLY")nl||line("|SETON||||||LR")nl),"ADAMS"
/* the cycle with a primary file: control levels, total time, the first page, an empty file */
two=rpg("WORK",fs("SALES","I","P","E","K")fs("QPRINT","O","","P"))"     ISALESR      01"nl||ix("REGION","L2")ix("REP","L1")
call is "two control levels; total time sees the fields of the record before",files(main||sales||loader~changestr("'CLARK'","'ADAMS'")||two||line("|MOVE|'1'|D|1|||||L1")nl||line("|ADD|1|N|3|0||||L2")nl||orr("QPRINT","T","","L1")ofd(,,,,3,,"'L1'")ofd(,"REP",,,10)orr("QPRINT","T","","L2")ofd(,,,,3,,"'L2'")ofd(,"REGION",,,10)ofd(,"N","Z",,14)orr("QPRINT","T","","LR")ofd(,,,,3,,"'LR'")ofd("L1","D",,,5))," L1 BROWN| L1 JONES| L2   EAST   1| L1 ADAMS| L2   NORT   2| L1 ADAMS| L1 SMITH| L2   WEST   3| LR 1|"
call is "an empty file: LR and all levels at once",files("PGM"nl"CALL WORK"nl"ENDPGM"nl||sales||two||line("'DETAIL'|DSPLY")nl||orr("QPRINT","H","","1P")ofd(,,,,4,,"'HEAD'")orr("QPRINT","T","","L2")ofd(,,,,5,,"'TOTAL'")orr("QPRINT","T","","LR")ofd(,,,,3,,"'END'")),"HEAD|TOTAL|END|"
call is "detail lines without a condition; a constant behind a field; OR",files(main||nums||fill||rpg("WORK",fs("NUMS","I","P","E")fs("QPRINT","O","","P"))"     INUMR        07"nl||orr("QPRINT","D","","N07")orr("","OR","","1P")ofd(,,,,5,,"'START'")orr("QPRINT","D","","07")ofd(,"N","J",,8)ofd("N07",,,,,,"'never'")ofd(,,,,,,"' units'")),"START|      5       units|      3-      units|     12       units|      0       units|     20-      units|"
/* edit codes; IBM's table of them */
do l over .array~of("1234567|7 2|1|12,345.67","1234567|7 2|2|12,345.67","1234567|7 2|3|12345.67","1234567|7 2|4|12345.67","-1234567|7 2|1|12,345.67","-1234567|7 2|A|12,345.67CR","1234567|7 2|A|12,345.67  ","-1234567|7 2|C|12345.67CR","-1234567|7 2|J|12,345.67-","1234567|7 2|J|12,345.67 ","-1234567|7 2|L|12345.67-","-1234567|7 2|M|12345.67-",-
  "0|7 2|1|      .00","0|7 2|2|         ","0|7 2|3|     .00","0|7 2|4|        ","0|7 2|J|      .00 ","0|7 2|K|          ","0|7 2|B|           ","5|7 2|1|      .05","-5|7 2|K|      .05-","100|7 2|3|    1.00","0|5 0|1|     0","0|5 0|2|      ","1234|5 0|1| 1,234","123456789|9 0|1|123,456,789","1000|9 0|1|      1,000","5|2 2|1|.05","0|2 2|1|.00",-
  "42|5 0|Z|   42","-42|5 0|Z|   42","0|5 0|Z|     ","10203|6 0|Y| 1/02/03","123456|6 0|Y|12/34/56","0|6 0|Y| 0/00/00","1022026|8 0|Y| 1/02/2026","-5|3 0||00N","5|3 0||005","125|3 1|| 125"~changestr("| 125","|125"))
  parse var l v "|" d q "|" code "|" want; call is "edit code" code "for" v "with" d q,files(rpg("MAIN",fs("QPRINT","O","","P"))line("|Z-ADD|"||(v/10**q)"|V|"d"|"q)nl||line("|EXCPT")nl||line("|SETON||||||LR")nl||orr("QPRINT","E")ofd(,,,,1,,"'['")ofd(,"V",code)ofd(,,,,,,"']'"),"ibm-rpg"),"["want"]|"
end
call is "an edit word behind a field (since dev98)",files(rpg("MAIN",fs("QPRINT","O","","P"))line("|Z-ADD|1|V|5|2")nl||line("|SETON||||||LR")nl||orr("QPRINT","D")ofd(,"V",,,10,,"'  0.  '"),"ibm-rpg"),"       .00|      1.00|"
call is "a field that does not fit the line",files(rpg("MAIN",fs("QPRINT","O","","P"))line("|Z-ADD|1|V|5|2")nl||line("|SETON||||||LR")nl||orr("QPRINT","D")ofd(,"V","1",,3),"ibm-rpg"),"refused DOES_NOT_FIT"
call is "B in column 39",files(rpg("MAIN",fs("QPRINT","O","","P"))line("|Z-ADD|7|V|3|0")nl||line("|EXCPT")nl||line("|EXCPT")nl||line("|SETON||||||LR")nl||orr("QPRINT","E")ofd(,"V","3","B",3),"ibm-rpg"),"  7|  0|"
/* ---- dev20: the date of the job, tables, record types, field indicators, pages ---- */
call is "UDATE and its parts; the job began on 21 June 1988",files(rpg("MAIN","")line("UDATE|DSPLY")nl||line("UMONTH|DSPLY")nl||line("UDAY|DSPLY")nl||line("UYEAR|DSPLY")nl||line("UYEAR|ADD|1900|Y|4|0")nl||line("Y|DSPLY")nl||line("|SETON||||||LR")nl,"ibm-rpg"),"62188 6 21 88 1988"
call is "CHGJOB DATE",files("PGM"nl"CHGJOB DATE('122686')"nl"CALL D"nl"ENDPGM"nl||rpg("D",fs("QPRINT","O","","P"))line("|SETON||||||LR")nl||orr("QPRINT","T","","LR")ofd(,"UDATE","Y",,8)),"12/26/86|"
call is "CHGJOB with a date that is none",files("PGM"nl"CHGJOB DATE('1226')"nl"ENDPGM"nl),"NOT_MODELLED"
tab=extension(4,"TABCOD",2,1," ","TABNAM",5)||"     E                    TABLIM  1   3  3 0A"nl
td="**"nl"AALPHABBETA "nl"CGAMMADDELTA"nl"**"nl"010"nl"020"nl"030"nl
do l over .array~of("'C'|GAMMA 1 C","'Z'|ALPHA 0 A","'D'|DELTA 1 D"); parse var l k "|" want
  call is "a table and the one beside it:" k,files(rpg("MAIN",tab)line(k"|LOKUP|TABCOD|TABNAM||||    21")nl||line("TABNAM|DSPLY")nl||line("*IN21|DSPLY")nl||line("TABCOD|DSPLY")nl||line("|SETON||||||LR")nl||td,"ibm-rpg"),want
end
call is "a table in order: the next higher entry",files(rpg("MAIN",tab)line("15|LOKUP|TABLIM|||||21")nl||line("TABLIM|DSPLY")nl||line("TABLIM|ADD|1|N|3|0")nl||line("N|DSPLY")nl||line("|SETON||||||LR")nl||td,"ibm-rpg"),"20 21"
call is "a table takes no index",files(rpg("MAIN",tab)line("|Z-ADD|TABLIM,2|N|3|0")nl||line("|SETON||||||LR")nl||td,"ibm-rpg"),"refused BAD_OPERAND"
/* a file with three types of records; the program tells them by a character, by not a character, by a zone and a digit */
mixed="PGM"nl"CRTPF QTEMP/MIXED RCDLEN(10)"nl"CALL FILL"nl"CALL WORK"nl"ENDPGM"nl
recs="HNORTH    ;D 0012500 ;D 0000000 ;T00000050 ;HSOUTH    ;D 0000100 "
fill=rpg("FILL",fs("MIXED","O","","F",,,,10)); k=0; do row over recs~makearray(";"); k=k+1; fill=fill||const("K"k,"'"row"'")nl; end
k=0; do row over recs~makearray(";"); k=k+1; fill=fill||line("|MOVEL|K"k"|R|10")nl||line("|EXCPT")nl; end; fill=fill||line("|SETON||||||LR")nl||orr("MIXED","E","ADD")ofd(,"R",,,10)
types=irec("MIXED","01",icode(1,"C","H"))ifd(2,7,,"REGION")irec("MIXED","02",icode(1,"C","D")icode(9,"C","X","N"))irec("AND",,icode(10,"C"," "))ifd(3,9,2,"AMOUNT",,,"414243")ifd(2,2,,"FLAG",,,"    44")irec("MIXED","03",icode(1,"Z","A"))irec("OR",,icode(1,"D","3"))ifd(2,9,0,"TOTAL")
call is "three record types and field indicators",files(mixed||fill||rpg("WORK",fs("MIXED","I","P","F",,,,10))types||line("REGION|DSPLY||||||| 01")nl||line("|MOVEA|*IN,41|I|4|||| 02")nl||line("I|DSPLY||||||| 02")nl||line("AMOUNT|DSPLY||||||| 02")nl||line("TOTAL|DSPLY||||||| 03")nl),"NORTH 1001 12500 0011 0 50 SOUTH 1001 100"
bad=fill~changestr("'D 0000100 '","'? 0000100X'")
call is "a record of no type: RPG1011",files(mixed||bad||rpg("WORK",fs("MIXED","I","P","F",,,,10))types||line("REGION|DSPLY||||||| 01")nl),"RPG9001"
/* since dev87: a READ turns no other record identifying indicator off, so 01 of an earlier record stays on (IBM i's output, OpenRPG test441) */
call is "the same with READ and an indicator",files(mixed||bad||rpg("WORK",fs("MIXED","I","F","F",,,,10))types||line("|DO|6")nl||line("|READ|MIXED|||||  9390")nl||line("|ENDDO")nl||line("*IN93|DSPLY")nl||line("*IN01|DSPLY")nl||line("|SETON||||||LR")nl),"1 1"
/* control levels in a file with two record types: a type without the control field breaks nothing */
lvl=irec("MIXED","01",icode(1,"C","H"))ifd(2,7,,"REGION","L1")irec("MIXED","02")
call is "control fields in one record type only",files(mixed||fill||rpg("WORK",fs("MIXED","I","P","F",,,,10)fs("QPRINT","O","","P"))lvl||line("|ADD|1|N|3|0||| 02")nl||orr("QPRINT","T","","L1")ofd(,"REGION",,,6)ofd(,"N","Z","B",10)),"NORTH    3|SOUTH    1|"
/* pages: line 60 is the overflow line; a heading under 1P or OF; PAGE counts */
pg=rpg("MAIN",fs("QPRINT","O","","P","OF"))line("|ADD|1|N|3|0")nl||line("|SETON||||||10")nl||line("N|COMP|62|||||    LR")nl||orr("QPRINT","H","  201","1P")orr("","OR","","OF")ofd(,,,,4,,"'PAGE'")ofd(,"PAGE","Z",,9)orr("QPRINT","D","","10")ofd(,"N","Z",,3)
m=.AsmMachines~build("ibm-rpg",pg); m~run(90000); o=m~environment~output; parse var o one "0C"x two
call is "62 lines on two pages",m~status one~countStr(nl) one~makearray[1] one~makearray[3]~strip one~makearray[60]~strip "/" two~makearray[1] two~makearray[3]~strip two~countStr(nl) o~countStr("0C"x),"RETURNED 60 PAGE    1 1 58 / PAGE    2 59 6 1"
call is "skip to a line, and to one that is behind",files(rpg("MAIN",fs("QPRINT","O","","P"))line("|EXCPT|A")nl||line("|EXCPT|B")nl||line("|EXCPT|A")nl||line("|SETON||||||LR")nl||orr("QPRINT","E","  103",,"A")ofd(,,,,1,,"'a'")orr("QPRINT","E","   02",,"B")ofd(,,,,1,,"'b'"),"ibm-rpg")~changestr("0C"x,"^"),"||a|^|b|a|"
/* dev18 let the end of a conditioned last calculation fall into what came behind it */
call is "a conditioned last detail calculation before total calculations",list("|ADD|1|D|3|0;D|COMP|2|||||    LR;|ADD|100|T|5|0||| 99;|ADD|1|T||||||L0","D T",,.true),"2 2"
call is "a conditioned last calculation before a subroutine",list("|SETON||||||LR;|EXSR|S;|ADD|1|T|5|0||| 99;S|BEGSR;|ADD|10|T;|ENDSR","T",,.true),"10"
/* DSPLY; IBM: a number right adjusted, without its zeros */
call is "DSPLY",shown("'Hello'|DSPLY;|Z-ADD|42|N|5|0;N|DSPLY;|Z-ADD|-7|N;N|DSPLY;|Z-ADD|0|N;N|DSPLY;12|DSPLY"),"DSPLY  Hello|DSPLY     42|DSPLY      7-|DSPLY      0|DSPLY  12|"
/* refused by name */
do l over .array~of("|CHAIN|FILE|is no file of this program","|EXCPT|no output record","|EXFMT|FILE|is no record format of a display file","|FEOD|FILE|is no file of this program","|READ|FILE||||    90|is no file of this program","|Z-ADD|1|UDATE|is the date of the job","PAGE|DSPLY|prints it nowhere","|Z-ADD|1|NOTHERE|is not defined","|Z-ADD|1|TOOLONGNAME|is not defined","|MOVE|1|A|3|0;|MOVE|1|A|4|0|defined twice","|SETON|needs an indicator","|GOTO|NOWHERE|no such TAG","|EXSR|NOWHERE|no BEGSR","|ADD|1|A|3|4|more decimal places","|SETON||||||KO|the indicator KO")
  p=l~lastPos("|"); t=paper(l~left(p-1)); call ok "refused:" l~left(p-1) "-" t,t~pos(l~substr(p+1))>0
end
call ok "a display file needs its DDS in the source",paper("","     FSCREEN  CF  E                    WORKSTN")~pos("the display file SCREEN is not here")>0
call ok "another device is refused by name",paper("","     FTAPE    IF  F      80            TAPE")~pos("the device TAPE")>0
/* and back; the specification above the instructions it became */
m=.AsmMachines~build("ibm-cl",textOf("../examples/payroll.clp")); m~run(2000); call is "payroll.clp",m~status m~environment~output~changestr("0A"x,"|"),"RETURNED Net pay for 20.50 hours: 230.62|Net pay for 41.00 hours: 415.00|DSPLY  THIRD|Net pay for 61.50 hours: 632.19|"
t=""; do k=1 to 12; y=.AsmView~new(m)~statementLine(m~tapeAt(k)); if y~pos("MULT RATE")>0 then t=y; end; call is "the trace has the specification",t,"--- 21 C HOURS MULT RATE GROSS 7 2 H"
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
/* ---- lines of other specifications, in IBM's columns ---- */
fs: procedure; use arg name,type,des,format,key="",add="",cond="",length=""       /* key: K, or the columns 29 to 38 of a program-described key; device P: printer */
  if format=="P" then return "     F"name~left(8)type" "||"  F"||"    "||" 132"||copies(" ",5)key~left(2)copies(" ",5)"PRINTER"||"0A"x
  k=copies(" ",12); if key=="K" then k="   K        "; else if key\=="" then k=" "key~left(10)" "
  return ("     F"name~left(8)type||des~left(1)"  "format||"    "length~right(4)||k||"DISK"~left(26)add~left(1)"    "cond)~strip("T")||"0A"x
rpg: procedure; use arg name,specs; if name=="MAIN" then return specs; return "/* CRTRPGPGM:" name "*/"||"0A"x||specs
dds: procedure; t="/* CRTPF:" arg(1) "*/"||"0A"x; if arg(2)=="U" then t=t||"     A"copies(" ",38)"UNIQUE"||"0A"x
  do i=3 to arg(); parse value arg(i) with a b c d
    if a=="R" | a=="K" then t=t||"     A"copies(" ",10)a" "||b||"0A"x; else t=t||("     A"copies(" ",12)a~left(10)" "||b~right(5)c~left(1)d~right(2))~strip("T")||"0A"x
  end
  return t
ifd: procedure; use arg from,to,dec="",name,level="",format=" ",inds=""; return ("     I"copies(" ",36)format~left(1)from~right(4)to~right(4)dec~left(1)name~left(6)level~left(6)inds)~strip("T")||"0A"x
irec: procedure; use arg name,ind="",codes=""; if name=="OR" | name=="AND" then return "     I"copies(" ",7)name~left(7)codes||"0A"x; return ("     I"name~left(8)"NS  "ind~left(2)codes)~strip("T")||"0A"x
icode: procedure; use arg place,type,char,not=" "; return place~right(4)not||type||char
ix: procedure; use arg name,level; return "     I"copies(" ",46)name~left(6)level||"0A"x
orr: procedure; use arg file,type,spacing="",conds="",name=""                      /* type OR or AND: a further line of conditions */
  if type=="OR" | type=="AND" then return "     O"copies(" ",7)type~left(3)copies(" ",6)cond9(conds)||"0A"x
  return ("     O"file~left(8)type||spacing~left(7)cond9(conds)name)~strip("T")||"0A"x
ofd: procedure; use arg conds="",name="",code="",b="",end="",format="",const=""; return ("     O"copies(" ",16)cond9(conds)name~left(6)code~left(1)b~left(1)end~right(4)format~left(1)const)~strip("T")||"0A"x
cond9: procedure; use arg c; t=""; do w over c~makearray(" "); if w~left(1)=="N" & w~length=3 then t=t||w; else t=t" "w; end; return t~left(9)
/* a job: its output in one line, or how it was refused */
files: procedure; use arg text,chip="ibm-cl"; signal on syntax name nofile; m=.AsmMachines~build(chip,text); m~run(60000)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); return f~code; end
  if m~status\=="RETURNED" then return m~status
  o=m~environment~output; if o~pos("DSPLY")=0 then return o~changestr("0A"x,"|")
  t=""; do l over o~makearray; if l~left(5)=="DSPLY" then t=t l~substr(6)~strip; else t=t l; end; return t~strip
nofile: return "refused" faultFrom(condition("O"))~code
textOf: procedure; use arg n; parse source . . p; s=.stream~new(p~left(p~lastPos("/"))n); s~open("read"); t=s~charin(1,s~chars); s~close; return t
snap: procedure; use arg m
  t=m~steps m~status m~cpu~pc m~environment~output; do x over m~memories; do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  return t
::requires "AsmMachines.cls"
::requires "AsmFrontEnd.cls"
::options digits 45

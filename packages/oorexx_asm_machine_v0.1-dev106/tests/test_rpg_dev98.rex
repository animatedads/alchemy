/* Since dev98: printer files that DDS describes, REF and REFFLD, edit words and fill characters in output specifications.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "headings, detail, edit codes, a constant under an indicator, line numbers, LIKEREC",ran("p1"),"p1W"
call is "REF and REFFLD in a database file and in a printer file; editing comes along unless the length changes",ran("p2"),"p2W"
call is "page numbers, the date, the time and overflow with OFLIND",ran("x1"),"x1W"
call is "RPG III: WRITE and EXCPT of a printer record",ran("x2"),"x2W"
call is "ILE RPG in fixed form: EXCEPT",ran("x3"),"x3W"
call is "*INOF is for printer files of the program",ran("x4"),"x4W"
call is "one field with a line, one without",ran("x5"),"x5W"
call is "a line number together with SPACEA",ran("x6"),"x6W"
call is "option indicators of fields and keywords, an edit word, CLEAR of the format",ran("x7"),"x7W"
call is "a number without editing: its digits, the sign in the last one",ran("x8"),"x8W"
call is "an edit code of the installation",ran("x9"),"x9W"
call is "a qualified file, USROPN, asterisks",ran("x10"),"x10W"
call is "READ of a printer file",ran("x11"),"x11W"
call is "WRITE by the name of the file",ran("x12"),"x12W"
call is "SPACEB: overflow is known with the line, not after it",ran("x13"),"x13W"
call is "two records on one line; SKIPA",ran("x14"),"x14W"
call is "PAGNBR under an indicator starts again at 1",ran("x15"),"x15W"
call is "output specifications name some fields, or *ALL; blank after",ran("x16"),"x16W"
call is "R without REF and REFFLD",ran("x20"),"x20W"
call is "the file has no such field",ran("x21"),"x21W"
call is "the file is not here",ran("x22"),"x22W"
call is "a field refers to itself",ran("x23"),"x23W"
call is "VARLEN comes along; + for the length and the decimal positions; a number that becomes characters",ran("x24"),"x24W"
call is "BARCODE",ran("x25"),"x25W"
call is "a printer file on DISK",ran("x26"),"x26W"
call is "%EDITC with *ASTFILL and *CURSYM on zero",ran("e"),"eW"
call is "an edit code with * and $ in output specifications",ran("o"),"oW"
call is "RPG III: edit words in output specifications",ran("o2"),"o2W"
call is "a procedure, and an error of %SUBST in MONITOR",ran("y3"),"y3W"
call is "dates",ran("y4"),"y4W"
call is "%SPLIT with blanks around =, FOR-EACH in %SUBARR, %LIST",ran("y6"),"y6W"
call is "SELECT with an operand, rounding, %SQRT",ran("y9"),"y9W"
call is "an array of structures is sorted and searched",ran("y10"),"y10W"
call is "INZ(*LIST), INZ(enumeration), DIM(*INZ), INZ of varying and date arrays, RESET",ran("y21"),"y21W"
call is "INZ(*LIST) with more values than elements",ran("y22"),"y22W"
call is "%CHAR of %SQRT of a decimal number",ran("y23"),"y23W"
call is "FOR-EACH in %SUBARR with a count of 0",ran("y24"),"y24W"
call is "INZ(*LIST) in fixed form",ran("y25"),"y25W"
call is "MOVE, CAT, SCAN, CHECK in fixed form",ran("y31"),"y31W"
call is "LOOKUP, XFOOT, SORTA, MOVEA of zeros",ran("y32"),"y32W"
call is "DIV MVR CABEQ DO SETON",ran("y33"),"y33W"
call is "MAIN with a parameter that is not passed",ran("y36"),"y36W"
call is "text and CALLP(E)",ran("y37"),"y37W"
call is "MOVEA with numbers",ran("y38"),"y38W"
x=.AsmMachines~build("ibm-rpgle","/* CRTBNDRPG: PGM */"||"0A"x||"**free"||"0A"x||"dcl-s n packed(5:2) inz(-12.34);"||"0A"x||"dsply (%editc(n:'X'));"||"0A"x||"*inlr=*on;"); x~run(60000)
call same "edit code X keeps the sign of a negative number in its last digit",x~environment~output~strip("T","0A"x)~word(2),"0123M"
nl="0A"x; x=.AsmMachines~build("ibm-cl","PGM"nl"CALL PGM PARM('xyz')"nl"CALL PGM"nl"ENDPGM"nl"/* CRTBNDRPG: PGM */"nl||"**free"nl"ctl-opt main(go);"nl"dcl-proc go;"nl"dcl-pi *n;"nl"p char(3) const options(*nopass);"nl"q char(3) const options(*nopass);"nl"end-pi;"nl"if %parms()>0;"nl"dsply (p+%char(%parms()));"nl"else;"nl"dsply 'none';"nl"endif;"nl"end-proc;"nl); x~run(90000)
call same "MAIN gets as many parameters as the program got",x~environment~output~translate(" ",nl)~space,"DSPLY xyz1 DSPLY none"
say passed "passed," failed "failed"; exit failed>0
same: if arg(2)==arg(3) then passed=passed+1; else do; failed=failed+1; say "FAILED" arg(1); say "   got " arg(2); say "   want" arg(3); end; return
is:
  a=arg(2); w=.resources[arg(3)~upper]; ok=(a~items=w~items); if ok then do i=1 to w~items; if a[i]\==w[i] then ok=.false; end
  if ok then passed=passed+1; else do; failed=failed+1; say "FAILED" arg(1); do l over a; say "   got  |"l"|"; end; do l over w; say "   want |"l"|"; end; end; return
ran: procedure
  signal on syntax name off; nl="0A"x; src=.resources[arg(1)~upper]~makeString("L",nl)
  m=.AsmMachines~build("ibm-cl","PGM"nl"CALL PGM"nl"ENDPGM"nl||src); m~environment~clock=.Fixed~new; m~run(900000); o=""
  if m~fault\==.nil then o=m~fault~code m~fault~message||nl
  return lined(o||m~environment~output)
off: f=faultFrom(condition("O")); if f==.nil then return lined("ERROR" condition("O")~message); return lined(f~code f~message f~line)
lined: procedure
  a=arg(1)~strip("T","0A"x)~changestr("0C"x,"<FF>")~makearray("0A"x); do i=1 to a~items; a[i]=a[i]~strip("T"); end; return a
::class Fixed
::method now
  return "20270101102030"
::requires "AsmMachines.cls"
::resource p1
/* CRTPRTF: REPORT */
     A          R HEAD                      SKIPB(2) SPACEA(2)
     A                                     1'Customers'
     A                                    20'Page'
     A                                    +1PAGNBR EDTCDE(Z)
     A          R LINE                      SPACEA(1)
     A            NAME          10         1
     A            BAL            7  2     15EDTCDE(J)
     A  50                                30'overdrawn'
     A          R TOTAL                     SPACEB(1)
     A            SUM            9  2     13EDTCDE(1 $)
     A            NOTE           5        +2SPACEA(1)
     A                                     1'end'
/* CRTPRTF: FORM */
     A          R LETTER                    
     A            WHEN            L     5 40
     A            WHO           10      3  5
     A                                  3  1'To:'
     A            QTY            5  0   5  1
/* CRTBNDRPG: PGM */
**free
ctl-opt dftactgrp(*no);
dcl-f report printer oflind(*in90);
dcl-f form printer;
dcl-ds out likerec(letter:*output);
write head;
name='Ann';
bal=1234.5;
*in50=*off;
write line;
name='Bob';
bal=-7.25;
*in50=*on;
write line;
sum=1227.25;
note='ok';
write total;
close report;
out.when=d'2027-01-01';
out.who='Tom';
out.qty=12;
write letter out;
*inlr=*on;
::END
::resource p1W

Customers          Page    1

Ann            1,234.50
Bob                7.25-     overdrawn

                $1,227.25  ok
end


To: Tom

00012                                  2027-01-01
::END
::resource p2
/* CRTPF: FLDREF */
     A          R REFR
     A            AMT            7P 2       EDTCDE(J)
     A            NAM           12
     A            CODE           3  0
     A            DAY             L
/* CRTPF: ORD */
     A                                      REF(FLDREF)
     A          R ORDR
     A            ONAM      R               REFFLD(NAM)
     A            AMT       R
     A            TAX       R   -2          REFFLD(AMT)
     A            DAY       R
     A            PRE       R    4          REFFLD(ONAM *SRC)
/* CRTPRTF: RPT */
     A                                      REF(ORD)
     A          R DET                       SPACEA(1)
     A            ONAM      R              1
     A            AMT       R             +1
     A            TAX       R             +2
     A            AMT2      R             +2
     A                                      REFFLD(AMT FLDREF)
     A                                      DLTEDT
     A            DAY       R             +2
/* CRTBNDRPG: PGM */
**free
dcl-f ord usage(*output);
dcl-f rpt printer;
onam='Ann';
amt=-1234.5;
amt2=7;
tax=1.25;
day=d'2027-01-02';
pre='abcd';
write ordr;
write det;
amt=amt+10000;
write det;
dsply (%char(%size(pre))+' '+%char(%size(tax))+' '+%char(%len(tax)));
*inlr=*on;
::END
::resource p2W
Ann           1,234.50-  00125  0000700     2027-01-02
Ann           8,765.50   00125  0000700     2027-01-02
DSPLY  4 3 5
::END
::resource x1
/* CRTPRTF: RPT */
     A          R HEAD                      SKIPB(1) SPACEA(2)
     A                                     1'List'
     A                                    10DATE EDTCDE(Y)
     A                                    20TIME
     A                                    32PAGNBR
     A          R DET                       SPACEA(1)
     A            I              3  0      1EDTCDE(3)
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer oflind(ovf) formlen(8) formofl(6);
dcl-s ovf ind;
write head;
for i=1 to 9;
if ovf;
write head;
ovf=*off;
endif;
write det;
endfor;
*inlr=*on;
::END
::resource x1W
List      6/21/88  10:20:30    0001

  1
  2
  3
  4
<FF>List      6/21/88  10:20:30    0002

  5
  6
  7
  8
<FF>List      6/21/88  10:20:30    0003

  9
::END
::resource x2
/* CRTPRTF: RPT */
     A          R HEAD                      SKIPB(1) SPACEA(2)
     A                                     1'List'
     A                                    10DATE EDTCDE(Y)
     A                                    20TIME
     A                                    32PAGNBR
     A          R DET                       SPACEA(1)
     A            I              3  0      1EDTCDE(3)
/* CRTRPGPGM: PGM */
     FRPT     O   E                    PRINTER
     C                     WRITEHEAD
     C                     Z-ADD7         I
     C                     WRITEDET
     C                     EXCPTLINES
     C                     SETON                     LR
     ODET     E                LINES
     O                         I
::END
::resource x2W
List      6/21/88  10:20:30    0001

  7
  7
::END
::resource x3
/* CRTPRTF: RPT */
     A          R HEAD                      SKIPB(1) SPACEA(2)
     A                                     1'List'
     A                                    10DATE EDTCDE(Y)
     A                                    20TIME
     A                                    32PAGNBR
     A          R DET                       SPACEA(1)
     A            I              3  0      1EDTCDE(3)
/* CRTBNDRPG: PGM */
     FRPT       O    E             PRINTER OFLIND(*IN90)
     C                   EVAL      I=5
     C                   EXCEPT    LINES
     C                   EXCEPT    LINES
     C                   SETON                                        LR
     ODET       E            LINES
     O                       I
::END
::resource x3W
  5
  5
::END
::resource x4
/* CRTPRTF: RPT */
     A          R HEAD                      SKIPB(1) SPACEA(2)
     A                                     1'List'
     A                                    10DATE EDTCDE(Y)
     A                                    20TIME
     A                                    32PAGNBR
     A          R DET                       SPACEA(1)
     A            I              3  0      1EDTCDE(3)
/* CRTBNDRPG: PGM */
     FRPT       O    E             PRINTER OFLIND(*INOF)
     C                   SETON                                        LR
::END
::resource x4W
BAD_OPERAND the overflow indicator OF of RPT, which DDS describes 13
::END
::resource x5
/* CRTPRTF: RPT */
     A          R D
     A            X              3      2  1
     A            Y              3         9
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
*inlr=*on;
::END
::resource x5W
BAD_OPERAND the field Y of D has no line, and another field of this record has one 7
::END
::resource x6
/* CRTPRTF: RPT */
     A          R D                         SPACEA(1)
     A            X              3      2  1
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
*inlr=*on;
::END
::resource x6W
BAD_OPERAND the record D has line numbers together with SPACEA, SPACEB, SKIPA or SKIPB 6
::END
::resource x7
/* CRTPRTF: RPT */
     A          R D
     A  50                                 1'on'
     A N50                                 1'off'
     A            N              7  2     10EDTWRD('  ,  0.  -')
     A  51                                  SPACEA(2)
     A N51                                  SPACEA(1)
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
n=-12.5;
write d;
*in50=*on;
*in51=*on;
write d;
clear d;
write d;
*inlr=*on;
::END
::resource x7W
off          12.50-
on           12.50-

on             .00
::END
::resource x8
/* CRTPRTF: RPT */
     A          R D                         SPACEA(1)
     A            N              5  2      1
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
n=-12.34;
write d;
*inlr=*on;
::END
::resource x8W
0123M
::END
::resource x9
/* CRTPRTF: RPT */
     A          R D                         SPACEA(1)
     A            N              5  2      1EDTCDE(9)
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
*inlr=*on;
::END
::resource x9W
NOT_MODELLED the edit code 9 of N 6
::END
::resource x10
/* CRTPRTF: RPT */
     A          R D                         SPACEA(1)
     A            NAM            5         1UNDERLINE
     A            BAL            5  2     10EDTCDE(K *)
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer qualified usropn;
dcl-ds r likerec(rpt.d);
open rpt;
r.nam='abc';
r.bal=0;
write rpt.d r;
r.bal=-5;
write rpt.d r;
close rpt;
dsply (%char(%size(r)));
*inlr=*on;
::END
::resource x10W
abc      *******
abc      **5.00-
DSPLY  10
::END
::resource x11
/* CRTPRTF: RPT */
     A          R DET                       SPACEA(1)
     A            I              3  0      1EDTCDE(3)
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
read rpt;
*inlr=*on;
::END
::resource x11W
BAD_OPERAND READ works on a disk file, and RPT is a printer file 10
::END
::resource x12
/* CRTPRTF: RPT */
     A          R DET                       SPACEA(1)
     A            I              3  0      1EDTCDE(3)
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
write rpt;
*inlr=*on;
::END
::resource x12W
BAD_OPERAND WRITE RPT: a file that DDS describes is written by the name of a record format 10
::END
::resource x13
/* CRTPRTF: RPT */
     A          R HEAD                      SKIPB(1)
     A                                     1'Top'
     A                                    10PAGNBR EDTCDE(Z)
     A          R DET                       SPACEB(1)
     A            I              3  0      1EDTCDE(3)
     A          R FOOT
     A                                  7  3'foot'
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer oflind(*in90) formlen(8) formofl(4);
write head;
for i=1 to 5;
write det;
if *in90;
write foot;
write head;
*in90=*off;
endif;
endfor;
*inlr=*on;
::END
::resource x13W
Top         1
  1
  2
  3


  foot
<FF>Top         2
  4
  5
::END
::resource x14
/* CRTPRTF: RPT */
     A          R D
     A                                     1'a' SPACEA(1)
     A                                     2'b' SPACEB(1) SPACEA(3)
     A                                     3'c'
     A                                     3'x'
     A          R E                         SKIPA(1)
     A                                     5'e'
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
write d;
write e;
write e;
*inlr=*on;
::END
::resource x14W
a

 b


  x e
<FF>    e
::END
::resource x15
/* CRTPRTF: RPT */
     A          R D                         SPACEA(1)
     A  30                                 1PAGNBR
     A                                    10PAGNBR
     A  31                                20PAGNBR
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
write d;
*in31=*on;
write d;
*inlr=*on;
::END
::resource x15W
         0001
         0001      0001
::END
::resource x16
/* CRTPRTF: RPT */
     A          R D                         SPACEA(1)
     A            A              3         1
     A            B              3  0      5
/* CRTBNDRPG: PGM */
     FRPT       O    E             PRINTER
     C                   EVAL      A='abc'
     C                   EVAL      B=12
     C                   EXCEPT    L1
     C                   EXCEPT    L2
     C                   EXCEPT    L2
     C                   SETON                                        LR
     OD         E            L1
     O                       A
     OD         E            L2
     O                       *ALL
     OD         T    LR
     O                       B              B
::END
::resource x16W
abc 000
abc 012
abc 012
    012
::END
::resource x20
/* CRTPF: FLDREF */
     A          R REFR
     A            AMT            7P 2       EDTCDE(J)
     A            NAM           12          VARLEN
     A            NB             3  0
/* CRTPF: ORD */
     A          R ORDR
     A            AMT       R
/* CRTBNDRPG: PGM */
**free
dcl-f ord usage(*output);
*inlr=*on;
::END
::resource x20W
BAD_OPERAND the field AMT has R in column 29, and there is neither REF nor REFFLD 11
::END
::resource x21
/* CRTPF: FLDREF */
     A          R REFR
     A            AMT            7P 2       EDTCDE(J)
     A            NAM           12          VARLEN
     A            NB             3  0
/* CRTPF: ORD */
     A                                      REF(FLDREF)
     A          R ORDR
     A            AMX       R
/* CRTBNDRPG: PGM */
**free
dcl-f ord usage(*output);
*inlr=*on;
::END
::resource x21W
UNDEFINED_LABEL the file FLDREF has no field AMX before AMX 12
::END
::resource x22
/* CRTPF: FLDREF */
     A          R REFR
     A            AMT            7P 2       EDTCDE(J)
     A            NAM           12          VARLEN
     A            NB             3  0
/* CRTPF: ORD */
     A                                      REF(NOFILE)
     A          R ORDR
     A            AMT       R
/* CRTBNDRPG: PGM */
**free
dcl-f ord usage(*output);
*inlr=*on;
::END
::resource x22W
UNDEFINED_LABEL the file NOFILE that AMT refers to is not here 12
::END
::resource x23
/* CRTPF: FLDREF */
     A          R REFR
     A            AMT            7P 2       EDTCDE(J)
     A            NAM           12          VARLEN
     A            NB             3  0
/* CRTPF: ORD */
     A          R ORDR
     A            AMT       R               REFFLD(AMT *SRC)
/* CRTBNDRPG: PGM */
**free
dcl-f ord usage(*output);
*inlr=*on;
::END
::resource x23W
BAD_OPERAND the field AMT refers to itself 11
::END
::resource x24
/* CRTPF: FLDREF */
     A          R REFR
     A            AMT            7P 2       EDTCDE(J)
     A            NAM           12          VARLEN
     A            NB             3  0
/* CRTPF: ORD */
     A                                      REF(FLDREF)
     A          R ORDR
     A            NAM       R
     A            NB        R   +4 +1
     A            TXT       R     A         REFFLD(AMT)
/* CRTBNDRPG: PGM */
**free
dcl-f ord usage(*output);
dsply (%char(%size(nam))+' '+%char(%len(nb))+' '+%char(%decpos(nb))+' '+%char(%size(txt)));
*inlr=*on;
::END
::resource x24W
DSPLY  14 7 1 7
::END
::resource x25
/* CRTPRTF: RPT */
     A          R D
     A            X              3         1BARCODE(CODE3OF9)
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer;
*inlr=*on;
::END
::resource x25W
NOT_MODELLED the keyword BARCODE of X in a printer file 6
::END
::resource x26
/* CRTPRTF: RPT */
     A          R D
     A            X              3         1
/* CRTBNDRPG: PGM */
**free
dcl-f rpt;
*inlr=*on;
::END
::resource x26W
BAD_OPERAND RPT is a printer file, and the program has it on DISK 9
::END
::resource e
/* CRTBNDRPG: PGM */
**free
dcl-s n packed(5:2);
dcl-s c char(1);
dsply ('>'+%editc(n:'K':*ASTFILL)+'<');
dsply ('>'+%editc(n:'J':*ASTFILL)+'<');
dsply ('>'+%editc(n:'2':*ASTFILL)+'<');
dsply ('>'+%editc(n:'K':*CURSYM)+'<');
n=1.5;
dsply ('>'+%editc(n:'K':*ASTFILL)+'<');
*inlr=*on;
::END
::resource eW
DSPLY  >*******<
DSPLY  >***.00 <
DSPLY  >******<
DSPLY  >        <
DSPLY  >**1.50 <
::END
::resource o
/* CRTBNDRPG: PGM */
     FQSYSPRT   O    F  132        PRINTER
     D N               S              5P 2
     C                   EXCEPT
     C                   EVAL      N=1.5
     C                   EXCEPT
     C                   SETON                                        LR
     OQSYSPRT   E                        1
     O                       N             K     20 '*'
     O                       N             K     40 '$'
::END
::resource oW

             *******
             **1.50               $1.50
::END
::resource o2
/* CRTRPGPGM: PGM */
     FQPRINT  O   F     132            PRINTER
     I            DS
     I                                        1   60DAT
     C                     Z-ADD-1234.5   AMT     92
     C                     Z-ADD010227    DAT
     C                     Z-ADD5551234   TEL     70
     C                     EXCPT
     C                     Z-ADD0         AMT
     C                     EXCPT
     C                     SETON                     LR
     OQPRINT  E  1
     O                         AMT       20 '   ,   , 0.  -'
     O                         AMT   K   35 '*'
     O                         AMT   K   50 '$'
     O                         DAT       60 '  /  /  '
     O                         TEL       75 '   -    '
     O                         AMT       95 '  ,   ,  0.  CR'
     O                         AMT      115 '   ,   ,$0.  &TOTAL'
::END
::resource o2W
           12,34.50-  ****1,234.50-     $1,234.50-   1/02/27       555-1234          1,234.50CR     $12,34.50 TOTAL
                .00   *************                  1/02/27       555-1234               .00            $.00 TOTAL
::END
::resource y3
/* CRTBNDRPG: PGM */
**free
dcl-pr toUpper varchar(50);
  s varchar(50) const;
end-pr;
dcl-s w varchar(50);
w = toUpper('hello world');
dsply w;
monitor;
  w = %subst(w:50:2);
on-error 100;
  dsply ('substring ' + %char(%status));
on-error *all;
  dsply 'other';
endmon;
*inlr = *on;
dcl-proc toUpper;
  dcl-pi *n varchar(50);
    s varchar(50) const;
  end-pi;
  dcl-c lo 'abcdefghijklmnopqrstuvwxyz';
  dcl-c up 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  return %xlate(lo:up:s);
end-proc;
::END
::resource y3W
DSPLY  HELLO WORLD
DSPLY  substring 100
::END
::resource y4
/* CRTBNDRPG: PGM */
**free
dcl-s d date inz(d'2027-01-31');
dcl-s t timestamp;
dcl-s c char(10);
dcl-s n packed(8:0);
d += %months(1);
dsply %char(d:*eur);
n = %dec(d:*iso);
dsply %char(n);
c = %char(%date('02/28/27':*mdy/):*usa);
dsply c;
t = %timestamp('2027-01-01-10.20.30.123456');
dsply %char(%subdt(t:*ms));
dsply %char(%diff(d'2027-03-01':d:*days));
test(de) *iso c;
if %error;
  dsply 'bad date';
endif;
*inlr = *on;
::END
::resource y4W
DSPLY  28.02.2027
DSPLY  20270228
DSPLY  02/28/2027
DSPLY  123456
DSPLY  1
DSPLY  bad date
::END
::resource y6
/* CRTBNDRPG: PGM */
**free
dcl-s text varchar(200);
dcl-s words varchar(20) dim(20);
dcl-s n int(10);
dcl-s w varchar(20);
text = 'the quick brown fox jumps over the lazy dog';
words = %split(text);
for-each w in %subarr(words:1:3);
  dsply w;
endfor;
n = %lookup('fox':words);
dsply %char(n);
text = %concat(',':'a':'b':'c');
dsply text;
text = %scanrpl('o':'0':'foo boo');
dsply text;
if 'b' in %list('a':'b');
  dsply 'in';
endif;
*inlr = *on;
::END
::resource y6W
DSPLY  the
DSPLY  quick
DSPLY  brown
DSPLY  4
DSPLY  a,b,c
DSPLY  f00 b00
DSPLY  in
::END
::resource y9
/* CRTBNDRPG: PGM */
**free
dcl-s state char(1) inz('B');
dcl-s x packed(5:2) inz(2.5);
dcl-s ok ind;
select state;
  when-is 'A';
    dsply 'A';
  when-in %list('B':'C');
    dsply 'B or C';
  other;
    dsply 'none';
endsl;
ok = (x > 2 and x < 3);
if ok;
  dsply 'between';
endif;
x = %inth(x);
dsply %char(x);
x = %rem(17:5) + %div(17:5);
dsply %char(x);
eval(h) x = 10 / 3;
dsply %char(x);
dsply %char(%abs(-5.5));
dsply %char(%dec(%sqrt(16):3:0));
*inlr = *on;
::END
::resource y9W
DSPLY  B or C
DSPLY  between
DSPLY  3.00
DSPLY  5.00
DSPLY  3.33
DSPLY  5.5
DSPLY  4
::END
::resource y10
/* CRTBNDRPG: PGM */
**free
dcl-ds emp qualified dim(3);
  name char(5);
  sal packed(7:2);
end-ds;
dcl-s i int(10);
emp(1).name='Zoe';
emp(2).name='Ann';
emp(3).name='Max';
emp(1).sal=3;
emp(2).sal=2;
emp(3).sal=1;
sorta emp(*).name;
for i=1 to 3;
  dsply (emp(i).name + %char(emp(i).sal));
endfor;
i=%lookup('Max':emp(*).name);
dsply %char(i);
sorta emp %fields(sal);
dsply emp(1).name;
dsply %char(%xfoot(emp(*).sal));
*inlr = *on;
::END
::resource y10W
DSPLY  Ann  2.00
DSPLY  Max  1.00
DSPLY  Zoe  3.00
DSPLY  2
DSPLY  Max
DSPLY  6.00
::END
::resource y21
/* CRTBNDRPG: PGM */
**free
dcl-enum colors;
  red 'red';
  blue 'blue';
end-enum colors;
dcl-s days varchar(10) dim(7) inz(*LIST : 'Monday' : 'Tuesday'
   : 'Wednesday');
dcl-s choice varchar(10) dim(4) inz(colors);
dcl-s short char(3) dim(*inz) inz(*list:'MON':'TUE':'WED');
dcl-s nums packed(5:2) dim(3) inz(*list : 1.5 : -2);
dcl-s grow int(10) dim(*auto:10) inz(*list:5:6:7);
dcl-s names varchar(20) dim(3) inz('none');
dcl-s dates date dim(2) inz(d'2027-01-05');
dcl-s d date inz(d'2026-05-06');
dcl-s w varchar(20);
dcl-s i int(10);
dsply (days(3) + '/' + days(4) + '/' + choice(2));
dsply (%char(%elem(short)) + short(3));
dsply (%char(nums(2)) + ' ' + %char(nums(3)));
grow(*next) = 8;
dsply (%char(%elem(grow)) + ' ' + %char(grow(4)) + ' ' + %char(grow(1)));
dsply (names(1) + names(3) + %char(dates(2)));
d += %days(3);
names(2) = 'x';
reset d;
reset names;
dsply (%char(d) + names(2));
for-each w in %subarr(days:2:2);
  dsply w;
endfor;
for-each w in %subarr(days:3);
  dsply ('>' + w);
endfor;
proc();
proc();
*inlr = *on;
dcl-proc proc;
  dcl-s loc varchar(5) dim(2) inz(*list:'a':'b');
  dsply (loc(1) + loc(2));
  loc(1) = 'z';
end-proc;
::END
::resource y21W
DSPLY  Wednesday//blue
DSPLY  3WED
DSPLY  -2.00 .00
DSPLY  4 8 5
DSPLY  nonenone2027-01-05
DSPLY  2026-05-06none
DSPLY  Tuesday
DSPLY  Wednesday
DSPLY  >Wednesday
DSPLY  >
DSPLY  >
DSPLY  >
DSPLY  >
DSPLY  ab
DSPLY  ab
::END
::resource y22
/* CRTBNDRPG: PGM */
**free
dcl-s a int(10) dim(2) inz(*list:1:2:3);
*inlr = *on;
::END
::resource y22W
BAD_OPERAND INZ(*LIST) for A has 3 values, and the array 2 elements 6
::END
::resource y23
/* CRTBNDRPG: PGM */
**free
dcl-s n packed(5:2);
n = %sqrt(2);
dsply %char(n);
dsply %char(%sqrt(n));
*inlr = *on;
::END
::resource y23W
NOT_MODELLED %CHAR of %SQRT of a decimal number 9
::END
::resource y24
/* CRTBNDRPG: PGM */
**free
dcl-s a int(10) dim(5);
dcl-s n int(10);
dcl-s k int(10);
for-each n in %subarr(a:1:k);
endfor;
*inlr = *on;
::END
::resource y24W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
::END
::resource y25
/* CRTBNDRPG: PGM */
     D days            S             10A   DIM(3) INZ(*LIST:'Mon':'Tue')
     D len             S              5P 2 DIM(*INZ) INZ(*LIST:1:2:3:4)
     C                   EVAL      *INLR = *ON
     C     days(2)       DSPLY
     C                   EVAL      len(1) = %ELEM(len)
     C     len(1)        DSPLY
::END
::resource y25W
DSPLY  Tue
DSPLY    400
::END
::resource y31
/* CRTBNDRPG: PGM */
     C                   MOVEL(P)  'ABC'         FLD              10
     C                   MOVE      'XY'          FLD
     C     FLD           DSPLY
     C                   CAT       '!':1         FLD
     C     '-':' '       XLATE(P)  'a b'         OUT              10
     C     OUT           DSPLY
     C     'b'           SCAN      OUT           POS               5 0    31
     C                   IF        *IN31
     C     POS           DSPLY
     C                   ENDIF
     C     3             SUBST(P)  'HELLO':2     S3               10
     C     S3            DSPLY
     C     '0123456789'  CHECK     '12A4'        P1                5 0    32
     C     P1            DSPLY
     C                   MOVE      1234567       N7                7 0
     C                   MOVE      N7            A7                7
     C                   MOVEL     '99'          A7
     C     A7            DSPLY
     C                   MOVE      A7            N7
     C     N7            DSPLY
     C                   EVAL      *INLR = *ON
::END
::resource y31W
DSPLY  ABC     XY
DSPLY  a b
DSPLY      3
DSPLY  ELL
DSPLY      3
DSPLY  9934567
DSPLY  9934567
::END
::resource y32
/* CRTBNDRPG: PGM */
     D ARR             S              3  0 DIM(5) CTDATA PERRCD(5)
     D NAM             S              5    DIM(5) ALT(ARR)
     D X               S              5  0
     C                   Z-ADD     1             X
     C     3             LOOKUP    ARR(X)                                 40
     C     X             DSPLY
     C                   XFOOT     ARR           TOT               7 0
     C     TOT           DSPLY
     C                   SORTA     ARR
     C     ARR(1)        DSPLY
     C                   MOVEA     *ZEROS        ARR(4)
     C     ARR(5)        DSPLY
     C                   TESTN                   TXT               3  33
     C                   EVAL      *INLR = *ON
** CTDATA ARR
005A    004B    003C    002D    001E
::END
::resource y32W
DSPLY      3
DSPLY       15
DSPLY    1
DSPLY    0
::END
::resource y33
/* CRTBNDRPG: PGM */
     D DS1             DS
     D  YEAR                   1      4S 0
     D  MON                    5      6S 0
     D  DAY                    7      8S 0
     D  FULL                   1      8S 0
     C                   MOVE      20270105      FULL
     C     YEAR          DSPLY
     C     DAY           DSPLY
     C                   ADD       1             MON
     C     FULL          DSPLY
     C     YEAR          DIV       4             Q                 5 0
     C                   MVR                     RM                5 0
     C     RM            DSPLY
     C     YEAR          CABEQ     2027          SKIP
     C     'no'          DSPLY
     C     SKIP          TAG
     C     3             DO        9             I                 3 0
     C                   ADD       I             SUM               5 0
     C                   ENDDO     3
     C     SUM           DSPLY
     C                   SETON                                        31  LR
     C                   EXSR      SUB
     C                   RETURN
     C     SUB           BEGSR
     C   31'sub'         DSPLY
     C                   ENDSR
::END
::resource y33W
DSPLY  2027
DSPLY   5
DSPLY  20270205
DSPLY      3
DSPLY     18
DSPLY  sub
::END
::resource y36
/* CRTBNDRPG: PGM */
**free
ctl-opt main(start) dftactgrp(*no);
dcl-ds item_t template qualified;
  code char(2) inz('A');
  qty int(10) inz(3);
end-ds;
dcl-proc start;
  dcl-pi *n;
    parm char(5) options(*nopass) const;
  end-pi;
  dcl-s cnt int(10) static;
  dcl-ds item likeds(item_t) inz(*likeds);
  cnt += 1;
  if %parms() < %parmnum(parm);
    dsply 'no parm';
  endif;
  dsply (item.code + %char(item.qty) + %char(cnt));
  item.code = 'B';
  clear item.qty;
  dsply (item.code + %char(item.qty));
  return;
end-proc;
::END
::resource y36W
DSPLY  no parm
DSPLY  A 31
DSPLY  B 0
::END
::resource y37
/* CRTBNDRPG: PGM */
**free
dcl-ds item_t template qualified;
  code char(2) inz('A');
  qty int(10) inz(3);
end-ds;
dcl-ds item likeds(item_t) inz(*likeds);
dcl-s js varchar(200);
dcl-s i int(10);
js = '{"code":"' + %trim(item.code) + '","qty":' + %char(item.qty) + '}';
dsply js;
i = %scan('qty':js);
dsply %char(i);
dsply %subst(js:i:3);
if js <> *blanks and not (i = 0);
  dsply 'ok';
endif;
callp(e) nothing();
dsply %char(%error());
dsply %char(%status());
*inlr = *on;
dcl-proc nothing;
  dcl-s a int(5) dim(2);
  dcl-s k int(5) inz(3);
  a(k) = 1;
end-proc;
::END
::resource y37W
DSPLY  {"code":"A","qty":3}
DSPLY  14
DSPLY  qty
DSPLY  ok
DSPLY  1
DSPLY  202
::END
::resource y38
/* CRTBNDRPG: PGM */
     D A               S              3  0 DIM(4)
     D B               S              3P 0 DIM(6)
     D F               S              3  0
     D i               S              5I 0 INZ(2)
     C                   EVAL      A(1) = 11
     C                   EVAL      A(2) = 22
     C                   EVAL      A(3) = 33
     C                   EVAL      A(4) = 44
     C                   EVAL      B = 9
     C                   MOVEA     A             B(3)
     C     B(1)          DSPLY
     C     B(2)          DSPLY
     C     B(3)          DSPLY
     C     B(6)          DSPLY
     C                   MOVEA(P)  A(3)          B(i)
     C     B(1)          DSPLY
     C     B(2)          DSPLY
     C     B(3)          DSPLY
     C     B(4)          DSPLY
     C     B(6)          DSPLY
     C                   MOVEA     777           B(5)
     C     B(5)          DSPLY
     C                   MOVEA     A(i)          F
     C     F             DSPLY
     C                   MOVEA(P)  111           B
     C     B(1)          DSPLY
     C     B(2)          DSPLY
     C                   EVAL      *INLR = *ON
::END
::resource y38W
DSPLY    9
DSPLY    9
DSPLY   11
DSPLY   44
DSPLY    9
DSPLY   33
DSPLY   44
DSPLY    0
DSPLY    0
DSPLY  777
DSPLY   22
DSPLY  111
DSPLY    0
::END

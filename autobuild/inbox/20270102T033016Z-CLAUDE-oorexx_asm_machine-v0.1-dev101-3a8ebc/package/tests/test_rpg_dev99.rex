/* Since dev99: logical files, INDARA with INDDS, windows; and programs as they are written every day.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "INDARA and INDDS of a printer file",ran("x40"),"x40W"
call is "INDDS without INDARA",ran("x41"),"x41W"
call is "nested structures and a procedure",ran("z2"),"z2W"
call is "%LOOKUP in an array with ASCEND",ran("z3"),"z3W"
call is "everyday functions of text and numbers",ran("z4"),"z4W"
call is "*OMIT, *NOPASS, ON-EXIT",ran("z5"),"z5W"
call is "times and timestamps",ran("z6"),"z6W"
call is "MONITOR and SND-MSG",ran("z7"),"z7W"
call is "logical file: another key",ran("l1"),"l1W"
call is "logical file: two keys, one DESCEND",ran("l2"),"l2W"
call is "logical file: S and S: one of both",ran("l3"),"l3W"
call is "logical file: O, S and ALL; VALUES and RANGE",ran("l4"),"l4W"
call is "logical file: S and a further condition",ran("l5"),"l5W"
call is "logical file: a list of fields, RENAME, UNIQUE, update and write",ran("l6"),"l6W"
call is "logical file: UNIQUE has a say for writes to the physical file",ran("l7"),"l7W"
call is "logical file: another format name without fields",ran("l8"),"l8W"
call is "logical file: the physical file is not here",ran("l9"),"l9W"
call is "logical file: S without a key and without DYNSLT",ran("l10"),"l10W"
call is "logical file: DYNSLT, in the order of arrival",ran("l11"),"l11W"
call is "data queues by QCMDEXC and prototypes of programs",ran("z102"),"z102W"
call is "strlen",ran("z111"),"z111W"
call is "an input specification for a file that is not there",ran("z120"),"z120W"
call is "a prototype in fixed form: *VARSIZE with CONST, an element as a parameter",ran("z112"),"z112W"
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
::resource x40
/* CRTPRTF: RPT */
     A                                      INDARA
     A          R D
     A  50                                 1'on'
     A N50                                 1'off'
     A            N              3  0     10EDTCDE(Z)
     A  51                                  SPACEA(2)
     A N51                                  SPACEA(1)
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer indds(i);
dcl-ds i;
  urgent ind pos(50);
  wide ind pos(51);
  last ind pos(99);
end-ds;
*in50=*on;
n=1;
write d;
urgent=*on;
wide=*on;
n=2;
write d;
n=3;
write d;
*inlr=*on;
::END
::resource x40W
off        1
on         2

on         3
::END
::resource x41
/* CRTPRTF: RPT */
     A          R D
     A  50                                 1'on'
/* CRTBNDRPG: PGM */
**free
dcl-f rpt printer indds(i);
dcl-ds i;
  urgent ind pos(50);
end-ds;
write d;
*inlr=*on;
::END
::resource x41W
BAD_OPERAND INDDS(I) for RPT, whose DDS has no INDARA 13
::END
::resource z2
/* CRTBNDRPG: PGM */
**free
dcl-ds head_t qualified template;
  number char(7);
  issued date(*iso);
end-ds;
dcl-ds invoice qualified;
  header likeds(head_t);
  numLines int(5) inz(0);
  dcl-ds lines dim(5);
    descr varchar(20);
    amount packed(7:2);
  end-ds;
end-ds;
dcl-s ix int(5);
dcl-s total like(invoice.lines.amount);
invoice.header.number = 'INV0001';
invoice.header.issued = d'2026-12-31';
add('Bolts':12.5);
add('Nuts':7.25);
for ix = 1 to invoice.numLines;
  total += invoice.lines(ix).amount;
  dsply (invoice.lines(ix).descr + ' ' + %char(invoice.lines(ix).amount));
endfor;
dsply (invoice.header.number + ' ' + %char(invoice.header.issued:*usa) + ' ' + %editc(total:'1'));
*inlr = *on;

dcl-proc add;
  dcl-pi *n;
    descr varchar(20) const;
    amount packed(7:2) value;
  end-pi;
  invoice.numLines += 1;
  invoice.lines(invoice.numLines).descr = descr;
  invoice.lines(invoice.numLines).amount = amount;
end-proc;
::END
::resource z2W
DSPLY  Bolts 12.50
DSPLY  Nuts 7.25
DSPLY  INV0001 12/31/2026     19.75
::END
::resource z3
/* CRTBNDRPG: PGM */
**free
dcl-s a char(5) dim(5) ascend;
dcl-s ix int(10);
a(1)='apple';
a(2)='berry';
a(3)='fig';
a(4)='kiwi';
a(5)='plum';
ix = %lookuple('grape':a);
dsply %char(ix);
ix = %lookup('fig':a:2:2);
dsply %char(ix);
*inlr=*on;
::END
::resource z3W
DSPLY  3
DSPLY  3
::END
::resource z4
/* CRTBNDRPG: PGM */
**free
dcl-s s1 varchar(30) inz('  left and right  ');
dcl-s n1 packed(7:3) inz(1234.567);
dsply ('[' + %triml(s1) + ']');
dsply ('[' + %trimr(s1) + ']');
dsply ('[' + %trim('**x**':'*') + ']');
dsply %char(%int(n1));
dsply %char(%inth(n1));
dsply %char(%dech(n1:6:1));
dsply %editw(1234567:'   -    ');
dsply %editc(%dec(20270101:8:0):'Y');
dsply %char(%len(s1));
dsply %char(%checkr(' ':s1));
dsply %replace('XX':'abcdef':3:2);
dsply %upper('straight');
dsply %char(%dec('12.50':7:2));
dsply %char(%bitand(12:10));
dsply %char(%int('42') + 1);
*inlr=*on;
::END
::resource z4W
DSPLY  [left and right              ]
DSPLY  [  left and right]
DSPLY  [x]
DSPLY  1234
DSPLY  1235
DSPLY  1234.6
DSPLY  123-4567
DSPLY  20/27/0101
DSPLY  18
DSPLY  16
DSPLY  abXXef
DSPLY  STRAIGHT
DSPLY  12.50
DSPLY  8
DSPLY  43
::END
::resource z5
/* CRTBNDRPG: PGM */
**free
dcl-pr sub1 extproc(*dclcase);
  p1 int(10) const;
  p2 int(10) const options(*nopass:*omit);
end-pr;
sub1(1);
sub1(1:*omit);
sub1(1:5);
*inlr=*on;
dcl-proc sub1;
  dcl-pi *n;
    p1 int(10) const;
    p2 int(10) const options(*nopass:*omit);
  end-pi;
  select;
    when not %passed(p2) and %parms < 2;
      dsply 'not passed';
    when %omitted(p2);
      dsply 'omitted';
    other;
      dsply %char(p1+p2);
  endsl;
  on-exit;
    dsply 'bye';
end-proc;
::END
::resource z5W
DSPLY  not passed
DSPLY  bye
DSPLY  omitted
DSPLY  bye
DSPLY  6
DSPLY  bye
::END
::resource z6
/* CRTBNDRPG: PGM */
**free
dcl-s t time inz(t'10.20.30');
dcl-s ts timestamp inz(z'2026-12-31-23.59.58.000000');
t += %minutes(45);
dsply %char(t);
dsply %char(t:*usa);
ts += %seconds(3);
dsply %char(ts);
dsply %char(%date(ts));
dsply %char(%time(ts));
dsply %char(%diff(ts:z'2026-12-31-00.00.00.000000':*hours));
dsply %char(%subdt(%date(ts):*years));
dsply %char(d'2028-02-29' + %years(1));
dsply %char(%days(3) + d'2026-12-30');
if %date(ts) > d'2026-12-31';
  dsply 'new year';
endif;
*inlr=*on;
::END
::resource z6W
DSPLY  11.05.30
DSPLY  11:05 AM
DSPLY  2027-01-01-00.00.01.000000
DSPLY  2027-01-01
DSPLY  00.00.01
DSPLY  24
DSPLY  2027
DSPLY  2029-02-28
DSPLY  2027-01-02
DSPLY  new year
::END
::resource z7
/* CRTBNDRPG: PGM */
**free
dcl-s n packed(5:0);
dcl-s c char(5) inz('12x');
monitor;
  n = %dec(c:5:0);
on-error 105;
  dsply 'not a number';
endmon;
monitor;
  n = 99999;
  n += 1;
on-error *program;
  dsply ('status ' + %char(%status));
endmon;
monitor;
  n = 5 / (n - n);
on-error;
  dsply ('other ' + %char(%status));
endmon;
snd-msg 'hello';
dsply 'end';
*inlr=*on;
::END
::resource z7W
DSPLY  not a number
DSPLY  status 103
DSPLY  other 102
hello
DSPLY  end
::END
::resource l1
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A          R CUSTR                     PFILE(CUST)
     A          K NAME
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*output) usropn;
dcl-f custl keyed usropn rename(custr:lr);
open cust;
cno=1;
name='Zoe';
city='GLA';
bal=10.5;
write custr;
cno=2;
name='Ann';
city='EDI';
bal=-3;
write custr;
cno=3;
name='Max';
city='GLA';
bal=200;
write custr;
cno=4;
name='Bob';
city='PAI';
bal=0;
write custr;
cno=5;
name='Cat';
city='EDI';
bal=99.99;
write custr;
close cust;
open custl;
setll *loval custl;
read custl;
dow not %eof(custl);
dsply (%char(cno)+' '+%trim(name)+' '+city+' '+%char(bal));
read custl;
enddo;
*inlr=*on;
::END
::resource l1W
DSPLY  2 Ann EDI -3.00
DSPLY  4 Bob PAI .00
DSPLY  5 Cat EDI 99.99
DSPLY  3 Max GLA 200.00
DSPLY  1 Zoe GLA 10.50
::END
::resource l2
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A          R CUSTR                     PFILE(CUST)
     A          K CITY
     A          K BAL                       DESCEND
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*output) usropn;
dcl-f custl keyed usropn rename(custr:lr);
open cust;
cno=1;
name='Zoe';
city='GLA';
bal=10.5;
write custr;
cno=2;
name='Ann';
city='EDI';
bal=-3;
write custr;
cno=3;
name='Max';
city='GLA';
bal=200;
write custr;
cno=4;
name='Bob';
city='PAI';
bal=0;
write custr;
cno=5;
name='Cat';
city='EDI';
bal=99.99;
write custr;
close cust;
open custl;
setll *loval custl;
read custl;
dow not %eof(custl);
dsply (%char(cno)+' '+%trim(name)+' '+city+' '+%char(bal));
read custl;
enddo;
*inlr=*on;
::END
::resource l2W
DSPLY  5 Cat EDI 99.99
DSPLY  2 Ann EDI -3.00
DSPLY  3 Max GLA 200.00
DSPLY  1 Zoe GLA 10.50
DSPLY  4 Bob PAI .00
::END
::resource l3
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A          R CUSTR                     PFILE(CUST)
     A          K NAME
     A          S CITY                      COMP(EQ 'GLA')
     A          S BAL                       COMP(LT 0)
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*output) usropn;
dcl-f custl keyed usropn rename(custr:lr);
open cust;
cno=1;
name='Zoe';
city='GLA';
bal=10.5;
write custr;
cno=2;
name='Ann';
city='EDI';
bal=-3;
write custr;
cno=3;
name='Max';
city='GLA';
bal=200;
write custr;
cno=4;
name='Bob';
city='PAI';
bal=0;
write custr;
cno=5;
name='Cat';
city='EDI';
bal=99.99;
write custr;
close cust;
open custl;
setll *loval custl;
read custl;
dow not %eof(custl);
dsply (%char(cno)+' '+%trim(name)+' '+city+' '+%char(bal));
read custl;
enddo;
*inlr=*on;
::END
::resource l3W
DSPLY  2 Ann EDI -3.00
DSPLY  3 Max GLA 200.00
DSPLY  1 Zoe GLA 10.50
::END
::resource l4
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A          R CUSTR                     PFILE(CUST)
     A          K CNO
     A          O CITY                      VALUES('GLA' 'PAI')
     A          S BAL                       RANGE(-5 50)
     A          O                           ALL
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*output) usropn;
dcl-f custl keyed usropn rename(custr:lr);
open cust;
cno=1;
name='Zoe';
city='GLA';
bal=10.5;
write custr;
cno=2;
name='Ann';
city='EDI';
bal=-3;
write custr;
cno=3;
name='Max';
city='GLA';
bal=200;
write custr;
cno=4;
name='Bob';
city='PAI';
bal=0;
write custr;
cno=5;
name='Cat';
city='EDI';
bal=99.99;
write custr;
close cust;
open custl;
setll *loval custl;
read custl;
dow not %eof(custl);
dsply (%char(cno)+' '+%trim(name)+' '+city+' '+%char(bal));
read custl;
enddo;
*inlr=*on;
::END
::resource l4W
DSPLY  2 Ann EDI -3.00
::END
::resource l5
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A          R CUSTR                     PFILE(CUST)
     A          K CNO
     A          S CITY                      CMP(EQ 'EDI')
     A            BAL                       CMP(GT 0)
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*output) usropn;
dcl-f custl keyed usropn rename(custr:lr);
open cust;
cno=1;
name='Zoe';
city='GLA';
bal=10.5;
write custr;
cno=2;
name='Ann';
city='EDI';
bal=-3;
write custr;
cno=3;
name='Max';
city='GLA';
bal=200;
write custr;
cno=4;
name='Bob';
city='PAI';
bal=0;
write custr;
cno=5;
name='Cat';
city='EDI';
bal=99.99;
write custr;
close cust;
open custl;
setll *loval custl;
read custl;
dow not %eof(custl);
dsply (%char(cno)+' '+%trim(name)+' '+city+' '+%char(bal));
read custl;
enddo;
*inlr=*on;
::END
::resource l5W
DSPLY  5 Cat EDI 99.99
::END
::resource l6
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A                                      UNIQUE
     A          R LR                        PFILE(CUST)
     A            TOWN                      RENAME(CITY)
     A            CNO
     A          K TOWN
     A          K CNO
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*update:*output) keyed;
dcl-f custl keyed usage(*update:*output);
cno=1;
name='Zoe';
city='GLA';
bal=10.5;
write custr;
cno=2;
name='Ann';
city='EDI';
bal=-3;
write custr;
cno=3;
name='Max';
city='GLA';
bal=200;
write custr;
cno=4;
name='Bob';
city='PAI';
bal=0;
write custr;
cno=5;
name='Cat';
city='EDI';
bal=99.99;
write custr;
chain ('EDI':5) custl;
dsply (%char(%found(custl))+town+%char(cno));
town='ABE';
update lr;
cno=5;
chain cno custr;
dsply (city+name+%char(bal));
cno=9;
town='NEW';
write lr;
chain 9 custr;
dsply (city+'['+name+']'+%char(bal));
setll *loval custl;
read custl;
dow not %eof(custl);
dsply (town+%char(cno));
read custl;
enddo;
*inlr=*on;
::END
::resource l6W
DSPLY  1EDI5
DSPLY  ABECat       99.99
DSPLY  NEW[          ].00
DSPLY  ABE5
DSPLY  EDI2
DSPLY  GLA1
DSPLY  GLA3
DSPLY  NEW9
DSPLY  PAI4
::END
::resource l7
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A                                      UNIQUE
     A          R CUSTR                     PFILE(CUST)
     A          K NAME
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*output);
cno=1;
name='A';
write custr;
cno=2;
write(e) custr;
dsply (%char(%error())+' '+%char(%status));
*inlr=*on;
::END
::resource l7W
DSPLY  1 1021
::END
::resource l8
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A          R OTHER                     PFILE(CUST)
     A          K NAME
/* CRTBNDRPG: PGM */
**free
dcl-f custl;
*inlr=*on;
::END
::resource l8W
BAD_OPERAND the format OTHER of CUSTL has no fields, and the format of CUST is CUSTR 13
::END
::resource l9
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A          R CUSTR                     PFILE(NONE)
     A          K NAME
/* CRTBNDRPG: PGM */
**free
dcl-f custl;
*inlr=*on;
::END
::resource l9W
UNDEFINED_LABEL the physical file NONE of CUSTL is not here 12
::END
::resource l10
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A          R CUSTR                     PFILE(CUST)
     A          S CITY                      CMP(EQ 'EDI')
/* CRTBNDRPG: PGM */
**free
dcl-f custl;
*inlr=*on;
::END
::resource l10W
BAD_DIRECTIVE CUSTL has select or omit fields, no key field and no DYNSLT 12
::END
::resource l11
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10
     A            CITY           3
     A            BAL            7P 2
     A          K CNO
/* CRTLF: CUSTL */
     A                                      DYNSLT
     A          R CUSTR                     PFILE(CUST)
     A          O CITY                      CMP(EQ 'EDI')
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*output);
dcl-f custl rename(custr:lr);
cno=1;
name='Zoe';
city='GLA';
bal=10.5;
write custr;
cno=2;
name='Ann';
city='EDI';
bal=-3;
write custr;
cno=3;
name='Max';
city='GLA';
bal=200;
write custr;
cno=4;
name='Bob';
city='PAI';
bal=0;
write custr;
cno=5;
name='Cat';
city='EDI';
bal=99.99;
write custr;
read custl;
dow not %eof(custl);
dsply name;
read custl;
enddo;
*inlr=*on;
::END
::resource l11W
DSPLY  Zoe
DSPLY  Max
DSPLY  Bob
::END
::resource z102
/* CRTBNDRPG: PGM */
**free
dcl-pr sndq extpgm('QSNDDTAQ');
  q char(10) const;
  lib char(10) const;
  len packed(5:0) const;
  data char(50) const;
end-pr;
dcl-pr rcvq extpgm('QRCVDTAQ');
  q char(10) const;
  lib char(10) const;
  len packed(5:0);
  data char(50);
  wait packed(5:0) const;
end-pr;
dcl-pr qcmdexc extpgm('QCMDEXC');
  cmd char(200) const options(*varsize);
  len packed(15:5) const;
end-pr;
dcl-s n packed(5:0);
dcl-s d char(50);
dcl-s c varchar(200);
c='CRTDTAQ DTAQ(QTEMP/WORKQ) MAXLEN(50)';
qcmdexc(c:%len(c));
sndq('WORKQ':'QTEMP':5:'Hello');
rcvq('WORKQ':'QTEMP':n:d:0);
dsply (%char(n)+%trim(d));
rcvq('WORKQ':'QTEMP':n:d:0);
dsply %char(n);
*inlr=*on;
::END
::resource z102W
DSPLY  5Hello
DSPLY  0
::END
::resource z111
/* CRTBNDRPG: PGM */
**free
dcl-pr strlen uns(10) extproc('strlen');
  s pointer value options(*string);
end-pr;
dcl-s b char(10);
dsply %char(strlen('hello'));
%str(%addr(b):10)='abc';
dsply %char(strlen(%addr(b)));
*inlr=*on;
::END
::resource z111W
DSPLY  5
DSPLY  3
::END
::resource z120
/* CRTBNDRPG: PGM */
     FQSYSPRT   O    F  132        PRINTER
     IOTHER     NS  01
     C                   EVAL      *INLR = *ON
::END
::resource z120W
UNDEFINED_LABEL OTHER in columns 7 to 16 of an input specification is no file and no record format of this program 6
::END
::resource z112
/* CRTBNDRPG: PGM */
     D sub             PR                  EXTPGM('OTHER')
     D  txt                         200A   CONST OPTIONS(*VARSIZE)
     D  len                          15P 5 CONST
     D  n                             5I 0
     D a               S              5I 0 DIM(3) INZ(4)
     D c               S            200A   VARYING
     C                   EVAL      c = 'Hello'
     C                   CALLP     sub(c : %LEN(c) : a(2))
     C                   CALLP     sub(c + ' you' : 9 : a(3))
     C     a(2)          DSPLY
     C     a(3)          DSPLY
     C                   EVAL      *INLR = *ON
/* CRTBNDRPG: OTHER */
**free
dcl-pi *n;
  txt char(200);
  len packed(15:5);
  n int(5);
end-pi;
dsply %subst(txt:1:%int(len));
n = n + %int(len);
*inlr = *on;
::END
::resource z112W
DSPLY  Hello
DSPLY  Hello you
DSPLY      9
DSPLY     13
::END

/* Since dev108: strings of more than 32,767 characters, SORTA in one step, the call stack counter, %ADDR of an omitted parameter, LIKE with a length.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "arrays of structures of 218,400 bytes, a structure of 60,014, arrays of 10,000 elements",ran("c0"),"c0W"
call is "the call stack counter counts the entry procedure and every procedure",ran("c1"),"c1W"
call is "types, edit codes, rounding",ran("c2"),"c2W"
call is "output specifications with an element of an array of structures",ran("c3"),"c3W"
call is "a tree in an array, recursion, ON-EXIT",ran("c4"),"c4W"
call is "dates, times and timestamps",ran("c5"),"c5W"
call is "tables, and the older operations",ran("c6"),"c6W"
call is "long strings: length, search, replace, the bytes of the length",ran("c7"),"c7W"
call is "%ADDR of an omitted parameter is *NULL",ran("c8"),"c8W"
call is "LIKE with a longer and a shorter length",ran("c9"),"c9W"
call is "VARYING(2) with more than 65,535 characters",ran("c10"),"c10W"
call is "%SCANRPL: parts that touch, a part of the source, nothing found",ran("c11"),"c11W"
call is "a longer call of a procedure of a module, with parameters to omit",ran("c12"),"c12W"
call is "SORTA in one step: signs, descending, equal keys, a part",ran("c13"),"c13W"
say passed "passed," failed "failed"; exit failed>0
same: if arg(2)==arg(3) then passed=passed+1; else do; failed=failed+1; say "FAILED" arg(1); say "   got " arg(2); say "   want" arg(3); end; return
is:
  a=arg(2); w=.resources[arg(3)~upper]; ok=(a~items=w~items); if ok then do i=1 to w~items; if a[i]\==w[i] then ok=.false; end
  if ok then passed=passed+1; else do; failed=failed+1; say "FAILED" arg(1); do l over a; say "   got  |"l"|"; end; do l over w; say "   want |"l"|"; end; end; return
ran: procedure
  signal on syntax name off; nl="0A"x; src=.resources[arg(1)~upper]~makeString("L",nl)
  m=.AsmMachines~build("ibm-cl","PGM"nl"CALL PGM"nl"ENDPGM"nl||src,"ENTER"nl"ENTER"nl); m~environment~clock=.Fixed~new; m~run(900000); o=""
  if m~fault\==.nil then o=m~fault~code m~fault~message||nl
  return lined(o||m~environment~output)
off: f=faultFrom(condition("O")); if f==.nil then return lined("ERROR" condition("O")~message); return lined(f~code f~message f~line)
lined: procedure
  a=arg(1)~strip("T","0A"x)~changestr("0C"x,"<FF>")~makearray("0A"x); do i=1 to a~items; a[i]=a[i]~strip("T"); end; return a
::class Fixed
::method now
  return "20270101102030"
::requires "AsmMachines.cls"
::resource c0
/* CRTBNDRPG: PGM */
**free
dcl-ds item_t qualified template;
  id int(10);
  name varchar(40);
  note char(500);
end-ds;
dcl-ds items likeds(item_t) dim(400) inz;
dcl-ds page qualified;
  head char(10) inz('head');
  lines char(200) dim(300) inz(*all'ab');
  foot char(4) inz('foot');
end-ds;
dcl-s numbers packed(9:0) dim(10000) inz(3);
dcl-s texts varchar(100) dim(500) inz('t');
dcl-s i int(10);
dcl-s whole char(60000);
for i = 1 to 400 by 57;
  items(i).id = 400 - i;
  items(i).name = 'item' + %char(i);
endfor;
dsply (items(58).name + ' ' + %char(%size(items)) + ' ' + %char(%size(items : *all)));
page.lines(299) = 'near the end';
dsply (page.head + %trim(page.lines(299)) + %subst(page.lines(300) : 197) + page.foot + %char(%size(page)));
numbers(10000) = 5;
dsply %char(%xfoot(numbers));
texts(499) = 'x';
dsply (texts(500) + texts(499) + %char(%lookup('x' : texts)));
whole = *all'0123456789';
dsply %subst(whole : 59991);
sorta items(*).id;
dsply (%char(items(400).id) + items(400).name);
dsply (%char(%lookup(57 : items(*).id)) + ' ' + %char(%lookup(399 : items(*).id)));
show(items);
fill(whole);
dsply %subst(whole : 1 : 10);
clear items;
dsply ('[' + items(400).name + ']' + %char(items(1).id));
return;
dcl-proc show;
  dcl-pi *n;
    t likeds(item_t) dim(400) const;
  end-pi;
  dcl-ds my likeds(item_t) dim(400);
  my = t;
  dsply (my(399).name + '.');
end-proc;
dcl-proc fill;
  dcl-pi *n;
    w char(60000);
  end-pi;
  dcl-s deep char(50000);
  deep = 'deep' + w;
  w = deep;
end-proc;
::END
::resource c0W
DSPLY  item58 546 218400
DSPLY  head      near the endababfoot60014
DSPLY  30002
DSPLY  tx499
DSPLY  0123456789
DSPLY  399item1
DSPLY  394 400
DSPLY  item58.
DSPLY  deep012345
DSPLY  []0
::END
::resource c1
/* CRTBNDRPG: PGM */
**free
dcl-pr inner extpgm('INNER');
  w int(10) const;
end-pr;
dcl-pr QMHRCVPM extpgm('QMHRCVPM');
  r char(200) options(*varsize);
  l int(10) const;
  f char(8) const;
  entry char(10) const;
  count int(10) const;
  type char(10) const;
  key char(4) const;
  wait int(10) const;
  act char(10) const;
  err int(10) const;
end-pr;
dcl-s r char(200);
dcl-s i int(5);
for i = 1 to 10;
  monitor;
    inner(i);
  on-error;
    dsply ('error ' + %char(i));
  endmon;
  dow 1 = 1;
    QMHRCVPM(r : 200 : 'RCVM0100' : '*' : 0 : '*ANY' : *blanks : 0 : '*REMOVE' : 0);
    if %subst(r:5:4) = x'00000000';
      leave;
    endif;
    dsply (%char(i) + ' got ' + %subst(r : 49 : 20));
    clear r;
  enddo;
endfor;
return;
/* CRTBNDRPG: INNER */
**free
ctl-opt actgrp(*new);
dcl-pi *n;
  w int(10) const;
end-pi;
dcl-pr QMHSNDPM extpgm('QMHSNDPM');
  id char(7) const;
  file char(20) const;
  data char(100) const options(*varsize);
  len int(10) const;
  type char(10) const;
  entry char(10) const;
  count int(10) const;
  key char(4);
  err int(10) const;
end-pr;
dcl-s key char(4);
select;
  when w = 1;
    send('*' : 1);
  when w = 2;
    QMHSNDPM(' ' : ' ' : 'main 2' : 6 : '*INFO' : '*' : 2 : key : 0);
  when w = 3;
    send('*' : 3);
  when w = 4;
    send('*PGMBDY' : 1);
  when w = 5;
    send('*CTLBDY' : 1);
  when w = 6;
    deeper();
  when w = 7;
    send('*' : 4);
  when w = 8;
    QMHSNDPM('CPF9898' : 'QCPFMSG   *LIBL' : 'bad' : 3 : '*ESCAPE' : '*' : 2 : key : 0);
  when w = 9;
    QMHSNDPM('CPF9898' : 'QCPFMSG   *LIBL' : 'bad' : 3 : '*ESCAPE' : '*' : 1 : key : 0);
  other;
    QMHSNDPM(' ' : ' ' : 'main 1' : 6 : '*INFO' : '*' : 1 : key : 0);
endsl;
return;
dcl-proc deeper;
  send('*' : 4);
end-proc;
dcl-proc send;
  dcl-pi *n;
    e char(10) const;
    n int(10) const;
  end-pi;
  dcl-s t char(20);
  t = 'proc ' + %trim(e) + ' ' + %char(n);
  QMHSNDPM(' ' : ' ' : t : 20 : '*INFO' : e : n : key : 0);
end-proc;
::END
::resource c1W
proc * 1
main 2
DSPLY  2 got main 2
proc * 3
DSPLY  3 got proc * 3
proc *PGMBDY 1
DSPLY  4 got proc *PGMBDY 1
proc *CTLBDY 1
DSPLY  5 got proc *CTLBDY 1
proc * 4
DSPLY  6 got proc * 4
DSPLY  error 7
DSPLY  error 8
DSPLY  error 9
main 1
::END
::resource c2
/* CRTBNDRPG: PGM */
**free
dcl-ds inv qualified;
  no char(8) inz('INV00042');
  pre char(3) overlay(no);
  seq zoned(5:0) overlay(no:4);
  total packed(9:2) inz(1234.56);
  rate packed(5:4) inz(.0825);
  parts likeds(p_t) dim(2) inz(*likeds);
end-ds;
dcl-ds p_t qualified template;
  sku varchar(8) inz('none');
  qty int(10) inz(1);
  ok ind inz(*on);
end-ds;
dcl-s tax packed(9:2);
dcl-s c varchar(50);
dcl-s d packed(15:5);
dcl-s z zoned(7:2) inz(-12.5);
dcl-s h char(4);
inv.seq += 1;
dsply inv.no;
eval(h) tax = inv.total * inv.rate;
dsply %char(tax);
tax = inv.total * inv.rate;
dsply %char(tax);
c = %editw(%dec(inv.total * 100 : 9 : 0) : '$  ,   ,  0.  ');
dsply c;
c = %editc(z : 'P') + '|' + %editc(z : '3') + '|' + %editc(z : 'X') + '|' + %editc(z : 'N') + '|' + %editc(z : 'A');
dsply c;
c = %editc(1234567.891 : 'J' : *cursym) + '|' + %editc(0 : 'K') + '|' + %editc(5 : 'J' : *astfill);
dsply c;
d = 10 / 3;
dsply %char(d);
d = %decH(10 / 3 : 15 : 3);
dsply %char(d);
dsply %char(%inth(-2.5));
dsply %char(%int(-2.9));
dsply (inv.parts(2).sku + %char(inv.parts(1).qty) + inv.parts(1).ok);
h = %char(%len(inv.parts(2).sku));
dsply h;
c = '  a  b ';
dsply ('[' + %trim(c) + '][' + %trimr(c) + '][' + %triml(c) + ']');
monitor;
  d = %dec('12x' : 9 : 2);
on-error 105;
  dsply 'no number';
endmon;
dsply %char(%dec(' 1234.5- ' : 9 : 2));
dsply %char(%float('1.5E2'));
dsply %char(%uns('42') - 50);
dsply %xlate('abc' : 'xyz' : 'cabbage' : 3);
return;
::END
::resource c2W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
DSPLY  INV00043
DSPLY  101.85
DSPLY  101.85
DSPLY  $     1,234.56
DSPLY     -12.50|   12.50|000125}|    -12.50|    12.50CR
DSPLY  $1,234,567.891 |  |5
DSPLY  3.33333
DSPLY  3.33300
DSPLY  -3
DSPLY  -2
DSPLY  none11
DSPLY  4
DSPLY  [a  b][  a  b][a  b
DSPLY  no number
DSPLY  -1234.50
DSPLY  +1.500000000000000E+002
::END
::resource c3
/* CRTBNDRPG: PGM */
     FQPRINT    O    F  132        PRINTER OFLIND(*INOF)
     D rows            ds                  qualified dim(3)
     D  desc                         15a
     D  qty                           5p 0
     D  price                         7p 2
     D i               s              5i 0
     D ext             s              9p 2
     D sum             s             11p 2
     D pct             s              5p 2
     C                   eval      rows(1).desc = 'Hammer'
     C                   eval      rows(1).qty = 12
     C                   eval      rows(1).price = 9.95
     C                   eval      rows(2).desc = 'Saw'
     C                   eval      rows(2).qty = 0
     C                   eval      rows(2).price = 20
     C                   eval      rows(3).desc = 'Returned'
     C                   eval      rows(3).qty = -3
     C                   eval      rows(3).price = 1.5
     C                   except    head
     C                   for       i = 1 to 3
     C                   eval      ext = rows(i).qty * rows(i).price
     C                   eval      sum += ext
     C                   except    line
     C                   endfor
     C                   eval(h)   pct = ext / sum * 100
     C                   except    foot
     C                   eval      *inlr = *on
     OQPRINT    E            head           1  2
     O                                           10 'ITEM'
     O                                           24 'QTY'
     O                                           36 'AMOUNT'
     O          E            line           1
     O                       ext           J     38
     O          E            foot        1  1
     O                                           10 'TOTAL'
     O                       sum           J     38 '$'
     O                       pct           N     48
     O                                           50 '%'
::END
::resource c3W

      ITEM           QTY      AMOUNT
                               119.40
                                  .00
                                 4.50-

     TOTAL                    $114.90      -3.92 %
::END
::resource c4
/* CRTBNDRPG: PGM */
**free
ctl-opt dftactgrp(*no) actgrp(*new) main(run) option(*srcstmt:*nodebugio);
dcl-c MAX 5;
dcl-ds node_t qualified template;
  left int(10);
  right int(10);
  key varchar(10);
  cnt int(10);
end-ds;
dcl-ds tree likeds(node_t) dim(20) inz;
dcl-s used int(10);
dcl-enum size qualified;
  small 1;
  medium 2;
  large 3;
end-enum;

dcl-proc run;
  dcl-pi *n;
  end-pi;
  dcl-s words varchar(10) dim(8);
  dcl-s w varchar(10);
  dcl-s i int(5);
  dcl-s root int(10);
  words = %list('pear' : 'fig' : 'apple' : 'fig' : 'plum' : 'date' : 'apple' : 'fig');
  for-each w in words;
    root = insert(root : w);
  endfor;
  walk(root);
  dsply ('depth ' + %char(depth(root)));
  dsply ('max ' + %char(%max(3 : MAX : size.large)) + ' min ' + %char(%min(3 : 2.5)));
  select;
    when used > 4 and not (used < 2 or used = 3);
      dsply ('used ' + %char(used));
    other;
      dsply 'other';
  endsl;
  select used;
    when-in %range(1 : 4);
      dsply 'few';
    when-is 5;
      dsply 'five';
    other;
      dsply 'many';
  endsl;
  for i = MAX downto 1 by 2;
    if i = 3;
      iter;
    endif;
    dsply ('i' + %char(i));
  endfor;
  if 'fig' in %list('kiwi' : 'fig');
    dsply 'in';
  endif;
  on-exit;
    dsply 'bye';
end-proc;

dcl-proc insert;
  dcl-pi *n int(10);
    at int(10) value;
    key varchar(10) const;
  end-pi;
  if at = 0;
    used += 1;
    tree(used).key = key;
    tree(used).cnt = 1;
    return used;
  endif;
  if key = tree(at).key;
    tree(at).cnt += 1;
  elseif key < tree(at).key;
    tree(at).left = insert(tree(at).left : key);
  else;
    tree(at).right = insert(tree(at).right : key);
  endif;
  return at;
end-proc insert;

dcl-proc walk;
  dcl-pi *n;
    at int(10) value;
  end-pi;
  if at = 0;
    return;
  endif;
  walk(tree(at).left);
  dsply (tree(at).key + ' ' + %char(tree(at).cnt));
  walk(tree(at).right);
end-proc;

dcl-proc depth;
  dcl-pi *n int(10);
    at int(10) value;
  end-pi;
  return 0 + %max(0 : 0);
end-proc;
::END
::resource c4W
DSPLY  apple 2
DSPLY  date 1
DSPLY  fig 3
DSPLY  pear 1
DSPLY  plum 1
DSPLY  depth 0
DSPLY  max 5 min 2.5
DSPLY  used 5
DSPLY  five
DSPLY  i5
DSPLY  i1
DSPLY  in
DSPLY  bye
::END
::resource c5
/* CRTBNDRPG: PGM */
**free
dcl-s d date inz(d'2024-02-29');
dcl-s t time inz(t'23.59.30');
dcl-s z timestamp inz(z'2024-12-31-23.59.59.999999');
dcl-s n int(10);
dcl-s a char(10);
dcl-s num zoned(8:0);
dcl-s v varchar(40);
d += %years(1);
dsply %char(d : *eur);
d = d'2024-01-31' + %months(1);
dsply %char(d : *usa);
t += %seconds(45);
dsply %char(t : *usa);
z += %mseconds(1);
dsply %char(z);
n = %diff(d'2024-03-01' : d'2023-03-01' : *days);
dsply %char(n);
n = %diff(d'2024-02-28' : d'2023-02-28' : *months);
dsply %char(n);
dsply %char(%subdt(z : *years));
num = %dec(d : *iso);
dsply %char(num);
d = %date(num : *iso) - %days(1);
dsply %char(d : *mdy-);
d = %date('12/25/24' : *mdy);
dsply %char(d : *jul);
test(de) *iso '2024-13-01';
if %error;
  dsply 'bad date';
endif;
test(e) d;
a = %char(d : *cymd0);
dsply a;
v = %char(%timestamp('20240102030405' : *iso0));
dsply v;
if %date('2024-05-05') > d'2024-05-04' and %time('10.00.00') < t'11.00.00';
  dsply 'compare';
endif;
z = d'2024-06-07' + t'08.09.10';
dsply %char(z);
dsply %char(%timestamp(d'2024-06-07'));
dsply %char(%date(z)) ;
dsply %char(%time(z));
monitor;
  d = d'9999-12-31' + %days(1);
on-error 112 : 113;
  dsply ('status ' + %char(%status));
endmon;
return;
::END
::resource c5W
DSPLY  28.02.2025
DSPLY  02/29/2024
DSPLY  12:00 AM
DSPLY  2025-01-01-00.00.00.000000
DSPLY  366
DSPLY  12
DSPLY  2025
DSPLY  20240229
DSPLY  02-28-24
DSPLY  24/360
DSPLY  bad date
DSPLY  1241225
DSPLY  2024-01-02-03.04.05.000000
DSPLY  compare
DSPLY  2024-06-07-08.09.10.000000
DSPLY  2024-06-07-00.00.00.000000
DSPLY  2024-06-07
DSPLY  08.09.10
DSPLY  status 113
::END
::resource c6
/* CRTBNDRPG: PGM */
     H DEBUG DATEDIT(*DMY/)
     FQSYSPRT   O    F  132        PRINTER
     D TABCOD          S              2A   DIM(4) CTDATA PERRCD(2)
     D TABNAM          S             10A   DIM(4) ALT(TABCOD)
     D ARR             S              3S 0 DIM(6) CTDATA PERRCD(6) ASCEND
     D MSG             S             30A   DIM(2) CTDATA PERRCD(1)
     D X               S              3P 0
     D COD             S              2A   INZ('NL')
     D WORK            DS                  INZ
     D  W1                     1      4  0
     D  W2                     5      8  0
     D  WALL                   1      8  0
     D STR             S             20A   INZ('One,Two,,Four')
     D P               S              3P 0
     D Q               S              3P 0
     D BY              S              1A   INZ(X'40')
     C     COD           LOOKUP    TABCOD        TABNAM                   50
     C   50              DSPLY                   TABNAM
     C                   Z-ADD     1             X
     C     35            LOOKUP    ARR(X)                                 50
     C     X             DSPLY
     C                   MOVEL     '1234'        WALL
     C                   MOVE      '5678'        WALL
     C                   ADD       W1            W2
     C     W2            DSPLY
     C     W1            DIV       7             X
     C                   MVR                     P
     C     P             DSPLY
     C                   Z-ADD     1             P
     C                   DOU       Q = 0
     C     ','           SCAN      STR:P         Q
     C                   IF        Q > 0
     C     Q             DSPLY
     C     Q             ADD       1             P
     C                   ENDIF
     C                   ENDDO
     C                   XFOOT     ARR           WALL
     C     WALL          DSPLY
     C                   Z-ADD     999           ARR(5)
     C     MSG(2)        DSPLY
     C     'ABC'         CAT(P)    'DEF':2       STR
     C     STR           DSPLY
     C     2             SUBST     STR:4         COD
     C     COD           DSPLY
     C     'AB':'ab'     XLATE     'ABBA'        COD
     C                   BITON     '7'           BY
     C                   TESTN                   STR                  51
     C                   SETON                                        LR
     C                   MOVE      *ON           *IN90
     C   90              DSPLY                   BY
     C     DONE          TAG
     C                   RETURN
**CTDATA TABCOD
NLNetherlandDEGermany   
GBBritain   ITItaly     
**CTDATA ARR
010020030040050060
**CTDATA MSG
first line
second line
::END
::resource c6W
DSPLY    1
DSPLY  6912
DSPLY    2
DSPLY    4
DSPLY    8
DSPLY    9
DSPLY       210
DSPLY  second line
DSPLY  ABC  DEF
DSPLY
::END
::resource c7
/* CRTBNDRPG: PGM */
**free
dcl-s big varchar(130000) inz('start');
dcl-s mid varchar(65535);
dcl-s four varchar(20:4) inz('four');
dcl-s p pointer;
dcl-s l4 int(10) based(p);
dcl-s l2 uns(5) based(p);
dcl-ds d qualified;
 a char(1) inz('a');
 m varchar(50000) inz('fifty');
 b varchar(70000) inz('seventy');
 s varchar(10:4) inz('ten');
 z char(3) inz('end');
end-ds;
%len(mid) = 60000;
mid = %subst(mid : 1 : 59990) + 'ab:cd:ef';
big = mid + mid;
dsply (%char(%len(mid)) + ' ' + %char(%len(big)) + ' ' + %char(%size(big)) + ' ' + %char(%size(mid)) + ' ' + %char(%size(four)));
dsply (%char(%scan('cd' : mid)) + ' ' + %char(%scan('cd' : big : 60000)) + ' ' + %char(%scanr('cd' : big)) + ' ' + %char(%scan('cd' : big : 119996)));
p = %addr(big);
dsply %char(l4);
p = %addr(mid);
dsply %char(l2);
p = %addr(four);
dsply %char(l4);
mid = %scanrpl(':' : '--' : mid);
dsply (%char(%len(mid)) + %subst(mid : 59990));
mid = %replace('XY' : mid : 59991 : 3);
dsply %subst(mid : 59990);
dsply (d.m + d.b + d.s + d.z + %char(%size(d)));
big = 'x';
if big < mid or big = 'x ';
 dsply 'compared';
endif;
return;
::END
::resource c7W
DSPLY  59998 119996 130004 65537 24
DSPLY  59994 119992 119992 0
DSPLY  119996
DSPLY  59998
DSPLY  4
DSPLY  60000 ab--cd--ef
DSPLY   XY-cd--ef
DSPLY  fiftyseventytenend120024
DSPLY  compared
::END
::resource c8
/* CRTBNDRPG: PGM */
**free
t(1 : 2);
t(*omit : 2);
t(3);
return;
dcl-proc t;
  dcl-pi *n;
    a int(10) const options(*omit);
    b int(10) options(*nopass) const;
  end-pi;
  dsply ('a ' + %char(%addr(a) = *null));
  if %parms < 2 or %addr(b) = *null;
    dsply 'no b';
  endif;
end-proc;
::END
::resource c8W
DSPLY  a 0
DSPLY  a 1
DSPLY  a 0
DSPLY  no b
::END
::resource c9
/* CRTBNDRPG: PGM */
**free
dcl-s c char(5);
dcl-s p packed(5);
dcl-s z zoned(7:2);
dcl-s v varchar(10);
dcl-s c2 like(c:+2);
dcl-s c3 like(c:-4) inz('xy');
dcl-s p2 like(p:+2) inz(1234567);
dcl-s z2 like(z:-1);
dcl-s v2 like(v:+5);
dcl-ds d qualified;
 a like(c:+1);
 b like(p:+4);
end-ds;
dsply (%char(%size(c2)) + ' ' + %char(%size(c3)) + ' ' + %char(%size(p2)) + ' ' + %char(%size(z2)) + ' ' + %char(%size(v2)) + ' ' + %char(%size(d.a)) + ' ' + %char(%size(d.b)) + ' ' + %char(%size(d)));
dsply (c3 + %char(p2));
return;
::END
::resource c9W
DSPLY  7 1 4 6 17 6 5 11
DSPLY  x1234567
::END
::resource c10
/* CRTBNDRPG: PGM */
**free
dcl-s v varchar(70000:2);
v='a';
return;
::END
::resource c10W
BAD_OPERAND VARYING(2) for V with 70000 characters 6
::END
::resource c11
/* CRTBNDRPG: PGM */
**free
dsply %scanrpl('aa':'b':'aaaaa');
dsply %scanrpl('a':'':'banana');
dsply %scanrpl('a':'xyz':'banana':3);
dsply %scanrpl('a':'-':'banana':2:3);
dsply %scanrpl('q':'-':'banana');
dsply %scanrpl('banana':'b':'banana');
return;
::END
::resource c11W
DSPLY  bba
DSPLY  bnn
DSPLY  banxyznxyz
DSPLY  b-n-na
DSPLY  banana
DSPLY  b
::END
::resource c12
/* CRTRPGMOD: M0 */
     H NOMAIN
     P internal_swap   B                   export
     D                 PI              N
     D   listPtr                       *   const
     D   itemPos1                    10U 0 const options(*omit)
     D   itemPos2                    10U 0 const options(*omit)
     D   itemPtr1                      *   const options(*nopass)
     D   itemPtr2                      *   const options(*nopass)
      /free
       return (%addr(itemPos1) = *null and %addr(itemPos2) <> *null);
      /end-free
     P                 E
/* CRTBNDRPG: PGM */
**free
dcl-pr internal_swap ind;
  listPtr pointer const;
  itemPos1 uns(10) const options(*omit);
  itemPos2 uns(10) const options(*omit);
  itemPtr1 pointer const options(*nopass);
  itemPtr2 pointer const options(*nopass);
end-pr;
dsply internal_swap(*null : *omit : 2 : *null : *null);
dsply internal_swap(*null : 1 : 2);
return;
::END
::resource c12W
DSPLY  1
DSPLY  0
::END
::resource c13
/* CRTBNDRPG: PGM */
**free
dcl-ds t qualified dim(12) inz;
 p packed(5:2);
 v varchar(3);
 z zoned(3:0);
 u uns(3);
end-ds;
dcl-s k int(5);
dcl-s o varchar(200);
t(1).p = 3;
t(1).v = 'abc';
t(1).z = 7;
t(1).u = 200;
t(2).p = 0;
t(2).v = 'abc';
t(2).z = -99;
t(2).u = 0;
t(3).p = 3.01;
t(3).v = '';
t(3).z = -99;
t(3).u = 127;
t(4).p = 3.01;
t(4).v = 'a';
t(4).z = 5;
t(4).u = 128;
t(5).p = 3.01;
t(5).v = 'abc';
t(5).z = -99;
t(5).u = 128;
t(6).p = 3;
t(6).v = 'a';
t(6).z = 5;
t(6).u = 128;
t(7).p = -1.25;
t(7).v = '';
t(7).z = 5;
t(7).u = 0;
t(8).p = 0;
t(8).v = '';
t(8).z = 0;
t(8).u = 128;
t(9).p = 3.01;
t(9).v = 'B';
t(9).z = -99;
t(9).u = 128;
t(10).p = 3.01;
t(10).v = 'B';
t(10).z = 5;
t(10).u = 127;
t(11).p = -1.25;
t(11).v = '';
t(11).z = 5;
t(11).u = 128;
t(12).p = 3;
t(12).v = 'ab';
t(12).z = -99;
t(12).u = 127;
sorta t(*).p;
show();
sorta(d) t(*).v;
show();
sorta t(*).z;
show();
sorta(d) t(*).u;
show();
sorta(d) t %fields(v:p);
show();
sorta %subarr(t(*).p:3:6);
show();
return;
dcl-proc show;
o = '';
for k = 1 to 12;
 o += t(k).v + %char(t(k).p) + '/';
endfor;
dsply %subst(o : 1 : 50);
dsply %subst(o : 51);
end-proc;
::END
::resource c13W
DSPLY  -1.25/-1.25/abc.00/.00/abc3.00/a3.00/ab3.00/3.01/a
DSPLY  3.01/abc3.01/B3.01/B3.01/
DSPLY  B3.01/B3.01/abc.00/abc3.00/abc3.01/ab3.00/a3.00/a3
DSPLY  .01/-1.25/-1.25/.00/3.01/
DSPLY  B3.01/abc.00/abc3.01/ab3.00/3.01/.00/B3.01/a3.00/a
DSPLY  3.01/-1.25/-1.25/abc3.00/
DSPLY  abc3.00/B3.01/abc3.01/.00/a3.00/a3.01/-1.25/ab3.00
DSPLY  /3.01/B3.01/abc.00/-1.25/
DSPLY  B3.01/B3.01/abc3.01/abc3.00/abc.00/ab3.00/a3.01/a3
DSPLY  .00/3.01/.00/-1.25/-1.25/
DSPLY  B3.01/B3.01/abc.00/abc3.00/ab3.00/a3.00/abc3.01/a3
DSPLY  .01/3.01/.00/-1.25/-1.25/
::END

/* Since dev104: what real public programs asked for: copy members of the other form, unused prototypes, SORTA through OVERLAY, constants farther down.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "a fully free copy member inside of a source in columns, with long lines; // in column 7",ran("c0"),"c0W"
call is "a copy member in columns inside of a fully free source",ran("c1"),"c1W"
call is "RECNO, and subfields of a structure that are fields of a file",ran("c2"),"c2W"
call is "X'..' and U'..' as constants, with a small x and u",ran("c3"),"c3W"
call is "date literals in the form of DATFMT, /COPY of QUSEC, an empty D specification, columns 81 to 100, OCCURS(constant), *PROC, DSPLY of elements and procedures, a static structure",ran("c4"),"c4W"
call is "pointers compared for more and less; prototypes and patterns that nothing uses",ran("c5"),"c5W"
call is "a program status structure with a small s",ran("c6"),"c6W"
call is "a structure with a subfield without a name, and RETURN and SELECT behind it",ran("c7"),"c7W"
call is "subfields without names over another one",ran("c8"),"c8W"
call is "large fields of a procedure",ran("c9"),"c9W"
call is "an array with a first value of 30000 bytes",ran("c10"),"c10W"
call is "OVERLAY of an array is an array; SORTA through it",ran("c11"),"c11W"
call is "LIKEDS of structures that are defined farther down",ran("c12"),"c12W"
call is "SORTA with long names, memcmp, names for *BLANK, %DATE without brackets",ran("c13"),"c13W"
call is "CALLP in columns over more than one line",ran("c14"),"c14W"
call is "constants that stand behind the definitions that use them; a name for *ALL",ran("c15"),"c15W"
call is "%ADDR of a procedure's own fields, BASED before its pointer",ran("c16"),"c16W"
call is "SORTA of an array of structures inside of a structure",ran("c17"),"c17W"
call is "everyday program 2",ran("c18"),"c18W"
call is "everyday program 3",ran("c19"),"c19W"
call is "everyday program 5",ran("c20"),"c20W"
call is "everyday program 6",ran("c21"),"c21W"
call is "everyday program 7",ran("c22"),"c22W"
call is "a prototype of something outside is refused where it is called",ran("c23"),"c23W"
call is "LIKE of a pattern of 1000000 characters",ran("c24"),"c24W"
call is "%ADDR of a field of a procedure that calls itself",ran("c25"),"c25W"
call is "WRITE with RECNO",ran("c26"),"c26W"
call is "X'..' as the first value, *ALLX'..'",ran("c27"),"c27W"
call is "DSPLY calls a procedure once",ran("c28"),"c28W"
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
::resource c0
/* RPGCOPY: FREEPR */
**FREE
// a comment that is much longer than the seventy-three places that are left in a source that goes by its columns
dcl-s copied char(10) inz('free');
dcl-c LONGLINE 'a literal that stands far to the right, because this member is free from its first line on';
/* CRTBNDRPG: PGM */
      //======= free form in a source that goes by columns
      /copy freepr
     D fixed           s             10a   inz('fixed')
     C     copied        dsply
     C     fixed         dsply
      /free
       dsply %subst(LONGLINE:78:10);
      /end-free
     C                   eval      *inlr = *on
::END
::resource c0W
DSPLY  free
DSPLY  fixed
DSPLY  first line
::END
::resource c1
/* RPGCOPY: FIXPR */
     H* fixed form
00100D fixed           s             10a   inz('fixed')
00200D ds1             ds
00300D one                     1      3a   inz('one')
/* CRTBNDRPG: PGM */
**free
/copy fixpr
dcl-s here char(5) inz('here');
dsply fixed;
dsply one;
dsply here;
return;
::END
::resource c1W
DSPLY  fixed
DSPLY  one
DSPLY  here
::END
::resource c2
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10A
/* CRTBNDRPG: PGM */
**free
dcl-f CUST usage(*input:*output:*update) recno(rr) usropn;
dcl-s rr int(10);
dcl-pr fill extpgm('FILL');
end-pr;
dcl-ds keep;
  NAME;
  CNO zoned(5:0);
end-ds;
fill();
open CUST;
read CUST;
dow not %eof(CUST);
  dsply (%char(rr) + keep);
  read CUST;
enddo;
chain 2 CUST;
dsply rr;
close CUST;
return;
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
CNO = 7;
NAME = 'Ann';
write CUSTR;
CNO = 8;
NAME = 'Bob';
write CUSTR;
return;
::END
::resource c2W
DSPLY  1Ann       00007
DSPLY  2Bob       00008
DSPLY           2
::END
::resource c3
/* CRTBNDRPG: PGM */
**free
dcl-c EOL x'25';
dcl-c BSL u'005C';
dcl-s m varchar(20);
m = 'a' + EOL + x'c1';
dsply %char(%len(m));
dsply %subst(m:3:1);
m = %char(BSL);
*inlr = *on;
::END
::resource c3W
DSPLY  3
DSPLY  A
::END
::resource c4
/* CRTBNDRPG: PGM */
     H datfmt(*usa)
      //====== a comment
      /copy qsysinc/qrpglesrc,qusec
     D
     D a               s              4s 0 dim(3)                               comment here
     D d1              s               d   inz(d'05/31/1996')
     D len             c                   const(3)
     D mo              ds                  occurs(len)
     D  m1                            5a
     D sysds          sds
     D procName          *PROC
     D sq              pr            10i 0
     D  n                             5i 0 value
      /Free
       qusbprv = %size(qusec);
       dsply qusbprv;
       a(2) = 17;
       dsply a(2);
       dsply %elem(a);
       dsply sq(5);
       dsply %char(d1);
       %occur(mo)=3;
       *inlr = *on;
      /end-free
     P sq              B
     D                 PI            10i 0
     D  n                             5i 0 value
     D st              ds                  static
     D  cnt                          10i 0 inz(7)
      /free
        cnt += 1;
        return n*n+cnt;
      /end-free
     P                 E
::END
::resource c4W
DSPLY         16
DSPLY    17
DSPLY           3
DSPLY          33
DSPLY  05/31/1996
::END
::resource c5
/* CRTBNDRPG: PGM */
**free
dcl-s buf char(100);
dcl-s p pointer;
dcl-s e pointer;
dcl-s n int(10);
dcl-pr never extproc('never');
  x like(nowhere);
end-pr;
dcl-pr gone int(10);
  y char(5);
end-pr;
dcl-s big varchar(1000000:4) ccsid(*utf8) template;
p = %addr(buf);
e = p + 30;
dow p < e;
  n += 1;
  p += 10;
enddo;
if p >= e;
  dsply n;
endif;
*inlr = *on;
::END
::resource c5W
DSPLY           3
::END
::resource c6
/* CRTBNDRPG: PGM */
     D sysds          sds
     D pname                   1     10
     C     pname         dsply
     C                   seton                                        lr
::END
::resource c6W
DSPLY  PGM
::END
::resource c7
/* CRTBNDRPG: PGM */
**free
dcl-ds d;
  a char(3) inz('abc');
  *n char(2);
  b char(3) inz('xyz');
end-ds;
select;
  when a = 'abc';
    dsply d;
endsl;
return;
::END
::resource c7W
DSPLY  abc  xyz
::END
::resource c8
/* CRTBNDRPG: PGM */
**free
dcl-ds line len(13) inz qualified;
  f char(1);
  *n char(6);
  text char(6);
  num char(2) overlay(text:*next);
  *n char(1) overlay(text:*next);
  ts char(2) overlay(text:*next);
end-ds;
dcl-ds h likeds(line);
dsply %size(line);
dsply %size(h);
h = *all'-';
h.num='12';
h.ts='ab';
dsply h;
return;
::END
::resource c8W
DSPLY          13
DSPLY          13
DSPLY  -------12-ab-
::END
::resource c9
/* CRTBNDRPG: PGM */
**free
go();
go();
return;
dcl-proc go;
  dcl-s a char(20000) inz('abc');
  dcl-s b varchar(30000) inz('xy');
  dcl-s c char(100) dim(300) inz('q');
  dcl-s n int(10) inz(3);
  dcl-ds d qualified;
    x char(9000) inz('ddd');
    y packed(5:2) inz(1.25);
  end-ds;
  dsply %subst(a:1:5);
  dsply %char(%len(b));
  dsply (%trim(c(300)) + %char(d.y));
  a = 'changed';
  b = b + 'zzz';
  c(300) = 'r';
  d.y += n;
end-proc;
::END
::resource c9W
DSPLY  abc
DSPLY  2
DSPLY  q1.25
DSPLY  abc
DSPLY  2
DSPLY  q1.25
::END
::resource c10
/* CRTBNDRPG: PGM */
**free
dcl-s c char(100) dim(300) inz('q');
dsply (%trim(c(300)));
return;
::END
::resource c10W
DSPLY  q
::END
::resource c11
/* CRTBNDRPG: PGM */
**free
dcl-ds *n;
  location char(20) dim(4);
  zip char(5) overlay(location);
  city char(15) overlay(location:*next);
end-ds;
dcl-s i int(10);
location(1)='32469Petershagen';
location(2)='10965Berlin';
location(3)='80000Muenchen';
location(4)='32457Porta';
sorta zip;
for i=1 to 4;
  dsply location(i);
endfor;
sorta(d) city;
for i=1 to 4;
  dsply city(i);
endfor;
return;
::END
::resource c11W
DSPLY  10965Berlin
DSPLY  32457Porta
DSPLY  32469Petershagen
DSPLY  80000Muenchen
DSPLY  Porta
DSPLY  Petershagen
DSPLY  Muenchen
DSPLY  Berlin
::END
::resource c12
/* CRTBNDRPG: PGM */
**free
dcl-ds a qualified;
  id char(2) inz('id');
  who likeds(p_t);
end-ds;
dcl-ds b likeds(q_t) inz(*likeds);
dcl-ds p_t qualified template;
  nm char(4);
  q likeds(q_t);
end-ds;
dcl-ds q_t qualified template;
  z int(5) inz(7);
end-ds;
a.who.nm = 'nm';
a.who.q.z = 5;
dsply %subst(a:1:6);
dsply %char(a.who.q.z + b.z);
return;
::END
::resource c12W
DSPLY  idnm
DSPLY  12
::END
::resource c13
/* CRTBNDRPG: PGM */
**free
dcl-pr never;
end-pr;
dcl-pr memcmp int(10) extproc('memcmp');
  a pointer value;
  b pointer value;
  n uns(10) value;
end-pr;
dcl-c EMPTY const(*blank);
dcl-ds structure dim(4) qualified;
  longsubfield char(3);
  k packed(3:0);
end-ds;
dcl-s w char(3) inz('abc');
dcl-s x char(3) inz('abd');
dcl-s c char(4);
structure(1).longsubfield='ccc';
structure(2).longsubfield='aaa';
structure(3).longsubfield='bbb';
structure(4).longsubfield='ddd';
sorta structure(*).longsubfield;
dsply structure(1).longsubfield;
sorta(d) structure(*).longsubfield;
dsply structure(1).longsubfield;
if memcmp(%addr(w):%addr(x):3) < 0 and memcmp(%addr(w):%addr(x):2) = 0;
  dsply 'less';
endif;
if c = EMPTY;
  dsply 'blank';
endif;
c = EMPTY;
dsply %char(%date : *iso);
dsply %char(%date());
return;
::END
::resource c13W
DSPLY  aaa
DSPLY  ddd
DSPLY  less
DSPLY  blank
DSPLY  2027-01-01
DSPLY  2027-01-01
::END
::resource c14
/* CRTBNDRPG: PGM */
     D add             pr            10i 0
     D  a                            10i 0 value
     D  b                            10i 0 value
     D show            pr
     D  t                            20a   const
     D r               s             10i 0
     C                   callp     show('one' +
     C                                  ' two'
     C* note
     C                                  )
     C                   eval      *inlr = *on
     P show            b
     D                 pi
     D  t                            20a   const
     C     t             dsply
     P                 e
::END
::resource c14W
DSPLY  one two
::END
::resource c15
/* CRTBNDRPG: PGM */
**free
dcl-s h char(1) inz(NULLCH);
dcl-s a char(5) dim(N3);
dcl-s t char(5) inz(TXT);
dcl-c NULLCH x'c1';
dcl-c N3 3;
dcl-c TXT const('it''s');
dcl-c LINE *all'-=';
dcl-s r char(6);
r = LINE;
dsply (h + %char(%elem(a)) + t + r);
if r = LINE;
  dsply 'same';
endif;
return;
::END
::resource c15W
DSPLY  A3it's -=-=-=
DSPLY  same
::END
::resource c16
/* CRTBNDRPG: PGM */
**free
dsply %char(f(4));
dsply %char(f(5));
return;
dcl-proc f;
  dcl-pi *n int(10);
    n int(10) value;
  end-pi;
  dcl-s buf char(20) inz('abcdefghij');
  dcl-s a int(10) dim(3);
  dcl-s p pointer;
  dcl-s c char(1) based(p);
  dcl-s i int(10) based(q);
  dcl-s q pointer;
  p = %addr(buf) + n;
  dsply c;
  a(2) = n * 10;
  q = %addr(a(2));
  i += 1;
  return a(2);
end-proc;
::END
::resource c16W
DSPLY  e
DSPLY  41
DSPLY  f
DSPLY  51
::END
::resource c17
/* CRTBNDRPG: PGM */
**free
dcl-ds order qualified inz;
  id int(10);
  dcl-ds lines dim(3);
    item char(5);
    qty int(5);
  end-ds;
end-ds;
order.lines(1).item = 'I1';
order.lines(2).item = 'I2';
order.lines(3).item = 'I3';
order.lines(1).qty = 5;
order.lines(2).qty = 9;
order.lines(3).qty = 1;
sorta(d) order.lines(*).qty;
dsply (order.lines(1).item + order.lines(2).item + order.lines(3).item);
sorta order.lines(*).qty;
dsply (order.lines(1).item + order.lines(2).item + order.lines(3).item);
return;
::END
::resource c17W
DSPLY  I2   I1   I3
DSPLY  I3   I1   I2
::END
::resource c18
/* CRTBNDRPG: PGM */
**free
dcl-s n packed(7:2);
dcl-s c char(10);
monitor;
  c = 'abc';
  n = %dec(c : 7 : 2);
on-error *program;
  dsply ('program ' + %char(%status));
on-error *file;
  dsply 'file';
endmon;
monitor;
  monitor;
    n = 1 / (n - n);
  on-error 103;
    dsply 'no';
  endmon;
on-error 102;
  dsply 'outer';
endmon;
n = 12345.67;
monitor;
  n = n * 100;
on-error 103;
  dsply 'size';
endmon;
c = %subst('abc' : 2 : 1);
monitor;
  c = %subst('abc' : 2 : n);
on-error 100;
  dsply 'range';
endmon;
*inlr = *on;
::END
::resource c18W
DSPLY  program 105
DSPLY  outer
DSPLY  size
DSPLY  range
::END
::resource c19
/* CRTBNDRPG: PGM */
     D ds1             DS                  INZ
     D  a                            10A
     D  b                             5S 0
     D  c                             5P 2
     D ds2             DS                  LIKEDS(ds1) INZ(*LIKEDS)
     D arr             S              5S 0 DIM(10) ASCEND
     D x               S              3S 0
     C                   Z-ADD     123           arr  
     C                   Z-ADD     arr(1)        b
     C                   MOVE      *ALL'AB'      a
     C                   EVAL      ds2 = ds1
     C     ds2.a         DSPLY
     C                   CLEAR                   ds1
     C                   IF        a = *BLANKS AND b = *ZERO
     C     'cleared'     DSPLY
     C                   ENDIF
     C                   MOVEL     'XY'          a
     C                   MOVE      'Z'           a
     C     a             DSPLY
     C                   MULT(H)   1.256         c
     C                   Z-ADD(H)  3.456         c
     C     c             DSPLY
     C                   Z-SUB     c             c
     C     c             COMP      0                                  404142
     C   41'neg'         DSPLY
     C                   DO        3             x
     C     x             IFEQ      2
     C                   ITER
     C                   ENDIF
     C     x             DSPLY
     C                   ENDDO
     C     x             DSPLY
     C                   SETON                                        LR
::END
::resource c19W
DSPLY  ABABABABAB
DSPLY  cleared
DSPLY  XY       Z
DSPLY    346
DSPLY  neg
DSPLY    1
DSPLY    3
DSPLY    4
::END
::resource c20
/* CRTBNDRPG: PGM */
**free
dcl-f qprint printer(132) usage(*output);
dcl-ds prt len(132) end-ds;
dcl-s i int(5);
prt = 'Header line';
write qprint prt;
for i = 1 to 2;
  clear prt;
  %subst(prt : 1 : 5) = %editc(%dec(i : 5 : 0) : 'Z');
  %subst(prt : 10) = 'detail';
  write qprint prt;
endfor;
*inlr = *on;
::END
::resource c20W
Header line
    1    detail
    2    detail
::END
::resource c21
/* CRTBNDRPG: PGM */
**free
dcl-ds in_t qualified template;
  a char(3);
  b char(3);
end-ds;
dcl-ds x qualified;
  a zoned(3:0) inz(7);
  c char(2) inz('cc');
  b char(3) inz('bbb');
end-ds;
dcl-ds y qualified;
  b char(5);
  a packed(5:0);
  d char(1) inz('d');
end-ds;
dcl-ds u qualified;
  raw char(8);
  num zoned(8:0) overlay(raw);
  yy zoned(4:0) overlay(raw);
  mm zoned(2:0) overlay(raw : 5);
  dd zoned(2:0) overlay(raw : 7);
end-ds;
eval-corr y = x;
dsply (y.b + %char(y.a) + y.d);
u.raw = '20270102';
dsply %char(u.num + 1);
dsply (%char(u.yy) + '/' + %char(u.mm) + '/' + %editc(u.dd : 'X'));
if %date(u.num : *iso) = d'2027-01-02';
  dsply 'date';
endif;
*inlr = *on;
::END
::resource c21W
DSPLY  bbb  7d
DSPLY  20270103
DSPLY  2027/1/02
DSPLY  date
::END
::resource c22
/* CRTBNDRPG: PGM */
**free
dcl-s list varchar(200);
dcl-s a char(10) dim(4) inz(*list : 'pear' : 'fig' : 'apple' : 'date');
dcl-s i int(10);
dcl-s found ind;
sorta a;
list = %concatarr(', ' : a);
dsply list;
i = %lookup('fig' : a);
found = i > 0;
if found;
  dsply ('at ' + %char(i));
endif;
a(i) = *blanks;
sorta(d) a;
dsply %trim(a(1));
dsply %char(%maxarr(a));
if 'kiwi' in a or not ('pear' in a);
  dsply 'wrong';
endif;
if %trim(a(2)) in %list('date' : 'x');
  dsply 'in';
endif;
*inlr = *on;
::END
::resource c22W
DSPLY  apple     , date      , fig       , pear
DSPLY  at 3
DSPLY  pear
DSPLY  1
DSPLY  in
::END
::resource c23
/* CRTBNDRPG: PGM */
**free
dcl-pr gone int(10);
n int(10) const;
end-pr;
dsply 'x';
dsply %char(gone(3));
return;
::END
::resource c23W
NOT_MODELLED the prototype GONE of something outside of this source 10
::END
::resource c24
/* CRTBNDRPG: PGM */
**free
dcl-s big varchar(1000000:4) template;
dcl-s v like(big);
return;
::END
::resource c24W
NOT_MODELLED LIKE(BIG), which has 1000000 characters 7
::END
::resource c25
/* CRTBNDRPG: PGM */
**free
f(3);
return;
dcl-proc f;
dcl-pi *n;
n int(10) value;
end-pi;
dcl-s a char(5);
dcl-s p pointer;
p=%addr(a);
if n>0;
f(n-1);
endif;
end-proc;
::END
::resource c25W
NOT_MODELLED %ADDR of A, which belongs to one call of a procedure that calls itself 14
::END
::resource c26
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            5S 0
/* CRTBNDRPG: PGM */
**free
dcl-f CUST usage(*output) recno(r);
dcl-s r int(10);
write CUSTR;
return;
::END
::resource c26W
NOT_MODELLED WRITE to CUST, which has RECNO 11
::END
::resource c27
/* CRTBNDRPG: PGM */
**free
dcl-s a char(4) inz(*allx'c1c2');
dcl-s b char(3) inz(*allx'c1c2');
dsply (a+b);
a=*allx'c3';
dsply a;
return;
::END
::resource c27W
DSPLY  ABABABA
DSPLY  CCCC
::END
::resource c28
/* CRTBNDRPG: PGM */
**free
dcl-s n int(10);
dsply f(2);
dsply n;
return;
dcl-proc f;
dcl-pi *n packed(5:0);
x int(10) value;
end-pi;
n+=1;
return x*3;
end-proc;
::END
::resource c28W
DSPLY      6
DSPLY           1
::END

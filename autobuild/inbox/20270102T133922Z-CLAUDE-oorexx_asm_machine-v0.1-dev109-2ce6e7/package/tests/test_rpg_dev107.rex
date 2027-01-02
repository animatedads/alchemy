/* Since dev107: arrays of structures in more places, look-ahead fields, field record relation.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "an array of structures, sorted in eight ways",ran("c0"),"c0W"
call is "structures inside of structures: columns with a second index, EVAL-CORR, as parameters",ran("c1"),"c1W"
call is "arrays inside of an array of structures, as a whole",ran("c2"),"c2W"
call is "the same: assignment, sum, search, sort",ran("c3"),"c3W"
call is "SORTA of an array inside of an element with a variable index",ran("c4"),"c4W"
call is "records in an array of structures: READE, CHAIN, UPDATE, READ into an element",ran("c5"),"c5W"
call is "a stack; a structure with every type",ran("c6"),"c6W"
call is "look-ahead fields of an input file",ran("c7"),"c7W"
call is "look-ahead fields of a file for update",ran("c8"),"c8W"
call is "field record relation; an OR line with an indicator of its own",ran("c9"),"c9W"
call is "the same field at two places",ran("c10"),"c10W"
call is "a column with a second index in a condition that is asked again",ran("c11"),"c11W"
call is "a column with a second index as the target",ran("c12"),"c12W"
call is "a pointer inside of an array of structures",ran("c13"),"c13W"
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
dcl-ds e qualified dim(6) inz;
  id packed(5:0);
  nm varchar(10);
  hired date;
  pay zoned(7:2);
  act ind;
  code char(4);
  pre char(2) overlay(code);
  tags char(2) dim(3);
end-ds;
dcl-ds one likeds(e);
dcl-ds cp likeds(e) dim(6);
dcl-s i int(5);
dcl-s n int(5);
dcl-s t varchar(60);
for i = 1 to 6;
  e(i).id = 70 - i * 10;
  e(i).nm = 'n' + %char(i);
  e(i).hired = d'2020-01-31' + %months(i);
  e(i).pay = i * 100.5 - 300;
  e(i).act = (%rem(i : 2) = 0);
  e(i).code = %char(i) + 'x' + %char(7 - i) + 'y';
  e(i).tags(2) = 't' + %char(i);
endfor;
sorta e(*).id;
show('id');
sorta(d) e(*).hired;
show('hired');
sorta e(*).pay;
show('pay');
sorta e(*).nm;
show('nm');
sorta(d) e(*).pre;
show('pre');
sorta e %fields(act : pay);
show('act pay');
sorta e(*).tags(2);
show('tags');
cp = e;
sorta(d) cp(*).id;
dsply (%char(e(1).id) + ' ' + %char(cp(1).id));
one = cp(3);
dsply (one.nm + ' ' + one.tags(2) + ' ' + one.pre);
e(2) = one;
dsply (e(2).nm + e(2).tags(2) + %char(e(2).hired : *iso));
n = %lookup('n5' : cp(*).nm);
dsply n;
n = %lookup(%date('2020-04-30') : cp(*).hired);
dsply n;
%subarr(cp(*).pay : 2 : 3) = 9.99;
dsply (%char(cp(1).pay) + ' ' + %char(cp(2).pay) + ' ' + %char(cp(4).pay) + ' ' + %char(cp(5).pay));
return;
dcl-proc show;
  dcl-pi *n;
    w varchar(10) const;
  end-pi;
  t = w + ':';
  for i = 1 to 6;
    t += ' ' + %char(e(i).id) + e(i).nm + e(i).tags(2) + e(i).pre;
  endfor;
  dsply %subst(t : 1 : 52);
end-proc;
::END
::resource c0W
DSPLY  id: 10n6t66x 20n5t55x 30n4t44x 40n3t33x 50n2t22x 60n
DSPLY  hired: 10n6t66x 20n5t55x 30n4t44x 40n3t33x 50n2t22x
DSPLY  pay: 60n1t11x 50n2t22x 40n3t33x 30n4t44x 20n5t55x 10
DSPLY  nm: 60n1t11x 50n2t22x 40n3t33x 30n4t44x 20n5t55x 10n
DSPLY  pre: 10n6t66x 20n5t55x 30n4t44x 40n3t33x 50n2t22x 60
DSPLY  act pay: 60n1t11x 40n3t33x 20n5t55x 50n2t22x 30n4t44
DSPLY  tags: 60n1t11x 50n2t22x 40n3t33x 30n4t44x 20n5t55x 1
DSPLY  60 60
DSPLY  n3 t3 3x
DSPLY  n3t32020-04-30
DSPLY      5
DSPLY      3
DSPLY  -199.50 9.99 9.99 202.50
::END
::resource c1
/* CRTBNDRPG: PGM */
**free
dcl-ds t qualified dim(3) inz;
  a char(3);
  dcl-ds in dim(2);
    k packed(3:0);
    v varchar(5);
  end-ds;
  n int(5);
end-ds;
dcl-ds u likeds(t) dim(3);
dcl-s i int(5);
dcl-s j int(5);
dcl-s s packed(7:0);
for i = 1 to 3;
  t(i).a = %char(i * 111);
  t(i).n = 4 - i;
  for j = 1 to 2;
    t(i).in(j).k = i * 10 + j;
    t(i).in(j).v = 'v' + %char(t(i).in(j).k);
  endfor;
endfor;
sorta t(*).n;
dsply (t(1).a + t(1).in(2).v + t(3).a + t(3).in(1).v);
u = t;
clear t(1);
dsply ('[' + t(1).in(2).v + ']' + u(1).in(2).v);
u(3).in(1) = u(1).in(2);
dsply (u(3).in(1).v + u(3).in(2).v);
s = %xfoot(u(2).in(*).k);
dsply s;
dsply %char(%lookup(22 : u(2).in(*).k));
eval-corr t(1) = u(2);
dsply (t(1).a + t(1).in(1).v);
if u(1) = u(1) and u(1) <> u(2);
  dsply 'cmp';
endif;
swap(u(1) : u(2));
dsply (u(1).a + u(1).in(1).v + u(2).a + u(2).in(1).v);
dsply %char(sum(u));
return;
dcl-proc swap;
  dcl-pi *n;
    x likeds(t);
    y likeds(t);
  end-pi;
  dcl-ds h likeds(t);
  h = x;
  x = y;
  y = h;
end-proc;
dcl-proc sum;
  dcl-pi *n int(10);
    z likeds(t) dim(3);
  end-pi;
  dcl-s r int(10);
  dcl-s p int(5);
  for p = 1 to %elem(z);
    r += z(p).in(1).k * z(p).n;
  endfor;
  return r;
end-proc;
::END
::resource c1W
DSPLY  333v32111v11
DSPLY  []v32
DSPLY  v32v12
DSPLY       43
DSPLY  2
DSPLY  222v21
DSPLY  cmp
DSPLY  222v21333v31
DSPLY  169
::END
::resource c2
/* CRTBNDRPG: PGM */
**free
dcl-ds m qualified dim(4) inz;
  mon char(3);
  q packed(1:0);
  amt packed(9:2) dim(3);
end-ds;
dcl-ds tot qualified inz;
  n int(10);
  by packed(11:2) dim(3);
end-ds;
dcl-s i int(5);
dcl-s r int(5);
dcl-s names char(3) dim(4) ctdata perrcd(4);
dcl-s line varchar(80);
dcl-s w char(3);
for i = 1 to %elem(m);
  m(i).mon = names(i);
  m(i).q = %div(i - 1 : 2) + 1;
  for r = 1 to 3;
    m(i).amt(r) = i * r * 10.1;
  endfor;
endfor;
for i = 1 to %elem(m);
  tot.by += m(i).amt;
  tot.n += 1;
endfor;
dsply (%char(tot.by(1)) + ' ' + %char(tot.by(3)) + ' ' + %char(tot.n));
m(2).amt = m(4).amt;
dsply %char(m(2).amt(3));
m(1).amt = 5;
dsply %char(%xfoot(m(1).amt));
sorta(d) m(4).amt;
dsply (%char(m(4).amt(1)) + ' ' + %char(m(4).amt(3)));
i = %lookup(20.2 : m(4).amt);
dsply i;
i = %lookup('MAR' : m(*).mon);
dsply (%char(i) + ' ' + %char(m(i).q));
line = %concatarr('/' : names);
dsply line;
for-each w in names;
  if w = 'FEB';
    iter;
  endif;
  line = %scanrpl(w : %lower(w) : line);
endfor;
dsply line;
m(3) = m(1);
if m(3).mon = 'JAN' and m(3).amt(2) = 5;
  dsply 'copied';
endif;
reset m;
dsply %char(m(3).amt(2));
return;
**CTDATA names
JANFEBMARAPR
::END
::resource c2W
DSPLY  101.00 303.00 4
DSPLY  121.20
DSPLY  15.00
DSPLY  121.20 40.40
DSPLY      0
DSPLY  3 2
DSPLY  JAN/FEB/MAR/APR
DSPLY  jan/FEB/mar/apr
DSPLY  copied
DSPLY  .00
::END
::resource c3
/* CRTBNDRPG: PGM */
**free
dcl-ds m qualified dim(4) inz;
  amt packed(9:2) dim(3);
end-ds;
dcl-s by packed(11:2) dim(3);
dcl-s v packed(9:2) dim(3);
dcl-s i int(5);
dcl-s r int(5);
for i = 1 to 4;
  for r = 1 to 3;
    m(i).amt(r) = i * 10 + r;
  endfor;
endfor;
i = 2;
v = m(i).amt;
dsply (%char(v(1)) + ' ' + %char(v(2)) + ' ' + %char(v(3)));
by = m(i).amt;
by += m(i).amt;
dsply (%char(by(1)) + ' ' + %char(by(2)) + ' ' + %char(by(3)));
dsply %char(%xfoot(m(i).amt));
m(i).amt = 5;
dsply (%char(m(2).amt(1)) + ' ' + %char(m(2).amt(3)) + ' ' + %char(m(1).amt(2)) + ' ' + %char(m(3).amt(1)));
m(i).amt = v;
dsply (%char(m(2).amt(1)) + ' ' + %char(m(2).amt(3)) + ' ' + %char(m(1).amt(2)));
m(3).amt = m(1).amt;
dsply (%char(m(3).amt(1)) + ' ' + %char(m(3).amt(3)));
dsply %char(%lookup(42 : m(4).amt));
dsply %char(%maxarr(m(4).amt));
sorta(d) m(4).amt;
dsply (%char(m(4).amt(1)) + ' ' + %char(m(4).amt(3)));
return;
::END
::resource c3W
DSPLY  21.00 22.00 23.00
DSPLY  42.00 44.00 46.00
DSPLY  66.00
DSPLY  5.00 5.00 12.00 31.00
DSPLY  21.00 23.00 12.00
DSPLY  11.00 13.00
DSPLY  2
DSPLY  3
DSPLY  43.00 41.00
::END
::resource c4
/* CRTBNDRPG: PGM */
**free
dcl-ds m qualified dim(4) inz;
  amt packed(9:2) dim(3);
end-ds;
dcl-s by packed(11:2) dim(3);
dcl-s v packed(9:2) dim(3);
dcl-s i int(5);
dcl-s r int(5);
for i = 1 to 4;
  for r = 1 to 3;
    m(i).amt(r) = i * 10 + r;
  endfor;
endfor;
i = 2;
v = m(i).amt;
dsply (%char(v(1)) + ' ' + %char(v(2)) + ' ' + %char(v(3)));
by = m(i).amt;
by += m(i).amt;
dsply (%char(by(1)) + ' ' + %char(by(2)) + ' ' + %char(by(3)));
dsply %char(%xfoot(m(i).amt));
m(i).amt = 5;
dsply (%char(m(2).amt(1)) + ' ' + %char(m(2).amt(3)) + ' ' + %char(m(1).amt(2)) + ' ' + %char(m(3).amt(1)));
m(i).amt = v;
dsply (%char(m(2).amt(1)) + ' ' + %char(m(2).amt(3)) + ' ' + %char(m(1).amt(2)));
m(3).amt = m(1).amt;
dsply (%char(m(3).amt(1)) + ' ' + %char(m(3).amt(3)));
dsply %char(%lookup(42 : m(4).amt));
dsply %char(%maxarr(m(4).amt));
i = 2;
sorta(d) m(i).amt;
dsply (%char(m(2).amt(1)) + ' ' + %char(m(2).amt(2)) + ' ' + %char(m(2).amt(3)) + ' ' + %char(m(1).amt(1)) + ' ' + %char(m(3).amt(1)));
return;
::END
::resource c4W
DSPLY  21.00 22.00 23.00
DSPLY  42.00 44.00 46.00
DSPLY  66.00
DSPLY  5.00 5.00 12.00 31.00
DSPLY  21.00 23.00 12.00
DSPLY  11.00 13.00
DSPLY  2
DSPLY  3
DSPLY  23.00 22.00 21.00 11.00 11.00
::END
::resource c5
/* CRTPF: EMP */
     A          R EMPR
     A            DEPT           3A
     A            EMPNO          5S 0
     A            ENAME         12A
     A            SAL            7P 2
     A            HIRED           L
     A          K DEPT
     A          K EMPNO
/* CRTBNDRPG: PGM */
**free
dcl-f EMP usage(*input: *output: *update) keyed;
dcl-ds rec likerec(EMPR);
dcl-ds rows likerec(EMPR: *all) dim(10);
dcl-ds k likerec(EMPR: *key);
dcl-ds out likerec(EMPR: *output);
dcl-s n int(5);
dcl-s i int(5);
add('A01': 3: 'Cleo': 300);
add('A01': 1: 'Abe': 100.5);
add('B02': 9: 'Zed': 900);
add('A01': 2: 'Bea': 200);
add('B02': 7: 'Yan': 700);
k.DEPT = 'A01';
setll %kds(k: 1) EMP;
reade %kds(k: 1) EMP rec;
dow not %eof(EMP);
  n += 1;
  rows(n) = rec;
  reade %kds(k: 1) EMP rec;
enddo;
dsply %char(n);
for i = 1 to n;
  dsply (%trim(rows(i).ENAME) + ' ' + %char(rows(i).SAL) + ' ' + %char(rows(i).EMPNO));
endfor;
sorta(d) %subarr(rows(*).SAL: 1: n);
dsply (%trim(rows(1).ENAME) + ' ' + %char(rows(1).EMPNO) + ' ' + %char(rows(1).HIRED));
k.EMPNO = 2;
chain %kds(k) EMP rec;
if %found;
  rec.SAL *= 1.1;
  update EMPR %fields(SAL);
endif;
chain ('A01': 2) EMP rec;
dsply %char(rec.SAL);
chain ('A01': 2) EMP;
SAL = 220;
update EMPR %fields(SAL);
chain(n) ('A01': 2) EMP rec;
dsply %char(rec.SAL);
setgt ('A01') EMP;
readpe ('A01') EMP rec;
dsply rec.ENAME;
n = 11;
monitor;
  rows(n).SAL = 1;
on-error 121;
  dsply 'index';
endmon;
read EMP rows(4);
dsply (%trim(rows(4).ENAME) + ' ' + rows(4).DEPT);
*inlr = *on;
dcl-proc add;
  dcl-pi *n;
    d char(3) const;
    e packed(5) const;
    nm varchar(12) const;
    s packed(7: 2) const;
  end-pi;
  clear out;
  out.DEPT = d;
  out.EMPNO = e;
  out.ENAME = nm;
  out.SAL = s;
  out.HIRED = d'2020-01-01' + %days(e);
  write EMPR out;
end-proc;
::END
::resource c5W
DSPLY  3
DSPLY  Abe 100.50 1
DSPLY  Bea 200.00 2
DSPLY  Cleo 300.00 3
DSPLY  Cleo 3 2020-01-04
DSPLY  .00
DSPLY  220.00
DSPLY  Cleo
DSPLY  index
DSPLY  Yan B02
::END
::resource c6
/* CRTBNDRPG: PGM */
**free
dcl-ds stack qualified;
  top int(5) inz(0);
  item varchar(20) dim(5);
end-ds;
dcl-ds q dim(3) qualified;
  key char(2) inz('--');
  cnt int(3) inz(1);
  f float(8) inz(1.5);
  t time inz(t'10.00.00');

  u uns(5);
end-ds;
dcl-ds z likeds(q);
dcl-s s varchar(20);
dcl-s i int(5);
dcl-s target char(5) inz('aaaaa');
push('one');
push('two');
push('three');
dow stack.top > 0;
  s = pop();
  dsply s;
enddo;
q(2).key = 'zz';
q(2).f += 2;
q(2).t += %minutes(75);
q(2).u = 65535;
q(3) = q(2);
dsply (q(3).key + %char(q(3).cnt) + ' ' + %char(q(3).t) + ' ' + %char(q(3).u));
dsply %char(%dec(q(3).f: 5: 2));
z = q(3);
if z.u = 65535;
  dsply 'pointers';
endif;
%subst(target: 2: 2) = 'bb';
dsply %str(%addr(target): 5);
i = 0;
dou i = 3;
  i += 1;
  if i = 2;
    iter;
  endif;
  dsply (q(i).key + ' ' + %char(q(i).cnt));
enddo;
return;
dcl-proc push;
  dcl-pi *n;
    v varchar(20) const;
  end-pi;
  stack.top += 1;
  stack.item(stack.top) = v;
end-proc;
dcl-proc pop;
  dcl-pi *n varchar(20);
  end-pi;
  stack.top -= 1;
  return stack.item(stack.top + 1);
end-proc;
::END
::resource c6W
DSPLY  three
DSPLY  two
DSPLY  one
DSPLY  zz1 11.15.00 65535
DSPLY  3.50
DSPLY  pointers
DSPLY  abbaa
DSPLY  -- 1
DSPLY  zz 1
::END
::resource c7
/* CRTPF: NUMS */
     A          R NUMR
     A            NKEY           2A
     A            NVAL           3S 0
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f NUMS usage(*output);
NKEY = 'AA';
NVAL = 1;
write NUMR;
NVAL = 2;
write NUMR;
NKEY = 'BB';
NVAL = 3;
write NUMR;
return;
/* CRTRPGPGM: REP */
     FNUMS    IP  F       5            DISK
     INUMS    NS  01
     I                                        1   2 KEY
     I                                        3   50VAL
     I            **
     I                                        1   2 NXKEY
     I                                        3   50NXVAL
     C                     MOVEL*BLANKS   OUT    20
     C                     MOVELKEY       OUT
     C                     MOVE NXKEY     X2      2
     C           KEY       CAT  NXKEY:1   OUT       P
     C           OUT       DSPLY
     C           NXVAL     DSPLY
     C           KEY       IFNE NXKEY
     C           'LAST'    DSPLY
     C                     END
::END
::resource c7W
DSPLY  AA AA
DSPLY    2
DSPLY  AA BB
DSPLY    3
DSPLY  LAST
DSPLY  BB 99
DSPLY  999
DSPLY  LAST
::END
::resource c8
/* CRTPF: NUMS */
     A          R NUMR
     A            NKEY           2A
     A            NVAL           3S 0
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f NUMS usage(*output);
NKEY = 'AA';
NVAL = 1;
write NUMR;
NVAL = 2;
write NUMR;
NKEY = 'BB';
NVAL = 3;
write NUMR;
return;
/* CRTRPGPGM: REP */
     FNUMS    UP  F       5            DISK
     INUMS    NS  01
     I                                        1   2 KEY
     I                                        3   50VAL
     I            **
     I                                        1   2 NXKEY
     I                                        3   50NXVAL
     C                     MOVEL*BLANKS   OUT    20
     C                     MOVELKEY       OUT
     C                     MOVE NXKEY     X2      2
     C           KEY       CAT  NXKEY:1   OUT       P
     C           OUT       DSPLY
     C           NXVAL     DSPLY
     C           KEY       IFNE NXKEY
     C           'LAST'    DSPLY
     C                     END
::END
::resource c8W
DSPLY  AA AA
DSPLY    1
DSPLY  AA AA
DSPLY    2
DSPLY  BB BB
DSPLY    3
::END
::resource c9
/* CRTPF: NUMS */
     A          R NUMR
     A            NKEY           2A
     A            NVAL           3S 0
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f NUMS usage(*output);
NKEY = 'AA';
NVAL = 1;
write NUMR;
NVAL = 2;
write NUMR;
NKEY = 'BB';
NVAL = 3;
write NUMR;
return;
/* CRTRPGPGM: REP */
     FNUMS    IP  F       5            DISK
     INUMS    NS  01   1 CA
     I       OR   02   1 CB
     I                                        1   2 KEY
     I                                        3   50AVAL      01
     I                                        3   50BVAL      02
     C           KEY       DSPLY
     C           AVAL      DSPLY
     C           BVAL      DSPLY
::END
::resource c9W
DSPLY  AA
DSPLY    1
DSPLY    0
DSPLY  AA
DSPLY    2
DSPLY    0
DSPLY  BB
DSPLY    2
DSPLY    3
::END
::resource c10
/* CRTPF: NUMS */
     A          R NUMR
     A            NKEY           2A
     A            NVAL           3S 0
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f NUMS usage(*output);
NKEY = 'AA';
NVAL = 1;
write NUMR;
NVAL = 2;
write NUMR;
NKEY = 'BB';
NVAL = 3;
write NUMR;
return;
/* CRTRPGPGM: REP */
     FNUMS    IP  F       5            DISK
     INUMS    NS  01   1 CA
     I       OR   02   1 CB
     I                                        1   2 KEY
     I                                        4   50AVAL      01
     I                                        1   2 OTH       02
     I                                        3   40AVAL      02
     C           KEY       DSPLY
     C           AVAL      DSPLY
     C           OTH       DSPLY
::END
::resource c10W
DSPLY  AA
DSPLY   1
DSPLY
DSPLY  AA
DSPLY   2
DSPLY
DSPLY  BB
DSPLY   0
DSPLY  BB
::END
::resource c11
/* CRTBNDRPG: PGM */
**free
dcl-ds a qualified dim(2) inz;
b int(5) dim(3);
end-ds;
dow %lookup(1 : a(*).b(2)) > 0;
enddo;
return;
::END
::resource c11W
NOT_MODELLED (*) together with another index in A.B 9
::END
::resource c12
/* CRTBNDRPG: PGM */
**free
dcl-ds a qualified dim(3) inz;
b int(5) dim(2);
end-ds;
a(*).b(2) = 4;
dsply (%char(a(1).b(1)) + %char(a(1).b(2)) + %char(a(3).b(2)));
return;
::END
::resource c12W
DSPLY  044
::END
::resource c13
/* CRTBNDRPG: PGM */
**free
dcl-ds a qualified dim(3);
p pointer;
end-ds;
a(1).p = *null;
return;
::END
::resource c13W
NOT_MODELLED the pointer A.P inside of an array 9
::END

/* Since dev105: program message queues, message subfiles, every form of SORTA. The input of each run is two times ENTER.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "a message subfile: one operation fills it from the queue; QMHSNDPM, QMHRCVPM, QMHRMVPM by the name of a program",ran("c0"),"c0W"
call is "SNDPGMMSG of CL to the queue of a program by its name; * in SFLPGMQ",ran("c1"),"c1W"
call is "a message subfile record by record, and a key that is not there",ran("c2"),"c2W"
call is "messages by key, first, last, next, before; old and new; removed",ran("c3"),"c3W"
call is "OPDESC",ran("c4"),"c4W"
call is "keywords with a blank before their bracket",ran("c5"),"c5W"
call is "SORTA: %SUBARR of a subfield, %SUBARR with %FIELDS, one array inside of an element",ran("c6"),"c6W"
call is "SORTA by a part of another subfield",ran("c7"),"c7W"
call is "OVERLAY of an array inside of an array of structures",ran("c8"),"c8W"
call is "a procedure that sends to another call stack entry",ran("c9"),"c9W"
call is "a file with a key: LIKEREC, EVAL-CORR, SETGT, READP",ran("c10"),"c10W"
call is "%SPLIT into structures, errors of %DEC, a sorted part",ran("c11"),"c11W"
call is "words and letters",ran("c12"),"c12W"
call is "whole columns of an array of structures",ran("c13"),"c13W"
call is "groups by OVERLAY: SORTA, LOOKUP, XFOOT in columns",ran("c14"),"c14W"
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
/* CRTDSPF: SCR */
     A                                      DSPSIZ(24 80 *DS3)
     A          R FMT1
     A                                      CA03(03)
     A            FLD            5A  B  5  5
     A          R MSGSFL                    SFL
     A                                      SFLMSGRCD(24)
     A            MSGKEY                    SFLMSGKEY
     A            PGMQ                      SFLPGMQ(10)
     A          R MSGCTL                    SFLCTL(MSGSFL)
     A                                      OVERLAY
     A                                      SFLDSP SFLDSPCTL
     A  90                                  SFLINZ
     A N90                                  SFLEND
     A                                      SFLSIZ(0002) SFLPAG(0001)
     A            PGMQ                      SFLPGMQ(10)
/* CRTBNDRPG: PGM */
**free
dcl-f SCR workstn;
dcl-ds sds psds;
  me char(10) pos(1);
end-ds;
dcl-pr QMHSNDPM extpgm('QMHSNDPM');
  id char(7) const;
  file char(20) const;
  data char(100) const options(*varsize);
  len int(10) const;
  type char(10) const;
  entry char(10) const;
  count int(10) const;
  key char(4);
  err char(16) options(*varsize);
end-pr;
dcl-pr QMHRMVPM extpgm('QMHRMVPM');
  entry char(10) const;
  count int(10) const;
  key char(4) const;
  which char(10) const;
  err char(16) options(*varsize);
end-pr;
dcl-pr QMHRCVPM extpgm('QMHRCVPM');
  rcv char(200) options(*varsize);
  len int(10) const;
  fmt char(8) const;
  entry char(10) const;
  count int(10) const;
  type char(10) const;
  key char(4) const;
  wait int(10) const;
  act char(10) const;
  err char(16) options(*varsize);
end-pr;
dcl-pr sender extpgm('SENDER');
  q char(10) const;
end-pr;
dcl-ds err qualified;
  prov int(10) inz(16);
  avail int(10);
  id char(7);
end-ds;
dcl-ds r qualified;
  ret int(10);
  avl int(10);
  sev int(10);
  id char(7);
  ty char(2);
  key char(4);
  *n char(7);
  c1 int(10);
  c2 int(10);
  lr int(10);
  la int(10);
  text char(100);
end-ds;
dcl-s key char(4);
PGMQ = me;
*in90 = *on;
sender(me);
QMHSNDPM(' ' : ' ' : 'second' : 6 : '*DIAG' : '*' : 0 : key : err);
write MSGCTL;
exfmt FMT1;
QMHRCVPM(r : %size(r) : 'RCVM0100' : me : 0 : '*ANY' : ' ' : 0 : '*REMOVE' : err);
dsply (r.id + r.ty + %char(r.la) + %subst(r.text : 1 : r.lr));
write MSGCTL;
QMHRMVPM(me : 0 : ' ' : '*ALL' : err);
write MSGCTL;
QMHRCVPM(r : %size(r) : 'RCVM0100' : me : 0 : '*ANY' : ' ' : 0 : '*REMOVE' : err);
dsply (%char(r.ret) + ' ' + %char(r.avl));
QMHSNDPM(' ' : ' ' : 'x' : 1 : '*INFO' : 'NOSUCH' : 0 : key : err);
dsply (err.id + %char(err.avail));
return;
/* CRTBNDRPG: SENDER */
**free
dcl-pi *n;
  q char(10) const;
end-pi;
dcl-pr QMHSNDPM extpgm('QMHSNDPM');
  id char(7) const;
  file char(20) const;
  data char(100) const;
  len int(10) const;
  type char(10) const;
  entry char(10) const;
  count int(10) const;
  key char(4);
  err int(10) const;
end-pr;
dcl-s key char(4);
QMHSNDPM('CPF9898' : 'QCPFMSG   *LIBL' : 'from the other' : 14 : '*INFO' : q : 0 : key : 0);
QMHSNDPM(' ' : ' ' : 'mine' : 4 : '*INFO' : '*' : 0 : key : 0);
return;
::END
::resource c0W
from the other.
mine
second
SCREEN SCR MSGCTL IN90 PGMQ=[PGM]
  SFL 1 MESSAGE=[from the other.]
  SFL 2 MESSAGE=[second]
SCREEN SCR FMT1 FLD=[] IN90
DSPLY  CPF98980414from the other
SCREEN SCR MSGCTL IN90 PGMQ=[PGM]
  SFL 1 MESSAGE=[second]
SCREEN SCR MSGCTL IN90 PGMQ=[PGM]
DSPLY  8 0
DSPLY  CPF247926
::END
::resource c1
/* CRTDSPF: SCR */
     A          R FMT1
     A            FLD            5A  B  5  5
     A          R MSGSFL                    SFL
     A                                      SFLMSGRCD(24)
     A            MSGKEY                    SFLMSGKEY
     A            PGMQ                      SFLPGMQ
     A          R MSGCTL                    SFLCTL(MSGSFL)
     A                                      SFLDSP SFLDSPCTL SFLINZ
     A                                      SFLSIZ(0010) SFLPAG(0001)
     A            PGMQ                      SFLPGMQ
/* CRTCLPGM: SNDER */
PGM PARM(&Q)
DCL &Q *CHAR 10
SNDPGMMSG MSG('to the queue') TOPGMQ(*SAME (&Q))
SNDPGMMSG MSG('to the caller') TOPGMQ(*PRV (*PGMBDY)) MSGTYPE(*COMP)
SNDPGMMSG MSG('mine') TOPGMQ(*SAME)
ENDPGM
/* CRTBNDRPG: PGM */
**free
dcl-f SCR workstn;
dcl-pr snder extpgm('SNDER');
  q char(10) const;
end-pr;
PGMQ = 'PGM';
snder('PGM');
write MSGCTL;
PGMQ = '*';
write MSGCTL;
return;
::END
::resource c1W
to the queue
to the caller
mine
SCREEN SCR MSGCTL PGMQ=[PGM]
  SFL 1 MESSAGE=[to the queue]
  SFL 2 MESSAGE=[to the caller]
SCREEN SCR MSGCTL PGMQ=[*]
  SFL 1 MESSAGE=[to the queue]
  SFL 2 MESSAGE=[to the caller]
::END
::resource c2
/* CRTDSPF: SCR */
     A          R FMT1
     A            FLD            5A  B  5  5
     A          R MSGSFL                    SFL
     A                                      SFLMSGRCD(24)
     A            MSGKEY                    SFLMSGKEY
     A            PGMQ                      SFLPGMQ
     A          R MSGCTL                    SFLCTL(MSGSFL)
     A                                      SFLDSP SFLDSPCTL
     A  91                                  SFLCLR
     A                                      SFLSIZ(0010) SFLPAG(0001)
/* CRTBNDRPG: PGM */
**free
dcl-f SCR workstn sfile(MSGSFL:rrn);
dcl-s rrn int(5);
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
PGMQ = '*';
for rrn = 1 to 2;
  QMHSNDPM(' ' : ' ' : 'no ' + %char(rrn) : 4 : '*INFO' : '*' : 0 : MSGKEY : 0);
  write MSGSFL;
endfor;
write MSGCTL;
MSGKEY = 'zzzz';
write MSGSFL;
return;
::END
::resource c2W
NOT_MODELLED writes a record of the message subfile MSGSFL, and the queue * has no message with that key
no 1
no 2
SCREEN SCR MSGCTL
  SFL 1 MESSAGE=[no 1]
  SFL 2 MESSAGE=[no 2]
::END
::resource c3
/* CRTBNDRPG: PGM */
**free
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
dcl-pr QMHRMVPM extpgm('QMHRMVPM');
  entry char(10) const;
  count int(10) const;
  key char(4) const;
  which char(10) const;
  err int(10) const;
end-pr;
dcl-pr QMHRCVPM extpgm('QMHRCVPM');
  rcv char(100);
  len int(10) const;
  fmt char(8) const;
  entry char(10) const;
  count int(10) const;
  type char(10) const;
  key char(4) const;
  wait int(10) const;
  act char(10) const;
  err int(10) const;
end-pr;
dcl-ds r len(100) qualified;
  ret int(10);
  avl int(10);
  key char(4) pos(22);
  la int(10) pos(45);
  text char(5) pos(49);
end-ds;
dcl-s key char(4) dim(3);
dcl-s i int(10);
for i = 1 to 3;
  QMHSNDPM(' ' : ' ' : 'msg ' + %char(i) : 5 : '*INFO' : '*' : 0 : key(i) : 0);
endfor;
get('*LAST' : ' ' : '*SAME');
get('*PRV' : key(3) : '*SAME');
get('*NEXT' : key(1) : '*SAME');
get('*ANY' : ' ' : '*OLD');
get('*ANY' : ' ' : '*OLD');
get('*FIRST' : ' ' : '*SAME');
QMHRMVPM('*' : 0 : key(2) : '*BYKEY' : 0);
get('*ANY' : key(1) : '*REMOVE');
get('*FIRST' : ' ' : '*SAME');
monitor;
  QMHRMVPM('*' : 0 : key(1) : '*BYKEY' : 0);
on-excp 'CPF2410';
  dsply 'no such key';
endmon;
QMHRMVPM('*' : 0 : ' ' : '*ALL' : 0);
get('*LAST' : ' ' : '*SAME');
return;
dcl-proc get;
  dcl-pi *n;
    t char(10) const;
    k char(4) const;
    a char(10) const;
  end-pi;
  clear r;
  QMHRCVPM(r : 100 : 'RCVM0100' : '*' : 0 : t : k : 0 : a : 0);
  dsply (%trim(t) + ' ' + %char(r.ret) + ' ' + r.text);
end-proc;
::END
::resource c3W
msg 1
msg 2
msg 3
DSPLY  *LAST 53 msg 3
DSPLY  *PRV 53 msg 2
DSPLY  *NEXT 53 msg 2
DSPLY  *ANY 53 msg 1
DSPLY  *ANY 53 msg 2
DSPLY  *FIRST 53 msg 1
DSPLY  *ANY 53 msg 1
DSPLY  *FIRST 53 msg 3
DSPLY  no such key
DSPLY  *LAST 8
::END
::resource c4
/* CRTBNDRPG: PGM */
     D sq              pr            10i 0 opdesc
     D  n                            10i 0 value
      /free
       dsply sq(5);
       *inlr = *on;
      /end-free
     P sq              b
     D                 pi            10i 0 opdesc
     D  n                            10i 0 value
      /free
       return n * n;
      /end-free
     P                 e
::END
::resource c4W
DSPLY          25
::END
::resource c5
/* CRTBNDRPG: PGM */
**free
dcl-ds l likeds (t) dim (2) inz (*likeds);
dcl-ds t qualified template;
  a char (3) inz ('abc');
  n packed (5 : 2) inz (1.5);
end-ds;
dcl-c W (2*3);
dcl-s x char (W);
dsply (l(2).a + %char (l(1).n) + %char(%size(x)));
return;
::END
::resource c5W
DSPLY  abc1.506
::END
::resource c6
/* CRTBNDRPG: PGM */
**free
dcl-ds c qualified dim(4) inz;
  id int(5);
  nm char(3);
end-ds;
dcl-ds teams qualified dim(2) inz;
  m char(1);
  dcl-ds emps dim(3);
    name char(2);
    no int(5);
  end-ds;
end-ds;
fill();
sorta %subarr(c(*).nm : 1 : 3);
show();
fill();
sorta(d) %subarr(c : 2) %fields(nm);
show();
teams(2).emps(1).name = 'zz';
teams(2).emps(2).name = 'aa';
teams(2).emps(3).name = 'mm';
teams(2).emps(1).no = 1;
teams(2).emps(2).no = 2;
teams(2).emps(3).no = 3;
sorta teams(2).emps(*).name;
dsply (teams(2).emps(1).name + %char(teams(2).emps(1).no) + teams(2).emps(2).name + %char(teams(2).emps(2).no) + teams(2).emps(3).name + %char(teams(2).emps(3).no));
return;
dcl-proc fill;
  c(1).id = 1;
  c(2).id = 2;
  c(3).id = 3;
  c(4).id = 4;
  c(1).nm = 'zoe';
  c(2).nm = 'bob';
  c(3).nm = 'may';
  c(4).nm = 'ann';
end-proc;
dcl-proc show;
  dcl-s i int(5);
  dcl-s t varchar(40);
  for i = 1 to 4;
    t += %char(c(i).id) + c(i).nm + ' ';
  endfor;
  dsply t;
end-proc;
::END
::resource c6W
DSPLY  2bob 3may 1zoe 4ann
DSPLY  1zoe 3may 2bob 4ann
DSPLY  aa2mm3zz1
::END
::resource c7
/* CRTBNDRPG: PGM */
**free
dcl-ds c qualified dim(3) inz;
  code char(4);
  a char(2) overlay(code);
  b char(2) overlay(code: 3);
  n int(5);
end-ds;
c(1).code = 'zzbb';
c(2).code = 'mmaa';
c(3).code = 'aacc';
c(1).n = 1;
c(2).n = 2;
c(3).n = 3;
sorta c(*).b;
dsply (c(1).code + %char(c(1).n) + c(2).code + %char(c(2).n) + c(3).code + %char(c(3).n));
return;
::END
::resource c7W
DSPLY  mmaa2zzbb1aacc3
::END
::resource c8
/* CRTBNDRPG: PGM */
**free
dcl-ds c qualified dim(2) inz;
  arr char(4) dim(3);
  hi char(2) overlay(arr);
  lo char(2) overlay(arr: *next);
end-ds;
c(2).arr(3) = 'abcd';
dsply (c(2).hi(3) + '-' + c(2).lo(3));
c(1).lo(2) = 'xy';
dsply c(1).arr(2);
return;
::END
::resource c8W
DSPLY  ab-cd
DSPLY    xy
::END
::resource c9
/* CRTBNDRPG: PGM */
**free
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
say(0);
say(1);
return;
dcl-proc say;
  dcl-pi *n;
    n int(10) value;
  end-pi;
  QMHSNDPM(' ' : ' ' : 'hello' : 5 : '*INFO' : '*' : n : key : 0);
end-proc;
::END
::resource c9W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
hello
::END
::resource c10
/* CRTPF: ITEMS */
     A          R ITEMR
     A            INO            5S 0
     A            IDESC         20A
     A            IPRICE         7P 2
     A            IQTY           5P 0
     A            IDATE           L
     A          K INO
/* CRTBNDRPG: PGM */
**free
ctl-opt dftactgrp(*no) actgrp(*caller) option(*srcstmt: *nodebugio);
dcl-f ITEMS usage(*input: *output: *update: *delete) keyed;
dcl-s total packed(11: 2);
dcl-s count int(10);
dcl-ds item likerec(ITEMR: *input);
dcl-ds upd likerec(ITEMR: *output);
add(10: 'Hammer': 12.50: 3: d'2026-12-01');
add(20: 'Nails 50mm': 0.05: 1000: d'2026-11-15');
add(30: 'Saw': 24.99: 0: d'2026-10-31');
setll *loval ITEMS;
read ITEMS item;
dow not %eof(ITEMS);
  if item.IQTY = 0;
    delete ITEMR;
  else;
    total += item.IPRICE * item.IQTY;
    count += 1;
  endif;
  read ITEMS item;
enddo;
dsply ('Items ' + %char(count) + ' total ' + %editc(total: 'J'));
chain (20) ITEMR item;
if %found(ITEMS);
  eval-corr upd = item;
  upd.IDESC = %xlate('abcdefghijklmnopqrstuvwxyz': 'ABCDEFGHIJKLMNOPQRSTUVWXYZ': item.IDESC);
  upd.IDATE = item.IDATE + %months(3);
  update ITEMR upd;
endif;
chain 20 ITEMR;
dsply (%trim(IDESC) + ' ' + %char(IDATE: *usa));
setgt *hival ITEMS;
readp ITEMS;
dsply %char(INO);
chain(n) 30 ITEMS;
if not %found;
  dsply 'gone';
endif;
*inlr = *on;
return;
dcl-proc add;
  dcl-pi *n;
    no packed(5) const;
    desc varchar(20) const;
    price packed(7: 2) const;
    qty packed(5) const;
    when date const;
  end-pi;
  INO = no;
  IDESC = desc;
  IPRICE = price;
  IQTY = qty;
  IDATE = when;
  write ITEMR;
end-proc;
::END
::resource c10W
DSPLY  Items 2 total          87.50
DSPLY  NAILS 50MM 02/15/2027
DSPLY  20
DSPLY  gone
::END
::resource c11
/* CRTBNDRPG: PGM */
**free
dcl-ds cust qualified dim(50) inz;
  id packed(6);
  name varchar(30);
  balance packed(9: 2);
  dcl-ds addr;
    city char(15);
    zip char(5);
  end-ds;
end-ds;
dcl-s n int(5);
dcl-s i int(5);
dcl-s csv varchar(200) dim(3);
dcl-s parts varchar(30) dim(5);
csv(1) = '100,Smith & Co,1250.75,Glasgow,G1';
csv(2) = '200,Jones,-33.10,Paisley,PA1';
csv(3) = '150,Brown,bad,Perth,PH1';
for i = 1 to %elem(csv);
  parts = %split(csv(i): ',');
  n += 1;
  monitor;
    cust(n).id = %int(parts(1));
    cust(n).name = parts(2);
    cust(n).balance = %dec(parts(3): 9: 2);
    cust(n).addr.city = parts(4);
    cust(n).addr.zip = parts(5);
  on-error *all;
    dsply ('bad line ' + %char(i) + ' status ' + %char(%status()));
    n -= 1;
  endmon;
endfor;
sorta %subarr(cust: 1: n) %fields(name);
for i = 1 to n;
  dsply (%editc(cust(i).id: 'X') + ' ' + cust(i).name + ' ' + %trim(%editc(cust(i).balance: 'L')) + ' ' + %trim(cust(i).addr.city));
endfor;
i = %lookup(200: cust(*).id);
dsply (%char(i) + ' ' + cust(i).addr.zip);
return;
::END
::resource c11W
DSPLY  bad line 3 status 105
DSPLY  000200 Jones 33.10- Paisley
DSPLY  000100 Smith & Co 1250.75 Glasgow
DSPLY  1 PA1
::END
::resource c12
/* CRTBNDRPG: PGM */
**free
dcl-s text varchar(500);
dcl-s w varchar(20);
dcl-s p int(10);
dcl-s q int(10);
dcl-s longest like(w);
dcl-s counts int(10) dim(26);
dcl-s c char(1);
dcl-c LETTERS 'abcdefghijklmnopqrstuvwxyz';
text = 'The quick brown fox jumps over the lazy dog, and runs away';
p = 1;
dou p > %len(text);
  q = %check(%upper(LETTERS) + LETTERS: text: p);
  if q = 0;
    q = %len(text) + 1;
  endif;
  w = %subst(text: p: q - p);
  if %len(w) > %len(longest);
    longest = w;
  endif;
  p = q + 1;
enddo;
dsply longest;
for p = 1 to %len(text);
  c = %lower(%subst(text: p: 1));
  q = %scan(c: LETTERS);
  if q > 0;
    counts(q) += 1;
  endif;
endfor;
dsply ('o: ' + %char(counts(%scan('o': LETTERS))) + ' max: ' + %char(%maxarr(counts)) + ' sum ' + %char(%xfoot(counts)));
dsply %subst(%replace('red': text: %scan('brown': text): 5): 1: 30);
text = %scanrpl('the': 'THE': text);
dsply %subst(text: 27: 20);
dsply %trim('..abc..': '.');
dsply %concat(', ': 'a': 'b': 'c');
return;
::END
::resource c12W
DSPLY  quick
DSPLY  o: 4 max: 1 sum 46
DSPLY  The quick red fox jumps over t
DSPLY  over THE lazy dog, a
DSPLY  abc
DSPLY  a, b, c
::END
::resource c13
/* CRTBNDRPG: PGM */
**free
dcl-ds c qualified dim(4) inz;
  id int(5);
  nm char(3);
  amt packed(7:2);
end-ds;
dcl-s plain packed(7:2) dim(4);
dcl-s i int(5);
dcl-s names char(3) dim(4);
for i = 1 to 4;
  c(i).id = i * 10;
  c(i).nm = %subst('abcdefghijkl' : i * 3 - 2 : 3);
  c(i).amt = i * 1.25;
endfor;
dsply %char(%lookup(30 : c(*).id));
dsply %char(%lookup('jkl' : c(*).nm : 2));
dsply %char(%lookup(30 : c(*).id : 1 : 2));
dsply %char(%xfoot(c(*).amt));
plain = c(*).amt;
dsply %char(plain(4));
names = c(*).nm;
dsply (names(1) + names(4));
c(*).amt = 7;
dsply %char(c(1).amt + c(4).amt);
c(*).amt = plain;
dsply %char(c(2).amt);
c(*).amt = c(*).amt * 2;
dsply %char(c(3).amt);
dsply %char(%maxarr(c(*).amt));
c(2) = c(4);
dsply (c(2).nm + %char(c(2).id));
clear c(3);
dsply ('[' + c(3).nm + ']' + %char(c(3).id));
c(*).nm = %upper(c(1).nm);
dsply c(4).nm;
%subarr(plain : 2 : 2) = 0;
dsply (%char(plain(1)) + ' ' + %char(plain(2)) + ' ' + %char(plain(4)));
plain = %subarr(plain : 3);
dsply (%char(plain(1)) + ' ' + %char(plain(2)) + ' ' + %char(plain(3)));
clear c;
dsply %char(c(4).amt);
for-each i in %subarr(c(*).id : 1 : 1);
  dsply i;
endfor;
return;
::END
::resource c13W
DSPLY  3
DSPLY  4
DSPLY  0
DSPLY  12.50
DSPLY  5.00
DSPLY  abcjkl
DSPLY  14.00
DSPLY  2.50
DSPLY  7.50
DSPLY  4
DSPLY  jkl40
DSPLY  [   ]0
DSPLY  ABC
DSPLY  1.25 .00 5.00
DSPLY  .00 5.00 .00
DSPLY  .00
DSPLY      0
::END
::resource c14
/* CRTBNDRPG: PGM */
     D ds              ds
     D  all                          10a   dim(5)
     D  cod                           3a   overlay(all)
     D  qty                           4s 0 overlay(all:4)
     D  rest                          3a   overlay(all:*next)
     D i               s              5i 0
     C                   for       i = 1 to 5
     C                   eval      cod(i) = %char(900 - i * 7)
     C                   eval      qty(i) = i * 11
     C                   eval      rest(i) = 'r' + %char(i)
     C                   endfor
     C                   sorta     cod
     C     all(1)        dsply
     C                   sorta(d)  qty
     C     all(1)        dsply
     C                   eval      i = 1
     C     '879'         lookup    cod(i)                                 50
     C     i             dsply
     C                   if        %lookup('865' : cod) > 0
     C     'there'       dsply
     C                   endif
     C                   xfoot     qty           tot               7 0
     C     tot           dsply
     C                   eval      qty = 1
     C     all(5)        dsply
     C                   seton                                        lr
::END
::resource c14W
DSPLY  8650055r5
DSPLY  8650055r5
DSPLY      3
DSPLY  there
DSPLY      165
DSPLY  8930001r1
::END

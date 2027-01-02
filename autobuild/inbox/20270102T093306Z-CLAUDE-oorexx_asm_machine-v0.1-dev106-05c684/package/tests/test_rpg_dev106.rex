/* Since dev106: secondary files and matching records, groups in total calculations, FORCE, small functions of the C library.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "orders with lines: structures inside of structures as parameters",ran("c0"),"c0W"
call is "the fixed form: dates, edit words, comparisons, SELECT",ran("c1"),"c1W"
call is "a list with pointers",ran("c2"),"c2W"
call is "a main procedure, an enumeration, timestamps, floating point, 20 digits, ON-EXIT",ran("c3"),"c3W"
call is "a report with totals: IF and ELSE in total calculations of a level",ran("c4"),"c4W"
call is "the same in RPG III, and DO",ran("c5"),"c5W"
call is "abs, toupper and tolower of the C library",ran("c6"),"c6W"
call is "matching records of two files: MR",ran("c7"),"c7W"
call is "a secondary file without matching fields",ran("c8"),"c8W"
call is "E: the program ends with the primary file and its matching records",ran("c9"),"c9W"
call is "E without matching fields",ran("c10"),"c10W"
call is "control levels over two files",ran("c11"),"c11W"
call is "matching fields out of sequence",ran("c12"),"c12W"
call is "FORCE",ran("c13"),"c13W"
call is "matching records of three files in RPG IV",ran("c14"),"c14W"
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
dcl-ds order_t qualified template;
  id int(10);
  cust varchar(20);
  lines int(5);
  dcl-ds line dim(5);
    sku char(6);
    qty packed(5);
    price packed(7: 2);
  end-ds;
end-ds;
dcl-ds orders likeds(order_t) dim(3) inz(*likeds);
dcl-s n int(10);
dcl-s i int(10);
dcl-s j int(10);
dcl-s grand packed(11: 2);
n = addOrder('Ann');
addLine(orders(n): 'A1': 2: 9.99);
addLine(orders(n): 'B2': 1: 100);
n = addOrder('Bob');
addLine(orders(n): 'C3': 10: 0.5);
for i = 1 to n;
  dsply (orders(i).cust + ': ' + %char(total(orders(i))));
  grand += total(orders(i));
endfor;
dsply %char(grand);
orders(3) = orders(1);
orders(3).line(1).qty = 99;
dsply (%char(orders(1).line(1).qty) + ' ' + %char(orders(3).line(1).qty));
if orders(1) <> orders(3);
  dsply 'different';
endif;
dsply %char(%size(orders: *all));
reset orders;
dsply ('[' + orders(1).cust + ']' + %char(orders(2).id));
return;
dcl-proc addOrder;
  dcl-pi *n int(10);
    who varchar(20) const;
  end-pi;
  dcl-s count int(10) static;
  count += 1;
  clear orders(count);
  orders(count).id = count * 100;
  orders(count).cust = who;
  return count;
end-proc;
dcl-proc addLine;
  dcl-pi *n;
    o likeds(order_t);
    sku char(6) const;
    qty packed(5) const;
    price packed(7: 2) const;
  end-pi;
  o.lines += 1;
  o.line(o.lines).sku = sku;
  o.line(o.lines).qty = qty;
  o.line(o.lines).price = price;
end-proc;
dcl-proc total;
  dcl-pi *n packed(11: 2);
    o likeds(order_t) const;
  end-pi;
  dcl-s k int(5);
  dcl-s t packed(11: 2);
  for k = 1 to o.lines;
    t += o.line(k).qty * o.line(k).price;
  endfor;
  return t;
end-proc;
::END
::resource c0W
DSPLY  Ann: 119.98
DSPLY  Bob: 5.00
DSPLY  124.98
DSPLY  2 99
DSPLY  different
DSPLY  279
DSPLY  []0
::END
::resource c1
/* CRTBNDRPG: PGM */
     H DATEDIT(*DMY/) DECEDIT('0,') OPTION(*SRCSTMT)
     D today           s               d   inz(d'2027-01-02')
     D amount          s             11p 2 inz(-1234.5)
     D isod            s             10a
     D num             s              8s 0
     D ok              s               n
     D wk              ds
     D  yy                            4s 0
     D  mm                            2s 0
     D  dd                            2s 0
     D  ymd                           8s 0 overlay(wk:1)
     C                   move      today         num
     C     num           dsply
     C                   eval      isod = %char(today:*eur)
     C     isod          dsply
     C                   eval      ymd = %dec(today:*iso)
     C     dd            dsply
     C                   eval      isod = %editw(ymd:'    -  -  ')
     C     isod          dsply
     C                   eval      isod = %editc(amount:'L')
     C     isod          dsply
     C                   extrct    today:*m      mm
     C     mm            dsply
     C     *iso          test(de)                isod
     C                   if        %error
     C     'no date'     dsply
     C                   endif
     C     today         adddur    45:*d         today
     C     today         dsply
     C     today         subdur    d'2027-01-02' num:*d
     C     num           dsply
     C                   z-add     0             num
     C                   do        3             mm
     C                   add       mm            num
     C                   enddo
     C     num           dsply
     C     num           comp      6                                  505152
     C                   if        *in52 and not *in50
     C     'equal'       dsply
     C                   endif
     C                   select
     C                   when      num > 10
     C     'big'         dsply
     C                   when      num = 6
     C     'six'         dsply
     C                   endsl
     C     ';'           scan      'a;b;c'       mm
     C                   movel(p)  'x'           isod
     C     isod          dsply
     C                   seton                                        lr
::END
::resource c1W
DSPLY  20270102
DSPLY  02.01.2027
DSPLY   2
DSPLY  2027-01-02
DSPLY       1234,
DSPLY   1
DSPLY  no date
DSPLY  2027-02-16
DSPLY        45
DSPLY         6
DSPLY  equal
DSPLY  six
DSPLY  x
::END
::resource c2
/* CRTBNDRPG: PGM */
**free
dcl-s p pointer;
dcl-ds node qualified based(p);
  value int(10);
  next pointer;
end-ds;
dcl-s head pointer inz(*null);
dcl-s tail pointer;
dcl-s i int(10);
dcl-s sum int(10);
for i = 1 to 5;
  p = %alloc(%size(node));
  node.value = i * i;
  node.next = head;
  head = p;
endfor;
p = head;
dow p <> *null;
  sum += node.value;
  dsply %char(node.value);
  tail = node.next;
  dealloc(n) p;
  p = tail;
enddo;
dsply %char(sum);
monitor;
  p = *null;
  i = node.value;
on-error 222;
  dsply 'pointer not set';
endmon;
return;
::END
::resource c2W
DSPLY  25
DSPLY  16
DSPLY  9
DSPLY  4
DSPLY  1
DSPLY  55
DSPLY  pointer not set
::END
::resource c3
/* CRTBNDRPG: PGM */
**free
ctl-opt main(start);
dcl-enum color qualified;
  red 'R';
  green 'G';
end-enum;
dcl-ds status_t qualified template;
  code char(1);
  text varchar(30);
end-ds;
dcl-proc start;
  dcl-ds s likeds(status_t);
  dcl-s when timestamp inz(z'2027-01-02-23.59.58.500000');
  dcl-s t time;
  dcl-s r float(8);
  dcl-s u uns(20);
  dcl-s b ind;
  s = lookup(color.green);
  dsply (s.code + '/' + s.text);
  s = lookup('?');
  dsply (s.code + '/' + s.text);
  when += %seconds(3);
  dsply %char(when);
  t = %time(when);
  dsply %char(t: *usa);
  dsply %char(%diff(when: %timestamp(d'2027-01-01'): *minutes));
  r = 2 ** 0.5;
  dsply %editc(%dech(r: 9: 5): 'X');
  u = 18446744073709551615;
  dsply %char(u);
  monitor;
    u += 1;
  on-error;
    dsply ('overflow ' + %char(%status));
  endmon;
  b = (r > 1.41) and not (r > 1.42);
  dsply b;
  dsply %char(%rem(-7: 3)) ;
  dsply %char(%div(-7: 3));
  if %bitand(x'0f': x'3c') = x'0c';
    dsply 'bits';
  endif;
  on-exit;
    dsply 'bye';
end-proc;
dcl-proc lookup;
  dcl-pi *n likeds(status_t);
    c char(1) const;
  end-pi;
  dcl-ds r likeds(status_t) inz;
  r.code = c;
  select c;
    when-is color.red;
      r.text = 'stop';
    when-is color.green;
      r.text = 'go';
    other;
      r.text = 'unknown ' + c;
  endsl;
  return r;
end-proc;
::END
::resource c3W
DSPLY  G/go
DSPLY  ?/unknown ?
DSPLY  2027-01-03-00.00.01.500000
DSPLY  12:00 AM
DSPLY  2880
DSPLY  000141421
DSPLY  18446744073709551615
DSPLY  overflow 103
DSPLY  1
DSPLY  -1
DSPLY  -2
DSPLY  bits
DSPLY  bye
::END
::resource c4
/* CRTPF: TRANS */
     A          R TRANSR
     A            TACCT          6A
     A            TDATE          8S 0
     A            TAMT           9P 2
     A          K TACCT
     A          K TDATE
/* CRTPF: TOTALS */
     A                                      UNIQUE
     A          R TOTALR
     A            TACCT          6A
     A            TOTAMT        11P 2
     A            TCOUNT         5P 0
     A          K TACCT
/* CRTBNDRPG: FILLER */
     FTRANS     O    E           K DISK
     C                   do        6             i                 3 0
     C                   if        %rem(i:2) = 0
     C                   eval      TACCT = 'EVEN'
     C                   else
     C                   eval      TACCT = 'ODD'
     C                   endif
     C                   eval      TDATE = 20270100 + i
     C                   eval      TAMT = i * 10.25
     C                   write     TRANSR
     C                   enddo
     C                   seton                                        lr
/* CRTCLPGM: PGM */
PGM
CALL FILLER
CALL REPORT
CALL SHOW
ENDPGM
/* CRTBNDRPG: REPORT */
     FTRANS     IP   E           K DISK
     FTOTALS    UF A E           K DISK    RENAME(TOTALR:TR)
     FQSYSPRT   O    F  132        PRINTER OFLIND(*INOF)
     D acc             s              6a
     ITRANSR        01
     I                                          TACCT         L1
     C                   add       TAMT          sum              11 2
     C                   add       1             cnt               5 0
     C                   eval      acc = TACCT
     CL1   acc           chain     TR                                 90
     CL1                 if        *in90
     CL1                 clear                   TR
     CL1                 eval      TACCT = acc
     CL1                 eval      TOTAMT = sum
     CL1                 eval      TCOUNT = cnt
     CL1                 write     TR
     CL1                 else
     CL1                 eval      TOTAMT += sum
     CL1                 eval      TCOUNT += cnt
     CL1                 update    TR
     CL1                 endif
     OQSYSPRT   H    1P                     2  1
     O                                           20 'TOTALS BY ACCOUNT'
     O          D    01                     1
     O                       TACCT               10
     O                       TDATE         Y     22
     O                       TAMT          J     36
     O          T    L1                     2
     O                                           10 'TOTAL'
     O                       sum           JB    36
     O                       cnt           ZB    42
     O          T    LR                     1
     O                                           10 'END'
/* CRTBNDRPG: SHOW */
**free
dcl-f TOTALS keyed;
read TOTALS;
dow not %eof;
  dsply (%trim(TACCT) + ' ' + %char(TOTAMT) + ' ' + %char(TCOUNT));
  read TOTALS;
enddo;
return;
::END
::resource c4W
   TOTALS BY ACCOUNT

    EVEN    20/27/0102        20.50
    EVEN    20/27/0104        41.00
    EVEN    20/27/0106        61.50
     TOTAL                   123.00      3

    ODD     20/27/0101        10.25
    ODD     20/27/0103        30.75
    ODD     20/27/0105        51.25
     TOTAL                    92.25      3

       END
DSPLY  EVEN 123.00 3
DSPLY  ODD 92.25 3
::END
::resource c5
/* CRTPF: TRANS */
     A          R TRANSR
     A            ACCT           4A
     A            AMT            5P 0
/* CRTRPGPGM: FILL */
     FTRANS   O   E                    DISK                      A
     C                     DO   5         I       30
     C           I         IFLT 4
     C                     MOVEL'AAAA'    ACCT
     C                     ELSE
     C                     MOVEL'BBBB'    ACCT
     C                     END
     C                     Z-ADDI         AMT
     C                     WRITETRANSR
     C                     END
     C                     SETON                     LR
/* CRTRPGPGM: REP */
     FTRANS   IP  E                    DISK
     FQSYSPRT O   F     132            PRINTER
     ITRANSR      01
     I                                              ACCT  L1
     C   01                ADD  AMT       SUM     70
     CL1         SUM       IFGT 8
     CL1                   MOVEL'BIG'     TEXT    8 P
     CL1                   ELSE
     CL1                   MOVEL'SMALL'   TEXT      P
     CL1                   END
     CL1         1         DO   2         K       10
     CL1                   ADD  K         CNT     30
     CL1                   END
     OQSYSPRT T 1      L1
     O                         ACCT      4
     O                         TEXT     14
     O                         SUM   JB 24
     O                         CNT   Z  30
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
::END
::resource c5W

AAAA  SMALL           6      3
BBBB  BIG             9      6
::END
::resource c6
/* CRTBNDRPG: PGM */
**free
dcl-pr abs_ int(10) extproc('abs');
  n int(10) value;
end-pr;
dcl-pr tolower int(10) extproc('tolower');
  c int(10) value;
end-pr;
dcl-pr toupper int(10) extproc('toupper');
  c int(10) value;
end-pr;
dcl-ds *n;
  ch char(1) pos(4);
  n int(10) pos(1);
end-ds;
dsply abs_(-7);
n = 0;
ch = 'q';
n = toupper(n);
dsply ch;
return;
::END
::resource c6W
DSPLY           7
DSPLY  Q
::END
::resource c7
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            3S 0
     A            CNAM           8A
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            3P 0
     A            OAMT           5P 2
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
dcl-f ORD usage(*output);
cust_(1:'Ann');
cust_(2:'Bob');
cust_(4:'Cid');
cust_(5:'Dan');
ord_(1:10);
ord_(1:11.5);
ord_(3:33);
ord_(5:50);
ord_(5:51);
ord_(9:90);
return;
dcl-proc cust_;
  dcl-pi *n;
    n packed(3) const;
    t char(8) const;
  end-pi;
  CNO = n;
  CNAM = t;
  write CUSTR;
end-proc;
dcl-proc ord_;
  dcl-pi *n;
    n packed(3) const;
    a packed(5:2) const;
  end-pi;
  ONO = n;
  OAMT = a;
  write ORDR;
end-proc;
/* CRTRPGPGM: REP */
     FCUST    IP  E                    DISK
     FORD     IS  E                    DISK
     FQSYSPRT O   F     132            PRINTER
     ICUSTR       01
     I                                              CNO     M1
     IORDR        02
     I                                              ONO     M1
     C   02                ADD  OAMT      TOT     72
     OQSYSPRT D 1      01
     O                         CNO        5
     O                         CNAM      15
     O                                   22 'CUST'
     OQSYSPRT D 1      02
     O                         ONO        5
     O                         CNAM      15
     O                                   22 'ORD'
     O                         OAMT  J   32
     OQSYSPRT D 1      MR
     O                                   10 '   MATCH'
     OQSYSPRT T 1      LR
     O                         TOT   J   32
::END
::resource c7W

  001  Ann        CUST
     MATCH
  001  Ann         ORD    10.00
     MATCH
  001  Ann         ORD    11.50
     MATCH
  002  Bob        CUST
  003  Bob         ORD    33.00
  004  Cid        CUST
  005  Dan        CUST
     MATCH
  005  Dan         ORD    50.00
     MATCH
  005  Dan         ORD    51.00
     MATCH
  009  Dan         ORD    90.00
                         245.50
::END
::resource c8
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            3S 0
     A            CNAM           8A
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            3P 0
     A            OAMT           5P 2
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
dcl-f ORD usage(*output);
cust_(1:'Ann');
cust_(2:'Bob');
cust_(4:'Cid');
cust_(5:'Dan');
ord_(1:10);
ord_(1:11.5);
ord_(3:33);
ord_(5:50);
ord_(5:51);
ord_(9:90);
return;
dcl-proc cust_;
  dcl-pi *n;
    n packed(3) const;
    t char(8) const;
  end-pi;
  CNO = n;
  CNAM = t;
  write CUSTR;
end-proc;
dcl-proc ord_;
  dcl-pi *n;
    n packed(3) const;
    a packed(5:2) const;
  end-pi;
  ONO = n;
  OAMT = a;
  write ORDR;
end-proc;
/* CRTRPGPGM: REP */
     FCUST    IP  E                    DISK
     FORD     IS  E                    DISK
     FQSYSPRT O   F     132            PRINTER
     ICUSTR       01
     I                                              CNO
     IORDR        02
     I                                              ONO
     C   02                ADD  OAMT      TOT     72
     OQSYSPRT D 1      01
     O                         CNO        5
     O                         CNAM      15
     O                                   22 'CUST'
     OQSYSPRT D 1      02
     O                         ONO        5
     O                         CNAM      15
     O                                   22 'ORD'
     O                         OAMT  J   32
     OQSYSPRT D 1      MR
     O                                   10 '   MATCH'
     OQSYSPRT T 1      LR
     O                         TOT   J   32
::END
::resource c8W

  001  Ann        CUST
  002  Bob        CUST
  004  Cid        CUST
  005  Dan        CUST
  001  Dan         ORD    10.00
  001  Dan         ORD    11.50
  003  Dan         ORD    33.00
  005  Dan         ORD    50.00
  005  Dan         ORD    51.00
  009  Dan         ORD    90.00
                         245.50
::END
::resource c9
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            3S 0
     A            CNAM           8A
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            3P 0
     A            OAMT           5P 2
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
dcl-f ORD usage(*output);
cust_(1:'Ann');
cust_(2:'Bob');
cust_(4:'Cid');
cust_(5:'Dan');
ord_(1:10);
ord_(1:11.5);
ord_(3:33);
ord_(5:50);
ord_(5:51);
ord_(9:90);
return;
dcl-proc cust_;
  dcl-pi *n;
    n packed(3) const;
    t char(8) const;
  end-pi;
  CNO = n;
  CNAM = t;
  write CUSTR;
end-proc;
dcl-proc ord_;
  dcl-pi *n;
    n packed(3) const;
    a packed(5:2) const;
  end-pi;
  ONO = n;
  OAMT = a;
  write ORDR;
end-proc;
/* CRTRPGPGM: REP */
     FCUST    IPE E                    DISK
     FORD     IS  E                    DISK
     FQSYSPRT O   F     132            PRINTER
     ICUSTR       01
     I                                              CNO     M1
     IORDR        02
     I                                              ONO     M1
     C   02                ADD  OAMT      TOT     72
     OQSYSPRT D 1      01
     O                         CNO        5
     O                         CNAM      15
     O                                   22 'CUST'
     OQSYSPRT D 1      02
     O                         ONO        5
     O                         CNAM      15
     O                                   22 'ORD'
     O                         OAMT  J   32
     OQSYSPRT D 1      MR
     O                                   10 '   MATCH'
     OQSYSPRT T 1      LR
     O                         TOT   J   32
::END
::resource c9W

  001  Ann        CUST
     MATCH
  001  Ann         ORD    10.00
     MATCH
  001  Ann         ORD    11.50
     MATCH
  002  Bob        CUST
  003  Bob         ORD    33.00
  004  Cid        CUST
  005  Dan        CUST
     MATCH
  005  Dan         ORD    50.00
     MATCH
  005  Dan         ORD    51.00
     MATCH
                         155.50
::END
::resource c10
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            3S 0
     A            CNAM           8A
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            3P 0
     A            OAMT           5P 2
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
dcl-f ORD usage(*output);
cust_(1:'Ann');
cust_(2:'Bob');
cust_(4:'Cid');
cust_(5:'Dan');
ord_(1:10);
ord_(1:11.5);
ord_(3:33);
ord_(5:50);
ord_(5:51);
ord_(9:90);
return;
dcl-proc cust_;
  dcl-pi *n;
    n packed(3) const;
    t char(8) const;
  end-pi;
  CNO = n;
  CNAM = t;
  write CUSTR;
end-proc;
dcl-proc ord_;
  dcl-pi *n;
    n packed(3) const;
    a packed(5:2) const;
  end-pi;
  ONO = n;
  OAMT = a;
  write ORDR;
end-proc;
/* CRTRPGPGM: REP */
     FCUST    IPE E                    DISK
     FORD     IS  E                    DISK
     FQSYSPRT O   F     132            PRINTER
     ICUSTR       01
     I                                              CNO
     IORDR        02
     I                                              ONO
     C   02                ADD  OAMT      TOT     72
     OQSYSPRT D 1      01
     O                         CNO        5
     O                         CNAM      15
     O                                   22 'CUST'
     OQSYSPRT D 1      02
     O                         ONO        5
     O                         CNAM      15
     O                                   22 'ORD'
     O                         OAMT  J   32
     OQSYSPRT D 1      MR
     O                                   10 '   MATCH'
     OQSYSPRT T 1      LR
     O                         TOT   J   32
::END
::resource c10W

  001  Ann        CUST
  002  Bob        CUST
  004  Cid        CUST
  005  Dan        CUST
                            .00
::END
::resource c11
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            3S 0
     A            CNAM           8A
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            3S 0
     A            OAMT           5P 2
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
dcl-f ORD usage(*output);
cust_(1:'Ann');
cust_(2:'Bob');
cust_(4:'Cid');
cust_(5:'Dan');
ord_(1:10);
ord_(1:11.5);
ord_(3:33);
ord_(5:50);
ord_(5:51);
ord_(9:90);
return;
dcl-proc cust_;
  dcl-pi *n;
    n packed(3) const;
    t char(8) const;
  end-pi;
  CNO = n;
  CNAM = t;
  write CUSTR;
end-proc;
dcl-proc ord_;
  dcl-pi *n;
    n packed(3) const;
    a packed(5:2) const;
  end-pi;
  ONO = n;
  OAMT = a;
  write ORDR;
end-proc;
/* CRTRPGPGM: REP */
     FCUST    IP  E                    DISK
     FORD     IS  E                    DISK
     FQSYSPRT O   F     132            PRINTER
     ICUSTR       01
     I                                              CNO   L1M1
     IORDR        02
     I                                              ONO   L1M1
     C   02                ADD  OAMT      TOT     72
     CL1                   ADD  1         GRP     30
     OQSYSPRT D 1      01
     O                         CNO        5
     O                         CNAM      15
     O                                   22 'CUST'
     OQSYSPRT D 1      02
     O                         ONO        5
     O                         CNAM      15
     O                                   22 'ORD'
     O                         OAMT  J   32
     OQSYSPRT D 1      MR
     O                                   10 '   MATCH'
     OQSYSPRT T 1      LR
     O                         TOT   J   32
     OQSYSPRT T 1      L1
     O                                   10 'L1 TOTAL'
     O                         GRP   Z  14
::END
::resource c11W

  001  Ann        CUST
     MATCH
  001  Ann         ORD    10.00
     MATCH
  001  Ann         ORD    11.50
     MATCH
  L1 TOTAL   1
  002  Bob        CUST
  L1 TOTAL   2
  003  Bob         ORD    33.00
  L1 TOTAL   3
  004  Cid        CUST
  L1 TOTAL   4
  005  Dan        CUST
     MATCH
  005  Dan         ORD    50.00
     MATCH
  005  Dan         ORD    51.00
     MATCH
  L1 TOTAL   5
  009  Dan         ORD    90.00
                         245.50
  L1 TOTAL   6
::END
::resource c12
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            3S 0
     A            CNAM           8A
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            3P 0
     A            OAMT           5P 2
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
dcl-f ORD usage(*output);
cust_(1:'Ann');
cust_(2:'Bob');
cust_(4:'Cid');
cust_(5:'Dan');
ord_(1:10);
ord_(1:11.5);
ord_(0:33);
ord_(5:50);
ord_(5:51);
ord_(9:90);
return;
dcl-proc cust_;
  dcl-pi *n;
    n packed(3) const;
    t char(8) const;
  end-pi;
  CNO = n;
  CNAM = t;
  write CUSTR;
end-proc;
dcl-proc ord_;
  dcl-pi *n;
    n packed(3) const;
    a packed(5:2) const;
  end-pi;
  ONO = n;
  OAMT = a;
  write ORDR;
end-proc;
/* CRTRPGPGM: REP */
     FCUST    IP  E                    DISK
     FORD     IS  E                    DISK
     FQSYSPRT O   F     132            PRINTER
     ICUSTR       01
     I                                              CNO     M1
     IORDR        02
     I                                              ONO     M1
     C   02                ADD  OAMT      TOT     72
     OQSYSPRT D 1      01
     O                         CNO        5
     O                         CNAM      15
     O                                   22 'CUST'
     OQSYSPRT D 1      02
     O                         ONO        5
     O                         CNAM      15
     O                                   22 'ORD'
     O                         OAMT  J   32
     OQSYSPRT D 1      MR
     O                                   10 '   MATCH'
     OQSYSPRT T 1      LR
     O                         TOT   J   32
::END
::resource c12W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program REP ended with an error.

  001  Ann        CUST
     MATCH
  001  Ann         ORD    10.00
     MATCH
  001  Ann         ORD    11.50
     MATCH
::END
::resource c13
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            3S 0
     A            CNAM           8A
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            3P 0
     A            OAMT           5P 2
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
dcl-f ORD usage(*output);
cust_(1:'Ann');
cust_(2:'Bob');
cust_(4:'Cid');
cust_(5:'Dan');
ord_(1:10);
ord_(1:11.5);
ord_(3:33);
ord_(5:50);
ord_(5:51);
ord_(9:90);
return;
dcl-proc cust_;
  dcl-pi *n;
    n packed(3) const;
    t char(8) const;
  end-pi;
  CNO = n;
  CNAM = t;
  write CUSTR;
end-proc;
dcl-proc ord_;
  dcl-pi *n;
    n packed(3) const;
    a packed(5:2) const;
  end-pi;
  ONO = n;
  OAMT = a;
  write ORDR;
end-proc;
/* CRTRPGPGM: REP */
     FCUST    IP  E                    DISK
     FORD     IS  E                    DISK
     FQSYSPRT O   F     132            PRINTER
     ICUSTR       01
     I                                              CNO
     IORDR        02
     I                                              ONO
     C   01      CNO       IFEQ 2
     C                     FORCEORD
     C                     END
     OQSYSPRT D 1      01
     O                         CNO        5
     O                         CNAM      15
     O                                   22 'CUST'
     OQSYSPRT D 1      02
     O                         ONO        5
     O                         CNAM      15
     O                                   22 'ORD'
     O                         OAMT  J   32
     OQSYSPRT D 1      MR
     O                                   10 '   MATCH'
     OQSYSPRT T 1      LR
::END
::resource c13W

  001  Ann        CUST
  002  Bob        CUST
  001  Bob         ORD    10.00
  004  Cid        CUST
  005  Dan        CUST
  001  Dan         ORD    11.50
  003  Dan         ORD    33.00
  005  Dan         ORD    50.00
  005  Dan         ORD    51.00
  009  Dan         ORD    90.00
::END
::resource c14
/* CRTPF: CUST */
     A          R CUSTR
     A            CNO            3S 0
     A            CNAM           8A
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            3P 0
     A            OAMT           5P 2
/* CRTPF: EXTRA */
     A          R EXTR
     A            XNO            3S 0
     A            XT             5A
/* CRTCLPGM: PGM */
PGM
CALL FILL
CALL REP
ENDPGM
/* CRTBNDRPG: FILL */
**free
dcl-f CUST usage(*output);
dcl-f ORD usage(*output);
dcl-f EXTRA usage(*output);
cust_(1:'Ann');
cust_(2:'Bob');
cust_(4:'Cid');
cust_(5:'Dan');
XNO = 1;
XT = 'x1';
write EXTR;
XNO = 2;
XT = 'x2';
write EXTR;
XNO = 3;
XT = 'x3';
write EXTR;
ord_(1:10);
ord_(1:11.5);
ord_(3:33);
ord_(5:50);
ord_(5:51);
ord_(9:90);
return;
dcl-proc cust_;
  dcl-pi *n;
    n packed(3) const;
    t char(8) const;
  end-pi;
  CNO = n;
  CNAM = t;
  write CUSTR;
end-proc;
dcl-proc ord_;
  dcl-pi *n;
    n packed(3) const;
    a packed(5:2) const;
  end-pi;
  ONO = n;
  OAMT = a;
  write ORDR;
end-proc;
/* CRTBNDRPG: REP */
     FCUST      IP   E             DISK
     FORD       IS   E             DISK
     FEXTRA     IS   E             DISK
     D t               s             20a
     ICUSTR         01
     I                                          CNO             M1
     IORDR          02
     I                                          ONO             M1
     IEXTR          03
     I                                          XNO             M1
     C                   select
     C                   when      *in01
     C                   eval      t = 'CUST ' + %char(CNO)
     C                   when      *in02
     C                   eval      t = 'ORD ' + %char(ONO)
     C                   other
     C                   eval      t = 'EXTRA ' + %char(XNO)
     C                   endsl
     C                   if        *inmr
     C                   eval      t = %trim(t) + ' MR'
     C                   endif
     C     t             dsply
::END
::resource c14W
DSPLY  CUST 1 MR
DSPLY  ORD 1 MR
DSPLY  ORD 1 MR
DSPLY  EXTRA 1 MR
DSPLY  CUST 2 MR
DSPLY  EXTRA 2 MR
DSPLY  ORD 3
DSPLY  EXTRA 3
DSPLY  CUST 4
DSPLY  CUST 5 MR
DSPLY  ORD 5 MR
DSPLY  ORD 5 MR
DSPLY  ORD 9
::END

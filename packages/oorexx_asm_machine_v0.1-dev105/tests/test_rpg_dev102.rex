/* Since dev102: joined logical files, whole arrays in output records, *OMIT for procedures of modules.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "joined logical files: inner, with defaults, keys, RENAME, JREF, select",ran("c0"),"c0W"
call is "a join: a field of both files without JREF",ran("c1"),"c1W"
call is "a join: a key field of the second file",ran("c2"),"c2W"
call is "a join: join fields that are not alike",ran("c3"),"c3W"
call is "a join: JDUPSEQ",ran("c4"),"c4W"
call is "a join cannot be written",ran("c5"),"c5W"
call is "*OMIT for procedures of modules",ran("c6"),"c6W"
call is "whole arrays in output records: edit code, edit word, relative places, blank after",ran("c7"),"c7W"
call is "the program status structure with the text of the message, when the first error is one of the machine",ran("c8"),"c8W"
call is "dates and days of the week",ran("c9"),"c9W"
call is "recursion and a stack",ran("c10"),"c10W"
call is "%SPLIT and FOR-EACH",ran("c11"),"c11W"
call is "structures inside of structures",ran("c12"),"c12W"
call is "an array of structures inside of a structure",ran("c13"),"c13W"
call is "scanning and compile-time data",ran("c14"),"c14W"
call is "a program with a named interface and its prototype; %PARMNUM in the program",ran("c15"),"c15W"
call is "conditions over several lines, a structure by places",ran("c16"),"c16W"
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
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            5S 0
     A            CNO            5P 0
     A            AMT            7P 2
/* CRTPF: CUS */
     A                                      UNIQUE
     A          R CUSR
     A            CNO            5P 0
     A            NAME          10A
     A            CITY           8A
     A          K CNO
/* CRTLF: ORDCUS */
     A                                      JDFTVAL
     A          R JR                        JFILE(ORD CUS)
     A          J                           JOIN(1 2)
     A                                      JFLD(CNO CNO)
     A            ONO
     A            CNO                       JREF(ORD)
     A            NAME
     A            TOWN                      RENAME(CITY)
     A            AMT
     A          K ONO
/* CRTLF: INNERJ */
     A          R JR2                       JFILE(ORD CUS)
     A          J                           JOIN(ORD CUS)
     A                                      JFLD(CNO CNO)
     A            CNO                       JREF(1)
     A            NAME
     A            AMT
     A          K CNO                       DESCEND
     A          S AMT                       COMP(GT 1)
/* CRTBNDRPG: PGM */
     FORD       O    E             DISK
     FCUS       O    E             DISK
     FORDCUS    IF   E           K DISK    USROPN
     FINNERJ    IF   E             DISK    USROPN
      /free
       cno=1;
       name='Ann';
       city='Paisley';
       write cusr;
       cno=2;
       name='Bob';
       city='Ayr';
       write cusr;
       exsr put;
       close ord;
       open ordcus;
       read ordcus;
       dow not %eof(ordcus);
         dsply (%char(ono) + ' ' + name + town + ' ' + %char(amt));
         read ordcus;
       enddo;
       chain (30) jr;
       if %found;
         dsply ('found ' + name);
       endif;
       setgt (20) ordcus;
       readp ordcus;
       dsply %char(ono);
       open innerj;
       read innerj;
       dow not %eof(innerj);
         dsply (%char(cno) + ' ' + name + ' ' + %char(amt));
         read innerj;
       enddo;
       *inlr = *on;
       begsr put;
         ono=30;
         cno=2;
         amt=3.5;
         write ordr;
         ono=10;
         cno=1;
         amt=1;
         write ordr;
         ono=20;
         cno=9;
         amt=7;
         write ordr;
         ono=40;
         cno=1;
         amt=8;
         write ordr;
       endsr;
      /end-free
::END
::resource c0W
DSPLY  10 Ann       Paisley  1.00
DSPLY  20                    7.00
DSPLY  30 Bob       Ayr      3.50
DSPLY  40 Ann       Paisley  8.00
DSPLY  found Bob
DSPLY  20
DSPLY  2 Bob        3.50
DSPLY  1 Ann        8.00
::END
::resource c1
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            5S 0
     A            CNO            5P 0
     A            AMT            7P 2
/* CRTPF: CUS */
     A                                      UNIQUE
     A          R CUSR
     A            CNO            5P 0
     A            NAME          10A
     A            CITY           8A
     A          K CNO
/* CRTLF: ORDCUS */
     A                                      JDFTVAL
     A          R JR                        JFILE(ORD CUS)
     A          J                           JOIN(1 2)
     A                                      JFLD(CNO CNO)
     A            ONO
     A            CNO
     A            NAME
     A            TOWN                      RENAME(CITY)
     A            AMT
     A          K ONO
/* CRTLF: INNERJ */
     A          R JR2                       JFILE(ORD CUS)
     A          J                           JOIN(ORD CUS)
     A                                      JFLD(CNO CNO)
     A            CNO                       JREF(1)
     A            NAME
     A            AMT
     A          K CNO                       DESCEND
     A          S AMT                       COMP(GT 1)
/* CRTBNDRPG: PGM */
     FORD       O    E             DISK
     FCUS       O    E             DISK
     FORDCUS    IF   E           K DISK    USROPN
     FINNERJ    IF   E             DISK    USROPN
      /free
       cno=1;
       name='Ann';
       city='Paisley';
       write cusr;
       cno=2;
       name='Bob';
       city='Ayr';
       write cusr;
       exsr put;
       close ord;
       open ordcus;
       read ordcus;
       dow not %eof(ordcus);
         dsply (%char(ono) + ' ' + name + town + ' ' + %char(amt));
         read ordcus;
       enddo;
       chain (30) jr;
       if %found;
         dsply ('found ' + name);
       endif;
       setgt (20) ordcus;
       readp ordcus;
       dsply %char(ono);
       open innerj;
       read innerj;
       dow not %eof(innerj);
         dsply (%char(cno) + ' ' + name + ' ' + %char(amt));
         read innerj;
       enddo;
       *inlr = *on;
       begsr put;
         ono=30;
         cno=2;
         amt=3.5;
         write ordr;
         ono=10;
         cno=1;
         amt=1;
         write ordr;
         ono=20;
         cno=9;
         amt=7;
         write ordr;
         ono=40;
         cno=1;
         amt=8;
         write ordr;
       endsr;
      /end-free
::END
::resource c1W
BAD_OPERAND the field CNO is in both files 22
::END
::resource c2
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            5S 0
     A            CNO            5P 0
     A            AMT            7P 2
/* CRTPF: CUS */
     A                                      UNIQUE
     A          R CUSR
     A            CNO            5P 0
     A            NAME          10A
     A            CITY           8A
     A          K CNO
/* CRTLF: ORDCUS */
     A                                      JDFTVAL
     A          R JR                        JFILE(ORD CUS)
     A          J                           JOIN(1 2)
     A                                      JFLD(CNO CNO)
     A            ONO
     A            CNO                       JREF(ORD)
     A            NAME
     A            TOWN                      RENAME(CITY)
     A            AMT
     A          K NAME
/* CRTLF: INNERJ */
     A          R JR2                       JFILE(ORD CUS)
     A          J                           JOIN(ORD CUS)
     A                                      JFLD(CNO CNO)
     A            CNO                       JREF(1)
     A            NAME
     A            AMT
     A          K CNO                       DESCEND
     A          S AMT                       COMP(GT 1)
/* CRTBNDRPG: PGM */
     FORD       O    E             DISK
     FCUS       O    E             DISK
     FORDCUS    IF   E           K DISK    USROPN
     FINNERJ    IF   E             DISK    USROPN
      /free
       cno=1;
       name='Ann';
       city='Paisley';
       write cusr;
       cno=2;
       name='Bob';
       city='Ayr';
       write cusr;
       exsr put;
       close ord;
       open ordcus;
       read ordcus;
       dow not %eof(ordcus);
         dsply (%char(ono) + ' ' + name + town + ' ' + %char(amt));
         read ordcus;
       enddo;
       chain (30) jr;
       if %found;
         dsply ('found ' + name);
       endif;
       setgt (20) ordcus;
       readp ordcus;
       dsply %char(ono);
       open innerj;
       read innerj;
       dow not %eof(innerj);
         dsply (%char(cno) + ' ' + name + ' ' + %char(amt));
         read innerj;
       enddo;
       *inlr = *on;
       begsr put;
         ono=30;
         cno=2;
         amt=3.5;
         write ordr;
         ono=10;
         cno=1;
         amt=1;
         write ordr;
         ono=20;
         cno=9;
         amt=7;
         write ordr;
         ono=40;
         cno=1;
         amt=8;
         write ordr;
       endsr;
      /end-free
::END
::resource c2W
BAD_OPERAND the key field NAME is not from the first file of the join 26
::END
::resource c3
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            5S 0
     A            CNO            5P 0
     A            AMT            7P 2
/* CRTPF: CUS */
     A                                      UNIQUE
     A          R CUSR
     A            CNO            5P 0
     A            NAME          10A
     A            CITY           8A
     A          K CNO
/* CRTLF: ORDCUS */
     A                                      JDFTVAL
     A          R JR                        JFILE(ORD CUS)
     A          J                           JOIN(1 2)
     A                                      JFLD(AMT CNO)
     A            ONO
     A            CNO                       JREF(ORD)
     A            NAME
     A            TOWN                      RENAME(CITY)
     A            AMT
     A          K ONO
/* CRTLF: INNERJ */
     A          R JR2                       JFILE(ORD CUS)
     A          J                           JOIN(ORD CUS)
     A                                      JFLD(CNO CNO)
     A            CNO                       JREF(1)
     A            NAME
     A            AMT
     A          K CNO                       DESCEND
     A          S AMT                       COMP(GT 1)
/* CRTBNDRPG: PGM */
     FORD       O    E             DISK
     FCUS       O    E             DISK
     FORDCUS    IF   E           K DISK    USROPN
     FINNERJ    IF   E             DISK    USROPN
      /free
       cno=1;
       name='Ann';
       city='Paisley';
       write cusr;
       cno=2;
       name='Bob';
       city='Ayr';
       write cusr;
       exsr put;
       close ord;
       open ordcus;
       read ordcus;
       dow not %eof(ordcus);
         dsply (%char(ono) + ' ' + name + town + ' ' + %char(amt));
         read ordcus;
       enddo;
       chain (30) jr;
       if %found;
         dsply ('found ' + name);
       endif;
       setgt (20) ordcus;
       readp ordcus;
       dsply %char(ono);
       open innerj;
       read innerj;
       dow not %eof(innerj);
         dsply (%char(cno) + ' ' + name + ' ' + %char(amt));
         read innerj;
       enddo;
       *inlr = *on;
       begsr put;
         ono=30;
         cno=2;
         amt=3.5;
         write ordr;
         ono=10;
         cno=1;
         amt=1;
         write ordr;
         ono=20;
         cno=9;
         amt=7;
         write ordr;
         ono=40;
         cno=1;
         amt=8;
         write ordr;
       endsr;
      /end-free
::END
::resource c3W
BAD_OPERAND JFLD: the fields AMT and CNO are not alike 19
::END
::resource c4
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            5S 0
     A            CNO            5P 0
     A            AMT            7P 2
/* CRTPF: CUS */
     A                                      UNIQUE
     A          R CUSR
     A            CNO            5P 0
     A            NAME          10A
     A            CITY           8A
     A          K CNO
/* CRTLF: ORDCUS */
     A                                      JDFTVAL
     A          R JR                        JFILE(ORD CUS)
     A          J                           JOIN(1 2)
     A                                      JFLD(CNO CNO) JDUPSEQ(NAME)
     A            ONO
     A            CNO                       JREF(ORD)
     A            NAME
     A            TOWN                      RENAME(CITY)
     A            AMT
     A          K ONO
/* CRTLF: INNERJ */
     A          R JR2                       JFILE(ORD CUS)
     A          J                           JOIN(ORD CUS)
     A                                      JFLD(CNO CNO)
     A            CNO                       JREF(1)
     A            NAME
     A            AMT
     A          K CNO                       DESCEND
     A          S AMT                       COMP(GT 1)
/* CRTBNDRPG: PGM */
     FORD       O    E             DISK
     FCUS       O    E             DISK
     FORDCUS    IF   E           K DISK    USROPN
     FINNERJ    IF   E             DISK    USROPN
      /free
       cno=1;
       name='Ann';
       city='Paisley';
       write cusr;
       cno=2;
       name='Bob';
       city='Ayr';
       write cusr;
       exsr put;
       close ord;
       open ordcus;
       read ordcus;
       dow not %eof(ordcus);
         dsply (%char(ono) + ' ' + name + town + ' ' + %char(amt));
         read ordcus;
       enddo;
       chain (30) jr;
       if %found;
         dsply ('found ' + name);
       endif;
       setgt (20) ordcus;
       readp ordcus;
       dsply %char(ono);
       open innerj;
       read innerj;
       dow not %eof(innerj);
         dsply (%char(cno) + ' ' + name + ' ' + %char(amt));
         read innerj;
       enddo;
       *inlr = *on;
       begsr put;
         ono=30;
         cno=2;
         amt=3.5;
         write ordr;
         ono=10;
         cno=1;
         amt=1;
         write ordr;
         ono=20;
         cno=9;
         amt=7;
         write ordr;
         ono=40;
         cno=1;
         amt=8;
         write ordr;
       endsr;
      /end-free
::END
::resource c4W
NOT_MODELLED the keyword JDUPSEQ of a join 19
::END
::resource c5
/* CRTPF: ORD */
     A          R ORDR
     A            ONO            5S 0
     A            CNO            5P 0
     A            AMT            7P 2
/* CRTPF: CUS */
     A                                      UNIQUE
     A          R CUSR
     A            CNO            5P 0
     A            NAME          10A
     A            CITY           8A
     A          K CNO
/* CRTLF: ORDCUS */
     A                                      JDFTVAL
     A          R JR                        JFILE(ORD CUS)
     A          J                           JOIN(1 2)
     A                                      JFLD(CNO CNO)
     A            ONO
     A            CNO                       JREF(ORD)
     A            NAME
     A            TOWN                      RENAME(CITY)
     A            AMT
     A          K ONO
/* CRTLF: INNERJ */
     A          R JR2                       JFILE(ORD CUS)
     A          J                           JOIN(ORD CUS)
     A                                      JFLD(CNO CNO)
     A            CNO                       JREF(1)
     A            NAME
     A            AMT
     A          K CNO                       DESCEND
     A          S AMT                       COMP(GT 1)
/* CRTBNDRPG: PGM */
     FORD       O    E             DISK
     FCUS       O    E             DISK
     FORDCUS    IF A E           K DISK    USROPN
     FINNERJ    IF   E             DISK    USROPN
      /free
       cno=1;
       name='Ann';
       city='Paisley';
       write cusr;
       cno=2;
       name='Bob';
       city='Ayr';
       write cusr;
       exsr put;
       open ordcus;
       write jr;
       close ord;
       open ordcus;
       read ordcus;
       dow not %eof(ordcus);
         dsply (%char(ono) + ' ' + name + town + ' ' + %char(amt));
         read ordcus;
       enddo;
       chain (30) jr;
       if %found;
         dsply ('found ' + name);
       endif;
       setgt (20) ordcus;
       readp ordcus;
       dsply %char(ono);
       open innerj;
       read innerj;
       dow not %eof(innerj);
         dsply (%char(cno) + ' ' + name + ' ' + %char(amt));
         read innerj;
       enddo;
       *inlr = *on;
       begsr put;
         ono=30;
         cno=2;
         amt=3.5;
         write ordr;
         ono=10;
         cno=1;
         amt=1;
         write ordr;
         ono=20;
         cno=9;
         amt=7;
         write ordr;
         ono=40;
         cno=1;
         amt=8;
         write ordr;
       endsr;
      /end-free
::END
::resource c5W
BAD_OPERAND does WRITE to the join ORDCUS
::END
::resource c6
/* CRTBNDRPG: PGM */
**free
dcl-pr find ind;
  key char(5) const options(*omit);
  name varchar(20) options(*omit);
  n int(10) options(*omit : *nopass);
end-pr;
dcl-s v varchar(20) inz('in');
dcl-s n int(10) inz(1);
if find('abc' : v : n);
  dsply (v + %char(n));
endif;
if not find(*omit : *omit);
  dsply 'neither';
endif;
find(*omit : v : *omit);
dsply v;
find('x' : *omit : n);
dsply %char(n);
*inlr = *on;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc find export;
  dcl-pi *n ind;
    key char(5) const options(*omit);
    name varchar(20) options(*omit);
    n int(10) options(*omit : *nopass);
  end-pi;
  if not %omitted(name);
    name += '+';
    if not %omitted(key);
      name += %trim(key);
    endif;
  endif;
  if %passed(n);
    n += 10;
  endif;
  return not %omitted(key);
end-proc;
::END
::resource c6W
DSPLY  in+abc11
DSPLY  neither
DSPLY  in+abc+
DSPLY  21
::END
::resource c7
/* CRTBNDRPG: PGM */
     FQPRINT    O    F  132        PRINTER
     D A               S              5P 2 DIM(3)
     D C               S              2A   DIM(3) INZ('xy')
     C                   EVAL      A(1) = 1.5
     C                   EVAL      A(2) = -22.25
     C                   EVAL      A(3) = 333
     C                   EXCEPT    LIN
     C                   EXCEPT    LIN2
     C                   SETON                                        LR
     OQPRINT    E            LIN         1
     O                       A             J     40
     O                       C                   50
     O                       A                   70
     O          E            LIN2        1
     O                       C
     O                       A             3
     O                       C              B
     O                       A                   70 '   0.  '
     O          E            LIN2        1
     O                       C                   80
     O                       A                  100
::END
::resource c7W

                 1.50    22.25-  333.00     xyxyxy     001500222N33300
xyxyxy  1.50   22.25  333.00xyxyxy                  1.50  22.25 333.00
                                                                                     001500222N33300
::END
::resource c8
/* CRTBNDRPG: PGM */
**free
dcl-ds *n psds;
  pgm *proc;
  msgid char(7) pos(40);
  msgtxt char(80) pos(91);
  sts *status;
end-ds;
dcl-s a int(10);
dcl-s b int(10) inz(0);
dcl-s arr int(10) dim(3);
dcl-s c char(5) inz('12x');
monitor;
  a = 1 / b;
on-error;
  dsply (%trim(pgm) + ' ' + msgid + ' ' + %char(sts));
endmon;
monitor;
  a = 4;
  arr(a) = 1;
on-error 121;
  dsply ('121 ' + msgid);
endmon;
monitor;
  a = %int(c);
on-error 105;
  dsply ('105 ' + msgid);
endmon;
*inlr = *on;
::END
::resource c8W
DSPLY  PGM MCH1211 102
DSPLY  121 RNX0121
DSPLY  105 RNX0105
::END
::resource c9
/* CRTBNDRPG: PGM */
**free
dcl-s d date;
dcl-s ds char(10);
dcl-s n packed(8:0);
dcl-s i int(10);
dcl-s names char(9) dim(7) ctdata perrcd(7);
ds = '12/31/2026';
d = %date(ds : *usa);
n = %dec(d : *iso);
dsply %char(n);
d = %date(n : *iso) + %days(1);
dsply %char(d : *usa);
i = %rem(%diff(d : d'1899-12-31' : *days) : 7);
dsply names(i + 1);
test(de) *mdy '13/01/27';
if %error();
  dsply 'bad';
endif;
test(de) *dmy '13/01/27';
if not %error();
  dsply 'good';
endif;
d = %date() ;
if %subdt(d : *years) >= 2026;
  dsply 'now';
endif;
dsply %char(%diff(d'2027-03-01' : d'2026-01-31' : *months));
*inlr = *on;
**ctdata names
Sunday   Monday   Tuesday  WednesdayThursday Friday   Saturday
::END
::resource c9W
DSPLY  20261231
DSPLY  01/01/2027
DSPLY  Friday
DSPLY  bad
DSPLY  good
DSPLY  now
DSPLY  13
::END
::resource c10
/* CRTBNDRPG: PGM */
**free
dcl-ds stack qualified;
  top int(10) inz(0);
  item int(10) dim(20);
end-ds;
dcl-s x int(10);
push(5);
push(7);
push(pop() + pop());
dsply %char(pop());
monitor;
  x = pop();
on-error *program;
  dsply 'empty';
endmon;
dsply %char(fact(10));
dsply %char(gcd(84 : 36));
dsply rev('hello');
*inlr = *on;

dcl-proc push;
  dcl-pi *n;
    v int(10) value;
  end-pi;
  stack.top += 1;
  stack.item(stack.top) = v;
end-proc;
dcl-proc pop;
  dcl-pi *n int(10) end-pi;
  stack.top -= 1;
  return stack.item(stack.top + 1);
end-proc;
dcl-proc fact;
  dcl-pi *n int(20);
    n int(10) value;
  end-pi;
  if n <= 1;
    return 1;
  endif;
  return n * fact(n - 1);
end-proc;
dcl-proc gcd;
  dcl-pi *n int(10);
    a int(10) value;
    b int(10) value;
  end-pi;
  dow b <> 0;
    a = %rem(a : b);
    if a = 0;
      return b;
    endif;
    b = %rem(b : a);
  enddo;
  return a;
end-proc;
dcl-proc rev;
  dcl-pi *n varchar(50);
    s varchar(50) const;
  end-pi;
  if %len(s) <= 1;
    return s;
  endif;
  return rev(%subst(s : 2)) + %subst(s : 1 : 1);
end-proc;
::END
::resource c10W
DSPLY  12
DSPLY  empty
DSPLY  3628800
DSPLY  12
DSPLY  olleh
::END
::resource c11
/* CRTBNDRPG: PGM */
**free
dcl-s text char(50) inz('Name=Bob;Age=42;City=Paisley');
dcl-s pairs varchar(30) dim(10);
dcl-s pair varchar(30);
dcl-s key varchar(10);
dcl-s val varchar(20);
dcl-s pos int(5);
pairs = %split(%trim(text) : ';');
for-each pair in pairs;
  if pair = '';
    leave;
  endif;
  pos = %scan('=' : pair);
  key = %subst(pair : 1 : pos - 1);
  val = %subst(pair : pos + 1);
  select;
    when key = 'Age';
      dsply ('age ' + %char(%int(val) + 1));
    when key = 'City' and %scan('ley' : val) > 0;
      dsply %upper(val);
    when key <> '';
      dsply (key + '>' + val);
  endsl;
endfor;
*inlr = *on;
::END
::resource c11W
DSPLY  Name>Bob
DSPLY  age 43
DSPLY  PAISLEY
::END
::resource c12
/* CRTBNDRPG: PGM */
**free
dcl-ds t_line qualified template;
  item char(5);
  qty int(5);
end-ds;
dcl-ds order qualified inz;
  id int(10);
  cnt int(5);
  dcl-ds lines likeds(t_line) dim(5);
end-ds;
dcl-s i int(5);
dcl-s sum int(10);
order.id = 9;
for i = 1 to 3;
  order.cnt += 1;
  order.lines(i).item = 'I' + %char(i);
  order.lines(i).qty = i * i;
endfor;
for i = 1 to order.cnt;
  sum += order.lines(i).qty;
endfor;
dsply %char(sum);
sorta(d) order.lines(*).qty;
dsply order.lines(1).item;
*inlr = *on;
::END
::resource c12W
DSPLY  14
DSPLY  I3
::END
::resource c13
/* CRTBNDRPG: PGM */
**free
dcl-ds order qualified inz;
  cnt int(5);
  dcl-ds lines dim(5);
    item char(5);
    qty int(5);
  end-ds;
end-ds;
dcl-s i int(5);
order.lines(2).qty = 4;
order.lines(1).item = 'abc';
clear order.lines(2);
dsply %char(order.lines(2).qty);
order.lines(3) = order.lines(1);
dsply order.lines(3).item;
i = %lookup('abc' : order.lines(*).item);
dsply %char(i);
eval-corr order.lines(4) = order.lines(1);
dsply order.lines(4).item;
*inlr = *on;
::END
::resource c13W
DSPLY  0
DSPLY  abc
DSPLY  1
DSPLY  abc
::END
::resource c14
/* CRTBNDRPG: PGM */
**free
dcl-s big char(1000);
dcl-s v varchar(1000);
dcl-s n packed(15:0);
dcl-s w char(3) dim(5) ctdata;
dcl-c DAYS 7;
v = 'The quick brown fox';
n = %scan('quick' : v);
dsply %subst(v : n : %scan(' ' : v : n) - n);
big = v;
dsply %char(%len(%trim(big)));
v = %trim(v) + ' ' + %trim(w(2)) + '!';
dsply v;
if %check(' 0123456789' : %trim('12x')) > 0;
  dsply 'not numeric';
endif;
dsply %char(%rem(%int('25') : DAYS));
dsply (%subst(v : %len(v)) + %subst('abc' : 2));
*inlr = *on;
**ctdata w
abc
def
ghi
jkl
mno
::END
::resource c14W
DSPLY  quick
DSPLY  19
DSPLY  The quick brown fox def!
DSPLY  not numeric
DSPLY  4
DSPLY  !bc
::END
::resource c15
/* CRTBNDRPG: PGM */
     D parm            PR                  EXTPGM('OTHER')
     D  a                             5P 0
     D  b                            10A   CONST
     D  c                             5A   OPTIONS(*NOPASS)
     D x               S              5P 0 INZ(3)
     D y               S              5A   INZ('q')
      /free
       parm(x : 'hello');
       parm(x : 'hello' : y);
       dsply %char(x);
       dsply y;
       *inlr = *on;
      /end-free
/* CRTBNDRPG: OTHER */
     D main            PR                  EXTPGM('OTHER')
     D  a                             5P 0
     D  b                            10A   CONST
     D  c                             5A   OPTIONS(*NOPASS)
     D main            PI
     D  a                             5P 0
     D  b                            10A   CONST
     D  c                             5A   OPTIONS(*NOPASS)
      /free
       a += %len(%trim(b));
       if %parms >= %parmnum(c);
         c = 'set';
       endif;
       return;
      /end-free
::END
::resource c15W
DSPLY  13
DSPLY  set
::END
::resource c16
/* CRTBNDRPG: PGM */
     D i               S             10I 0
     D a               S             10A   DIM(3) PERRCD(1) CTDATA
     D                 DS
     D all                     1     12
     D p1                      1      4
     D p2                      5      8  0
     D p3                      9     12B 0
     D big             S            100A   VARYING
     C                   FOR       i = 1 TO %ELEM(a)
     C                   EVAL      big = %TRIM(big) + a(i)
     C                   ENDFOR
     C     big           DSPLY
     C                   EVAL      p1 = 'ABCD'
     C                   EVAL      p2 = 12
     C                   EVAL      p3 = 258
     C                   EVAL      big = %SUBST(all:1:8)
     C     big           DSPLY
     C                   SELECT
     C                   WHEN      p2 = 12
     C                             AND p3 > 200
     C     'when'        DSPLY
     C                   OTHER
     C     'other'       DSPLY
     C                   ENDSL
     C                   IF        p1 = 'ABCD' AND
     C                             (p2 = 1 OR
     C                              p2 = 12)
     C     'long'        DSPLY
     C                   ENDIF
     C                   SETON                                        LR
**CTDATA A
one
two
three
::END
::resource c16W
DSPLY  onetwothree
DSPLY  ABCD0012
DSPLY  when
DSPLY  long
::END

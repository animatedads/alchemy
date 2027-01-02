/* Since dev103: arrays of varying length as parameters, qsort, %STATUS(file), lengths by constants, failed calls.
 * Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "qsort of an array of numbers",ran("c0"),"c0W"
call is "a list of structures with pointers, %ALLOC and DEALLOC",ran("c1"),"c1W"
call is "LIKEDS of a structure inside of another one",ran("c2"),"c2W"
call is "%SUBST in both directions, OVERLAY of an integer",ran("c3"),"c3W"
call is "an array of varying length as a parameter",ran("c4"),"c4W"
call is "%STATUS(file), two files over the same records",ran("c5"),"c5W"
call is "times, timestamps, %LOOKUPLT",ran("c6"),"c6W"
call is "qsort of an array of structures, which is a parameter too",ran("c7"),"c7W"
call is "an array of varying length by reference and with CONST",ran("c8"),"c8W"
call is "a procedure in the fixed form with *NOPASS",ran("c9"),"c9W"
call is "records of changing length behind a pointer",ran("c10"),"c10W"
call is "characters, EBCDIC order",ran("c11"),"c11W"
call is "the program status structure with its keywords, months by OVERLAY",ran("c12"),"c12W"
call is "indicators by a pointer",ran("c13"),"c13W"
call is "QCMDEXC that fails: status 202",ran("c14"),"c14W"
call is "arithmetic with whole arrays, ARR(*)",ran("c15"),"c15W"
call is "a CL program that fails: status 202, its message, ON-EXCP with it; *ZEROS and characters",ran("c16"),"c16W"
call is "DOW '1', ITER, LEAVESR",ran("c17"),"c17W"
call is "a line of a file in a structure",ran("c18"),"c18W"
call is "%EDITC and sizes",ran("c19"),"c19W"
call is "lengths that are named constants",ran("c20"),"c20W"
call is "a structure with a date in another format, as a whole",ran("c21"),"c21W"
call is "the same: one structure into the other, and the sizes",ran("c22"),"c22W"
call is "lengths: %SIZE, %LEN, %ELEM, calculated",ran("c23"),"c23W"
call is "a length that is not known",ran("c24"),"c24W"
call is "QPRINT with distances, a report with level breaks",ran("c25"),"c25W"
call is "a report with level breaks, primary file",ran("c26"),"c26W"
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
/* CRTBNDRPG: PGM */
**free
dcl-pr qsort extproc('qsort');
  base pointer value;
  num uns(10) value;
  size uns(10) value;
  cmp pointer(*proc) value;
end-pr;
dcl-s a int(10) dim(5) inz(*list : 5 : 3 : 9 : 1 : 7);
dcl-s i int(10);
qsort(%addr(a) : %elem(a) : %size(a) : %paddr(compare));
for i = 1 to 5;
  dsply %char(a(i));
endfor;
*inlr = *on;
dcl-proc compare;
  dcl-pi *n int(10);
    x int(10) const;
    y int(10) const;
  end-pi;
  return x - y;
end-proc;
::END
::resource c0W
DSPLY  1
DSPLY  3
DSPLY  5
DSPLY  7
DSPLY  9
::END
::resource c1
/* CRTBNDRPG: PGM */
**free
dcl-s p pointer;
dcl-s q pointer;
dcl-ds node qualified based(p);
  val int(10);
  next pointer;
end-ds;
dcl-s head pointer inz(*null);
dcl-s i int(10);
for i = 1 to 4;
  p = %alloc(%size(node));
  node.val = i * i;
  node.next = head;
  head = p;
endfor;
p = head;
dow p <> *null;
  dsply %char(node.val);
  q = node.next;
  dealloc p;
  p = q;
enddo;
*inlr = *on;
::END
::resource c1W
DSPLY  16
DSPLY  9
DSPLY  4
DSPLY  1
::END
::resource c2
/* CRTBNDRPG: PGM */
**free
dcl-ds rec_t qualified template;
  id int(10);
  dcl-ds addr;
    street varchar(20);
    zip char(5);
  end-ds;
  phones char(8) dim(2);
end-ds;
dcl-ds r likeds(rec_t) inz;
dcl-ds s likeds(r);
r.id = 1;
r.addr.street = 'High St';
r.addr.zip = 'PA1';
r.phones(2) = '555';
s = r;
show(s);
with(s.addr);
clear s.addr;
dsply ('[' + s.addr.street + ']' + s.phones(2));
if r <> s;
  dsply 'differ';
endif;
*inlr = *on;
dcl-proc show;
  dcl-pi *n;
    x likeds(rec_t) const;
  end-pi;
  dsply (x.addr.street + ' ' + x.addr.zip + x.phones(2));
end-proc;
dcl-proc with;
  dcl-pi *n;
    a likeds(rec_t.addr);
  end-pi;
  dsply a.zip;
end-proc;
::END
::resource c2W
DSPLY  High St PA1  555
DSPLY  PA1
DSPLY  []555
DSPLY  differ
::END
::resource c3
/* CRTBNDRPG: PGM */
     D hextab          C                   '0123456789ABCDEF'
     D in              S              8A   INZ('AB1')
     D out             S             16A
     D                 DS
     D  num                           3U 0
     D  chr                           1A   OVERLAY(num)
     D i               S              5I 0
     D h               S              3U 0
     D l               S              3U 0
     C                   FOR       i = 1 TO %LEN(%TRIMR(in))
     C                   EVAL      chr = %SUBST(in:i:1)
     C                   EVAL      h = %DIV(num:16)
     C                   EVAL      l = %REM(num:16)
     C                   EVAL      %SUBST(out:i*2-1:2) = %SUBST(hextab:h+1:1)
     C                                     + %SUBST(hextab:l+1:1)
     C                   ENDFOR
     C     out           DSPLY
     C                   SETON                                        LR
::END
::resource c3W
DSPLY  C1C2F1
::END
::resource c4
/* CRTBNDRPG: PGM */
**free
dcl-s s varchar(100) inz('a1,b22,,c333');
dcl-s w varchar(10) dim(10);
dcl-s n int(5);
n = parse(s : w);
dsply %char(n);
dsply (w(2) + '/' + w(4));
*inlr = *on;
dcl-proc parse;
  dcl-pi *n int(5);
    text varchar(100) const;
    words varchar(10) dim(10);
  end-pi;
  dcl-s p int(5) inz(1);
  dcl-s e int(5);
  dcl-s k int(5);
  dou e = 0;
    e = %scan(',' : text : p);
    k += 1;
    if e = 0;
      words(k) = %subst(text : p);
    elseif e > p;
      words(k) = %subst(text : p : e - p);
    else;
      words(k) = '';
    endif;
    p = e + 1;
  enddo;
  return k;
end-proc;
::END
::resource c4W
DSPLY  4
DSPLY  b22/c333
::END
::resource c5
/* CRTPF: CUST */
     A                                      UNIQUE
     A          R CUSTR
     A            CNO            5S 0
     A            NAME          10A
     A          K CNO
/* CRTBNDRPG: PGM */
**free
dcl-f cust usage(*input : *output) keyed usropn;
dcl-f alias disk extdesc('CUST') extfile('CUST') keyed usropn rename(custr : ar) prefix(a_);
open cust;
cno = 7;
name = 'Ann';
write custr;
monitor;
  write custr;
on-error 1021;
  dsply 'duplicate';
endmon;
write(e) custr;
if %error and %status(cust) = 1021;
  dsply 'again';
endif;
close cust;
open alias;
chain 7 alias;
dsply a_name;
close *all;
*inlr = *on;
::END
::resource c5W
DSPLY  duplicate
DSPLY  again
DSPLY  Ann
::END
::resource c6
/* CRTBNDRPG: PGM */
**free
dcl-ds msg qualified;
  text char(20);
  len int(10);
end-ds;
dcl-s names char(5) dim(3) ascend inz(*list : 'a' : 'c' : 'e');
dcl-s found int(10);
dcl-s t time inz(t'23.30.00');
dcl-s z timestamp;
found = %lookuplt('d' : names);
dsply %char(found);
t += %minutes(45);
dsply %char(t : *hms);
z = d'2027-01-31' + t'12.00.00';
dsply %char(z + %months(1));
dsply %char(%diff(z : z - %days(3) : *hours));
msg.text = 'abc';
msg.len = %len(%trimr(msg.text));
if msg.len = 3 and %subst(msg.text : msg.len : 1) = 'c';
  dsply 'ok';
endif;
dsply %char(%hours(3) + z);
*inlr = *on;
::END
::resource c6W
DSPLY  2
DSPLY  00:15:00
DSPLY  2027-02-28-12.00.00.000000
DSPLY  72
DSPLY  ok
DSPLY  2027-01-31-15.00.00.000000
::END
::resource c7
/* CRTBNDRPG: PGM */
**free
dcl-pr qsort extproc('qsort');
  base pointer value;
  num uns(10) value;
  size uns(10) value;
  cmp pointer(*proc) value;
end-pr;
dcl-ds t qualified template;
  nm varchar(10);
  n packed(5:0);
end-ds;
dcl-ds a likeds(t) dim(10);
dcl-s cnt int(10);
add('x' : 3);
add('y' : 1);
add('z' : 2);
qsort(%addr(a(1)) : cnt : %size(a) : %paddr('BYN'));
dsply (a(1).nm + a(2).nm + a(3).nm);
fix(a : cnt);
dsply (a(1).nm + a(2).nm + a(3).nm);
*inlr = *on;
dcl-proc add;
  dcl-pi *n;
    nm varchar(10) const;
    n packed(5:0) value;
  end-pi;
  cnt += 1;
  a(cnt).nm = nm;
  a(cnt).n = n;
end-proc;
dcl-proc byN;
  dcl-pi *n int(10);
    l likeds(t) const;
    r likeds(t) const;
  end-pi;
  return l.n - r.n;
end-proc;
dcl-proc fix;
  dcl-pi *n;
    arr likeds(t) dim(10);
    n int(10) const;
  end-pi;
  dcl-s i int(10);
  for i = 1 to n;
    arr(i).nm = %upper(arr(i).nm) + %char(i);
  endfor;
end-proc;
::END
::resource c7W
DSPLY  yzx
DSPLY  Y1Z2X3
::END
::resource c8
/* CRTBNDRPG: PGM */
**free
dcl-s lines varchar(50) dim(100);
dcl-s n int(10);
n = fill(lines);
dsply (%char(n) + lines(n));
dsply total(lines : n);
*inlr = *on;
dcl-proc fill;
  dcl-pi *n int(10);
    l varchar(50) dim(100);
  end-pi;
  l(1) = 'one';
  l(2) = 'two';
  return 2;
end-proc;
dcl-proc total;
  dcl-pi *n varchar(200);
    l varchar(50) dim(100) const;
    n int(10) const;
  end-pi;
  dcl-s r varchar(200);
  dcl-s i int(10);
  for i = 1 to n;
    r += l(i) + ';';
  endfor;
  return r;
end-proc;
::END
::resource c8W
DSPLY  2two
DSPLY  one;two;
::END
::resource c9
/* CRTBNDRPG: PGM */
     D fmt             PR            30A   VARYING
     D  amt                          11P 2 CONST
     D  cur                           3A   CONST OPTIONS(*NOPASS)
     D w               S             30A   VARYING
     C                   EVAL      w = fmt(1234.5)
     C     w             DSPLY
     C                   EVAL      w = fmt(-7:'GBP')
     C     w             DSPLY
     C                   EVAL      *INLR = *ON
      *
     P fmt             B                   EXPORT
     D                 PI            30A   VARYING
     D  amt                          11P 2 CONST
     D  cur                           3A   CONST OPTIONS(*NOPASS)
     D r               S             30A   VARYING
     C                   EVAL      r = %TRIM(%EDITC(amt:'K'))
     C                   IF        %PARMS > 1
     C                   EVAL      r = cur + ' ' + r
     C                   ENDIF
     C                   RETURN    r
     P fmt             E
::END
::resource c9W
DSPLY  1,234.50
DSPLY  GBP 7.00-
::END
::resource c10
/* CRTBNDRPG: PGM */
**free
dcl-s ptr pointer;
dcl-s buf char(100);
dcl-ds hdr qualified based(ptr);
  len int(10);
  code char(4);
  data char(20);
end-ds;
dcl-s off int(10);
buf = *allx'00';
ptr = %addr(buf);
hdr.len = 20;
hdr.code = 'AAAA';
off = hdr.len;
ptr += off;
hdr.len = 0;
hdr.code = 'BBBB';
ptr = %addr(buf);
dow hdr.code <> *blanks;
  dsply hdr.code;
  if hdr.len = 0;
    leave;
  endif;
  ptr += hdr.len;
enddo;
dsply %char(ptr - %addr(buf));
*inlr = *on;
::END
::resource c10W
DSPLY  AAAA
DSPLY  BBBB
DSPLY  20
::END
::resource c11
/* CRTBNDRPG: PGM */
**free
dcl-s x varchar(50);
dcl-s d char(10);
x = 'O''Brien "q" & <b>';
x = %scanrpl('&' : '&amp;' : x);
x = %scanrpl('<' : '&lt;' : x);
dsply x;
d = '2027/01/02';
d = %xlate('/' : '-' : d);
dsply d;
x = '';
x += 'a' + %char(1) + 'b';
x = %replace('ZZ' : x : 2 : 1);
dsply x;
dsply %char(%check('a' : 'aab' : 2));
dsply %subst('abcdef' : %len('ab') + 1 : 2);
dsply (%trimr('ab  ') + '.' + %triml('  cd'));
if 'abc' < 'abd' and 'A' > 'a';
  dsply 'ebcdic';
endif;
if '9' > 'A';
  dsply 'digits last';
endif;
*inlr = *on;
::END
::resource c11W
DSPLY  O'Brien "q" &amp; &lt;b>
DSPLY  2027-01-02
DSPLY  aZZb
DSPLY  3
DSPLY  cd
DSPLY  ab.cd
DSPLY  ebcdic
DSPLY  digits last
::END
::resource c12
/* CRTBNDRPG: PGM */
     H OPTION(*NODEBUGIO:*SRCSTMT) BNDDIR('QC2LE') COPYRIGHT('me')
     H ALWNULL(*USRCTL) TIMFMT(*ISO) THREAD(*SERIALIZE) INDENT('| ')
     D cmd             S            100A
     D PgmSts         SDS
     D  PgmName          *PROC
     D  PgmErr           *STATUS
     D  PgmLine               21     28A
     D  PgmRtn           *ROUTINE
     D  PgmParms         *PARMS
     D  PgmMsg                40     46A
     D  PgmJob               244    253A
     D Idx             S              5I 0
     D Months          DS
     D                                9A   INZ('January')
     D                                9A   INZ('February')
     D                                9A   INZ('March')
     D  Mon                           9A   DIM(3) OVERLAY(Months)
     C                   FOR       Idx = 1 TO 3
     C     Mon(Idx)      DSPLY
     C                   ENDFOR
     C                   EVAL      *INLR = *ON
::END
::resource c12W
DSPLY  January
DSPLY  February
DSPLY  March
::END
::resource c13
/* CRTBNDRPG: PGM */
**free
dcl-ds months;
  *n char(3) inz('Jan');
  *n char(3) inz('Feb');
  *n char(3) inz('Mar');
  mon char(3) dim(3) pos(1);
end-ds;
dcl-ds flags;
  ind char(8);
  i1 ind pos(1);
  i2 ind pos(2);
end-ds;
dcl-ds dspinds based(pinds) qualified;
  exit ind pos(3);
  cancel ind pos(12);
end-ds;
dcl-s pinds pointer inz(%addr(*in));
dsply mon(2);
ind = *zeros;
i2 = *on;
dsply ind;
*in03 = *on;
if dspinds.exit and not dspinds.cancel;
  dsply 'exit';
endif;
dspinds.cancel = *on;
if *in12;
  dsply 'twelve';
endif;
*in(40) = *on;
*in = *off;
if not *in40 and not dspinds.exit;
  dsply 'clear';
endif;
*inlr = *on;
::END
::resource c13W
DSPLY  Feb
DSPLY  01000000
DSPLY  exit
DSPLY  twelve
DSPLY  clear
::END
::resource c14
/* CRTBNDRPG: PGM */
**free
dcl-pr run extpgm('QCMDEXC');
  cmd char(3000) const options(*varsize);
  len packed(15:5) const;
  igc char(3) const options(*nopass);
end-pr;
dcl-s c varchar(3000);
c = 'DLTF FILE(QTEMP/NONE)';
monitor;
  run(c : %len(c));
on-error;
  dsply 'no such file';
endmon;
callp(e) run(c : %len(c));
if %error;
  dsply %char(%status);
endif;
*inlr = *on;
::END
::resource c14W
DSPLY  no such file
DSPLY  202
::END
::resource c15
/* CRTBNDRPG: PGM */
**free
dcl-s arr packed(5:2) dim(4);
dcl-s b packed(5:2) dim(4);
dcl-s c char(3) dim(4);
dcl-s i int(5);
arr(1) = 3;
arr(2) = 1;
arr(3) = 2;
b = arr * 2;
dsply %char(b(1) + b(3));
arr = b + arr;
dsply %char(%xfoot(arr));
eval(h) arr = arr / 7;
dsply %char(arr(1));
c = 'ab';
c(2) = 'zz';
dsply (c(1) + c(2));
sorta %subarr(arr : 1 : 3);
dsply (%char(arr(1)) + ' ' + %char(arr(3)));
i = %lookup(*zero : b);
dsply %char(i);
clear arr;
dsply %char(%xfoot(arr));
c = %xlate('a' : 'A' : c);
dsply c(4);
arr(*) = 1;
*inlr = *on;
::END
::resource c15W
DSPLY  10.00
DSPLY  18.00
DSPLY  1.29
DSPLY  ab zz
DSPLY  .43 1.29
DSPLY  4
DSPLY  .00
DSPLY  Ab
::END
::resource c16
/* CRTBNDRPG: PGM */
**free
dcl-ds *n psds;
 id char(7) pos(40);
 txt char(80) pos(91);
end-ds;
dcl-pr cl extpgm('CLP');
end-pr;
dcl-s c char(4) inz('0000');
if c = *zeros;
 dsply 'zeros';
endif;
monitor;
 cl();
on-error 202;
 dsply (id + ' ' + %char(%status) + '[' + %trim(txt) + ']');
endmon;
monitor;
 cl();
on-excp 'USR0007';
 dsply 'mine';
endmon;
*inlr=*on;
/* CRTCLPGM: CLP */
PGM
SNDPGMMSG MSGID(USR0007) MSGF(MYMSGF) MSGTYPE(*ESCAPE)
ENDPGM
::END
::resource c16W
DSPLY  zeros
DSPLY  USR0007 202[]
DSPLY  mine
::END
::resource c17
/* CRTBNDRPG: PGM */
**free
dcl-s i int(10);
dcl-s j int(10);
dcl-s hits int(10);
dcl-s primes char(50);
for i = 2 to 30;
  for j = 2 to i - 1;
    if %rem(i : j) = 0;
      leave;
    endif;
  endfor;
  if j = i;
    hits += 1;
    primes = %trim(primes) + ' ' + %char(i);
  endif;
endfor;
dsply primes;
dow '1';
  hits -= 1;
  if hits > 5;
    iter;
  endif;
  leave;
enddo;
dsply %char(hits);
select;
when hits > 100;
  dsply 'big';
when hits in %range(4 : 6);
  exsr inner;
endsl;
*inlr = *on;
return;
begsr inner;
  if hits = 5;
    leavesr;
  endif;
  dsply 'not here';
endsr;
::END
::resource c17W
DSPLY  2 3 5 7 11 13 17 19 23 29
DSPLY  5
::END
::resource c18
/* CRTBNDRPG: PGM */
**free
dcl-ds line qualified inz;
  type char(1);
  *n char(1) inz(',');
  amt zoned(9:2);
  *n char(1) inz(',');
  dt date;
  *n char(1) inz(',');
  tm time;
end-ds;
dcl-s rec char(%size(line));
line.type = 'D';
line.amt = 12.5;
line.dt = d'2027-01-02';
line.tm = t'23.59.01';
rec = line;
dsply rec;
%subst(rec : 1 : 1) = 'X';
line = rec;
dsply line.type;
dsply %char(line.dt + %years(1) : *eur);
*inlr = *on;
::END
::resource c18W
DSPLY  D,000001250,2027-01-02,23.59.01
DSPLY  X
DSPLY  02.01.2028
::END
::resource c19
/* CRTBNDRPG: PGM */
**free
dcl-s a char(5) inz('abc');
dcl-s b varchar(5);
dcl-s n packed(7:2) inz(-12.3);
dcl-s r char(40);
dcl-c FMT '0    .  -';
b = a;
dsply ('<' + b + '>' + %char(%len(b)));
r = 'n=' + %char(n) + ';' + %editc(n : 'M') + ';' + %editc(n : 'D');
dsply r;
r = %editw(n : '     0.  -');
dsply r;
r = %editc(%dec(20270102 : 8 : 0) : 'Y');
dsply r;
dsply %editc(1234567.891 : 'B');
dsply (%subst(a : 2) + '|' + %subst(a : 1 : 1));
dsply %char(%decpos(n) + %len(n));
dsply %char(%size(n) + %size(b) + %size(a));
dsply %char(%int(-12.7)) ;
dsply %char(%uns('0042'));
*inlr = *on;
::END
::resource c19W
DSPLY  <abc  >5
DSPLY  n=-12.30;   12.30-;   12.30CR
DSPLY      12.30-
DSPLY  20/27/0102
DSPLY  1,234,567.891
DSPLY  bc  |a
DSPLY  9
DSPLY  16
DSPLY  -12
DSPLY  42
::END
::resource c20
/* CRTBNDRPG: PGM */
**free
dcl-c LEN 12;
dcl-c DEC 2;
dcl-ds rec qualified template;
  id char(LEN);
  amt packed(LEN - 3 : DEC);
end-ds;
dcl-pr show;
  t varchar(LEN) const;
end-pr;
show('hello');
dsply pad('ab');
dsply %char(%size(rec));
*inlr = *on;
dcl-proc show;
  dcl-pi *n;
    t varchar(LEN) const;
  end-pi;
  dcl-c W 4;
  dcl-s x char(W);
  x = t;
  dsply (x + '.');
end-proc;
dcl-proc pad;
  dcl-pi *n char(LEN);
    s varchar(LEN) const;
  end-pi;
  return s + '>';
end-proc;
::END
::resource c20W
DSPLY  hell.
DSPLY  ab>
DSPLY  17
::END
::resource c21
/* CRTBNDRPG: PGM */
**free
dcl-ds l qualified inz;
  a char(1) inz('A');
  d date(*ymd/) inz(d'2027-01-02');
  b char(1) inz('B');
end-ds;
dcl-s r char(20);
r = l;
dsply r;
*inlr = *on;
::END
::resource c21W
NOT_MODELLED the whole of the structure L, whose subfield L.D is a date in the format *YMD/ 12
::END
::resource c22
/* CRTBNDRPG: PGM */
**free
dcl-ds l qualified inz;
a char(1) inz('A');
d date(*ymd/) inz(d'2027-01-02');
b char(1) inz('B');
end-ds;
dcl-ds m likeds(l);
m=l;
dsply (m.b+%char(m.d)+' '+%char(%size(m.d)));
*inlr=*on;
::END
::resource c22W
DSPLY  B27/01/02 8
::END
::resource c23
/* CRTBNDRPG: PGM */
**free
dcl-s a char(7);
dcl-s z int(5) dim(4);
dcl-s v varchar(9);
dcl-c C %size(a);
dcl-c T 'abcd';
dcl-c W (C*2);
dcl-s b1 char(C);
dcl-s b2 varchar(%size(z:*all));
dcl-s b3 packed(W:3);
dcl-s b4 char(%len(T)) inz(T);
dcl-s b5 char(%len(v:*max)) dim(%elem(z)+1);
dsply (%char(%size(b1))+' '+%char(%size(b2))+' '+%char(%size(b3))+' '+b4+' '+%char(%size(b5:*all)));
*inlr=*on;
::END
::resource c23W
DSPLY  7 10 8 abcd 45
::END
::resource c24
/* CRTBNDRPG: PGM */
**free
dcl-s b char(Q);
*inlr=*on;
::END
::resource c24W
BAD_OPERAND the length Q of B 6
::END
::resource c25
/* CRTBNDRPG: PGM */
       dcl-f qprint printer(80) oflind(*in90);
              dcl-s i int(5);
              dcl-s title char(20) inz('Report');
              except head;
              for i = 1 to 3;
         except det;
         if *in90;
           except head;
           *in90 = *off;
         endif;
       endfor;
       *inlr = *on;
     Oqprint    e            head           1
     O                       title               20
     O                       title               40
     O          e            det         1
     O                       i             z     10
     O                                        +   2 'row'
::END
::resource c25W
Report              Report

         1  row
         2  row
         3  row
::END
::resource c26
/* CRTCLPGM: PGM */
PGM
CALL LOAD
CALL REP
ENDPGM
/* CRTPF: EMP */
     A          R EMPR
     A            DEPT           3A
     A            NAME          10A
     A            SAL            7P 2
/* CRTBNDRPG: LOAD */
**free
dcl-f emp usage(*output);
dept='A01';
name='Ann';
sal=100;
write empr;
name='Bob';
sal=50;
write empr;
dept='B02';
name='Cat';
sal=70;
write empr;
*inlr=*on;
/* CRTBNDRPG: REP */
     FEMP       IP   E             DISK
     FQPRINT    O    F   80        PRINTER OFLIND(*INOF)
     D tot             S              9P 2
     D grand           S              9P 2
     IEMPR
     I                                          DEPT          L1
     C   L1              CLEAR                   tot
     C                   ADD       SAL           tot
     CL1                 ADD       tot           grand
     OQPRINT    H    1P                  1
     O                                           10 'SALARIES'
     O          D   N1P                  1
     O                       DEPT                 5
     O                       NAME                20
     O                       SAL           J     35
     O          T    L1                  1
     O                       tot           J     35 '*'
     O          T    LR                  1
     O                       grand         J     35 '$'
::END
::resource c26W

  SALARIES
  A01     Ann               100.00
  A01     Bob                50.00
                      ******150.00
  B02     Cat                70.00
                      *******70.00
                           $220.00
::END

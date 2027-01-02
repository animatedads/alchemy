/* Since dev100: enumerations with a data type and LIKE of them, %HIVAL, %LOVAL, %LOOKUPNE, assertions, OPTIONS(*CONVERT), EXPROPTS, EXTPROC(*DCLCASE),
 * ON-EXCP with any CPF message.  Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "enum: DFT is the first value, and CLEAR",ran("c0"),"c0W"
call is "enum: without DFT the first constant",ran("c1"),"c1W"
call is "enum: a literal is an error",ran("c2"),"c2W"
call is "enum: an expression is an error",ran("c3"),"c3W"
call is "enum: += is an error",ran("c4"),"c4W"
call is "enum: a constant of another one is an error",ran("c5"),"c5W"
call is "enum: LIKE of a field that is like it, INZ, *HIVAL, %LOVAL",ran("c6"),"c6W"
call is "enum: INZ with a literal",ran("c7"),"c7W"
call is "enum: LIKE of one without a type",ran("c8"),"c8W"
call is "enum: a procedure has a field of the same name",ran("c9"),"c9W"
call is "%HIVAL and %LOVAL of an enumeration of characters",ran("c10"),"c10W"
call is "%HIVAL of variables",ran("c11"),"c11W"
call is "%HIVAL of a literal",ran("c12"),"c12W"
call is "*HIVAL and *LOVAL for integers",ran("c13"),"c13W"
call is "ASSERT-T and ASSERT-F that succeed",ran("c14"),"c14W"
call is "ASSERT-T that fails ends the program",ran("c15"),"c15W"
call is "ASSERT-F that fails, without a text",ran("c16"),"c16W"
call is "ASSERT(*WARN): a message, and the program goes on",ran("c17"),"c17W"
call is "ASSERT(*NONE)",ran("c18"),"c18W"
call is "ASSERT(*NONE) and the extender A",ran("c19"),"c19W"
call is "ASSERT inside of MONITOR",ran("c20"),"c20W"
call is "ASSERT(*CALL)",ran("c21"),"c21W"
call is "OPTIONS(*CONVERT)",ran("c22"),"c22W"
call is "OPTIONS(*CONVERT) by reference",ran("c23"),"c23W"
call is "blanks for a number: status 105",ran("c24"),"c24W"
call is "EXPROPTS(*ALWBLANKNUM)",ran("c25"),"c25W"
call is "EXPROPTS(*USEDECEDIT)",ran("c26"),"c26W"
call is "EXPROPTS(*USEDECEDIT): the values that IBM calls invalid",ran("c27"),"c27W"
call is "EXPROPTS(*USEDECEDIT) with DECEDIT(',')",ran("c28"),"c28W"
call is "%FLOAT of characters with *USEDECEDIT",ran("c29"),"c29W"
call is "EXTPROC(*DCLCASE) of a procedure of the source",ran("c30"),"c30W"
call is "%LOOKUPNE",ran("c31"),"c31W"
call is "ON-EXCP with the identifier of a message of the system, and with generic ones",ran("c32"),"c32W"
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
dcl-enum st int(10) qualified;
ok 1;
bad 9 dft;
mid 5;
end-enum;
dcl-s x like(st);
dsply %char(x);
x=st.ok;
dsply %char(x);
clear x;
dsply %char(x);
*inlr=*on;
::END
::resource c0W
DSPLY  9
DSPLY  1
DSPLY  9
::END
::resource c1
/* CRTBNDRPG: PGM */
**free
dcl-enum col char(5);
red 'red';
blue 'blue';
end-enum;
dcl-s x like(col);
dsply x;
x=blue;
dsply x;
*inlr=*on;
::END
::resource c1W
DSPLY  red
DSPLY  blue
::END
::resource c2
/* CRTBNDRPG: PGM */
**free
dcl-enum st int(10) qualified;
ok 1;
bad 9 dft;
mid 5;
end-enum;
dcl-s x like(st);
x=1;
*inlr=*on;
::END
::resource c2W
BAD_OPERAND X = 1 12
::END
::resource c3
/* CRTBNDRPG: PGM */
**free
dcl-enum st int(10) qualified;
ok 1;
bad 9 dft;
mid 5;
end-enum;
dcl-s x like(st);
x=st.ok+1;
*inlr=*on;
::END
::resource c3W
BAD_OPERAND X = ST.OK+1 12
::END
::resource c4
/* CRTBNDRPG: PGM */
**free
dcl-enum st int(10) qualified;
ok 1;
bad 9 dft;
mid 5;
end-enum;
dcl-s x like(st);
x+=1;
*inlr=*on;
::END
::resource c4W
BAD_OPERAND arithmetic into X, which is like an enumeration 12
::END
::resource c5
/* CRTBNDRPG: PGM */
**free
dcl-enum st int(10) qualified;
ok 1;
bad 9 dft;
mid 5;
end-enum;
dcl-enum o qualified;
a 1;
end-enum;
dcl-s x like(st);
x=o.a;
*inlr=*on;
::END
::resource c5W
BAD_OPERAND X = O.A 15
::END
::resource c6
/* CRTBNDRPG: PGM */
**free
dcl-enum st int(10) qualified;
ok 1;
bad 9 dft;
mid 5;
end-enum;
dcl-s x like(st) inz(st.mid);
dcl-s y like(x);
y=x;
dsply %char(y);
y=*hival;
dsply %char(y);
y=%loval(st);
dsply %char(y);
if x=st.mid;
dsply 'mid';
endif;
*inlr=*on;
::END
::resource c6W
DSPLY  5
DSPLY  9
DSPLY  1
DSPLY  mid
::END
::resource c7
/* CRTBNDRPG: PGM */
**free
dcl-enum st int(10) qualified;
ok 1;
bad 9 dft;
mid 5;
end-enum;
dcl-s x like(st) inz(5);
*inlr=*on;
::END
::resource c7W
BAD_OPERAND INZ(5) for X 11
::END
::resource c8
/* CRTBNDRPG: PGM */
**free
dcl-enum st qualified;
ok 1;
end-enum;
dcl-s x like(st);
*inlr=*on;
::END
::resource c8W
BAD_OPERAND LIKE(ST): the enumeration has no data type 9
::END
::resource c9
/* CRTBNDRPG: PGM */
**free
dcl-enum st int(10) qualified;
ok 1;
bad 9 dft;
mid 5;
end-enum;
dcl-s x like(st);
p();
*inlr=*on;
dcl-proc p;
dcl-s x int(10);
x=7;
dsply %char(x);
end-proc;
::END
::resource c9W
DSPLY  7
::END
::resource c10
/* CRTBNDRPG: PGM */
**free
dcl-enum col char(5);
red 'red';
blue 'blue';
end-enum;
dsply (%hival(col)+%loval(col));
*inlr=*on;
::END
::resource c10W
DSPLY  redblue
::END
::resource c11
/* CRTBNDRPG: PGM */
**free
dcl-s p packed(7:2);
dcl-s u uns(5);
dcl-s i int(20);
dcl-s d date;
dsply %char(%hival(p));
dsply %char(%loval(p));
dsply %char(%hival(u));
dsply %char(%loval(u));
dsply %char(%loval(i));
dsply %char(%hival(d));
*inlr=*on;
::END
::resource c11W
DSPLY  99999.99
DSPLY  -99999.99
DSPLY  65535
DSPLY  0
DSPLY  -9223372036854775808
DSPLY  9999-12-31
::END
::resource c12
/* CRTBNDRPG: PGM */
**free
dsply %char(%hival(5));
*inlr=*on;
::END
::resource c12W
BAD_OPERAND %HIVAL takes the name of a variable or of an enumeration 6
::END
::resource c13
/* CRTBNDRPG: PGM */
**free
dcl-s a uns(5);
dcl-s b uns(10);
dcl-s c int(20);
dcl-s d uns(3);
a=*hival;
b=*hival;
c=*hival;
d=*hival;
dsply (%char(a)+' '+%char(b));
dsply %char(c);
dsply %char(d);
if a=*hival;
dsply 'equal';
endif;
*inlr=*on;
::END
::resource c13W
DSPLY  65535 4294967295
DSPLY  9223372036854775807
DSPLY  255
DSPLY  equal
::END
::resource c14
/* CRTBNDRPG: PGM */
**free
dcl-s n int(10) inz(3);
assert-t n=3 %msg('three');
assert-f n>3;
dsply 'ok';
*inlr=*on;
::END
::resource c14W
DSPLY  ok
::END
::resource c15
/* CRTBNDRPG: PGM */
**free
dcl-s n int(10) inz(3);
assert-t n=4 %msg('n is '+%char(n));
dsply 'not here';
*inlr=*on;
::END
::resource c15W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
::END
::resource c16
/* CRTBNDRPG: PGM */
**free
dcl-s n int(10) inz(3);
assert-f n=3;
dsply 'not here';
*inlr=*on;
::END
::resource c16W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
::END
::resource c17
/* CRTBNDRPG: PGM */
**free
ctl-opt assert(*warn);
dcl-s n int(10) inz(3);
assert-t n=4 %msg('n is '+%char(n));
dsply 'here';
*inlr=*on;
::END
::resource c17W
n is 3
DSPLY  here
::END
::resource c18
/* CRTBNDRPG: PGM */
**free
ctl-opt assert(*none);
dcl-s n int(10) inz(3);
assert-t n=4 %msg('no');
dsply 'here';
*inlr=*on;
::END
::resource c18W
DSPLY  here
::END
::resource c19
/* CRTBNDRPG: PGM */
**free
ctl-opt assert(*none);
dcl-s n int(10) inz(3);
assert-t(a) n=4 %msg('always');
dsply 'not here';
*inlr=*on;
::END
::resource c19W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
::END
::resource c20
/* CRTBNDRPG: PGM */
**free
monitor;
assert-t 1=2;
on-error;
endmon;
*inlr=*on;
::END
::resource c20W
NOT_MODELLED an assertion inside of MONITOR 7
::END
::resource c21
/* CRTBNDRPG: PGM */
**free
ctl-opt assert(*call:x);
assert-t 1=1;
*inlr=*on;
::END
::resource c21W
NOT_MODELLED ASSERT(*CALL:X) 6
::END
::resource c22
/* CRTBNDRPG: PGM */
**free
p(-5);
p(1.50);
p(d'2027-01-02');
p('abc');
p(t'10.20.30');
*inlr=*on;
dcl-proc p;
dcl-pi *n;
s varchar(20) const options(*convert);
end-pi;
dsply ('['+s+']');
end-proc;
::END
::resource c22W
DSPLY  [-5]
DSPLY  [1.50]
DSPLY  [2027-01-02]
DSPLY  [abc]
DSPLY  [10.20.30]
::END
::resource c23
/* CRTBNDRPG: PGM */
**free
dcl-s c char(5);
p(c);
*inlr=*on;
dcl-proc p;
dcl-pi *n;
s char(5) options(*convert);
end-pi;
end-proc;
::END
::resource c23W
BAD_OPERAND OPTIONS(*CONVERT) for S 11
::END
::resource c24
/* CRTBNDRPG: PGM */
**free
dcl-s c char(5);
monitor;
dsply %char(%dec(c:5:0));
on-error 105;
dsply '105';
endmon;
*inlr=*on;
::END
::resource c24W
DSPLY  105
::END
::resource c25
/* CRTBNDRPG: PGM */
**free
ctl-opt expropts(*alwblanknum);
dcl-s c char(5);
dsply %char(%dec(c:5:0));
dsply %char(%int(''));
monitor;
dsply %char(%dec(' - ':5:0));
on-error 105;
dsply '105';
endmon;
*inlr=*on;
::END
::resource c25W
DSPLY  0
DSPLY  0
DSPLY  105
::END
::resource c26
/* CRTBNDRPG: PGM */
**free
ctl-opt expropts(*usedecedit);
dsply %char(%dec('1,234,567.89-':11:2));
dsply %char(%dec('1 , 2 . 3':7:2));
dsply %char(%dec('1.2,3':7:2));
*inlr=*on;
::END
::resource c26W
DSPLY  -1234567.89
DSPLY  12.30
DSPLY  1.23
::END
::resource c27
/* CRTBNDRPG: PGM */
**free
ctl-opt expropts(*usedecedit);
dcl-s v varchar(5) dim(5) inz(*list:',1':'1,':'1.,2':'1,.2':'1,,2');
dcl-s i int(10);
for i=1 to 5;
monitor;
dsply %char(%dec(v(i):7:2));
on-error 105;
dsply '105';
endmon;
endfor;
*inlr=*on;
::END
::resource c27W
DSPLY  105
DSPLY  105
DSPLY  105
DSPLY  105
DSPLY  105
::END
::resource c28
/* CRTBNDRPG: PGM */
**free
ctl-opt expropts(*alwblanknum:*usedecedit) decedit(',');
dsply %editc(%dec('1.234.567,89':11:2):'3');
*inlr=*on;
::END
::resource c28W
DSPLY    1234567,89
::END
::resource c29
/* CRTBNDRPG: PGM */
**free
ctl-opt expropts(*usedecedit);
dsply %char(%float('1'));
*inlr=*on;
::END
::resource c29W
NOT_MODELLED %FLOAT of characters together with EXPROPTS(*ALWBLANKNUM) or EXPROPTS(*USEDECEDIT) 7
::END
::resource c30
/* CRTBNDRPG: PGM */
**free
dcl-pr addOne int(10) extproc(*dclcase);
n int(10) const;
end-pr;
dsply %char(addOne(4));
*inlr=*on;
dcl-proc addOne;
dcl-pi *n int(10) extproc(*dclcase);
n int(10) const;
end-pi;
return n+1;
end-proc;
::END
::resource c30W
DSPLY  5
::END
::resource c31
/* CRTBNDRPG: PGM */
**free
dcl-s a char(3) dim(4) inz(*list:'x':'x':'y':'x');
dcl-s n packed(3:0) dim(3) inz(7);
dsply %char(%lookupne('x':a));
dsply %char(%lookupne('x':a:4));
dsply %char(%lookupne(7:n));
*inlr=*on;
::END
::resource c31W
DSPLY  3
DSPLY  0
DSPLY  0
::END
::resource c32
/* CRTBNDRPG: PGM */
**free
dcl-pr rcvq extpgm('QRCVDTAQ');
q char(10) const;
lib char(10) const;
len packed(5:0);
data char(50);
wait packed(5:0) const;
end-pr;
dcl-s n packed(5:0);
dcl-s d char(50);
monitor;
rcvq('NONE':'QTEMP':n:d:0);
on-excp 'CPF2498';
dsply 'wrong';
on-excp 'CPF9801';
dsply '9801';
endmon;
monitor;
rcvq('NONE':'QTEMP':n:d:0);
on-excp 'CPF2400';
dsply 'wrong';
on-excp 'CPF9800';
dsply '9800';
endmon;
monitor;
rcvq('NONE':'QTEMP':n:d:0);
on-excp 'CPF0000';
dsply '0000';
endmon;
monitor;
rcvq('NONE':'QTEMP':n:d:0);
on-error;
dsply 'any';
endmon;
*inlr=*on;
::END
::resource c32W
DSPLY  9801
DSPLY  9800
DSPLY  0000
DSPLY  any
::END

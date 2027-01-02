/* Since dev101: the operations of the fixed form with fields of varying length, integers of 1 and 8 bytes, floating point and dates; modules (CRTRPGMOD);
 * user spaces; system(); ENDSR with a field; inner arrays; INZ for arrays of every kind.  Each source below is run as it stands; what it must print stands behind it. */
passed=0; failed=0
call is "MOVEL v c | MOVE v c | MOVEL c v | MOVE c v | MOVEL(P) c v | c CAT v:1 c | v CAT c v | ',' SCAN v n | ',' SCAN v s | 'ab' CHECK v n | ' ' CHECKR v n |",ran("c0"),"c0W"
call is "2 SUBST c:2 v | 'a':'Q' XLATE v c | 'x':'Q' XLATE c v | ADD 1 s | ADD s n | Z-ADD s l | n SUB l n | MULT 2 l | DIV s l | XFOOT arr s | XFOOT arr l | n",ran("c1"),"c1W"
call is "n IFEQ s | c IFEQ v | n CASEQ s SR | n CABEQ s TG | n DOWLT s | ADD 1 f | Z-ADD f n | n MULT f n | MOVE s c | DO s n | DO 3 l | MOVEL d e",ran("c2"),"c2W"
call is "MOVE d e | d IFEQ e | d COMP e 414243 | s DSPLY | l DSPLY | d DSPLY | v DSPLY | CLEAR s | CLEAR arr | CLEAR d | Z-ADD 1 arr | ADD 1 arr(s)",ran("c3"),"c3W"
call is "SORTA arr | MVR s | SQRT f n | TESTN c 41 | v IFEQ *BLANKS | Z-ADD 1 arr(s) | EVALR c = v | MOVE *ALL'x' v | MOVEL *BLANKS v | *ISO TEST(D) c12 41 | *",ran("c4"),"c4W"
call is "*ISO MOVE n8 d | *ISO MOVE d n8 | *ISO MOVE c12 d | d IFLT *HIVAL | MOVE *LOVAL d | Z-ADD n s | 10 SUB n s | SETON 41 | SELECT C s WHENEQ 3 C ADD 1 n ",ran("c5"),"c5W"
call is "d COMP e 414243 | v COMP c 414243 | v COMP c 414143 | f COMP 1 414243 | d CABGT e TG 414243 | d CAB e TG 41 | c CABLE v TG | d CASGT e SR 41 | c CASEQ",ran("c6"),"c6W"
call is "MOVE -7 v | c CAT(P) v:2 c | CAT v c | v CAT '!' v | 2 SUBST(P) v c | SUBST v:n c | 'ab':'AB' XLATE(P) v:2 c | 'cd' SCAN v 41 | 'a' SCAN v:5 n 4142 | ",ran("c7"),"c7W"
call is "2 DIV(H) f n | Z-SUB f f | 1 ADD f arr | arr ADD arr arr | SUB 10 s 414243 | 7 DIV 2 l C MVR n | s DOUEQ 3 | DO 1 arr(2) | CLEAR arr(2) | CLEAR l | CL",ran("c8"),"c8W"
call is "RESET v | RESET arr | MOVE '-5' s | MOVE 123 s | 'c' SCAN v arr(2) | SORTA arr | v IFEQ *ON",ran("c9"),"c9W"
call is "ENDSR with a field: *GETIN, and then blank",ran("c10"),"c10W"
call is "ENDSR with a constant",ran("c11"),"c11W"
call is "ENDSR with a blank field",ran("c12"),"c12W"
call is "ENDSR with something else",ran("c13"),"c13W"
call is "two arrays of a structure as a whole: %XFOOT",ran("c14"),"c14W"
call is "inner arrays in the functions that take an array",ran("c15"),"c15W"
call is "ev102 02",ran("c16"),"c16W"
call is "a constant that is a date",ran("c17"),"c17W"
call is "FOR ... BY ... TO, constants",ran("c18"),"c18W"
call is "DIM and likeds",ran("c19"),"c19W"
call is "procedures with a template",ran("c20"),"c20W"
call is "dates",ran("c21"),"c21W"
call is "order lines",ran("c22"),"c22W"
call is "INZ of arrays of every kind",ran("c23"),"c23W"
call is "CAT with a number of blanks in a field",ran("c24"),"c24W"
call is "modules: structures, arrays, pointers, *NOPASS, fixed form, one module that uses another",ran("c25"),"c25W"
call is "user spaces: QUSCRTUS QUSPTRUS QUSRTVUS QUSCHGUS QUSDLTUS, the error code",ran("c26"),"c26W"
call is "the extender E of OCCUR SUBST SCAN ADDDUR",ran("c27"),"c27W"
call is "CALLP(E) in the fixed form; fields defined by an operation with a field of varying length",ran("c28"),"c28W"
call is "CALL(E), CAT(P), TESTB, MOVE into a longer field",ran("c29"),"c29W"
call is "compile-time arrays and alternating tables",ran("c30"),"c30W"
call is "edit codes and dates",ran("c31"),"c31W"
call is "a pointer to a procedure, STATIC, ON-EXIT",ran("c32"),"c32W"
call is "modules: a prototype with fewer parameters",ran("c33"),"c33W"
call is "modules: a number of another kind",ran("c34"),"c34W"
call is "modules: VALUE on one side only",ran("c35"),"c35W"
call is "modules: EXTPROC in small letters is another name",ran("c36"),"c36W"
call is "modules: another name for the prototype",ran("c37"),"c37W"
call is "modules: a procedure without EXPORT is not there",ran("c38"),"c38W"
call is "modules: the program has a procedure of that name itself",ran("c39"),"c39W"
call is "modules: *OMIT",ran("c40"),"c40W"
call is "pointers of a procedure: *NULL at each call, and its own in each call",ran("c41"),"c41W"
call is "INZ(%SIZE) of the structure that it stands in, and of a later field",ran("c42"),"c42W"
call is "system()",ran("c43"),"c43W"
call is "OCCURS with QUALIFIED, %ELEM and %SIZE of it",ran("c44"),"c44W"
call is "RETURN with a call in the fixed form",ran("c45"),"c45W"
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
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVEL     v             c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      v             c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVEL     c             v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      c             v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVEL(P)  c             v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     c             CAT       v:1           c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     v             CAT       c             v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     ','           SCAN      v             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     ','           SCAN      v             s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'ab'          CHECK     v             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     ' '           CHECKR    v             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     2             SUBST     v:2           c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
::END
::resource c0W
DSPLY  ab,cd     |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz  ab,cd|3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=xyz  < 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=     < 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=xyz  < 111 000
DSPLY  xyz ab,cd |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/3/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/3/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/5/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  b,z       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
::END
::resource c1
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     2             SUBST     c:2           v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'a':'Q'       XLATE     v             c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'x':'Q'       XLATE     c             v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   ADD       1             s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   ADD       s             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   Z-ADD     s             l
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     n             SUB       l             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MULT      2             l
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   DIV       s             l
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   XFOOT     arr           s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   XFOOT     arr           l
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     n             COMP      s                                  414243
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
::END
::resource c1W
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=yz,cd< 111 000
DSPLY  Qb,cd     |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=Qyz  < 111 000
DSPLY  xyz       |4/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/5/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/3/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/-2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/8/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/1/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |4/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 010
::END
::resource c2
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     n             IFEQ      s
     C                   ADD       100           n
     C                   ENDIF
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     c             IFEQ      v
     C                   ADD       100           n
     C                   ENDIF
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     n             CASEQ     s             SR
     C                   ENDCS
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     n             CABEQ     s             T4
     C     'no jump'     DSPLY
     C     T4            TAG
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     n             DOWLT     s
     C                   ADD       1             n
     C                   ENDDO
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   ADD       1             f
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   Z-ADD     f             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     n             MULT      f             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      s             c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   DO        s             n
     C                   ADD       1             n
     C                   ENDDO
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   DO        3             l
     C                   ADD       1             n
     C                   ENDDO
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVEL     d             e
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C     SR            BEGSR
     C     'sub'         DSPLY
     C                   ENDSR
::END
::resource c2W
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  no jump
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/3/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+2.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/1/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/3/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz    003|3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/5/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/5/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
::END
::resource c3
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      d             e
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     d             IFEQ      e
     C                   ADD       100           n
     C                   ENDIF
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     d             COMP      e                                  414243
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     s             DSPLY
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     l             DSPLY
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     d             DSPLY
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     v             DSPLY
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   CLEAR                   s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   CLEAR                   arr
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   CLEAR                   d
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   Z-ADD     1             arr
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   ADD       1             arr(s)
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
::END
::resource c3W
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY    3
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY                           4
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  2027-01-02
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  ab,cd
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |0/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 000 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  0001-01-01 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 112 000
::END
::resource c4
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   SORTA     arr
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     n             DIV       3             n
     C                   MVR                     s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   SQRT      f             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   TESTN                   c                    41
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     v             IFEQ      *BLANKS
     C                   ADD       100           n
     C                   ENDIF
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   Z-ADD     1             arr(s)
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   EVALR     c = v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      *ALL'x'       v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVEL     *BLANKS       v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     *ISO          TEST(D)                 c12                    41
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     *ISO0         MOVE      d             c8
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     *ISO0         MOVE      c8            d
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
::END
::resource c4W
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |2/4/0/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/1/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY       ab,cd|3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=xxxxx< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=     < 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270102 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-03-05 20270305 20270306
DSPLY  v=ab,cd< 111 000
::END
::resource c5
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     *ISO          MOVE      n8            d
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     *ISO          MOVE      d             n8
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     *ISO          MOVE      c12           d
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     d             IFLT      *HIVAL
     C                   ADD       100           n
     C                   ENDIF
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      *LOVAL        d
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   Z-ADD     n             s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     10            SUB       n             s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   SETON                                        41
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   SELECT
     C     s             WHENEQ    3
     C                   ADD       1             n
     C                   ENDSL
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
::END
::resource c5W
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-03-06 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270102
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-03-07 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/102/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  0001-01-01 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |2/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |8/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY  xyz       |3/4/3/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
::END
::resource c6
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     d             COMP      e                                  414243
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     v             COMP      c                                  414243
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     v             COMP      c                                  414143
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     f             COMP      1                                  414243
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     d             CABGT     e             T5                   414243
     C     'no jump'     DSPLY
     C     T5            TAG
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     d             CAB       e             T6                   41
     C     'no jump'     DSPLY
     C     T6            TAG
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     c             CABLE     v             T7
     C     'no jump'     DSPLY
     C     T7            TAG
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     d             CASGT     e             SR                   41
     C                   ENDCS
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     c             CASEQ     v             SR
     C                   ENDCS
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     1             CASLT     f             SR
     C                   ENDCS
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      n             v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVEL     n             v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C     SR            BEGSR
     C     'sub'         DSPLY
     C                   ENDSR
::END
::resource c6W
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 010
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY  no jump
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  sub
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  sub
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=00002< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=00002< 111 000
::END
::resource c7
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      -7            v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     c             CAT(P)    v:2           c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   CAT       v             c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     v             CAT       '!'           v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     2             SUBST(P)  v             c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   SUBST     v:n           c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'ab':'AB'     XLATE(P)  v:2           c
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'cd'          SCAN      v                                      41
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'a'           SCAN      v:5           n                      4142
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'abcd,'       CHECK     v                                      41
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'cdx':2       SCAN      v             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     1             ADD(H)    f             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
::END
::resource c7W
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cP< 111 000
DSPLY  xyz  ab,cd|3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  ab        |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  b,cd      |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  aB,cd     |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 100
DSPLY  xyz       |3/4/0/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/4/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/3/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
::END
::resource c8
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     2             DIV(H)    f             n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   Z-SUB     f             f
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     1             ADD       f             arr
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     arr           ADD       arr           arr
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   SUB       10            s                    414243
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     7             DIV       2             l
     C                   MVR                     n
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     s             DOUEQ     3
     C                   ADD       1             n
     C                   ENDDO
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   DO        1             arr(2)
     C                   ADD       1             n
     C                   ENDDO
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   CLEAR                   arr(2)
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   CLEAR                   l
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   CLEAR                   f
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   CLEAR                   v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
::END
::resource c8W
DSPLY  xyz       |3/4/1/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/-1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 222 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 222 000
DSPLY  xyz       |-7/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 010
DSPLY  xyz       |3/3/1/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/3/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/3/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 121 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 101 000
DSPLY  xyz       |3/0/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+0.000000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=< 111 000
::END
::resource c9
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab,cd')
     D s               S              3I 0 INZ(3)
     D l               S             20I 0 INZ(4)
     D f               S              8F   INZ(1.5)
     D c               S             10A   INZ('xyz')
     D n               S              5P 0 INZ(2)
     D d               S               D   INZ(D'2027-01-02')
     D e               S               D
     D arr             S              3I 0 DIM(4) INZ(1)
     D c8              S              8A   INZ('20270305')
     D n8              S              8S 0 INZ(20270306)
     D c12             S             10A   INZ('2027-03-07')
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   RESET                   v
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   RESET                   arr
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      '-5'          s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   MOVE      123           s
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     'c'           SCAN      v             arr(2)
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C                   SORTA     arr
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
      /free
       reset v;
       s=3;
       l=4;
       f=1.5;
       c='xyz';
       n=2;
       d=d'2027-01-02';
       arr=1;
       n8=20270306;
       c8='20270305';
       clear e;
       *in41=*off;
       *in42=*off;
       *in43=*off;
      /end-free
     C     v             IFEQ      *ON
     C                   ADD       100           n
     C                   ENDIF
      /free
       dsply (c+'|'+%char(s)+'/'+%char(l)+'/'+%char(n)+'/'+%char(f));
       dsply (%char(d)+' '+c8+' '+%char(n8));
       dsply ('v='+v+'< '+%char(arr(1))+%char(arr(2))+%char(arr(3))
       +' '+*in41+*in42+*in43);
      /end-free
     C                   EVAL      *INLR = *ON
     C                   RETURN
::END
::resource c9W
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |5/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |123/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 141 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
DSPLY  xyz       |3/4/2/+1.500000000000000E+000
DSPLY  2027-01-02 20270305 20270306
DSPLY  v=ab,cd< 111 000
::END
::resource c10
/* CRTBNDRPG: PGM */
     D n               S              5P 0
     D tries           S              5P 0
     D pt              S              6A
     D a               S              5P 0
     D done            C                   '*CANCL'
     C                   ADD       1             tries
     C                   IF        tries > 3
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C                   ENDIF
     C     tries         DSPLY
     C     5             DIV       n             a
     C     a             DSPLY
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C     *PSSR         BEGSR
     C                   IF        tries = 2
     C                   EVAL      n = 5
     C                   ENDIF
     C                   MOVEL     '*GETIN'      pt
     C                   ENDSR     pt
::END
::resource c10W
DSPLY      1
DSPLY      2
DSPLY      3
DSPLY      1
::END
::resource c11
/* CRTBNDRPG: PGM */
     D n               S              5P 0
     D tries           S              5P 0
     D pt              S              6A
     D a               S              5P 0
     D done            C                   '*CANCL'
     C                   ADD       1             tries
     C                   IF        tries > 3
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C                   ENDIF
     C     tries         DSPLY
     C     5             DIV       n             a
     C     a             DSPLY
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C     *PSSR         BEGSR
     C     'err'         DSPLY
     C                   ENDSR     done
::END
::resource c11W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
DSPLY      1
DSPLY  err
::END
::resource c12
/* CRTBNDRPG: PGM */
     D n               S              5P 0
     D tries           S              5P 0
     D pt              S              6A
     D a               S              5P 0
     D done            C                   '*CANCL'
     C                   ADD       1             tries
     C                   IF        tries > 3
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C                   ENDIF
     C     tries         DSPLY
     C     5             DIV       n             a
     C     a             DSPLY
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C     *PSSR         BEGSR
     C     'err'         DSPLY
     C                   ENDSR     pt
::END
::resource c12W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
DSPLY      1
DSPLY  err
::END
::resource c13
/* CRTBNDRPG: PGM */
     D n               S              5P 0
     D tries           S              5P 0
     D pt              S              6A
     D a               S              5P 0
     D done            C                   '*CANCL'
     C                   ADD       1             tries
     C                   IF        tries > 3
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C                   ENDIF
     C     tries         DSPLY
     C     5             DIV       n             a
     C     a             DSPLY
     C                   EVAL      *INLR = *ON
     C                   RETURN
     C     *PSSR         BEGSR
     C                   ENDSR     '*NOPE'
::END
::resource c13W
NOT_MODELLED ENDSR with *NOPE 21
::END
::resource c14
/* CRTBNDRPG: PGM */
**free
dcl-ds m qualified;
  dcl-ds row dim(3);
    col int(10) dim(3) inz(2);
  end-ds;
end-ds;
dcl-s v int(10) dim(3);
dcl-s r int(5) inz(2);
m.row(2).col(3) = 9;
v = m.row(r).col;
dsply %char(v(3));
m.row(1).col = 4;
dsply %char(m.row(1).col(2));
*inlr=*on;
::END
::resource c14W
DSPLY  9
DSPLY  4
::END
::resource c15
/* CRTBNDRPG: PGM */
**free
dcl-ds m qualified;
  dcl-ds row dim(3);
    col packed(5:0) dim(4);
  end-ds;
end-ds;
dcl-s r int(10);
dcl-s c int(10);
for r = 1 to 3;
  for c = 1 to 4;
    m.row(r).col(c) = r * 10 + c;
  endfor;
endfor;
dsply %char(%xfoot(m.row(2).col));
dsply %char(%maxarr(m.row(3).col));
dsply %char(%lookup(13 : m.row(1).col));
dsply %char(%elem(m.row(1).col));
m.row(1).col = m.row(3).col;
dsply %char(m.row(1).col(4));
m.row(2).col = 7;
dsply %char(%xfoot(m.row(2).col));
*inlr = *on;
::END
::resource c15W
DSPLY  90
DSPLY  4
DSPLY  3
DSPLY  4
DSPLY  34
DSPLY  28
::END
::resource c16
/* CRTBNDRPG: PGM */
**free
dcl-ds matrix qualified;
  dcl-ds row dim(3);
    col int(10) dim(3);
  end-ds;
end-ds;
dcl-s r int(5);
dcl-s c int(5);
dcl-s trace int(10);
for r = 1 to %elem(matrix.row);
  for c = 1 to %elem(matrix.row.col);
    matrix.row(r).col(c) = r * c;
    if r <> c;
      iter;
    endif;
    trace += matrix.row(r).col(c);
  endfor;
endfor;
dsply %char(trace);
dsply %char(%xfoot(matrix.row(2).col));
*inlr = *on;
::END
::resource c16W
DSPLY  14
DSPLY  12
::END
::resource c17
/* CRTBNDRPG: PGM */
     D dayName         PR            10A
     D  d                              D   CONST
     D s               S             10A
     C                   EVAL      s = dayName(D'2027-01-02')
     C     s             DSPLY
     C                   EVAL      s = dayName(D'2027-01-04')
     C     s             DSPLY
     C                   EVAL      *INLR = *ON
     P dayName         B
     D dayName         PI            10A
     D  d                              D   CONST
     D base            C                   D'2023-01-01'
     D n               S             10I 0
     C                   EVAL      n = %REM(%DIFF(d : base : *DAYS) : 7)
     C                   SELECT
     C                   WHEN      n = 0
     C                   RETURN    'Sunday'
     C                   WHEN      n = 6
     C                   RETURN    'Saturday'
     C                   ENDSL
     C                   RETURN    'Weekday'
     P                 E
::END
::resource c17W
DSPLY  Saturday
DSPLY  Weekday
::END
::resource c18
/* CRTBNDRPG: PGM */
**free
dcl-s lst varchar(10) dim(5);
dcl-s i int(10);
dcl-s found ind inz(*off);
dcl-c LIMIT const(3);
dcl-c PI 3.14159;
dcl-c MSG 'It''s ok';
lst(1) = 'x';
for i = 1 by 2 to 9;
  if i > LIMIT;
    leave;
  endif;
endfor;
dsply %char(i);
dsply MSG;
dsply %char(%dec(PI * 2 : 5 : 2));
found = (%lookup('x' : lst) > 0);
if found and not (i < 3);
  dsply 'found';
endif;
i = %len(%trimr(lst(1))) + %size(lst) / %elem(lst);
dsply %char(i);
*inlr = *on;
::END
::resource c18W
DSPLY  5
DSPLY  It's ok
DSPLY  6.28
DSPLY  found
DSPLY  3
::END
::resource c19
/* CRTBNDRPG: PGM */
**free
dcl-ds req qualified;
  hdr char(10);
  *n char(2);
  amount zoned(7:2);
  cnt bindec(4:0);
  flag ind;
end-ds;
dcl-ds alt likeds(req) inz(*likeds);
dcl-s raw char(25);
clear req;
req.hdr = 'HEAD';
req.amount = 12.34;
req.cnt = 7;
req.flag = *on;
alt = req;
raw = req;
dsply %subst(raw : 13 : 7);
if alt = req;
  dsply 'same';
endif;
reset alt;
dsply (alt.hdr + '/' + %char(alt.amount));
dsply %char(%size(req));
*inlr = *on;
::END
::resource c19W
DSPLY  0001234
DSPLY  same
DSPLY            /.00
DSPLY  22
::END
::resource c20
/* CRTBNDRPG: PGM */
**free
dcl-ds emp_t qualified template;
  id packed(5:0);
  name varchar(20);
  boss int(10);
end-ds;
dcl-ds emps likeds(emp_t) dim(4) inz;
dcl-s cnt int(10) inz(0);
add(1:'Ann':0);
add(2:'Bob':1);
add(3:'Cat':1);
show(emps:cnt);
change(emps(2));
dsply emps(2).name;
*inlr = *on;
return;

dcl-proc add;
  dcl-pi *n;
    id packed(5:0) value;
    name varchar(20) const;
    boss int(10) value;
  end-pi;
  cnt += 1;
  emps(cnt).id = id;
  emps(cnt).name = name;
  emps(cnt).boss = boss;
end-proc;

dcl-proc show;
  dcl-pi *n;
    list likeds(emp_t) dim(4) const;
    n int(10) const;
  end-pi;
  dcl-s i int(10);
  for i = 1 to n;
    dsply (%char(list(i).id) + ' ' + list(i).name);
  endfor;
end-proc;

dcl-proc change;
  dcl-pi *n;
    e likeds(emp_t);
  end-pi;
  e.name = %trim(e.name) + '!';
end-proc;
::END
::resource c20W
DSPLY  1 Ann
DSPLY  2 Bob
DSPLY  3 Cat
DSPLY  Bob!
::END
::resource c21
/* CRTBNDRPG: PGM */
**free
dcl-s ts timestamp inz(z'2027-01-02-03.04.05.123456');
dcl-s d date;
dcl-s t time;
dcl-s secs int(10);
d = %date(ts);
t = %time(ts);
dsply %char(d : *eur);
dsply %char(t : *usa);
d = d + %months(1) + %days(3);
dsply %char(d);
secs = %diff(ts : z'2027-01-01-00.00.00.000000' : *seconds);
dsply %char(secs);
dsply %char(%subdt(ts : *hours));
dsply %char(%date(20270131 : *iso) + %months(1));
dsply %char(%dec(d : *ymd));
dsply %char(%date('31/12/26' : *dmy));
d = d'2027-03-31' - %months(1);
dsply %char(d);
dsply %char(ts + %minutes(61));
test(de) *iso '2027-02-30';
if %error;
  dsply 'bad date';
endif;
*inlr = *on;
::END
::resource c21W
DSPLY  02.01.2027
DSPLY  03:04 AM
DSPLY  2027-02-05
DSPLY  97445
DSPLY  3
DSPLY  2027-02-28
DSPLY  270205
DSPLY  2026-12-31
DSPLY  2027-02-28
DSPLY  2027-01-02-04.05.05.123456
DSPLY  bad date
::END
::resource c22
/* CRTBNDRPG: PGM */
**free
dcl-ds line qualified dim(3);
  sku char(5);
  qty packed(5:0);
  price packed(7:2);
end-ds;
dcl-s total packed(11:2);
dcl-s i int(5);
dcl-s avg packed(9:3);
line(1).sku = 'B';
line(1).qty = 3;
line(1).price = 1.25;
line(2).sku = 'A';
line(2).qty = 1;
line(2).price = 10;
line(3).sku = 'C';
line(3).qty = 2;
line(3).price = 0.99;
sorta line(*).sku;
for i = 1 to %elem(line);
  total += line(i).qty * line(i).price;
  dsply (line(i).sku + %editc(line(i).price : 'J'));
endfor;
dsply ('Total: ' + %trim(%editc(total : '1')));
eval(h) avg = total / 3;
dsply %char(avg);
dsply %char(%dech(total / 7 : 7 : 2));
dsply %char(%int(total)) ;
dsply %char(%rem(17 : 5)) ;
dsply %char(%div(-17 : 5)) ;
dsply %char(%abs(-3.5)) ;
i = %lookup('B' : line(*).sku);
dsply %char(i);
*inlr = *on;
::END
::resource c22W
DSPLY  A        10.00
DSPLY  B         1.25
DSPLY  C          .99
DSPLY  Total: 15.73
DSPLY  5.243
DSPLY  2.25
DSPLY  15
DSPLY  2
DSPLY  -3
DSPLY  3.5
DSPLY  2
::END
::resource c23
/* CRTBNDRPG: PGM */
**free
dcl-s a int(3) dim(2) inz(7);
dcl-s b int(20) dim(2) inz(-5);
dcl-s v varchar(9) dim(2) inz('ab');
dcl-s d date dim(2) inz(d'2027-01-02');
dcl-s f float(8) dim(2) inz(0.5);
dsply (%char(a(2))+%char(b(2))+v(2)+'.'+%char(d(2)));
dsply %char(f(2));
clear v;
reset v;
dsply v(1);
*inlr=*on;
::END
::resource c23W
DSPLY  7-5ab.2027-01-02
DSPLY  +5.000000000000000E-001
DSPLY  ab
::END
::resource c24
/* CRTBNDRPG: PGM */
     D v               S             20A   VARYING INZ('ab')
     D n               S              5P 0 INZ(2)
     C     v             CAT       v:n           v
     C                   EVAL      v = 'abcdefgh'
     C     'xy'          CAT       'z':n         v
     C     v             DSPLY
     C                   SETON                                        LR
::END
::resource c24W
DSPLY  xy  zfgh
::END
::resource c25
/* RPGCOPY: UTILPR */
       dcl-ds cust_t qualified template;
         no int(10);
         name varchar(20);
         bal packed(9:2);
       end-ds;
       dcl-pr getCust likeds(cust_t);
         no int(10) const;
       end-pr;
       dcl-pr putCust;
         c likeds(cust_t);
         up ind const options(*nopass);
       end-pr;
       dcl-pr total packed(11:2);
         v packed(9:2) dim(3) const;
       end-pr;
       dcl-pr nextDay date;
         d date const;
         n int(5) value options(*nopass);
       end-pr;
       dcl-pr fill extproc(*dclcase);
         p pointer value;
         n int(10) value;
       end-pr;
       dcl-pr make pointer;
         s varchar(50) const;
       end-pr;
       dcl-pr isOk ind;
         s char(5) const;
       end-pr;
       dcl-pr bad int(10);
         n int(10) value;
       end-pr;
       dcl-pr twice varchar(40);
         s varchar(20) const;
       end-pr;
/* CRTRPGMOD: PGM */
**free
ctl-opt dftactgrp(*no);
/copy UTILPR
dcl-ds c likeds(cust_t);
dcl-s t packed(9:2) dim(3) inz(1.25);
dcl-s p pointer;
dcl-s b char(10);
dcl-s v varchar(50) based(p);
c = getCust(7);
dsply (%char(c.no) + c.name + %char(c.bal));
putCust(c);
dsply c.name;
putCust(c : *on);
dsply c.name;
dsply %char(total(t));
dsply %char(nextDay(d'2027-02-28'));
dsply %char(nextDay(d'2027-02-28' : 5));
fill(%addr(b) : 4);
dsply ('[' + b + ']');
p = make('hello');
dsply v;
if isOk('abc') and not isOk('');
  dsply 'ok';
endif;
dsply twice('xy');
monitor;
  dsply %char(bad(0));
on-error;
  dsply ('status ' + %char(%status));
endmon;
dsply %char(bad(5));
dsply %char(here(3));
*inlr = *on;
return;
dcl-proc here;
  dcl-pi *n int(10);
    n int(10) value;
  end-pi;
  dcl-s w varchar(20);
  w = twice('q');
  return n * %len(w);
end-proc;
/* CRTRPGMOD: UTILS */
**free
ctl-opt nomain;
/copy UTILPR
dcl-proc getCust export;
  dcl-pi *n likeds(cust_t);
    no int(10) const;
  end-pi;
  dcl-ds r likeds(cust_t);
  r.no = no;
  r.name = 'Cust' + %char(no);
  r.bal = no * 1.5;
  return r;
end-proc;
dcl-proc putCust export;
  dcl-pi *n;
    c likeds(cust_t);
    up ind const options(*nopass);
  end-pi;
  if %parms > 1;
    c.name = %upper(c.name);
  else;
    c.name += '!';
  endif;
end-proc;
dcl-proc total export;
  dcl-pi *n packed(11:2);
    v packed(9:2) dim(3) const;
  end-pi;
  return %xfoot(v);
end-proc;
dcl-proc nextDay export;
  dcl-pi *n date;
    d date const;
    n int(5) value options(*nopass);
  end-pi;
  if %parms < 2;
    return d + %days(1);
  endif;
  return d + %days(n);
end-proc;
dcl-proc fill export;
  dcl-pi *n extproc(*dclcase);
    p pointer value;
    n int(10) value;
  end-pi;
  dcl-s x char(10) based(p);
  x = *all'*';
  %subst(x : n + 1) = ' ';
end-proc;
dcl-proc make export;
  dcl-pi *n pointer;
    s varchar(50) const;
  end-pi;
  dcl-s keep varchar(50) static;
  keep = s + ' kept';
  return %addr(keep);
end-proc;
/* CRTRPGMOD: MORE */
     H NOMAIN
      /COPY UTILPR
     D dup             PR            40A   VARYING
     D  s                            20A   VARYING CONST
     P isOk            B                   EXPORT
     D isOk            PI              N
     D  s                             5A   CONST
     C                   RETURN    s <> *BLANKS
     P isOk            E
     P bad             B                   EXPORT
     D bad             PI            10I 0
     D  n                            10I 0 VALUE
     C                   RETURN    100 / n
     P bad             E
     P twice           B                   EXPORT
     D twice           PI            40A   VARYING
     D  s                            20A   VARYING CONST
     C                   RETURN    dup(s)
     P twice           E
/* CRTRPGMOD: DEEP */
**free
ctl-opt nomain;
dcl-proc dup export;
  dcl-pi *n varchar(40);
    s varchar(20) const;
  end-pi;
  return s + s;
end-proc;
::END
::resource c25W
DSPLY  7Cust710.50
DSPLY  Cust7!
DSPLY  CUST7!
DSPLY  3.75
DSPLY  2027-03-01
DSPLY  2027-03-05
DSPLY  [****      ]
DSPLY  hello kept
DSPLY  ok
DSPLY  xyxy
DSPLY  status 202
DSPLY  20
DSPLY  6
::END
::resource c26
/* CRTBNDRPG: PGM */
**free
dcl-pr quscrtus extpgm('QUSCRTUS');
  name char(20) const;
  attr char(10) const;
  size int(10) const;
  init char(1) const;
  auth char(10) const;
  text char(50) const;
  repl char(10) const options(*nopass);
  err likeds(ec) options(*nopass);
end-pr;
dcl-pr qusptrus extpgm('QUSPTRUS');
  name char(20) const;
  p pointer;
  err likeds(ec) options(*nopass);
end-pr;
dcl-pr qusrtvus extpgm('QUSRTVUS');
  name char(20) const;
  pos int(10) const;
  len int(10) const;
  data char(100) options(*varsize);
end-pr;
dcl-pr quschgus extpgm('QUSCHGUS');
  name char(20) const;
  pos int(10) const;
  len int(10) const;
  data char(100) const options(*varsize);
  force char(1) const;
end-pr;
dcl-pr qusdltus extpgm('QUSDLTUS');
  name char(20) const;
  err likeds(ec);
end-pr;
dcl-ds ec qualified;
  prov int(10) inz(%size(ec));
  avail int(10);
  id char(7);
  *n char(1);
  data char(50);
end-ds;
dcl-s p pointer;
dcl-c SPC 'MYSPACE   QTEMP';
dcl-s buf char(10);
dcl-s text char(20) based(p);
dcl-ds list qualified based(p);
  n int(10);
  dcl-ds e dim(100);
    k packed(5:0);
    t char(7);
  end-ds;
end-ds;
qusptrus(SPC : p : ec);
dsply (ec.id + ' ' + %char(ec.avail) + ' ' + ec.data);
quscrtus(SPC : 'X' : 2000 : ' ' : '*ALL' : 'text' : '*YES' : ec);
dsply %char(ec.avail);
qusptrus(SPC : p);
list.n = 2;
list.e(1).k = 77;
list.e(1).t = 'seven';
list.e(2).k = -5;
quschgus(SPC : 9 : 3 : 'NEW' : '0');
qusrtvus(SPC : 9 : 10 : buf);
dsply buf;
dsply (%char(list.n) + ' ' + %char(list.e(2).k) + ' ' + list.e(1).t);
quscrtus(SPC : 'X' : 30 : '*' : '*ALL' : 'text' : '*NO' : ec);
dsply ec.id;
quscrtus(SPC : 'X' : 30 : '*' : '*ALL' : 'text' : '*YES' : ec);
qusptrus(SPC : p);
dsply text;
qusdltus(SPC : ec);
monitor;
  qusptrus(SPC : p);
on-excp 'CPF9801';
  dsply 'gone';
endmon;
*inlr = *on;
::END
::resource c26W
DSPLY  CPF9801 36 MYSPACE   QTEMP
DSPLY  0
DSPLY  NEWn  ..)
DSPLY  2 -5 sNEWn
DSPLY  CPF9870
DSPLY  ********************
DSPLY  gone
::END
::resource c27
/* CRTBNDRPG: PGM */
     D ds              DS                  OCCURS(3)
     D  a                             2A
     D d               S               D   INZ(D'2027-01-02')
     D c               S             10A   INZ('abcdef')
     D n               S              5P 0
     C     5             OCCUR(E)  ds
     C                   EXSR      show
     C     2             OCCUR(E)  ds
     C                   EXSR      show
     C     5             SUBST(E)  c:20          x                10
     C                   EXSR      show
     C     'c'           SCAN(E)   c:20          n
     C                   EXSR      show
     C     d             ADDDUR(E) 9999:*Y       d
     C                   EXSR      show
     C                   EVAL      *INLR = *ON
     C     show          BEGSR
     C                   IF        %ERROR
     C                   EVAL      c = 'E ' + %CHAR(%STATUS)
     C                   ELSE
     C                   EVAL      c = 'ok'
     C                   ENDIF
     C     c             DSPLY
     C                   ENDSR
::END
::resource c27W
DSPLY  E 122
DSPLY  ok
DSPLY  E 100
DSPLY  E 100
DSPLY  E 113
::END
::resource c28
/* CRTBNDRPG: PGM */
     D p               PR
     D  n                            10I 0 VALUE
     D v               S             20A   VARYING INZ('abcdef')
     C                   CALLP(E)  p(0)
     C                   IF        %ERROR
     C     'e'           DSPLY
     C                   ENDIF
     C     2             SUBST     v:3           y                 5
     C     y             DSPLY
     C     v             CAT       'x'           z                12
     C     z             DSPLY
     C                   EVAL      *INLR = *ON
     P p               B
     D                 PI
     D  n                            10I 0 VALUE
     C                   EVAL      n = 1 / n
     P                 E
::END
::resource c28W
DSPLY  e
DSPLY  cd
DSPLY  abcdefx
::END
::resource c29
/* CRTBNDRPG: PGM */
     C     *ENTRY        PLIST
     C                   PARM                    P1               10
     C                   PARM                    P2                5 0
     C                   IF        %PARMS = 0
     C     'none'        DSPLY
     C                   ENDIF
     C                   CALL(E)   'NOPGM'
     C                   PARM      'A'           Q1                1
     C                   PARM                    Q2               15 5
     C                   IF        %ERROR
     C     'err'         DSPLY
     C                   EVAL      *IN60 = (%STATUS = 211)
     C   60'211'         DSPLY
     C                   ENDIF
     C                   BITON     '0123'        B1                1
     C                   TESTB     '01'          B1                       70
     C   70'bits'        DSPLY
     C                   MOVE      'ABC'         A3                3
     C                   MOVEL     A3            A5                5
     C                   MOVE      A3            A5
     C     A5            DSPLY
     C     A3            CAT(P)    'X':2         A8                8
     C     A8            DSPLY
     C     5             DO        20            I                 3 0
     C     I             COMP      10                                 7172
     C   71              LEAVE
     C                   ENDDO     5
     C     I             DSPLY
     C                   SETON                                        LR
::END
::resource c29W
DSPLY  none
DSPLY  err
DSPLY  211
DSPLY  bits
DSPLY  ABABC
DSPLY  ABC  X
DSPLY   15
::END
::resource c30
/* CRTBNDRPG: PGM */
     D DS1             DS
     D  F1                     1      5A
     D  F2                     6     10  0
     D  F3                    11     13P 2
     D ARR             S             10A   DIM(3) CTDATA PERRCD(1)
     D TABC            S              2A   DIM(3) CTDATA PERRCD(3)
     D TABN            S             10A   DIM(3) ALT(TABC)
     D X               S              3  0
     C                   EVAL      F1 = 'ABCDE'
     C                   EVAL      F2 = 123
     C                   EVAL      F3 = 45.67
     C                   MOVEL     DS1           S10              10
     C     S10           DSPLY
     C     'B2'          LOOKUP    TABC          TABN                     50
     C   50TABN          DSPLY
     C                   Z-ADD     1             X
     C     'TWO       '  LOOKUP    ARR(X)                                 51
     C   51X             DSPLY
     C                   EVAL      *INLR = *ON
** ARR
ONE
TWO
THREE
** TABC
A1first     B2second    C3third
::END
::resource c30W
DSPLY  ABCDE00123
DSPLY  second
DSPLY    2
::END
::resource c31
/* CRTBNDRPG: PGM */
**free
dcl-s a packed(15:5) inz(12345.6789);
dcl-s b zoned(9:2) inz(-42.5);
dcl-s c char(20);
dcl-s d date inz(d'2027-01-02');
dcl-s i int(20) inz(9007199254740993);
dsply %editc(a : 'J');
dsply %editc(b : 'P');
dsply %editc(b : 'A' : '*');
dsply %editc(%abs(b) : '4' : '$');
dsply %char(i);
c = %char(d : *jul/);
dsply c;
dsply %char(%subdt(d : *y));
dsply (%char(a) + %char(%len(%char(a))));
*inlr = *on;
::END
::resource c31W
DSPLY         12,345.67890
DSPLY       -42.50
DSPLY         *42.50CR
DSPLY       $42.50
DSPLY  9007199254740993
DSPLY  27/002
DSPLY  2027
DSPLY  12345.6789011
::END
::resource c32
/* CRTBNDRPG: PGM */
**free
dcl-pr handler ind;
  msg varchar(50) const;
end-pr;
dcl-s p pointer(*proc) inz(%paddr(handler));
dcl-pr dyn ind extproc(p);
  msg varchar(50) const;
end-pr;
dcl-s r ind;
r = dyn('one');
if r;
  dsply 'true';
endif;
if handler('two') = *off;
  dsply 'false';
endif;
*inlr = *on;

dcl-proc handler;
  dcl-pi *n ind;
    msg varchar(50) const;
  end-pi;
  dcl-s count int(10) static inz(5);
  count += 1;
  dsply (msg + %char(count));
  return (msg = 'one');
  on-exit;
    dsply 'bye';
end-proc;
::END
::resource c32W
DSPLY  one6
DSPLY  bye
DSPLY  true
DSPLY  two7
DSPLY  bye
DSPLY  false
::END
::resource c33
/* CRTBNDRPG: PGM */
**free
dcl-pr add int(10);
a int(10) const;
end-pr;
dsply %char(add(1));
*inlr=*on;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc add export;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a+b;
end-proc;
::END
::resource c33W
BAD_OPERAND the prototype ADD has 1 parameter(s), and the procedure ADD of the module M1 has 2, one returning a value 5
::END
::resource c34
/* CRTBNDRPG: PGM */
**free
dcl-pr add int(10);
a int(10) const;
b packed(5:0) const;
end-pr;
dsply %char(add(1:2));
*inlr=*on;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc add export;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a+b;
end-proc;
::END
::resource c34W
BAD_OPERAND parameter 2 of the prototype ADD is PACKED(5), and in the procedure ADD it is INT(10) 5
::END
::resource c35
/* CRTBNDRPG: PGM */
**free
dcl-pr add int(10);
a int(10) value;
b int(10) const;
end-pr;
dsply %char(add(1:2));
*inlr=*on;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc add export;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a+b;
end-proc;
::END
::resource c35W
BAD_OPERAND parameter 1 of the prototype ADD and of the procedure ADD are not passed in the same way: one has VALUE 5
::END
::resource c36
/* CRTBNDRPG: PGM */
**free
dcl-pr plus int(10) extproc('add');
a int(10) const;
b int(10) const;
end-pr;
dsply %char(plus(1:2));
*inlr=*on;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc add export;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a+b;
end-proc;
::END
::resource c36W
MESSAGE sends the escape message RPG9001: RPG9001 The RPG program PGM ended with an error.
::END
::resource c37
/* CRTBNDRPG: PGM */
**free
dcl-pr plus int(10) extproc('ADD');
a int(10) const;
b int(10) const;
end-pr;
dsply %char(plus(1:2));
*inlr=*on;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc add export;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a+b;
end-proc;
::END
::resource c37W
DSPLY  3
::END
::resource c38
/* CRTBNDRPG: PGM */
**free
dcl-pr add int(10);
a int(10) const;
b int(10) const;
end-pr;
dsply %char(add(1:2));
*inlr=*on;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc add;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a+b;
end-proc;
::END
::resource c38W
NOT_MODELLED the prototype ADD of something outside of this source 10
::END
::resource c39
/* CRTBNDRPG: PGM */
**free
dcl-pr add int(10);
a int(10) const;
b int(10) const;
end-pr;
dsply %char(add(1:2));
*inlr=*on;
dcl-proc add;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a*100+b;
end-proc;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc add export;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a+b;
end-proc;
::END
::resource c39W
DSPLY  102
::END
::resource c40
/* CRTBNDRPG: PGM */
**free
dcl-pr add int(10);
a int(10) const options(*omit);
b int(10) const;
end-pr;
dsply %char(add(*omit:2));
*inlr=*on;
/* CRTRPGMOD: M1 */
**free
ctl-opt nomain;
dcl-proc add export;
dcl-pi *n int(10);
a int(10) const;
b int(10) const;
end-pi;
return a+b;
end-proc;
::END
::resource c40W
BAD_OPERAND parameter 1 has OPTIONS(*OMIT) in the prototype ADD or in the procedure ADD, and not in both 5
::END
::resource c41
/* CRTBNDRPG: PGM */
**free
dcl-s x char(3) inz('abc');
t();
t();
dsply %char(r(3));
*inlr=*on;
dcl-proc t;
dcl-s p pointer;
dcl-s q pointer inz(%addr(x));
if p=*null and q<>*null;
dsply 'null';
else;
dsply 'old value';
endif;
p=%addr(x);
q=*null;
end-proc;
dcl-proc r;
dcl-pi *n int(10);
n int(10) value;
end-pi;
dcl-s p pointer;
dcl-ds d qualified;
c char(3);
p pointer;
end-ds;
dcl-s k int(10);
p=%addr(x);
d.p=*null;
if n>0;
p=*null;
d.p=%addr(x);
k=r(n-1);
if p=*null and d.p=%addr(x);
return k+1;
endif;
endif;
return k;
end-proc;
::END
::resource c41W
DSPLY  null
DSPLY  null
DSPLY  3
::END
::resource c42
/* CRTBNDRPG: PGM */
**free
dcl-ds ec qualified;
prov int(10) inz(%size(ec));
avail int(10);
data char(50);
end-ds;
dcl-ds two likeds(ec) inz(*likeds);
dcl-s z packed(5:0) inz(%size(late));
dcl-s e packed(5:0) inz(%elem(late));
dcl-s late char(12) dim(3);
dsply (%char(ec.prov)+' '+%char(two.prov)+' '+%char(z)+' '+%char(e));
clear ec;
reset ec;
dsply %char(ec.prov);
*inlr=*on;
::END
::resource c42W
DSPLY  58 58 12 3
DSPLY  58
::END
::resource c43
/* CRTBNDRPG: PGM */
**free
dcl-pr cmd int(10) extproc('system');
c pointer value options(*string);
end-pr;
dsply %char(cmd('CRTDTAARA DTAARA(QTEMP/Y) TYPE(*CHAR) LEN(5)'));
if cmd('CRTDTAARA DTAARA(QTEMP/Y) TYPE(*CHAR) LEN(5)')<>0;
dsply 'failed';
endif;
exsr s;
*inlr=*on;
begsr s;
dsply %char(cmd('DLTDTAARA DTAARA(QTEMP/Y)'));
endsr;
::END
::resource c43W
DSPLY  0
DSPLY  failed
DSPLY  0
::END
::resource c44
/* CRTBNDRPG: PGM */
**free
dcl-ds m occurs(3) qualified;
a char(2);
n packed(3:0);
end-ds;
dcl-s i int(5);
for i=1 to %elem(m);
%occur(m)=i;
m.a='A'+%char(i);
m.n=i*10;
endfor;
%occur(m)=2;
dsply (m.a+%char(m.n)+' '+%char(%elem(m))+' '+%char(%size(m:*all)));
*inlr=*on;
::END
::resource c44W
DSPLY  A220 3 12
::END
::resource c45
/* CRTBNDRPG: PGM */
     C                   EVAL      *IN01 = f(3) = 7
     C   01'yes'         DSPLY
     C                   EVAL      *INLR = *ON
     P f               B
     D f               PI            10I 0
     D  n                            10I 0 VALUE
     C                   RETURN    g(n)
     P f               E
     P g               B
     D g               PI            10I 0
     D  n                            10I 0 VALUE
     C                   RETURN    n + 4
     P g               E
::END
::resource c45W
DSPLY  yes
::END

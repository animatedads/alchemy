/* test_likeds.rex - RPG IV: a data structure as a pattern (TEMPLATE), structures and subfields laid out like it (LIKEDS), arrays as subfields.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
.local~passed=0; .local~failed=0; nl="0A"x
t="**FREE"nl"DCL-DS addr_t QUALIFIED TEMPLATE;"nl"  city CHAR(8);"nl"  zip ZONED(5:0);"nl"  tags CHAR(2) DIM(3);"nl"  nums PACKED(3:0) DIM(2);"nl"END-DS;"nl
ord="DCL-DS ord QUALIFIED INZ;"nl"  id INT(10);"nl"  ship LIKEDS(addr_t);"nl"  bill LIKEDS(addr_t);"nl"END-DS;"nl
home="DCL-DS home LIKEDS(addr_t);"nl
lr="*INLR = *ON;"nl

call is "a structure like a pattern has its subfields, under its own name",run(t||home"home.city = 'PAISLEY'; home.zip = 12345;"nl"DSPLY (home.city + %CHAR(home.zip));"nl||lr),"PAISLEY 12345"
call is "a subfield like a pattern: three names deep",run(t||ord"ord.ship.city = 'OMAHA'; ord.bill.city = 'LEITH';"nl"DSPLY (ord.ship.city + ord.bill.city);"nl||lr),"OMAHA   LEITH"
call is "the subfield is a field of its own: one structure moved into another",run(t||ord||home"ord.ship.city = 'OMAHA'; ord.ship.zip = 7; home = ord.ship;"nl"DSPLY (home.city + %CHAR(home.zip));"nl||lr),"OMAHA   7"
call is "an array as a subfield, with an index that is a field",run(t||home"DCL-S i INT(10);"nl"FOR i = 1 TO 3; home.tags(i) = 'T' + %CHAR(i); ENDFOR;"nl"DSPLY (home.tags(1) + home.tags(2) + home.tags(3));"nl||lr),"T1T2T3"
call is "a numeric array as a subfield of a structure with INZ begins with zeros",run(t||ord"ord.ship.nums(2) = 5;"nl"DSPLY %CHAR(ord.ship.nums(1) + ord.ship.nums(2));"nl||lr),"5"
call is "the length of a structure like a pattern, and the elements of its array",run(t||home"DSPLY (%CHAR(%LEN(home)) + ' ' + %CHAR(%ELEM(home.tags)));"nl||lr),"23 3"
call is "the places are the pattern's: the second subfield lies behind the first",run(t||ord||"ord.ship.city = 'ABCDEFGH'; ord.ship.zip = 12345;"nl"DSPLY %SUBST(ord.ship : 7 : 5);"nl||lr),"GH123"
call is "OVERLAY in the pattern holds in the copy",run("**FREE"nl"DCL-DS p QUALIFIED TEMPLATE;"nl"  txt CHAR(4);"nl"  num ZONED(4:0) OVERLAY(txt);"nl"END-DS;"nl"DCL-DS x LIKEDS(p);"nl"x.txt = '0042';"nl"DSPLY %CHAR(x.num + 1);"nl||lr),"43"
call is "LIKEDS of a structure that is no pattern",run("**FREE"nl"DCL-DS a QUALIFIED;"nl"  n ZONED(3:0);"nl"END-DS;"nl"DCL-DS b LIKEDS(a);"nl"a.n = 1; b.n = 2;"nl"DSPLY %CHAR(a.n + b.n);"nl||lr),"3"
call is "fixed form: TEMPLATE and LIKEDS on definition specifications",run("     D T               DS                  QUALIFIED TEMPLATE"nl"     D  ITEM                         10A"nl"     D  QTY                           5P 0"nl"     D ONE             DS                  LIKEDS(T)"nl"     C                   EVAL      ONE.ITEM = 'BOLT'"nl"     C                   EVAL      ONE.QTY = 12"nl"     C     ONE.QTY       DSPLY"nl"     C                   EVAL      *INLR = *ON"nl),"12"
call is "INZ(*LIKEDS) takes the first values of the pattern",run("**FREE"nl"DCL-DS p QUALIFIED TEMPLATE;"nl"  n ZONED(3:0) INZ(7);"nl"END-DS;"nl"DCL-DS x LIKEDS(p) INZ(*LIKEDS);"nl"DSPLY %CHAR(x.n);"nl||lr),"7"
call is "refused: an array of data structures",refusal(t||"DCL-DS many LIKEDS(addr_t) DIM(2);"nl||lr)~subword(1,12),"NOT_MODELLED an array of data structures with the array MANY.TAGS in it"
call is "refused: an array of subfields that are structures",refusal(t||"DCL-DS o QUALIFIED;"nl"  lines LIKEDS(addr_t) DIM(3);"nl"END-DS;"nl||lr)~subword(1,7),"NOT_MODELLED LIKEDS for the subfield O.LINES together"
call is "refused: LIKEDS of something that is not there",refusal("**FREE"nl"DCL-DS x LIKEDS(nothing);"nl||lr)~word(1),"UNDEFINED_LABEL"
call is "refused: LIKEDS of a field",refusal("**FREE"nl"DCL-S f CHAR(3);"nl"DCL-DS x LIKEDS(f);"nl||lr)~word(1),"BAD_OPERAND"
call is "refused: a subfield like a pattern in a structure that is not qualified",refusal(t||"DCL-DS o;"nl"  s LIKEDS(addr_t);"nl"END-DS;"nl||lr)~word(1),"BAD_OPERAND"
call is "refused: a field of a pattern is not a field of the program",refusal(t||"city = 'X';"nl||lr)~word(1),"UNDEFINED_LABEL"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
run: procedure; use arg text; signal on syntax name refused; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); m~run(90000); if m~fault\==.nil then return m~fault~code m~fault~message
  t=""; do l over m~environment~output~makearray; t=t l~subword(2); end; return t~strip
refused: f=faultFrom(condition("O")); return "refused" f~code f~message
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); m~run(90000); if m~fault\==.nil then return "ran:" m~fault~code; return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
/* the sources of these tests were written with several statements on a line; ILE RPG takes one, so each gets a line of its own here */
oneEach: procedure
  use arg text
  nl="0A"x; out=""; data=.false
  do l over text~makearray(nl)
    if l~left(2)=="**" & l~strip~upper\=="**FREE" then data=.true
    if data then do; out=out||l||nl; iterate; end
    if l~left(5)="" & pos(l~substr(6,1)~upper,"HFDICOPA")>0 & l~substr(7,1)\==" " | l~pos(";")=0 then do; out=out||l||nl; iterate; end
    quote=.false; t=""
    do i=1 to l~length
      c=l~subchar(i); if c=="'" then quote=\quote
      if \quote & c=="/" & l~substr(i+1,1)=="/" then do; t=t||l~substr(i); leave; end
      t=t||c
      if \quote & c==";" then do; r=l~substr(i+1)~strip; if r\=="" & r~left(2)\=="//" then do; out=out||t||nl; t=copies(" ",7); end; end
    end
    out=out||t||nl
  end
  return out
::requires "AsmMachines.cls"
::options digits 45

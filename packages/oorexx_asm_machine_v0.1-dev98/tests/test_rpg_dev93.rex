/* Since dev93: numbers of up to 63 digits and IBM's precision of intermediate results, pointers to procedures, CALLB, INFSR, and what an error of a file does. */
nl="0A"x; passed=0; failed=0; h="**FREE"nl; on="*inlr=*on;"nl"return;"nl
/* ---- precision: the four results are IBM's own, from "Divide by 2 or multiply by 0.5?" (IBM Support, RPG Cafe, node 1118553) ---- */
v=h"dcl-s x packed(25:5);"nl"dcl-s y packed(7:0) inz(500);"nl"dcl-s z packed(5:0) inz(3);"nl
call is "IBM: y / (z / 100)",run(v"x = y / (z / 100);"nl"dsply %char(x);"nl||on),"16666.00000"
call is "IBM: y / (z * .01)",run(v"x = y / (z * .01);"nl"dsply %char(x);"nl||on),"16666.66666"
call is "IBM: EVAL(R)",run(v"eval(r) x = y / (z / 100);"nl"dsply %char(x);"nl||on),"16666.66666"
call is "IBM: EVAL(H)",run(v"eval(h) x = y / (z * .01);"nl"dsply %char(x);"nl||on),"16666.66667"
call is "EXPROPTS(*RESDECPOS) does it everywhere",run("**FREE"nl"ctl-opt expropts(*resdecpos);"nl||v~substr(8)"x = y / (z / 100);"nl"dsply %char(x);"nl||on),"16666.66666"
w=h"dcl-s b packed(63:0) inz(123456789012345678901234567890123456789012345678901234567890123);"nl"dcl-s q zoned(63:60);"nl"dcl-s t varchar(70);"nl
call is "63 digits: add and show",run(w"b += 1;"nl"t = %char(b);"nl"dsply %subst(t:1:40);"nl"dsply %subst(t:41);"nl||on),"1234567890123456789012345678901234567890/12345678901234567890124"
call is "63 digits: zoned with 60 decimal positions",run(w"q = 2 / 3;"nl"t = %char(q);"nl"dsply %subst(t:1:30);"nl"dsply %char(%len(t));"nl||on),".66666666666666666666666666666/61"
call is "63 digits: too large",run(w"monitor;"nl"b = b * 10;"nl"on-error 103;"nl"dsply 'large';"nl"endmon;"nl||on),"large"
call is "63 digits: compared and sorted",run(h"dcl-s a packed(63:0) dim(3);"nl"a(1)=3000000000000000000000000000000000000000000;"nl"a(2)=1;"nl"a(3)=2;"nl"sorta a;"nl"if a(3) > a(2) and a(1) = 1;"nl"dsply %char(a(3));"nl"endif;"nl||on),"3000000000000000000000000000000000000000000"
call is "64 digits are refused",run(h"dcl-s b packed(64:0);"nl||on),"BAD_OPERAND"
/* ---- what an expression shows: DECPREC ---- */
call is "%CHAR of a division: 30 digits, as without DECPREC",run(v"dsply %char(y / 3);"nl"dsply %char(%decpos(y / 3));"nl||on),"166.66666666666666666666666/23"
call is "DECPREC(31)",run("**FREE"nl"ctl-opt decprec(31);"nl||v~substr(8)"dsply %char(%decpos(y / 3));"nl||on),"24"
call is "DECPREC(63)",run("**FREE"nl"ctl-opt decprec(63);"nl||v~substr(8)"dsply %char(%decpos(y / 3));"nl||on),"56"
call is "a field of 31 digits: 31",run(h"dcl-s l packed(31:0) inz(7);"nl"dsply %char(%decpos(l / 3.0));"nl||on),"0"
call is "a field of 40 digits without DECPREC(63) is refused",run(h"dcl-s l packed(40:0) inz(7);"nl"dsply %char(l / 3);"nl||on),"NOT_MODELLED"
call is "a field of 40 digits alone shows itself",run(h"dcl-s l packed(40:2) inz(7);"nl"dsply %char(l);"nl||on),"7.00"
/* ---- pointers to procedures ---- */
add="dcl-proc add;"nl" dcl-pi *n int(10);"nl"  a int(10) value;"nl"  b int(10) value;"nl" end-pi;"nl" return a+b;"nl"end-proc;"nl; mul=add~changestr("add","mul")~changestr("a+b","a*b")
up="dcl-proc up;"nl" dcl-pi *n varchar(10);"nl"  t char(5) const;"nl" end-pi;"nl" return %upper(%trim(t));"nl"end-proc;"nl
pr=h"dcl-s pp pointer(*proc) inz(%paddr('ADD'));"nl"dcl-pr op int(10) extproc(pp);"nl" x int(10) value;"nl" y int(10) value;"nl"end-pr;"nl
call is "a call by a pointer",run(pr"dsply %char(op(3:4));"nl"pp=%paddr(mul);"nl"dsply %char(op(3:4)*2);"nl||on||add||mul||up),"7/24"
call is "a call by a pointer: characters",run(h"dcl-s pp pointer(*proc);"nl"dcl-pr f varchar(10) extproc(pp);"nl" t char(5) const;"nl"end-pr;"nl"pp=%paddr(up);"nl"dsply ('<'+f('ab')+'>');"nl||on||add||up),"<AB>"
call is "a pointer to nothing is status 222",run(pr"pp=*null;"nl"monitor;"nl"dsply %char(op(1:1));"nl"on-error;"nl"dsply %char(%status());"nl"endmon;"nl||on||add),"222"
call is "a pointer to a procedure with other parameters is status 222",run(pr"pp=%paddr(up);"nl"monitor;"nl"dsply %char(op(1:1));"nl"on-error;"nl"dsply %char(%status());"nl"endmon;"nl||on||add||up),"222"
call is "pointers are compared",run(pr"if pp=%paddr(add) and pp<>%paddr(mul);"nl"dsply 'same';"nl"endif;"nl||on||add||mul),"same"
call is "%PADDR of something outside is refused",run(h"dcl-s pp pointer(*proc);"nl"pp=%paddr('QtmhWrStout');"nl||on),"NOT_MODELLED"
fx=.array~of("     D X               S             10I 0 INZ(3)","     D P               S               *   PROCPTR INZ(%PADDR('TWICE'))","     C                   CALLB     'TWICE'","     C                   PARM                    X","     C                   CALLB     P","     C                   PARM                    X","     C     X             DSPLY","     C                   EVAL      *INLR = *ON","     P TWICE           B","     D TWICE           PI","     D  N                            10I 0","     C                   EVAL      N = N * 2","     P                 E")
call is "CALLB with a name and with a pointer",run(fx~makestring("L",nl)||nl)~strip,"12"
/* ---- structures ---- */
call is "ALIGN(*FULL)",run(h"dcl-ds a qualified align(*full);"nl" i int(10);"nl" c char(1);"nl"end-ds;"nl"dcl-ds b qualified align;"nl" i int(10);"nl" c char(1);"nl"end-ds;"nl"dsply %char(%size(a)*10+%size(b));"nl||on),"85"
cl="PGM"nl"DCL &S *CHAR 26"nl"CHGVAR &S ('BOLT      ' *CAT X'00041F' *CAT 'NUT       ' *CAT X'00007F')"nl"CALL PROG (&S)"nl"CALL PROG (&S)"nl"ENDPGM"nl"/* CRTBNDRPG: PROG */"nl
ds=h"dcl-ds line_t qualified template;"nl" item char(10);"nl" qty packed(5:0);"nl"end-ds;"nl
call is "an array of structures as the parameter of a program",cl(cl||ds"dcl-pi *n;"nl" c likeds(line_t) dim(2);"nl"end-pi;"nl"dsply (%trim(c(2).item)+%char(c(2).qty));"nl"c(2).qty+=1;"nl||on),"NUT7/NUT8"
call is "a structure as the parameter of a program",cl(cl||ds"dcl-pi *n;"nl" c likeds(line_t);"nl"end-pi;"nl"dsply (%trim(c.item)+%char(c.qty));"nl"c.qty+=1;"nl||on),"BOLT41/BOLT42"
dta="     C     *DTAARA       DEFINE    CTR           N                 5"nl"     C     *LOCK         IN        N"nl"     C     N             DSPLY"nl"     C                   MOVEL     'XY'          N"nl"     C                   OUT       N"nl"     C                   EVAL      *INLR = *ON"nl
call is "DEFINE *DTAARA (an internal error in dev92)",cl("PGM"nl"CRTDTAARA DTAARA(CTR) TYPE(*CHAR) LEN(5) VALUE('abcde')"nl"CALL PROG"nl"CALL PROG"nl"ENDPGM"nl"/* CRTBNDRPG: PROG */"nl||dta),"abcde/XYcde"
/* ---- errors of files.  IBM: *PSSR takes the errors of the program; an error of a file goes there with INFSR(*PSSR) only ---- */
pf="/* CRTPF: CUST */"nl"     A                                      UNIQUE"nl"     A          R CUSTR"nl"     A            CNO            5S 0"nl"     A          K CNO"nl
t="cno=1;"nl"write custr;"nl"write custr;"nl"dsply 'after';"nl||on"begsr sub;"nl"dsply ('sub'+%char(%status()));"nl"endsr;"nl"begsr *pssr;"nl"dsply ('pssr'+%char(%status()));"nl"endsr;"nl
call is "*PSSR, and no INFSR: RPG's own handler",file("",t),"MESSAGE"
call is "INFSR(*PSSR)",file("infsr(*pssr)",t),"pssr1021/MESSAGE"
call is "INFSR with a subroutine, and then RPG's own handler",file("infsr(sub)",t),"sub1021/MESSAGE"
call is "a monitor takes the error before INFSR",file("infsr(sub)",t~changestr("write custr;"nl"write custr;","monitor;"nl"write custr;"nl"write custr;"nl"on-error 1021;"nl"dsply 'mon';"nl"endmon;")),"mon/after"
call is "behind an error of a file that a monitor took, *PSSR still has the errors of the program",file("",t~changestr("write custr;"nl"write custr;","monitor;"nl"exsr w;"nl"on-error;"nl"endmon;"nl"cno=0;"nl"cno=1/cno;")"begsr w;"nl"write custr;"nl"write custr;"nl"endsr;"nl),"pssr102/MESSAGE"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
file: return cl("PGM"nl"CALL PROG"nl"ENDPGM"nl||pf"/* CRTBNDRPG: PROG */"nl||h"dcl-f cust usage(*output)" arg(1)";"nl||arg(2))
cl: return run(arg(1),"ibm-cl")
run: procedure
  parse arg source,chip
  nl="0A"x; signal on syntax name off; if chip=="" then chip="ibm-rpgle"
  m=.AsmMachines~build(chip,source); m~run(400000); o=""
  do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o"/"l~substr(8)~strip("T"); end
  if m~fault\==.nil then o=o"/"m~fault~code; return o~substr(2)
off: f=faultFrom(condition("O")); return f~code
::requires "AsmMachines.cls"

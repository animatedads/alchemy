/* Since dev92: the rest of the built-in functions, operations and definitions of ILE RPG.  The cases stand in tests/rpg_dev92.txt; what they show was worked
 * out from IBM's ILE RPG Reference, and the OpenRPG corpus (tests/witness/openrpg.rex) has output of IBM i for most of these features. */
nl="0A"x; passed=0; failed=0
d="**FREE"nl
do l over .array~of("dcl-s n int(10) inz(3);","dcl-s m packed(7:2) inz(2.5);","dcl-s p packed(7:2) inz(1234.5);","dcl-s c char(10) inz('abc');","dcl-s v varchar(20) inz('hello');","dcl-s a int(10) dim(4);","dcl-s b int(10) dim(4);","dcl-s sm int(10) dim(2);","dcl-s x int(10);","dcl-s k5 packed(5:0) inz(12345);",,
  "dcl-s ca char(6) dim(3);","dcl-s d date inz(D'2024-03-15');","dcl-s t time inz(T'10.20.30');","dcl-s z timestamp inz(Z'2024-03-15-10.20.30.000000');","dcl-s q pointer;","dcl-s bs char(8) based(q);","dcl-s zs char(3) inz(x'818200');","dcl-s i8 int(20);","dcl-s u2 uns(5);","dcl-s f8 float(8);",,
  "dcl-ds ds qualified;"," x int(10) inz(1);"," y char(5) inz('q');","end-ds;","dcl-ds e2 qualified;"," y char(5);"," x int(10);","end-ds;","dcl-ds s qualified dim(3);"," k char(1);"," q int(5);","end-ds;","dcl-ds mo occurs(3);"," mk char(1);","end-ds;",,
  "dcl-enum col qualified;"," grey 5;"," pink 7;","end-enum;","dcl-enum other;"," red 3;"," blue 7;","end-enum;","dcl-ds q2 qualified;"," x char(10);"," dcl-ds w dim(2);","  e char(2);"," end-ds;","end-ds;","dcl-ds pos qualified;"," num char(4);"," a2 char(4) samepos(num);","end-ds;",,
  "dcl-ds al qualified align;"," c char(1);"," i int(10);","end-ds;","dcl-ds ov qualified;"," whole char(6);"," a1 char(2) overlay(whole);"," b2 char(4) overlay(whole:*next);","end-ds;"); d=d||l||nl; end
do l over .stream~new("tests/rpg_dev92.txt")~makearray
  if l~strip=="" | l~left(1)=="#" then iterate; parse var l what "|" body "|" want; tail="*inlr=*on;"nl; if body~pos("begsr")>0 then tail=""
  call is what,run(d||body~changestr("~",nl)||nl||tail),want
end
/* ---- whole programs ---- */
h="**FREE"nl; on="*inlr=*on;"nl"return;"nl
call is "procedure: recursion",run(h"dsply %char(f(5));"nl||on"dcl-proc f;"nl" dcl-pi *n int(10);"nl"  q int(10) value;"nl" end-pi;"nl" if q<=1;"nl"  return 1;"nl" endif;"nl" return q*f(q-1);"nl"end-proc;"nl),"120"
call is "procedure: ON-EXIT runs when it ends",run(h"f();"nl||on"dcl-proc f;"nl" dsply 'in';"nl" return;"nl"on-exit;"nl" dsply 'exit';"nl"end-proc;"nl),"in/exit"
call is "procedure: a static field stays",run(h"f();"nl"f();"nl||on"dcl-proc f;"nl" dcl-s k int(10) static;"nl" k+=1;"nl" dsply %char(k);"nl"end-proc;"nl),"1/2"
call is "procedure: *OMIT and %PASSED",run(h"f(*omit);"nl"f(1);"nl||on"dcl-proc f;"nl" dcl-pi *n;"nl"  q int(10) const options(*omit);"nl" end-pi;"nl" if %passed(q);"nl"  dsply 'passed';"nl" else;"nl"  dsply 'omitted';"nl" endif;"nl"end-proc;"nl),"omitted/passed"
call is "procedure: an error of it is status 202 for its caller",run(h"monitor;"nl"f();"nl"on-error 202;"nl"dsply %char(%status());"nl"endmon;"nl||on"dcl-proc f;"nl" dcl-s z int(10);"nl" z=1/z;"nl"end-proc;"nl),"202"
call is "procedure: OPTIONS(*TRIM)",run(h"f('  ab  ');"nl||on"dcl-proc f;"nl" dcl-pi *n;"nl"  q varchar(10) const options(*trim);"nl" end-pi;"nl" dsply ('<'+q+'>');"nl"end-proc;"nl),"<ab>"
call is "procedure: OPTIONS(*STRING) gives a pointer to the text",run(h"f('abc');"nl||on"dcl-proc f;"nl" dcl-pi *n;"nl"  q pointer value options(*string);"nl" end-pi;"nl" dsply %str(q);"nl"end-proc;"nl),"abc"
fx=.array~of("     D add             PR            10I 0","     D  a                            10I 0 VALUE","     D  b                            10I 0 VALUE","     D r               S             10I 0","     C                   EVAL      r=add(2:3)","     C     r             DSPLY","     C                   EVAL      *INLR=*ON","     P add             B","     D add             PI            10I 0","     D  a                            10I 0 VALUE","     D  b                            10I 0 VALUE","     C                   RETURN    a+b","     P add             E")
call is "fixed form: a procedure with P, PR and PI",run(fx~makestring("L",nl)||nl)~strip,"5"
fx=.array~of("     D aVeryLongName...","     D                 S             10A   INZ('long')","     D text            C                   CONST('first +","     D                                     second')","     C                   EVAL      aVeryLongName='x'+%TRIM(aVeryLongName)","     C     aVeryLongNameDSPLY","     C                   EVAL      *INLR=*ON")
fx[6]="     C                   DSPLY                   aVery"; fx[6]="      /free"; fx~insert("       dsply aVeryLongName;",6); fx~insert("       dsply text;",7); fx~insert("      /end-free",8)
call is "fixed form: a long name and a literal that goes on",run(fx~makestring("L",nl)||nl),"xlong/first second"
pf="/* CRTPF: CUST */"nl"     A                                      UNIQUE"nl"     A          R CUSTR"nl"     A            CNO            5S 0"nl"     A            NAME          10A"nl"     A          K CNO"nl
call is "EXTNAME: the fields of a file",run(h"dcl-ds r extname('CUST') qualified;"nl"end-ds;"nl"r.name='x';"nl"dsply %char(%size(r));"nl||on||pf),"15"
call is "EXTNAME with PREFIX and one field renamed",run(h"dcl-ds r extname('CUST') prefix(a_);"nl"end-ds;"nl"a_name='joe';"nl"dsply %trim(a_name);"nl||on||pf),"joe"
call is "LIKEREC: the fields of a record",run(h"dcl-f cust;"nl"dcl-ds r likerec(custr);"nl"r.cno=12;"nl"dsply %char(r.cno);"nl||on||pf,"CUST"),"12"
w=h"dcl-f cust usage(*update:*output) keyed infds(fb);"nl"dcl-ds fb;"nl" fname *file;"nl" opn char(1) pos(9);"nl" stat *status;"nl" op *opcode;"nl" rrn int(10) pos(397);"nl"end-ds;"nl
call is "INFDS: name, status, operation, record number",run(w"dsply (%trim(fname)+opn);"nl"cno=7;"nl"name='a';"nl"write custr;"nl"cno=9;"nl"write custr;"nl"chain 9 custr;"nl"dsply (%char(stat)+'.'+%trim(op)+'.'+%char(rrn));"nl"chain 8 custr;"nl"dsply %char(stat);"nl"setll *loval cust;"nl"dou %eof();"nl"read cust;"nl"enddo;"nl"dsply %char(stat);"nl"cno=9;"nl"write(e) custr;"nl"dsply %char(stat);"nl||on||pf,"CUST"),"CUST1/0.CHAIN.2/12/11/1021"
call is "INFDS: a place without a meaning here is refused",run(h"dcl-f cust infds(fb);"nl"dcl-ds fb;"nl" x int(10) pos(243);"nl"end-ds;"nl"read cust;"nl||on||pf,"CUST"),"NOT_MODELLED"
call is "EXTFILE and EXTDESC",run(h"dcl-f any extdesc('CUST') extfile(*extdesc) usage(*output);"nl"cno=1;"nl"write custr;"nl"dsply 'done';"nl||on||pf,"CUST"),"done"
call is "EXTFILE with a field",run(h"dcl-f any extdesc('CUST') extfile(where) usropn;"nl"dcl-s where char(21);"nl"where='QGPL/CUST';"nl"open any;"nl"if %open(any);"nl"dsply 'open';"nl"endif;"nl"read any;"nl"if %eof(any);"nl"dsply 'empty';"nl"endif;"nl"close any;"nl"if not %open(any);"nl"dsply 'closed';"nl"endif;"nl||on||pf,"CUST"),"open/empty/closed"
b="       "; call is "FORMLEN and FORMOFL: the overflow indicator comes on at the overflow line",run(b"dcl-f qsysprt printer(80) oflind(*inof) formlen(10) formofl(4);"nl||b"dcl-s k int(10);"nl||b"for k=1 to 9;"nl||b" except;"nl||b" if *inof;"nl||b"  leave;"nl||b" endif;"nl||b"endfor;"nl||b"dsply %char(k);"nl||b"*inlr=*on;"nl||b"return;"nl"     OQSYSPRT   E                      1"nl"     O                                           10 'line'"nl),"3"
scr="/* CRTDSPF: SCR */"nl"     A                                      CA03(03)"nl"     A                                      CF06(06)"nl"     A          R ASK"nl"     A            NAME          10A  B  3 12"nl
w=h"dcl-f scr workstn indds(ind) infds(fb);"nl"dcl-ds ind;"nl" exit ind pos(3);"nl" add ind pos(6);"nl"end-ds;"nl"dcl-ds fb;"nl" key char(1) pos(369);"nl"end-ds;"nl
call is "INDDS and the key in INFDS",run(w"exfmt ask;"nl"if add and key=x'36';"nl"dsply 'F6';"nl"endif;"nl"exfmt ask;"nl"if not exit and not add and key=x'F1';"nl"dsply 'enter';"nl"endif;"nl||on||scr,"","F6; NAME=x"nl"ENTER"nl),"F6/enter"
call is "data structure XML-INTO",run(h"dcl-ds o qualified;"nl" id int(10);"nl" who char(10);"nl"end-ds;"nl"xml-into o %xml('<o><id>5</id><who>Ann</who></o>':'case=any');"nl"dsply (%char(o.id)+%trim(o.who));"nl||on),"5Ann"
do l over .array~of("dcl-s q ucs2(5);","dcl-s q graph(5);","dcl-s q object;","dcl-s q packed(63:0);","data-into q %data('x') %parser('p');","xml-sax %handler(h : c) %xml('x');","dcl-s q char(5) ccsid(*utf8);","dcl-s q char(5) import;","acq 'X' f;","post f;","force f;")
  call is "refused by name:" l,run(h||l||nl||on),"NOT_MODELLED"
end
do l over .array~of("bnddir('QC2LE')","optimize(*full)","stgmdl(*inherit)","text('x')","srtseq(*hex)","truncnbr(*yes)","expropts(*maxdigits)","ccsid(*char:*jobrun)"); call is "control keyword taken:" l,run(h"ctl-opt" l";"nl"dsply 'x';"nl||on),"x"; end
do l over .array~of("altseq(*src)","truncnbr(*no)","extbinint(*yes)","alwnull(*usrctl)","charcount(*natural)","decedit('0,')"); call is "control keyword refused:" l,run(h"ctl-opt" l";"nl"dsply 'x';"nl||on),"NOT_MODELLED"; end
call is "DATEDIT gives the order of *DATE",run(h"ctl-opt datedit(*ymd);"nl"dsply %char(*date);"nl||on),"19880621"
call is "EXPROPTS(*RESDECPOS) is for every expression",run(h"ctl-opt expropts(*resdecpos);"nl"dcl-s r packed(9:4);"nl"dcl-s a packed(5:2) inz(1);"nl"r=a/3;"nl"dsply %char(r);"nl||on),".3333"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
run: procedure
  parse arg source,file,keys
  nl="0A"x; signal on syntax name off; if keys=="" then keys="Tom"nl
  if file\=="" then do; dds=source~substr(source~pos("/* CRTPF:")); source="PGM"nl"CALL PROG"nl"ENDPGM"nl||dds||"/* CRTBNDRPG: PROG */"nl||source~left(source~pos("/* CRTPF:")-1); end
  m=.AsmMachines~build(word("ibm-rpgle ibm-cl",1+(file\=="")),source,keys); m~environment~clock=.Clock92~new
  m~run(200000); if m~fault\==.nil then return word(m~fault~code "-",1)
  o=""; do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o"/"l~substr(8)~strip("T"); end; return o~substr(2)
off: f=faultFrom(condition("O")); return f~code
::class Clock92
::method now; return "20270102090507"
::requires "AsmMachines.cls"

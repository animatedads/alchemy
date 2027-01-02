/* Since dev94: records through data structures, qualified and local files, integers in expressions, DECEDIT, a currency sign that floats, decimal data areas. */
nl="0A"x; passed=0; failed=0; h="**FREE"nl; on="*inlr=*on;"nl"return;"nl
/* ---- records of a database file through a data structure ---- */
up="dcl-f cust usage(*update:*output) keyed;"nl
one="r.cno=1;"nl"r.name='Ann';"nl"r.bal=12.5;"nl"write custr r;"nl
call is "WRITE and CHAIN with a structure; the program's fields stay",file(up"dcl-ds r likerec(custr);"nl"dcl-ds e extname('CUST') qualified;"nl"end-ds;"nl||one"chain 1 cust e;"nl"dsply (%trim(e.name)+%char(e.bal)+'<'+%trim(name)+'>');"nl||on),"Ann12.50<>"
call is "UPDATE with a structure",file(up"dcl-ds r likerec(custr);"nl||one"chain 1 cust r;"nl"r.bal=99;"nl"update custr r;"nl"chain 1 custr;"nl"dsply %char(bal);"nl||on),"99.00"
call is "UPDATE with %FIELDS changes those alone",file(up"dcl-ds r likerec(custr);"nl||one"chain 1 custr;"nl"name='Zed';"nl"bal=5;"nl"update custr %fields(bal);"nl"chain 1 custr;"nl"dsply (%trim(name)+%char(bal));"nl||on),"Ann5.00"
call is "READ and READP with a structure",file(up"dcl-ds r likerec(custr);"nl||one"r.cno=2;"nl"r.name='Bob';"nl"write custr r;"nl"setll *loval cust;"nl"read cust r;"nl"read cust r;"nl"dsply %trim(r.name);"nl"readp cust r;"nl"dsply %trim(r.name);"nl"readp cust r;"nl"dsply %char(%eof(cust));"nl||on),"Bob/Ann/1"
call is "a structure that is not of the file",file(up"dcl-ds r qualified;"nl" a char(19);"nl"end-ds;"nl"chain 1 cust r;"nl||on),"BAD_OPERAND"
/* ---- files: QUALIFIED, TEMPLATE, LIKEFILE, and files of a procedure ---- */
call is "LIKEFILE of a template, and a qualified file that EXTFILE names",file("dcl-f base extdesc('CUST') usage(*update:*output) keyed template;"nl"dcl-f cust likefile(base);"nl"dcl-f again extdesc('CUST') extfile('QGPL/CUST') keyed qualified usropn;"nl"dcl-ds r likerec(base.custr);"nl||one~changestr("write custr","write cust.custr")"open again;"nl"chain 1 again r;"nl"if %found(again);"nl"dsply %trim(r.name);"nl"endif;"nl"close again;"nl||on),"Ann"
call is "EXTFILE with a literal (ignored in dev92 and dev93)",file("dcl-f any extdesc('CUST') extfile('CUST') usage(*output);"nl"cno=1;"nl"write custr;"nl"dsply 'ok';"nl||on),"ok"
pr="dcl-proc go;"nl"fill();"nl"list();"nl"list();"nl"end-proc;"nl"dcl-proc fill;"nl"dcl-f cust usage(*output);"nl"dcl-ds r likerec(custr);"nl"dcl-s i int(10);"nl"for i=1 to 2;"nl"r.cno=i;"nl"r.name='N'+%char(i);"nl"r.bal=i;"nl"write custr r;"nl"endfor;"nl"end-proc;"nl"dcl-proc list;"nl"dcl-f cust keyed STATIC;"nl"dcl-ds r likerec(custr);"nl"read cust r;"nl"dow not %eof(cust);"nl"dsply %trim(r.name);"nl"read cust r;"nl"enddo;"nl"end-proc;"nl
call is "a file of a procedure opens with each call",file("ctl-opt main(go);"nl||pr~changestr(" STATIC","")),"N1/N2/N1/N2"
call is "a STATIC file of a procedure stays open",file("ctl-opt main(go);"nl||pr~changestr(" STATIC"," static")),"N1/N2"
/* ---- a display file ---- */
scr="/* CRTDSPF: SCR */"nl"     A          R ASK"nl"     A            NAME          10A  B  3 12"nl"     A            QTY            5S 0B  4 12"nl"     A            MSG           10A  O  5 12"nl
w=h"dcl-f scr workstn;"nl"dcl-ds a likerec(ask:*all);"nl"dcl-ds i likerec(ask);"nl"dcl-ds o likerec(ask:*output);"nl
call is "EXFMT with a structure",screen(w"a.name='x';"nl"a.qty=5;"nl"a.msg='hi';"nl"exfmt ask a;"nl"dsply (%trim(a.name)+%char(a.qty)+%trim(a.msg)+'<'+%trim(name)+'>');"nl||on),"Bo7hi<>"
call is "WRITE with *OUTPUT and READ with *INPUT",screen(w"o.name='y';"nl"o.qty=1;"nl"o.msg='m';"nl"write ask o;"nl"read ask i;"nl"dsply (%trim(i.name)+%char(i.qty));"nl||on),"Bo7"
call is "the fields of each kind",screen(w"dsply (%char(%size(i))+' '+%char(%size(o))+' '+%char(%size(a)));"nl||on),"15 25 25"
call is "EXFMT needs *ALL",screen(w"exfmt ask i;"nl||on),"BAD_OPERAND"
/* ---- integers in expressions.  IBM: +, - and * of whole numbers give an integer when one side is an integer, otherwise an unsigned one; whole literals are
 *      unsigned; such a value is kept in 8 bytes; INTPREC says with how many digits it is used; an overflow in an expression is always an error ---- */
d="dcl-s a int(10) inz(2000000000);"nl"dcl-s u uns(10) inz(3);"nl"dcl-s s5 uns(5) inz(7);"nl"dcl-s b uns(3) inz(1);"nl"dcl-s i int(5) inz(3);"nl"dcl-s l int(20) inz(9000000000000000000);"nl"dcl-s x uns(10) dim(3) inz(1);"nl"dcl-s p packed(25:0);"nl"dcl-ds d qualified dim(2);"nl" u uns(5) inz(2);"nl"end-ds;"nl
do t over .array~of("a+a|4000000000","a*a|4000000000000000000","u-10|103","u-s5|103","b-3|103","x(i)-4|103","x(2)-4|103","d(2).u-4|103","i-10|-7","i-s5|-4","i-u-5|-5","10-%abs(-13*i)|103","u-10.0+15|8","l+l|103","-l-l|103","l-1|8999999999999999999","(u+1)-5|103","3-5|-2","%uns(2.5)-5|103","%int(2.5)-5|-3")
  parse var t e "|" v; call is "p =" e,run(h||d"monitor;"nl"p="e";"nl"dsply %char(p);"nl"on-error 103;"nl"dsply '103';"nl"endmon;"nl||on),v
end
call is "10 digits are used of it",run(h||d"monitor;"nl"dsply %char(a*a);"nl"on-error 103;"nl"dsply '103';"nl"endmon;"nl"dsply %editc(i+i:'X');"nl||on),"103/0000000006"
call is "INTPREC(20)",run(h"ctl-opt intprec(20);"nl||d"dsply %char(a*a);"nl"dsply %char((a+a)/3);"nl||on),"4000000000000000000/1333333333.3333333333"
/* ---- DECEDIT ---- */
dd="dcl-s p packed(7:2) inz(-1234.5);"nl"dcl-s q packed(5:2) inz(.05);"nl"dsply ('<'+%editc(p:'J')+'>');"nl"dsply ('<'+%editc(q:'1')+'>');"nl"q=123.45;"nl"dsply ('<'+%editc(q:'1')+'>');"nl||on
call is "DECEDIT('.')",run(h"ctl-opt decedit('.');"nl||dd),"< 1,234.50->/<   .05>/<123.45>"
call is "DECEDIT(',')",run(h"ctl-opt decedit(',');"nl||dd),"< 1.234,50->/<   ,05>/<123,45>"
call is "DECEDIT('0.')",run(h"ctl-opt decedit('0.');"nl||dd),"< 1,234.50->/<  0.05>/<123.45>"
call is "DECEDIT('0,')",run(h"ctl-opt decedit('0,');"nl||dd),"< 1.234,50->/<  0,05>/<123,45>"
call is "DECEDIT and %CHAR is refused",run(h"ctl-opt decedit(',');"nl"dcl-s q packed(5:2);"nl"dsply %char(q);"nl||on),"NOT_MODELLED"
/* ---- a currency sign that floats: both results are in IBM's table of edit words ---- */
do t over .array~of(".12|         $.12","1234.56|    $1,234.56"); parse var t n "|" v
  call is "IBM: %EDITW of" n,run(h"dcl-s n packed(9:2) inz("n");"nl"dsply ('<'+%editw(n:'  ,   , $0.  ')+'>');"nl||on),"<"v">"
end
/* ---- data areas of numbers ---- */
n=h"dcl-s n packed(5:2) dtaara('CTR');"nl"monitor;"nl"in *lock n;"nl"n+=1.5;"nl"out n;"nl"dsply %char(n);"nl"on-error;"nl"dsply %char(%status());"nl"endmon;"nl||on
call is "a decimal data area",area("TYPE(*DEC) LEN(5 2) VALUE(10.25)",n),"11.75/13.25"
call is "a negative one, and a zoned field",area("TYPE(*DEC) LEN(5 2) VALUE(-2)",n~changestr("packed","zoned")),"-.50/1.00"
call is "other digits: status 411",area("TYPE(*DEC) LEN(7 2) VALUE(1)",n),"411/411"
call is "characters: status 411",area("TYPE(*CHAR) LEN(3) VALUE('a')",n),"411/411"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
file: return run("PGM"nl"CALL PROG"nl"ENDPGM"nl"/* CRTPF: CUST */"nl"     A                                      UNIQUE"nl"     A          R CUSTR"nl"     A            CNO            5S 0"nl"     A            NAME          10A"nl"     A            BAL            7P 2"nl"     A          K CNO"nl"/* CRTBNDRPG: PROG */"nl||h||arg(1),"ibm-cl")
area: return run("PGM"nl"CRTDTAARA DTAARA(CTR)" arg(1)nl"CALL PROG"nl"CALL PROG"nl"ENDPGM"nl"/* CRTBNDRPG: PROG */"nl||arg(2),"ibm-cl")
screen: return run("PGM"nl"CALL PROG"nl"ENDPGM"nl||scr"/* CRTBNDRPG: PROG */"nl||arg(1),"ibm-cl","ENTER; NAME=Bo; QTY=7"nl)
run: procedure
  parse arg source,chip,input
  nl="0A"x; signal on syntax name off; if chip=="" then chip="ibm-rpgle"
  m=.AsmMachines~build(chip,source,input); m~run(400000); o=""
  do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o"/"l~substr(8)~strip("T"); end
  if m~fault\==.nil then o=o"/"m~fault~code; return o~substr(2)
off: f=faultFrom(condition("O")); if f==.nil then return "INTERNAL" condition("O")~message; return f~code
::requires "AsmMachines.cls"

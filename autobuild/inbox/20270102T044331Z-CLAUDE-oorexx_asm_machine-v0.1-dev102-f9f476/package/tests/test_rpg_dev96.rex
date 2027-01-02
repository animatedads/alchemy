/* Since dev96: XML-INTO with a handler, and UCS-2. */
nl="0A"x; passed=0; failed=0; h="**FREE"nl; on="*inlr=*on;"nl"return;"nl
/* ---- XML-INTO %HANDLER.  IBM: the procedure is called for as many elements as its array has; the last call may have fewer; without elements there is no call; not zero ends it ---- */
doc="'<r>"; do q over "a 1,b 2,c 3,d 4,e 5"~makearray(","); doc=doc"<i><name>"q~word(1)"</name><qty>"q~word(2)"</qty></i>"; end; doc=doc"</r>'"
top="dcl-ds it_t qualified template;"nl" name varchar(10);"nl" qty int(10);"nl"end-ds;"nl"dcl-ds area;"nl" tot int(10) inz;"nl" stop int(10) inz;"nl"end-ds;"nl"dcl-ds ps psds;"nl" rc int(10) pos(368);"nl" fill char(50) pos(372);"nl"end-ds;"nl"dcl-s doc varchar(400);"nl"doc="doc";"nl
pr="dcl-proc hi;"nl"dcl-pi *n int(10);"nl" c likeds(area);"nl" a likeds(it_t) dim(2) const;"nl" n uns(10) value;"nl"end-pi;"nl"dcl-s i int(10);"nl"dcl-s t varchar(40);"nl"for i=1 to n;"nl"t+=a(i).name+%char(a(i).qty);"nl"c.tot+=a(i).qty;"nl"endfor;"nl"dsply t;"nl"return c.stop;"nl"end-proc;"nl
pc="dcl-proc hc;"nl"dcl-pi *n int(10);"nl" c likeds(area);"nl" a char(3) dim(3) const;"nl" n uns(10) value;"nl"end-pi;"nl"dsply (a(1)+a(2)+a(3)+'<'+%char(n));"nl"return 0;"nl"end-proc;"nl
call is "an array of structures",run(h||top"xml-into %handler(hi:area) %xml(doc:'path=r/i');"nl"dsply %char(tot);"nl||on||pr),"a1b2/c3d4/e5/15"
call is "the elements that are not filled have their default",run(h||top"xml-into %handler(hc:area) %xml(doc:'path=r/i/name');"nl||on||pc),"a  b  c  <3/d  e     <2"
call is "no elements, no call",run(h||top"xml-into %handler(hi:area) %xml(doc:'path=r/none');"nl"dsply 'none';"nl||on||pr),"none"
call is "a number of elements that is a multiple",run(h||top~changestr("<i><name>e</name><qty>5</qty></i>","")"xml-into %handler(hi:area) %xml(doc:'path=r/i');"nl||on||pr),"a1b2/c3d4"
call is "not zero ends it: status 351, code 301",run(h||top"stop=1;"nl"xml-into(e) %handler(hi:area) %xml(doc:'path=r/i');"nl"dsply (%char(%status())+' '+%char(rc));"nl||on||pr),"a1b2/351 301"
call is "without the option path",run(h||top"xml-into %handler(hi:area) %xml(doc);"nl||on||pr),"BAD_OPERAND"
call is "a handler with other parameters",run(h||top"xml-into %handler(hx:area) %xml(doc:'path=r/i');"nl||on"dcl-proc hx;"nl"dcl-pi *n int(10);"nl" c likeds(area);"nl"end-pi;"nl"return 0;"nl"end-proc;"nl),"BAD_OPERAND"
/* ---- UCS-2: the bytes are x'00..' pairs, big end first ---- */
call is "%UCS2, %CHAR, %LEN, %SIZE, INZ",run(h"dcl-s u ucs2(5) inz('abc');"nl"dcl-s v varucs2(10) inz(%ucs2('xy'));"nl"dsply ('<'+%char(u)+'>'+%char(v)+%char(%len(u))+%char(%len(v))+' '+%char(%size(u))+%char(%size(v)));"nl||on),"<abc  >xy52 1022"
call is "the bytes of an assignment",run(h"dcl-ds d qualified;"nl" a ucs2(3);"nl" raw char(6) pos(1);"nl"end-ds;"nl"d.a='AB';"nl"if d.raw=x'004100420020';"nl"dsply 'raw';"nl"endif;"nl"d.raw=x'004300E90045';"nl"if %char(d.a)='C'+x'51'+'E';"nl"dsply 'e acute is x51 in CCSID 37';"nl"endif;"nl||on),"raw/e acute is x51 in CCSID 37"
call is "both ways, cut and filled",run(h"dcl-s u ucs2(3);"nl"dcl-s v varucs2(4);"nl"dcl-s c char(5);"nl"u='abcdef';"nl"c=u;"nl"v=%trim(u)+'12';"nl"dsply (c+'<'+v+'>'+%char(%len(v)));"nl"v=u'00410042';"nl"v+='!';"nl"dsply v+'.';"nl"clear v;"nl"clear u;"nl"dsply ('<'+u+v+'>'+%char(%len(v)));"nl||on),"abc  <abc1>4/AB!./<   >0"
call is "= and <>",run(h"dcl-s u ucs2(5) inz('abc');"nl"if u='abc' and u<>'abd' and u=u'006100620063';"nl"dsply 'yes';"nl"endif;"nl||on),"yes"
call is "< is refused: the order is another one in Unicode",run(h"dcl-s u ucs2(5) inz('abc');"nl"if u<'abd';"nl"dsply 'yes';"nl"endif;"nl||on),"NOT_MODELLED"
call is "a character that CCSID 37 does not have",run(h"dcl-ds d qualified;"nl" a ucs2(1);"nl" raw char(2) pos(1);"nl"end-ds;"nl"dcl-ds e likeds(d);"nl"d.raw=x'20AC';"nl"e=d;"nl"if e.raw=x'20AC';"nl"dsply 'moved';"nl"endif;"nl"dsply (d.a+'x');"nl||on),"moved/NOT_MODELLED"
call is "parameters, LIKE and a field of a procedure",run(h"dcl-s u ucs2(5) inz('u');"nl"dcl-s v like(u) inz('v');"nl"p(u:v:'w');"nl"dsply %char(u);"nl||on"dcl-proc p;"nl"dcl-pi *n;"nl" a ucs2(5);"nl" b ucs2(5) const;"nl" c varucs2(4) value;"nl"end-pi;"nl"dcl-s l ucs2(3) inz('loc');"nl"a=l+%trim(b)+c;"nl"end-proc;"nl),"locvw"
call is "a file with UCS-2 fields",run("PGM"nl"CALL PROG"nl"ENDPGM"nl"/* CRTPF: UNI */"nl"     A          R UNIR"nl"     A            K              3S 0"nl"     A            NAME           5G         CCSID(13488)"nl"     A            MORE           5G         VARLEN CCSID(1200)"nl"     A                                      ALWNULL"nl"     A          K K"nl"/* CRTBNDRPG: PROG */"nl||h"ctl-opt alwnull(*usrctl);"nl"dcl-f uni usage(*update:*output) keyed;"nl"dcl-ds r likerec(unir);"nl"k=1;"nl"name='nam';"nl"more='mo';"nl"write unir;"nl"clear name;"nl"clear more;"nl"chain 1 uni;"nl"dsply (%trim(name)+more+%char(%len(more)));"nl"chain 1 uni r;"nl"dsply (%trim(r.name)+r.more);"nl"%nullind(more)=*on;"nl"update unir;"nl"chain 1 uni;"nl"dsply ('<'+more+'>'+%nullind(more));"nl||on,"ibm-cl"),"nammo2/nammo/<>1"
call is "the events *XML_UCS2_REF have such a value",run(h"dcl-s area int(10);"nl"xml-sax %handler(hs:area) %xml('<a>&#0065;&#x42;</a>');"nl||on"dcl-proc hs;"nl"dcl-pi *n int(10);"nl" c int(10);"nl" event int(10) value;"nl" p pointer value;"nl" len int(20) value;"nl" x int(10) value;"nl"end-pi;"nl"dcl-s u ucs2(1) based(p);"nl"if event=*xml_ucs2_ref;"nl"dsply (%char(u)+%char(len));"nl"endif;"nl"return 0;"nl"end-proc;"nl),"A2/B2"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
run: procedure
  parse arg source,chip
  nl="0A"x; signal on syntax name off; if chip=="" then chip="ibm-rpgle"
  m=.AsmMachines~build(chip,source); m~environment~clock=.StillClock~new; m~run(900000); o=""
  do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o"/"l~substr(8); end
  if m~fault\==.nil then o=o"/"m~fault~code; return o~substr(2)
off: f=faultFrom(condition("O")); if f==.nil then return "INTERNAL" condition("O")~message condition("O")~position; if f~code=="BAD_OPERAND" | f~code=="NOT_MODELLED" then return f~code; return f~code f~message f~line
::requires "AsmMachines.cls"
::class StillClock
::method now; return "20270102030405"

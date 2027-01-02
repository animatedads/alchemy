/* Since dev95: null-capable fields, dates and fields of varying length in files, XML-SAX. */
nl="0A"x; passed=0; failed=0; h="**FREE"nl; on="*inlr=*on;"nl"return;"nl; u="ctl-opt alwnull(*usrctl);"nl; f="dcl-f emp usage(*update:*output) keyed;"nl
/* ---- null-capable fields.  IBM: the indicators begin as *OFF; input sets them; %NULLIND sets one and leaves the content; EVAL-CORR takes them along ---- */
one="eno=1;"nl"name='Ann';"nl"born=d'1990-05-06';"nl"%nullind(boss)=*on;"nl"boss=77;"nl"note='hello';"nl"seen=z'2020-01-02-03.04.05.000000';"nl"write empr;"nl"boss=5;"nl"%nullind(boss)=*off;"nl
call is "the indicators begin as *OFF",file(u||f"dsply (%nullind(born)+%nullind(boss)+%nullind(note));"nl||on),"000"
call is "%NULLIND leaves the content; a null field is written and read as null, with the value of nothing",file(u||f||one"dsply %char(boss);"nl"chain 1 emp;"nl"dsply (%nullind(boss)+%nullind(note)+%char(boss)+' '+%trim(note));"nl||on),"5/100 hello"
call is "a date, a time stamp and a field of varying length",file(u||f||one"name='';"nl"chain 1 emp;"nl"dsply ('<'+name+'>'+%char(born:*eur)+' '+%char(%len(name)));"nl"dsply %char(seen);"nl||on),"<Ann>06.05.1990 3/2020-01-02-03.04.05.000000"
call is "a structure of LIKEREC has indicators of its own",file(u||f"dcl-ds r likerec(empr);"nl||one"chain 1 emp r;"nl"dsply (r.name+%nullind(r.boss)+%nullind(r.born)+%nullind(boss));"nl||on),"Ann100"
call is "UPDATE with a structure",file(u||f"dcl-ds r likerec(empr);"nl||one"chain 1 emp r;"nl"%nullind(r.born)=*on;"nl"%nullind(r.boss)=*off;"nl"r.boss=3;"nl"r.name='Bobby';"nl"update empr r;"nl"chain 1 emp;"nl"dsply (name+%char(born)+%nullind(born)+%char(boss)+%nullind(boss));"nl||on),"Bobby0001-01-0113"||"0"
call is "UPDATE with %FIELDS",file(u||f||one"chain 1 emp;"nl"%nullind(note)=*on;"nl"%nullind(boss)=*off;"nl"update empr %fields(note);"nl"chain 1 emp;"nl"dsply (%nullind(note)+%nullind(boss));"nl||on),"11"
call is "EVAL-CORR takes the indicators along",file(u||f"dcl-ds a likerec(empr) inz;"nl"dcl-ds b likerec(empr) inz;"nl"%nullind(a.boss)=*on;"nl"%nullind(b.note)=*on;"nl"eval-corr b=a;"nl"dsply (%nullind(b.boss)+%nullind(b.note));"nl||on),"10"
call is "the program is not made for null values: status 1299",cl(u||f||one||on,"dcl-f emp keyed;"nl"monitor;"nl"read emp;"nl"on-error;"nl"dsply %char(%status());"nl"endmon;"nl||on),"1299"
call is "ALWNULL(*INPUTONLY): the value of nothing",cl(u||f||one||on,"ctl-opt alwnull(*inputonly);"nl"dcl-f emp keyed;"nl"read emp;"nl"dsply (name+%char(boss));"nl||on),"Ann0"
call is "a program that is not made for them writes a record without null values",cl("dcl-f emp usage(*output) keyed;"nl"eno=1;"nl"write empr;"nl||on,u"dcl-f emp keyed;"nl"read emp;"nl"dsply (%nullind(born)+%nullind(boss)+%nullind(note));"nl||on),"000"
call is "NULLIND: a field, an array, a field with an indicator of the program",run(h||u"dcl-s d date nullind;"nl"dcl-s q char(3) dim(2) nullind;"nl"dcl-s w char(3) nullind(wn);"nl"dcl-s wn ind;"nl"dsply (%nullind(d)+%nullind(q(2))+%nullind(w));"nl"%nullind(d)=*on;"nl"%nullind(q(2))=*on;"nl"wn=*on;"nl"dsply (%nullind(d)+%nullind(q(1))+%nullind(q(2))+%nullind(w));"nl"if %nullind(d) and not %nullind(q(1));"nl"dsply 'yes';"nl"endif;"nl||on),"000/1011/yes"
call is "NULLIND for subfields, and LIKEDS takes them along",run(h||u"dcl-ds a qualified;"nl" x char(3) nullind(xn);"nl" xn ind inz(*off);"nl"end-ds;"nl"dcl-ds b likeds(a) inz;"nl"b.xn=*on;"nl"dsply (%nullind(a.x)+%nullind(b.x));"nl||on),"01"
call is "NULLIND of a structure",file(u||f"dcl-ds n likerec(empr:*null) inz;"nl"dcl-ds r likerec(empr) nullind(n);"nl||one"chain 1 emp r;"nl"dsply (n.boss+n.born+%nullind(r.boss));"nl||on),"101"
call is "a field of a procedure: each call has a new indicator",run(h||u"s();"nl"s();"nl||on"dcl-proc s;"nl"dcl-s x char(1) nullind;"nl"dsply %nullind(x);"nl"%nullind(x)=*on;"nl"end-proc;"nl),"0/0"
call is "%NULLIND of a field that is not null-capable",run(h||u"dcl-s x char(1);"nl"dsply %nullind(x);"nl||on),"BAD_OPERAND"
call is "%NULLIND without ALWNULL(*USRCTL)",run(h"dcl-s x char(1);"nl"dsply %nullind(x);"nl||on),"BAD_OPERAND"
call is "the key of a file is a date",run("PGM"nl"CALL PROG"nl"ENDPGM"nl"/* CRTPF: DAYS */"nl"     A          R DAYR"nl"     A            DAY             L"nl"     A            WHAT           5A"nl"     A          K DAY"nl"/* CRTBNDRPG: PROG */"nl||h"dcl-f days usage(*output:*input) keyed;"nl"day=d'2027-01-02';"nl"what='two';"nl"write dayr;"nl"day=d'2027-01-01';"nl"what='one';"nl"write dayr;"nl"what='';"nl"chain (d'2027-01-02') days;"nl"dsply what;"nl"setll *loval days;"nl"read days;"nl"dsply (what+%char(day));"nl||on,"ibm-cl"),"two/one  2027-01-01"
/* ---- XML-SAX.  Events and their values: ILE RPG Reference, "XML events"; codes: ILE RPG Programmer's Guide, "XML Parser Error Codes" ---- */
call is "the document of IBM's Programmer's Guide",sax("doc='<email type=""text"">  <sendto>JohnDoe@there</sendto> </email>';"nl),"start/S email/A type/a text/end/C/S sendto/C JohnDoe@there/E sendto/C/E email/end"
call is "declaration, document type, comment, CDATA, instruction",sax("doc='<?xml version=""1.0"" encoding=""ibm-1140"" standalone=""yes""?><!DOCTYPE p [<!ENTITY abc ""x"">]><!-- c --><p><![CDATA[a<b]]><?go now ?></p>';"nl),"start/v 1.0/v ibm-1140/v yes/d <!DOCTYPE p [<!ENTITY abc ""x"">]>/#  c/S p/v <![CDATA[/C a<b/v ]]>/I go/i now/E p/end"
call is "references",sax("doc='<p q=""a&apos;s &#x2B;&abc;"">x&lt;y&#0061;&xyz;</p>';"nl),"start/S p/A q/a a/r '/a s/u 002B/n abc/end/C x/R </C y/U 003D/N xyz/E p/end"
call is "an empty element",sax("doc='<a><b/></a>';"nl),"start/S a/S b/E b/E a/end"
do t over .array~of("<a><b></a>|5","<a>& </a>|27","<a b='1' b='2'/>|3","<a b='<'/>|4","<a b=1/>|21","<a/><b/>|36","<a>|300","a|302","<a/>x|1","<a><!-- x -- y --></a>|10","<a>]]></a>|8","<a>&#xG;</a>|13","<a>&#1A;</a>|14","<a>&#1;</a>|15","<?xml encoding='x'?><a/>|28","<1a/>|20","<a><?xml x?></a>|12")
  parse var t t "|" n; r=sax("doc='"t~changestr("'","''")"';"nl); call is "code" n":" t,r~substr(max(1,r~lastPos("X "))),"X" n"/351"
end
call is "a handler that gives back 1 ends it: code 301",sax("doc='<stop>x</stop>';"nl),"start/S stop/351"
call is "the extender E, and the code in the PSDS",sax("doc='<a>';"nl,"(e)"),"start/S a/X 300/1 351 300"
call is "a document without an error, with E",sax("doc='<a/>';"nl,"(e)"),"start/S a/E a/end/0 0 0"
call is "a based field of 65,535 characters (since dev108)",run(h"dcl-s p pointer;"nl"dcl-s c char(65535) based(p);"nl"dcl-s e char(65535) inz('hello you');"nl"dcl-s d char(5);"nl"p=%addr(e);"nl"d=c;"nl"dsply d;"nl||on),"hello"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
file: return cl(arg(1))
cl: dd="/* CRTPF: EMP */"nl"     A          R EMPR"nl"     A            ENO            5S 0"nl"     A            NAME          20A         VARLEN"nl"     A            BORN            L         ALWNULL"nl"     A            BOSS           5S 0       ALWNULL"nl"     A            NOTE          10A         ALWNULL"nl"     A            SEEN            Z"nl"     A          K ENO"nl
  c="PGM"nl"CALL P1"nl; r="/* CRTBNDRPG: P1 */"nl||h||arg(1); if arg(2,"E") then do; c=c"CALL P2"nl; r=r"/* CRTBNDRPG: P2 */"nl||h||arg(2); end; return run(c"ENDPGM"nl||dd||r,"ibm-cl")
sax: x="xml-sax"arg(2) "%handler(hh:area) %xml(doc);"nl; s=h"dcl-ds area;"nl" n int(10) inz;"nl"end-ds;"nl"dcl-s doc varchar(400);"nl"dcl-ds ps psds;"nl" rc int(10) pos(368);"nl" fill char(50) pos(372);"nl"end-ds;"nl||arg(1)
  if arg(2)=="" then s=s"monitor;"nl||x"on-error;"nl"dsply %char(%status());"nl"endmon;"nl; else s=s||x"dsply (%char(%error())+' '+%char(%status())+' '+%char(rc));"nl
  ev="S *xml_start_element,E *xml_end_element,A *xml_attr_name,a *xml_attr_chars,C *xml_chars,R *xml_predef_ref,r *xml_attr_predef_ref,N *xml_unknown_ref,n *xml_unknown_attr_ref,# *xml_comment,I *xml_pi_target,i *xml_pi_data,d *xml_doctype_decl,v *xml_version_info,v *xml_encoding_decl,v *xml_standalone_decl,v *xml_start_cdata,v *xml_end_cdata"
  s=s||on"dcl-proc hh;"nl"dcl-pi *n int(10);"nl" c likeds(area);"nl" event int(10) value;"nl" p pointer value;"nl" len int(20) value;"nl" x int(10) value;"nl"end-pi;"nl"dcl-s ch char(65535) based(p);"nl"dcl-s uc uns(5) based(p);"nl"dcl-s t varchar(50);"nl"if p<>*null and len>=0 and event<>*xml_ucs2_ref and event<>*xml_attr_ucs2_ref;"nl"t=%subst(ch:1:len);"nl"endif;"nl"select;"nl
  do w over ev~makearray(","); s=s"when event="w~word(2)";"nl"dsply ('"w~word(1)" '+t);"nl; end
  s=s"when event=*xml_ucs2_ref;"nl"dsply ('U '+hx(uc));"nl"when event=*xml_attr_ucs2_ref;"nl"dsply ('u '+hx(uc));"nl"when event=*xml_start_document;"nl"dsply 'start';"nl"when event=*xml_exception;"nl"dsply ('X '+%char(x));"nl"when p=*null and len=-1;"nl"dsply 'end';"nl"endsl;"nl"if t='stop';"nl"return 1;"nl"endif;"nl"return 0;"nl"end-proc;"nl
  s=s"dcl-proc hx;"nl"dcl-pi *n char(4);"nl" n uns(5) value;"nl"end-pi;"nl"return %subst('0123456789ABCDEF':%div(n:4096)+1:1)+%subst('0123456789ABCDEF':%rem(%div(n:256):16)+1:1)+%subst('0123456789ABCDEF':%rem(%div(n:16):16)+1:1)+%subst('0123456789ABCDEF':%rem(n:16)+1:1);"nl"end-proc;"nl; return run(s)
run: procedure
  parse arg source,chip
  nl="0A"x; signal on syntax name off; if chip=="" then chip="ibm-rpgle"
  m=.AsmMachines~build(chip,source); m~environment~clock=.StillClock~new; m~run(900000); o=""
  do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o"/"l~substr(8); end
  if m~fault\==.nil then o=o"/"m~fault~code; return o~substr(2)
off: f=faultFrom(condition("O")); if f==.nil then return "INTERNAL" condition("O")~message condition("O")~position; if f~code=="BAD_OPERAND" | f~code=="NOT_MODELLED" then return f~code; return f~code f~message
::requires "AsmMachines.cls"
::class StillClock
::method now; return "20270102030405"

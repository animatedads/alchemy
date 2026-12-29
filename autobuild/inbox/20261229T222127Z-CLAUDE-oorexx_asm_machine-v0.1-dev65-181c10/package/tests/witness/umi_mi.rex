/* umi_mi.rex - the examples for the AS/400, programs for the Machine Interface, inside a µMI guest; every state against the same run here.
 * Needs what umi_engines.rex needs.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.UmiHost~nativeCrypto
here=.context~package~name; here=here~left(here~lastPos("/")); bad=0
do name over .array~of("orders.mi","guarded.mi","calls.mi","names.mi","orders.clp","testcl.clp","payroll.clp","sales.clp","quote.rpgle","procs.rpgle","guard.rpgle","dates.rpgle","stock.clp")
s=.stream~new(here"../"word("../examples/",1+(name=="testcl.clp"))name); s~open("read"); text=s~charin(1,s~chars); s~close
if name=="testcl.clp" then text="PGM;CALL TESTCL PARM(ALPHA NORM);CALL TESTCL PARM(BETA FAIL);MONMSG CPF9898;ENDPGM;/* CRTCLPGM: TESTCL */;"~translate("0A"x,";")text
a=.AsmMachines~build("ibm-"word("mi cl rpgle",1+(name~right(4)==".clp")+2*(name~right(6)==".rpgle")),text)
if name=="guarded.mi" then do; a~cpu~setRegister("ARG1","X'81828340'"); a~cpu~setRegister("ARG2",7); end
text=.AsmEngine~text("ibm-mi"); request=.AsmRecording~request(a,500)
h=.UmiNativeHost~new("asm","/tmp/umimi"random(1,999999),16); h~start; sha=h~load(text); call time "R"; r=h~run(sha,"asmRun","J1",1,1,request,300000); t=time("E"); h~stop
if r~status\=="OK" then do; say r~status r~code r~msg; exit 1; end
b=.AsmRecording~new(request,r~output); m=b~machine; do while m~forward; end; a~run(500); wrong=0
do n=a~steps to 0 by -1; a~goTo(n); m~goTo(n); if shown(a)\==shown(m) then wrong=wrong+1; end
say "ibm-mi" name":" b~steps "steps in" t~format(,2)"s; engine" text~length "bytes;" wrong "states differ"; bad=bad+wrong
end
exit bad>0
/* a page of which no byte is known is the same as no page */
shown: procedure; use arg m; t=m~steps m~status m~cpu~pc; do x over m~memories; do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end; return t
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::requires "UmiNativeHost.cls"
::requires "UmiHost.cls"
::options digits 45

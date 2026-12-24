/* umi_fpga.rex [CHIP...] - the engine with the FPGA interface inside a µMI guest: every chip drives the probe design there,
 * and every state of the recording is compared, in both directions, with the same run here.  Needs what umi_engines.rex needs.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg only
.UmiHost~nativeCrypto
bad=0; done=""
do one over .Probe~all
  chip=one[1]
  if wordpos(chip,done)>0 then iterate                    /* one width is enough here */
  if only\="" then if wordpos(chip,only)=0 then iterate
  done=done chip
  a=.Probe~machine(one); text=.AsmEngine~text(chip,.true)
  request=.AsmRecording~request(a,500,.array~of(.array~of(4,"pin","switches",6)))
  h=.UmiNativeHost~new("asm","/tmp/umifpga"random(1,999999),16); h~start
  sha=h~load(text); call time "R"
  r=h~run(sha,"asmRun","J1",1,1,request,300000); t=time("E"); h~stop
  if r~status\=="OK" then do; bad=bad+1; say chip":" r~status r~code r~msg; iterate; end
  b=.AsmRecording~new(request,r~output); m=b~machine
  a~run(4); a~poke(a~devices[1],"switches",6); how=a~run(500); wrong=0
  if how\==b~outcome | a~steps\=b~steps then wrong=wrong+1
  do while m~forward; end
  do n=a~steps to 0 by -1; a~goTo(n); m~goTo(n); if shown(a)\==shown(m) then wrong=wrong+1; end
  say chip one[3]"-bit port:" how "after" b~steps "steps," a~devices[1]~moduleName", in" t~format(,2)"s; engine" text~length "bytes, request" request~length", recording" r~output~length "bytes;" wrong "states differ"
  bad=bad+(wrong>0)
end
exit bad>0
shown: procedure
  use arg m
  t=m~steps m~status m~environment~output
  do k over m~cpu~stateKeys~sort; v=m~cpu~at(k); if v~isA(.AsmFrame) then v="call" v~returnAddress v~sp; t=t k"="v; end
  do x over m~memories; do p over x~pagesInUse; t=t p"="||x~peek(p,256); end; end
  do d over m~devices
    do k over d~stateKeys~sort; if d~at(k)\==.nil then t=t k"="d~at(k); end
    do n over d~registerNames; t=t n"="d~named(n); end
    do n over d~outputNames; t=t n"="d~named(n); end
  end
  return t
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::requires "../fpga/Probe.cls"
::requires "UmiNativeHost.cls"
::requires "UmiHost.cls"
::options digits 45

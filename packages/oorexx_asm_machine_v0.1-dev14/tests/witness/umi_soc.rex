/* umi_soc.rex [stm32|buses] - the small controller of examples/control.c on an ATmega328P inside a µMI guest, with the emergency stop as a
 * fault on the way, or the two tasks of tests/soc/stm32/tasks.c on an STM32F103,
 * or its two buses (examples/buses.elf), where the device is unplugged on the way; every state of the recording is compared, in both directions, with the same run here.
 * Needs what umi_engines.rex needs.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg which .
.UmiHost~nativeCrypto
file="../../examples/control.elf"; pin="PD2"; if which="stm32" then do; file="../soc/bin/tasks.stm32.elf"; pin="PB0"; end; off="0"
if which="buses" then do; file="../../examples/buses.elf"; pin="I2C1:48"; off="?"; end
here=.context~package~name; here=here~left(here~lastPos("/"))
s=.stream~new(here||file); s~open("read"); p=.AsmElf~read(s~charin(1,s~chars)); s~close
a=.AsmMachines~machineFor(.AsmMachines~newCpu(p~chip),p); if which="buses" then do; t=.stream~new(here"../../examples/buses.stimuli"); t~open("read"); a~devices[1]~addStimuli(t~charin(1,t~chars)); t~close; end; if which="" then a~devices[1]~addStimuli("0 PC2 1500mV"||"0A"x||"0 PD2 1"||"0A"x)
text=.AsmEngine~text(p~chip); request=.AsmRecording~request(a,4000,.array~of(.array~of(2500,"pin",pin,off)))
h=.UmiNativeHost~new("asm","/tmp/umisoc"random(1,999999),16); h~start
sha=h~load(text); call time "R"
r=h~run(sha,"asmRun","J1",1,1,request,300000); t=time("E"); h~stop
if r~status\=="OK" then do; say p~chip":" r~status r~code r~msg; exit 1; end
b=.AsmRecording~new(request,r~output); m=b~machine; wrong=0
a~run(2500); a~poke(a~devices[1],pin,off); a~run(1499)
if a~steps\=b~steps then wrong=1
do while m~forward; end
do n=a~steps to 0 by -10; a~goTo(n); m~goTo(n); if shown(a)\==shown(m) then wrong=wrong+1; end
say p~chip":" b~steps "steps in" t~format(,2)"s; engine" text~length "bytes, request" request~length", recording" r~output~length "bytes;" wrong "states differ"
exit wrong>0
shown: procedure
  use arg m
  t=m~steps m~status m~environment~output
  do k over m~cpu~stateKeys~sort; v=m~cpu~at(k); if v~isA(.AsmFrame) then v="call" v~returnAddress v~sp; t=t k"="v; end
  do x over m~memories; do p over x~pagesInUse; t=t p"="||x~peek(p,256); end; end
  do d over m~devices
    do k over d~stateKeys~sort; if d~at(k)\==.nil then t=t k"="d~at(k); end
    do n over d~outputNames; t=t n"="d~named(n); end
  end
  return t
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::requires "AsmElf.cls"
::requires "UmiNativeHost.cls"
::requires "UmiHost.cls"
::options digits 45

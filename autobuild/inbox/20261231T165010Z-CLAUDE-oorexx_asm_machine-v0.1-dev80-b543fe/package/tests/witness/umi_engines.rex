/* umi_engines.rex - every engine inside a µMI guest: the recording that comes back is compared, step by step and in
 * both directions, with the same program run here.  Needs rexxos_grid_emulator (UmiNativeHost.cls) on REXX_PATH and
 * its settings, GRID_UMI_GUEST=native or bank among them.   rexx umi_engines.rex [CHIP...]
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg only
.UmiHost~nativeCrypto
bad=0; here=.context~package~name; here=here~left(here~lastPos("/"))"../../"
do one over .array~of("x86-64 float.asm","x86-64 strings.asm","m68000 strings.x68","riscv32 hello.rv","ch32v003 hello.ch32","armv4t hello.arm","mos6502 hello.a65","z80 hello.z80","mcs51 hello.a51","ppc64 hello.ppc")
  parse var one chip file
  if only\="" then if wordpos(chip,only)=0 then iterate
  s=.stream~new(here"examples/"file); s~open("read"); source=s~charin(1,s~chars); s~close
  a=.AsmMachines~build(chip,source); text=.AsmEngine~text(chip); request=.AsmRecording~request(a,5000)
  h=.UmiNativeHost~new("asm","/tmp/umiasm"random(1,999999),16); h~start
  sha=h~load(text); call time "R"
  r=h~run(sha,"asmRun","J1",1,1,request,300000); t=time("E"); h~stop
  if r~status\=="OK" then do; bad=bad+1; say chip file":" r~status r~code r~msg; iterate; end
  b=.AsmRecording~new(request,r~output); m=b~machine; how=a~run(5000); wrong=0
  if how\==b~outcome | a~steps\=b~steps then wrong=wrong+1
  do while m~forward; end
  do n=a~steps to 0 by -1                      /* from the end to the start */
    a~goTo(n); m~goTo(n)
    if shown(a)\==shown(m) then wrong=wrong+1
  end
  say chip file":" how "after" b~steps "steps in" t~format(,2)"s; engine" text~length "bytes, recording" r~output~length "bytes;" wrong "states differ"
  bad=bad+(wrong>0)
end
exit bad>0
shown: procedure                              /* everything there is, without the tape */
  use arg m
  t=m~steps m~status m~environment~output m~environment~at("INPUT")
  do k over m~cpu~stateKeys~sort; v=m~cpu~at(k); if v~isA(.AsmFrame) then v="call" v~returnAddress v~sp; t=t k"="v; end
  do x over m~memories; do p over x~pagesInUse; t=t p"="||x~peek(p,256); end; end
  if m~steps>0 then t=t m~tapeAt(m~steps)~line m~tapeAt(m~steps)~instruction~text
  return t
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::requires "UmiNativeHost.cls"
::requires "UmiHost.cls"
::options digits 45

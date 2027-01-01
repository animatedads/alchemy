/* test_run.rex - a run as a pure function: the engine of each chip as one text without files, faults, and
 * recordings from a guest that may lie.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
signal on syntax name broken
.local~passed=0; .local~failed=0
do one over .array~of("x86-64 float.asm","m68000 strings.x68","riscv32 hello.rv","ch32v003 hello.ch32","armv4t hello.arm","mos6502 hello.a65","z80 hello.z80","mcs51 hello.a51","ibm-mi orders.mi","ppc64 hello.ppc")
  parse var one chip file
  s=.stream~new("examples/"file); s~open("read"); source=s~charin(1,s~chars); s~close
  a=.AsmMachines~build(chip,source); q=.AsmRecording~request(a,2000); text=.AsmEngine~text(chip)
  p=.Package~new("engine",text~makearray("0A"x))              /* a package of its own, as the guest makes one */
  /* the size is a budget for a small uMI, no check of what the engine does.  It was 200,000 characters up to dev49; with sprint in AsmMachine the engine
     of ibm-mi has 201,091.  Tom Dyer, 26 December 2026: "don't worry about umi size at present. It can be tested later".  So 220,000 since dev50.
     dev72: the engine of ppc64 has 224,622 with the vector facility on the short way (218,628 in dev71), and floating point in vector registers is to come.
     On the same word of Tom Dyer the budget is 300,000 from dev72; what a small uMI can hold is still to be tested.
     dev73: 230,654 with floating point in the vector registers.
     Tom Dyer, 31 December 2026, relayed in REQ-00017479: "We can give the space for the performance. I am happy with that trade off. Increase cap".  He gave no number; 300,000 stays. */
  call ok chip "engine asks for no file", text~caselessPos("::requires")=0 & text~length<300000
  answer=p~findRoutine("asmRun")~call(q,"J1",1); b=.AsmRecording~new(q,answer); m=b~machine; how=a~run(2000); same=(how==b~outcome & a~steps=b~steps)
  call ok chip "the same answer twice", answer==p~findRoutine("asmRun")~call(q,"J1",1)
  do while m~forward; end
  do n=a~steps to 0 by -1; a~goTo(n); m~goTo(n); same=same & shown(a)==shown(m); end
  call ok chip "every state of the recording is the state of the run", same
end
/* faults: the same as by hand */
t=(" mov eax,1 / mov ebx,2 / add eax,ebx / mov [v],eax / mov eax,[v] / ret / section .data /v: dd 0")~makearray("/")
a=.AsmMachines~build("x86-64",t); q=.AsmRecording~request(a,100,.array~of(.array~of(1,"register","RAX",40)))
r=.AsmRecording~new(q,asmRun(q))
call ok "a register changed at step 1", r~outcome=="RETURNED" & r~value=42 & r~machine~tapeAt(2)~instruction==.nil & r~steps=7
q=.AsmRecording~request(a,100,.array~of(.array~of(2,"flip_bit","RBX",3))); r=.AsmRecording~new(q,asmRun(q))
call ok "a bit flipped at step 2", r~value=11
addr=a~program~symbols["v"]
q=.AsmRecording~request(a,100,.array~of(.array~of(4,"memory","0x"d2x(addr),9))); r=.AsmRecording~new(q,asmRun(q))
call ok "a byte changed at step 4", r~value=9
m=r~machine; m~goTo(r~steps); s=m~lastChange(m~memory,addr)
call ok "who wrote it is known", s~number=5 & s~instruction==.nil
call refused "RECORDED_ONLY","a recording does not run",m,"STEP"
call refused "RECORDED_ONLY","a recording cannot be changed",m,"POKE"
q=.AsmRecording~request(a,100,.array~of(.array~of(0,"flip_bit","RCX",3)))
call reject "BAD_REQUEST","no bit where there is no value",q
call reject "BAD_REQUEST","an unknown fault",.AsmRecording~request(a,9,.array~of(.array~of(0,"explode","RAX",3)))
a=.AsmMachines~build("x86-64",(" mov eax,1 / div ecx / ret")~makearray("/")); q=.AsmRecording~request(a,100); r=.AsmRecording~new(q,asmRun(q))
call ok "a refusal comes back with step, line and advice", r~outcome=="REFUSED" & r~refusal~code=="UNINITIALISED" & r~refusal~step=2 & r~refusal~line=2 & r~machine~lastRefusal==r~refusal
a=.AsmMachines~build("x86-64",("l: inc eax / jmp l")~~changestr("inc eax","nop")~makearray("/")); a~cpu~setRegister("RAX",0); q=.AsmRecording~request(a,50); r=.AsmRecording~new(q,asmRun(q))
call ok "the step limit", r~outcome=="STEP_LIMIT" & r~steps=50
q=.AsmRecording~request(a,100000,,3000); x=asmRun(q); r=.AsmRecording~new(q,x)
call ok "the size limit", r~outcome=="RECORD_FULL" & x~length<3300
/* a guest that lies */
a=.AsmMachines~build("x86-64",t); q=.AsmRecording~request(a,100); good=asmRun(q)
call lies "cut short",good~left(good~length-9)
call lies "without an end",good~left(good~lastPos("END")-1)
call lies "something after the end",good||"S 1"||"0A"x
call lies "a step count that is wrong",good~changestr("END RETURNED 6","END RETURNED 9")
call lies "an instruction that was never given",good~changestr("0A"x"S 1 ","0A"x"S 77 ")
call lies "a module that does not exist",good~changestr("S 1 C ","S 1 Q ")
call lies "half a change",good~changestr("0A"x"END","0A"x"S 1 C =RAX"||"0A"x"END")
call lies "an outcome nobody knows",good~changestr("END RETURNED","END HACKED")
call lies "memory of no fixed size",good~changestr(" 00000000.1111 "," 0000.11 ")
call lies "nothing at all",""
seed=5; bad=0; kept=0
do i=1 to 400                                /* damaged at random: read, or refused by name */
  b=good
  do 1+i//3; seed=(seed*1103515245+12345)//2147483648; at=1+seed%7//b~length; seed=(seed*1103515245+12345)//2147483648; b=b~overlay(d2c(32+seed%11//95),at); end
  code=reading(q,b)
  if code=="" then kept=kept+1
  else if code\=="BAD_RECORD" then do; bad=bad+1; say "damaged recording" i":" code; end
end
call ok "400 damaged recordings:" kept "read," 400-kept-bad "refused by name," bad "otherwise", bad=0
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0
broken:
  f=faultFrom(condition("O")); say "BROKEN" f~string f~hint "line" sigl
  exit 2
shown: procedure
  use arg m
  t=m~steps m~status m~environment~output
  do k over m~cpu~stateKeys~sort; v=m~cpu~at(k); if v~isA(.AsmFrame) then v="call" v~returnAddress v~sp; t=t k"="||v; end
  do x over m~memories; do p over x~pagesInUse; t=t p"="||x~peek(p,256); end; end
  return t
reading: procedure
  use arg q,b
  signal on syntax name readingOff
  r=.AsmRecording~new(q,b)
  return ""
readingOff: return faultFrom(condition("O"))~code
lies: procedure expose q good
  use arg what,b
  c=reading(q,b)
  call ok "a recording" what "->" c, c=="BAD_RECORD" & b\==good
  return
reject: procedure
  use arg code,what,q
  signal on syntax name rejectOff
  x=asmRun(q); call ok what "was accepted", .false
  return
rejectOff: f=faultFrom(condition("O")); call ok what "->" f~string, f~code==code
  return
refused: procedure
  use arg code,what,m,how
  signal on syntax name refusedOff
  if how=="STEP" then m~step
  else m~poke(m~cpu,"RAX",1)
  call ok what "was accepted", .false
  return
refusedOff: f=faultFrom(condition("O")); call ok what "->" f~string, f~code==code
  return
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::options digits 45
::routine ok
  use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end

numeric digits 30
/* Safety29: deterministic CPU-timer stepping remains synchronized with TOD. */
s=.IBM370Storage~new(65536)
c=.IBM370Clock~new
c~setCpuTimer(8192)
c~setTodHex('0000000000000000')
call eq 0,c~cpuTimerInterruptPending,'positive timer not pending'
junk=c~advanceOneInstruction(s,0,1)
call eq 4096,c~cpuTimer,'one instruction subtracts bit-51 quantum'
call eq '0000000000001000',c~todHex,'one instruction TOD quantum'
junk=c~advanceOneInstruction(s,0,2)
call eq 0,c~cpuTimer,'timer reaches zero'
call eq 0,c~cpuTimerInterruptPending,'zero timer not pending'
junk=c~advanceOneInstruction(s,0,3)
call eq -4096,c~cpuTimer,'timer crosses negative'
call eq 1,c~cpuTimerInterruptPending,'negative timer requests interruption'

/* Range acceleration is bit-for-bit equivalent for timer and TOD. */
a=.IBM370Clock~new; b=.IBM370Clock~new
a~setCpuTimer(1048576); b~setCpuTimer(1048576)
a~setTodHex('0123456789ABC000'); b~setTodHex('0123456789ABC000')
sa=.IBM370Storage~new(65536); sb=.IBM370Storage~new(65536)
do i=1 to 257; junk=a~advanceOneInstruction(sa,0,i); end
junk=b~advanceInstructionRange(sb,0,0,257)
call eq a~cpuTimer,b~cpuTimer,'range CPU timer equivalence'
call eq a~todHex,b~todHex,'range TOD equivalence'
call eq a~cpuTimerInterruptPending,b~cpuTimerInterruptPending,'range timer pending equivalence'

say 'PASS test_cpu_timer_progress'
exit 0

eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM370Architecture.cls'

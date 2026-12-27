numeric digits 30
/* Safety29: deterministic identity/clock/timer/prefix control subset. */

/* STIDP exposes a stable virtual 4361 identity, never a host identity. */
m=.IBM4361Machine~new(65536)
m~cpu~loadIPLPSW('0004000000000100')
m~storage~storeHex(x2d('100'),'B2020300')
call eq 'OK',m~executor~step,'STIDP status'
call eq '0000000143610000',m~storage~fetchHex(x2d('300'),8),'STIDP deterministic identity'

/* Clock-comparator set/store is an exact deterministic round trip. */
c=.IBM4361Machine~new(65536)
c~cpu~loadIPLPSW('0004000000000100')
c~storage~storeHex(x2d('300'),'0123456789ABCDEF')
c~storage~storeHex(x2d('100'),'B2060300')
call eq 'OK',c~executor~step,'SCKC status'
call eq '0123456789ABCDEF',c~clock~clockComparatorHex,'SCKC value'
c~storage~storeHex(x2d('104'),'B2070320')
call eq 'OK',c~executor~step,'STCKC status'
call eq '0123456789ABCDEF',c~storage~fetchHex(x2d('320'),8),'STCKC value'

/* CPU timer is signed 64-bit architectural data. */
t=.IBM4361Machine~new(65536)
t~cpu~loadIPLPSW('0004000000000100')
t~storage~storeHex(x2d('300'),'FFFFFFFFFFFFFFF0')
t~storage~storeHex(x2d('100'),'B2080300')
call eq 'OK',t~executor~step,'SPT status'
call eq -16,t~clock~cpuTimer,'SPT signed value'
t~storage~storeHex(x2d('104'),'B2090320')
call eq 'OK',t~executor~step,'STPT status'
call eq 'FFFFFFFFFFFFFFF0',t~storage~fetchHex(x2d('320'),8),'STPT round trip'

/* STPX and STAP inspect already-modelled architectural state. */
p=.IBM4361Machine~new(16777216)
p~cpu~setPrefix(x2d('ABC000'))
p~cpu~loadIPLPSW('0004000000000100')
p~storage~storeHex(x2d('100'),'B2110300')
call eq 'OK',p~executor~step,'STPX status'
call eq '00ABC000',p~storage~fetchHex(x2d('300'),4),'STPX prefix word'
p~storage~storeHex(x2d('104'),'B2120320')
call eq 'OK',p~executor~step,'STAP status'
call eq '0000',p~storage~fetchHex(x2d('320'),2),'STAP single CPU address'

/* PTLB is an architecturally visible serialized no-op in a nucleus with no TLB. */
d=.IBM4361Machine~new(65536)
d~cpu~loadIPLPSW('0004000000000100'); d~cpu~psw~setConditionCode(2); d~cpu~setGpr(3,x2d('12345678'))
d~storage~storeHex(x2d('100'),'B20DFFFF')
call eq 'OK',d~executor~step,'PTLB status'
call eq 2,d~cpu~psw~conditionCode,'PTLB CC unchanged'
call eq '12345678',d2x(d~cpu~gpr(3),8),'PTLB GPR unchanged'

/* These wider-state operations remain explicit, not fake coverage. */
call truth \d~executor~supportsInstruction('B2040300'),'SCK remains unadvertised'
call truth \d~executor~supportsInstruction('B2100300'),'SPX remains unadvertised'
call truth d~executor~supportsInstruction('B2050300'),'STCK remains advertised'

say 'PASS test_cpu_control_roundup_clock_identity'
exit 0

eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
truth: procedure
  use arg actual,label
  if \actual then do; say 'FAIL' label; exit 1; end
return
::requires 'IBM4361.cls'

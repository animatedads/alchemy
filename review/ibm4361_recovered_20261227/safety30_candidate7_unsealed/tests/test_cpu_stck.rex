numeric digits 30
/* Safety26 permanent B205/STCK semantics at the currently reachable NOT_SET TOD state. */
m=.IBM4361Machine~new(65536)
m~cpu~loadIPLPSW('0000000000000100')
m~cpu~setGpr(11,x2d('00000200'))
m~cpu~psw~setConditionCode(3)
m~clock~setTodHex('0123456789ABCDEF')
m~storage~storeHex(x2d('100'),'B205B010')
call eq 'NOT_SET',m~clock~todClockState,'clock state'
call eq 1,m~clock~storeClockConditionCode,'clock STCK CC'
call truth m~executor~supportsInstruction('B205B010'),'B205 advertised'
call truth \m~executor~supportsInstruction('B204B010'),'B204 remains unimplemented'
st=m~executor~step
call eq 'OK',st,'STCK status'
call eq '0123456789ABCDEF',m~storage~fetchHex(x2d('210'),8),'STCK base+displacement store'
call eq 1,m~cpu~psw~conditionCode,'STCK NOT_SET CC1'
call eq x2d('104'),m~cpu~psw~instructionAddress,'STCK next IA'
call eq 1,m~cpu~instructionCount,'STCK instruction count'
call eq '0123456789ABCDEF',m~clock~todHex,'executor does not consume host time'

/* STCK has no doubleword-alignment requirement: prove an unaligned D2. */
u=.IBM4361Machine~new(65536)
u~cpu~loadIPLPSW('0000000000000100')
u~clock~setTodHex('FEDCBA9876543210')
u~storage~storeHex(x2d('100'),'B2050123')
call eq 'OK',u~executor~step,'unaligned STCK status'
call eq 'FEDCBA9876543210',u~storage~fetchHex(x2d('123'),8),'unaligned STCK store'
call eq 1,u~cpu~psw~conditionCode,'unaligned STCK CC1'

/* S-format address arithmetic remains 24-bit and wraps like other EAs. */
w=.IBM4361Machine~new(65536)
w~cpu~loadIPLPSW('0000000000000100')
w~cpu~setGpr(11,x2d('00FFFFF8'))
w~clock~setTodHex('1111222233334444')
w~storage~storeHex(x2d('100'),'B205B010')
call eq 'OK',w~executor~step,'wrapped STCK status'
call eq '1111222233334444',w~storage~fetchHex(x2d('000008'),8),'wrapped S-format EA'
call eq 1,w~cpu~psw~conditionCode,'wrapped STCK CC1'
say 'PASS test_cpu_stck'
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

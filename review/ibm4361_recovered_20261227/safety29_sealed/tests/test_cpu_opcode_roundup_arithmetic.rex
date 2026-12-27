/* Safety28 opcode roundup: integer arithmetic/conversion families. */
numeric digits 30

/* MH: low 32 bits of signed 32x16 product, CC unchanged. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~psw~setConditionCode(2)
m~cpu~setGpr(1,x2d('FFFFFFFE')); m~storage~storeHex(x2d('300'),'0003'); m~storage~storeHex(x2d('100'),'4C100300')
call eq 'OK',m~executor~step,'MH status'; call eq 'FFFFFFFA',d2x(m~cpu~gpr(1),8),'MH result'; call eq 2,m~cpu~psw~conditionCode,'MH CC unchanged'

/* M: signed multiplicand is the odd member of the pair; even input ignored. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(4,x2d('DEADBEEF')); m~cpu~setGpr(5,x2d('FFFFFFFD')); m~storage~storeHex(x2d('300'),'00000007'); m~storage~storeHex(x2d('100'),'5C400300')
call eq 'OK',m~executor~step,'M status'; call eq 'FFFFFFFF',d2x(m~cpu~gpr(4),8),'M high'; call eq 'FFFFFFEB',d2x(m~cpu~gpr(5),8),'M low'

/* D: -21 / 4 -> quotient -5, remainder -1 (remainder follows dividend sign). */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~psw~setConditionCode(3); m~cpu~setGpr(4,x2d('FFFFFFFF')); m~cpu~setGpr(5,x2d('FFFFFFEB')); m~storage~storeHex(x2d('300'),'00000004'); m~storage~storeHex(x2d('100'),'5D400300')
call eq 'OK',m~executor~step,'D status'; call eq 'FFFFFFFF',d2x(m~cpu~gpr(4),8),'D remainder'; call eq 'FFFFFFFB',d2x(m~cpu~gpr(5),8),'D quotient'; call eq 3,m~cpu~psw~conditionCode,'D CC unchanged'

/* CVB valid preferred and alternate signs. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'4F100300'); m~storage~storeHex(x2d('300'),'000000000001234C'); call eq 'OK',m~executor~step,'CVB plus'; call eq '000004D2',d2x(m~cpu~gpr(1),8),'CVB +1234'
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'4F100300'); m~storage~storeHex(x2d('300'),'000000000001234B'); call eq 'OK',m~executor~step,'CVB alt minus'; call eq 'FFFFFB2E',d2x(m~cpu~gpr(1),8),'CVB -1234'

/* CVB invalid packed data is fail-closed pending guest data-interrupt qualification. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(1,x2d('12345678')); m~storage~storeHex(x2d('100'),'4F100300'); m~storage~storeHex(x2d('300'),'00000000000123AC')
signal on syntax name cvbbad
ignore=m~executor~step
say 'FAIL CVB invalid data did not fail closed'; exit 1
cvbbad:
signal off syntax
call eq '12345678',d2x(m~cpu~gpr(1),8),'CVB invalid preserves R1'; call eq x2d('100'),m~cpu~psw~instructionAddress,'CVB invalid preserves IA'

say 'PASS test_cpu_opcode_roundup_arithmetic'
exit 0

eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM4361.cls'

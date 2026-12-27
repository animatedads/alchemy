/* Safety28 opcode roundup: double shifts and BXH/BXLE alias rules. */
numeric digits 30

/* Exact Safety27 SRDL frontier arithmetic: BA45A7DD12B26000 >> 12. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(4,x2d('BA45A7DD')); m~cpu~setGpr(5,x2d('12B26000')); m~cpu~psw~setConditionCode(1); m~storage~storeHex(x2d('100'),'8C40000C')
call eq 'OK',m~executor~step,'SRDL status'; call eq '000BA45A',d2x(m~cpu~gpr(4),8),'SRDL high'; call eq '7DD12B26',d2x(m~cpu~gpr(5),8),'SRDL low'; call eq 1,m~cpu~psw~conditionCode,'SRDL CC unchanged'

/* SRDA arithmetic rounding downward: -5 >> 1 = -3. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(4,x2d('FFFFFFFF')); m~cpu~setGpr(5,x2d('FFFFFFFB')); m~storage~storeHex(x2d('100'),'8E400001'); call eq 'OK',m~executor~step,'SRDA status'; call eq 'FFFFFFFF',d2x(m~cpu~gpr(4),8),'SRDA high'; call eq 'FFFFFFFD',d2x(m~cpu~gpr(5),8),'SRDA low'; call eq 1,m~cpu~psw~conditionCode,'SRDA CC'

/* SLDA normal negative and overflow cases. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(4,x2d('FFFFFFFF')); m~cpu~setGpr(5,x2d('FFFFFFFE')); m~storage~storeHex(x2d('100'),'8F400001'); call eq 'OK',m~executor~step,'SLDA negative status'; call eq 'FFFFFFFF',d2x(m~cpu~gpr(4),8),'SLDA negative high'; call eq 'FFFFFFFC',d2x(m~cpu~gpr(5),8),'SLDA negative low'; call eq 1,m~cpu~psw~conditionCode,'SLDA negative CC'
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(4,x2d('40000000')); m~cpu~setGpr(5,0); m~storage~storeHex(x2d('100'),'8F400001'); call eq 'OK',m~executor~step,'SLDA overflow status'; call eq 3,m~cpu~psw~conditionCode,'SLDA overflow CC3'

/* BXH uses original increment/limit and pre-update target. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(1,4); m~cpu~setGpr(2,2); m~cpu~setGpr(3,5); m~storage~storeHex(x2d('100'),'86120200'); call eq 'OK',m~executor~step,'BXH status'; call eq 6,m~cpu~gpr(1),'BXH sum'; call eq x2d('200'),m~cpu~psw~instructionAddress,'BXH branch'

/* Odd R3 supplies both increment and compare value: 1+3 =4 > original 3. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(1,1); m~cpu~setGpr(3,3); m~storage~storeHex(x2d('100'),'86130200'); call eq 'OK',m~executor~step,'BXH odd R3'; call eq x2d('200'),m~cpu~psw~instructionAddress,'BXH odd branch'

/* BXLE even-R3 complementary path. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(1,2); m~cpu~setGpr(2,2); m~cpu~setGpr(3,5); m~storage~storeHex(x2d('100'),'87120200'); call eq 'OK',m~executor~step,'BXLE status'; call eq 4,m~cpu~gpr(1),'BXLE sum'; call eq x2d('200'),m~cpu~psw~instructionAddress,'BXLE branch'

say 'PASS test_cpu_opcode_roundup_shift_branch'
exit 0

eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM4361.cls'

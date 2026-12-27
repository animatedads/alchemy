numeric digits 30
/* Safety27 live candidate tests before permanent X'BD'/CLM promotion. */
source=readText('evidence/safety27_clm_candidate.rexsrc')

/* Mask A selects the first and third register bytes, compared to two contiguous bytes. */
m=.IBM4361Machine~new(65536)
m~cpu~loadIPLPSW('0000000000000100')
m~cpu~setGpr(2,x2d('11223344')); m~cpu~setGpr(3,x2d('00000200'))
m~storage~storeHex(x2d('100'),'BD2A3010'); m~storage~storeHex(x2d('210'),'1133')
m~cpu~psw~setConditionCode(3)
call truth m~executor~installLiveMethod('OPBD',source),'install live CLM'
call truth m~executor~supportsInstruction('BD2A3010'),'BD advertised live'
call eq 'OK',m~executor~step,'mask A equal status'
call eq 0,m~cpu~psw~conditionCode,'mask A equal CC'
call eq x2d('104'),m~cpu~psw~instructionAddress,'mask A next IA'
call eq 1,m~cpu~instructionCount,'mask A instruction count'
call eq '1133',m~storage~fetchHex(x2d('210'),2),'CLM storage unchanged'
call eq x2d('11223344'),m~cpu~gpr(2),'CLM GPR unchanged'

/* First selected byte lower / higher decide CC and later selected bytes need not matter. */
lo=.IBM4361Machine~new(65536); lo~cpu~loadIPLPSW('0000000000000100'); lo~cpu~setGpr(2,x2d('1020FFFF')); lo~storage~storeHex(x2d('100'),'BD2C0200'); lo~storage~storeHex(x2d('200'),'1120'); call truth lo~executor~installLiveMethod('OPBD',source),'install low'; call eq 'OK',lo~executor~step,'low status'; call eq 1,lo~cpu~psw~conditionCode,'low CC1'
hi=.IBM4361Machine~new(65536); hi~cpu~loadIPLPSW('0000000000000100'); hi~cpu~setGpr(2,x2d('12200000')); hi~storage~storeHex(x2d('100'),'BD2C0200'); hi~storage~storeHex(x2d('200'),'1120'); call truth hi~executor~installLiveMethod('OPBD',source),'install high'; call eq 'OK',hi~executor~step,'high status'; call eq 2,hi~cpu~psw~conditionCode,'high CC2'

/* Mask 1 selects only the rightmost byte of the GPR. */
r=.IBM4361Machine~new(65536); r~cpu~loadIPLPSW('0000000000000100'); r~cpu~setGpr(2,x2d('AABBCC44')); r~storage~storeHex(x2d('100'),'BD210300'); r~storage~storeHex(x2d('300'),'44'); call truth r~executor~installLiveMethod('OPBD',source),'install right byte'; call eq 'OK',r~executor~step,'mask1 status'; call eq 0,r~cpu~psw~conditionCode,'mask1 right byte'

/* Zero mask forces CC0 and performs the architecturally required one-byte access. */
z=.IBM4361Machine~new(65536); z~cpu~loadIPLPSW('0000000000000100'); z~cpu~setGpr(2,x2d('FFFFFFFF')); z~cpu~psw~setConditionCode(2); z~storage~storeHex(x2d('100'),'BD200123'); z~storage~storeHex(x2d('123'),'00'); call truth z~executor~installLiveMethod('OPBD',source),'install zero mask'; call eq 'OK',z~executor~step,'zero mask status'; call eq 0,z~cpu~psw~conditionCode,'zero mask CC0'

/* Contiguous storage comparison wraps at the 24-bit address boundary. */
w=.IBM4361Machine~new(16777216); w~cpu~loadIPLPSW('0000000000000100'); w~cpu~setGpr(2,x2d('11220000')); w~cpu~setGpr(3,x2d('00FFFFFE')); w~storage~storeHex(x2d('100'),'BD2C3001'); w~storage~storeHex(x2d('FFFFFF'),'11'); w~storage~storeHex(0,'22'); call truth w~executor~installLiveMethod('OPBD',source),'install wrap'; call eq 'OK',w~executor~step,'wrap status'; call eq 0,w~cpu~psw~conditionCode,'wrap CC0'

say 'PASS test_cpu_clm_live_trial'
exit 0
readText: procedure
  use arg path
  text=''
  do while lines(path)>0; text=text||linein(path)||';'; end
  call lineout path
  return text
eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
truth: procedure
  use arg actual,label
  if \actual then do; say 'FAIL' label; exit 1; end
return
::requires 'IBM4361.cls'

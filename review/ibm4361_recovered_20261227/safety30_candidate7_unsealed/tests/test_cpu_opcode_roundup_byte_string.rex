/* Safety28 opcode roundup: TS/XI/STCM/ICM/MVZ/TR/TRT and overlap repairs. */
numeric digits 30

/* TS tests old MSB then writes FF. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'93000300'); m~storage~storeHex(x2d('300'),'7E'); call eq 'OK',m~executor~step,'TS zero-bit status'; call eq 0,m~cpu~psw~conditionCode,'TS CC0'; call eq 'FF',m~storage~fetchHex(x2d('300'),1),'TS FF store'
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'93000300'); m~storage~storeHex(x2d('300'),'80'); call eq 'OK',m~executor~step,'TS one-bit status'; call eq 1,m~cpu~psw~conditionCode,'TS CC1'

/* XI. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'97FF0300'); m~storage~storeHex(x2d('300'),'AA'); call eq 'OK',m~executor~step,'XI status'; call eq '55',m~storage~fetchHex(x2d('300'),1),'XI result'; call eq 1,m~cpu~psw~conditionCode,'XI nonzero CC'

/* STCM mask A stores register bytes 1 and 3 contiguously. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(1,x2d('11223344')); m~storage~storeHex(x2d('100'),'BE1A0300'); m~storage~storeHex(x2d('300'),'0000'); call eq 'OK',m~executor~step,'STCM status'; call eq '1133',m~storage~fetchHex(x2d('300'),2),'STCM selected bytes'

/* ICM mask A inserts two contiguous storage bytes and CC comes from inserted field. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(1,x2d('11223344')); m~storage~storeHex(x2d('100'),'BF1A0300'); m~storage~storeHex(x2d('300'),'AABB'); call eq 'OK',m~executor~step,'ICM status'; call eq 'AA22BB44',d2x(m~cpu~gpr(1),8),'ICM result'; call eq 1,m~cpu~psw~conditionCode,'ICM CC first inserted bit'

/* MVZ copies source zone nibble, preserving destination numeric nibble. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'D30102000300'); m~storage~storeHex(x2d('200'),'1234'); m~storage~storeHex(x2d('300'),'ABCD'); call eq 'OK',m~executor~step,'MVZ status'; call eq 'A2C4',m~storage~fetchHex(x2d('200'),2),'MVZ result'

/* TR. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'DC0202000400'); m~storage~storeHex(x2d('200'),'010203'); m~storage~storeHex(x2d('401'),'A1A2A3'); call eq 'OK',m~executor~step,'TR status'; call eq 'A1A2A3',m~storage~fetchHex(x2d('200'),3),'TR result'

/* TRT: second argument matches; preserve high byte of R1 and high 24 bits of R2. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~cpu~setGpr(1,x2d('AA000000')); m~cpu~setGpr(2,x2d('12345600')); m~storage~storeHex(x2d('100'),'DD0202000400'); m~storage~storeHex(x2d('200'),'010203'); m~storage~storeHex(x2d('402'),'7F'); call eq 'OK',m~executor~step,'TRT status'; call eq 'AA000201',d2x(m~cpu~gpr(1),8),'TRT R1 address'; call eq '1234567F',d2x(m~cpu~gpr(2),8),'TRT R2 function'; call eq 1,m~cpu~psw~conditionCode,'TRT CC1'

/* MVC overlap must be destructive left-to-right. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'D20303010300'); m~storage~storeHex(x2d('300'),'0102030405'); call eq 'OK',m~executor~step,'MVC overlap status'; call eq '0101010101',m~storage~fetchHex(x2d('300'),5),'MVC destructive overlap'

say 'PASS test_cpu_opcode_roundup_byte_string'
exit 0

eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM4361.cls'

numeric digits 30
/* Safety28 Chapter-7 roundup: MVCL, CLCL, CS, CDS. */

/* MVCL: copy source then pad to destination length. */
m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100')
m~storage~storeHex(x2d('100'),'0E02'); m~storage~storeHex(x2d('400'),'112233')
m~cpu~setGpr(0,x2d('00000300')); m~cpu~setGpr(1,x2d('AA000005'))
m~cpu~setGpr(2,x2d('00000400')); m~cpu~setGpr(3,x2d('EE000003'))
call eq 'OK',m~executor~step,'MVCL status'; call eq '112233EEEE',m~storage~fetchHex(x2d('300'),5),'MVCL data/pad'
call eq 2,m~cpu~psw~conditionCode,'MVCL len-high CC'; call eq '00000305',d2x(m~cpu~gpr(0),8),'MVCL dest end'
call eq 'AA000000',d2x(m~cpu~gpr(1),8),'MVCL dest remaining'; call eq '00000403',d2x(m~cpu~gpr(2),8),'MVCL source end'
call eq 'EE000000',d2x(m~cpu~gpr(3),8),'MVCL source remaining/pad'

/* MVCL destructive overlap suppresses movement and sets CC3. */
o=.IBM4361Machine~new(65536); o~cpu~loadIPLPSW('0000000000000100'); o~storage~storeHex(x2d('100'),'0E02'); o~storage~storeHex(x2d('400'),'010203040506')
o~cpu~setGpr(0,x2d('AB000402')); o~cpu~setGpr(1,x2d('11000004')); o~cpu~setGpr(2,x2d('CD000400')); o~cpu~setGpr(3,x2d('77000004'))
call eq 'OK',o~executor~step,'MVCL destructive status'; call eq 3,o~cpu~psw~conditionCode,'MVCL destructive CC3'; call eq '010203040506',o~storage~fetchHex(x2d('400'),6),'MVCL destructive no move'
call eq '00000402',d2x(o~cpu~gpr(0),8),'MVCL destructive clears address high'; call eq '00000400',d2x(o~cpu~gpr(2),8),'MVCL destructive source address high'
call eq '11000004',d2x(o~cpu~gpr(1),8),'MVCL destructive dest length unchanged'; call eq '77000004',d2x(o~cpu~gpr(3),8),'MVCL destructive source length unchanged'

/* CLCL: first unequal byte remains current in both pairs. */
c=.IBM4361Machine~new(65536); c~cpu~loadIPLPSW('0000000000000100'); c~storage~storeHex(x2d('100'),'0F02'); c~storage~storeHex(x2d('500'),'41424358'); c~storage~storeHex(x2d('600'),'41424359')
c~cpu~setGpr(0,x2d('00000500')); c~cpu~setGpr(1,x2d('AA000004')); c~cpu~setGpr(2,x2d('00000600')); c~cpu~setGpr(3,x2d('20000004'))
call eq 'OK',c~executor~step,'CLCL unequal status'; call eq 1,c~cpu~psw~conditionCode,'CLCL unequal CC1'; call eq '00000503',d2x(c~cpu~gpr(0),8),'CLCL first mismatch addr1'; call eq 'AA000001',d2x(c~cpu~gpr(1),8),'CLCL remain1'; call eq '00000603',d2x(c~cpu~gpr(2),8),'CLCL first mismatch addr2'; call eq '20000001',d2x(c~cpu~gpr(3),8),'CLCL remain2'

/* CLCL padding participates once operand 1 is exhausted. */
p=.IBM4361Machine~new(65536); p~cpu~loadIPLPSW('0000000000000100'); p~storage~storeHex(x2d('100'),'0F02'); p~storage~storeHex(x2d('700'),'4142'); p~storage~storeHex(x2d('800'),'41425A')
p~cpu~setGpr(0,x2d('00000700')); p~cpu~setGpr(1,x2d('00000002')); p~cpu~setGpr(2,x2d('00000800')); p~cpu~setGpr(3,x2d('20000003'))
call eq 'OK',p~executor~step,'CLCL pad status'; call eq 1,p~cpu~psw~conditionCode,'CLCL pad low'; call eq '00000702',d2x(p~cpu~gpr(0),8),'CLCL exhausted addr'; call eq '00000000',d2x(p~cpu~gpr(1),8),'CLCL exhausted len'; call eq '00000802',d2x(p~cpu~gpr(2),8),'CLCL long current'; call eq '20000001',d2x(p~cpu~gpr(3),8),'CLCL long remainder'

/* CS equal then unequal. */
s=.IBM4361Machine~new(65536); s~cpu~loadIPLPSW('0000000000000100'); s~storage~storeHex(x2d('100'),'BA130300'); s~storage~storeHex(x2d('300'),'11223344'); s~cpu~setGpr(1,x2d('11223344')); s~cpu~setGpr(3,x2d('AABBCCDD'))
call eq 'OK',s~executor~step,'CS equal status'; call eq 0,s~cpu~psw~conditionCode,'CS equal CC0'; call eq 'AABBCCDD',s~storage~fetchHex(x2d('300'),4),'CS replacement'
s~cpu~loadIPLPSW('0000000000000100'); s~storage~storeHex(x2d('300'),'01020304'); s~cpu~setGpr(1,x2d('DEADBEEF')); s~cpu~setGpr(3,x2d('99999999'))
call eq 'OK',s~executor~step,'CS unequal status'; call eq 1,s~cpu~psw~conditionCode,'CS unequal CC1'; call eq '01020304',d2x(s~cpu~gpr(1),8),'CS loads compare reg'; call eq '01020304',s~storage~fetchHex(x2d('300'),4),'CS unequal storage unchanged'

/* CDS equal then unequal. */
d=.IBM4361Machine~new(65536); d~cpu~loadIPLPSW('0000000000000100'); d~storage~storeHex(x2d('100'),'BB240308'); d~storage~storeHex(x2d('308'),'1111111122222222'); d~cpu~setGpr(2,x2d('11111111')); d~cpu~setGpr(3,x2d('22222222')); d~cpu~setGpr(4,x2d('A0A0A0A0')); d~cpu~setGpr(5,x2d('B0B0B0B0'))
call eq 'OK',d~executor~step,'CDS equal status'; call eq 0,d~cpu~psw~conditionCode,'CDS equal CC0'; call eq 'A0A0A0A0B0B0B0B0',d~storage~fetchHex(x2d('308'),8),'CDS replacement'
d~cpu~loadIPLPSW('0000000000000100'); d~storage~storeHex(x2d('308'),'0102030405060708'); d~cpu~setGpr(2,0); d~cpu~setGpr(3,0)
call eq 'OK',d~executor~step,'CDS unequal status'; call eq 1,d~cpu~psw~conditionCode,'CDS unequal CC1'; call eq '01020304',d2x(d~cpu~gpr(2),8),'CDS load high'; call eq '05060708',d2x(d~cpu~gpr(3),8),'CDS load low'

say 'PASS test_cpu_opcode_roundup_long_atomic'
exit 0
eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM4361.cls'

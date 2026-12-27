numeric digits 30
/* Safety28 roundup specification preflight for the newly completed Chapter-7 pairs/atomics. */

/* MVCL requires both R fields even. */
m=.IBM4361Machine~new(65536); call prep m,'0E12'; m~cpu~setGpr(1,x2d('11111111'))
call eq 'OK',m~executor~step,'MVCL odd R1 interrupt status'; call eq x2d('200'),m~cpu~psw~instructionAddress,'MVCL odd R1 new PSW'; call eq '11111111',d2x(m~cpu~gpr(1),8),'MVCL odd R1 no execute'

/* CLCL requires both R fields even. */
c=.IBM4361Machine~new(65536); call prep c,'0E03'; c~storage~storeHex(x2d('100'),'0F03'); c~cpu~setGpr(0,x2d('00000300')); c~cpu~setGpr(1,1); c~cpu~setGpr(3,x2d('DE000001'))
call eq 'OK',c~executor~step,'CLCL odd R2 interrupt status'; call eq x2d('200'),c~cpu~psw~instructionAddress,'CLCL odd R2 new PSW'; call eq 'DE000001',d2x(c~cpu~gpr(3),8),'CLCL odd R2 no execute'

/* CS storage operand must be word aligned. */
s=.IBM4361Machine~new(65536); call prep s,'BA130301'; s~cpu~setGpr(1,x2d('12345678')); s~cpu~setGpr(3,x2d('ABCDEF01')); s~storage~storeHex(x2d('301'),'12345678')
call eq 'OK',s~executor~step,'CS unaligned interrupt status'; call eq x2d('200'),s~cpu~psw~instructionAddress,'CS unaligned new PSW'; call eq '12345678',s~storage~fetchHex(x2d('301'),4),'CS unaligned no store'

/* CDS requires even pairs and an 8-byte-aligned storage doubleword. */
d=.IBM4361Machine~new(65536); call prep d,'BB240304'; d~storage~storeHex(x2d('304'),'1111111122222222'); d~cpu~setGpr(2,x2d('11111111')); d~cpu~setGpr(3,x2d('22222222')); d~cpu~setGpr(4,x2d('AAAAAAAA')); d~cpu~setGpr(5,x2d('BBBBBBBB'))
call eq 'OK',d~executor~step,'CDS unaligned interrupt status'; call eq x2d('200'),d~cpu~psw~instructionAddress,'CDS unaligned new PSW'; call eq '1111111122222222',d~storage~fetchHex(x2d('304'),8),'CDS unaligned no store'

r=.IBM4361Machine~new(65536); call prep r,'BB340308'; r~storage~storeHex(x2d('308'),'0102030405060708'); r~cpu~setGpr(3,x2d('01020304')); r~cpu~setGpr(4,x2d('05060708'))
call eq 'OK',r~executor~step,'CDS odd R1 interrupt status'; call eq x2d('200'),r~cpu~psw~instructionAddress,'CDS odd R1 new PSW'; call eq '0102030405060708',r~storage~fetchHex(x2d('308'),8),'CDS odd R1 no store'

say 'PASS test_cpu_opcode_roundup_specification'
exit 0
prep: procedure
  use arg m,inst
  m~cpu~loadIPLPSW('0004000000000100')
  m~storage~storeHex(x2d('100'),inst)
  m~storage~storeHex(x2d('68'),'0004000000000200')
  m~storage~storeHex(x2d('28'),'0000000000000000')
return
eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM4361.cls'

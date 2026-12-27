numeric digits 30
/* Safety29: architectural SSK/ISK/RRB storage-key plumbing. */

/* SSK selects a 2K real block from R2 bits 8-20 and key bits 24-30 of R1. */
m=.IBM4361Machine~new(65536)
m~cpu~loadIPLPSW('0004000000000100')
m~cpu~setGpr(1,x2d('123456A7'))
m~cpu~setGpr(2,x2d('AB001800'))
m~storage~storeHex(x2d('100'),'0812')
call eq 'OK',m~executor~step,'SSK status'
call eq x2d('A6'),m~storage~storageKeyRaw(x2d('1800')),'SSK raw key FE mask'

/* ISK in BC mode exposes ACC+F, zeros R/C/unused, and preserves high 24. */
m~cpu~loadIPLPSW('0004000000000102')
m~cpu~setGpr(3,x2d('CAFEBE5A'))
m~storage~storeHex(x2d('102'),'0932')
call eq 'OK',m~executor~step,'ISK status'
call eq 'CAFEBEA0',d2x(m~cpu~gpr(3),8),'ISK BC result'

/* RRB reports pre-clear R/C and clears only R. */
m~cpu~loadIPLPSW('0004000000000104')
m~cpu~setGpr(4,x2d('00001000'))
m~storage~storeHex(x2d('104'),'B2134800')
call eq 'OK',m~executor~step,'RRB status'
call eq 3,m~cpu~psw~conditionCode,'RRB pre-clear R1 C1'
call eq x2d('A2'),m~storage~storageKeyRaw(x2d('1800')),'RRB clears R only'

/* R2 low nibble nonzero is a specification exception before SSK/ISK mutation. */
s=.IBM4361Machine~new(65536); call prepSpec s,'0812'
s~cpu~setGpr(1,x2d('000000A6')); s~cpu~setGpr(2,x2d('00001801')); s~storage~setStorageKeyRaw(x2d('1800'),x2d('12'))
call eq 'OK',s~executor~step,'SSK specification interrupt status'
call eq x2d('200'),s~cpu~psw~instructionAddress,'SSK spec new PSW'
call eq x2d('12'),s~storage~storageKeyRaw(x2d('1800')),'SSK spec no key mutation'
call eq '0004000640000102',s~storage~fetchHex(x2d('28'),8),'SSK specification old PSW'

/* Alignment preflight suppresses B2 storage before the instruction body. */
a=.IBM4361Machine~new(65536); call prepSpec a,'B2020301'
a~storage~storeHex(x2d('301'),'A5A5A5A5A5A5A5A5')
call eq 'OK',a~executor~step,'STIDP unaligned specification status'
call eq x2d('200'),a~cpu~psw~instructionAddress,'STIDP spec new PSW'
call eq 'A5A5A5A5A5A5A5A5',a~storage~fetchHex(x2d('301'),8),'STIDP spec no store'
call eq '0004000680000104',a~storage~fetchHex(x2d('28'),8),'STIDP specification old PSW'

say 'PASS test_cpu_control_roundup_storage_keys'
exit 0

prepSpec: procedure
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

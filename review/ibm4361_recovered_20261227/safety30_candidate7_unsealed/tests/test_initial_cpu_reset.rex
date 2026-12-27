numeric digits 30
/* Safety30 candidate5-reset: S/370 initial CPU reset values used by LOAD/IPL. */

/* Direct CPU initial reset contract. */
m=.IBM4361Machine~new(65536)
m~cpu~setCr(0,x2d('11111111'))
m~cpu~setCr(2,x2d('22222222'))
m~cpu~setCr(14,x2d('33333333'))
m~cpu~setCr(15,x2d('44444444'))
m~cpu~setGpr(0,x2d('DEADBEEF'))
m~cpu~resetForIPL
call eq '000000E0',d2x(m~cpu~cr(0),8),'initial reset CR0'
call eq 'FFFFFFFF',d2x(m~cpu~cr(2),8),'initial reset CR2'
call eq 'C2000000',d2x(m~cpu~cr(14),8),'initial reset CR14'
call eq '00000200',d2x(m~cpu~cr(15),8),'initial reset CR15'
call eq '00000000',d2x(m~cpu~cr(1),8),'unassigned reset CR1 remains zero'
call eq '00000000',d2x(m~cpu~cr(13),8),'unassigned reset CR13 remains zero'
call eq '00000000',d2x(m~cpu~gpr(0),8),'initial reset clears GPR0'
call eq '0000000000000000',m~cpu~psw~rawHex,'initial reset clears current PSW'
call eq 1,m~cpu~stopped,'initial reset leaves CPU stopped'

/* Real machine IPL entry must perform the same initial reset before the first
 * implied IPL CCW.  The test only begins IPL; no guest PSW has yet been loaded. */
i=.IBM4361Machine~new(65536)
i~powerOn
first='000000000000000000000000000000000000000000000000'
dev=.IBM370IPLMemoryDevice~new(x2d('350'),.array~of(first),'IPL-RESET-PROBE','fixture')
i~attachDevice(dev)
i~cpu~setCr(0,0); i~cpu~setCr(2,0); i~cpu~setCr(14,0); i~cpu~setCr(15,0)
i~beginInitialProgramLoad(x2d('350'))
call eq '000000E0',d2x(i~cpu~cr(0),8),'IPL entry CR0'
call eq 'FFFFFFFF',d2x(i~cpu~cr(2),8),'IPL entry CR2'
call eq 'C2000000',d2x(i~cpu~cr(14),8),'IPL entry CR14'
call eq '00000200',d2x(i~cpu~cr(15),8),'IPL entry CR15'

say 'PASS test_initial_cpu_reset'
exit 0

eq: procedure
  use arg expected,actual,label
  if expected \== actual then do
    say 'FAIL' label 'expected='expected 'actual='actual
    exit 1
  end
return
::requires 'IBM4361.cls'

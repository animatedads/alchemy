numeric digits 30
/* Safety29: deterministic Chapter-10 register/system-mask control subset. */

/* LCTL wraps CR15 -> CR0 and STCTL stores the same architectural sequence. */
m=.IBM4361Machine~new(65536)
m~cpu~loadIPLPSW('0004000000000100')
m~storage~storeHex(x2d('100'),'B7E00300')
m~storage~storeHex(x2d('300'),'111111112222222233333333')
call eq 'OK',m~executor~step,'LCTL status'
call eq '11111111',d2x(m~cpu~cr(14),8),'LCTL CR14'
call eq '22222222',d2x(m~cpu~cr(15),8),'LCTL CR15'
call eq '33333333',d2x(m~cpu~cr(0),8),'LCTL wraps CR0'
m~cpu~loadIPLPSW('0004000000000104')
m~storage~storeHex(x2d('104'),'B6E00320')
call eq 'OK',m~executor~step,'STCTL status'
call eq '111111112222222233333333',m~storage~fetchHex(x2d('320'),12),'STCTL wrapped store'

/* SPKA takes the access key from EA bits 24-27; IPK returns it in GPR2. */
k=.IBM4361Machine~new(65536)
k~cpu~loadIPLPSW('0004000000000100')
k~storage~storeHex(x2d('100'),'B20A03A0')
call eq 'OK',k~executor~step,'SPKA status'
call eq 10,k~cpu~psw~pswKey,'SPKA key A'
k~cpu~setGpr(2,x2d('123456FF'))
k~storage~storeHex(x2d('104'),'B20B0000')
call eq 'OK',k~executor~step,'IPK status'
call eq '123456A0',d2x(k~cpu~gpr(2),8),'IPK preserves high 24 and inserts key'

/* STNSM/STOSM first store the old mask and then change the PSW mask. */
n=.IBM4361Machine~new(65536)
n~cpu~loadIPLPSW('0004000000000100'); n~cpu~psw~setSystemMask(x2d('AA'))
n~storage~storeHex(x2d('100'),'AC0F0300')
call eq 'OK',n~executor~step,'STNSM status'
call eq 'AA',n~storage~fetchHex(x2d('300'),1),'STNSM old mask store'
call eq x2d('0A'),n~cpu~psw~systemMask,'STNSM AND result'
n~storage~storeHex(x2d('104'),'ADF00301')
call eq 'OK',n~executor~step,'STOSM status'
call eq '0A',n~storage~fetchHex(x2d('301'),1),'STOSM old mask store'
call eq x2d('FA'),n~cpu~psw~systemMask,'STOSM OR result'

say 'PASS test_cpu_control_roundup_registers'
exit 0

eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM4361.cls'

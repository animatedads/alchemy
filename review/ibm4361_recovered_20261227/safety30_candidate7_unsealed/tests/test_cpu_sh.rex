/* Safety25: permanent System/370 SH / Subtract Halfword semantics. */
numeric digits 30
m=.IBM4361Machine~new(131072)
m~powerOn
call one '0000000A','0009','00000001',2
call one '00000009','0009','00000000',0
call one '00000008','0009','FFFFFFFF',1
call one '7FFFFFFF','FFFF','80000000',3
call one '80000000','0001','7FFFFFFF',3

/* Masked fixed-point overflow remains deliberately fail-closed. */
m~cpu~loadIPLPSW('0000000000000100')
m~cpu~psw~setProgramMask(8)
m~storage~storeHex(x2d('100'),'4B100300')
m~storage~storeHex(x2d('300'),'FFFF')
m~cpu~setGpr(1,x2d('7FFFFFFF'))
signal on syntax name masked
st=m~executor~step
signal off syntax
say 'FAIL masked SH overflow unexpectedly returned' st
exit 1
masked:
signal off syntax
call eq x2d('7FFFFFFF'),m~cpu~gpr(1),'masked overflow R1 preserved'
call eq x2d('100'),m~cpu~psw~instructionAddress,'masked overflow IA preserved'
call eq 'FFFF',m~storage~fetchHex(x2d('300'),2),'masked overflow storage preserved'
say 'PASS test_cpu_sh'
exit 0

one: procedure expose m
  use arg a,b,expected,cc
  m~cpu~loadIPLPSW('0000000000000100')
  m~storage~storeHex(x2d('100'),'4B100300')
  m~storage~storeHex(x2d('300'),b)
  m~cpu~setGpr(1,x2d(a))
  st=m~executor~step
  if st\=='OK' | d2x(m~cpu~gpr(1),8)\==expected | m~cpu~psw~conditionCode\==cc | m~storage~fetchHex(x2d('300'),2)\==b then do
    say 'FAIL a='||a||' b='||b||' st='||st||' r1='||d2x(m~cpu~gpr(1),8)||' cc='||m~cpu~psw~conditionCode||' mem='||m~storage~fetchHex(x2d('300'),2)
    exit 1
  end
return
eq: procedure
  use arg expected,actual,label
  if expected\==actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM4361.cls'

/* Safety25: live SH candidate semantics using the same method body proved on MVT. */
numeric digits 30
m=.IBM4361Machine~new(131072)
m~powerOn
source="expose cpu storage; numeric digits 30; use strict arg i,ia,t=0; f=self~rxFields(i); ea=self~eaRX(f[2],f[3],f[4]); a=self~s32(cpu~gprFast(f[1])); b=self~s16(x2d(storage~fetchHex(ea,2))); exact=a-b; overflow=(exact>2147483647 | exact< -2147483648); if overflow & cpu~psw~programMask>=8 then raise syntax 40.900 array('SH fixed-point-overflow interruption path not yet implemented'); r=self~u32(exact); cpu~setGprFast(f[1],r); if overflow then cpu~psw~setConditionCode(3); else self~ccSigned(self~s32(r)); return ia+4"
call truth m~executor~installLiveMethod('OP4B',source),'install OP4B'
call one '0000000A','0009','00000001',2
call one '00000009','0009','00000000',0
call one '00000008','0009','FFFFFFFF',1
call one '7FFFFFFF','FFFF','80000000',3
say 'PASS test_cpu_sh_live_trial'
exit 0
one: procedure expose m
  use arg a,b,expected,cc
  m~cpu~loadIPLPSW('0000000000000100'); m~storage~storeHex(x2d('100'),'4B100300'); m~storage~storeHex(x2d('300'),b); m~cpu~setGpr(1,x2d(a))
  st=m~executor~step
  if st\=='OK' | d2x(m~cpu~gpr(1),8)\==expected | m~cpu~psw~conditionCode\==cc | m~storage~fetchHex(x2d('300'),2)\==b then do; say 'FAIL live SH'; exit 1; end
return
truth: procedure
  use arg x,label
  if \x then do; say 'FAIL' label; exit 1; end
return
::requires 'IBM4361.cls'

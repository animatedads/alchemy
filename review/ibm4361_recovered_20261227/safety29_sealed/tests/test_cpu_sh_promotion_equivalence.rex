/* Safety25: exact recorded MVT SH microstate, live candidate -> rewind -> permanent equivalence. */
numeric digits 30
storage=.IBM370JournaledStorage~new(16777216,2048,'SH-PROMOTION-RAM')
m=.IBM4361Machine~new(16777216,storage)
m~powerOn
call resetState
source="expose cpu storage; numeric digits 30; use strict arg i,ia,t=0; f=self~rxFields(i); ea=self~eaRX(f[2],f[3],f[4]); a=self~s32(cpu~gprFast(f[1])); b=self~s16(x2d(storage~fetchHex(ea,2))); exact=a-b; overflow=(exact>2147483647 | exact< -2147483648); if overflow & cpu~psw~programMask>=8 then raise syntax 40.900 array('SH fixed-point-overflow interruption path not yet implemented'); r=self~u32(exact); cpu~setGprFast(f[1],r); if overflow then cpu~psw~setConditionCode(3); else self~ccSigned(self~s32(r)); return ia+4"
call truth m~executor~installLiveMethod('OP4B',source),'install live SH'
session=.IBM4361JournalSession~new(m)
session~beginInstruction
st=m~executor~step
call eq 'OK',st,'live status'
liveR8=d2x(m~cpu~gpr(8),8); liveCC=m~cpu~psw~conditionCode; liveIA=d2x(m~cpu~psw~instructionAddress,6); liveMem=m~storage~fetchHex(x2d('FFD044'),2); liveIC=m~cpu~instructionCount
session~abortInstruction
call eq '0000000A',d2x(m~cpu~gpr(8),8),'rewind R8'
call eq 'FFB5A8',d2x(m~cpu~psw~instructionAddress,6),'rewind IA'
call eq '0009',m~storage~fetchHex(x2d('FFD044'),2),'rewind operand'
session~beginInstruction
call truth m~executor~removeLiveMethod('OP4B'),'remove live SH'
m~cpu~setGpr(5,x2d('DEADBEEF')); m~storage~storeHex(x2d('1234'),'A55A')
session~abortInstruction
call eq '00000000',d2x(m~cpu~gpr(5),8),'withdrawal rewind GPR'
call eq '0000',m~storage~fetchHex(x2d('1234'),2),'withdrawal rewind RAM'
st=m~executor~step
call eq 'OK',st,'permanent status'
call eq liveR8,d2x(m~cpu~gpr(8),8),'R8 equivalence'
call eq liveCC,m~cpu~psw~conditionCode,'CC equivalence'
call eq liveIA,d2x(m~cpu~psw~instructionAddress,6),'IA equivalence'
call eq liveMem,m~storage~fetchHex(x2d('FFD044'),2),'storage equivalence'
call eq liveIC,m~cpu~instructionCount,'IC equivalence'
call eq '00000001',liveR8,'recorded MVT result'
call eq 2,liveCC,'recorded MVT cc'
call eq 'FFB5AC',liveIA,'recorded MVT next IA'
say 'PASS test_cpu_sh_promotion_equivalence'
exit 0
resetState: procedure expose m
  m~cpu~loadIPLPSW('00040000A0FFB5A8')
  m~storage~storeHex(x2d('FFB5A8'),'4B80D24B1684')
  m~cpu~setGpr(8,x2d('0000000A'))
  m~cpu~setGpr(13,x2d('FFCDF9'))
  m~storage~storeHex(x2d('FFD044'),'0009')
return
eq: procedure
  use arg expected,actual,label
  if expected\==actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
truth: procedure
  use arg x,label
  if \x then do; say 'FAIL' label; exit 1; end
return
::requires 'IBM4361Journal.cls'

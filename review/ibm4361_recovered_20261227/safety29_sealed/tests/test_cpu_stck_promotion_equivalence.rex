numeric digits 30
/* Safety26: same-state live candidate and permanent OPB2 must be identical. */
live=.IBM4361Machine~new(65536)
perm=.IBM4361Machine~new(65536)
do m over .array~of(live,perm)
  m~cpu~loadIPLPSW('0000000000000100')
  m~cpu~setGpr(11,x2d('00000200'))
  m~cpu~psw~setConditionCode(3)
  m~clock~setTodHex('000000009CB26000')
  m~storage~storeHex(x2d('100'),'B205B010')
end
source=readText('evidence/safety26_stck_candidate.rexsrc')
call truth live~executor~installLiveMethod('OPB2',source),'install live STCK candidate'
call eq 'OK',live~executor~step,'live STCK status'
call eq 'OK',perm~executor~step,'permanent STCK status'
call eq perm~cpu~psw~rawHex,live~cpu~psw~rawHex,'PSW equivalence'
call eq perm~cpu~instructionCount,live~cpu~instructionCount,'IC equivalence'
call eq perm~storage~fetchHex(x2d('210'),8),live~storage~fetchHex(x2d('210'),8),'stored TOD equivalence'
call eq perm~clock~todHex,live~clock~todHex,'clock equivalence'
call truth live~executor~removeLiveMethod('OPB2'),'remove live candidate'
say 'PASS test_cpu_stck_promotion_equivalence'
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

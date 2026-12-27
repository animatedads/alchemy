numeric digits 30
/* Safety27 live candidate and permanent OPBD must agree from identical state. */
live=.IBM4361Machine~new(16777216)
perm=.IBM4361Machine~new(16777216)
do m over .array~of(live,perm)
  m~cpu~loadIPLPSW('00040000A0007154')
  m~cpu~setGpr(2,x2d('00000002'))
  m~cpu~setGpr(3,x2d('00014070'))
  m~storage~storeHex(x2d('7154'),'BD213051')
  m~storage~storeHex(x2d('140C1'),'03')
  m~cpu~psw~setConditionCode(2)
end
source=readText('evidence/safety27_clm_candidate.rexsrc')
call truth live~executor~installLiveMethod('OPBD',source),'install live CLM candidate'
call eq 'OK',live~executor~step,'live CLM status'
call eq 'OK',perm~executor~step,'permanent CLM status'
call eq perm~cpu~psw~rawHex,live~cpu~psw~rawHex,'PSW equivalence'
call eq perm~cpu~instructionCount,live~cpu~instructionCount,'IC equivalence'
call eq perm~cpu~gpr(2),live~cpu~gpr(2),'GPR equivalence'
call eq perm~storage~fetchHex(x2d('140C1'),1),live~storage~fetchHex(x2d('140C1'),1),'storage equivalence'
call eq 1,perm~cpu~psw~conditionCode,'recorded MVT CC1'
call eq x2d('7158'),perm~cpu~psw~instructionAddress,'recorded MVT next IA'
call truth live~executor~removeLiveMethod('OPBD'),'remove live candidate'
say 'PASS test_cpu_clm_promotion_equivalence'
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

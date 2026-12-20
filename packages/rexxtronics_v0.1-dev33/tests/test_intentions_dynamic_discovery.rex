call RxFuncAdd 'SysLoadFuncs','RexxUtil','SysLoadFuncs'; call SysLoadFuncs
say 'TEST Rexx-tronics dynamic intention discovery'
ws=.RexxTronicsIntentionWorkspace~new
m1=.VoltageMeter~new('M1','10 V','10 Mohm')
ws~add('bench-meter',m1,'VOLTAGE_METER')
p=.RexxTronicsIntentionProvider~new(ws)
s1=p~discover
call assertEq 1,s1~find('READ','bench-meter')~items,'meter discovered'
proposal=p~propose('READ','bench-meter')
call assertTrue proposal\==.nil,'proposal exists'
call assertTrue proposal~target==m1,'native object preserved'
/* Same semantic request, changed live world: old target must vanish. */
ws~remove('bench-meter')
m2=.VoltageMeter~new('M2','10 V','10 Mohm')
ws~add('replacement-meter',m2,'VOLTAGE_METER')
call assertEq 0,p~discover~find('READ','bench-meter')~items,'removed meter absent next turn'
call assertEq 1,p~discover~find('READ','replacement-meter')~items,'new meter visible next turn'
call assertTrue \p~stillCurrent(proposal),'old proposal stale after discovery generation changes'
say 'PASS dynamic per-turn discovery / native object preservation / stale-plan rejection'
exit 0
assertEq: procedure
  use arg expected,actual,label
  if expected<>actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
  return
assertTrue: procedure
  use arg value,label
  if \value then do; say 'FAIL' label; exit 1; end
  return
::requires 'RexxTronicsIntentions.cls'
::requires 'RexxTronicsInstruments.cls'

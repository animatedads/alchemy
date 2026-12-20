say 'TEST Rexx-tronics object-preserving experiment plan'
ws=.RexxTronicsIntentionWorkspace~new
meter=.VoltageMeter~new('M1','10 V','10 Mohm')
load=.GuitarPassiveLoad~new('500 kohm','250 kohm','22 nF','470 pF','1 Mohm',1,1)
ws~add('output-meter',meter,'VOLTAGE_METER')
ws~add('guitar-controls',load,'GUITAR_PASSIVE_LOAD')
p=.RexxTronicsIntentionProvider~new(ws)
read=p~propose('READ','output-meter')
tone=p~propose('SET_TONE','guitar-controls',0.25)
plan=.RexxTronicsExperimentPlan~new(p)~add(read,'before')~add(tone,'tone-25')
call assertTrue plan~validate,'fresh experiment validates'
obs=plan~executeReady(.true)
call assertEq 1,obs~items,'READ captured once'
call assertTrue obs[1]~target==meter,'observation preserves native meter'
call assertNear 0.25,load~tonePosition,1e-12,'mutation executed through provider'

/* A complete experiment fails validation if live topology changes. */
read2=p~propose('READ','output-meter')
plan2=.RexxTronicsExperimentPlan~new(p)~add(read2,'stale')
ws~remove('output-meter')
call assertTrue \plan2~validate,'topology change invalidates complete plan'
say 'PASS experiment native objects / READY mutation / whole-plan stale guard'
exit 0
assertEq: procedure
  use arg expected,actual,label
  if expected<>actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
  return
assertTrue: procedure
  use arg value,label
  if \value then do; say 'FAIL' label; exit 1; end
  return
assertNear: procedure
  use arg expected,actual,tol,label
  if abs(expected-actual)>tol then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
  return
::requires 'RexxTronicsIntentions.cls'
::requires 'RexxTronicsInstruments.cls'
::requires 'RexxTronicsGuitar.cls'

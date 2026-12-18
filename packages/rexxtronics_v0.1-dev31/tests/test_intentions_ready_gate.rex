say 'TEST Rexx-tronics intention READY gate'
ws=.RexxTronicsIntentionWorkspace~new
load=.GuitarPassiveLoad~new('500 kohm','250 kohm','22 nF','470 pF','1 Mohm',1,1)
ws~add('guitar-controls',load,'GUITAR_PASSIVE_LOAD')
p=.RexxTronicsIntentionProvider~new(ws)
plan=p~propose('SET_TONE','guitar-controls',0.25)
call assertTrue plan\==.nil,'tone proposal exists'
call assertTrue plan~target==load,'proposal carries actual guitar load object'
call assertTrue plan~mutating,'tone proposal marked mutating'
/* Intention Service would supply READY after clarification/policy. */
p~executeReady(plan,.true)
call assertNear 0.25,load~tonePosition,1e-12,'READY mutation reaches live object'
say 'PASS READY-gated mutation / object-preserving plan'
exit 0
assertTrue: procedure
  use arg value,label
  if \value then do; say 'FAIL' label; exit 1; end
  return
assertNear: procedure
  use arg expected,actual,tol,label
  if abs(expected-actual)>tol then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
  return
::requires 'RexxTronicsIntentions.cls'
::requires 'RexxTronicsGuitar.cls'

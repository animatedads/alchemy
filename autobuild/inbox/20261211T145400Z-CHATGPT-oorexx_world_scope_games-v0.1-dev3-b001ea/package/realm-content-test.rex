/* Direct lifecycle callbacks only; not a WorldScope acceptance test. */
d = .RealmVillageDefinition~new('village-elder', 220, 60)
n = d~materialize
call check 'materialization does not activate', \n~active
call check 'dormant interaction refused', \n~interact('GREET')
n~activate('DISTANCE')
call check 'activation begins visit', n~active & n~visits = 1
n~activate('EARSHOT')
call check 'duplicate activation idempotent', n~visits = 1
call check 'greeting accepted', n~interact('GREET') & n~greeted
call check 'quest consequence recorded', n~interact('DELIVER') & n~questDone
n~suspend('DEPARTURE')
call check 'suspension refuses interaction', \n~active & \n~interact('DELIVER')
saved = n~saveState
n = .nil
m = d~materialize(saved)
call check 'restored identity and inactive state', m~name = 'village-elder' & \m~active
call check 'restored quest consequence', m~questDone & m~greeted
m~activate('SIGHTLINE')
call check 'return counts second visit', m~visits = 2
call check 'dialogue reflects previous visit', m~dialogue = 'Thank you for restoring our village supplies.'
say 'PASS 11 content callback checks (not WorldScope qualification)'
exit 0
check: procedure
  use strict arg label, ok
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
::requires 'RealmContent.cls'

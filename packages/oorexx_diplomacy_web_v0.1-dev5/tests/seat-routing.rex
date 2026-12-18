/* Human task routing must use the human seat even when its owner sponsors a bot. */
n=0
powers=.array~of('AUS','ENG','FRA','GER','ITA','RUS','TUR')
game=.DiplomacyWebGame~new('G1','ALICE','Routing fixture','MIXED',powers)
call eq game~assign('ALICE','AUS','BOT','K1','OPENAI','fixture','sealed','P1','ref','AUTHOR'),'SEAT_SAVED'
call eq game~assign('ALICE','FRA','HUMAN','','','',''),'SEAT_SAVED'
do p over .array~of('ENG','GER','ITA','RUS','TUR')
  call eq game~assign(p,p,'HUMAN','','','',''),'SEAT_SAVED'
end
call eq game~powerFor('ALICE'),'FRA'
call eq game~powerFor('AUTHOR'),''
call eq game~powerFor('ENG'),'ENG'
call eq game~bindWorker(.RoutingWorker~new),.true
call eq game~start('ALICE'),'STARTED'
call eq game~project('ALICE')['role'],'PLAYER'
call eq game~project('ALICE')['power'],'FRA'
call eq game~project('ALICE')['task'],'TASK:ALICE'
call eq game~submitTask('ALICE','T1','hold'),'SUBMITTED:ALICE:T1:hold'
call eq game~submitTask('AUTHOR','T1','hold'),'TASK_DENIED'
say 'PASS' n 'human seat routing assertions'
exit 0
eq:
  use strict arg actual,expected
  n+=1
  if actual\==expected then do
    say 'FAIL' n actual 'expected' expected
    exit 1
  end
return
::class RoutingWorker
::method prepare
  return .true
::method makeTasks
  return .RoutingBroker~new
::method launch
  return
::class RoutingBroker
::method project
  use strict arg principal
  return 'TASK:'principal
::method submit
  use strict arg principal,id,raw
  return 'SUBMITTED:'principal':'id':'raw
::requires 'DiplomacyWeb.cls'

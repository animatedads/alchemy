call addpath
say 'TEST Rexx-tronics intention experiment uses shared StateOfNationController'
c=.Circuit~new
s=c~add(.DCVoltageSource~new('V1',5)); r=c~add(.Resistor~new('R1',1000)); cap=c~add(.Capacitor~new('C1',0.000001))
c~connect('N',.array~of(s~positive,r~pin('A'))); c~connect('MID',.array~of(r~pin('B'),cap~pin('A')))
c~connectGround(cap~pin('B')); c~connectGround(s~negative)
clock=.SimulationClock~new
solver=c~newTransientStepper(clock); solver~begin(.SimTime~fromMicroseconds(100))
part=.RexxTronicsJournalParticipant~new(solver,'electronics')
ctl=.StateOfNationController~new; ctl~register('electronics',part)
part~capture('initial'); base=ctl~checkpoint('base','SIMULATION_SAFE_POINT')

ws=.RexxTronicsIntentionWorkspace~new
ws~add('simulation-state',ctl,'STATE_OF_NATION_CONTROLLER')
ws~add('electrical-run',part,'JOURNALLED_TRANSIENT')
p=.RexxTronicsIntentionProvider~new(ws)
checkpoint=p~propose('CHECKPOINT','simulation-state','experiment-A')
call assertTrue checkpoint~target==ctl,'checkpoint proposal retains native controller'
plan=.RexxTronicsExperimentPlan~new(p)~add(checkpoint,'A')
obs=plan~executeReady(.true)
cp=obs[1]~value
call assertTrue cp~isA(.StateOfNationCheckpoint),'checkpoint observation retains native checkpoint'

interval=.RexxTronicsRunInterval~new(.SimTime~fromMilliseconds(1),.SimTime~fromMicroseconds(100))
run=p~propose('RUN','electrical-run',interval)
runPlan=.RexxTronicsExperimentPlan~new(p)~add(run,'run-A')
runObs=runPlan~executeReady(.true)
call assertTrue runObs[1]~target==part,'RUN retains journal participant'
advancedTime=solver~currentPs
call assertTrue advancedTime>0,'simulation advanced'
rewind=p~propose('REWIND','simulation-state',cp)
call assertTrue rewind~value==cp,'rewind proposal retains checkpoint object'
plan2=.RexxTronicsExperimentPlan~new(p)~add(rewind,'rewind-A')
obs2=plan2~executeReady(.true)
call assertTrue obs2[1]~value==cp,'rewind reports same native checkpoint'
call assertEq 0,solver~currentPs,'shared controller restored solver time'

runObs2=runPlan~executeReady(.true)
call assertEq advancedTime,solver~currentPs,'replay advances identical interval'

/* A topology generation change invalidates a journal plan before restore. */
rewind2=p~propose('REWIND','simulation-state',base)
plan3=.RexxTronicsExperimentPlan~new(p)~add(rewind2,'stale-rewind')
ws~add('dummy',.directory~new,'OBJECT')
call assertTrue \plan3~validate,'stale rewind plan rejected before mutation'
say 'PASS shared checkpoint / rewind native objects / stale guard'
exit 0
assertEq: procedure
  use arg e,a,label
  if e<>a then do; say 'FAIL' label 'expected='e 'actual='a; exit 1; end
  return
assertTrue: procedure
  use arg v,label
  if \v then do; say 'FAIL' label; exit 1; end
  return
addpath:
  here=directory(); dep=here||'/deps/oorexx_journal_pointed_state_v0.1/src'
  call value 'REXX_PATH',here||'/src:'||dep||':'||value('REXX_PATH',,'ENVIRONMENT'),'ENVIRONMENT'
  return
::requires 'RexxTronicsDC.cls'
::requires 'RexxTronicsElectrical.cls'
::requires 'RexxTronicsTime.cls'
::requires 'RexxTronicsJournal.cls'
::requires 'RexxTronicsIntentions.cls'
::requires 'JournalPointedState.cls'

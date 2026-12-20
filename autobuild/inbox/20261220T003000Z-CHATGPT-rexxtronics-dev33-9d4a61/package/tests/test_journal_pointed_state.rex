call addpath
c=.Circuit~new
s=c~add(.DCVoltageSource~new('V1',5));r=c~add(.Resistor~new('R1',1000));cap=c~add(.Capacitor~new('C1',0.000001))
c~connect('N',.array~of(s~positive,r~pin('A')));c~connect('MID',.array~of(r~pin('B'),cap~pin('A')));c~connectGround(cap~pin('B'));c~connectGround(s~negative)
clock=.SimulationClock~new
solver=c~newTransientStepper(clock)
solver~begin(.SimTime~fromMicroseconds(100))
part=.RexxTronicsJournalParticipant~new(solver,'electronics')
ctl=.StateOfNationController~new
ctl~register('electronics',part)
root=ctl~checkpoint('initial','SIMULATION_SAFE_POINT')

solver~advance(.SimTime~fromMilliseconds(1),.SimTime~fromMicroseconds(100))
part~capture('t1')
t1=ctl~checkpoint('t1','SIMULATION_SAFE_POINT')
t1time=solver~currentPs; t1v=cap~previousVoltage
solver~advance(.SimTime~fromMilliseconds(1),.SimTime~fromMicroseconds(100))
part~capture('t2')
t2=ctl~checkpoint('t2','SIMULATION_SAFE_POINT')
t2time=solver~currentPs; t2v=cap~previousVoltage

ctl~restore(t1)
call eq t1time,solver~currentPs,'controller restores electrical time'
call near t1v,cap~previousVoltage,1e-30,'controller restores capacitor history'

/* Re-execution from the same point must reproduce the same future. */
solver~advance(.SimTime~fromMilliseconds(1),.SimTime~fromMicroseconds(100))
part~capture('t2-branch')
call eq t2time,solver~currentPs,'branch reaches same time'
call near t2v,cap~previousVoltage,1e-30,'branch reproduces capacitor future'

/* The old future is retained and remains selectable. */
ctl~restore(t2)
call eq t2time,solver~currentPs,'old future retained'
call near t2v,cap~previousVoltage,1e-30,'old future state retained'

say 'REXXTRONICS JOURNAL POINTED STATE: OK time='solver~currentPs 'capacitorV='cap~previousVoltage
exit 0

eq: procedure
  parse arg e,a,label
  if e<>a then do; say 'FAIL' label 'expected='e 'actual='a; exit 1; end
  return
near: procedure
  parse arg e,a,tol,label
  if abs(e-a)>tol then do; say 'FAIL' label 'expected='e 'actual='a; exit 1; end
  return
addpath:
  here=directory()
  dep=here||'/deps/oorexx_journal_pointed_state_v0.1/src'
  call value 'REXX_PATH',here||'/src:'||dep||':'||value('REXX_PATH',,'ENVIRONMENT'),'ENVIRONMENT'
  return
::requires 'RexxTronicsDC.cls'
::requires 'RexxTronicsElectrical.cls'
::requires 'RexxTronicsTime.cls'
::requires 'RexxTronicsJournal.cls'
::requires 'JournalPointedState.cls'

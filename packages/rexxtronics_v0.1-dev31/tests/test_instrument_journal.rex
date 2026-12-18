call addpath
c=.Circuit~new
v=c~add(.DCVoltageSource~new('V1',5)); rs=c~add(.Resistor~new('RS',1000)); m=c~add(.VoltageMeter~new('M1','5 V',10000000,3,0.7))
c~connect('SRC',.array~of(v~positive,rs~pin('A'))); c~connect('OUT',.array~of(rs~pin('B'),m~pin('A'))); c~connectGround(v~negative); c~connectGround(m~pin('B'))
clock=.SimulationClock~new; solver=c~newTransientStepper(clock); solver~begin(.SimTime~fromMilliseconds(1))
solver~advance(.SimTime~fromMilliseconds(100),.SimTime~fromMilliseconds(1))
cp=solver~freeze; p1=m~movementPosition; vel1=m~movementVelocity; t1=solver~currentPs
solver~advance(.SimTime~fromMilliseconds(100),.SimTime~fromMilliseconds(1))
p2=m~movementPosition; vel2=m~movementVelocity
solver~restore(cp)
call near p1,m~movementPosition,1e-30,'restore needle position'
call near vel1,m~movementVelocity,1e-30,'restore needle velocity'
call eq t1,solver~currentPs,'restore meter simulation time'
solver~advance(.SimTime~fromMilliseconds(100),.SimTime~fromMilliseconds(1))
call near p2,m~movementPosition,1e-30,'replay needle position'
call near vel2,m~movementVelocity,1e-30,'replay needle velocity'
say 'INSTRUMENT JOURNAL CONTINUATION: OK position='m~movementPosition 'velocity='m~movementVelocity
exit 0
near: procedure
 parse arg e,a,tol,label
 if abs(e-a)>tol then do; say 'FAIL' label 'expected='e 'actual='a; exit 1; end
 return
eq: procedure
 parse arg e,a,label
 if e<>a then do; say 'FAIL' label 'expected='e 'actual='a; exit 1; end
 return
addpath:
 here=directory(); call value 'REXX_PATH',here||'/../src:'||value('REXX_PATH',,'ENVIRONMENT'),'ENVIRONMENT'; return
::requires 'RexxTronicsDC.cls'
::requires 'RexxTronicsElectrical.cls'
::requires 'RexxTronicsTime.cls'
::requires 'RexxTronicsFreeze.cls'
::requires 'RexxTronicsInstruments.cls'

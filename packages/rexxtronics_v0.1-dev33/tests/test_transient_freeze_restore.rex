numeric digits 50
c=.Circuit~new
s=c~add(.DCVoltageSource~new('V1',5));r=c~add(.Resistor~new('R1',1000));cap=c~add(.Capacitor~new('C1',0.000001))
c~connect('N',.array~of(s~positive,r~pin('A')));c~connect('MID',.array~of(r~pin('B'),cap~pin('A')));c~connectGround(cap~pin('B'));c~connectGround(s~negative)
clock=.SimulationClock~new;solver=c~newTransientStepper(clock)
solver~begin(.SimTime~fromMicroseconds(100));solver~advance(.SimTime~fromMilliseconds(1),.SimTime~fromMicroseconds(100))
cp=solver~freeze;frozenTime=solver~currentPs;frozenV=cap~previousVoltage
solver~advance(.SimTime~fromMilliseconds(1),.SimTime~fromMicroseconds(100));solver~restore(cp)
if solver~currentPs<>frozenTime | clock~nowPs<>frozenTime then exit 2
if cap~previousVoltage<>frozenV then exit 3
solver~advance(.SimTime~fromMilliseconds(1),.SimTime~fromMicroseconds(100));continuedV=cap~previousVoltage;continuedTime=solver~currentPs
solver~restore(cp);solver~advance(.SimTime~fromMilliseconds(1),.SimTime~fromMicroseconds(100))
if solver~currentPs<>continuedTime then exit 4
if cap~previousVoltage<>continuedV then exit 5
say 'REXXTRONICS FREEZE RESTORE: OK time='solver~currentPs 'capacitorV='cap~previousVoltage
::requires 'RexxTronicsDC.cls'
::requires 'RexxTronicsTime.cls'
::requires 'RexxTronicsFreeze.cls'

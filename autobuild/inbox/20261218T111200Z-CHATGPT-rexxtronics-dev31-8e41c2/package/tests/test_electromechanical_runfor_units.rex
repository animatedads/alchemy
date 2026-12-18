numeric digits 40
ctx=.Maths~defaultContext
world=.PhysicalWorld~new
zero=.MathVector3~new(0,0,0,ctx)
axis=.MathVector3~new(0,0,1,ctx)
body=.PhysicalBody~new('runfor-rotor',.SphereShape~new(.05),.PhysicalPose~identity(ctx))
world~addBody(body)
rotor=.RigidBodyState~new(body,.MechanicsMassProperties~new(1,.01,.01,.01))
mechanics=.MechanicsSolver~new(world,zero); mechanics~addBody(rotor)
t=.RotaryElectromechanicalTransducer~new('RUNFOR',rotor,.PhysicalPose~identity(ctx),axis,.Units~q(.05,.Units~newton*.Units~metre/.Units~ampere))
c=.Circuit~new
v=c~add(.DCVoltageSource~new('V1','3 V')); r=c~add(.Resistor~new('R','3 ohm')); e=c~add(.PhysicsBackEmfSource~new('E',t))
c~connectGround(v~negative); c~connectGround(e~negative); c~connect('VCC',.array~of(v~positive,r~pin('A'))); c~connect('M',.array~of(r~pin('B'),e~positive))
clock=.SimulationClock~new
coupler=.TransientElectromechanicalCoupler~new(c,mechanics,clock,'1 ms'); coupler~addBridge(.PhysicsElectromechanicalDriveBridge~new(e)); coupler~begin
coupler~runFor('5 ms')
if clock~now~milliseconds<>5 then do; say 'FAIL: electromechanical runFor clock' clock~now~milliseconds; exit 1; end
if abs(mechanics~time-.005)>'0.000000000001' then do; say 'FAIL: mechanics runFor time' mechanics~time; exit 1; end
if coupler~stepCount<>5 then do; say 'FAIL: electromechanical runFor step count' coupler~stepCount; exit 1; end
say 'REXX-TRONICS ELECTROMECHANICAL runFor TIME UNITS: OK'
say 'time ms:' clock~now~milliseconds 'steps:' coupler~stepCount
exit 0
::requires 'RexxTronicsElectromechanics.cls'

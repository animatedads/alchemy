numeric digits 40
water=.FluidMedium~water20C
tank=.RectangularTankGeometry2D~new(.Units~q(0.4,.Units~metre),.Units~q(0.3,.Units~metre),.Units~q(0.2,.Units~metre),8,8)
slosh=.RectangularTankSlosh2D~new(water,tank,.Units~q('0.012',.Units~cubicMetre))
probe=.PhysicsFreeSurfaceDepthProbe2D~new(slosh,4,4,'centre')
sensor=.LinearLiquidLevelTransducer~new('LEVEL','0 m','0.2 m','0 V','5 V')
c=.Circuit~new; c~add(sensor); load=c~add(.Resistor~new('LOAD','10 kohm'))
c~connect('LEVEL',.array~of(sensor~output,load~pin('A'))); c~connectGround(sensor~reference); c~connectGround(load~pin('B'))
clock=.SimulationClock~new
coupler=.FreeSurfaceElectricalCoupler2D~new(slosh,c,clock,'1 ms'); coupler~addBinding(.FreeSurfaceDepthSensorBinding~new(probe,sensor)); coupler~begin
coupler~runFor('3 ms')
if clock~now~milliseconds<>3 then do; say 'FAIL: free-surface runFor clock' clock~now~milliseconds; exit 1; end
if abs(slosh~time-.003)>'0.000000000001' then do; say 'FAIL: free-surface runFor Physics time' slosh~time; exit 1; end
if coupler~stepCount<>3 then do; say 'FAIL: free-surface runFor step count' coupler~stepCount; exit 1; end
say 'REXX-TRONICS FREE-SURFACE runFor TIME UNITS: OK'
say 'time ms:' clock~now~milliseconds 'steps:' coupler~stepCount
exit 0
::requires 'RexxTronicsFluids.cls'

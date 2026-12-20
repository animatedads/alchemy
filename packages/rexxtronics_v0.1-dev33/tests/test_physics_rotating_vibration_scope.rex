numeric digits 40
ctx=.Maths~defaultContext
axis=.MathVector3~new(1,0,0,ctx)
pi=4*RxCalcArcTan(1,40,'R')
omega=2*pi*50
k=omega*omega
mode=.RotatingVibrationMode~new('SHAFT-X',axis,1,k,0,'0.001',0)
system=.RotatingVibrationSystem~new(0)
system~addMode(mode)

c=.Circuit~new
pickup=c~add(.LinearVibrationVoltagePickup~new('VIB','1000 V/m','2.5 V'))
load=c~add(.Resistor~new('LOAD','100 kohm'))
c~connectGround(pickup~negative)
c~connectGround(load~pin('B'))
c~connect('SENSE',.array~of(pickup~positive,load~pin('A')))
clock=.SimulationClock~new
coupler=.RotatingVibrationElectricalCoupler~new(system,mode,pickup,c,clock,'0.1 ms')
coupler~begin
coupler~runFor('120 ms')

scope=.VirtualOscilloscope~new
trace=scope~acquireSignal(coupler~result~signal('SENSE'),'0 ms','120 ms','20 kHz')
hz=trace~measuredFrequency('2.5 V')
if hz==.nil then do; say 'FAIL: no vibration frequency measured'; exit 1; end
if abs(hz-50)>1 then do; say 'FAIL: vibration scope frequency' hz; exit 1; end
if trace~maxVoltage<3.45 | trace~minVoltage>1.55 then do; say 'FAIL: pickup excursion unexpected min/max' trace~minVoltage trace~maxVoltage; exit 1; end
if clock~now~milliseconds<>120 then do; say 'FAIL: shared vibration/electrical clock'; exit 1; end

say 'REXX-TRONICS PHYSICS ROTATING VIBRATION -> SCOPE: OK'
say 'Physics natural frequency Hz:' mode~naturalFrequency
say 'scope measured Hz:' hz
say 'scope min/max V:' trace~minVoltage trace~maxVoltage
say 'trace points:' coupler~result~pointCount
exit 0
::requires 'RexxTronicsVibration.cls'
::requires 'RexxTronicsDevices.cls'

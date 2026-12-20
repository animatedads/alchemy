numeric digits 50
profile = .HCLogicProfile~new(0.30, 0.70, '2 V', '50 Ohm', '50 Ohm', 1000000000000, 1000000000000, 8000)

c = .Circuit~new
vcc = c~add(.DCVoltageSource~new('VCCSRC', '5 V'))
a = c~add(.LogicLevelSource~new('A', 'LOW'))
b = c~add(.LogicLevelSource~new('B', 'LOW'))
u = c~add(.IC74HC00~new('U1', profile))
load1 = c~add(.Resistor~new('RL1', '1 kOhm'))
load2 = c~add(.Resistor~new('RL2', '10 kOhm'))
load3 = c~add(.Resistor~new('RL3', '10 kOhm'))
load4 = c~add(.Resistor~new('RL4', '10 kOhm'))
c~connectGround(vcc~negative); c~connectGround(a~negative); c~connectGround(b~negative); c~connectGround(u~groundPin)
c~connectGround(load1~pin('B')); c~connectGround(load2~pin('B')); c~connectGround(load3~pin('B')); c~connectGround(load4~pin('B'))
c~connect('VCC', .array~of(vcc~positive, u~vcc))
c~connect('A1', .array~of(a~positive, u~pin('1A'))); c~connect('B1', .array~of(b~positive, u~pin('1B')))
c~connect('Y1', .array~of(u~pin('1Y'), load1~pin('A')))
c~connectGround(u~pin('2A')); c~connectGround(u~pin('2B')); c~connectGround(u~pin('3A')); c~connectGround(u~pin('3B')); c~connectGround(u~pin('4A')); c~connectGround(u~pin('4B'))
c~connect('Y2', .array~of(u~pin('2Y'), load2~pin('A'))); c~connect('Y3', .array~of(u~pin('3Y'), load3~pin('A'))); c~connect('Y4', .array~of(u~pin('4Y'), load4~pin('A')))
if u~pin('1A')~number <> 1 | u~pin('1B')~number <> 2 | u~pin('1Y')~number <> 3 | u~pin('GND')~number <> 7 | u~pin('VCC')~number <> 14 then do; say 'FAIL: 74HC00 pinout'; exit 1; end
expected = .array~of('HIGH','HIGH','HIGH','LOW'); combA = .array~of('LOW','LOW','HIGH','HIGH'); combB = .array~of('LOW','HIGH','LOW','HIGH')
do i = 1 to 4
  a~setState(combA[i]); b~setState(combB[i]); s = c~solveDC
  if u~outputState(1) <> expected[i] then do; say 'FAIL: 74HC00 truth table' combA[i] combB[i] u~outputState(1) expected[i]; exit 1; end
end
a~low; b~low; s = c~solveDC; yHigh = s~voltage('Y1')
if yHigh >= 5 | yHigh <= 4.5 then do; say 'FAIL: finite HIGH drive' yHigh; exit 1; end
a~setVoltage('2.5 V'); b~high; s = c~solveDC
if u~outputState(1) <> 'UNDEFINED' then do; say 'FAIL: undefined input band' u~outputState(1); exit 1; end
vcc~setVoltage('0 V'); s = c~solveDC
if u~outputState(1) <> 'HIGH_Z' then do; say 'FAIL: unpowered package state' u~outputState(1); exit 1; end
if abs(s~voltage('Y1')) > 0.001 then do; say 'FAIL: unpowered output not released' s~voltage('Y1'); exit 1; end

cn = .Circuit~new
vn = cn~add(.DCVoltageSource~new('VCCSRC', '5 V')); an = cn~add(.LogicLevelSource~new('A', 'LOW')); bn = cn~add(.LogicLevelSource~new('B', 'LOW')); un = cn~add(.IC74HC02~new('U1', profile)); rn = .array~new(4)
do i=1 to 4; rn[i] = cn~add(.Resistor~new('RL' || i, '10 kOhm')); cn~connectGround(rn[i]~pin('B')); end
cn~connectGround(vn~negative); cn~connectGround(an~negative); cn~connectGround(bn~negative); cn~connectGround(un~groundPin); cn~connect('VCC', .array~of(vn~positive, un~vcc)); cn~connect('A1', .array~of(an~positive, un~pin('1A'))); cn~connect('B1', .array~of(bn~positive, un~pin('1B'))); cn~connect('Y1', .array~of(un~pin('1Y'), rn[1]~pin('A')))
cn~connectGround(un~pin('2A')); cn~connectGround(un~pin('2B')); cn~connectGround(un~pin('3A')); cn~connectGround(un~pin('3B')); cn~connectGround(un~pin('4A')); cn~connectGround(un~pin('4B')); cn~connect('Y2', .array~of(un~pin('2Y'), rn[2]~pin('A'))); cn~connect('Y3', .array~of(un~pin('3Y'), rn[3]~pin('A'))); cn~connect('Y4', .array~of(un~pin('4Y'), rn[4]~pin('A')))
if un~pin('1Y')~number <> 1 | un~pin('1A')~number <> 2 | un~pin('1B')~number <> 3 | un~pin('GND')~number <> 7 | un~pin('VCC')~number <> 14 then do; say 'FAIL: 74HC02 pinout'; exit 1; end
expectedNor = .array~of('HIGH','LOW','LOW','LOW')
do i = 1 to 4; an~setState(combA[i]); bn~setState(combB[i]); sn = cn~solveDC; if un~outputState(1) <> expectedNor[i] then do; say 'FAIL: 74HC02 truth table' combA[i] combB[i] un~outputState(1) expectedNor[i]; exit 1; end; end

ct = .Circuit~new
vt = ct~add(.DCVoltageSource~new('VCCSRC', '5 V')); at = ct~add(.LogicLevelSource~new('A', 'HIGH')); bt = ct~add(.LogicLevelSource~new('B', 'HIGH')); ut = ct~add(.IC74HC00~new('U1', profile)); loads = .array~new(4)
do i=1 to 4; loads[i] = ct~add(.Resistor~new('RL' || i, '1 kOhm')); ct~connectGround(loads[i]~pin('B')); end
ct~connectGround(vt~negative); ct~connectGround(at~negative); ct~connectGround(bt~negative); ct~connectGround(ut~groundPin); ct~connect('VCC', .array~of(vt~positive, ut~vcc)); ct~connect('A1', .array~of(at~positive, ut~pin('1A'))); ct~connect('B1', .array~of(bt~positive, ut~pin('1B'))); ct~connect('Y1', .array~of(ut~pin('1Y'), loads[1]~pin('A')))
ct~connectGround(ut~pin('2A')); ct~connectGround(ut~pin('2B')); ct~connectGround(ut~pin('3A')); ct~connectGround(ut~pin('3B')); ct~connectGround(ut~pin('4A')); ct~connectGround(ut~pin('4B')); ct~connect('Y2', .array~of(ut~pin('2Y'), loads[2]~pin('A'))); ct~connect('Y3', .array~of(ut~pin('3Y'), loads[3]~pin('A'))); ct~connect('Y4', .array~of(ut~pin('4Y'), loads[4]~pin('A')))
clock = .SimulationClock~new
clock~scheduleAt(.Units~q(100, .Units~nanosecond), at, 'setState', .array~of('LOW'), 'logic qualification input edge')
stepper = ct~newTransientStepper(clock); stepper~begin(.Units~q(50, .Units~nanosecond)); run = stepper~advance(.Units~q(150, .Units~nanosecond), .Units~q(50, .Units~nanosecond))
tr = ut~outputTransitions(1)
if tr~items <> 2 then do; say 'FAIL: propagation transition count' tr~items; exit 1; end
if tr[2]~timePs <> .RexxTronicsUnits~timePicoseconds(.Units~q(108, .Units~nanosecond)) then do; say 'FAIL: propagation timestamp' tr[2]~timePs; exit 1; end
if run~voltageAt('Y1', .Units~q(100, .Units~nanosecond)) > 0.1 then do; say 'FAIL: output changed before delay'; exit 1; end
if run~voltageAt('Y1', .Units~q(108, .Units~nanosecond)) < 4.5 then do; say 'FAIL: output not changed at exact delay' run~voltageAt('Y1', .Units~q(108, .Units~nanosecond)); exit 1; end
say 'REXX-TRONICS POWERED 74HC LOGIC: OK'
say '74HC00 loaded HIGH:' yHigh 'V'
say '74HC00 propagation edge ns:' tr[2]~timePs / .SimTime~PS_PER_NS
say 'transient point count:' run~points~items
exit 0
::requires 'RexxTronicsLogic.cls'

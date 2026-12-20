/* Powered NAND example: an input falls at 100 ns; the package's configured
 * 8 ns propagation delay moves the electrically loaded output at 108 ns. */
numeric digits 50
profile = .HCLogicProfile~new
c = .Circuit~new
vcc = c~add(.DCVoltageSource~new('VCCSRC', '5 V'))
a = c~add(.LogicLevelSource~new('A', 'HIGH'))
b = c~add(.LogicLevelSource~new('B', 'HIGH'))
u = c~add(.IC74HC00~new('U1', profile))
loads = .array~new(4)
do i=1 to 4
  loads[i] = c~add(.Resistor~new('RL' || i, '1 kOhm'))
  c~connectGround(loads[i]~pin('B'))
end
c~connectGround(vcc~negative); c~connectGround(a~negative); c~connectGround(b~negative); c~connectGround(u~groundPin)
c~connect('VCC', .array~of(vcc~positive, u~vcc))
c~connect('A1', .array~of(a~positive, u~pin('1A')))
c~connect('B1', .array~of(b~positive, u~pin('1B')))
c~connect('Y1', .array~of(u~pin('1Y'), loads[1]~pin('A')))
c~connectGround(u~pin('2A')); c~connectGround(u~pin('2B'))
c~connectGround(u~pin('3A')); c~connectGround(u~pin('3B'))
c~connectGround(u~pin('4A')); c~connectGround(u~pin('4B'))
c~connect('Y2', .array~of(u~pin('2Y'), loads[2]~pin('A')))
c~connect('Y3', .array~of(u~pin('3Y'), loads[3]~pin('A')))
c~connect('Y4', .array~of(u~pin('4Y'), loads[4]~pin('A')))
clock = .SimulationClock~new
clock~scheduleAt(.Units~q(100, .Units~nanosecond), a, 'setState', .array~of('LOW'), 'input edge')
stepper = c~newTransientStepper(clock)
stepper~begin(.Units~q(50, .Units~nanosecond))
run = stepper~advance(.Units~q(150, .Units~nanosecond), .Units~q(50, .Units~nanosecond))
tr = u~outputTransitions(1)
say 'Y1 at 100 ns:' run~voltageAt('Y1', .Units~q(100, .Units~nanosecond)) 'V'
say 'Y1 at 108 ns:' run~voltageAt('Y1', .Units~q(108, .Units~nanosecond)) 'V'
say 'logic transition:' tr[2]~previousState '->' tr[2]~newState 'at' tr[2]~timePs / .SimTime~PS_PER_NS 'ns'
::requires 'RexxTronicsLogic.cls'

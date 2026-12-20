call addpath
/* A real meter must load the circuit according to its input resistance. */
high=loadedVoltage(10000000)
low=loadedVoltage(1000)
call near 4.9995000499950005,high,1e-12,'10 MOhm meter barely loads 1 kOhm source'
call near 2.5,low,1e-12,'1 kOhm meter materially loads 1 kOhm source'
if high<=low then do; say 'FAIL higher impedance must disturb circuit less'; exit 1; end
say 'INSTRUMENT VOLTMETER LOADING: OK highZ='high 'lowZ='low
exit 0

loadedVoltage: procedure
  use arg meterOhms
  c=.Circuit~new
  v=c~add(.DCVoltageSource~new('V1',5)); rs=c~add(.Resistor~new('RS',1000)); m=c~add(.VoltageMeter~new('M1','5 V',meterOhms))
  c~connect('SRC',.array~of(v~positive,rs~pin('A')))
  c~connect('OUT',.array~of(rs~pin('B'),m~pin('A')))
  c~connectGround(v~negative); c~connectGround(m~pin('B'))
  sol=c~solveDC
  return sol~voltage(c~net('OUT'))
near: procedure
  parse arg e,a,tol,label
  if abs(e-a)>tol then do; say 'FAIL' label 'expected='e 'actual='a; exit 1; end
  return
addpath:
  here=directory(); call value 'REXX_PATH',here||'/../src:'||value('REXX_PATH',,'ENVIRONMENT'),'ENVIRONMENT'; return
::requires 'RexxTronicsDC.cls'
::requires 'RexxTronicsInstruments.cls'

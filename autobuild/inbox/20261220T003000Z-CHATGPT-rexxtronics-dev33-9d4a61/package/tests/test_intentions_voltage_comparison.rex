numeric digits 50
say 'TEST typed voltage comparison'
base=.Object~new
a=.RexxTronicsExperimentObservation~new('A',.nil,.Units~q(1,.Units~volt))
b=.RexxTronicsExperimentObservation~new('B',.nil,.Units~q(1250,.Units~millivolt))
ctx=.RexxTronicsMeasurementContext~new('meter-reading',0,1000,'sine-1','solver-1',base)
same=.RexxTronicsMeasurementContext~new('meter-reading',0,1000,'sine-1','solver-1',base)
r=.RexxTronicsVoltageComparator~compare(a,b,ctx,same)
if r~delta~in(.Units~volt)<>0.25 then call fail 'converted delta'
if r~reference\==a~value then call fail 'reference identity'
bad=.RexxTronicsMeasurementContext~new('meter-reading',0,1001,'sine-1','solver-1',base)
call rejected a,b,ctx,bad,'window'
bad=.RexxTronicsMeasurementContext~new('meter-reading',0,1000,'sine-2','solver-1',base)
call rejected a,b,ctx,bad,'excitation'
bad=.RexxTronicsMeasurementContext~new('meter-reading',0,1000,'sine-1','solver-2',base)
call rejected a,b,ctx,bad,'solver'
bad=.RexxTronicsMeasurementContext~new('meter-reading',0,1000,'sine-1','solver-1',.Object~new)
call rejected a,b,ctx,bad,'baseline identity'
bad=.RexxTronicsExperimentObservation~new('C',.nil,.Units~q(1,.Units~ampere))
call rejected a,bad,ctx,same,'dimension'
bad=.RexxTronicsExperimentObservation~new('D',.nil,1)
call rejected a,bad,ctx,same,'untyped'
tiny=.RexxTronicsExperimentObservation~new('tiny',.nil,.Units~q('1.0000000000000000001',.Units~volt))
precise=.RexxTronicsVoltageComparator~compare(a,tiny,ctx,same)
if precise~delta~in(.Units~volt)<>0.0000000000000000001 then call fail 'precision'
say 'PASS voltage comparison, precision and six rejection cases'
exit 0
rejected: procedure
  use arg a,b,c,d,label
  signal on syntax name caught
  result=.RexxTronicsVoltageComparator~compare(a,b,c,d)
  signal off syntax
  call fail 'accepted invalid 'label
caught:
  return
fail: procedure
  use arg label
  say 'FAIL' label
  exit 1
::requires 'RexxTronicsComparison.cls'

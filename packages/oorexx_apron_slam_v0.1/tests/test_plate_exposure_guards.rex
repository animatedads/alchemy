/* Deliberate negative cases: no source or plate content. */
n=0
call rejects '.ApronPlateExposureSampler~new~evaluate(.nil,.5,1000)','nil scene'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,-1,1000)','negative scene time'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,.5,-100)','negative exposure'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,.5,0)','zero exposure'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,.5,50000)','exposure beyond frame period'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,.0001,1000)','exposure starts before source'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,.5,1000,2)','too few samples'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,.5,1000,34)','too many samples'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,.5,1000,4)','even quadrature count'
call rejects '.ApronPlateExposureSampler~new~evaluate(scene,.5,1000,5.5)','noninteger sample count'
call rejects 'result~at(0)','slot index zero'
call rejects 'result~at(8)','slot index eight'
call rejects 'result~at(2.5)','slot index fractional'
say 'PASS Apron dev6 guarded negatives='n
exit 0
rejects: procedure expose n
  use strict arg command,label
  basis=.ApronRoadBasis~new(0,1,0,1,0,1)
  cam=.ApronRoadCamera~new(2560,1440,1000,1000,4,basis)
  road=.ApronRoadSection~new(6.4,0)
  box=.ApronRoadCarBox~new
  scene=.ApronRoadScene~new(cam,road,box,8,0,0)
  result=.ApronPlateExposureSampler~new~evaluate(scene,.5,1000)
  signal on syntax name caught
  interpret command
  signal off syntax
  say 'FAIL admitted:'label
  exit 1
caught:
  signal off syntax
  n+=1
  return
::requires '../src/ApronPlateExposure.cls'

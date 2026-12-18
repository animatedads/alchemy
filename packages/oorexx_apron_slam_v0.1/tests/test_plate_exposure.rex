/* Synthetic-only per-slot physical shutter model qualification. */
numeric digits 30
checks=0
basis=.ApronRoadBasis~new(0,1,0,1,0,1)
cam=.ApronRoadCamera~new(2560,1440,1000,1000,4,basis)
road=.ApronRoadSection~new(6.4,0)
box=.ApronRoadCarBox~new
closeScene=.ApronRoadScene~new(cam,road,box,8,0,0)
farScene=.ApronRoadScene~new(cam,road,box,60,0,0)
moveScene=.ApronRoadScene~new(cam,road,box,12,0,22)
oracle=.ApronPlateExposureSampler~new
close=oracle~evaluate(closeScene,.5,1000)
far=oracle~evaluate(farScene,.5,1000)
call eq 7,close~slots~items,'seven nominal physical character slots'
call eq 7,far~slots~items,'seven distant physical character slots'
call eq 9,close~at(1)~shutterSamples,'nine shutter samples'
call eq 'GEOMETRICALLY_SAMPLED',close~status,'close static plate sampled'
call eq 'UNDERSAMPLED',far~status,'distant plate fails multi-axis sampling'
call yes close~at(1)~minimumWidthSquared>far~at(1)~minimumWidthSquared,'perspective scale decreases with range'
call yes close~at(1)~minimumHeightSquared>far~at(1)~minimumHeightSquared,'projected character height follows range'
call yes close~at(1)~minimumStrokeSquared>far~at(1)~minimumStrokeSquared,'physical stroke sampling follows range'
call eq 1,close~at(1)~slot,'slot index retained'
call eq 7,close~at(7)~slot,'last slot index retained'
call yes close~at(1)~minimumWidthSquared>0,'nonzero width'
call yes close~at(7)~minimumStrokeSquared>0,'nonzero stroke'
call eq 0,close~at(1)~maximumMotionSquared,'stationary car zero motion'
unknown=oracle~evaluate(closeScene,.5)
call eq 'EXPOSURE_UNKNOWN',unknown~status,'no inferred shutter from frame rate'
call eq 0,unknown~at(3)~maximumMotionSquared,'unknown exposure has no invented motion'
short=oracle~evaluate(moveScene,.1,1000)
long=oracle~evaluate(moveScene,.1,30000)
call yes long~at(1)~maximumMotionSquared>short~at(1)~maximumMotionSquared,'exposure increases motion span'
call yes long~at(7)~maximumMotionSquared>short~at(7)~maximumMotionSquared,'later slot exposure increases motion span'
call yes short~at(1)~minimumHeightSquared>0,'short exposure measured'
call yes long~at(7)~minimumWidthSquared>0,'long exposure measured'
call eq 5,oracle~evaluate(closeScene,.1,1000,5)~at(4)~shutterSamples,'custom odd integration count'
call eq 'FACE_AWAY',oracle~evaluate(.ApronRoadScene~new(cam,road,box,1,0,0),.1,1000)~status,'front plate backside not readable'
call eq .nil,unknown~exposureUs,'unknown exposure preserved'
call eq 1000,short~exposureUs,'known exposure preserved'
say 'PASS Apron dev6 perspective/slot/exposure checks='checks
exit 0
eq: procedure expose checks
  use strict arg expected,actual,label
  if expected<>actual then call fail label||' expected='expected 'actual='actual
  checks+=1
  return
yes: procedure expose checks
  use strict arg p,label
  if \p then call fail label
  checks+=1
  return
fail: procedure
  use strict arg m
  say 'FAIL:'m
  exit 1
::requires '../src/ApronPlateExposure.cls'

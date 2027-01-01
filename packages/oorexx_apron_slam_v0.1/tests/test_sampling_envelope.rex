/* Independent all-synthetic Apron SLAM geometric sampling envelope checks. */
numeric digits 30
n=0
basis=.ApronRoadBasis~new(0,1,0,1,0,1)
cam=.ApronRoadCamera~new(2560,1440,1000,1000,2,basis)
road=.ApronRoadSection~new(6.4,0)
car=.ApronRoadCarBox~new
closeScene=.ApronRoadScene~new(cam,road,car,8,0,0)
farScene=.ApronRoadScene~new(cam,road,car,65,0,0)
movingScene=.ApronRoadScene~new(cam,road,car,8,0,12)
hClose=.ApronRoadHypothesis~new('CLOSE',closeScene)
hFar=.ApronRoadHypothesis~new('FAR',farScene)
hMoving=.ApronRoadHypothesis~new('MOVING',movingScene)
s1=.ApronRoadFitScore~new('CLOSE',0,0,0,5,2)
s2=.ApronRoadFitScore~new('FAR',.15,.15,0,5,2)
s3=.ApronRoadFitScore~new('MOVING',.2,.2,0,5,2)
base=1000000000123456
track=.ApronCalibrationTrack~new('synthetic','track')
do i=0 to 4
  ignore=track~add(.ApronCalibrationSample~new(base+i*100000,closeScene~projectedBoxAt(i*.1),2560,1440,2))
end
fit=.ApronCalibrationResult~new('MODEL_CONSISTENT','synthetic hypotheses',.array~of(s1,s2,s3))
assessor=.ApronSamplingEnvelope~new
q=assessor~evaluate(fit,.array~of(hClose,hFar,hMoving),track,.25,1000,.05)
call eq 'CALIBRATION_UNQUALIFIED',q~status,'single plausible scene without surveys is not calibrated'
call eq 1,q~plausibleCount,'tight delta keeps one scene'
call eq 2,q~excludedCount,'tight delta excludes two scenes'
call yes q~minimumStrokeWidth2>0,'stroke measurement retained'
q=assessor~evaluate(fit,.array~of(hClose,hFar,hMoving),track,.25,1000,.3)
call eq 'UNDERSAMPLED_POSSIBLE',q~status,'plausible distant plate vetoes optimistic model'
call eq 3,q~plausibleCount,'three plausible scenes'
call eq 0,q~excludedCount,'all scenes retained'
farW=farScene~platePixelDimensionsSquared(.25)
call yes q~minimumGlyphWidth2<25,'distant glyph is subthreshold'
q=assessor~evaluate(fit,.array~of(hClose,hFar,hMoving),track,.25,.nil,.05)
call eq 'EXPOSURE_UNKNOWN',q~status,'frame rate cannot invent shutter time'
/* Two distinct independently surveyed road stations necessary. */
q1=closeScene~roadEdgesAt(10)
ignore=track~addAnchor(.ApronRoadAnchor~new(10,q1[1],q1[2],2,'SURVEYED'))
q=assessor~evaluate(fit,.array~of(hClose,hFar,hMoving),track,.25,1000,.05)
call eq 'CALIBRATION_UNQUALIFIED',q~status,'one measured road cross section cannot fix scale and pose'
q2=closeScene~roadEdgesAt(15)
ignore=track~addAnchor(.ApronRoadAnchor~new(15,q2[1],q2[2],2,'SURVEYED'))
q=assessor~evaluate(fit,.array~of(hClose,hFar,hMoving),track,.25,1000,.05)
call eq 'GEOMETRY_SAMPLED_ONLY',q~status,'multiple road stations and good sampling are not OCR probability'
motionFit=.ApronCalibrationResult~new('MODEL_CONSISTENT','synthetic motion competition',.array~of(s1,.ApronRoadFitScore~new('FAR',2,2,0,5,2),s3))
q=assessor~evaluate(motionFit,.array~of(hClose,hFar,hMoving),track,.25,40000,.25)
call eq 'MOTION_DOMINATED_POSSIBLE',q~status,'plausible moving box vetoes static plate'
call yes q~maximumSmear2>0,'motion displacement preserved as squared pixels'
offCamera=.ApronRoadCamera~new(2560,1440,1000,1000,5,basis)
offScene=.ApronRoadScene~new(offCamera,road,car,8,0,0)
offFit=.ApronCalibrationResult~new('MODEL_CONSISTENT','synthetic out-of-frame case',.array~of(.ApronRoadFitScore~new('OFFSCREEN',0,0,0,5,2)))
offH=.ApronRoadHypothesis~new('OFFSCREEN',offScene)
q=assessor~evaluate(offFit,.array~of(offH),track,.25,1000)
call eq 'OUT_OF_FRAME_POSSIBLE',q~status,'plate outside sensor cannot qualify regardless of resolution'
q=assessor~evaluate(fit,.array~of(hClose,hFar,hMoving),track,.25,1000,.01)
call eq 'GEOMETRY_SAMPLED_ONLY',q~status,'only very best plausible with surveyed baseline'
q=assessor~evaluate(.ApronCalibrationResult~new('HIGH_RESIDUAL','bad fit',.array~of(s1)),.array~of(hClose),track,.25,1000)
call eq 'GEOMETRY_REJECTED',q~status,'bad fit never admits sampling'
positiveFit=.ApronCalibrationResult~new('MODEL_CONSISTENT','all residuals positive',.array~of(.ApronRoadFitScore~new('CLOSE',.1,.1,0,5,2)))
q=assessor~evaluate(positiveFit,.array~of(hClose),track,.25,1000,.05,.00001)
call eq 'NO_PLAUSIBLE_MODEL',q~status,'impossible residual cutoff rejected'
say 'PASS Apron dev5 sampling envelope checks='n
exit 0

eq: procedure expose n
 use strict arg expected,actual,label
 if expected<>actual then call fail label||' expected='||expected||' actual='||actual
 n+=1
 return
yes: procedure expose n
 use strict arg result,label
 if \result then call fail label
 n+=1
 return
fail: procedure
 use strict arg m
 say 'FAIL:'m
 exit 1
::requires '../src/ApronSamplingEnvelope.cls'

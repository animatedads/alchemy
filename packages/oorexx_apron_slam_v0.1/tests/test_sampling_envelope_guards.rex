/* Apron dev5 negative synthetic contract checks. No source imagery. */
n=0
call bad '.ApronSamplingEnvelope~new~evaluate("not fit",.array~new,track,.2,1000)', 'non fit'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,"not array",track,.2,1000)', 'non array hypotheses'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,.array~of(h),"not track",.2,1000)', 'non track'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,.array~of(h),track,-1,1000)', 'negative time'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,.array~of(h),track,.2,1000,-1)', 'negative relative cost policy'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,.array~of(h),track,.2,1000,.1,0)', 'nonpositive maximum cost policy'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,.array~of(h,h),track,.2,1000)', 'duplicate model label'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,.array~of(.nil),track,.2,1000)', 'invalid model object'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,.array~of(.ApronRoadHypothesis~new("OTHER",scene)),track,.2,1000)', 'fit model has no geometry'
call bad '.ApronSamplingEnvelope~new~evaluate(fit,.array~of(h),track,.2,50000)', 'exposure exceeds frame period'
say 'PASS Apron dev5 envelope negative tests='n
exit 0
bad: procedure expose n
 use strict arg expression,label
 basis=.ApronRoadBasis~new(0,1,0,1,0,1)
 camera=.ApronRoadCamera~new(2560,1440,1000,1000,2,basis)
 road=.ApronRoadSection~new(6.4,0)
 car=.ApronRoadCarBox~new
 scene=.ApronRoadScene~new(camera,road,car,8,0,0)
 h=.ApronRoadHypothesis~new('EXPECTED',scene)
 score=.ApronRoadFitScore~new('EXPECTED',0,0,0,5,2)
 fit=.ApronCalibrationResult~new('MODEL_CONSISTENT','synthetic',.array~of(score))
 track=.ApronCalibrationTrack~new('synthetic','anonymous')
 signal on syntax name caught
 interpret expression
 signal off syntax
 say 'FAIL Apron dev5 admitted:'label
 exit 1
 caught:
  signal off syntax
  n+=1
  return
::requires '../src/ApronSamplingEnvelope.cls'

numeric digits 30
ctx=.Maths~defaultContext
spec=.XCoverCameraSpecifications~byId('XCOVERPRO')
truth=.SurveyCamera~new('truth',.nil,1.60,60,1536,1152,spec,'MAIN')
truth~moveTo('1.25','-0.75','1.60')
truth~setAngles(0,0,0)
solveCamera=.SurveyCamera~new('solve',.nil,1.60,60,1536,1152,spec,'MAIN')
solveCamera~moveTo(0,0,0)
solveCamera~setAngles(0,0,0)
bundle=.SurveyBundle~new(.SurveyWorld~new(ctx))
points=.array~of( -
  .MathVector3~new(6,'-1.50','1.00',ctx), -
  .MathVector3~new(7,'1.00','2.50',ctx), -
  .MathVector3~new(5,'0.00','3.00',ctx), -
  .MathVector3~new(8,'-2.00','2.00',ctx))
observations=.array~new
do i=1 to points~items
  xy=bundle~project(truth,points[i])
  p=points[i]
  if xy==.nil then raise syntax 93.900 array('synthetic truth point must project',i)
  parse var xy u v
  observations~append(.SurveyKnownPointImageObservation~new('obs-'i,'feature-'i,p,u,v,1,'SYNTHETIC'))
end
solution=.SurveyCameraTranslationSolver~solve(solveCamera,observations)
delta=solution~position-truth~pose~position
err=.Maths~sqrt(delta*delta,ctx)
if err>'0.000001' then raise syntax 93.900 array('camera translation recovery',err)
if solution~rmsPerpendicularMetres>'0.000001' then -
  raise syntax 93.900 array('camera translation residual',solution~rmsPerpendicularMetres)
if solution~observationCount<>4 then raise syntax 93.900 array('observation count',solution~observationCount)
solution~applyTo(solveCamera)
delta=solveCamera~pose~position-truth~pose~position
err=.Maths~sqrt(delta*delta,ctx)
if err>'0.000001' then raise syntax 93.900 array('explicit camera translation apply',err)

track=.SurveyFeatureTrack~new('corner-A')
track~add(.SurveyTrackedImagePoint~new('t1','photo-1','corner-A',100,200,1,'MANUAL'))
track~add(.SurveyTrackedImagePoint~new('t2','photo-2','corner-A',110,205,1,'MANUAL'))
if track~photoCount<>2 then raise syntax 93.900 array('persistent feature track count',track~photoCount)
if track~observation('photo-2')~u<>110 then raise syntax 93.900 array('persistent feature track lookup',track~observation('photo-2')~u)
say 'PASS persistent point tracks and Maths-backed camera translation solve'
return 'CAMERA-TRANSLATION-PASS'
::requires '../rexx/SurveyCameraTranslation.cls'

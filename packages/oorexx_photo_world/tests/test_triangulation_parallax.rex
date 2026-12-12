/* A parallel or nearly parallel pair cannot supply reliable point depth.
 * Runs as an ordinary ooRexx native regression and an estate job payload. */
numeric digits 50
ctx=.Maths~defaultContext
spec=.XCoverCameraSpecifications~byId('XCOVERPRO')
first=.SurveyCamera~new('parallel-one',.nil,1.60,60,1536,1152,spec,'MAIN')
first~moveTo(0,0,1.60)
first~setAngles(0,0,0)
second=.SurveyCamera~new('parallel-two',.nil,1.60,60,1536,1152,spec,'MAIN')
second~moveTo(0,1,1.60)
second~setAngles(0,0,0)
track=.SurveyFeatureTrack~new('unresolved-corner')
track~add(.SurveyTrackedImagePoint~new('ray-one','photo-a','unresolved-corner',768,576,1,'SYNTHETIC'))
track~add(.SurveyTrackedImagePoint~new('ray-two','photo-b','unresolved-corner',768,576,1,'SYNTHETIC'))
cameras=.directory~new
cameras['photo-a']=first
cameras['photo-b']=second
solution=.SurveyFeatureTriangulationSolver~solveTrack(track,cameras)
if solution~status<>'REJECTED_LOW_PARALLAX' then -
  raise syntax 93.900 array('parallel rays fail-closed',solution~status)
if solution~accepted then raise syntax 93.900 array('rejected solution not accepted',solution~status)
if solution~point<>.nil then raise syntax 93.900 array('rejected point is not a coordinate','point supplied')
if solution~observationCount<>2 then raise syntax 93.900 array('observation provenance',solution~observationCount)
/* Same direction, vanishingly small baseline: inverse rays almost coincide. */
second~moveTo(0,'0.00001',1.60)
bundle=.SurveyBundle~new(.SurveyWorld~new(ctx))
target=.MathVector3~new(1000,0,1.60,ctx)
xy1=bundle~project(first,target)
xy2=bundle~project(second,target)
if xy1==.nil | xy2==.nil then raise syntax 93.900 array('synthetic distant feature','not visible')
parse var xy1 u1 v1
parse var xy2 u2 v2
track2=.SurveyFeatureTrack~new('distant-corner')
track2~add(.SurveyTrackedImagePoint~new('distant-one','photo-a','distant-corner',u1,v1,1,'SYNTHETIC'))
track2~add(.SurveyTrackedImagePoint~new('distant-two','photo-b','distant-corner',u2,v2,1,'SYNTHETIC'))
solution=.SurveyFeatureTriangulationSolver~solveTrack(track2,cameras)
if solution~status<>'REJECTED_LOW_PARALLAX' then -
  raise syntax 93.900 array('weak baseline fail-closed',solution~status)
say 'PASS low-parallax triangulations rejected without world mutation'
return 0
::requires '../rexx/SurveyFeatureTriangulation.cls'

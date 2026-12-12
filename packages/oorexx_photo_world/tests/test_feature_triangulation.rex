numeric digits 30
ctx=.Maths~defaultContext
spec=.XCoverCameraSpecifications~byId('XCOVERPRO')
bundle=.SurveyBundle~new(.SurveyWorld~new(ctx))

camera1=.SurveyCamera~new('camera-1',.nil,1.60,60,1536,1152,spec,'MAIN')
camera1~moveTo(0,'-1.00','1.60')
camera1~setAngles(0,0,0)
camera2=.SurveyCamera~new('camera-2',.nil,1.60,60,1536,1152,spec,'MAIN')
camera2~moveTo(0,'0.50','1.60')
camera2~setAngles(0,0,0)
camera3=.SurveyCamera~new('camera-3',.nil,1.60,60,1536,1152,spec,'MAIN')
camera3~moveTo('0.75','1.20','1.70')
camera3~setAngles('-4','1.5','0.5')

target=.MathVector3~new('6.25','0.20','2.35',ctx)
track=.SurveyFeatureTrack~new('chimney-corner-A')
cameras=.directory~new
cameras['photo-1']=camera1
cameras['photo-2']=camera2
cameras['photo-3']=camera3

xy1=bundle~project(camera1,target)
xy2=bundle~project(camera2,target)
xy3=bundle~project(camera3,target)
if xy1==.nil then raise syntax 93.900 array('synthetic target must project','photo-1')
if xy2==.nil then raise syntax 93.900 array('synthetic target must project','photo-2')
if xy3==.nil then raise syntax 93.900 array('synthetic target must project','photo-3')
parse var xy1 u1 v1
parse var xy2 u2 v2
parse var xy3 u3 v3
track~add(.SurveyTrackedImagePoint~new('obs-1','photo-1','chimney-corner-A',u1,v1,1,'SYNTHETIC'))
track~add(.SurveyTrackedImagePoint~new('obs-2','photo-2','chimney-corner-A',u2,v2,1,'SYNTHETIC'))
track~add(.SurveyTrackedImagePoint~new('obs-3','photo-3','chimney-corner-A',u3,v3,1,'SYNTHETIC'))

solution=.SurveyFeatureTriangulationSolver~solveTrack(track,cameras)
delta=solution~point-target
error=.Maths~sqrt(delta*delta,ctx)
if \solution~accepted then raise syntax 93.900 array('triangulated point accepted',solution~status)
if error>'0.000001' then raise syntax 93.900 array('triangulated point recovery',error)
if solution~rmsPerpendicularMetres>'0.000001' then -
  raise syntax 93.900 array('triangulation ray residual',solution~rmsPerpendicularMetres)
if solution~observationCount<>3 then raise syntax 93.900 array('triangulation observation count',solution~observationCount)
if solution~minForwardMetres<=0 then raise syntax 93.900 array('triangulation cheirality',solution~minForwardMetres)
worldPoint=solution~asWorldPoint('0.9','synthetic qualification only')
if worldPoint~id<>'chimney-corner-A' then raise syntax 93.900 array('triangulated world-point identity',worldPoint~id)
if worldPoint~position<>solution~point then raise syntax 93.900 array('triangulated world-point position identity','changed')

say 'PASS persistent multi-view track and Maths-backed 3-D point triangulation'
return 'FEATURE-TRIANGULATION-PASS'
::requires '../rexx/SurveyFeatureTriangulation.cls'

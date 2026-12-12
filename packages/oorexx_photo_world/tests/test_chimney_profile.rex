numeric digits 50
ctx=.Maths~defaultContext
spec=.XCoverCameraSpecifications~byId('XCOVERPRO')
bundle=.SurveyBundle~new(.SurveyWorld~new(ctx))
cameras=.directory~new
do i=1 to 3
  camera=.SurveyCamera~new('camera-'i,.nil,1.60,60,1536,1152,spec,'MAIN')
  camera~moveTo(0,i-2,1.60)
  camera~setAngles(0,0,0)
  cameras['photo-'i]=camera
end
/* Synthetic only: asymmetric alcove depths and widths. */
coords=.array~of(.array~of(6,-2),.array~of(6,-1),.array~of(5.5,-1),.array~of(5.5,0.5),.array~of(6.2,0.5),.array~of(6.2,2))
corners=.array~new
do i=1 to coords~items
  p=.MathVector3~new(coords[i][1],coords[i][2],0,ctx)
  feature='corner-'i
  track=.SurveyFeatureTrack~new(feature)
  do j=1 to 3
    photo='photo-'j
    xy=bundle~project(cameras[photo],p)
    if xy==.nil then raise syntax 93.900 array('synthetic corner visible',feature)
    parse var xy u v
    track~add(.SurveyTrackedImagePoint~new(feature'-'j,photo,feature,u,v,1,'SYNTHETIC'))
  end
  corners~append(.SurveyFeatureTriangulationSolver~solveTrack(track,cameras))
end
along=.MathVector3~new(0,1,0,ctx)
inward=.MathVector3~new(-1,0,0,ctx)
fit=.SurveyChimneyProfileSolver~solve(corners,along,inward,0.000001,0.000001)
if \fit~accepted then raise syntax 93.900 array('profile accepted',fit~status)
names=.array~of('LEFT_ALCOVE_WIDTH','LEFT_PROJECTION','BREAST_WIDTH','RIGHT_PROJECTION','RIGHT_ALCOVE_WIDTH')
expected=.array~of(1,0.5,1.5,0.7,1.5)
do i=1 to names~items
  if (fit~dimensions[names[i]]-expected[i])~abs>0.000001 then raise syntax 93.900 array(names[i],fit~dimensions[names[i]])
end
bad=corners~copy
bad[3]=bad[2]
rejected=.SurveyChimneyProfileSolver~solve(bad,along,inward,0.000001,0.000001)
if rejected~status<>'REJECTED_DUPLICATE_CORNER' then raise syntax 93.900 array('duplicate rejected',rejected~status)
rejected=.SurveyChimneyProfileSolver~solve(corners,along,inward* -1,0.000001,0.000001)
if rejected~status<>'REJECTED_TOPOLOGY' then raise syntax 93.900 array('wrong orientation rejected',rejected~status)
say 'PASS six triangulated wall corners: asymmetric chimney profile and rejection gates'
return 0
::requires '../rexx/SurveyChimneyProfile.cls'

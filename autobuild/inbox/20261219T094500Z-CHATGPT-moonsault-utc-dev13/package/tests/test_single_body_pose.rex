/* Standalone non-image synthetic regression. Run with Moonsault src/ REXX_PATH.
 * Actual published JPEG evidence is checked separately and ONLY if the
 * native MediaJPEG provider and the private JPEG are available. */
numeric digits 17
pose=.MoonsaultSingleBodyCameraPose
img=pose~solveDirection(110,18,1000,800,455,330,26,4.5)
back=pose~forwardDirection(img['BEARING_TRUE'],img['PITCH_DEG'],4.5, -
  1000,800,455,330,26)
call nearAngle back['AZIMUTH_TRUE'],110,0.00001,'inverse azimuth'
call near back['ELEVATION_TRUE'],18,0.00001,'inverse elevation'
call assert img['STATUS']=='CONDITIONAL_ATTITUDE_NOT_LOCATION','no GPS pose claim'
call assert \img['GPS_POSITION_INFERRED'],'no GPS inferred'
call assert \img['ONE_NM_CERTIFIED'],'no 1NM claimed'
/* One sky body at the optical centre is blind to roll. */
do roll=-10 to 10 by 10
  s=pose~solveDirection(88.82,11.91,1152,1536,576,768,26,roll)
  call nearAngle s['BEARING_TRUE'],88.82,0.00001,'centred bearing'
  call near s['PITCH_DEG'],11.91,0.00001,'centred pitch'
end
/* Known Glenburn sky prediction, linked separately to a public area centre.
 * Do not use this source as a claimed GPS location of the photographer. */
m=pose~fromMoon('2026-11-21T15:44:59Z',55.822975,-4.431436, -
  1152,1536,541.800931,480.130384,26,0)
call near m['BEARING_TRUE'],90.53,0.30,'nominal Glasgow-area bearing'
call near m['PITCH_DEG'],-2.09,0.30,'nominal camera depression'
call assert m['PREDICTION_STATUS']='PREDICTION_ONLY','prediction label'
sweep=pose~moonSensitivity('2026-11-21T15:44:59Z',55.822975,-4.431436, -
  1152,1536,541.800931,480.130384,26)
call assert sweep['SAMPLES']=729,'full six-dimensional corner sampling'
call assert sweep['LOW_BEARING_TRUE']<87 & -
   sweep['HIGH_BEARING_TRUE']>94,'roll and lens bearing sensitivity'
call assert sweep['LOW_PITCH_DEG']< -5 & -
   sweep['HIGH_PITCH_DEG']>1,'principal point pitch sensitivity'
call assert \sweep['ONE_NM_CERTIFIED'],'sweep cannot certify position'
/* A body due north must not produce a false 350-degree interval. */
cross=pose~directionSensitivity(0.3,18,1152,1536,576,510,26)
call assert cross['BEARING_WRAPS_NORTH'], 'true north wrap flagged'
call assert cross['LOW_BEARING_OFFSET_DEG']<0, 'lower offset below nominal'
call assert cross['HIGH_BEARING_OFFSET_DEG']>0, 'upper offset above nominal'
call assert cross['LOW_BEARING_TRUE']>350, 'low heading is just west of north'
call assert cross['HIGH_BEARING_TRUE']<10, 'high heading is just east of north'
call assert cross['SAMPLES']=729, 'north wrap sample count'
say 'SINGLE-BODY CONDITIONAL ATTITUDE REGRESSION PASS'
exit 0
near: procedure
  use arg actual,expected,tolerance,label
  if abs(actual-expected)>tolerance then call fail label 'expected' expected 'actual' actual
  return
nearAngle: procedure
  use arg actual,expected,tolerance,label
  diff=abs(actual-expected)
  if diff>180 then diff=360-diff
  if diff>tolerance then call fail label 'expected' expected 'actual' actual
  return
assert: procedure
  use arg ok,label
  if \ok then call fail label
  return
fail: procedure
  parse arg msg
  say 'FAIL' msg
  exit 2
::requires 'MoonsaultSingleBodyCameraPose.cls'

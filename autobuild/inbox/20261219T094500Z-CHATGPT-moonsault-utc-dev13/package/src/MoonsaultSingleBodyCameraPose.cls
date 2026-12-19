/* Moonsault: one observed celestial direction -> CONDITIONAL camera attitude.
 * ooRexx is the numerical/decision authority. Pixel centroids are supplied
 * by evidence-producing code; no photo IO, GPS guesses or Python dependency.
 * Inputs are degrees, pixels, full-frame-equivalent millimetres, lat/lon.
 * A single Moon gives two angular constraints, and cannot determine yaw,
 * pitch AND roll independently. Roll is an explicit external assumption.
 */
::options digits 30
::class MoonsaultSingleBodyCameraPose public
::constant FULL_FRAME_DIAGONAL_MM 43.266615305567875

::method nominalFocalPixels class
  use strict arg width,height,equivalentMm
  numeric digits 20
  self~checkGeometry(width,height,width/2,height/2,equivalentMm)
  o=.MoonsaultAngle
  return o~sqrt(width*width+height*height)*equivalentMm/self~FULL_FRAME_DIAGONAL_MM

::method checkGeometry private class
  use strict arg width,height,x,y,equivalentMm
  if \datatype(width,'N') | \datatype(height,'N') | -
     \datatype(x,'N') | \datatype(y,'N') | \datatype(equivalentMm,'N') then -
    raise syntax 88.900 array('numeric image geometry')
  if width<2 | height<2 | width>20000 | height>20000 | -
     x<0 | y<0 | x>=width | y>=height | -
     equivalentMm<5 | equivalentMm>300 then -
    raise syntax 88.900 array('bounded focal/image values',width,height,x,y,equivalentMm)
  return .true

/* Exact pinhole inversion at specified roll and assumed principal point.
 * Let image x right and y up. Roll rotates image right-axis toward world
 * up-axis. Solve pitch from true object altitude, then yaw from azimuth.
 * Given the unconstrained roll this is a one-parameter *family*, NOT a fix.
 */
::method solveDirection class
  use strict arg bodyAz,bodyAlt,width,height,x,y,equivalentMm, -
      rollDeg=0,principalX=.nil,principalY=.nil
  numeric digits 20
  self~checkGeometry(width,height,x,y,equivalentMm)
  if \datatype(bodyAz,'N') | \datatype(bodyAlt,'N') | -
     \datatype(rollDeg,'N') then -
    raise syntax 88.900 array('numeric celestial direction/roll')
  if bodyAlt < -90 | bodyAlt > 90 | rollDeg < -180 | rollDeg > 180 then -
    raise syntax 88.900 array('bounded altitude/roll',bodyAlt,rollDeg)
  if principalX==.nil then principalX=width/2
  if principalY==.nil then principalY=height/2
  if \datatype(principalX,'N') | \datatype(principalY,'N') then -
    raise syntax 88.900 array('numeric principal point')
  if principalX<0 | principalX>width | principalY<0 | principalY>height then -
    raise syntax 88.900 array('principal point within sensor')
  o=.MoonsaultAngle;ignore=o~load
  focal=self~nominalFocalPixels(width,height,equivalentMm)
  sx=(x-principalX)/focal
  sy=(principalY-y)/focal
  a=sx*o~cos(rollDeg)-sy*o~sin(rollDeg)
  b=sx*o~sin(rollDeg)+sy*o~cos(rollDeg)
  q=o~sin(bodyAlt)*o~sqrt(1+a*a+b*b)/o~sqrt(1+b*b)
  if abs(q)>1 then raise syntax 88.900 array('impossible pinhole elevation')
  pitch=o~atan2(q,o~sqrt(max(0,1-q*q)))-o~atan2(b,1)
  relativeAz=o~atan2(a,o~cos(pitch)-b*o~sin(pitch))
  yaw=o~norm(bodyAz-relativeAz)
  poseOut=.directory~new
  poseOut['BEARING_TRUE']=yaw
  poseOut['PITCH_DEG']=pitch
  poseOut['ASSUMED_ROLL_DEG']=rollDeg
  poseOut['FOCAL_PIXELS']=focal
  poseOut['PRINCIPAL_X']=principalX
  poseOut['PRINCIPAL_Y']=principalY
  poseOut['BODY_AZIMUTH_TRUE']=bodyAz
  poseOut['BODY_ELEVATION_TRUE']=bodyAlt
  poseOut['PIXEL_X']=x
  poseOut['PIXEL_Y']=y
  poseOut['STATUS']='CONDITIONAL_ATTITUDE_NOT_LOCATION'
  poseOut['ONE_NM_CERTIFIED']=.false
  poseOut['GPS_POSITION_INFERRED']=.false
  poseOut['CAMERA_ROLL_MEASURED']=.false
  return poseOut

::method fromMoon class
  use strict arg utc,latitude,longitude,width,height,x,y,equivalentMm, -
      rollDeg=0,principalX=.nil,principalY=.nil
  pred=.MoonsaultEphemeris~sunMoon(utc,latitude,longitude)
  if pred['status'] \= 'PREDICTION_ONLY' then -
    raise syntax 88.900 array('Moon prediction authority mismatch')
  moon=pred['moon']
  r=self~solveDirection(moon['azimuthTrueDeg'],moon['altitudeTrueDeg'], -
    width,height,x,y,equivalentMm,rollDeg,principalX,principalY)
  r['UTC']=utc
  r['PREDICTION_STATUS']='PREDICTION_ONLY'
  r['LENS_PROVENANCE']='NOMINAL_35MM_EQUIVALENT_NOT_CALIBRATED'
  r['BODY']='MOON'
  return r

/* Forward projection of pixel direction. Used in round-trip known-answer
 * regressions; this is an internal algebra check, not independent optics. */
::method forwardDirection class
  use strict arg bearingTrue,pitchDeg,rollDeg,width,height,x,y, -
      equivalentMm,principalX=.nil,principalY=.nil
  numeric digits 20
  self~checkGeometry(width,height,x,y,equivalentMm)
  o=.MoonsaultAngle;ignore=o~load
  if principalX==.nil then principalX=width/2
  if principalY==.nil then principalY=height/2
  f=self~nominalFocalPixels(width,height,equivalentMm)
  sx=(x-principalX)/f
  sy=(principalY-y)/f
  a=sx*o~cos(rollDeg)-sy*o~sin(rollDeg)
  b=sx*o~sin(rollDeg)+sy*o~cos(rollDeg)
  forward=o~cos(pitchDeg)-b*o~sin(pitchDeg)
  up=o~sin(pitchDeg)+b*o~cos(pitchDeg)
  east=a*o~cos(bearingTrue)+forward*o~sin(bearingTrue)
  north=-a*o~sin(bearingTrue)+forward*o~cos(bearingTrue)
  d=.directory~new
  d['AZIMUTH_TRUE']=o~norm(o~atan2(east,north))
  d['ELEVATION_TRUE']=o~atan2(up,o~sqrt(east*east+north*north))
  return d

/* A deterministic finite sample of pinhole solutions. This is not a
 * continuous bounded interval and it must never certify navigation.
 * Azimuth deltas are unwrapped ABOUT THE NOMINAL BEARING, which also
 * works when the interval crosses 0/360 degrees true. */
::method directionSensitivity class
  use strict arg bodyAz,bodyAlt,width,height,x,y,equivalentMm, -
      maxAbsRoll=10,equivalentFraction=0.10,principalFraction=0.02, -
      centroidTolerance=3
  numeric digits 20
  if \datatype(maxAbsRoll,'N') | \datatype(equivalentFraction,'N') | -
     \datatype(principalFraction,'N') | \datatype(centroidTolerance,'N') then -
    raise syntax 88.900 array('numeric camera uncertainty allowances')
  if maxAbsRoll<0 | maxAbsRoll>45 | equivalentFraction<0 | -
     equivalentFraction>0.50 | principalFraction<0 | -
     principalFraction>0.10 | centroidTolerance<0 | centroidTolerance>50 then -
    raise syntax 88.900 array('bounded camera uncertainty allowances')
  o=.MoonsaultAngle;ignore=o~load
  reference=self~solveDirection(bodyAz,bodyAlt,width,height,x,y,equivalentMm)
  referenceAz=reference['BEARING_TRUE']
  lowOffset=1e10;highOffset=-1e10
  lowPitch=1e10;highPitch=-1e10
  count=0
  do rollIndex=-1 to 1
    do lensIndex=-1 to 1
      do cxIndex=-1 to 1
        do cyIndex=-1 to 1
          do pxIndex=-1 to 1
            do pyIndex=-1 to 1
              px=x+pxIndex*centroidTolerance
              py=y+pyIndex*centroidTolerance
              if px>=0 & px<width & py>=0 & py<height then do
                sample=self~solveDirection(bodyAz,bodyAlt, -
                  width,height,px,py, -
                  equivalentMm*(1+lensIndex*equivalentFraction), -
                  rollIndex*maxAbsRoll, -
                  width/2+cxIndex*width*principalFraction, -
                  height/2+cyIndex*height*principalFraction)
                offset=(sample['BEARING_TRUE']-referenceAz+540)//360-180
                lowOffset=min(lowOffset,offset)
                highOffset=max(highOffset,offset)
                lowPitch=min(lowPitch,sample['PITCH_DEG'])
                highPitch=max(highPitch,sample['PITCH_DEG'])
                count=count+1
              end
            end
          end
        end
      end
    end
  end
  if count=0 then -
    raise syntax 88.900 array('no in-frame camera sensitivity samples')
  lower=o~norm(referenceAz+lowOffset)
  upper=o~norm(referenceAz+highOffset)
  sweepOut=.directory~new
  sweepOut['NOMINAL_BEARING_TRUE']=referenceAz
  sweepOut['LOW_BEARING_TRUE']=lower
  sweepOut['HIGH_BEARING_TRUE']=upper
  sweepOut['LOW_BEARING_OFFSET_DEG']=lowOffset
  sweepOut['HIGH_BEARING_OFFSET_DEG']=highOffset
  sweepOut['BEARING_WRAPS_NORTH']=lower>upper
  sweepOut['LOW_PITCH_DEG']=lowPitch
  sweepOut['HIGH_PITCH_DEG']=highPitch
  sweepOut['SAMPLES']=count
  sweepOut['STATUS']='SENSITIVITY_SAMPLES_NOT_CONFIDENCE_INTERVAL'
  sweepOut['ONE_NM_CERTIFIED']=.false
  sweepOut['GPS_POSITION_INFERRED']=.false
  return sweepOut

::method moonSensitivity class
  use strict arg utc,latitude,longitude,width,height,x,y,equivalentMm, -
      maxAbsRoll=10,equivalentFraction=0.10,principalFraction=0.02, -
      centroidTolerance=3
  prediction=.MoonsaultEphemeris~sunMoon(utc,latitude,longitude)
  if prediction['status'] \= 'PREDICTION_ONLY' then -
    raise syntax 88.900 array('Moon prediction authority mismatch')
  moon=prediction['moon']
  sweep=self~directionSensitivity(moon['azimuthTrueDeg'], -
    moon['altitudeTrueDeg'],width,height,x,y,equivalentMm, -
    maxAbsRoll,equivalentFraction,principalFraction,centroidTolerance)
  sweep['BODY']='MOON'
  sweep['PREDICTION_STATUS']='PREDICTION_ONLY'
  return sweep
::requires 'MoonsaultEphemeris.cls'

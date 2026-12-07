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
  result=.directory~new
  result['BEARING_TRUE']=yaw
  result['PITCH_DEG']=pitch
  result['ASSUMED_ROLL_DEG']=rollDeg
  result['FOCAL_PIXELS']=focal
  result['PRINCIPAL_X']=principalX
  result['PRINCIPAL_Y']=principalY
  result['BODY_AZIMUTH_TRUE']=bodyAz
  result['BODY_ELEVATION_TRUE']=bodyAlt
  result['PIXEL_X']=x
  result['PIXEL_Y']=y
  result['STATUS']='CONDITIONAL_ATTITUDE_NOT_LOCATION'
  result['ONE_NM_CERTIFIED']=.false
  result['GPS_POSITION_INFERRED']=.false
  result['CAMERA_ROLL_MEASURED']=.false
  return result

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

/* Deterministic finite sensitivity sampling. NOT a guaranteed continuous
 * bound or a statistical confidence interval. No hidden 'GPS found' status.
 * 3^6 combinations: roll, lens, cx, cy, centroid x, centroid y. */
::method moonSensitivity class
  use strict arg utc,latitude,longitude,width,height,x,y,equivalentMm, -
      maxAbsRoll=10,equivalentFraction=0.10,principalFraction=0.02, -
      centroidTolerance=3
  numeric digits 20
  if maxAbsRoll<0 | maxAbsRoll>45 | equivalentFraction<0 | -
     equivalentFraction>0.50 | principalFraction<0 | -
     principalFraction>0.10 | centroidTolerance<0 | centroidTolerance>50 then -
    raise syntax 88.900 array('bounded uncertainty assumptions')
  o=.MoonsaultAngle;ignore=o~load
  pred=.MoonsaultEphemeris~sunMoon(utc,latitude,longitude)
  moon=pred['moon']
  lowAz=1e10;highAz=-1e10;lowPitch=1e10;highPitch=-1e10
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
                r=self~solveDirection(moon['azimuthTrueDeg'], -
                  moon['altitudeTrueDeg'],width,height,px,py, -
                  equivalentMm*(1+lensIndex*equivalentFraction), -
                  rollIndex*maxAbsRoll,width/2+cxIndex*width*principalFraction, -
                  height/2+cyIndex*height*principalFraction)
                /* The expected bearing is near east; no azimuth wrap in this
                 * finite sample. For general usage unwrap about nominal. */
                az=r['BEARING_TRUE']
                if az>180 then az=az-360
                lowAz=min(lowAz,az);highAz=max(highAz,az)
                lowPitch=min(lowPitch,r['PITCH_DEG'])
                highPitch=max(highPitch,r['PITCH_DEG'])
                count=count+1
              end
            end
          end
        end
      end
    end
  end
  result=.directory~new
  result['LOW_BEARING_TRUE']=o~norm(lowAz)
  result['HIGH_BEARING_TRUE']=o~norm(highAz)
  result['LOW_PITCH_DEG']=lowPitch
  result['HIGH_PITCH_DEG']=highPitch
  result['SAMPLES']=count
  result['STATUS']='SENSITIVITY_SAMPLES_NOT_CONFIDENCE_INTERVAL'
  result['ONE_NM_CERTIFIED']=.false
  result['GPS_POSITION_INFERRED']=.false
  return result
::requires 'MoonsaultEphemeris.cls'
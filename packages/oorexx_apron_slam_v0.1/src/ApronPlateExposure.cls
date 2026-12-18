/* Apron SLAM dev6: physically located, transient seven-slot plate shutter oracle.
 * Each nominal glyph is a generic 50x79 mm test rectangle; no registration,
 * glyph identity, font, image, face, or persistent source identifier is used.
 * Camera geometry belongs to ApronRoadGeometry; this adds sampling semantics.
 * Squared pixel distances deliberately defer magnitudes to ooRexx Maths.
 */
::options digits 30

::class ApronPlateSlotEvidence public
::attribute slot get
::attribute status get
::attribute minimumWidthSquared get
::attribute minimumHeightSquared get
::attribute minimumStrokeSquared get
::attribute maximumMotionSquared get
::attribute shutterSamples get
::method init
  expose slot status minimumWidthSquared minimumHeightSquared minimumStrokeSquared maximumMotionSquared shutterSamples
  use strict arg index,classification,minW2,minH2,minS2,maxMove2,samples
  slot=index;status=classification
  minimumWidthSquared=minW2;minimumHeightSquared=minH2
  minimumStrokeSquared=minS2;maximumMotionSquared=maxMove2;shutterSamples=samples

::class ApronPlateExposure public
::attribute status get
::attribute slots get
::attribute exposureUs get
::method init
  expose status slots exposureUs
  use strict arg classification,items,shutterUs
  status=classification;slots=items;exposureUs=shutterUs
::method at
  expose slots
  use strict arg index
  if \datatype(index,'W') | index<1 | index>slots~items then -
    raise syntax 88.900 array('plate slot index must be 1..7')
  return slots[index]

::class ApronPlateExposureSampler public
::method evaluate
  use strict arg scene,seconds,exposureUs=.nil,subsamples=9
  if \scene~isA(.ApronRoadScene) | \datatype(seconds,'N') | seconds<0 | -
     \datatype(subsamples,'W') | subsamples<3 | subsamples>33 | subsamples//2=0 then -
    raise syntax 88.900 array('road scene, nonnegative time, odd shutter sample count 3..33 required')
  if exposureUs==.nil then do
    shutter=0
  end
  else do
    if \datatype(exposureUs,'W') | exposureUs<1 | exposureUs>1000000/scene~frameRate then -
      raise syntax 88.900 array('shutter exposure exceeds camera frame period')
    shutter=exposureUs
  end
  if seconds<shutter/2000000 then -
    raise syntax 88.900 array('shutter begins before track start')
  slots=.array~new
  hasOut=.false;hasUnder=.false;hasSmear=.false;hasAway=.false
  do index=1 to 7
    minW=.nil;minH=.nil;minS=.nil
    centres=.array~new;visible=.true;face=.true
    do sample=1 to subsamples
      phase=(sample-1)/(subsamples-1)
      t=seconds+(phase-.5)*shutter/1000000
      pos=scene~positionAt(t)
      /* Front surface has outward normal -X in the road-world convention.
         A plate whose surface faces away cannot qualify as readable. */
      if pos[1]-scene~vehicle~lengthMetres/2<=0 then do
        face=.false
        leave
      end
      corners=scene~vehicle~plateQuadAt(pos[1],pos[2])
      /* Plate horizontal physical span is 0.520 m. Seven 50 mm slots,
         11 mm gaps, centred: 52 mm end margins. No characters are rendered. */
      left=(.052+(index-1)*.061)/.520
      right=left+.050/.520
      strokeRight=left+.014/.520
      low=(.111-.079)/(.111*2)
      high=1-low
      bottomLeft=self~pointOnPlate(scene~camera,corners,left,low)
      bottomRight=self~pointOnPlate(scene~camera,corners,right,low)
      topLeft=self~pointOnPlate(scene~camera,corners,left,high)
      strokeEnd=self~pointOnPlate(scene~camera,corners,strokeRight,low)
      centre=self~pointOnPlate(scene~camera,corners,(left+right)/2,.5)
      if \self~inside(scene~camera,bottomLeft) | \self~inside(scene~camera,bottomRight) | -
         \self~inside(scene~camera,topLeft) then visible=.false
      w2=self~squaredDistance(bottomLeft,bottomRight)
      h2=self~squaredDistance(bottomLeft,topLeft)
      s2=self~squaredDistance(bottomLeft,strokeEnd)
      if minW==.nil then do
        minW=w2;minH=h2;minS=s2
      end
      else do
        minW=min(minW,w2);minH=min(minH,h2);minS=min(minS,s2)
      end
      centres~append(centre)
    end
    if \face then do
      hasAway=.true
      slots~append(.ApronPlateSlotEvidence~new(index,'FACE_AWAY',.nil,.nil,.nil,.nil,subsamples))
      iterate
    end
    maxMove=0
    do i=1 to centres~items
      do j=i+1 to centres~items
        maxMove=max(maxMove,self~squaredDistance(centres[i],centres[j]))
      end
    end
    if \face then state='FACE_AWAY'
    else if \visible then state='OUT_OF_FRAME'
    else if minW<25 | minH<25 | minS<1 then state='UNDERSAMPLED'
    else if exposureUs==.nil then state='EXPOSURE_UNKNOWN'
    else if maxMove>minW then state='MOTION_DOMINATED'
    else state='GEOMETRICALLY_SAMPLED'
    select
      when state='FACE_AWAY' then hasAway=.true
      when state='OUT_OF_FRAME' then hasOut=.true
      when state='UNDERSAMPLED' then hasUnder=.true
      when state='MOTION_DOMINATED' then hasSmear=.true
      otherwise nop
    end
    slots~append(.ApronPlateSlotEvidence~new(index,state,minW,minH,minS,maxMove,subsamples))
  end
  if hasAway then state='FACE_AWAY'
  else if hasOut then state='OUT_OF_FRAME'
  else if hasUnder then state='UNDERSAMPLED'
  else if exposureUs==.nil then state='EXPOSURE_UNKNOWN'
  else if hasSmear then state='MOTION_DOMINATED'
  else state='GEOMETRICALLY_SAMPLED'
  return .ApronPlateExposure~new(state,slots,exposureUs)
::method pointOnPlate private
  use strict arg camera,quad,h,v
  if h<0 | h>1 | v<0 | v>1 then raise syntax 88.900 array('plate location outside physical plane')
  /* Affine interpolation BEFORE pinhole projection, not linear interpolation
     in image pixels. This is essential for oblique perspective distortion. */
  a=quad[1];b=quad[2];d=quad[4]
  p=.array~new
  do j=1 to 3
    p~append(a[j]+h*(b[j]-a[j])+v*(d[j]-a[j]))
  end
  return camera~project(p)
::method squaredDistance private
  use strict arg a,b
  return (a[1]-b[1])**2+(a[2]-b[2])**2
::method inside private
  use strict arg camera,point
  return point[1]>=0 & point[1]<camera~width & point[2]>=0 & point[2]<camera~height

::requires 'ApronRoadGeometry.cls'

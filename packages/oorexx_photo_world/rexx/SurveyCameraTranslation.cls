/* Photo Survey World dev22: persistent image-point tracks and camera translation.
 *
 * Authority boundary:
 *   - observations/correspondence identity are Photo Survey World semantics;
 *   - reusable vector/matrix arithmetic and the linear solve are ooRexx Maths;
 *   - the solver never discovers image features and never changes a camera
 *     unless the caller explicitly applies the returned solution.
 */

::class SurveyTrackedImagePoint public
::attribute id get
::attribute photoId get
::attribute featureId get
::attribute u get
::attribute v get
::attribute weight get
::attribute source get
::attribute notes get
::method init
  expose id photoId featureId u v weight source notes
  use strict arg id,photoId,featureId,u,v,weight='1.0',source='MANUAL',notes=''
  if weight<=0 then raise syntax 88.900 array('positive image-point weight',weight)
  source=source~upper

::class SurveyFeatureTrack public
::attribute featureId get
::attribute observations get
::method init
  expose featureId observations
  use strict arg featureId
  observations=.directory~new
::method add
  expose featureId observations
  use strict arg observation
  if \observation~isA(.SurveyTrackedImagePoint) then -
    raise syntax 88.900 array('SurveyTrackedImagePoint',observation~class~id)
  if observation~featureId<>featureId then -
    raise syntax 88.900 array('matching feature id',featureId'/'observation~featureId)
  if observations~hasIndex(observation~photoId) then -
    raise syntax 88.900 array('one observation per photo for a point track',observation~photoId)
  observations[observation~photoId]=observation
  return observation
::method observation
  expose observations
  use strict arg photoId
  return observations[photoId]
::method photoCount
  expose observations
  return observations~items
::method photoIds
  expose observations
  return observations~allIndexes

/* One explicit known-world-point <-> image-point correspondence used for a
 * translation solve after camera intrinsics and orientation are supplied. */
::class SurveyKnownPointImageObservation public
::attribute id get
::attribute featureId get
::attribute worldPoint get
::attribute u get
::attribute v get
::attribute weight get
::attribute source get
::attribute notes get
::method init
  expose id featureId worldPoint u v weight source notes
  use strict arg id,featureId,worldPoint,u,v,weight='1.0',source='MANUAL',notes=''
  if \worldPoint~isA(.MathVector3) then -
    raise syntax 88.900 array('MathVector3 world point',worldPoint~class~id)
  if weight<=0 then raise syntax 88.900 array('positive correspondence weight',weight)
  source=source~upper

::class SurveyCameraTranslationSolution public
::attribute position get
::attribute rmsPerpendicularMetres get
::attribute observationCount get
::attribute totalWeight get
::attribute status get
::attribute basis get
::method init
  expose position rmsPerpendicularMetres observationCount totalWeight status basis
  use strict arg position,rmsPerpendicularMetres,observationCount,totalWeight,basis='KNOWN_POINTS_FIXED_ORIENTATION'
  status='SOLVED_TRANSLATION_ONLY'
::method applyTo
  expose position
  use strict arg camera
  camera~moveTo(position~x,position~y,position~z)
  return camera

::class SurveyCameraTranslationSolver public
::method solve class
  use strict arg camera,observations
  if observations~items<3 then -
    raise syntax 88.900 array('at least three known-point image observations',observations~items)
  ctx=camera~pose~context

  /* For a unit viewing direction d and known world point P, the camera centre C
   * lies on P-lambda*d.  Minimising perpendicular point-to-ray distance gives
   * sum(w*(I-dd^T))*C = sum(w*(I-dd^T)*P). */
  a11=0; a12=0; a13=0; a22=0; a23=0; a33=0
  b1=0; b2=0; b3=0; totalWeight=0
  do observation over observations
    if \observation~isA(.SurveyKnownPointImageObservation) then -
      raise syntax 88.900 array('SurveyKnownPointImageObservation',observation~class~id)
    ray=.SurveyCameraGeometry~pixelRay(camera,observation~u,observation~v)
    d=ray~direction
    dx=d~x; dy=d~y; dz=d~z
    m11=1-dx*dx; m12=-dx*dy; m13=-dx*dz
    m22=1-dy*dy; m23=-dy*dz; m33=1-dz*dz
    w=observation~weight
    p=observation~worldPoint
    a11=a11+w*m11; a12=a12+w*m12; a13=a13+w*m13
    a22=a22+w*m22; a23=a23+w*m23; a33=a33+w*m33
    b1=b1+w*(m11*p~x+m12*p~y+m13*p~z)
    b2=b2+w*(m12*p~x+m22*p~y+m23*p~z)
    b3=b3+w*(m13*p~x+m23*p~y+m33*p~z)
    totalWeight=totalWeight+w
  end
  if totalWeight=0 then raise syntax 88.900 array('positive total correspondence weight',totalWeight)

  normal=.Maths~matrix(.array~of( -
    .array~of(a11,a12,a13), -
    .array~of(a12,a22,a23), -
    .array~of(a13,a23,a33)),ctx)
  rhs=.Maths~vector(.array~of(b1,b2,b3),ctx)
  solved=normal~solve(rhs)
  position=.MathVector3~new(solved[1],solved[2],solved[3],ctx)

  squared=0
  do observation over observations
    ray=.SurveyCameraGeometry~pixelRay(camera,observation~u,observation~v)
    d=ray~direction
    q=position-observation~worldPoint
    along=q*d
    perpendicular=q-d*along
    r2=perpendicular*perpendicular
    squared=squared+observation~weight*r2
  end
  rms=.Maths~sqrt(squared/totalWeight,ctx)
  return .SurveyCameraTranslationSolution~new(position,rms,observations~items,totalWeight)

::requires 'SurveyBundle.cls'

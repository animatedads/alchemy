/* Photo Survey World dev25: explicit multi-view triangulation and parallax gate.
 *
 * Authority boundary:
 *   - feature identity and image observations are Photo Survey World semantics;
 *   - camera rays come from Photo Survey World camera geometry;
 *   - reusable matrix/vector arithmetic and the linear solve are ooRexx Maths;
 *   - the solver returns a hypothesis and never mutates SurveyWorld.
 */

::class SurveyCameraImagePointObservation public
::attribute id get
::attribute featureId get
::attribute camera get
::attribute u get
::attribute v get
::attribute weight get
::attribute source get
::attribute notes get
::method init
  expose id featureId camera u v weight source notes
  use strict arg id,featureId,camera,u,v,weight='1.0',source='MANUAL',notes=''
  if \camera~isA(.SurveyCamera) then -
    raise syntax 88.900 array('SurveyCamera',camera~class~id)
  if weight<=0 then raise syntax 88.900 array('positive image-point weight',weight)
  source=source~upper

::class SurveyTriangulatedPointSolution public
::attribute featureId get
::attribute point get
::attribute rmsPerpendicularMetres get
::attribute observationCount get
::attribute totalWeight get
::attribute minForwardMetres get
::attribute status get
::attribute basis get
::method init
  expose featureId point rmsPerpendicularMetres observationCount totalWeight minForwardMetres status basis
  use strict arg featureId,point,rmsPerpendicularMetres,observationCount,totalWeight,minForwardMetres,basis='MULTI_CAMERA_RAY_INTERSECTION',rejectedStatus=''
  if rejectedStatus<>'' then status=rejectedStatus
  else if minForwardMetres>0 then status='SOLVED_POINT'
  else status='REJECTED_CHEIRALITY'
::method accepted
  expose status
  return status='SOLVED_POINT'
::method asWorldPoint
  expose featureId point
  use strict arg confidence='0.5',notes='TRIANGULATED_POINT_HYPOTHESIS'
  if \self~accepted then raise syntax 88.900 array('accepted triangulation required',self~status)
  return .SurveyWorldPoint~new(featureId,point,'POINT',confidence,notes)

::class SurveyFeatureTriangulationSolver public
::method solveTrack class
  use strict arg track,cameras
  if \track~isA(.SurveyFeatureTrack) then -
    raise syntax 88.900 array('SurveyFeatureTrack',track~class~id)
  observations=.array~new
  do photoId over track~photoIds
    camera=cameras[photoId]
    if camera==.nil then -
      raise syntax 88.900 array('camera for tracked photo id',photoId)
    tracked=track~observation(photoId)
    observations~append(.SurveyCameraImagePointObservation~new( -
      tracked~id,track~featureId,camera,tracked~u,tracked~v,tracked~weight,tracked~source,tracked~notes))
  end
  return self~solve(track~featureId,observations)

::method solve class
  use strict arg featureId,observations
  numeric digits 50
  if observations~items<2 then -
    raise syntax 88.900 array('at least two camera image-point observations',observations~items)

  first=observations[1]
  if \first~isA(.SurveyCameraImagePointObservation) then -
    raise syntax 88.900 array('SurveyCameraImagePointObservation',first~class~id)
  ctx=first~camera~pose~context

  /* For each world ray C+t*d, a point P on the ray satisfies
   * (I-dd^T)(P-C)=0.  Weighted least squares therefore gives
   * sum(w*(I-dd^T))*P = sum(w*(I-dd^T)*C).
   * This is the world-point dual of the dev22 camera translation solve. */
  a11=0; a12=0; a13=0; a22=0; a23=0; a33=0
  b1=0; b2=0; b3=0; totalWeight=0
  directions=.array~new
  do observation over observations
    if \observation~isA(.SurveyCameraImagePointObservation) then -
      raise syntax 88.900 array('SurveyCameraImagePointObservation',observation~class~id)
    if observation~featureId<>featureId then -
      raise syntax 88.900 array('matching feature id',featureId'/'observation~featureId)
    ray=.SurveyCameraGeometry~pixelRay(observation~camera,observation~u,observation~v)
    d=ray~direction
    directions~append(d)
    dx=d~x; dy=d~y; dz=d~z
    m11=1-dx*dx; m12=-dx*dy; m13=-dx*dz
    m22=1-dy*dy; m23=-dy*dz; m33=1-dz*dz
    w=observation~weight
    c=ray~origin
    a11=a11+w*m11; a12=a12+w*m12; a13=a13+w*m13
    a22=a22+w*m22; a23=a23+w*m23; a33=a33+w*m33
    b1=b1+w*(m11*c~x+m12*c~y+m13*c~z)
    b2=b2+w*(m12*c~x+m22*c~y+m23*c~z)
    b3=b3+w*(m13*c~x+m23*c~y+m33*c~z)
    totalWeight=totalWeight+w
  end
  if totalWeight=0 then raise syntax 88.900 array('positive total observation weight',totalWeight)

  /* A tiny inter-ray angle makes point depth numerically unidentifiable.
   * Require at least one pair separated by sin(angle)^2 > 1e-6.
   * Dot/vector operations are Maths-owned; this gate owns survey policy.
   * Refuse before trying to invert a singular or ill-conditioned matrix. */
  enoughParallax=.false
  do i=1 to directions~items-1
    do j=i+1 to directions~items
      cosine=directions[i]*directions[j]
      if 1-cosine*cosine>'0.000001' then enoughParallax=.true
    end
  end
  if \enoughParallax then return .SurveyTriangulatedPointSolution~new( -
    featureId,.nil,.nil,observations~items,totalWeight,.nil, -
    'MULTI_CAMERA_RAY_INTERSECTION','REJECTED_LOW_PARALLAX')

  normal=.Maths~matrix(.array~of( -
    .array~of(a11,a12,a13), -
    .array~of(a12,a22,a23), -
    .array~of(a13,a23,a33)),ctx)
  rhs=.Maths~vector(.array~of(b1,b2,b3),ctx)
  solved=normal~solve(rhs)
  point=.MathVector3~new(solved[1],solved[2],solved[3],ctx)

  squared=0; minForward=.nil
  do observation over observations
    ray=.SurveyCameraGeometry~pixelRay(observation~camera,observation~u,observation~v)
    q=point-ray~origin
    forward=q*ray~direction
    if minForward==.nil then minForward=forward
    else if forward<minForward then minForward=forward
    perpendicular=q-ray~direction*forward
    r2=perpendicular*perpendicular
    squared=squared+observation~weight*r2
  end
  rms=.Maths~sqrt(squared/totalWeight,ctx)
  return .SurveyTriangulatedPointSolution~new(featureId,point,rms,observations~items,totalWeight,minForward)

::requires 'SurveyCameraTranslation.cls'

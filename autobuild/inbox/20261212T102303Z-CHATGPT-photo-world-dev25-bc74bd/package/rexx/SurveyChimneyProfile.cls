/* Six ordered, explicitly identified triangulated wall corners. The supplied
 * horizontal frame is a hypothesis; no image detector assigns corner identity.
 * All reusable vector operations are Maths-owned. No SurveyWorld mutation. */
::class SurveyChimneyProfile public
::attribute status get
::attribute dimensions get
::attribute maxOffAxisMetres get
::method init
  expose status dimensions maxOffAxisMetres
  use strict arg status, dimensions=.nil, maxOffAxisMetres=.nil
::method accepted
  expose status
  return status='PROFILE_HYPOTHESIS'

::class SurveyChimneyProfileSolver public
::method solve class
  use strict arg corners, along, inward, tolerance, rayTolerance
  numeric digits 50
  if corners~items<>6 then raise syntax 88.900 array('six ordered corners',corners~items)
  if tolerance<=0 then raise syntax 88.900 array('positive wall tolerance',tolerance)
  if rayTolerance<=0 then raise syntax 88.900 array('positive ray tolerance',rayTolerance)
  along=along~normalized
  inward=inward~normalized
  if (along*inward)~abs>0.000001 then raise syntax 88.900 array('orthogonal frame','not orthogonal')
  if along~z~abs>0.000001 then raise syntax 88.900 array('horizontal along axis',along~z)
  if inward~z~abs>0.000001 then raise syntax 88.900 array('horizontal inward axis',inward~z)
  ids=.directory~new
  do corner over corners
    if \corner~isA(.SurveyTriangulatedPointSolution) then raise syntax 88.900 array('triangulated corner',corner~class~id)
    if \corner~accepted then return .SurveyChimneyProfile~new('REJECTED_CORNER')
    if corner~rmsPerpendicularMetres>rayTolerance then return .SurveyChimneyProfile~new('REJECTED_RAY_RESIDUAL')
    if ids~hasIndex(corner~featureId) then return .SurveyChimneyProfile~new('REJECTED_DUPLICATE_CORNER')
    ids[corner~featureId]=.true
  end
  dims=.directory~new
  names=.array~of('LEFT_ALCOVE_WIDTH','LEFT_PROJECTION','BREAST_WIDTH','RIGHT_PROJECTION','RIGHT_ALCOVE_WIDTH')
  maxError=0
  do i=1 to 5
    delta=corners[i+1]~point-corners[i]~point
    if i//2=1 then do
      span=delta*along
      offAxis=delta-along*span
    end
    else do
      span=delta*inward
      offAxis=delta-inward*span
      if i=4 then span=-span
    end
    if span<=0 then return .SurveyChimneyProfile~new('REJECTED_TOPOLOGY')
    offLength=.Maths~sqrt(offAxis*offAxis,along~context)
    maxError=max(maxError,offLength)
    if offLength>tolerance then return .SurveyChimneyProfile~new('REJECTED_OFF_AXIS',.nil,maxError)
    dims[names[i]]=span
  end
  return .SurveyChimneyProfile~new('PROFILE_HYPOTHESIS',dims,maxError)
::requires 'SurveyFeatureTriangulation.cls'

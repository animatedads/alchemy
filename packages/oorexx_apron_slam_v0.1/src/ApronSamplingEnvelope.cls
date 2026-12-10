/* Apron SLAM v0.1-dev5 — conservative plate sampling across camera hypotheses.
 * This module accepts only model geometry, anonymised fit scores and nominal
 * exposure. No video, plate text, pixels, registration or biometric material.
 * It does NOT estimate OCR confidence or P(registration | frames).
 * Reuses ApronPlateSamplingGate rather than duplicating physical maths.
 */
::options digits 30

::class ApronEnvelopeResult public
::attribute status get
::attribute reason get
::attribute plausibleCount get
::attribute excludedCount get
::attribute minimumGlyphWidth2 get
::attribute minimumStrokeWidth2 get
::attribute maximumSmear2 get
::method init
  expose status reason plausibleCount excludedCount minimumGlyphWidth2 minimumStrokeWidth2 maximumSmear2
  use strict arg state,explanation,count,excluded,glyph2,stroke2,smear2
  status=state;reason=explanation;plausibleCount=count;excludedCount=excluded
  minimumGlyphWidth2=glyph2;minimumStrokeWidth2=stroke2;maximumSmear2=smear2

::class ApronSamplingEnvelope public
::method evaluate
  use strict arg fit,hypotheses,track,seconds,exposureUs=.nil,costDelta=.5,maxCost=9
  if \fit~isA(.ApronCalibrationResult) | \hypotheses~isA(.Array) | -
     \track~isA(.ApronCalibrationTrack) | \datatype(seconds,'N') | seconds<0 | -
     \datatype(costDelta,'N') | costDelta<0 | -
     \datatype(maxCost,'N') | maxCost<=0 then -
    raise syntax 88.900 array('fit, camera hypotheses, track and bounded sampling policy required')
  if fit~status='INSUFFICIENT' | fit~status='HIGH_RESIDUAL' then -
    return .ApronEnvelopeResult~new('GEOMETRY_REJECTED','source geometry not admitted',0,0,.nil,.nil,.nil)
  if fit~scores~items=0 then -
    return .ApronEnvelopeResult~new('GEOMETRY_REJECTED','no fitted camera models',0,0,.nil,.nil,.nil)
  models=.directory~new
  do h over hypotheses
    if \h~isA(.ApronRoadHypothesis) then raise syntax 88.900 array('invalid model hypothesis')
    if models~hasIndex(h~label) then raise syntax 88.900 array('duplicate model label')
    models[h~label]=h~scene
  end
  allScores=fit~scores
  bestCost=allScores[1]~normalizedCost
  gate=.ApronPlateSamplingGate~new
  count=0;excluded=0;minGlyph=.nil;minStroke=.nil;maxSmear=.nil
  undersampled=.false;unknownExposure=.false;motionDominated=.false;outOfFrame=.false
  do score over allScores
    if score~normalizedCost>bestCost+costDelta | score~normalizedCost>maxCost then do
      excluded+=1
      iterate
    end
    if \models~hasIndex(score~label) then -
      raise syntax 88.900 array('fit result has no corresponding geometry',score~label)
    scene=models[score~label]
    if \self~plateFullyVisible(scene,seconds) then outOfFrame=.true
    verdict=gate~evaluate(scene,seconds,exposureUs)
    count+=1
    if minGlyph==.nil then minGlyph=verdict~characterWidthSquared
    else minGlyph=min(minGlyph,verdict~characterWidthSquared)
    if minStroke==.nil then minStroke=verdict~strokeWidthSquared
    else minStroke=min(minStroke,verdict~strokeWidthSquared)
    if verdict~exposureSmearSquared\==.nil then do
      if maxSmear==.nil then maxSmear=verdict~exposureSmearSquared
      else maxSmear=max(maxSmear,verdict~exposureSmearSquared)
    end
    select
      when verdict~status='UNDERSAMPLED' then undersampled=.true
      when verdict~status='EXPOSURE_UNKNOWN' then unknownExposure=.true
      when verdict~status='MOTION_DOMINATED' then motionDominated=.true
      when verdict~status='GEOMETRICALLY_SAMPLED' then nop
      otherwise raise syntax 88.900 array('unknown sampling gate verdict',verdict~status)
    end
  end
  if count=0 then -
    return .ApronEnvelopeResult~new('NO_PLAUSIBLE_MODEL','all fitted models exceed residual policy',0,excluded,.nil,.nil,.nil)
  /* Worst plausible case dominates; a good single model is not a pass. */
  if outOfFrame then state='OUT_OF_FRAME_POSSIBLE'
  else if undersampled then state='UNDERSAMPLED_POSSIBLE'
  else if unknownExposure then state='EXPOSURE_UNKNOWN'
  else if motionDominated then state='MOTION_DOMINATED_POSSIBLE'
  else if fit~status<>'MODEL_CONSISTENT' | \self~hasSurveyBaseline(track) then -
    state='CALIBRATION_UNQUALIFIED'
  else state='GEOMETRY_SAMPLED_ONLY'
  return .ApronEnvelopeResult~new(state, -
    'model-envelope sampling only: NOT registration read likelihood', -
    count,excluded,minGlyph,minStroke,maxSmear)
::method plateFullyVisible private
  use strict arg scene,seconds
  quad=scene~projectedPlateAt(seconds)
  do pt over quad
    if pt[1]<0 | pt[1]>=scene~camera~width | -
       pt[2]<0 | pt[2]>=scene~camera~height then return .false
  end
  return .true
::method hasSurveyBaseline private
  use strict arg track
  n=0;minimum=.nil;maximum=.nil
  do a over track~anchors
    if a~basis<>'SURVEYED' then iterate
    n+=1
    if minimum==.nil then do
      minimum=a~worldX;maximum=a~worldX
    end
    else do
      minimum=min(minimum,a~worldX);maximum=max(maximum,a~worldX)
    end
  end
  /* Two independent road stations are a necessary, NOT sufficient, metric
     constraint. A single cross-section is explicitly insufficient. */
  if n<2 then return .false
  return maximum-minimum>=2

::requires 'ApronRoadCalibration.cls'

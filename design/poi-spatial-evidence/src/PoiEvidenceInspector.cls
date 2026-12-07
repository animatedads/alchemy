/* POI evidence inspector: projection only; never upgrades an assertion.
 * All data is supplied by the case authority and media resolver.
 */
::class PoiEvidenceInspector public
::method selected
  expose selected
  if selected == .nil then return .nil
  return selected~copy
::method init
  expose selected
  selected = .nil
::method inspect
  expose selected
  use strict arg observation, sourceIntegrity, spatialPrecision, temporalPrecision, identityStatus, methodStatus, contradictionStatus
  if \observation~isA(.PoiSceneObservation) then
    raise syntax 93.900 array ('PoiSceneObservation required')
  details = .directory~new
  details['recordId'] = observation~recordId
  details['subjectId'] = observation~subjectId
  details['placeId'] = observation~placeId
  details['dateExpression'] = observation~dateExpression
  details['timeResolution'] = observation~timeResolution
  details['evidenceRef'] = observation~evidenceRef
  details['methodRunRef'] = observation~methodRunRef
  details['reviewState'] = observation~reviewState
  details['relationClass'] = observation~relationClass
  details['sourceIntegrity'] = sourceIntegrity
  details['spatialPrecision'] = spatialPrecision
  details['temporalPrecision'] = temporalPrecision
  details['identityStatus'] = identityStatus
  details['methodStatus'] = methodStatus
  details['contradictionStatus'] = contradictionStatus
  details['reproducibility'] = 'NOT_EVALUATED'
  details['contactProven'] = .false
  selected = details~copy
  return details
::method clear
  expose selected
  selected = .nil

::requires 'PoiSceneProjection.cls'

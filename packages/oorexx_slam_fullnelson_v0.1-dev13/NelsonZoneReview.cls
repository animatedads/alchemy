/* Architecture Tom Dyer; implementation ChatGPT.
 * Advisory, resident-only review against the host's live StorageZoneBook.
 * No policy mutation, evidence staging, access decision, or release. */
::class NelsonZoneReview public
::constant module_version '0.1-dev1'
::method init
  expose book
  use strict arg book
::method review
  expose book
  use strict arg bound,ref,route,policyRevision,operation,routeRevision
  signal on any name unavailable
  if book==.nil | ref==.nil then return 'AUTHORITY_UNAVAILABLE'
  if \bound~isA(.NelsonBoundEvidence) then return 'BINDING_REQUIRED'
  if \bound~sameContext(ref~digest,ref~objectId,policyRevision,operation,routeRevision) then return 'BINDING_MISMATCH'
  if \route~isA(.Array) then return 'ROUTE_REQUIRED'
  if route~items=0 | route~items<>route~size then return 'ROUTE_REQUIRED'
  route=route~copy
  do endpointId over route
    if \endpointId~isA(.String) then return 'ROUTE_REQUIRED'
    if endpointId=='' then return 'ROUTE_REQUIRED'
  end
  generation=book~generation
  if \book~check(ref,route)~allowed then return 'STORAGE_ZONE_DENIED'
  a=bound~assessment
  if \a~isA(.NelsonAssessment) then return 'ASSESSMENT_REQUIRED'
  if a~coverage\=='ASCII_TEXT_ONLY' then return 'COVERAGE_REVIEW_REQUIRED'
  marked=.false
  do key over a~findings~allIndexes
    if key~left(5)=='MARK_' & key\=='MARK_UNCLASSIFIED' then marked=.true
  end
  ceiling=a~countryCeiling
  if marked & ceiling~items=0 then return 'MARKING_REVIEW_REQUIRED'
  if ceiling~items>0 then do
    do endpointId over route
      ep=book~endpoint(endpointId)
      if ep==.nil then return 'STORAGE_ZONE_DENIED'
      if ep~countries=='' then return 'STORAGE_ZONE_DENIED'
      do country over ep~countries~space~makeArray(' ')
        if \ceiling~hasItem(country) then return 'MARKING_ZONE_CONFLICT'
      end
    end
  end
  if \book~check(ref,route)~allowed then return 'STORAGE_ZONE_DENIED'
  if book~generation\==generation then return 'ZONE_STATE_CHANGED'
  return 'CONSISTENT_LOCAL'
unavailable:
  return 'AUTHORITY_UNAVAILABLE'
::method permitted
  return .false
::requires 'NelsonBinding.cls'

/* Architecture Tom Dyer; implementation ChatGPT GPT-6.2.
 * Resident advisory session, not a permission or signed attestation.
 * Construct only inside the trusted host, never from a remote request.
 * Any observed authority/context change permanently retires this session. */
::class NelsonReviewSession public
::constant module_version '0.1-dev1'
::method init
  expose book bound ref route policy operation routeRevision generation retired
  use strict arg book,bound,ref,route,policy,operation,routeRevision
  retired=.true
  signal on any name unavailable
  if book==.nil then return
  if \route~isA(.Array) then return
  route=route~copy
  generation=book~generation
  if .NelsonZoneReview~new(book)~review(bound,ref,route,policy,operation,routeRevision)\=='CONSISTENT_LOCAL' then return
  if book~generation\==generation then return
  retired=.false
unavailable:
  return
::method recheck
  expose book bound ref route policy operation routeRevision generation retired
  use strict arg currentRef,currentRoute,currentPolicy,currentOperation,currentRouteRevision
  if retired then return 'SESSION_RETIRED'
  signal on any name invalid
  if currentPolicy\==policy | currentOperation\==operation | currentRouteRevision\==routeRevision then signal invalid
  if \currentRoute~isA(.Array) then signal invalid
  if currentRoute~size\==route~size | currentRoute~items\==route~items then signal invalid
  do i=1 to route~size
    if \currentRoute~hasIndex(i) then signal invalid
    if currentRoute[i]\==route[i] then signal invalid
  end
  if currentRef~objectId\==ref~objectId | currentRef~digest\==ref~digest then signal invalid
  if book~generation\==generation then signal invalid
  result=.NelsonZoneReview~new(book)~review(bound,currentRef,route,currentPolicy,currentOperation,currentRouteRevision)
  if result\=='CONSISTENT_LOCAL' then signal invalid
  if book~generation\==generation then signal invalid
  return 'CONSISTENT_LOCAL'
invalid:
  retired=.true
  return 'SESSION_RETIRED'
::method retire
  expose retired
  retired=.true
  return 'SESSION_RETIRED'
::method permitted
  return .false
::requires 'NelsonZoneReview.cls'

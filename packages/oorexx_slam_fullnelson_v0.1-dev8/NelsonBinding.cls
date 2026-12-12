/* Architecture Tom Dyer; implementation ChatGPT GPT-6.2.
   Evidence binding only. The composing trusted host supplies the local digest
   provider and the authoritative immutable source/policy/route revisions.
   No policy authentication or release capability is implemented here. */
::class NelsonBoundScanner public
::constant module_version '0.1-dev1'
::method init
  expose provider
  use strict arg provider
::method inspectPinned
  expose provider
  use strict arg data, expectedDigest, sourceRevision, policyRevision, operation, routeRevision
  if \data~isA(.String) then return .NelsonBoundEvidence~new('INVALID_INPUT')
  if data~length>.FullNelson~MAX_BYTES then return .NelsonBoundEvidence~new('BYTE_LIMIT')
  if \validDigest(expectedDigest) then return .NelsonBoundEvidence~new('INVALID_DIGEST')
  do id over .array~of(sourceRevision,policyRevision,operation,routeRevision)
    if \validId(id) then return .NelsonBoundEvidence~new('INVALID_CONTEXT')
  end
  if provider==.nil then return .NelsonBoundEvidence~new('DIGEST_UNAVAILABLE')
  signal on any name digestFailure
  actual=provider~sha256(data)
  if \validDigest(actual) then return .NelsonBoundEvidence~new('DIGEST_UNAVAILABLE')
  if actual~upper\==expectedDigest~upper then return .NelsonBoundEvidence~new('DIGEST_MISMATCH')
  a=.FullNelson~new~inspect(data)
  signal off any
  return .NelsonBoundEvidence~new('BOUND_LOCAL',actual~lower,sourceRevision,policyRevision,operation,routeRevision,a)
digestFailure:
  return .NelsonBoundEvidence~new('INSPECTION_UNAVAILABLE')
::class NelsonBoundEvidence public
::constant module_version '0.1-dev1'
::method init
  expose status digest sourceRevision policyRevision operation routeRevision assessment
  use strict arg status,digest='',sourceRevision='',policyRevision='',operation='',routeRevision='',assessment=.nil
::attribute status get
::attribute digest get
::attribute sourceRevision get
::attribute policyRevision get
::attribute operation get
::attribute routeRevision get
::attribute assessment get
::method sameContext
  expose status digest sourceRevision policyRevision operation routeRevision
  use strict arg currentDigest,currentSource,currentPolicy,currentOperation,currentRoute
  if status\=='BOUND_LOCAL' then return .false
  if \validDigest(currentDigest) then return .false
  do id over .array~of(currentSource,currentPolicy,currentOperation,currentRoute)
    if \validId(id) then return .false
  end
  return digest==currentDigest~lower & sourceRevision==currentSource & policyRevision==currentPolicy & operation==currentOperation & routeRevision==currentRoute
::method permitted
  return .false
::routine validDigest
  use strict arg s
  if \s~isA(.String) then return .false
  return s~length==64 & s~upper~verify('0123456789ABCDEF')==0
::routine validId
  use strict arg s
  if \s~isA(.String) then return .false
  return s~length>0 & s~length<=128 & s~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._:-')==0
::requires 'FullNelson.cls'

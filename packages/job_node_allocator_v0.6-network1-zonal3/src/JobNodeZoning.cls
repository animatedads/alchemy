/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Zone policy belongs to data authorities, not the scheduler or caller.
 * Country IDs are resolved by the estate authority. No geography inference.
 */
::options digits 30

::class JobNodeZoneConstraint public
::constant module_version "0.6-network1-zonal3"
::attribute resourceRef get
::method init
  expose resourceRef allowed
  use strict arg resourceRef,zones
  call zoneText resourceRef
  allowed=zoneSet(zones)
  if allowed~items=0 then raise syntax 88.900 array("No permitted zones for resource")
::method allowedZones
  expose allowed
  return allowed~copy
::method canonical
  expose resourceRef allowed
  return zonePart(resourceRef)||zoneParts(allowed)

::class JobNodeDataZonePolicy public
::constant module_version "0.6-network1-zonal3"
::attribute policyRef get
::attribute revision get
::attribute jobId get
::attribute ownerNodeId get
::attribute validUntil get
::attribute proofRef get
::method init
  expose policyRef revision jobId ownerNodeId validUntil proofRef constraints
  use strict arg policyRef,revision,jobId,ownerNodeId,validUntil,proofRef,items
  do v over .array~of(policyRef,jobId,ownerNodeId,proofRef)
    call zoneText v
  end
  call zonePositive revision
  call zonePositive validUntil
  if items~class\==.array then raise syntax 88.900 array("Explicit data constraints required")
  if items~dimension\=1 | items~items=0 | items~items>4096 | items~size\=items~items then raise syntax 88.900 array("Complete nonempty data manifest required")
  constraints=.table~new
  do item over items
    if item~class\==.JobNodeZoneConstraint then raise syntax 88.900 array("Zone constraint required")
    if constraints~hasIndex(item~resourceRef) then raise syntax 88.900 array("Duplicate data resource")
    constraints[item~resourceRef]=item
  end
::method permittedZones
  expose constraints
  zones=.nil
  do item over constraints~allItems
    allowed=item~allowedZones
    if zones==.nil then zones=allowed
    else do
      do k over zones~allIndexes
        if \allowed~hasIndex(k) then zones~remove(k)
      end
    end
  end
  return zones
::method canonical
  expose policyRef revision jobId ownerNodeId validUntil proofRef constraints
  out=zonePart("job.node.data.zone.policy/1")||zonePart(policyRef)||zonePart(revision)||zonePart(jobId)||zonePart(ownerNodeId)||zonePart(validUntil)||zonePart(proofRef)
  keys=constraints~allIndexes; keys~sort
  out=out||zonePart(keys~items)
  do k over keys
    out=out||zonePart(constraints[k]~canonical)
  end
  return out
::method digest
  return .SHA256~new(self~canonical)~digest~upper

/* Authority-attested scope for all actual processing/memory/storage and
 * transit locations, including intermediate, cache, swap, logs and results.
 * LOCAL_ONLY is explicit and cannot hide other physical locations. */
::class JobNodeZoneRouteEvidence public
::constant module_version "0.6-network1-zonal3"
::attribute requestDigest get
::attribute nodeId get
::attribute capabilityGeneration get

::attribute routeMode get
::attribute validUntil get
::attribute proofRef get
::method init
  expose requestDigest nodeId capabilityGeneration execution routeMode validUntil proofRef memory storage transit
  use strict arg requestDigest,nodeId,capabilityGeneration,executionZones,memoryZones,storageZones,transitZones,routeMode,validUntil,proofRef
  if \zoneDigest(requestDigest) then raise syntax 88.900 array("Exact request digest required")
  call zoneText nodeId
  call zoneText proofRef
  call zonePositive capabilityGeneration
  call zonePositive validUntil
  execution=zoneSet(executionZones)
  memory=zoneSet(memoryZones); storage=zoneSet(storageZones); transit=zoneSet(transitZones)
  if execution~items=0 | storage~items=0 then raise syntax 88.900 array("Complete execution and storage route required")
  do k over execution~allIndexes
    if \memory~hasIndex(k) then raise syntax 88.900 array("Complete memory footprint required")
  end
  select
    when routeMode=="LOCAL_ONLY" then do
      if memory~items\=execution~items | storage~items\=execution~items | transit~items\=0 then raise syntax 88.900 array("Local-only route contains a remote location")
      do k over execution~allIndexes
        if \storage~hasIndex(k) then raise syntax 88.900 array("Local-only storage footprint differs")
      end
    end
    when routeMode=="NETWORK" then do
      if transit~items=0 then raise syntax 88.900 array("Network transit zones unknown")
    end
    otherwise raise syntax 88.900 array("Explicit route mode required")
  end
::method executionZones
  expose execution
  return execution~copy
::method memoryZones
  expose memory
  return memory~copy
::method storageZones
  expose storage
  return storage~copy
::method transitZones
  expose transit
  return transit~copy

/* Implementations must obtain verified data policy and node/route evidence
 * from the estate's trusted authorities, including Storage and Memory Fabric.
 * These methods are never exposed as caller-provided network fields. */
::class JobNodeZoneAuthority public
::constant module_version "0.6-network1-zonal3"
::method policyFor abstract
::method routeFor abstract
::method knownCountry abstract

/* Infrastructure composition: a protected logical resource scope is bound
 * to a physical country ceiling supplied by the trusted bootstrap. This
 * does not grant a role or change any Storage/Memory data manifest.
 * Role membership/permission is decided by ApplicationAuthorization. */
::class JobNodeScopedZoneAuthority subclass JobNodeZoneAuthority public
::attribute logicalScope get
::method init
  expose delegate logicalScope countries
  use strict arg delegate,logicalScope,allowedCountries
  if \delegate~isA(.JobNodeZoneAuthority) then raise syntax 88.900 array("Data authority required")
  call zoneText logicalScope
  if logicalScope\==logicalScope~upper | logicalScope~pos("*")>0 | logicalScope~pos("{")>0 | logicalScope~pos("}")>0 then raise syntax 88.900 array("Exact logical role scope required")
  countries=zoneSet(allowedCountries)
  if countries~items=0 then raise syntax 88.900 array("Explicit country ceiling required")
  do k over countries~allIndexes
    if delegate~knownCountry(k)\==.true then raise syntax 88.900 array("Unknown country in scope ceiling")
  end
::method knownCountry
  expose delegate
  use strict arg k
  return delegate~knownCountry(k)
::method policyFor
  expose delegate
  use strict arg placementRequest,nowEpochMs
  return delegate~policyFor(placementRequest,nowEpochMs)
::method routeFor
  expose delegate
  use strict arg placementRequest,capability,nowEpochMs
  return delegate~routeFor(placementRequest,capability,nowEpochMs)
::method permitsRoute
  expose countries
  use strict arg route
  if route~class\==.JobNodeZoneRouteEvidence then return .false
  do footprint over .array~of(route~executionZones,route~memoryZones,route~storageZones,route~transitZones)
    do k over footprint~allIndexes
      if \countries~hasIndex(k) then return .false
    end
  end
  return .true

::class JobNodeZoneDecision public
::constant module_version "0.6-network1-zonal3"
::attribute reasons get
::attribute validUntil get
::method init
  expose reasons validUntil
  use strict arg reasons,validUntil=0
::method deny class
  use strict arg code
  return self~new(.array~of(code),0)

::class JobNodeZoneGate public
::constant module_version "0.6-network1-zonal3"
::method init
  expose authority
  use strict arg authority
  if \authority~isA(.JobNodeZoneAuthority) then raise syntax 88.900 array("Trusted zone authority required")
::method logicalScope
  expose authority
  if authority~class\==.JobNodeScopedZoneAuthority then return ""
  return authority~logicalScope
::method evaluate
  expose authority
  use strict arg request,capability,nowEpochMs
  signal on syntax name unavailable
  if request~zonePolicyDigest=="" then return .JobNodeZoneDecision~deny("DATA_ZONE_POLICY_REQUIRED")
  if \zoneDigest(request~zonePolicyDigest) then return .JobNodeZoneDecision~deny("DATA_ZONE_POLICY_INVALID")
  if \datatype(nowEpochMs,"W") | nowEpochMs<1 then return .JobNodeZoneDecision~deny("DATA_ZONE_CLOCK_UNVERIFIED")
  policy=authority~policyFor(request,nowEpochMs)
  if policy==.nil then return .JobNodeZoneDecision~deny("DATA_ZONE_POLICY_UNKNOWN")
  if policy~class\==.JobNodeDataZonePolicy then return .JobNodeZoneDecision~deny("DATA_ZONE_POLICY_UNVERIFIED")
  if policy~jobId\==request~jobId | policy~ownerNodeId\==request~ownerNodeId then return .JobNodeZoneDecision~deny("DATA_ZONE_POLICY_IDENTITY_MISMATCH")
  if policy~digest\==request~zonePolicyDigest then return .JobNodeZoneDecision~deny("DATA_ZONE_POLICY_CHANGED")
  if nowEpochMs>=policy~validUntil then return .JobNodeZoneDecision~deny("DATA_ZONE_POLICY_EXPIRED")
  allowed=policy~permittedZones
  if allowed~items=0 then return .JobNodeZoneDecision~deny("DATA_ZONE_INTERSECTION_EMPTY")
  route=authority~routeFor(request,capability,nowEpochMs)
  if route==.nil then return .JobNodeZoneDecision~deny("DATA_ZONE_ROUTE_UNKNOWN")
  if route~class\==.JobNodeZoneRouteEvidence then return .JobNodeZoneDecision~deny("DATA_ZONE_ROUTE_UNVERIFIED")
  if route~requestDigest\==.SHA256~new(request~canonical)~digest~upper then return .JobNodeZoneDecision~deny("DATA_ZONE_ROUTE_REQUEST_MISMATCH")
  if route~nodeId\==capability~nodeId | route~capabilityGeneration\==capability~generation then return .JobNodeZoneDecision~deny("DATA_ZONE_ROUTE_NODE_MISMATCH")
  if nowEpochMs>=route~validUntil then return .JobNodeZoneDecision~deny("DATA_ZONE_ROUTE_EXPIRED")
  do k over allowed~allIndexes
    if authority~knownCountry(k)\==.true then return .JobNodeZoneDecision~deny("DATA_ZONE_COUNTRY_UNKNOWN")
  end
  do footprint over .array~of(route~executionZones,route~memoryZones,route~storageZones,route~transitZones)
    do k over footprint~allIndexes
      if authority~knownCountry(k)\==.true then return .JobNodeZoneDecision~deny("DATA_ZONE_COUNTRY_UNKNOWN")
    end
  end
  reasons=.array~new
  if authority~class==.JobNodeScopedZoneAuthority then if \authority~permitsRoute(route) then reasons~append("ROLE_SCOPE_ZONE_DENIED")
  do k over route~executionZones~allIndexes
    if \allowed~hasIndex(k) then do
      reasons~append("DATA_ZONE_EXECUTION_DENIED"); leave
    end
  end
  do k over route~memoryZones~allIndexes
    if \allowed~hasIndex(k) then do
      reasons~append("DATA_ZONE_MEMORY_DENIED"); leave
    end
  end
  do k over route~storageZones~allIndexes
    if \allowed~hasIndex(k) then do
      reasons~append("DATA_ZONE_STORAGE_DENIED"); leave
    end
  end
  do k over route~transitZones~allIndexes
    if \allowed~hasIndex(k) then do
      reasons~append("DATA_ZONE_TRANSIT_DENIED"); leave
    end
  end
  return .JobNodeZoneDecision~new(reasons,min(policy~validUntil,route~validUntil))
unavailable:
  return .JobNodeZoneDecision~deny("DATA_ZONE_AUTHORITY_UNAVAILABLE")

::routine zoneSet
  use strict arg values
  if values~class\==.array then raise syntax 88.900 array("Explicit zone array required")
  if values~dimension>1 | values~items>1024 | values~size\=values~items then raise syntax 88.900 array("Dense zone array required")
  d=.directory~new
  do z over values
    call zoneId z
    if d~hasIndex(z) then raise syntax 88.900 array("Duplicate zone")
    d[z]=.true
  end
  return d
::routine zoneId
  use strict arg z
  if z~class\==.string then raise syntax 88.900 array("Zone ID must be scalar")
  if length(z)\=2 | verify(z,"ABCDEFGHIJKLMNOPQRSTUVWXYZ")\=0 then raise syntax 88.900 array("Canonical country code required")
::routine zoneText
  use strict arg v
  if v~class\==.string then raise syntax 88.900 array("Scalar identity required")
  if length(v)<1 | length(v)>2048 then raise syntax 88.900 array("Nonempty bounded identity required")
::routine zonePositive
  use strict arg v
  if v~class\==.string then raise syntax 88.900 array("Canonical positive integer required")
  if \datatype(v,"W") | v<1 | verify(v,"0123456789")\=0 | left(v,1)=="0" then raise syntax 88.900 array("Canonical positive integer required")
::routine zoneDigest
  use strict arg v
  if v~class\==.string then return .false
  return length(v)=64 & verify(v,"0123456789ABCDEF")=0
::routine zonePart
  use strict arg v
  return length(v)||":"||v
::routine zoneParts
  use strict arg zones
  keys=zones~allIndexes; keys~sort
  out=zonePart(keys~items)
  do k over keys
    out=out||zonePart(k)
  end
  return out

::requires "crypto.cls"

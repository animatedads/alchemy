/* Native deterministic fixtures. No actual residency or legal proof asserted. */
numeric digits 30
now=1796666400000
clock=.FixtureClock~new(now)
reg=.NodeCapabilityRegistry~new
/* US node is deliberately faster and advertises a UK logical jurisdiction.
   Physical route evidence, not a VPN/jurisdiction tag, decides residency. */
capUk=.NodeCapabilityStatement~new("NODE-GB",1,"uk-proof",.array~of("UK"),.nil,.nil,.nil,.nil,.array~of("OOREXX"),.nil,"X86_64",8192,10000,2,"r1")
capEu=.NodeCapabilityStatement~new("NODE-DE",1,"eu-proof",.array~of("UK"),.nil,.nil,.nil,.nil,.array~of("OOREXX"),.nil,"X86_64",8192,10000,4,"r1")
capUs=.NodeCapabilityStatement~new("NODE-US",1,"us-proof",.array~of("UK"),.nil,.nil,.nil,.nil,.array~of("OOREXX"),.nil,"X86_64",65536,100000,32,"r1")
do c over .array~of(capUk,capEu,capUs)
  call check reg~advertiseCapability(c),"capability" c~nodeId
  call check reg~observeCapacity(.NodeCapacityObservation~new(c~nodeId,1,1,now,now+500000,4096,5000,c~cpuUnits,c~cpuUnits*1000000,0,0,"capacity-proof")),"capacity" c~nodeId
end
auth=.FixtureZoneAuthority~new
elig=.JobNodeEligibilityPolicy~new(.nil,auth)
placement=.JobNodePlacementPolicy~new
own=.JobNodeOwnershipRegistry~new
alloc=.JobNodeAllocator~new(reg,elig,placement,.nil,.FixtureProof~new,"zones-1",.nil,own,clock)
req=.JobNodeRequirement~new(.array~of("UK"),.nil,.nil,.nil,.nil,.array~of("OOREXX"))
/* Two independent data authorities restrict differently. Result inherits
   both constraints; the intersection is exactly UK. */
c1=.JobNodeZoneConstraint~new("storage:source-a",.array~of("GB","DE"))
c2=.JobNodeZoneConstraint~new("memory:source-b",.array~of("GB"))
policy=.JobNodeDataZonePolicy~new("manifest-1",1,"J-1","OWNER",now+60000,"policy-proof",.array~of(c1,c2))
auth~policy=policy
auth~expiry=now+20000
pr=.JobPlacementRequest~new("J-1",req,"OWNER",0,0,0,.nil,policy~digest)
call check policy~permittedZones~items=1 & policy~permittedZones~hasIndex("GB"),"intersection not union"
rev=.JobNodeDataZonePolicy~new("manifest-1",1,"J-1","OWNER",now+60000,"policy-proof",.array~of(c2,c1))
call check rev~digest==policy~digest,"canonical manifest independent of resource order"
copy=c1~allowedZones; copy["US"]=.true
call check \c1~allowedZones~hasIndex("US"),"immutable constraint"
call check .JobNodeNetworkCodec~decodePlacementRequest(.JobNodeNetworkCodec~encodePlacementRequest(pr))~canonical==pr~canonical,"wire preserves exact zoning digest"
legacy=.JobPlacementRequest~new("J-1",req,"OWNER")
call check \alloc~allocate(legacy,now)~placed,"strict allocator refuses missing manifest"
legacyalloc=.JobNodeAllocator~new(reg)
call check \legacyalloc~allocate(pr,now)~placed,"legacy allocator refuses zoned request"
a=elig~assess(pr,capUs,reg~capacity("NODE-US"),now)
call check \a~eligible & has(a,"DATA_ZONE_EXECUTION_DENIED"),"US is refused regardless of UK jurisdiction label"
a=elig~assess(pr,capEu,reg~capacity("NODE-DE"),now)
call check \a~eligible & has(a,"DATA_ZONE_EXECUTION_DENIED"),"EU excluded by UK-only input"
auth~mode="MULTI_COUNTRY"
a=elig~assess(pr,capUk,reg~capacity("NODE-GB"),now)
call check \a~eligible & has(a,"DATA_ZONE_EXECUTION_DENIED"),"multi-country endpoint refuses any disallowed country"
auth~mode="BAD_MEMORY"
a=elig~assess(pr,capUk,reg~capacity("NODE-GB"),now)
call check \a~eligible & has(a,"DATA_ZONE_MEMORY_DENIED"),"remote RAM cannot escape zone"
auth~mode="BAD_STORAGE"
a=elig~assess(pr,capUk,reg~capacity("NODE-GB"),now)
call check \a~eligible & has(a,"DATA_ZONE_STORAGE_DENIED"),"remote cache/swap/result cannot escape zone"
auth~mode="BAD_TRANSIT"
a=elig~assess(pr,capUk,reg~capacity("NODE-GB"),now)
call check \a~eligible & has(a,"DATA_ZONE_TRANSIT_DENIED"),"remote transit disallowed"
auth~mode="MISSING"
call check \alloc~allocate(pr,now)~placed,"unknown route fails closed"
auth~mode="WRONG_NODE"
call check has(elig~assess(pr,capUk,reg~capacity("NODE-GB"),now),"DATA_ZONE_ROUTE_NODE_MISMATCH"),"route bound to node"
auth~mode="WRONG_REQUEST"
call check has(elig~assess(pr,capUk,reg~capacity("NODE-GB"),now),"DATA_ZONE_ROUTE_REQUEST_MISMATCH"),"route bound to exact request"
auth~mode="ERROR"
call check has(elig~assess(pr,capUk,reg~capacity("NODE-GB"),now),"DATA_ZONE_AUTHORITY_UNAVAILABLE"),"authority error fails closed"
auth~mode="LOCAL"
d=alloc~allocate(pr,1,120000)
call check d~placed & d~lease~nodeId=="NODE-GB","lower-scoring UK node wins hard eligibility"
lease=d~lease
call check lease~issuedEpochMs=now,"caller time ignored"
call check lease~expiresEpochMs=now+20000,"lease bounded by zoning evidence validity"
call check alloc~verifyLease(lease,pr,1),"verified lease"
auth~expiry=now+10000
call check \alloc~verifyLease(lease,pr,1),"still-lawful route with shorter attestation invalidates existing lease"
shortened=alloc~renewPlacement(lease,pr,1,30000)
call check shortened~placed & shortened~lease~expiresEpochMs=now+10000,"renewal explicitly re-admits and caps shorter lease"
call check \alloc~verifyLease(lease,pr,1),"old lease cannot return after shorter renewal"
lease=shortened~lease
call check alloc~verifyLease(lease,pr,1),"shorter renewed lease valid"
auth~expiry=now+20000
auth~mode="BAD_TRANSIT"
call check \alloc~verifyLease(lease,pr,1),"current routing change revokes effective lease"
call check \alloc~renewPlacement(lease,pr,1,30000)~placed,"routing change blocks renewal"
auth~mode="LOCAL"
call check alloc~verifyLease(lease,pr,now),"valid route restored"
r=alloc~renewPlacement(lease,pr,1,30000)
call check r~placed,"valid renewal"
call check \alloc~verifyLease(lease,pr,now),"superseded lease denied"
call check \alloc~releasePlacement(lease),"superseded lease cannot release new lease"
lease=r~lease
call check alloc~verifyLease(lease,pr,now),"only renewed lease valid"
auth~policy=.JobNodeDataZonePolicy~new("manifest-1",2,"J-1","OWNER",now+60000,"policy-proof",.array~of(c1,c2))
call check \alloc~verifyLease(lease,pr,now),"new policy revision invalidates old digest"
auth~policy=policy
clock~nowEpochMs=now+20001
call check \alloc~verifyLease(lease,pr,1),"old caller time cannot revive lease"
call check \alloc~renewPlacement(lease,pr,1,30000)~placed,"expiry blocks renewal"
clock~nowEpochMs=now
call check alloc~releasePlacement(lease),"release"

disjoint=.JobNodeDataZonePolicy~new("manifest-2",1,"J-2","OWNER",now+60000,"proof",.array~of(c2,.JobNodeZoneConstraint~new("storage:c",.array~of("DE"))))
auth~policy=disjoint
pr2=.JobPlacementRequest~new("J-2",req,"OWNER",0,0,0,.nil,disjoint~digest)
call check has(elig~assess(pr2,capUk,reg~capacity("NODE-GB"),now),"DATA_ZONE_INTERSECTION_EMPTY"),"disjoint inputs never placed"
call check \alloc~allocate(pr2,now)~placed,"no fallback out of intersection"
auth~policy=.nil
call check \alloc~allocate(pr2,now)~placed,"missing authority manifest denied"

auth~policy=.JobNodeDataZonePolicy~new("manifest-3",1,"J-3","OWNER",now+60000,"proof",.array~of(c1))
pr3=.JobPlacementRequest~new("J-3",req,"OWNER",0,0,0,.nil,auth~policy~digest)
access=.JobNodeNetworkAccessPolicy~new
ignore=access~grant("client",.array~of("PLAN","ALLOCATE","CHECK","RENEW"),"OWNER")
service=.JobNodeNetworkAllocatorService~new(alloc,reg,elig,placement,.nil,"",.nil,"service",access,.nil,.nil,"zonal",clock)
wire=.table~new; wire["schema"]=.JobNodeNetworkBuild~LEGACY_REQUEST_SCHEMA; wire["requestId"]="PLAN-1"; wire["operation"]="PLAN"; wire["clientId"]="client"
wire["placementRequest"]=.JobNodeNetworkCodec~encodePlacementRequest(pr3); wire["lease"]=.nil; wire["nowEpochMs"]=1; wire["leaseDurationMs"]=30000
call check service~handle(wire)["code"]=="SCHEMA_UNSUPPORTED","strict service rejects old schema"
wire["schema"]=.JobNodeNetworkBuild~REQUEST_SCHEMA
reply=service~handle(wire)
call check reply["code"]=="PLAN_READY" & reply["data"]["selectedNodeId"]=="NODE-DE","PLAN selects only permitted alternative, not US"
call check service~handle(wire)["code"]=="DATA_ZONE_PLAN_REQUERY_REQUIRED","no stale cached PLAN"
wire["requestId"]="ALLOC-1"; wire["operation"]="ALLOCATE"
reply=service~handle(wire)
call check reply["code"]=="PLACED" & reply["data"]["lease"]["nodeId"]=="NODE-DE","network allocation uses zoning"
wireLease=.JobNodeNetworkCodec~decodeLease(reply["data"]["lease"])
call check service~handle(wire)["replayed"],"valid duplicate does not reallocate"
auth~mode="BAD_STORAGE"
call check service~handle(wire)["code"]=="DATA_ZONE_LEASE_NOT_CURRENT","cached allocation cannot bypass changed policy"
wire["requestId"]="CHECK-1"; wire["operation"]="CHECK"; wire["lease"]=.JobNodeNetworkCodec~encodeLease(wireLease)
call check service~handle(wire)["code"]=="LEASE_INVALID","network CHECK denies route drift"
auth~mode="LOCAL"
wire["requestId"]="CHECK-2"
call check service~handle(wire)["code"]=="LEASE_VALID","fresh check on valid route"
clock~nowEpochMs=now+20001
call check service~handle(wire)["code"]=="DATA_ZONE_LEASE_NOT_CURRENT","cached check uses authoritative time"
/* Restart never makes old data policy authoritative: durable signed lease
   is recovered but still depends on the current authority and route. */
clock~nowEpochMs=now
auth~mode="LOCAL"
auth~policy=.JobNodeDataZonePolicy~new("manifest-4",1,"J-4","OWNER",now+60000,"policy-proof",.array~of(c1,c2))
pr4=.JobPlacementRequest~new("J-4",req,"OWNER",0,0,0,.nil,auth~policy~digest)
temp=SysTempFileName("/tmp/jna-zone-????????")
ignore=SysFileDelete(temp)
proof=.FixtureProof~new
own4=.JobNodeOwnershipRegistry~new
base4=.JobNodeAllocator~new(reg,elig,placement,.nil,proof,"zones-1",.nil,own4,clock)
journal=.JobNodeDurableJournal~new(temp,.nil,proof)
manager=.JobNodeDurablePlacementManager~new(base4,own4,journal)
d4=manager~allocate(pr4,1,30000)
call check d4~placed,"durable zoned allocation"
own5=.JobNodeOwnershipRegistry~new
base5=.JobNodeAllocator~new(reg,elig,placement,.nil,proof,"zones-1",.nil,own5,clock)
manager5=.JobNodeDurablePlacementManager~new(base5,own5,.JobNodeDurableJournal~new(temp,.nil,proof))
call check manager5~restore(now)~ok,"durable zoned lease restored"
call check manager5~verifyLease(d4~lease,pr4,1),"restored lease with current policy"
auth~mode="BAD_TRANSIT"
call check \manager5~verifyLease(d4~lease,pr4,1),"restored lease cannot bypass zoning revocation"
ignore=SysFileDelete(temp)
say "PASS zonal allocator fixture suite"
exit 0

has: procedure
  use strict arg assessment,code
  do item over assessment~reasons
    if item==code then return .true
  end
  return .false
check: procedure
  use strict arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  say "PASS" label
  return

/* A deterministic nonproduction proof seam for tests only. */
::class FixtureProof subclass JobNodeProofAuthority
::method sign
  use strict arg material
  return "FIXTURE:"||.SHA256~new(material)~digest
::method verify
  use strict arg material,signature
  return signature==self~sign(material)

::class FixtureClock
::attribute nowEpochMs
::method init
  expose nowEpochMs
  use strict arg nowEpochMs

::class FixtureZoneAuthority subclass JobNodeZoneAuthority
::attribute policy
::attribute mode
::attribute expiry
::method init
  expose policy mode expiry
  policy=.nil; mode="LOCAL"; expiry=0
::method knownCountry
  use strict arg country
  return wordpos(country,"GB DE US")>0
::method policyFor
  expose policy
  use strict arg request,now
  return policy
::method routeFor
  expose mode expiry
  use strict arg request,capability,now
  if mode=="MISSING" then return .nil
  if mode=="ERROR" then raise syntax 88.900 array("authority offline")
  parse value capability~nodeId with "NODE-" z
  node=capability~nodeId; digest=.SHA256~new(request~canonical)~digest~upper
  execCountries=.array~of(z)
  mem=.array~of(z); storage=.array~of(z); transit=.array~new; routeMode="LOCAL_ONLY"
  select
    when mode=="MULTI_COUNTRY" then do; execCountries~append("US"); mem~append("US"); storage~append("US"); end
    when mode=="BAD_MEMORY" then do; mem~append("US"); transit~append(z); routeMode="NETWORK"; end
    when mode=="BAD_STORAGE" then do; storage~append("US"); transit~append(z); routeMode="NETWORK"; end
    when mode=="BAD_TRANSIT" then do; transit~append("US"); routeMode="NETWORK"; end
    when mode=="WRONG_NODE" then node="ANOTHER-NODE"
    when mode=="WRONG_REQUEST" then digest=copies("A",64)
    otherwise nop
  end
  return .JobNodeZoneRouteEvidence~new(digest,node,capability~generation,execCountries,mem,storage,transit,routeMode,expiry,"fixture-route-proof")

::requires "JobNodeAllocator.cls"
::requires "JobNodeLiveness.cls"
::requires "JobNodeNetworkService.cls"
::requires "JobNodeZoning.cls"

::requires "JobNodeDurableState.cls"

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

/* Role scope is narrower than the actual data policy; it never widens it. */
dataAuth=.FixtureZoneAuthority~new
dataAuth~expiry=now+20000
dataAuth~policy=.JobNodeDataZonePolicy~new("manifest-role",1,"J-1","OWNER",now+60000,"policy-proof",.array~of(.JobNodeZoneConstraint~new("memory:A",.array~of("GB","DE","US"))))
scopeAuth=.JobNodeScopedZoneAuthority~new(dataAuth,"JOB:J-1:GB",.array~of("GB"))
hardGate=.MutableHardAuthority~new
elig=.JobNodeEligibilityPolicy~new(.array~of(hardGate),scopeAuth)
placement=.JobNodePlacementPolicy~new
ownership=.JobNodeOwnershipRegistry~new
alloc=.JobNodeAllocator~new(reg,elig,placement,.nil,.FixtureProof~new,"zones-role",.nil,ownership,clock)
req=.JobNodeRequirement~new(.array~of("UK"),.nil,.nil,.nil,.nil,.array~of("OOREXX"))
pr=.JobPlacementRequest~new("J-1",req,"OWNER",0,0,0,.nil,dataAuth~policy~digest)
permit=.Object~new
access=.JobNodeNetworkAccessPolicy~new
/* Compatibility transport admission, NOT a role configuration; the fixed
   service identity may call every operation only after the real checkpoint. */
access~grant("host-role-surface",.array~of("PLAN","ALLOCATE","CHECK","RENEW","RELEASE"),"OWNER")
service=.JobNodeNetworkAllocatorService~new(alloc,reg,elig,placement,.nil,"",.nil,"service",access,.nil,.nil,"secured",clock,permit)
call check service~handle(.nil)["code"]=="SECURED_INGRESS_REQUIRED","raw service entry refused"
call check \service~processOne~ok,"raw queue processing disabled"
call check service~securedScope(.Object~new)=="","wrong internal permit refused"
assessment=elig~assess(pr,capEu,reg~capacity("NODE-DE"),now)
call check \assessment~eligible & assessment~reasons~hasItem("ROLE_SCOPE_ZONE_DENIED"),"German route denied by narrow role scope despite unrestricted data"
call check \elig~assess(pr,capUs,reg~capacity("NODE-US"),now)~eligible,"US route denied by scope even with highest capacity"
originalPolicy=dataAuth~policy
dataAuth~policy=.JobNodeDataZonePolicy~new("manifest-role",2,"J-1","OWNER",now+60000,"policy-proof",.array~of(.JobNodeZoneConstraint~new("memory:A",.array~of("DE"))))
restricted=.JobPlacementRequest~new("J-1",req,"OWNER",0,0,0,.nil,dataAuth~policy~digest)
assessment=elig~assess(restricted,capUk,reg~capacity("NODE-GB"),now)
call check \assessment~eligible & assessment~reasons~hasItem("DATA_ZONE_EXECUTION_DENIED"),"role scope cannot widen data policy"
dataAuth~policy=originalPolicy
ring=.CryptoMacKeyRing~new
ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing=.CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
entryAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permissions=.PermissionAuthority~new
sealer=.AlchemyMacSealer~new(ring)
capAuthority=.AlchemyCapabilityAuthority~new(ring)
factory=.JobNodeRoleSurfaceFactory~new
do principal over .array~of("ALICE","BOB","CAROL")
  factory~bind(principal,"JNA.MCP","JOB",service,permit,"host-role-surface","OWNER","J-1",sealer,capAuthority)
end
factory~seal
at=.DateTime~new-.TimeSpan~new(0,0,0,0,2)
cfg=.AuthorizationConfiguration~new("JNA","1","SERVICE","APPROVER",at)
cfg~defineDomain("JNA.MCP")
cfg~defineRole("OPERATOR","1","Operate the bound job")
cfg~defineRole("READER","1","Plan only")
do op over .array~of("PLAN","ALLOCATE","CHECK","RENEW","RELEASE")
  cfg~allowSurface("JNA.MCP","JOBNODEROLESURFACE",op)
  cfg~grant("OPERATOR",op,100,"ALLOW","JOBNODEROLESURFACE",op)
  cfg~action("JNA.MCP","mcp",op~lower,"JOB",op,.array~of("body"))
end
cfg~grant("READER","PLAN",100,"ALLOW","JOBNODEROLESURFACE","PLAN")
cfg~entryRule("JNA.MCP","ACTIVE",100,"ALLOW")
cfg~seal
call check cfg~bindRole("ALICE-ROLE","ALICE","OPERATOR","JOB:J-1:GB",at,.nil,"SERVICE"),"trusted exact scope role"
call check cfg~bindRole("BOB-ROLE","BOB","OPERATOR","JOB:J-1:US",at,.nil,"SERVICE"),"different zone scope role"
call check cfg~bindRole("CAROL-ROLE","CAROL","READER","JOB:J-1:GB",at,.nil,"SERVICE"),"read only role"
gateway=.Package~new("JnaGateway",.array~of("::class Gateway public","::method hit"," use strict arg target,body"," return target~allocate(body)"))
identity=.FixtureIdentity~new
app=cfg~start("JNA.MCP",identity,factory,.FixtureResolverFactory~new,ring,entryAuthority,permissions,.array~of(gateway))
alice=app~session("ALICE","mcp")
bob=app~session("BOB","mcp")
carol=app~session("CAROL","mcp")
bad=app~session("UNKNOWN","mcp")
codec=.QueueGraphPayloadCodec~new
reqBody=.table~new
reqBody["requestId"]="plan-1"
reqBody["placementRequest"]=.JobNodeNetworkCodec~encodePlacementRequest(pr)
reqBody["lease"]=.nil
detail=.table~new
detail["body"]=codec~encode(reqBody)
detail["principal"]="ALICE"
detail["roles"]="OPERATOR"
detail["scope"]="JOB:J-1:GB"
call check \bad~invoke("plan",detail)~ok,"invalid identity refused"
call check \bob~invoke("allocate",detail)~ok,"wrong zone role cannot allocate despite forged outer claims"
call check \carol~invoke("allocate",detail)~ok,"reader cannot allocate"
call check carol~query("plan",detail)~ok,"reader advisory plan allowed"
call check ownership~current("J-1",now)==.nil,"advisory query makes no allocation"
response=carol~invoke("plan",detail)
if \response~ok then say "PLAN ERROR" response~code
call check response~ok,"native authenticated plan"
call check response~value["data"]["selectedNodeId"]=="NODE-GB","auth scope plus data route selects GB"
reqBody["requestId"]="allocate-1"
reqBody["clientId"]="forged"
detail["body"]=codec~encode(reqBody)
response=alice~invoke("allocate",detail)
call check response~ok & response~value["code"]=="INVALID_REQUEST_FIELD","forged client id not accepted"
reqBody~remove("clientId")
reqBody["placementRequest"]=.JobNodeNetworkCodec~encodePlacementRequest(.JobPlacementRequest~new("OTHER",req,"OWNER",0,0,0,.nil,dataAuth~policy~digest))
detail["body"]=codec~encode(reqBody)
call check alice~invoke("allocate",detail)~value["code"]=="RESOURCE_MISMATCH","other job refused"
reqBody["placementRequest"]=.JobNodeNetworkCodec~encodePlacementRequest(pr)
detail["body"]=codec~encode(reqBody)
response=alice~invoke("allocate",detail)
if \response~ok then say "ALLOC ERROR" response~code
else say "ALLOC" response~value["code"]
call check response~ok & response~value["code"]=="PLACED","authorized allocation"
lease=.JobNodeNetworkCodec~decodeLease(response~value["data"]["lease"])
call check lease~nodeId=="NODE-GB","actual allocation zone bounded"
call check alice~invoke("allocate",detail)~value["replayed"],"authorized replay no new placement"
reqBody["requestId"]="check-1"
reqBody["lease"]=.JobNodeNetworkCodec~encodeLease(lease)
detail["body"]=codec~encode(reqBody)
call check alice~invoke("check",detail)~value["code"]=="LEASE_VALID","authenticated lease check"
hardGate~denied=.true
call check \alloc~verifyLease(lease,pr,now),"hard authority revocation invalidates effective lease"
call check alice~invoke("check",detail)~value["code"]=="DATA_ZONE_LEASE_NOT_CURRENT","cached lease check revalidates hard authority"
hardGate~denied=.false
dataAuth~mode="BAD_MEMORY"
reqBody["requestId"]="check-2"; detail["body"]=codec~encode(reqBody)
call check alice~invoke("check",detail)~value["code"]=="LEASE_INVALID","role cannot authorize forbidden memory route"
dataAuth~mode="LOCAL"
call check cfg~revokeRole("ALICE-ROLE",.DateTime~new,"SERVICE"),"revoke role via canonical administration"
reqBody["requestId"]="check-3"; detail["body"]=codec~encode(reqBody)
call check \alice~invoke("check",detail)~ok,"revoked identity permission blocks new lease check"
call check \alice~invoke("renew",detail)~ok,"revoked role blocks renewal"
call check \alice~invoke("release",detail)~ok,"revoked role cannot release"
reqBody["requestId"]="allocate-1"; reqBody["lease"]=.nil; detail["body"]=codec~encode(reqBody)
call check \alice~invoke("allocate",detail)~ok,"revoked role cannot retrieve cached allocation"
call check \alice~query("allocate",detail)~ok,"revoked role also changes advisory permission"
target=factory~forPrincipal("ALICE","JNA.MCP")~resolve("JOB","ALLOCATE")
call directDenied gateway~findClass("Gateway")~new,target,detail["body"]
call check ownership~current("J-1",now)~placementId==lease~placementId,"denied requests did not mutate ownership"
call check app~auditEvents~items>0,"real interpreter checkpoint audit"
say "PASS job node scoped authorization suite"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  say "PASS" label
  return
directDenied: procedure
  use strict arg gateway,target,body
  signal on syntax name caught
  answer=gateway~hit(target,body)
  signal off syntax
  say "FAIL direct secured gateway bypass"
  exit 1
caught:
  call check condition("O")["CODE"]=="98.948","direct gateway call stopped by real security manager"
  return
::class FixtureIdentity
::method resolve
  use strict arg credential,domain
  if wordpos(credential,"ALICE BOB CAROL")==0 then return .nil
  d=.directory~new
  d["PRINCIPAL"]=credential; d["APPLICATION"]=domain
  attrs=.directory~new; attrs["ACCOUNT_STATE"]="ACTIVE"
  d["ATTRIBUTES"]=attrs
  return d
::class MutableHardAuthority subclass JobNodeHardConstraintAssessor
::attribute denied
::method init
  expose denied
  denied=.false
::method assess
  expose denied
  use strict arg request,capability,capacity,at
  if denied then return .array~of("EXTERNAL_PERMISSION_REVOKED")
  return .array~new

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


::class FixtureResolverFactory
::method forPrincipal
  use strict arg p,d
  now = .DateTime~new
  snapshot = .SecuritySnapshot~new("SNAP",p,now)~seal
  framework = .SecurityPolicyFramework~new("SECURITY","1",now - .TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")~seal
  return .FixtureResolver~new(p,snapshot,framework)
::class FixtureResolver
::method init
  expose p snapshot framework
  use strict arg p,snapshot,framework
::method assessmentFor
  expose p snapshot framework
  use strict arg principal,obj,methodName,args,info
  if p \== principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action = .SecurityActionSurface~new("INVOKE",p,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",obj~alchemyObjectId)
  action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)


::requires "JobNodeSecuredIngress.cls"
::requires "JobNodeLiveness.cls"

/* Actual Builder / Server receive plus estate zonal protected checkpoint.
 * Synthetic credentials and attested endpoint fixture, never live auth.
 * The raw Builder and config are trusted host objects, inaccessible to gateway.
 */
call check .GatewayGuard~probe,"actual package Security Manager checkpoint"
parse source . . script
/* Routine~newFile can report a relative source name under Autobuild. */
root=.File~new(script)~parentFile~parentFile~absolutePath
target=.WireUIBuilderStudioFixture~build(.nil)
br=.WireUIBuilderRuntimeFactory~build(target,.nil,"BUILDER-APP","SECURE-FIXTURE","BUILDER-WEB",root"/studio/wire_ui_builder_studio_v0.11.json")
call check br~ok,"Builder app starts on actual Server"
app=br~value
now=.DateTime~new
earlier=now - .TimeSpan~new(0,0,0,0,2)
ring=.CryptoMacKeyRing~new
ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing=.CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
sealer=.AlchemyMacSealer~new(ring)
capAuthority=.AlchemyCapabilityAuthority~new(ring)
surface=.WireUIBuilderSecuredSurface~new(app,sealer,capAuthority)
scope="PROJECT:"||target~projectId
reg=.SecuredSurfaceRegistry~new
reg~admit("BUILDER",surface,scope,.array~of("DRAFTCOMPONENT","PUBLISHRELEASE"))
reg~seal
zone=.FixtureZoneAuthority~new
config=.AuthorizationConfiguration~new("BUILDER","1","SERVICE","APPROVER",earlier,.nil,.nil,zone)
domain="BUILDER.WEB"
config~defineDomain(domain,"GB")
config~allowSurface(domain,"WIREUIBUILDERSECUREDSURFACE","DRAFTCOMPONENT")
config~allowSurface(domain,"WIREUIBUILDERSECUREDSURFACE","PUBLISHRELEASE")
config~defineRole("AUTHOR","1","Fixture author","GB")~grant("AUTHOR","DRAFT",100,"ALLOW","WIREUIBUILDERSECUREDSURFACE","DRAFTCOMPONENT")
config~defineRole("PUBLISHER","1","Fixture publisher","GB")~grant("PUBLISHER","PUBLISH",100,"ALLOW","WIREUIBUILDERSECUREDSURFACE","PUBLISHRELEASE")
config~entryRule(domain,"WEB",100,"ALLOW")
config~action(domain,"wire","DESIGN.COMPONENT.DRAFT","BUILDER","DRAFTCOMPONENT",.array~of("renderedRevision","artifactId","publishVersion","primitive"))
config~action(domain,"wire","DESIGN.PUBLISH","BUILDER","PUBLISHRELEASE",.array~of("renderedRevision","releaseId","releaseVersion"))
config~seal
call check config~bindRole("A1","ALICE","AUTHOR",scope,earlier,.nil,"SERVICE","GB"),"author grant to exact project"
call check config~bindRole("B1","BOB","AUTHOR","PROJECT:OTHER",earlier,.nil,"SERVICE","GB"),"other project grant"
identities=.FixtureIdentity~new
gateway=.Package~new("BuilderGatewayFixture",.array~of("::class Gateway public","::method direct"," use strict arg target,rev"," return target~draftComponent(rev,'BAD','1','PANEL')"))
service=config~start(domain,identities,.FixtureFactory~new(reg),.FixtureResolverFactory~new,ring,accessAuthority,.PermissionAuthority~new,.array~of(gateway))
alice=service~session("alice","wire")
bob=service~session("bob","wire")
anonymous=service~session("invalid","wire")
d=.table~new
d["artifactId"]="SECURE_TEST_PANEL"; d["publishVersion"]="1"; d["primitive"]="PANEL"
d["renderedRevision"]=app~view~revision
d["principal"]="ALICE"; d["role"]="PUBLISHER"; d["zone"]="GLOBAL"; d["project"]="OTHER"; d["method"]="PUBLISHRELEASE"
before=target~revision
call check anonymous~invoke("DESIGN.COMPONENT.DRAFT",d)~code=="AUTHENTICATION_REQUIRED","unauthenticated authoring refused"
call check bob~invoke("DESIGN.COMPONENT.DRAFT",d)~code=="METHOD_DENIED","cross-project grant and forged principal refused"
call check alice~query("DESIGN.COMPONENT.DRAFT",d)~ok,"author query permits exact route"
call check target~revision=before,"query has no authoring side effect"
zone~route("US")
call check alice~invoke("DESIGN.COMPONENT.DRAFT",d)~code=="ZONE_DENIED","changed route, forged zone refused"
call check target~revision=before,"zone rejection has no mutation"
zone~route("GB")
call check alice~invoke("PUBLISHRELEASE",d)~code=="UNKNOWN_ACTION","unconfigured raw protected method refused"
call check alice~invoke("DESIGN.MATERIAL.DRAFT",d)~code=="UNKNOWN_ACTION","unconfigured semantic route refused"
missing=d~copy; missing~remove("primitive")
call check alice~invoke("DESIGN.COMPONENT.DRAFT",missing)~code=="INVALID_DETAIL","missing required field refused"
r=alice~invoke("DESIGN.COMPONENT.DRAFT",d)
call check r~ok,"actual protected checkpoint succeeded"
call check r~value["ok"],"Server accepted semantic authoring action: "r~value["code"]
call check target~revision=before+1 & target~draft("COMPONENT","SECURE_TEST_PANEL")<>.nil,"exactly one Builder project mutation"
r=alice~invoke("DESIGN.COMPONENT.DRAFT",d)
call check r~ok & \r~value["ok"],"stale rendered revision rejected inside Wire Server"
call check target~revision=before+1,"stale replay cannot modify project"
d["renderedRevision"]=app~view~revision
pub=.table~new; pub["renderedRevision"]=d["renderedRevision"]; pub["releaseId"]="SECURE_FIXTURE_RELEASE"; pub["releaseVersion"]="1"
pub["role"]="PUBLISHER"
call check alice~invoke("DESIGN.PUBLISH",pub)~code=="METHOD_DENIED","author cannot publish by forging role"
call check target~workspace~allArtifacts~items=0,"denied publish does not materialise release"
call check alice~query("DESIGN.COMPONENT.DRAFT",d)~ok,"advisory allow before revocation"
call check config~revokeRole("A1",.DateTime~new,"SERVICE"),"role revoked centrally"
call check alice~invoke("DESIGN.COMPONENT.DRAFT",d)~code=="METHOD_DENIED","old query cannot authorize post-revocation invocation"
call check target~revision=before+1,"revoked invocation leaves project unchanged"
call check config~bindRole("A2","ALICE","PUBLISHER",scope,earlier,.nil,"SERVICE","GB"),"explicit publisher grant"
identities~suspend("ALICE")
call check alice~invoke("DESIGN.PUBLISH",pub)~code=="ACCESS_DENIED","suspended publisher denied"
identities~resume("ALICE")
call check alice~query("DESIGN.PUBLISH",pub)~ok,"explicit publisher advisory allowance"
r=alice~invoke("DESIGN.PUBLISH",pub)
call check r~ok,"publisher protected checkpoint accepted"
call check r~value["ok"],"Builder release published: "r~value["code"]
call check target~workspace~artifact("SITE_RELEASE","SECURE_FIXTURE_RELEASE","1")<>.nil,"actual compiled release materialised"
g=gateway~findClass("Gateway")~new
after=target~revision
call deniedDirect g,surface,app~view~revision
call check target~revision=after,"gateway bypass produces no mutation"
say "PASS test_builder_secured_authoring"
return 0

check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "label)
  say "PASS "label
  return
deniedDirect: procedure
  use strict arg gateway,surface,revision
  signal on syntax name caught
  r=gateway~direct(surface,revision)
  signal off syntax
  raise syntax 88.900 array("FAIL direct gateway reached Builder")
caught:
  if condition("O")["CODE"] \== "98.948" then raise propagate
  say "PASS direct protected send denied"
  return
::requires "ApplicationAuthorization.cls"
::requires "WireUIBuilderSecuredSurface.cls"
::requires "WireUIBuilderStudioFixture.cls"
::requires "StorageZoning.cls"
::requires "MemoryZoneDataRef.cls"
::class FixtureIdentity
::method init
  expose suspended
  suspended = .directory~new
::method suspend
  expose suspended
  use strict arg p
  suspended[p] = .true
::method omitAccountState
  expose suspended
  use strict arg p
  suspended[p] = "MISSING"
::method resume
  expose suspended
  use strict arg p
  suspended~remove(p)
::method resolve
  expose suspended
  use strict arg credential,domain
  if credential \== "alice" & credential \== "bob" then return .nil
  d = .directory~new
  d["PRINCIPAL"] = credential~upper
  d["APPLICATION"] = domain
  attrs = .directory~new
  attrs["ACCOUNT_STATE"] = "ACTIVE"
  if suspended~hasIndex(credential~upper) then do
    if suspended[credential~upper] == "MISSING" then attrs~remove("ACCOUNT_STATE")
    else attrs["ACCOUNT_STATE"] = "SUSPENDED"
  end
  d["ATTRIBUTES"] = attrs
  return d
::class FixtureFactory
::method init
  expose reg
  use strict arg reg
::method forPrincipal
  expose reg
  use strict arg p,d
  return reg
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

::class FixtureZoneRef
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest

::class FixtureZoneAuthority
::method init
  expose book currentRoute currentData currentEvidence count changeAt expiry backingOverride memoryRef
  book = .StorageZoneBook~new
  numeric digits 30
  expiry = .DateTime~new~ticks + 600
  backingOverride = ""
  do country over .array~of("GB","US","DE")
    do kind over .array~of("NODE","ROUTE","PROVIDER","WORKSPACE","RECIPIENT")
      book~putEndpoint(.StorageZoneEndpoint~new(kind||":"||country,country,"evidence:"||kind||":"||country,expiry))
    end
  end
  book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:MIXED","GB US","multi-country route",expiry))
  book~putPolicy(.StorageZonePolicy~new("OBJ:GB",copies("a",64),"GB","p:GB"))
  book~putPolicy(.StorageZonePolicy~new("OBJ:EU",copies("b",64),.StorageZoneCountries~eu,"p:EU"))
  book~putPolicy(.StorageZonePolicy~new("OBJ:GLOBAL",copies("c",64),"GLOBAL","p:GLOBAL"))
  memoryRef = .MemoryZoneDataRef~new("FABRIC","BLOCK","BLOCK-1",1,"sha256:"||copies("e",64))
  book~putPolicy(.StorageZonePolicy~new(memoryRef~objectId,memoryRef~digest,"GB","memory:policy"))
  currentRoute = "GB"; currentData = "GB"; currentEvidence = "NORMAL"; count = 0; changeAt = 0
::method zoneBook
  expose book
  return book
::method route
  expose currentRoute
  use strict arg currentRoute
::method dataMode
  expose currentData
  use strict arg currentData
::method evidence
  expose currentEvidence
  use strict arg currentEvidence
::method backing
  expose backingOverride
  use strict arg backingOverride
::method endpointExpiry
  expose book expiry
  use strict arg mode
  numeric digits 30
  until = expiry
  if mode == "EXPIRED" then until = .DateTime~new~ticks - 1
  if mode == "UNDATED" then until = 0
  book~putEndpoint(.StorageZoneEndpoint~new("WORKSPACE:GB","GB","workspace-evidence",until))
::method replacePolicy
  expose book
  use strict arg countries
  book~putPolicy(.StorageZonePolicy~new("OBJ:GB",copies("a",64),countries,"p:changed:"||countries))
::method changeAt
  expose count changeAt
  use strict arg changeAt
  count = 0
::method contextFor
  expose book currentRoute currentData currentEvidence count changeAt expiry backingOverride memoryRef
  use strict arg credential,principal,domain,door,action,target,methodName,args
  count += 1
  e = .directory~new
  now = .DateTime~new
  e["VERIFIED"] = .true; e["FROM"] = now - .TimeSpan~new(0,0,0,5); e["UNTIL"] = now + .TimeSpan~new(0,0,0,5)
  e["PRINCIPAL"] = principal; e["DOMAIN"] = domain; e["FRONT_DOOR"] = door; e["ACTION"] = action
  e["OBJECT_ID"] = target~alchemyObjectId; e["METHOD"] = methodName
  e["REVISION"] = "1"; e["WORKGROUP"] = "WORKGROUP:APP"; e["PROFILE"] = "PROFILE:1"
  if changeAt > 0 & count >= changeAt then e["REVISION"] = "2"
  if currentEvidence == "STALE" then e["UNTIL"] = now
  if currentEvidence == "UNVERIFIED" then e["VERIFIED"] = .false
  if currentEvidence == "FORGED_PRINCIPAL" then e["PRINCIPAL"] = "WRONG"
  if currentEvidence == "FORGED_OBJECT" then e["OBJECT_ID"] = "WRONG"
  country = currentRoute
  if country == "EU" then country = "DE"
  if country == "UNKNOWN" | country == "MIXED_ENDPOINT" | country == "REVERSE_US" then country="GB"
  ingress = "RECIPIENT:"||country; execution = "NODE:"||country
  e["INGRESS_FOOTPRINT"] = .array~of(ingress)
  e["EXECUTION_FOOTPRINT"] = .array~of(execution,"PROVIDER:"||country,"WORKSPACE:"||country)
  if backingOverride == "PROVIDER" then e["EXECUTION_FOOTPRINT"][2] = "PROVIDER:US"
  if backingOverride == "WORKSPACE" then e["EXECUTION_FOOTPRINT"][3] = "WORKSPACE:US"
  if backingOverride == "MISSING" then e["EXECUTION_FOOTPRINT"] = .array~of(execution,"PROVIDER:"||country)
  e["INGRESS_ENDPOINT"] = ingress; e["EXECUTION_ENDPOINT"] = execution
  route = "ROUTE:"||country
  if currentRoute == "UNKNOWN" then route = "ROUTE:NOT_ATTESTED"
  if currentRoute == "MIXED_ENDPOINT" then route = "ROUTE:MIXED"
  e["FORWARD_ROUTE"] = .array~of(ingress,route,execution)
  if currentRoute == "REVERSE_US" then route = "ROUTE:US"
  e["REVERSE_ROUTE"] = .array~of(execution,route,ingress)
  e["DATA"] = .array~new
  if action == "ping" | action == "confirm" | currentData == "MISSING" then return e
  if currentData == "GLOBAL" then ref = .FixtureZoneRef~new("OBJ:GLOBAL",copies("c",64))
  else if currentData == "EU" then ref = .FixtureZoneRef~new("OBJ:EU",copies("b",64))
  else if currentData == "MEMORY" then ref = memoryRef
  else if currentData == "BAD_DIGEST" then ref = .FixtureZoneRef~new("OBJ:GB",copies("z",64))
  else if currentData == "UNKNOWN" then ref = .FixtureZoneRef~new("OBJ:UNKNOWN",copies("d",64))
  else ref = .FixtureZoneRef~new("OBJ:GB",copies("a",64))
  source = execution
  if currentData == "FOREIGN_SOURCE" then source = "NODE:US"
  r = self~dataRecord(ref,source,execution)
  e["DATA"]~append(r)
  if currentData == "MIXED" then e["DATA"]~append(self~dataRecord(.FixtureZoneRef~new("OBJ:EU",copies("b",64)),execution,execution))
  return e
::method dataRecord private
  use strict arg ref,source,execution
  r = .directory~new
  r["REF"] = ref; r["SOURCE_ENDPOINT"] = source
  country = source~substr(6)
  r["SOURCE_FOOTPRINT"] = .array~of(source,"PROVIDER:"||country,"WORKSPACE:"||country)
  if source == execution then do
    r["FORWARD_ROUTE"] = .array~of(source)
    r["REVERSE_ROUTE"] = .array~of(source)
  end
  else do
    r["FORWARD_ROUTE"] = .array~of(source,"ROUTE:US",execution)
    r["REVERSE_ROUTE"] = .array~of(execution,"ROUTE:US",source)
  end
  return r

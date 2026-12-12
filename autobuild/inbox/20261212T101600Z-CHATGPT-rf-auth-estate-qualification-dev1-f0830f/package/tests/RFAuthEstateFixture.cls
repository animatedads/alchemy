/* Test-only adaptation of accepted dev6 test_zonal_authorization.rex.
 * Blob 585636ace487f8f0abfafcf68e133abeb1b53672; all assertions and fixture classes retained.
 * Mainline becomes a callable public routine; successful EXIT becomes RETURN.
 * Trusted test fixture only, never an application permission engine. */
::routine rfEstateZonalSuite public
call check .GatewayGuard~probe,"RB07 package-level gateway manager observed"
now = .DateTime~new
earlier = now - .TimeSpan~new(0,0,0,0,2)
ring = .CryptoMacKeyRing~new
ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing = .CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permissionAuthority = .PermissionAuthority~new
sealer = .AlchemyMacSealer~new(ring)
capAuthority = .AlchemyCapabilityAuthority~new(ring)
state = .directory~new
state["DROPS"] = 0
state["CONFIRMS"] = 0
tenant = .TenantSurface~new(sealer,capAuthority,state)
other = .TenantSurface~new(sealer,capAuthority,.directory~new)
userSurface = .UserSurface~new(sealer,capAuthority,state)
reg = .SecuredSurfaceRegistry~new
reg~admit("TENANT",tenant,"TENANT:T1",.array~of("READ","DROP","PING"))
reg~admit("OTHER",other,"TENANT:T2",.array~of("READ","DROP"))
reg~admit("USER",userSurface,"TENANT:T1",.array~of("CONFIRM"))
reg~requireCapability("USER","CONFIRM","CONFIRM_USER")
reg~seal
zone = .FixtureZoneAuthority~new
call rejectUnzonedConfig
config = .AuthorizationConfiguration~new("APP","1","SERVICE","APPROVER",earlier,.nil,.nil,zone)
config~defineDomain("APP.WEB","GLOBAL")~allowSurface("APP.WEB","TENANTSURFACE","*")~allowSurface("APP.WEB","USERSURFACE","CONFIRM")
config~defineDomain("APP.EU",.StorageZoneCountries~eu)~allowSurface("APP.EU","TENANTSURFACE","*")
config~defineRole("UKADMIN","1","UK role","GB")~grant("UKADMIN","METHODS",100,"ALLOW","TENANTSURFACE","*")~grant("UKADMIN","CONFIRM",100,"ALLOW","USERSURFACE","CONFIRM")
config~defineRole("GLOBALADMIN","1","global role","GLOBAL")~grant("GLOBALADMIN","METHODS",100,"ALLOW","TENANTSURFACE","*")
config~defineRole("USREAD","1","US read","US")~grant("USREAD","READ",100,"ALLOW","TENANTSURFACE","READ")
config~defineRole("DENYDROP","1","deny regardless of location","GB")~grant("DENYDROP","DENY",999,"DENY","TENANTSURFACE","DROP")
config~entryRule("APP.WEB","WEB",100,"ALLOW")~entryRule("APP.EU","EU",100,"ALLOW")
do d over .array~of("APP.WEB","APP.EU")
  config~action(d,"wire","read","TENANT","READ",.array~of("oid"))
  config~action(d,"wire","drop","TENANT","DROP",.array~of("oid"))
  config~action(d,"wire","ping","TENANT","PING",.array~new,.false)
end
config~action("APP.WEB","wire","confirm","USER","CONFIRM",.array~of("ticket"),.false)
config~seal
call check config~bindRole("A1","ALICE","GLOBALADMIN","TENANT:T1",earlier,.nil,"SERVICE","GLOBAL"),"explicit global role and binding"
call check config~bindRole("B1","BOB","UKADMIN","TENANT:T1",earlier,.nil,"SERVICE","GB"),"UK role and binding"
call check config~bindRole("B2","BOB","USREAD","TENANT:T1",earlier,.nil,"SERVICE","US"),"US read-only role"
call check \config~bindRole("B3","BOB","UKADMIN","TENANT:T1",earlier,.nil,"SERVICE","GLOBAL"),"cannot widen restricted role binding"
identities = .FixtureIdentity~new
factory = .FixtureFactory~new(reg)
resolverFactory = .FixtureResolverFactory~new
gatewayPackage = .Package~new("GatewayZones",.array~of("::class Gateway public","::method bad"," use strict arg target"," return target~drop('12345')"))
broker = .CapabilityTicketBroker~new(capAuthority)
service = config~start("APP.WEB",identities,factory,resolverFactory,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage),broker)
euService = config~start("APP.EU",identities,factory,resolverFactory,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage),broker)
alice = service~session("alice","wire")
bob = service~session("bob","wire")
eu = euService~session("alice","wire")
detail = .table~new
detail["oid"] = "12345"
detail["country"] = "GB"
detail["zone"] = "GLOBAL"
detail["role"] = "GLOBALADMIN"
detail["principal"] = "ALICE"
detail["route"] = "ROUTE:GB"
call check bob~query("drop",detail)~ok,"GB role, GB object, GB footprint accepted"
call check bob~invoke("drop",detail)~ok,"actual protected method allowed in GB"
call check state["DROPS"] == 1,"one authorized drop"
call check eu~query("drop",detail)~code == "ZONE_DENIED","GB distinct from EU domain"
zone~route("US")
call check alice~query("drop",detail)~code == "ZONE_DENIED","global role cannot override GB data policy"
call check alice~invoke("drop",detail)~code == "ZONE_DENIED","global role cannot execute on foreign zone"
call check state["DROPS"] == 1,"no body after zonal denial"
last = service~auditEvents
call check last[last~items]["STAGE"] == "ZONE_ADMISSION","pre-method zone denial audited"
zone~dataMode("GLOBAL")
call check bob~query("read",detail)~ok,"US read role allowed on global data"
call check bob~invoke("read",detail)~ok,"US read executed"
call check bob~query("drop",detail)~code == "ADVISORY_DENY","separate US read role cannot lend zone to UK drop role"
call check bob~invoke("drop",detail)~code == "METHOD_DENIED","UK role excluded by protected checkpoint"
call check state["DROPS"] == 1,"role zone denial no body"
call check alice~invoke("drop",detail)~ok,"explicit global role, data and known route permitted"
call check state["DROPS"] == 2,"only approved global drop"
call check config~bindRole("B4","BOB","GLOBALADMIN","TENANT:T1",earlier,.nil,"SERVICE","GB"),"global role narrowed by binding"
call check bob~query("drop",detail)~code == "ADVISORY_DENY","global role's binding zone still restricts"
call check config~bindRole("A2","ALICE","DENYDROP","TENANT:T1",earlier,.nil,"SERVICE","GB"),"explicit deny binding"
call check alice~invoke("drop",detail)~code == "METHOD_DENIED","out-of-zone deny not removed"
call check config~revokeRole("A2",.DateTime~new,"SERVICE"),"deny revoked"
zone~route("GB")
zone~dataMode("GB")
call check bob~query("drop",detail)~ok,"GB role available again after zone change"
zone~route("US")
call check bob~invoke("drop",detail)~code == "ZONE_DENIED","earlier visibility cannot authorize changed route"
zone~route("GB")
zone~dataMode("MIXED")
call check alice~query("drop",detail)~code == "ZONE_DENIED","GB and EU inputs intersect to empty"
zone~dataMode("BAD_DIGEST")
call check alice~query("drop",detail)~code == "ZONE_DENIED","wrong data digest rejected"
zone~dataMode("MISSING")
call check alice~invoke("drop",detail)~code == "ZONE_DENIED","no data references fails closed"
zone~dataMode("UNKNOWN")
call check alice~query("drop",detail)~code == "ZONE_DENIED","unknown data policy rejected"
zone~dataMode("GB")
zone~route("MIXED_ENDPOINT")
call check alice~query("read",detail)~code == "ZONE_DENIED","multi-country endpoint footprint denied"
zone~route("REVERSE_US")
call check alice~invoke("drop",detail)~code == "ZONE_DENIED","foreign reverse control route denied"
zone~route("UNKNOWN")
call check alice~query("read",detail)~code == "ZONE_DENIED","unknown route fails closed"
zone~dataMode("GLOBAL")
call check alice~query("read",detail)~code == "ZONE_DENIED","GLOBAL never permits unknown endpoints"
zone~route("GB")
zone~dataMode("FOREIGN_SOURCE")
call check alice~query("read",detail)~code == "ZONE_DENIED","foreign backing provider denied even with UK ingress"
zone~dataMode("GB")
call check alice~query("drop",detail)~ok,"current digest-bound policy allows query"
zone~replacePolicy("US")
call check alice~invoke("drop",detail)~code == "ZONE_DENIED","live data policy replacement invalidates earlier query"
zone~replacePolicy("GB")
zone~dataMode("MEMORY")
call check alice~query("read",detail)~ok,"actual MemoryZoneDataRef sha256-prefixed identity accepted"
call check alice~invoke("read",detail)~ok,"actual Memory reference works at protected callback"
zone~dataMode("GB")
zone~backing("PROVIDER")
call check alice~query("read",detail)~code == "ZONE_DENIED","GB node with US physical provider rejected"
zone~backing("WORKSPACE")
call check alice~invoke("drop",detail)~code == "ZONE_DENIED","GB node with US workspace rejected"
zone~backing("MISSING")
call check alice~query("read",detail)~code == "ZONE_DENIED","missing physical workspace fails closed"
zone~backing("")
zone~endpointExpiry("UNDATED")
call check alice~query("read",detail)~code == "ZONE_DENIED","undated endpoint evidence rejected"
zone~endpointExpiry("EXPIRED")
call check alice~query("ping",.table~new)~code == "ZONE_DENIED","expired endpoint denies even data-free method"
zone~endpointExpiry("FRESH")
zone~zoneBook~suspend
call check alice~query("read",detail)~code == "ZONE_DENIED","shared suspended authority rejects data action"
call check alice~query("ping",.table~new)~code == "ZONE_DENIED","shared suspended authority also rejects data-free action"
zone~zoneBook~resume
zone~evidence("STALE")
call check alice~query("read",detail)~code == "ZONE_DENIED","expired evidence denied"
zone~evidence("UNVERIFIED")
call check alice~query("read",detail)~code == "ZONE_DENIED","unverified authority evidence denied"
zone~evidence("FORGED_PRINCIPAL")
call check alice~query("read",detail)~code == "ZONE_DENIED","mismatched principal rejected"
zone~evidence("FORGED_OBJECT")
call check alice~query("read",detail)~code == "ZONE_DENIED","mismatched protected object rejected"
zone~evidence("NORMAL")
zone~changeAt(2)
call check alice~invoke("drop",detail)~code == "METHOD_DENIED","changed evidence rejected at actual METHOD callback"
call check service~auditEvents[service~auditEvents~items]["REASON"] == "ZONE_AUTHORITY_CHANGED","actual checkpoint audit records changed zone"
zone~changeAt(3)
call check alice~invoke("drop",detail)~code == "METHOD_DENIED","zone change during permission evaluation rejected"
call check state["DROPS"] == 2,"changed-zone method bodies not entered"
zone~changeAt(0)
zone~dataMode("MISSING")
call check alice~query("ping",.table~new)~ok & alice~invoke("ping",.table~new)~ok,"explicitly data-free action still subject to domain and role zones"
zone~route("UNKNOWN")
call check alice~query("ping",.table~new)~code == "ZONE_DENIED","data-free action still needs known footprint"
zone~route("GB")
ticket = broker~issue("BOB",userSurface~alchemyObjectId,"CONFIRM","CONFIRM_USER")
capDetail = .table~new; capDetail["ticket"] = ticket
call check bob~query("confirm",capDetail)~ok,"zonal query with capability remains non-consuming"
call check bob~invoke("confirm",capDetail)~ok,"zonal and capability gates compose"
call check bob~invoke("confirm",capDetail)~code == "CAPABILITY_REQUIRED","capability replay rejected"
call check state["CONFIRMS"] == 1,"sensitive method executed once"
zone~route("EU")
zone~dataMode("EU")
call check eu~query("drop",detail)~ok,"EU domain and EU object accepted on EU route"
call check eu~invoke("drop",detail)~ok,"EU method invocation"
call check state["DROPS"] == 3,"precise body count"
g = gatewayPackage~findClass("Gateway")~new
call gatewayDenied g,tenant
audit = service~auditEvents
call check audit[1]~hasIndex("ZONE_EVIDENCE") & audit[1]["ZONE_EVIDENCE"]~length == 64,"detached zone evidence identity in audit"
call check \audit[1]~hasIndex("CREDENTIAL"),"audit does not expose credentials"
snap = config~bindingSnapshot
call check snap["BINDINGS"][2]["ZONE_COUNTRIES"] == "GB","role assignment zone persists"
zone~zoneBook~quarantine
call check alice~invoke("ping",.table~new)~code == "ZONE_DENIED","quarantined shared book denies data-free method"
say "PASS test_zonal_authorization"
return 1

check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "label)
  say "PASS "label
  return
rejectUnzonedConfig: procedure
  signal on syntax name noZone
  c = .AuthorizationConfiguration~new("APP","1","SERVICE","APPROVER")
  signal off syntax
  raise syntax 88.900 array("FAIL implicit unzoned configuration")
noZone:
  if condition("O")["CODE"] \== "88.900" | condition("O")["MESSAGE"]~pos("Zone authority required") == 0 then raise propagate
  say "PASS implicit unzoned configuration rejected"
  return
gatewayDenied: procedure
  use strict arg g,target
  signal on syntax name gatewayCaught
  r = g~bad(target)
  signal off syntax
  raise syntax 88.900 array("FAIL direct gateway reached target")
gatewayCaught:
  if condition("O")["CODE"] \== "98.948" then raise propagate
  say "PASS direct protected send denied by gateway package manager"
  return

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

::routine metadata
  d = .directory~new
  d["PURPOSE"] = "test surface"
  d["PACKAGE_VERSION"] = "1"
  d["AUTHORSHIP"] = .array~of("CHATGPT")
  d["STANDARDS"] = .array~of("TEST")
  d["DESIGN_LIMITATIONS"] = .array~new
  return d
::class TenantSurface subclass AlchemyObject
::method init
  expose state
  use strict arg sealer,authority,state
  self~init:super(metadata(),sealer,authority)
::method read protected
  use strict arg oid
  return "record:"oid
::method ping protected
  return "pong"
::method drop protected
  expose state
  use strict arg oid
  state["DROPS"] += 1
  return "deleted:"oid
::class UserSurface subclass AlchemyObject
::method init
  expose state capAuth
  use strict arg sealer,authority,state
  capAuth = authority
  self~init:super(metadata(),sealer,authority)
::method confirm protected
  expose state capAuth
  use strict arg capability
  if \capAuth~verify(capability,self~alchemyObjectId,"CONFIRM","CONFIRM_USER",.true) then raise syntax 98.948 array("Capability consumption failed")
  state["CONFIRMS"] += 1
  return "confirmed"
::class BadSurface subclass AlchemyObject
::method init
  use strict arg sealer,authority
  self~init:super(metadata(),sealer,authority)
::method good protected
  return "ok"
::method unsafe
  return "unsafe"
::requires "ApplicationAuthorization.cls"
::requires "WireUIAll.cls"
::requires "AlchemyObject.cls"

::requires "StorageZoning.cls"
::requires "MemoryZoneDataRef.cls"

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

::routine rfEstateRun public
  broker = .RuntimeImplementationSwitch~broker
  if broker == .nil then raise syntax 88.900 array("MI native crypto broker absent")
  if .SHA256~new("abc")~digest \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then raise syntax 88.900 array("SHA256 vector")
  e = broker~lastEvidence
  if e == .nil then raise syntax 88.900 array("SHA256 native evidence absent")
  if e~providerId \== "foreign.openssl.crypto" | e~operationId \== "crypto.sha256.digest/1" | e~outcomeCode \== "COMPLETED" then raise syntax 88.900 array("SHA256 native evidence")
  if .SipHash128~new("fixture","000102030405060708090a0b0c0d0e0f")~mac("00"x) \== "da87c1d86b99af44347659119b22fc45" then raise syntax 88.900 array("SipHash vector")
  e = broker~lastEvidence
  if e == .nil then raise syntax 88.900 array("SipHash native evidence absent")
  if e~providerId \== "foreign.openssl.crypto" | e~operationId \== "crypto.siphash128.mac/1" | e~outcomeCode \== "COMPLETED" then raise syntax 88.900 array("SipHash native evidence")
  return rfEstateZonalSuite()
::requires "CryptoForeignRuntimeProvider.cls"

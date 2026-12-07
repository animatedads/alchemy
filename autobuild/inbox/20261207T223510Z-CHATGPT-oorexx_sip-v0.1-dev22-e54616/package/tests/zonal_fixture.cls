/* Actual shared ApplicationAuthorization, RoleBindingStore, zone book,
 * METHOD checkpoint, Identity Directory, Secret Broker and native SIP UDP.
 * Route and data attestations are TEST ONLY, never production UK evidence.
 */
::routine sip_zonal_fixture public
  use strict arg password, allowInvite=.false
  directory = .IdentityDirectory~new("SIP-ZONAL-TEST")
  if \directory~createPrincipal("alice","uid=alice,dc=example","PERSON","Alice","1001")~ok then raise syntax 88.900 array("Fixture principal failed")
  if \directory~createCredential("alice-sip","cn=sip,uid=alice,dc=example","alice","SIP_DIGEST_SECRET","secret://alice/sip",.nil,.nil,"ACTIVE")~ok then raise syntax 88.900 array("Fixture credential failed")
  secretProvider = .TestSecretProvider~new
  secretProvider~put("secret://alice/sip",password)
  broker = .SecretBroker~new(secretProvider)
  identity = .SipDigestIdentity~new(directory,"SIP.TEST")
  ring = .CryptoMacKeyRing~new
  ring~addKey("attribution","00112233445566778899aabbccddeeff")
  proofRing = .CryptoMacKeyRing~new
  proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
  accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
  permissionAuthority = .PermissionAuthority~new
  sealer = .AlchemyMacSealer~new(ring)
  capAuthority = .AlchemyCapabilityAuthority~new(ring)
  state = .directory~new
  state["REG"] = 0; state["INV"] = 0
  surface = .SipTestSurface~new(sealer,capAuthority,state)
  reg = .SecuredSurfaceRegistry~new
  reg~admit("SIP",surface,"SERVICE:SIP",.array~of("REGISTER","INVITE"))
  reg~seal
  zone = .FixtureZoneAuthority~new
  earlier = .DateTime~new - .TimeSpan~new(0,0,0,0,2)
  config = .SipZonalAuthorizationConfiguration~new("SIP","1","SERVICE","APPROVER",zone,earlier)
  config~defineDomain("SIP.TEST","GB")
  config~allowSurface("SIP.TEST","SIPTESTSURFACE","REGISTER")
  config~allowSurface("SIP.TEST","SIPTESTSURFACE","INVITE")
  config~defineRole("REG","1","Registration","GB")~grant("REG","REGISTER",100,"ALLOW","SIPTESTSURFACE","REGISTER")
  config~defineRole("CALL","1","Calling","GB")~grant("CALL","INVITE",100,"ALLOW","SIPTESTSURFACE","INVITE")
  config~entryRule("SIP.TEST","SIP:ACTIVE",100,"ALLOW")
  fields = .array~of("uri","to","contact","peerAddress","peerPort","mediaPort")
  config~action("SIP.TEST","sip","register","SIP","REGISTER",fields)
  config~action("SIP.TEST","sip","invite","SIP","INVITE",fields)
  config~seal
  if \config~bindRole("B1","ALICE","REG","SERVICE:SIP",earlier,.nil,"SERVICE","GB") then raise syntax 88.900 array("Fixture registrar binding failed")
  if allowInvite then if \config~bindRole("JAIN_CALL","ALICE","CALL","SERVICE:SIP",earlier,.nil,"SERVICE","GB") then raise syntax 88.900 array("Fixture caller binding failed")
  factory = .FixtureFactory~new(reg)
  resolverFactory = .FixtureResolverFactory~new
  gatewayPackage = .Package~new("SipGatewayFixture",.array~of("::class Gateway public","::method bypass"," use strict arg target"," return target~register('a','b','c','d','e','f')"))
  fixture = .directory~new
  fixture["DIRECTORY"] = directory
  fixture["BROKER"] = broker
  fixture["IDENTITY"] = identity
  fixture["CONFIG"] = config
  fixture["DOMAIN"] = "SIP.TEST"
  fixture["SURFACE_FACTORY"] = factory
  fixture["RESOLVER_FACTORY"] = resolverFactory
  fixture["AUTH_RING"] = ring
  fixture["ACCESS_AUTHORITY"] = accessAuthority
  fixture["PERMISSION_AUTHORITY"] = permissionAuthority
  fixture["GATEWAY_PACKAGES"] = .array~of(gatewayPackage)
  fixture["GATEWAY"] = gatewayPackage
  fixture["FIELDS"] = fields
  fixture["SURFACE"] = surface
  fixture["ZONE"] = zone
  fixture["STATE"] = state
  fixture["EARLIER"] = earlier
  return fixture

::class SipTestSurface subclass AlchemyObject
::method init
  expose state
  use strict arg sealer,authority,state
  self~init:super(metadata(),sealer,authority)
::method register protected
  expose state
  use strict arg uri,toHeader,contact,peerAddress,peerPort,mediaPort
  state["REG"] += 1
  return "SIP_ADMITTED"
::method invite protected
  expose state
  use strict arg uri,toHeader,contact,peerAddress,peerPort,mediaPort
  state["INV"] += 1
  return "SIP_ADMITTED"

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
  if args~items \== 6 then return .nil
  if args[4] \== "127.0.0.1" then return .nil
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

::requires "sip_zonal_admission.cls"
::requires "IdentityDirectory.cls"
::requires "SecretBroker.cls"
::requires "StorageZoning.cls"
::requires "AlchemyObject.cls"
::requires "ApplicationAuthorization.cls"

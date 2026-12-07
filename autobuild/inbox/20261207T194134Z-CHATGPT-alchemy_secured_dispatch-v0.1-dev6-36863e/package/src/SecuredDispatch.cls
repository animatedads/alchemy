/* Trusted server-only dispatcher. The client supplies an action and scalars,
 * never an executable, target, principal, scope, or method name. A real
 * AccessControlledDomain session is constructed for each request, so role
 * expiration/revocation and account state cannot survive in a cached policy.
 */
::requires "AccessRoles.cls"
::requires "AlchemyAccessPermissionsAdapter.cls"
::requires "AlchemyAdoption.cls"
::requires "WireUIProtocol.cls"
::requires "AuthorizationZones.cls"

::class GatewayGuard public
::method probe class
  /* Package-level caller-manager coverage must be observed, not inferred
   * from the interpreter version. The same method runs without a manager,
   * then is denied from the gateway package. */
  signal on any name failed
  p = .Package~new("RFGatewayProbe",.array~of("::class Gateway public","::method hit"," use strict arg target"," return target~hit"))
  g = p~findClass("Gateway")~new
  target = .GatewayProbeTarget~new
  if g~hit(target) \== "BODY" then return .false
  manager = .GatewayProbeManager~new
  p~setSecurityManager(manager)
  signal on syntax name denied
  value = g~hit(target)
  return .false
denied:
  return condition("O")["CODE"] == "98.948" & manager~hits == 1 & target~hits == 1
failed:
  return .false
::method secureGateway class
  use strict arg package
  if \self~probe then raise syntax 98.948 array("Package Security Manager coverage unverified")
  if \ .AlchemySecurityRuntimeProfile~current~observed then raise syntax 98.948 array("METHOD semantics unverified")
  /* Strong default: a gateway cannot directly call ANY protected method.
   * Real deployments may isolate infrastructure calls into reviewed trusted
   * packages; never add a broad gateway allow for business surfaces. */
  package~setSecurityManager(.AlchemySecurityManager~new(.AlchemySecurityPolicy~new("DENY")))
  return .true

::class GatewayProbeTarget
::attribute hits get
::method init
  expose hits
  hits = 0
::method hit protected
  expose hits
  hits += 1
  return "BODY"

::class GatewayProbeManager
::attribute hits get
::method init
  expose hits
  hits = 0
::method method
  expose hits
  use strict arg info
  hits += 1
  raise syntax 98.948 array("NO_SESSION")

::class ActionMap public
::method init
  expose entries sealed
  entries = .table~new
  sealed = .false
::method add
  expose entries sealed
  use strict arg frontDoor,name,kind,methodName
  if sealed then raise syntax 88.900 array("Action map sealed")
  key = self~key(frontDoor,name)
  if entries~hasIndex(key) then raise syntax 88.900 array("Duplicate action")
  entries[key] = .array~of(.RoleCanonical~exact(kind),.RoleCanonical~exact(methodName))
  return self
::method key private
  use strict arg frontDoor,name
  if frontDoor~class \== .String | name~class \== .String then raise syntax 88.900 array("Action name must be scalar")
  return .RoleCanonical~field("FRONT",frontDoor)||.RoleCanonical~field("NAME",name)
::method lookup
  expose entries sealed
  use strict arg frontDoor,name
  if \sealed then return .nil
  item = entries[self~key(frontDoor,name)]
  if item == .nil then return .nil
  return item~copy
::method seal
  expose sealed
  sealed = .true
  return self
::method sealed
  expose sealed
  return sealed
::method identity
  expose entries sealed
  if \sealed then raise syntax 88.900 array("Action map unsealed")
  t = ""
  do key over .AccessPermissionsCanonical~sortedStrings(entries~allIndexes)
    item = entries[key]
    t ||= key||.RoleCanonical~field("KIND",item[1])||.RoleCanonical~field("METHOD",item[2])
  end
  return .RoleCanonical~hash(t)

/* Server-created surface registry. No outward reference except the private
 * application dispatcher. Secure-ready inheritance + no public descendant
 * business method; all effective methods selected explicitly and pinned. */
::class SecuredSurfaceRegistry public
::method init
  expose entries sealed
  entries = .directory~new
  sealed = .false
::method admit
  expose entries sealed
  use strict arg kind,target,logicalScope,methods
  if sealed then raise syntax 88.900 array("Surface registry sealed")
  kind = .RoleCanonical~exact(kind)
  logicalScope = .RoleCanonical~exact(logicalScope)
  if entries~hasIndex(kind) then raise syntax 88.900 array("Duplicate surface kind")
  if \ .AlchemyAdoptionVerifier~verify(target,"SECURE_READY")~ok then raise syntax 98.948 array("Surface not SECURE_READY")
  /* Only allow INIT plus inherited base surfaces to remain public. Inspect
   * the entire effective instance method dictionary, including overlays. */
  s = target~instanceMethods:.Object
  base = .directory~new
  bs = .AlchemyObject~methods
  do while bs~available
    base[bs~index] = .true
    bs~next
  end
  do while s~available
    name = s~index
    m = s~item
    if name \== "INIT" & \base~hasIndex(name) then do
      if \m~isPrivate & \m~isPackage & \m~isProtected then raise syntax 98.948 array("Unprotected business surface:" name)
    end
    s~next
  end
  pinned = .directory~new
  do name over methods
    name = .RoleCanonical~exact(name)
    if base~hasIndex(name) | name == "INIT" then raise syntax 98.948 array("Base method cannot be business operation")
    m = target~instanceMethod:.Object(name)
    if m == .nil then raise syntax 98.948 array("Unknown method")
    if \m~isProtected | m~isPrivate | m~isPackage then raise syntax 98.948 array("Method not public PROTECTED")
    if pinned~hasIndex(name) then raise syntax 88.900 array("Duplicate method")
    pinned[name] = m
  end
  entries[kind] = .array~of(target,logicalScope,pinned,.directory~new)
  return self
::method requireCapability
  expose entries sealed
  use strict arg kind,name,purpose
  if sealed then raise syntax 98.948 array("Registry sealed")
  kind = .RoleCanonical~exact(kind)
  name = .RoleCanonical~exact(name)
  purpose = .RoleCanonical~exact(purpose)
  entry = entries[kind]
  if entry == .nil then raise syntax 98.948 array("Unknown surface")
  if \entry[3]~hasIndex(name) then raise syntax 98.948 array("Unknown method")
  entry[4][name] = purpose
  return self
::method capabilityPurpose
  expose entries sealed
  use strict arg kind,name
  if \sealed then return .nil
  entry = entries[kind]
  if entry == .nil then return .nil
  return entry[4][name]
::method seal
  expose sealed
  sealed = .true
  return self
::method sealed
  expose sealed
  return sealed
::method surfaces
  expose entries sealed
  if \sealed then raise syntax 88.900 array("Registry unsealed")
  out = .array~new
  do kind over .AccessPermissionsCanonical~sortedStrings(entries~allIndexes)
    entry = entries[kind]
    target = entry[1]
    do m over .AccessPermissionsCanonical~sortedStrings(entry[3]~allIndexes)
      out~append(.RoleSurface~new(target~alchemyObjectId:.AlchemyObject,target~class:.Object~id,m,entry[2]))
    end
  end
  return out
::method resolve
  expose entries sealed
  use strict arg kind,name
  if \sealed then return .nil
  entry = entries[kind]
  if entry == .nil then return .nil
  if \entry[3]~hasIndex(name) then return .nil
  target = entry[1]
  if \ .AlchemyAdoptionVerifier~verify(target,"SECURE_READY")~ok then return .nil
  current = target~instanceMethod:.Object(name)
  if current == .nil then return .nil
  if current \== entry[3][name] | \current~isProtected | current~isPrivate | current~isPackage then return .nil
  return target

/* Authentication provider contract:
 *   resolve(credential, fixedDomain) -> Directory{PRINCIPAL, APPLICATION,
 *       [ATTRIBUTES]} or .nil; identifiers and attributes originate in
 *       the verified server session, not the request. A verified bearer
 *       or web-session adapter can implement this without new credentials.
 * Factory contracts:
 *   surfaceFactory~forPrincipal(principalId, domainId) -> sealed registry
 *   resolverFactory~forPrincipal(principalId, domainId) -> real Security Effect
 */
::class SessionDispatcher public
::method init
  expose domain authenticator roles actionMap surfaceFactory resolverFactory authRing accessPolicy accessAuthority permissionAuthority audit sequence capabilityBroker zoneGate
  use strict arg domain,authenticator,roles,actionMap,surfaceFactory,resolverFactory,authRing,accessPolicy,accessAuthority,permissionAuthority,gatewayPackages,capabilityBroker=.nil,zoneGate=.nil
  domain = .RoleCanonical~exact(domain)
  if zoneGate \== .nil then if zoneGate~class \== .AuthorizationZoneGate then raise syntax 98.948 array("Invalid zone gate")
  if \actionMap~sealed | \accessPolicy~sealed | authRing == .nil then raise syntax 98.948 array("Authority configuration incomplete")
  if authenticator == .nil | roles == .nil | surfaceFactory == .nil | resolverFactory == .nil | accessAuthority == .nil | permissionAuthority == .nil then raise syntax 98.948 array("Authority dependency absent")
  if \ .GatewayGuard~probe | \ .AlchemySecurityRuntimeProfile~current~observed then raise syntax 98.948 array("Security Manager probe failed")
  if authRing~activeKeyId == "" then raise syntax 98.948 array("Attribution key missing")
  if gatewayPackages~class \== .Array | gatewayPackages~items == 0 then raise syntax 98.948 array("Gateway package list required")
  do gateway over gatewayPackages
    if gateway~class \== .Package then raise syntax 98.948 array("Invalid gateway package")
    .GatewayGuard~secureGateway(gateway)
  end
  audit = .array~new
  sequence = 0
::method dispatch
  use strict arg credential,frontDoor,name,args = (.array~new)
  return self~process(credential,frontDoor,name,args,.false)
::method query
  use strict arg credential,frontDoor,name,args = (.array~new)
  return self~process(credential,frontDoor,name,args,.true)
::method wouldAllow
  use strict arg credential,frontDoor,name,args = (.array~new)
  return self~query(credential,frontDoor,name,args)~ok
::method process private
  expose domain authenticator roles actionMap surfaceFactory resolverFactory authRing accessPolicy accessAuthority permissionAuthority audit sequence capabilityBroker zoneGate
  use strict arg credential,frontDoor,name,args,queryOnly
  signal on any name failed
  entry = actionMap~lookup(frontDoor,name)
  if entry == .nil then return .WireUIResult~failure("UNKNOWN_ACTION")
  if args~class \== .Array | args~dimension > 1 | args~size \== args~items then return .WireUIResult~failure("INVALID_ARGUMENTS")
  do item over args
    if item~class \== .String then return .WireUIResult~failure("INVALID_ARGUMENTS")
  end
  if credential~class \== .String then return .WireUIResult~failure("AUTHENTICATION_REQUIRED")
  identity = authenticator~resolve(credential,domain)
  if identity == .nil then return .WireUIResult~failure("AUTHENTICATION_REQUIRED")
  if identity["APPLICATION"] \== domain then return .WireUIResult~failure("AUTHENTICATION_SCOPE_MISMATCH")
  principalId = .RoleCanonical~exact(identity["PRINCIPAL"])
  principal = .AccessPrincipal~new(principalId,authRing~activeKeyId)~seal
  registry = surfaceFactory~forPrincipal(principalId,domain)
  if registry == .nil then return .WireUIResult~failure("SURFACE_UNAVAILABLE")
  if \registry~sealed then return .WireUIResult~failure("SURFACE_UNAVAILABLE")
  target = registry~resolve(entry[1],entry[2])
  if target == .nil then return .WireUIResult~failure("SURFACE_UNAVAILABLE")
  now = .DateTime~new
  zoneAdmission = .nil
  scalarArgs = args~copy
  if zoneGate \== .nil then do
    zoneAdmission = zoneGate~admit(credential,principalId,domain,frontDoor,name,target,entry[2],scalarArgs)
    if zoneAdmission == .nil then do
      if \queryOnly then self~recordZoneDenial(principalId,target,entry[2])
      return .WireUIResult~failure("ZONE_DENIED")
    end
  end
  compilation = roles~compile(principal,domain,now,registry~surfaces,zoneAdmission)
  if \compilation~ok then return .WireUIResult~failure(compilation~code)
  compiled = compilation~value
  resolver = resolverFactory~forPrincipal(principalId,domain)
  if resolver == .nil then return .WireUIResult~failure("SECURITY_EFFECT_UNAVAILABLE")
  controlled = .AlchemyAccessControlledDomain~new(domain,accessPolicy,accessAuthority,compiled~policy,permissionAuthority,resolver)
  sequence += 1
  request = .AccessControlRequest~new(domain||":"||sequence,principalId,domain,"FRONT_DOOR",now)
  if identity~hasIndex("ATTRIBUTES") then do
    attrs = identity["ATTRIBUTES"]
    do key over attrs~allIndexes
      request~putAttribute(key,attrs[key])
    end
  end
  request~seal
  assertion = .AuthenticationAssertion~issue(principal,authRing,"ACCESS_CONTROL",request~semanticIdentity)
  entered = controlled~enter(request,principal,assertion)
  if \entered~ok then return .WireUIResult~failure(entered~code)
  session = entered~value
  if roles~epoch(principalId) \== compiled~epoch then return .WireUIResult~failure("AUTHORITY_CHANGED")
  purpose = registry~capabilityPurpose(entry[1],entry[2])
  manager = session~securityManager
  gate = session~permissionAdapter
  ticket = ""
  if purpose \== .nil then do
    if capabilityBroker == .nil then return .WireUIResult~failure("CAPABILITY_REQUIRED")
    if args~items == 0 then return .WireUIResult~failure("CAPABILITY_REQUIRED")
    ticket = args[args~items]
    cap = capabilityBroker~resolve(ticket,principalId,target~alchemyObjectId:.AlchemyObject,entry[2],purpose)
    if cap == .nil then return .WireUIResult~failure("CAPABILITY_REQUIRED")
    args = args~copy
    args[args~items] = cap
    gate = .DispatchCapabilityGate~new(session~permissionAdapter,capabilityBroker,principalId,target,entry[2],purpose,ticket)
    manager = .AlchemySecurityManager~new(gate)
  end
  if zoneGate \== .nil then do
    gate = .DispatchZoneCheckpoint~new(gate,zoneGate,zoneAdmission,roles,compiled~epoch,credential,principalId,domain,frontDoor,name,target,entry[2],scalarArgs,args)
    manager = .AlchemySecurityManager~new(gate)
  end
  if queryOnly then do
    /* Advisory only; identical Permission adapter evaluation without a send.
     * The resolver must be non-mutating; actual invocation is re-admitted. */
    info = .directory~new
    info["OBJECT"] = target
    info["NAME"] = entry[2]
    info["ARGUMENTS"] = args~copy
    decision = gate~evaluate("METHOD",info)
    if decision~allowed then return .WireUIResult~success(.true,"ADVISORY_ALLOW")
    if decision~reason~left(5) == "ZONE_" then return .WireUIResult~failure(decision~reason)
    return .WireUIResult~failure("ADVISORY_DENY")
  end
  r = .Routine~new("RFSecuredDispatch",.array~of("use strict arg target, name, args","return target~sendWith:.Object(name,args)"))
  if purpose == .nil & zoneGate == .nil then session~secure(r)
  else r~setSecurityManager(manager)
  signal on any name invocationFailed
  answerValue = r~call(target,entry[2],args~copy)
  events = manager~auditEvents
  if events~items \== 1 then return .WireUIResult~failure("CHECKPOINT_INVARIANT")
  if \events[1]["allowed"] then return .WireUIResult~failure("CHECKPOINT_INVARIANT")
  self~record(session,compiled,target,entry[2],manager,zoneAdmission)
  if purpose \== .nil then capabilityBroker~retire(ticket)
  projection = .RFTransportValue~new~copyValue(answerValue)
  return .WireUIResult~success(projection,"SECURED_ACTION_HANDLED")
invocationFailed:
  self~record(session,compiled,target,entry[2],manager,zoneAdmission)
  events = manager~auditEvents
  if events~items > 0 then do
    if \events[events~items]["allowed"] then return .WireUIResult~failure("METHOD_DENIED")
    if purpose \== .nil then capabilityBroker~retire(ticket)
  end
  return .WireUIResult~failure("HANDLER_ERROR")
failed:
  return .WireUIResult~failure("AUTHORITY_ERROR")
::method recordZoneDenial private
  expose audit domain
  use strict arg principal,target,name
  e = .directory~new
  e["TIME"] = date("S")||"T"||time("L")
  e["PRINCIPAL"] = principal
  e["DOMAIN"] = domain
  e["CLASS"] = target~class:.Object~id
  e["OBJECT"] = target~alchemyObjectId:.AlchemyObject
  e["METHOD"] = name
  e["ALLOWED"] = .false
  e["REASON"] = "ZONE_DENIED"
  e["STAGE"] = "ZONE_ADMISSION"
  if audit~items >= 1024 then audit~delete(1)
  audit~append(e)
::method record private
  expose audit domain
  use strict arg session,compiled,target,name,manager,zoneAdmission=.nil
  do event over manager~auditEvents
    e = .directory~new
    e["TIME"] = event["time"]
    e["PRINCIPAL"] = session~principalId
    e["DOMAIN"] = domain
    e["CLASS"] = target~class:.Object~id
    e["OBJECT"] = target~alchemyObjectId:.AlchemyObject
    e["METHOD"] = name
    e["ALLOWED"] = event["allowed"]
    e["REASON"] = event["reason"]
    e["POLICY"] = compiled~policyIdentity
    e["CATALOGUE"] = compiled~catalogueIdentity
    e["EPOCH"] = compiled~epoch
    if zoneAdmission \== .nil then e["ZONE_EVIDENCE"] = zoneAdmission~identity
    if audit~items >= 1024 then audit~delete(1)
    audit~append(e)
  end
::method auditEvents
  expose audit
  out = .array~new
  do event over audit
    out~append(event~copy)
  end
  return out

/* A handler must return detached data, never a privileged object, even if
 * a transport forgot to check. Bound depth, item count and scalar lengths. */
::class RFTransportValue public
::method init
  expose remaining
  remaining = 4096
::method copyValue
  expose remaining
  use strict arg value,depth=0
  remaining -= 1
  if remaining < 0 | depth > 16 then raise syntax 98.948 array("Projection size limit")
  if value == .nil then return .nil
  if value~class == .String then do
    if value~length > 1048576 then raise syntax 98.948 array("Projection string limit")
    return value
  end
  if value~class == .Array then do
    if value~dimension > 1 | value~size \== value~items then raise syntax 98.948 array("Invalid array")
    out = .array~new
    do item over value
      out~append(self~copyValue(item,depth+1))
    end
    return out
  end
  if value~class == .Directory | value~class == .Table then do
    out = .table~new
    do key over value~allIndexes
      if key~class \== .String | key~length > 256 then raise syntax 98.948 array("Invalid projection key")
      out[key] = self~copyValue(value[key],depth+1)
    end
    return out
  end
  raise syntax 98.948 array("Non-data result refused")

/* Only a trusted user-channel confirmation service may hold this broker.
 * A random ticket names a server-owned capability. The ticket is not a
 * role grant and cannot be used on another subject/object/operation/purpose.
 * The business method must consume the capability before any side effect.
 */
::class CapabilityTicketBroker public
::method init
  expose authority tickets
  use strict arg authority
  if authority == .nil then raise syntax 98.948 array("Capability authority required")
  tickets = .table~new
::method issue
  expose authority tickets
  use strict arg principal,objectId,name,purpose,lifetime=60
  if \datatype(lifetime,"W") then raise syntax 88.900 array("Invalid capability lifetime")
  if lifetime < 1 | lifetime > 300 then raise syntax 88.900 array("Invalid capability lifetime")
  self~sweep
  if tickets~items >= 4096 then raise syntax 98.948 array("Ticket capacity")
  s = .stream~new("/dev/urandom")
  bytes = s~charIn(,32)
  s~close
  if bytes~length \== 32 then raise syntax 98.948 array("CSPRNG unavailable")
  ticket = bytes~c2x
  digest = .RoleCanonical~hash(ticket)
  if tickets~hasIndex(digest) then raise syntax 98.948 array("Ticket collision")
  cap = authority~issueForSeconds(principal,objectId,name,purpose,lifetime,ticket)
  numeric digits 20
  tickets[digest] = .array~of(cap,time("T")+lifetime)
  return ticket
::method resolve
  expose authority tickets
  use strict arg ticket,principal,objectId,name,purpose
  if ticket~class \== .String then return .nil
  if ticket~length \== 64 | ticket~verify("0123456789ABCDEF") \== 0 then return .nil
  digest = .RoleCanonical~hash(ticket)
  rec = tickets[digest]
  if rec == .nil then return .nil
  numeric digits 20
  if time("T") >= rec[2] then do
    tickets~remove(digest)
    return .nil
  end
  cap = rec[1]
  if cap~subject \== principal then return .nil
  if \authority~verify(cap,objectId,name,purpose,.false) then return .nil
  return cap
::method retire
  expose tickets
  use strict arg ticket
  if ticket~class \== .String then return .false
  return tickets~remove(.RoleCanonical~hash(ticket)) \== .nil
::method sweep private
  expose tickets
  numeric digits 20
  now = time("T")
  do digest over tickets~allIndexes
    if tickets[digest][2] <= now then tickets~remove(digest)
  end

::class DispatchCapabilityGate
::method init
  expose permission broker principal target name purpose ticket
  use strict arg permission,broker,principal,target,name,purpose,ticket
::method evaluate
  expose permission broker principal target name purpose ticket
  use strict arg checkpoint,info,legacyAuthority=.nil
  decision = permission~evaluate(checkpoint,info,legacyAuthority)
  if \decision~allowed then return decision
  if checkpoint \== "METHOD" then return .AlchemySecurityDecision~new(.false,"CAPABILITY_REQUIRED")
  if info["OBJECT"] \== target | info["NAME"] \== name then return .AlchemySecurityDecision~new(.false,"CAPABILITY_SCOPE_MISMATCH")
  args = info["ARGUMENTS"]
  if args == .nil then return .AlchemySecurityDecision~new(.false,"CAPABILITY_REQUIRED")
  if args~items == 0 then return .AlchemySecurityDecision~new(.false,"CAPABILITY_REQUIRED")
  current = broker~resolve(ticket,principal,target~alchemyObjectId:.AlchemyObject,name,purpose)
  if current == .nil then return .AlchemySecurityDecision~new(.false,"CAPABILITY_REQUIRED")
  if current \== args[args~items] then return .AlchemySecurityDecision~new(.false,"CAPABILITY_MISMATCH")
  return .AlchemySecurityDecision~new(.true,"PERMISSION_AND_CAPABILITY")

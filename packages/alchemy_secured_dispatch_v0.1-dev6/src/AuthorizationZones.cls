/* Architecture: Tom Dyer. Coding: CHATGPT.
 * Same StorageZoneBook / StorageZonePolicy contract used by Memory Fabric.
 * Zone admission can only restrict the existing permission authority.
 * No transport-supplied countries, routes, role, policy or data references.
 */
::requires "AccessRoles.cls"
::requires "StorageZoning.cls"
::requires "AlchemyObject.cls"
::requires "AlchemySecurity.cls"

::class AuthorizationZoneRules public
::method canonical class
  use strict arg countries
  if countries~class \== .String then raise syntax 88.900 array("Explicit zone country set required")
  if countries == "GLOBAL" then return countries
  return .StorageZoneCountries~canonical(countries)
::method permits class
  use strict arg countries,footprint
  if countries == .nil | footprint == "" then return .false
  countries = self~canonical(countries)
  /* Use the shared Storage policy semantics, not another geography model. */
  p = .StorageZonePolicy~new("AUTHORIZATION:CONSTRAINT","constraint",countries,"role-configuration")
  return p~permits(footprint)

::class AuthorizationDataRef
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest
  if objectId~class \== .String | objectId == "" | digest~class \== .String then raise syntax 88.900 array("Invalid zonal data identity")
  digest = digest~lower
  /* Storage references may be bare hex; MemoryZoneDataRef carries
   * sha256:hex. Preserve the exact representation for book lookup. */
  hex = digest
  if digest~left(7) == "sha256:" then hex = digest~substr(8)
  if hex~length \== 64 | hex~verify("0123456789abcdef") \== 0 then raise syntax 88.900 array("SHA256 data identity required")

/* A trusted request-local snapshot; no data/authority object is exposed
 * through query, result projection or an application role. */
::class AuthorizationZoneAdmission public
::attribute identity get
::attribute book get
::method init
  expose book identity footprint allowed
  use strict arg book,identity,footprint,allowed
::method allowsBinding
  expose footprint allowed
  use strict arg binding,role
  if \allowed then return .false
  return .AuthorizationZoneRules~permits(role~zoneCountries,footprint) & .AuthorizationZoneRules~permits(binding~zoneCountries,footprint)

/* The injected authority authenticates the actual route/socket, workgroup,
 * profile, current object generations/digests and all inputs used by the
 * exact operation. It must be independent of the transport's claimed zone.
 * We validate the correlation and enforce those facts against its current
 * shared book. No evidence or unknown endpoints means no admission. */
::class AuthorizationZoneGate public
::method init
  expose authority domainCountries dataRequirements
  use strict arg authority,domainCountries,dataRequirements
  if authority == .nil then raise syntax 88.900 array("Zone authority required")
  if \authority~zoneBook~isA(.StorageZoneBook) then raise syntax 88.900 array("Shared StorageZoneBook required")
  domainCountries = .AuthorizationZoneRules~canonical(domainCountries)
  dataRequirements = dataRequirements~copy
::method admit
  expose authority domainCountries dataRequirements
  use strict arg credential,principal,domain,door,action,target,methodName,args
  signal on any name denied
  if \dataRequirements~hasIndex(.RoleCanonical~field("FRONT",door)||.RoleCanonical~field("NAME",action)) then return .nil
  required = dataRequirements[.RoleCanonical~field("FRONT",door)||.RoleCanonical~field("NAME",action)]
  e = authority~contextFor(credential,principal,domain,door,action,target,methodName,args~copy)
  if e~class \== .Directory then return .nil
  if e["VERIFIED"] \== .true then return .nil
  if e["PRINCIPAL"] \== principal | e["DOMAIN"] \== domain | e["FRONT_DOOR"] \== door | e["ACTION"] \== action then return .nil
  if e["OBJECT_ID"] \== target~alchemyObjectId:.AlchemyObject | e["METHOD"] \== methodName then return .nil
  now = .DateTime~new
  if \e["FROM"]~isA(.DateTime) | \e["UNTIL"]~isA(.DateTime) then return .nil
  if now < e["FROM"] | now >= e["UNTIL"] then return .nil
  do k over .array~of("REVISION","WORKGROUP","PROFILE","INGRESS_ENDPOINT","EXECUTION_ENDPOINT")
    if e[k]~class \== .String | e[k] == "" then return .nil
  end
  book = authority~zoneBook
  if \book~isA(.StorageZoneBook) then return .nil
  /* Candidate8 book checks suspension before looking up the data ref.
   * This probe observes book state even for an explicitly data-free call. */
  if book~check(.nil,.array~new)~code \== "ZONE_POLICY_MISSING" then return .nil
  endpoints = .table~new
  do endpoint over book~allEndpoints
    if \endpoint~isA(.StorageZoneEndpoint) then return .nil
    endpoints[endpoint~endpointId] = endpoint
  end
  footprint = ""
  evidence = .RoleCanonical~field("DOMAIN",domain)||.RoleCanonical~field("DOMAIN_COUNTRIES",domainCountries)||.RoleCanonical~field("PRINCIPAL",principal)||.RoleCanonical~field("ACTION",action)||.RoleCanonical~field("METHOD",methodName)||.RoleCanonical~field("OBJECT",e["OBJECT_ID"])||.RoleCanonical~field("REVISION",e["REVISION"])||.RoleCanonical~field("WORKGROUP",e["WORKGROUP"])||.RoleCanonical~field("PROFILE",e["PROFILE"])
  paths = .array~new
  forward = e["FORWARD_ROUTE"]; reverse = e["REVERSE_ROUTE"]
  if \self~routePair(forward,reverse,e["INGRESS_ENDPOINT"],e["EXECUTION_ENDPOINT"]) then return .nil
  paths~append(forward~copy); paths~append(reverse~copy)
  if \self~physicalFootprint(e["EXECUTION_FOOTPRINT"],e["EXECUTION_ENDPOINT"],.true) then return .nil
  if \self~physicalFootprint(e["INGRESS_FOOTPRINT"],e["INGRESS_ENDPOINT"],.false) then return .nil
  paths~append(e["EXECUTION_FOOTPRINT"]~copy); paths~append(e["INGRESS_FOOTPRINT"]~copy)
  data = e["DATA"]
  if data~class \== .Array | data~dimension > 1 | data~size \== data~items then return .nil
  if required & data~items == 0 then return .nil
  refs = .array~new
  policies = .array~new
  do record over data
    if record~class \== .Directory then return .nil
    original = record["REF"]
    if original == .nil then return .nil
    ref = .AuthorizationDataRef~new(original~objectId,original~digest)
    policy = book~policy(ref)
    if policy == .nil then return .nil
    source = record["SOURCE_ENDPOINT"]
    if \self~routePair(record["FORWARD_ROUTE"],record["REVERSE_ROUTE"],source,e["EXECUTION_ENDPOINT"]) then return .nil
    if \self~physicalFootprint(record["SOURCE_FOOTPRINT"],source,.true) then return .nil
    paths~append(record["FORWARD_ROUTE"]~copy); paths~append(record["REVERSE_ROUTE"]~copy)
    paths~append(record["SOURCE_FOOTPRINT"]~copy)
    refs~append(ref); policies~append(policy)
    evidence ||= .RoleCanonical~field("DATA_ID",ref~objectId)||.RoleCanonical~field("DIGEST",ref~digest)||.RoleCanonical~field("POLICY_EVIDENCE",policy~evidenceRef)||.RoleCanonical~field("COUNTRIES",policy~countries)
  end
  do path over paths
    evidence ||= .RoleCanonical~field("PATH_LENGTH",path~items)
    do id over path
      if id~class \== .String | id~pos(":") < 2 | id~right(1) == ":" then return .nil
      endpoint = endpoints[id]
      if endpoint == .nil then return .nil
      if endpoint~expired then return .nil
      countries = .StorageZoneCountries~canonical(endpoint~countries)
      footprint = strip(footprint countries)
      evidence ||= .RoleCanonical~field("ENDPOINT",id)||.RoleCanonical~field("COUNTRIES",countries)||.RoleCanonical~field("ENDPOINT_EVIDENCE",endpoint~evidenceRef)||.RoleCanonical~field("ENDPOINT_EXPIRY",endpoint~expiresAt)
    end
  end
  footprint = .StorageZoneCountries~canonical(footprint)
  if \ .AuthorizationZoneRules~permits(domainCountries,footprint) then return .nil
  /* Every data input restricts the complete request and data footprint.
   * This is an intersection, never union or preference ranking. */
  if policies~items > 0 then do
    intersection = .StorageZonePolicy~derive("AUTHORIZATION:INPUTS", "intersection",policies,"request-input-intersection")
    if \intersection~permits(footprint) then return .nil
  end
  do i = 1 to refs~items
    ref = refs[i]; prior = policies[i]
    do path over paths
      if book~check(ref,path)~allowed \== .true then return .nil
    end
    current = book~policy(ref)
    if current == .nil then return .nil
    if current~evidenceRef \== prior~evidenceRef | current~countries \== prior~countries then return .nil
  end
  if authority~zoneBook \== book then return .nil
  /* Recheck the same endpoint attestations around the book checks,
   * including data-free operations that do not call book~check. */
  currentEndpoints = .table~new
  do ep over book~allEndpoints
    currentEndpoints[ep~endpointId] = ep
  end
  do path over paths
    do id over path
      ep = currentEndpoints[id]
      if ep == .nil then return .nil
      if ep~expired then return .nil
      if ep~countries \== endpoints[id]~countries | ep~evidenceRef \== endpoints[id]~evidenceRef | ep~expiresAt \== endpoints[id]~expiresAt then return .nil
    end
  end
  if book~check(.nil,.array~new)~code \== "ZONE_POLICY_MISSING" then return .nil
  if authority~zoneBook \== book then return .nil
  return .AuthorizationZoneAdmission~new(book,.RoleCanonical~hash(evidence),footprint,.true)
denied:
  return .nil
::method physicalFootprint private
  use strict arg path,endpoint,physical
  if path~class \== .Array | path~dimension > 1 | path~items \== path~size | path~items == 0 | path~items > 128 then return .false
  if path[1] \== endpoint then return .false
  if endpoint~left(5) == "NODE:" then physical = .true
  if physical then if endpoint~left(5) \== "NODE:" then return .false
  if \physical then if endpoint~left(10) \== "RECIPIENT:" then return .false
  provider = .false; workspace = .false
  do id over path
    if id~class \== .String then return .false
    parse var id kind ":" value
    if value == "" | wordpos(kind,"NODE PROVIDER WORKSPACE STAGE ROUTE RECIPIENT") == 0 then return .false
    if kind == "PROVIDER" then provider = .true
    if kind == "WORKSPACE" then workspace = .true
  end
  if physical then return provider & workspace
  return .true
::method routePair private
  use strict arg forward,reverse,source,destination
  if source~class \== .String | destination~class \== .String | source == "" | destination == "" then return .false
  do path over .array~of(forward,reverse)
    if path~class \== .Array | path~dimension > 1 | path~size \== path~items | path~items == 0 | path~items > 128 then return .false
  end
  if forward[1] \== source | forward[forward~items] \== destination then return .false
  if reverse[1] \== destination | reverse[reverse~items] \== source then return .false
  if source == destination & forward~items == 1 & reverse~items == 1 then return .true
  do path over .array~of(forward,reverse)
    if path~items < 3 then return .false
    found = .false
    do id over path
      if id~class == .String then if id~left(6) == "ROUTE:" & id~length > 6 then found = .true
    end
    if \found then return .false
  end
  return .true

/* Used as the policy of the actual interpreter Security Manager. The query
 * enters this very same gate without sending the protected method. */
::class DispatchZoneCheckpoint public
::method init
  expose delegate zoneGate prior roles epoch credential principal domain door action target methodName scalarArgs sendArgs
  use strict arg delegate,zoneGate,prior,roles,epoch,credential,principal,domain,door,action,target,methodName,scalarArgs,sendArgs
  scalarArgs = scalarArgs~copy; sendArgs = sendArgs~copy
::method evaluate
  expose delegate zoneGate prior roles epoch credential principal domain door action target methodName scalarArgs sendArgs
  use strict arg checkpoint,info,legacyAuthority=.nil
  signal on any name denied
  if checkpoint \== "METHOD" | info["OBJECT"] \== target | info["NAME"] \== methodName then return .AlchemySecurityDecision~new(.false,"ZONE_CHECKPOINT_MISMATCH")
  actual = info["ARGUMENTS"]
  if actual~class \== .Array | actual~items \== sendArgs~items | actual~size \== sendArgs~size then return .AlchemySecurityDecision~new(.false,"ZONE_ARGUMENT_MISMATCH")
  do i = 1 to sendArgs~items
    if actual[i] \== sendArgs[i] then return .AlchemySecurityDecision~new(.false,"ZONE_ARGUMENT_MISMATCH")
  end
  current = zoneGate~admit(credential,principal,domain,door,action,target,methodName,scalarArgs)
  if current == .nil then return .AlchemySecurityDecision~new(.false,"ZONE_DENIED")
  if current~book \== prior~book | current~identity \== prior~identity then return .AlchemySecurityDecision~new(.false,"ZONE_AUTHORITY_CHANGED")
  if roles~epoch(principal) \== epoch then return .AlchemySecurityDecision~new(.false,"ROLE_AUTHORITY_CHANGED")
  decision = delegate~evaluate(checkpoint,info,legacyAuthority)
  if \decision~allowed then return decision
  /* A resolver can cause policy/admission changes; recheck before allow. */
  current = zoneGate~admit(credential,principal,domain,door,action,target,methodName,scalarArgs)
  if current == .nil then return .AlchemySecurityDecision~new(.false,"ZONE_DENIED")
  if current~book \== prior~book | current~identity \== prior~identity then return .AlchemySecurityDecision~new(.false,"ZONE_AUTHORITY_CHANGED")
  if roles~epoch(principal) \== epoch then return .AlchemySecurityDecision~new(.false,"ROLE_AUTHORITY_CHANGED")
  return decision
denied:
  return .AlchemySecurityDecision~new(.false,"ZONE_AUTHORITY_ERROR")

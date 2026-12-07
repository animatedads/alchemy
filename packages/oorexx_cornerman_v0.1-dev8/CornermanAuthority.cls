/* CornermanAuthority.cls -- assembles the secured front doors: who the
 * caller is, which roles they hold in which scope, and which surface
 * methods those roles reach
 *
 *  Architecture: Tom Dyer (7 Dec 2026): the Security Manager knows the user,
 *                the roles and the application scope.
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Kit:          alchemy_secured_dispatch_v0.1-dev2 (SessionDispatcher,
 *                SecuredSurfaceRegistry, ActionMap, CapabilityTicketBroker,
 *                GatewayGuard) and oorexx_access_roles_v0.1-dev2, by ChatGPT;
 *                oorexx_access_permissions_v0.2, alchemy_objects_v0.8,
 *                security_effect_v0.14, institutional_policy_v0.8.
 *  Expectations: tests/secured/expected.txt (sealed, REQ-00008323)
 *  Source zone:  TRUSTED (assembly; holds keys and builds the dispatchers)
 *
 *  Keys (Tom's): <secrets>/attribution.key signs the service's own
 *  authentication assertions, capabilities and evidence; <secrets>/access.key
 *  signs Access Control decisions. Each is 32 hex digits (SipHash-2-4-128).
 *  Without them nothing is assembled and the front doors refuse (CS15).
 */

::requires "AccessRoles.cls"
::requires "SecuredDispatch.cls"
::requires "AlchemyAccessPermissionsAdapter.cls"
::requires "AlchemyEvidence.cls"
::requires "CornermanRoles.cls"
::requires "CornermanSurfaces.cls"
::requires "CornermanGateway.cls"
::requires "SecurityEffect.cls"

::class CmAuthority public
::attribute ready get
::attribute problem get
::attribute gateway get
::attribute mcpDoor get
::attribute webDoor get
::attribute lockVerified get

::method init
  expose service signin oauth store clock ready problem gateway mcpDoor webDoor ring capabilities sealer broker roles registries lockVerified accessPolicy accessAuthority permissionAuthority toolsClass fieldsByOp
  use strict arg service, signin, oauth, secretsDir, store, clock
  ready = .false
  /* the MCP tools as the service publishes them (ShCornermanBroker) */
  toolsClass = service~toolCatalogue
  fieldsByOp = self~mcpFields
  problem = ""
  gateway = .nil
  lockVerified = .false
  registries = .table~new
  sep = .File~separator
  attribution = .CmAuthority~keyFrom(secretsDir || sep || "attribution.key")
  access = .CmAuthority~keyFrom(secretsDir || sep || "access.key")
  if attribution = "" | access = "" then do
    problem = "no attribution.key or access.key in the secrets directory"
    return
  end
  signal on any name broken
  ring = .CryptoMacKeyRing~new
  ring~addKey("attribution", attribution)
  proofRing = .CryptoMacKeyRing~new
  proofRing~addKey("access", access)
  accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing, "access"), .AuthenticationVerifier~new(ring))
  permissionAuthority = .PermissionAuthority~new
  sealer = .AlchemyMacSealer~new(ring)
  capabilities = .AlchemyCapabilityAuthority~new(ring)
  broker = .CapabilityTicketBroker~new(capabilities)
  roles = .RoleAuthority~new(.CmRoles~catalogue, store, .CmRoles~ceilings)
  earlier = .DateTime~fromUtcIsoDate("2026-01-01T00:00:00.000000Z")
  accessPolicy = .AccessControlPolicy~new("CORNERMAN.ENTRY", "1", "DENY", earlier, .nil, "SERVICE", "SERVICE")
  do d over .array~of(.CmRoles~MCP, .CmRoles~WEB)
    rule = .AccessControlRule~new("ENTER:" || d, 100, "ALLOW", "*", d, "FRONT_DOOR")
    rule~requireAttribute("ACCOUNT_STATE", "ACTIVE")
    accessPolicy~addRule(rule~seal)
  end
  accessPolicy~seal
  gatewayPackage = .CmGateway~package
  /* one action map per door: the MCP door knows only the tools, the web
     door only the user-channel actions                                   */
  mcpDoor = self~newDispatcher(.CmRoles~MCP, self~actionMap("mcp"), gatewayPackage)
  webDoor = self~newDispatcher(.CmRoles~WEB, self~actionMap("wire"), gatewayPackage)
  gateway = .CmGateway~new(mcpDoor, webDoor, self~mcpFields, self~webFields, self~sensitive)
  lockVerified = self~verifyLock
  if \lockVerified then do
    problem = "the gateway package is not locked"
    gateway = .nil
    return
  end
  ready = .true
  return
broken:
  problem = "assembly failed:" condition("O")["CODE"] condition("O")["MESSAGE"]
  gateway = .nil
  return

::method kit
  /* dev8: the keys' authorities, for the admin scope assembled beside the
     doors (CornermanAdmin.cls); trusted assembly code only               */
  expose ring accessAuthority permissionAuthority sealer capabilities
  d = .directory~new
  d~RING = ring
  d~ACCESS = accessAuthority
  d~PERMISSION = permissionAuthority
  d~SEALER = sealer
  d~CAPABILITIES = capabilities
  return d

::method keyFrom class
  use strict arg file
  if \.File~new(file)~exists then return ""
  k = linein(file)~strip
  call stream file, "c", "close"
  if k~length <> 32 | k~verify("0123456789abcdefABCDEF") > 0 then return ""
  return k~lower

::method newDispatcher
  /* also used by tests to map a surface into a scope it does not belong to */
  expose service signin oauth roles ring accessPolicy accessAuthority permissionAuthority broker
  use strict arg domain, map, gatewayPackage = (.CmGateway~package)
  ident = .CmAuthenticator~new(signin, oauth)
  return .SessionDispatcher~new(domain, ident, roles, map, self, .CmResolverFactory~new, ring, accessPolicy, accessAuthority, permissionAuthority, .array~of(gatewayPackage), broker)

/* ---- the fixed server data: action map, field orders, sensitive set ---- */
::method actionMap
  expose toolsClass
  use strict arg door
  map = .ActionMap~new
  if door = "mcp" then do t over toolsClass~tools
    op = toolsClass~operation(t[1])
    map~add("mcp", op, "TENANT", .CmAuthority~methodOf(op))
  end
  if door = "wire" then do a over self~webFields~allIndexes
    map~add("wire", a, "USER", a~changeStr(".", ""))
  end
  return map~seal

::method methodOf class
  /* SLEEPERHOLD.SLOT.SEARCH -> SLOTSEARCH */
  use strict arg op
  parse value op~upper with "SLEEPERHOLD." rest
  return rest~changeStr(".", "")

::method mcpFields
  expose toolsClass
  out = .directory~new
  do t over toolsClass~tools
    out[toolsClass~operation(t[1])~upper] = .CmAuthority~fieldsOf(t)
  end
  return out

::method fieldsFor
  expose fieldsByOp
  use strict arg op
  f = fieldsByOp[op~upper]
  if f == .nil then return .array~new
  return f~copy

::method fieldsOf class
  /* required then optional, each once, in the tool's own order */
  use strict arg t
  fields = .array~new
  do f over t[4]
    if fields~index(f) == .nil then fields~append(f)
  end
  do f over t[5]
    if fields~index(f) == .nil then fields~append(f)
  end
  /* the policy layer's own two (dev3): a declared purpose, an override */
  do f over .array~of("purpose", "overrideRef")
    if fields~index(f) == .nil then fields~append(f)
  end
  return fields

::method webFields
  d = .directory~new
  d["OPINION.CONFIRM"] = .array~of("quoteId")
  d["POLICY.ACKNOWLEDGE"] = .array~of("sha256")
  d["POLICY.OVERRIDE"] = .array~of("callRef")
  d["FRONTED.UPLOADPAGE"] = .array~of("jobId")
  d["FRONTED.PREPARE"] = .array~of("jobId")          /* dev7: no path (FS01) */
  d["FRONTED.UPLOADTICKET"] = .array~of("jobId", "label")
  d["FRONTED.CONFIRM"] = .array~of("jobId", "roles", "retain")
  d["FRONTED.DOWNLOADTICKET"] = .array~of("jobId")
  d["FRONTED.CONFIRMRETAIN"] = .array~of("jobId")
  d["OAUTH.REVOKECLIENT"] = .array~of("clientId")
  /* dev8: the admin's second factor, on the user channel (AD04, AD05) */
  d["ADMIN.TOTPBEGIN"] = .array~of("sessionRef")
  d["ADMIN.TOTPCONFIRM"] = .array~of("code")
  d["ADMIN.ELEVATE"] = .array~of("code", "sessionRef")
  return d

::method sensitive
  d = .directory~new
  do a over .array~of("OPINION.CONFIRM", "POLICY.OVERRIDE", "FRONTED.DOWNLOADTICKET", "OAUTH.REVOKECLIENT")
    d[a] = .true
  end
  return d

/* ---- the surface factory contract: forPrincipal(principal, domain) ---- */
::method forPrincipal
  expose service signin sealer capabilities registries
  use strict arg principalId, domainId
  acc = signin~accountById(.CmAuthority~accountOf(principalId))
  if acc == .nil then do
    registries~remove(principalId)
    return .nil
  end
  reg = registries[principalId]
  if reg \== .nil then return reg
  scope = .CmRoles~scopeOf(acc~TENANT)
  t = .CmTenantSurface~new(sealer, capabilities, service, acc)
  u = .CmUserSurface~new(sealer, capabilities, service, acc)
  reg = .SecuredSurfaceRegistry~new
  reg~admit("TENANT", t, scope, .array~of("HOLDCHECK", "HOLDREFRAME", "SLOTSTORE", "SLOTSEARCH", "SLOTRECALL", "OPINIONPREPARE", "OPINIONSEND", "OPINIONSTATUS", "POLICYSTATEMENT", "POLICYRECORD", "FRONTEDOPEN", "FRONTEDFETCH", "FRONTEDRETURN", "FRONTEDRETAIN", "FRONTEDSTATUS"))
  reg~admit("USER", u, scope, .array~of("OPINIONCONFIRM", "POLICYACKNOWLEDGE", "POLICYOVERRIDE", "FRONTEDUPLOADPAGE", "FRONTEDPREPARE", "FRONTEDUPLOADTICKET", "FRONTEDCONFIRM", "FRONTEDDOWNLOADTICKET", "FRONTEDCONFIRMRETAIN", "OAUTHREVOKECLIENT", "ADMINTOTPBEGIN", "ADMINTOTPCONFIRM", "ADMINELEVATE"))
  do m over .array~of("OPINIONCONFIRM", "POLICYOVERRIDE", "FRONTEDDOWNLOADTICKET", "OAUTHREVOKECLIENT")
    reg~requireCapability("USER", m, .CmUserSurface~PURPOSE)
  end
  reg~seal
  if registries~items >= 1024 then registries~empty
  registries[principalId] = reg
  return reg

::method forget
  /* a tenant has left this node: drop its surfaces */
  expose registries
  use strict arg accountId
  registries~remove(.CmAuthority~principalOf(accountId))

/* principal ids are exact and upper-case in the kit; account ids are
   mixed-case, so the principal is the account id in hex                  */
::method principalOf class
  use strict arg accountId
  return "A" || accountId~c2x
::method accountOf class
  use strict arg principalId
  return principalId~substr(2)~x2c

/* ---- one-use tickets: minted only by the trusted user-channel page ---- */
::method mintTicket
  expose signin broker
  use strict arg sessionId, action
  acc = signin~resolve(sessionId)
  if acc == .nil then return ""
  principal = .CmAuthority~principalOf(acc~ACCOUNT)
  reg = self~forPrincipal(principal, .CmRoles~WEB)
  if reg == .nil then return ""
  methodName = action~upper~changeStr(".", "")
  target = reg~resolve("USER", methodName)
  if target == .nil then return ""
  return broker~issue(principal, target~alchemyObjectId:.AlchemyObject, methodName, .CmUserSurface~PURPOSE)

/* ---- roles for accounts ---- */
::method bindUser
  expose store clock
  use strict arg accountId, tenant, role = (.CmRoles~USER)
  id = "B" || randomHex(12)~upper
  /* the kit compiles roles at the real time, not the service's clock */
  b = .RoleBinding~new(id, .CmAuthority~principalOf(accountId), role, .CmRoles~scopeOf(tenant), .DateTime~new - .TimeSpan~new(0, 0, 1), .nil, "SERVICE")~seal
  return store~bind(b)

::method revokeUser
  expose store clock
  use strict arg accountId, by = "SERVICE"
  return store~revokeAll(.CmAuthority~principalOf(accountId), .DateTime~new, by)

::method rolesOf
  /* dev8: the roles an account holds now, for the admin's workspace */
  expose store
  use strict arg accountId
  out = ""
  do b over store~inForce(.CmAuthority~principalOf(accountId), .DateTime~new)
    out = out b~roleId
  end
  return out~strip

::method purgeUser
  expose store
  use strict arg accountId
  self~forget(accountId)
  return store~purgePrincipal(.CmAuthority~principalOf(accountId))

::method verifyLock private
  /* CS10: a direct protected call from the locked gateway is refused */
  expose gateway sealer capabilities
  probe = .CmTenantSurface~new(sealer, capabilities, .nil, .nil)
  signal on syntax name refused
  x = gateway~lockProbe(probe)
  return .false
refused:
  return condition("O")["CODE"] == "98.948"

::method lastDecision
  /* the newest audit record of a door, for the service log (CS16); "" when
     the door has recorded nothing since the last time it was asked       */
  expose lastSeen
  use strict arg door
  if \var("LASTSEEN") then lastSeen = .table~new
  events = door~auditEvents
  if events~items = 0 then return ""
  e = events[events~items]
  if e["TIME"]~string == lastSeen[door~identityHash] then return ""
  lastSeen[door~identityHash] = e["TIME"]~string
  /* the principal by digest: an account id is not written to the log */
  return "principal" .RoleCanonical~hash(e["PRINCIPAL"])~left(16) "scope" e["DOMAIN"] "class" e["CLASS"] "method" e["METHOD"] "object" e["OBJECT"] "allowed" e["ALLOWED"] "policy" e["POLICY"]~left(16) "catalogue" e["CATALOGUE"]~left(16) "epoch" e["EPOCH"]

::routine randomHex
  use strict arg bytes
  s = .stream~new("/dev/urandom")
  s~open("read")
  b = s~charIn(, bytes)
  s~close
  if b~length <> bytes then raise syntax 98.948 array("CSPRNG unavailable")
  return b~c2x~lower

/* ------------------------------------------------------------------ */
::class CmAuthenticator public
/* The kit's authenticator contract: resolve(credential, domain) answers
   PRINCIPAL, APPLICATION and ATTRIBUTES from server-verified state, or .nil. */
::method init
  expose signin oauth
  use strict arg signin, oauth
::method resolve
  expose signin oauth
  use strict arg credential, domain
  acc = .nil
  if domain = .CmRoles~MCP then do
    h = .directory~new
    h["Authorization"] = "Bearer" credential
    who = oauth~bearer(h)
    if who~isA(.directory) then return .nil
    acc = signin~accountById(who)
  end
  else if domain = .CmRoles~WEB then acc = signin~resolve(credential)
  if acc == .nil then return .nil
  d = .directory~new
  d["PRINCIPAL"] = .CmAuthority~principalOf(acc~ACCOUNT)
  d["APPLICATION"] = domain
  a = .directory~new
  a["ACCOUNT_STATE"] = signin~accountState(acc~ACCOUNT)
  d["ATTRIBUTES"] = a
  return d

/* ------------------------------------------------------------------ */
::class CmResolverFactory public
/* A real Security Effect assessment per invocation (the kit requires one) */
::method forPrincipal
  use strict arg principalId, domainId
  now = .DateTime~new
  snapshot = .SecuritySnapshot~new("CORNERMAN", principalId, now)~seal
  framework = .SecurityPolicyFramework~new("CORNERMAN.SECURITY", "1", now - .TimeSpan~new(0, 0, 0, 0, 2), .nil, "SERVICE", "SERVICE")~seal
  return .CmResolver~new(principalId, snapshot, framework)

::class CmResolver public
::method init
  expose principal snapshot framework
  use strict arg principal, snapshot, framework
::method assessmentFor
  expose principal snapshot framework
  use strict arg subject, obj, methodName, args, info
  if principal \== subject then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action = .SecurityActionSurface~new("INVOKE", principal, "METHOD_INVOCATION", .DateTime~new, "NORMAL", methodName)
  action~putAttribute("OBJECT_ID", obj~alchemyObjectId:.AlchemyObject)
  action~putAttribute("METHOD", methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal, snapshot, framework)

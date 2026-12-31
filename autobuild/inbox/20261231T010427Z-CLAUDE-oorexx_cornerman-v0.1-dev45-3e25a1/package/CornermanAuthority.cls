/* CornermanAuthority.cls -- assembles the secured front doors: who the
 * caller is, which roles they hold in which scope, which surface methods
 * those roles reach, and (dev9) in which countries
 *
 *  Architecture: Tom Dyer (7 Dec 2026): the Security Manager knows the user,
 *                the roles and the application scope. dev9 (19:57, 19:58,
 *                20:08, 23:32 and 23:4x): both doors under zonal role
 *                authorization, on the zone file Tom signs.
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Kit:          alchemy_secured_dispatch_v0.1-dev6 (AuthorizationConfiguration,
 *                ApplicationAuthorization, SecuredIngress, CapabilityTicketBroker,
 *                zonal gate) and oorexx_access_roles_v0.1-dev3, by ChatGPT;
 *                oorexx_access_permissions_v0.2, alchemy_objects_v0.8,
 *                security_effect_v0.14, institutional_policy_v0.8.
 *  Expectations: tests/secured/expected.txt (REQ-00008323);
 *                tests/doors/expected.txt DZ01-DZ13 (REQ-00008609)
 *  Source zone:  TRUSTED (assembly; holds keys and starts the door services)
 *
 *  Keys (Tom's): <secrets>/attribution.key signs the service's own
 *  authentication assertions, capabilities and evidence; <secrets>/access.key
 *  signs Access Control decisions. Each is 32 hex digits (SipHash-2-4-128).
 *  Without them nothing is assembled and the front doors refuse (CS15).
 *  dev9: the doors' countries come from <secrets>/zone.book (DOMAIN and ROLE
 *  lines), verified under <secrets>/zone.key; without a sound zone file the
 *  doors refuse too (DZ02). The kit is still assembled, for the admin scope.
 */

::requires "CornermanPrograms.cls"   /* dev34: a program's key */
::requires "SleeperHoldVault.cls"
::requires "AccessRoles.cls"
::requires "ApplicationAuthorization.cls"
::requires "AlchemyAccessPermissionsAdapter.cls"
::requires "AlchemyEvidence.cls"
::requires "CornermanRoles.cls"
::requires "CornermanSurfaces.cls"
::requires "CornermanGateway.cls"
::requires "CornermanZones.cls"
::requires "SecurityEffect.cls"
::requires "CornermanPlugins.cls"        /* dev23: channel products as plugins */
::requires "CornermanPluginProbe.cls"    /* dev23 (PL06): locked like the gateway */

::class CmAuthority public
::constant module_version "0.1-dev43"
::constant module_lastChanged "2026-12-27"
::attribute ready get
::attribute problem get
::attribute gateway get          /* the host's door facade (CmDoorHost) */
::attribute mcpDoor get          /* the MCP door's ApplicationAuthorization */
::attribute webDoor get          /* the web door's ApplicationAuthorization */
::attribute lockVerified get
::attribute zones get            /* dev9: the doors' zone adapter */
::attribute kitReady get         /* the keys' authorities exist (admin scope) */
::attribute policyDigest get     /* dev23 (PL07): SHA-256 of what the doors' policy was built from */
::attribute pluginLockVerified get  /* dev23 (PL06): a direct call to a plugin method is refused */

::method init
  expose service signin oauth store clock ready problem gateway mcpDoor webDoor ring capabilities sealer broker registries lockVerified accessAuthority permAuthority toolsClass fieldsByOp zoneFileObj zones config roleCountries kitReady lockedGateway plugins policyDigest pluginLockVerified
  use strict arg service, signin, oauth, secretsDir, store, clock, zoneFileObj = .nil
  ready = .false
  kitReady = .false
  policyDigest = ""
  pluginLockVerified = .false
  /* dev23: the plugins Tom's book admits on this node (CornermanPlugins.cls) */
  plugins = .nil
  if service \== .nil then if service~hasMethod("PLUGINS") then plugins = service~plugins
  /* the MCP tools as the service publishes them (ShCornermanBroker) */
  toolsClass = service~toolCatalogue
  fieldsByOp = self~mcpFields
  problem = ""
  gateway = .nil
  mcpDoor = .nil
  webDoor = .nil
  zones = .nil
  config = .nil
  lockVerified = .false
  registries = .table~new
  roleCountries = .table~new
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
  permAuthority = .PermissionAuthority~new
  sealer = .AlchemyMacSealer~new(ring)
  capabilities = .AlchemyCapabilityAuthority~new(ring)
  broker = .CapabilityTicketBroker~new(capabilities)
  kitReady = .true
  /* dev9: the zone file (DZ02) */
  if zoneFileObj == .nil then do
    problem = "zone authority unavailable: no zone file"
    return
  end
  if \zoneFileObj~ok then do
    problem = "zone authority unavailable:" zoneFileObj~problem
    return
  end
  do d over .array~of(.CmRoles~MCP, .CmRoles~WEB)
    if zoneFileObj~domains[d] == .nil then do
      problem = "zone authority unavailable: the zone file gives no DOMAIN line for" d
      return
    end
  end
  do r over .array~of(.CmRoles~USER, .CmRoles~READONLY)
    if zoneFileObj~roles[r] == .nil then do
      problem = "zone authority unavailable: the zone file gives no ROLE line for" r
      return
    end
    roleCountries[r] = zoneFileObj~roles[r]
  end
  zones = .CmDoorZoneAuthority~new(zoneFileObj, service)
  config = self~configure(.nil)
  gatewayPackage = .CmGateway~package
  probePackage = .CmPluginProbe~package
  programs = .nil
  if service \== .nil then if service~hasMethod("PROGRAMS") then programs = service~programs
  mcpDoor = config~start(.CmRoles~MCP, .CmAuthenticator~new(signin, oauth, programs), self, .CmResolverFactory~new, ring, accessAuthority, permAuthority, .array~of(gatewayPackage, probePackage), broker)
  webDoor = config~start(.CmRoles~WEB, .CmAuthenticator~new(signin, oauth), self, .CmResolverFactory~new, ring, accessAuthority, permAuthority, .array~of(gatewayPackage, probePackage), broker)
  lockedGateway = .CmGateway~new(self~mcpFields, self~webFields, self~sensitive)
  gateway = .CmDoorHost~new(mcpDoor, webDoor, lockedGateway)
  lockVerified = self~verifyLock
  if \lockVerified then do
    problem = "the gateway package is not locked"
    gateway = .nil
    return
  end
  pluginLockVerified = self~verifyPluginLock
  if \pluginLockVerified then do
    problem = "a plugin method can be called directly from locked code"
    gateway = .nil
    return
  end
  ready = .true
  return
broken:
  problem = "assembly failed:" condition("O")["CODE"] condition("O")["MESSAGE"]
  gateway = .nil
  return

::method configure private
  /* one zonal configuration for both doors (DZ01); extra: .nil, or an
     action array (domain, door, name, kind, method) mapped in addition, for
     the CS06 probe only                                                  */
  expose zoneFileObj zones store roleCountries toolsClass plugins policyDigest
  use strict arg extra
  pl = .array~new                 /* dev23 (PL07): what the policy is built from */
  earlier = .DateTime~fromUtcIsoDate("2026-01-01T00:00:00.000000Z")
  cfg = .AuthorizationConfiguration~new("CORNERMAN.DOORS", "1", "SERVICE", "TOM", earlier, .nil, store, zones)
  cfg~defineDomain(.CmRoles~MCP, zoneFileObj~domains[.CmRoles~MCP])
  cfg~defineDomain(.CmRoles~WEB, zoneFileObj~domains[.CmRoles~WEB])
  /* the dev6 ceilings, method by method */
  do m over .CmAuthority~TENANT_METHODS~makeArray(" ")
    cfg~allowSurface(.CmRoles~MCP, .CmRoles~TENANT_CLASS, m)
    cfg~allowSurface(.CmRoles~WEB, .CmRoles~TENANT_CLASS, m)
    pl~append("CEILING MCP+WEB" .CmRoles~TENANT_CLASS m)
  end
  do m over .CmAuthority~USER_METHODS~makeArray(" ")
    cfg~allowSurface(.CmRoles~WEB, .CmRoles~USER_CLASS, m)
    pl~append("CEILING WEB" .CmRoles~USER_CLASS m)
  end
  /* dev23: each admitted plugin's surface, method by method, MCP only */
  do pm over self~pluginManifests
    cls = pm~surface~upper
    do t over pm~calls
      cfg~allowSurface(.CmRoles~MCP, cls, t["method"])
      pl~append("CEILING MCP" cls t["method"])
    end
    do t over pm~webCalls      /* dev40 (YN02), dev43 (PG09): the approvals, and the tools that the plugin's page names */
      cfg~allowSurface(.CmRoles~WEB, cls, t["method"])
      pl~append("CEILING WEB" cls t["method"])
    end
  end
  /* the dev6 roles and grants, with the zone file's countries */
  cfg~defineRole(.CmRoles~USER, "1", "everything on the account's own tenant: hold, slots, opinions, policy, Fronted, and the user channel", roleCountries[.CmRoles~USER])
  cfg~grant(.CmRoles~USER, "TENANT_ALL", 100, "ALLOW", .CmRoles~TENANT_CLASS, "*", "TENANT:{TENANT}")
  cfg~grant(.CmRoles~USER, "USER_ALL", 100, "ALLOW", .CmRoles~USER_CLASS, "*", "TENANT:{TENANT}")
  cfg~defineRole(.CmRoles~READONLY, "1", "searches, recalls, statements and status on the account's own tenant", roleCountries[.CmRoles~READONLY])
  do m over .array~of("SLOTSEARCH", "SLOTRECALL", "POLICYSTATEMENT", "OPINIONSTATUS", "FRONTEDSTATUS", "SERVICESTATUS", "USAGESTATUS")
    cfg~grant(.CmRoles~READONLY, "READ_" || m, 100, "ALLOW", .CmRoles~TENANT_CLASS, m, "TENANT:{TENANT}")
  end
  pl~append("ROLE USER" roleCountries[.CmRoles~USER] "TENANT_ALL USER_ALL")
  pl~append("ROLE READONLY" roleCountries[.CmRoles~READONLY] "SLOTSEARCH SLOTRECALL POLICYSTATEMENT OPINIONSTATUS FRONTEDSTATUS SERVICESTATUS USAGESTATUS")
  /* dev23: a plugin's tools for USER; its READONLY-scoped tools for READONLY too */
  do pm over self~pluginManifests
    cls = pm~surface~upper
    do t over pm~calls
      cfg~grant(.CmRoles~USER, "P_" || pm~id~upper || "_" || t["method"], 100, "ALLOW", cls, t["method"], "TENANT:{TENANT}")
      pl~append("GRANT USER" cls t["method"])
      if pm~scopes[t["scope"]] == "READONLY" then do
        cfg~grant(.CmRoles~READONLY, "P_" || pm~id~upper || "_" || t["method"], 100, "ALLOW", cls, t["method"], "TENANT:{TENANT}")
        pl~append("GRANT READONLY" cls t["method"])
      end
    end
    do t over pm~approvals      /* dev40 */
      cfg~grant(.CmRoles~USER, "P_" || pm~id~upper || "_" || t["method"], 100, "ALLOW", cls, t["method"], "TENANT:{TENANT}")
      pl~append("GRANT USER" cls t["method"])
    end
  end
  do d over .array~of(.CmRoles~MCP, .CmRoles~WEB)
    cfg~entryRule(d, "ENTER:" || d, 100, "ALLOW")
  end
  /* the actions and their fields, in the server's order; data-free only
     where the call reads no tenant data (Tom, 23:4x)                     */
  do t over toolsClass~tools
    op = toolsClass~operation(t[1])~upper
    f = .CmAuthority~fieldsOf(t)
    f~append("caller")
    cfg~action(.CmRoles~MCP, "mcp", op, "TENANT", .CmAuthority~methodOf(op), f, \.CmAuthority~dataFree(op))
    pl~append("ACTION MCP" op "TENANT" .CmAuthority~methodOf(op) f~makeString("L", ","))
  end
  /* dev23: each plugin tool: PLUGIN.<ID>.<VERB>, its schema's fields, then
     the request's id and the caller; every one reads tenant data          */
  do pm over self~pluginManifests
    do t over pm~calls
      op = .CmPluginRegistry~opOf(pm~id, t["verb"])
      f = t["schema"]~fields~copy
      f~append("requestId")
      f~append("caller")
      cfg~action(.CmRoles~MCP, "mcp", op, "P_" || pm~id~upper, t["method"], f, .true)
      pl~append("ACTION MCP" op "P_" || pm~id~upper t["method"] f~makeString("L", ","))
    end
  end
  sens = self~sensitive
  wf = self~webFields
  do a over wf~allIndexes
    f = wf[a]~copy
    if sens~hasIndex(a) then f~append("ticket")
    p = self~approvalOf(a)
    if p \== .nil then cfg~action(.CmRoles~WEB, "wire", a, "P_" || p[1]~id~upper, p[2]["method"], f, .true)      /* dev40 */
    else cfg~action(.CmRoles~WEB, "wire", a, "USER", a~changeStr(".", ""), f, \.CmAuthority~dataFree(a))
    pl~append("ACTION WEB" a f~makeString("L", ","))
  end
  if extra \== .nil then cfg~action(extra[1], extra[2], extra[3], extra[4], extra[5])
  else policyDigest = .SHA256~new(pl~sort~makeString("L", "0a"x))~digest~lower
  cfg~seal
  return cfg

::method approvalOf private
  /* dev40: .array~of(manifest, call) for a web action of a plugin, or .nil */
  use strict arg action
  if action~left(7) \== "PLUGIN." then return .nil
  do pm over self~pluginManifests
    do t over pm~webCalls
      if .CmPluginRegistry~opOf(pm~id, t["verb"]) == action then return .array~of(pm, t)
    end
  end
  return .nil

::method pluginManifests
  /* dev23: the manifests of the plugins that load here, or none */
  expose plugins
  if plugins == .nil then return .array~new
  return plugins~available

::method dataFree class
  /* the statement, its acknowledgement and Fronted's model-facing calls
     carry their own records, or none (DZ08, DZ10)                        */
  use strict arg name
  n = name~upper
  if n = "SLEEPERHOLD.POLICY.STATEMENT" | n = "POLICY.ACKNOWLEDGE" then return .true
  return n~left(20) = "SLEEPERHOLD.FRONTED."

::constant TENANT_METHODS "HOLDCHECK HOLDREFRAME SLOTSTORE SLOTSEARCH SLOTRECALL OPINIONPREPARE OPINIONSEND OPINIONSTATUS POLICYSTATEMENT POLICYRECORD FRONTEDOPEN FRONTEDFETCH FRONTEDRETURN FRONTEDRETAIN FRONTEDSTATUS SERVICEOPEN SERVICEROUTE SERVICERUN SERVICESTATUS USAGESTATUS"
::constant USER_METHODS "OPINIONCONFIRM POLICYACKNOWLEDGE POLICYOVERRIDE FRONTEDUPLOADPAGE FRONTEDPREPARE FRONTEDUPLOADTICKET FRONTEDCONFIRM FRONTEDDOWNLOADTICKET FRONTEDCONFIRMRETAIN OAUTHREVOKECLIENT ADMINTOTPBEGIN ADMINTOTPCONFIRM ADMINELEVATE SERVICEUPLOADTICKET SERVICECONFIRM KEYSLIST KEYSSTORE KEYSREMOVE KEYSLINK KEYSUNLINK OPINIONPENDING USAGEVIEW USAGECAP PROGRAMSLIST PROGRAMSCREATE PROGRAMSREVOKE QUESTIONSVIEW QUESTIONSCAP CONNECTEDLIST APPROVALSVIEW"

::method probe
  /* tests only (CS06, AD03): a door started from the same configuration
     with one more action mapped into its scope                          */
  expose signin oauth ring accessAuthority permAuthority broker
  use strict arg domain, door, name, kind, methodName
  cfg = self~configure(.array~of(domain, door, name, kind, methodName))
  return cfg~start(domain, .CmAuthenticator~new(signin, oauth), self, .CmResolverFactory~new, ring, accessAuthority, permAuthority, .array~of(.CmGateway~package), broker)

::method mcpProbe
  use strict arg name, methodName
  return self~probe(.CmRoles~MCP, "mcp", name, "USER", methodName)

::method doorFields
  /* the fields of a door action in the server's order (the zone adapter
     finds a quote or a job by them)                                       */
  use strict arg domain, action
  if domain = .CmRoles~MCP then do
    f = self~fieldsFor(action)
    if f~items = 0 then return .nil
    f~append("caller")
    return f
  end
  wf = self~webFields[action~upper]
  if wf == .nil then return .nil
  f = wf~copy
  if self~sensitive~hasIndex(action~upper) then f~append("ticket")
  return f

::method kit
  /* dev8: the keys' authorities, for the admin scope assembled beside the
     doors (CornermanAdmin.cls); trusted assembly code only. dev9: and the
     one zone file, so that both scopes read the same live book            */
  expose ring accessAuthority permAuthority sealer capabilities zoneFileObj
  d = .directory~new
  d~RING = ring
  d~ACCESS = accessAuthority
  d~PERMISSION = permAuthority
  d~SEALER = sealer
  d~CAPABILITIES = capabilities
  d~ZONEFILE = zoneFileObj
  return d

::method keyFrom class
  use strict arg file
  if \.File~new(file)~exists then return ""
  k = linein(file)~strip
  call stream file, "c", "close"
  if k~length <> 32 | k~verify("0123456789abcdefABCDEF") > 0 then return ""
  return k~lower

/* ---- the fixed server data: action map, field orders, sensitive set ---- */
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
  /* dev23: plugin tools: the schema's fields, then the request's id */
  do pm over self~pluginManifests
    do t over pm~calls
      f = t["schema"]~fields~copy
      f~append("requestId")
      out[.CmPluginRegistry~opOf(pm~id, t["verb"])] = f
    end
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
  /* dev10: a service job's audio and its quote (SV04, SV09) */
  d["SERVICE.UPLOADTICKET"] = .array~of("jobId", "label")
  d["SERVICE.CONFIRM"] = .array~of("jobId", "quoteId")
  /* dev31: the person's own pages, /keys and /opinions (KP10) */
  d["KEYS.LIST"] = .array~new
  d["KEYS.STORE"] = .array~of("provider", "apiKey", "perCallCap", "dailyCap")
  d["KEYS.REMOVE"] = .array~of("provider")
  d["KEYS.LINK"] = .array~of("provider", "perCallCap", "dailyCap")      /* dev41 */
  d["KEYS.UNLINK"] = .array~of("provider")
  d["OPINION.PENDING"] = .array~new
  /* dev33: /usage (AL16) */
  d["USAGE.VIEW"] = .array~new
  d["USAGE.CAP"] = .array~of("extraWlu")
  /* dev34: /programs (PK01-PK05) */
  d["PROGRAMS.LIST"] = .array~new
  d["PROGRAMS.CREATE"] = .array~of("name", "plugin", "days")
  d["PROGRAMS.REVOKE"] = .array~of("id")
  /* dev36: /questions (QA02, QA15) */
  d["QUESTIONS.VIEW"] = .array~new
  d["CONNECTED.LIST"] = .array~new      /* dev37: /connected */
  d["QUESTIONS.CAP"] = .array~of("plugin", "one", "day")
  d["APPROVALS.VIEW"] = .array~new      /* dev40: /approvals */
  do pm over self~pluginManifests
    do t over pm~webCalls
      f = t["schema"]~fields~copy
      f~append("requestId")
      f~append("caller")
      d[.CmPluginRegistry~opOf(pm~id, t["verb"])] = f
    end
  end
  return d

::method sensitive
  d = .directory~new
  do a over .array~of("OPINION.CONFIRM", "POLICY.OVERRIDE", "FRONTED.DOWNLOADTICKET", "OAUTH.REVOKECLIENT", "SERVICE.CONFIRM", "KEYS.STORE", "KEYS.REMOVE", "KEYS.LINK", "KEYS.UNLINK", "USAGE.CAP", "PROGRAMS.CREATE", "PROGRAMS.REVOKE", "QUESTIONS.CAP")
    d[a] = .true
  end
  return d

/* ---- the surface factory contract: forPrincipal(principal, domain) ---- */
::method forPrincipal
  expose service signin sealer capabilities registries plugins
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
  reg~admit("TENANT", t, scope, .array~of("HOLDCHECK", "HOLDREFRAME", "SLOTSTORE", "SLOTSEARCH", "SLOTRECALL", "OPINIONPREPARE", "OPINIONSEND", "OPINIONSTATUS", "POLICYSTATEMENT", "POLICYRECORD", "FRONTEDOPEN", "FRONTEDFETCH", "FRONTEDRETURN", "FRONTEDRETAIN", "FRONTEDSTATUS", "SERVICEOPEN", "SERVICEROUTE", "SERVICERUN", "SERVICESTATUS", "USAGESTATUS"))
  /* dev23: one surface per admitted plugin, bound to this account */
  do pm over self~pluginManifests
    cls = plugins~surfaceClass(pm~id)
    if cls == .nil then iterate
    methods = .array~new
    do t over pm~everyCall
      methods~append(t["method"])
    end
    surf = cls~new(sealer, capabilities, .CmPluginBinding~new(plugins, pm, acc))
    reg~admit("P_" || pm~id~upper, surf, scope, methods)
  end
  reg~admit("USER", u, scope, .array~of("OPINIONCONFIRM", "POLICYACKNOWLEDGE", "POLICYOVERRIDE", "FRONTEDUPLOADPAGE", "FRONTEDPREPARE", "FRONTEDUPLOADTICKET", "FRONTEDCONFIRM", "FRONTEDDOWNLOADTICKET", "FRONTEDCONFIRMRETAIN", "OAUTHREVOKECLIENT", "ADMINTOTPBEGIN", "ADMINTOTPCONFIRM", "ADMINELEVATE", "SERVICEUPLOADTICKET", "SERVICECONFIRM", "KEYSLIST", "KEYSSTORE", "KEYSREMOVE", "KEYSLINK", "KEYSUNLINK", "OPINIONPENDING", "USAGEVIEW", "USAGECAP", "PROGRAMSLIST", "PROGRAMSCREATE", "PROGRAMSREVOKE", "QUESTIONSVIEW", "QUESTIONSCAP", "CONNECTEDLIST", "APPROVALSVIEW"))
  /* dev10: from the one sensitive list, so the ticket and the capability
     can never name different actions (SERVICE.CONFIRM was missed here)  */
  do a over self~sensitive~allIndexes
    reg~requireCapability("USER", a~changeStr(".", ""), .CmUserSurface~PURPOSE)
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
  /* dev9: through the zonal configuration, with the role's countries from
     the zone file; a binding is never wider than its role (DZ13)         */
  expose config roleCountries
  use strict arg accountId, tenant, role = (.CmRoles~USER)
  if config == .nil then return .false
  id = "B" || randomHex(12)~upper
  /* the kit compiles roles at the real time, not the service's clock */
  return config~bindRole(id, .CmAuthority~principalOf(accountId), role, .CmRoles~scopeOf(tenant), .DateTime~new - .TimeSpan~new(0, 0, 1), .nil, "SERVICE", roleCountries[role~upper])

::method rebindUnzoned
  /* DZ13: a binding made before dev9 holds no countries, and the zonal
     gate denies it; each is rebound once, with its role's countries, and
     the old one revoked. Answers the count.                              */
  expose config store roleCountries
  if config == .nil then return 0
  n = 0
  do row over store~unzoned
    role = row["ROLE"]~upper
    if \roleCountries~hasIndex(role) then iterate
    until = .nil
    if row["VALID_UNTIL"] <> "" then until = .DateTime~fromUtcIsoDate(row["VALID_UNTIL"])
    if \config~revokeRole(row["ID"], .DateTime~new, "SERVICE") then iterate
    id = "B" || randomHex(12)~upper
    if config~bindRole(id, row["PRINCIPAL"], role, row["SCOPE"], .DateTime~new - .TimeSpan~new(0, 0, 1), until, row["GRANTED_BY"], roleCountries[role]) then n = n + 1
  end
  return n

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

::method verifyPluginLock private
  /* PL06: from locked code (the probe package, locked like the gateway), a
     direct call to each plugin tool method must be refused 98.948        */
  expose plugins sealer capabilities
  probe = .CmPluginProbe~new
  do pm over self~pluginManifests
    cls = plugins~surfaceClass(pm~id)
    if cls == .nil then return .false
    target = cls~new(sealer, capabilities, .CmPluginBinding~new(plugins, pm, .nil))
    do t over pm~everyCall
      if probe~call(target, t["method"]) \== "98.948" then return .false
    end
  end
  return .true

::method verifyLock private
  /* CS10: a direct protected call from the locked gateway is refused */
  expose lockedGateway sealer capabilities
  probe = .CmTenantSurface~new(sealer, capabilities, .nil, .nil)
  signal on syntax name refused
  x = lockedGateway~lockProbe(probe)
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
  line = "principal" .RoleCanonical~hash(e["PRINCIPAL"])~left(16) "scope" e["DOMAIN"] "class" e["CLASS"] "method" e["METHOD"] "object" e["OBJECT"] "allowed" e["ALLOWED"]
  /* dev9 (DZ03): a refusal by the zone is recorded before any role is
     compiled: its stage, and no policy or catalogue                      */
  if e["STAGE"] \== .nil then return line "reason" e["REASON"] "stage" e["STAGE"]
  line = line "policy" e["POLICY"]~left(16) "catalogue" e["CATALOGUE"]~left(16) "epoch" e["EPOCH"]
  if e["ZONE_EVIDENCE"] \== .nil then line = line "zone" e["ZONE_EVIDENCE"]~left(16)
  return line

::routine randomHex
  use strict arg bytes
  return .ShKeyVault~randomHex(bytes)

/* ------------------------------------------------------------------ */
::class CmDoorHost public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
/* dev9: the host side of the two doors (trusted). For each request it
   asks the door's ApplicationAuthorization service for a sealed ingress
   bound to the server-verified credential, and hands only that ingress
   to the locked gateway. The gateway never sees a credential or a service. */
::method init
  expose mcpDoor webDoor gw
  use strict arg mcpDoor, webDoor, gw

::method mcp
  expose mcpDoor gw
  use strict arg operation, args, credential, caller = ""
  if credential~class \== .String then return .WireUIResult~failure("AUTHENTICATION_REQUIRED")
  return gw~mcp(operation, args, mcpDoor~session(credential, "mcp"), caller)

::method web
  expose webDoor gw
  use strict arg action, detail, credential, ticket = ""
  if credential~class \== .String then return .WireUIResult~failure("AUTHENTICATION_REQUIRED")
  return gw~web(action, detail, webDoor~session(credential, "wire"), ticket)

::method webAvailable
  expose webDoor gw
  use strict arg action, detail, credential
  if credential~class \== .String then return .false
  return gw~webAvailable(action, detail, webDoor~session(credential, "wire"))

::method mcpSession
  /* tests and the host only: the MCP door's sealed ingress for a token */
  expose mcpDoor
  use strict arg credential
  return mcpDoor~session(credential, "mcp")

::method webSession
  expose webDoor
  use strict arg credential
  return webDoor~session(credential, "wire")

::method lockProbe
  expose gw
  use strict arg target
  return gw~lockProbe(target)

/* ------------------------------------------------------------------ */
::class CmAuthenticator public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-23"
/* The kit's authenticator contract: resolve(credential, domain) answers
   PRINCIPAL, APPLICATION and ATTRIBUTES from server-verified state, or .nil. */
::method init
  expose signin oauth programs
  use strict arg signin, oauth, programs = .nil
::method resolve
  expose signin oauth programs
  use strict arg credential, domain
  acc = .nil
  if domain = .CmRoles~MCP & .CmProgramKeys~looksLikeKey(credential) then do
    /* dev34 (DR03): a program's key, proved again here.  Only ShCornerman~apiCall brings one, with a door's operation. */
    if programs == .nil then return .nil
    row = programs~find(credential)
    if row \== .nil then acc = signin~accountById(row["ACCOUNT"])
  end
  else if domain = .CmRoles~MCP then do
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
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
/* A real Security Effect assessment per invocation (the kit requires one) */
::method forPrincipal
  use strict arg principalId, domainId
  now = .DateTime~new
  snapshot = .SecuritySnapshot~new("CORNERMAN", principalId, now)~seal
  framework = .SecurityPolicyFramework~new("CORNERMAN.SECURITY", "1", now - .TimeSpan~new(0, 0, 0, 0, 2), .nil, "SERVICE", "SERVICE")~seal
  return .CmResolver~new(principalId, snapshot, framework)

::class CmResolver public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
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

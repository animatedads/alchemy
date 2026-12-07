/* Rasen Falcon authentication and application-scoped method roles.
 * All instances are server-owned; the transport sees only tokens, route
 * strings, scalar arguments and serialized responses. No client code runs.
 * AlchemySecurityManager is the actual interpreter enforcement point.
 */
::requires "AlchemySecurity.cls"
::requires "crypto.cls"

::class RFAuthBuild public
::constant VERSION "0.1-dev1"
::constant API_VERSION "rasenfalcon.auth.roles/0.1"

/* Directory adapter: an active group represents a role ONLY through an
 * explicit server-side binding in the configured application. No wildcard,
 * implicit default role, client-supplied group, or group-name convention.
 */
::class RFDirectoryRoles public
::method init
  expose directory scope bindings
  use strict arg directory, scope
  if scope == "" then raise syntax 88.900 array("Application scope required")
  bindings = .directory~new
::method bindRole
  expose bindings
  use strict arg role, groupId
  role = role~upper
  if role == "" | role~pos("*") > 0 | groupId == "" then raise syntax 88.900 array("Exact role and group required")
  bindings[role] = groupId
  return self
::method active
  expose directory scope
  use strict arg principal, application
  if application \== scope then return .false
  p = directory~entryById(principal)
  if p == .nil then return .false
  return p~kind == "PRINCIPAL" & p~state == "ACTIVE"
::method rolesFor
  expose directory scope bindings
  use strict arg principal, application
  roles = .directory~new
  if \self~active(principal, application) then return roles
  do role over bindings~allIndexes
    group = directory~entryById(bindings[role])
    if group == .nil then iterate
    if group~kind \== "GROUP" | group~state \== "ACTIVE" then iterate
    if group~hasMember(principal) then roles[role] = .true
  end
  return roles

/* A successful LDAP-compatible bind returns a principal ID; it does NOT
 * authorize a method. Sessions are 256-bit random bearer tokens, SHA-256 at
 * rest, bounded TTL and fixed audience. The server supplies the authenticator
 * (e.g. LDAP/SecretBroker), role source and app id; the request cannot.
 */
::class RFAuthentication public
::method init
  expose authenticator roles scope sessions ttl
  use strict arg authenticator, roles, scope, ttl = 900
  if authenticator == .nil | roles == .nil | scope == "" then raise syntax 88.900 array("Authentication configuration required")
  if \datatype(ttl,"W") then raise syntax 88.900 array("Invalid session TTL")
  if ttl < 1 | ttl > 86400 then raise syntax 88.900 array("Invalid session TTL")
  sessions = .table~new
::method login
  expose authenticator roles scope sessions ttl
  use strict arg name, credential
  signal on any name denied
  if name~class \== .String | credential~class \== .String then return .nil
  if name == "" | credential == "" then return .nil
  verified = authenticator~bind(name, credential)
  if verified == .nil then return .nil
  if verified~ok \== .true then return .nil
  principal = verified~principalId
  if principal == "" then return .nil
  if \roles~active(principal,scope) then return .nil
  self~sweepExpired
  if sessions~items >= 4096 then return .nil
  token = self~randomToken
  digest = self~hash(token)
  if sessions~hasIndex(digest) then return .nil
  numeric digits 20
  sessions[digest] = .array~of(principal, self~now + ttl)
  return token
denied:
  return .nil
::method resolve
  expose roles scope sessions
  use strict arg token, application
  signal on any name denied
  if application \== scope then return .nil
  if \self~validToken(token) then return .nil
  digest = self~hash(token)
  session = sessions[digest]
  if session == .nil then return .nil
  numeric digits 20
  if self~now >= session[2] then do
    sessions~remove(digest)
    return .nil
  end
  if \roles~active(session[1],scope) then do
    sessions~remove(digest)
    return .nil
  end
  /* Current roles from authority, never the login snapshot or the client. */
  current = roles~rolesFor(session[1],scope)
  if current == .nil then return .nil
  identityRecord = .directory~new
  identityRecord["PRINCIPAL"] = session[1]
  identityRecord["APPLICATION"] = scope
  identityRecord["ROLES"] = current
  attributes = .directory~new
  attributes["ACCOUNT_STATE"] = "ACTIVE"
  identityRecord["ATTRIBUTES"] = attributes
  return identityRecord
denied:
  return .nil
::method revoke
  expose sessions
  use strict arg token
  if \self~validToken(token) then return .false
  return sessions~remove(self~hash(token)) \== .nil
::method revokePrincipal
  expose sessions
  use strict arg principal
  count = 0
  do digest over sessions~allIndexes
    if sessions[digest][1] \== principal then iterate
    sessions~remove(digest)
    count += 1
  end
  return count
::method sweepExpired
  expose sessions
  numeric digits 20
  now = self~now
  count = 0
  do digest over sessions~allIndexes
    if sessions[digest][2] > now then iterate
    sessions~remove(digest)
    count += 1
  end
  return count
::method now private
  numeric digits 20
  return time("T")
::method hash private
  use strict arg token
  return .SHA256~new(token)~digest
::method validToken private
  use strict arg token
  if token~class \== .String then return .false
  return token~length == 64 & token~verify("0123456789ABCDEF") == 0
::method randomToken private
  s = .stream~new("/dev/urandom")
  bytes = s~charIn(,32)
  s~close
  if bytes~length \== 32 then raise syntax 88.900 array("CSPRNG short read")
  return bytes~c2x

/* A registry binds each route to an exact target identity, effective Method
 * object and exact method name. Registration rejects unprotected or private
 * methods. Configuration is trusted only, then sealed. A route alias cannot
 * change method permissions; roles are keyed by object+method, not URL.
 */
::class RFMethodRegistry public
::method init
  expose routes methods sealed scope
  use strict arg scope
  if scope == "" then raise syntax 88.900 array("Scope required")
  routes = .table~new
  methods = .identityTable~new
  sealed = .false
::method register
  expose routes methods sealed
  use strict arg route, target, name, allowRoles, denyRoles = (.array~new)
  if sealed then raise syntax 88.900 array("Registry sealed")
  if route~class \== .String | route == "" then raise syntax 88.900 array("Route required")
  if routes~hasIndex(route) then raise syntax 88.900 array("Duplicate route")
  name = name~upper
  if name == "" | name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") \= 0 then raise syntax 88.900 array("Exact method name required")
  m = target~instanceMethod:.Object(name)
  if m == .nil then raise syntax 88.900 array("Missing effective method")
  if \m~isProtected | m~isPrivate | m~isPackage then raise syntax 88.900 array("Route requires public PROTECTED method")
  byName = methods[target]
  if byName == .nil then do
    byName = .directory~new
    methods[target] = byName
  end
  if byName~hasIndex(name) then raise syntax 88.900 array("Method already registered: use alias")
  rule = .RFMethodRule~new(target,name,m,allowRoles,denyRoles)
  byName[name] = rule
  routes[route] = rule
  return self
::method alias
  expose routes sealed
  use strict arg aliasName, original
  if sealed then raise syntax 88.900 array("Registry sealed")
  if aliasName~class \== .String | aliasName == "" then raise syntax 88.900 array("Alias required")
  if routes~hasIndex(aliasName) | \routes~hasIndex(original) then raise syntax 88.900 array("Invalid alias")
  routes[aliasName] = routes[original]
  return self
::method seal
  expose sealed
  sealed = .true
  return self
::method sealed
  expose sealed
  return sealed
::method scope
  expose scope
  return scope
::method route
  expose routes sealed
  use strict arg route
  if \sealed then return .nil
  if route~class \== .String then return .nil
  return routes[route]
::method ruleFor
  expose methods sealed
  use strict arg target, name
  if \sealed then return .nil
  byName = methods[target]
  if byName == .nil then return .nil
  return byName[name~upper]

::class RFMethodRule
::attribute target get
::attribute name get
::method init
  expose target name methodIdentity allow deny
  use strict arg target,name,methodObject,allowRoles,denyRoles
  methodIdentity = .identityTable~new
  methodIdentity[methodObject] = .true
  allow = self~roleSet(allowRoles)
  deny = self~roleSet(denyRoles)
::method roleSet private
  use strict arg list
  if list~class \== .Array then raise syntax 88.900 array("Roles must be an Array")
  set = .directory~new
  do role over list
    if role~class \== .String then raise syntax 88.900 array("Role must be a string")
    if role == "" | role~pos("*") > 0 then raise syntax 88.900 array("Exact role required")
    set[role~upper] = .true
  end
  return set
::method intact
  expose target name methodIdentity
  current = target~instanceMethod:.Object(name)
  if current == .nil then return .false
  return methodIdentity~hasIndex(current) & current~isProtected & \current~isPrivate & \current~isPackage
::method decision
  expose allow deny
  use strict arg roles
  do role over deny~allIndexes
    if roles~hasIndex(role) then if roles[role] == .true then return "ROLE_EXPLICIT_DENY"
  end
  do role over allow~allIndexes
    if roles~hasIndex(role) then if roles[role] == .true then return "ALLOW"
  end
  return "ROLE_DEFAULT_DENY"

/* Per-invocation adapter for the existing AlchemySecurityManager. Even direct
 * sends from the secured dispatch routine are judged at METHOD, not by route.
 * An optional trusted additional policy (e.g. Access Permissions + Security
 * Effect resource/argument policy) can restrict but never widen RBAC.
 */
::class RFRolePolicy public
::attribute decisionCode get
::attribute principal get
::attribute checkpoints get
::method init
  expose auth registry token additional decisionCode principal checkpoints
  use strict arg auth, registry, token, additional = .nil
  decisionCode = "NO_CHECKPOINT"
  principal = ""
  checkpoints = 0
::method evaluate
  expose auth registry token additional decisionCode principal checkpoints
  use strict arg checkpoint, info, legacyAuthority = .nil
  checkpoints += 1
  decisionCode = "CHECKPOINT_DENIED"
  signal on any name failed
  if checkpoint \== "METHOD" then return .AlchemySecurityDecision~new(.false,decisionCode)
  if \info~hasIndex("OBJECT") | \info~hasIndex("NAME") then return .AlchemySecurityDecision~new(.false,decisionCode)
  identity = auth~resolve(token, registry~scope)
  if identity == .nil then do
    decisionCode = "AUTHENTICATION_REQUIRED"
    return .AlchemySecurityDecision~new(.false,decisionCode)
  end
  principal = identity["PRINCIPAL"]
  rule = registry~ruleFor(info["OBJECT"],info["NAME"])
  decisionCode = "METHOD_NOT_REGISTERED"
  if rule == .nil then return .AlchemySecurityDecision~new(.false,decisionCode)
  decisionCode = "METHOD_DRIFT"
  if \rule~intact then return .AlchemySecurityDecision~new(.false,decisionCode)
  decisionCode = rule~decision(identity["ROLES"])
  if decisionCode \== "ALLOW" then return .AlchemySecurityDecision~new(.false,decisionCode)
  if additional \== .nil then do
    decisionCode = "ADDITIONAL_POLICY_DENIED"
    other = additional~evaluateFor(principal,registry~scope,checkpoint,info)
    if other == .nil then return .AlchemySecurityDecision~new(.false,decisionCode)
    if other~allowed \== .true then return .AlchemySecurityDecision~new(.false,decisionCode)
  end
  decisionCode = "ALLOW"
  return .AlchemySecurityDecision~new(.true,decisionCode)
failed:
  decisionCode = "AUTHORITY_ERROR"
  return .AlchemySecurityDecision~new(.false,decisionCode)

/* Wire/HTTP/MCP server boundary. No arbitrary source, target or message name
 * from client; no callback, executable or authority object in arguments.
 * Result envelope does not expose manager, policy, target or raw condition.
 * Host review must ensure handlers return serializable data only.
 */
::class RFApplication public
::method init
  expose auth registry additional audit
  use strict arg auth, registry, additional = .nil
  if \registry~sealed then raise syntax 88.900 array("Registry must be sealed")
  audit = .array~new
  profile = .AlchemySecurityRuntimeProfile~current
  if \profile~observed then raise syntax 88.900 array("Unverified Security Manager")
::method invoke
  expose auth registry additional audit
  use strict arg token, route, args = (.array~new)
  signal on any name failed
  rule = registry~route(route)
  if rule == .nil then return self~answer(.false,"UNKNOWN_ROUTE")
  if args~class \== .Array then return self~answer(.false,"INVALID_ARGUMENTS")
  if args~dimension > 1 then return self~answer(.false,"INVALID_ARGUMENTS")
  if args~items \== args~size then return self~answer(.false,"INVALID_ARGUMENTS")
  do value over args
    if value~class \== .String then return self~answer(.false,"INVALID_ARGUMENTS")
  end
  /* Before any send: fail closed if method ceased to be PROTECTED or was
   * replaced. No request-generated source, even for dynamic routing. */
  if \rule~intact then return self~answer(.false,"METHOD_DRIFT")
  policy = .RFRolePolicy~new(auth,registry,token,additional)
  manager = .AlchemySecurityManager~new(policy)
  routine = .Routine~new("RasenFalconInvocation", .array~of("use strict arg target, name, args", "return target~sendWith:.Object(name,args)"))
  routine~setSecurityManager(manager)
  answerValue = routine~call(rule~target,rule~name,args~copy)
  if policy~checkpoints \== 1 | policy~decisionCode \== "ALLOW" then return self~answer(.false,"CHECKPOINT_INVARIANT")
  self~record(policy,rule~name)
  if answerValue \== .nil then if answerValue~class \== .String then return self~answer(.false,"HANDLER_RESULT_NOT_DATA")
  return self~answer(.true,"OK",answerValue)
failed:
  if symbol("POLICY") == "VAR" then do
    self~record(policy,rule~name)
    code = policy~decisionCode
    if code == "ALLOW" then code = "HANDLER_ERROR"
    return self~answer(.false,code)
  end
  return self~answer(.false,"REQUEST_ERROR")
::method record private
  expose audit registry
  use strict arg policy,name
  event = .directory~new
  event["TIME"] = .DateTime~new~string
  event["APPLICATION"] = registry~scope
  event["PRINCIPAL"] = policy~principal
  event["METHOD"] = name
  event["DECISION"] = policy~decisionCode
  event["CHECKPOINTS"] = policy~checkpoints
  if audit~items >= 1024 then audit~delete(1)
  audit~append(event)
::method auditEvents
  expose audit
  out = .array~new
  do event over audit
    out~append(event~copy)
  end
  return out
::method answer private
  use strict arg ok,code,value = .nil
  r = .directory~new
  r["OK"] = ok
  r["CODE"] = code
  r["VALUE"] = value
  return r

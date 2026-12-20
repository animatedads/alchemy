/* Trusted host integration. The wire handler cannot construct role grants or
 * choose an authority, domain, action-to-method mapping, or zone evidence.
 * One listener/one poll activity; do not share these objects across listeners.
 */

::class SipDigestIdentity public
::method init
  expose directory domain token principalId username
  use strict arg directory, domain
  if domain == "" then raise syntax 88.900 array("SIP authorization domain required")
  token = .nil; principalId = ""; username = ""
::method activate
  expose token principalId username
  use strict arg principalId, username
  token = sip_random_token()
  if token~length \== 36 then raise syntax 88.900 array("SIP identity token unavailable")
  return token
::method retire
  expose token principalId username
  token = .nil; principalId = ""; username = ""
::method resolve
  expose directory domain token principalId username
  use strict arg credential, requestedDomain
  if token == .nil | credential \== token | requestedDomain \== domain then return .nil
  principal = directory~entryById(principalId)
  if principal == .nil then return .nil
  if principal~state \== "ACTIVE" then return .nil
  if principal~loginName \== username & principal~entityId \== username then return .nil
  identity = .directory~new
  identity["PRINCIPAL"] = principal~entityId
  identity["APPLICATION"] = domain
  identity["ATTRIBUTES"] = .directory~new
  identity["ATTRIBUTES"]["ACCOUNT_STATE"] = principal~state
  return identity

/* No legacy-unzoned constructor option. All role/action configuration methods
 * are inherited from the shared estate authority; this is only boot wiring. */
::class SipZonalAuthorizationConfiguration subclass AuthorizationConfiguration public
::method init
  use strict arg family, version, author, approver, zoneAuthority, effectiveFrom=(.DateTime~new), effectiveUntil=.nil, bindingStore=.nil
  if zoneAuthority == .nil then raise syntax 88.900 array("SIP zone authority required")
  self~init:super(family,version,author,approver,effectiveFrom,effectiveUntil,bindingStore,zoneAuthority,.false)

::class SipZonalCredentialProvider subclass SipLdapIdentityCredentialProvider public
::method boot class
  use strict arg directory, broker, config, domain, surfaceFactory, resolverFactory, authRing, accessAuthority, permissionAuthority, gatewayPackages
  return self~new(directory,broker,config,domain,surfaceFactory,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages)
::method auditEvents
  expose service
  return service~auditEvents
::method init
  expose identity service pendingPrincipal pendingUsername pendingMethod
  use strict arg directory, broker, config, domain, surfaceFactory, resolverFactory, authRing, accessAuthority, permissionAuthority, gatewayPackages
  if config~class \== .SipZonalAuthorizationConfiguration then raise syntax 88.900 array("Zonal SIP configuration required")
  identity = .SipDigestIdentity~new(directory,domain)
  service = config~start(domain,identity,surfaceFactory,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages)
  self~init:super(directory,broker)
  self~clearVerified
::method source
  return "LDAP_SECRET_BROKER_CANONICAL_ZONAL"
::method requiresAdmission
  return .true
::method clearVerified
  expose identity pendingPrincipal pendingUsername pendingMethod
  pendingPrincipal = ""; pendingUsername = ""; pendingMethod = ""
  identity~retire
::method provisionForMethod
  expose pendingPrincipal pendingUsername pendingMethod
  use strict arg server, username, method
  self~clearVerified
  signal on any name denied
  if method \== "REGISTER" & method \== "INVITE" then return .false
  principal = self~findPrincipal(username)
  if principal == .nil then return .false
  if self~provisionPrincipal(server,username,principal) \== .true then return .false
  pendingPrincipal = principal~entityId
  pendingUsername = username
  pendingMethod = method
  return .true
denied:
  self~clearVerified
  return .false
::method admitVerified
  expose identity service pendingPrincipal pendingUsername pendingMethod
  use strict arg username, method, peerAddress, peerPort, uri, toHeader, contact, mediaPort
  /* Only native post-Digest callback is trusted to call this method.
     Consume pending provision once; the opaque identity expires on exit. */
  principal = pendingPrincipal
  expectedUser = pendingUsername
  expectedMethod = pendingMethod
  self~clearVerified
  if principal == "" | expectedUser \== username | expectedMethod \== method then return .false
  signal on any name denied
  if method == "REGISTER" then action = "register"
  else if method == "INVITE" then action = "invite"
  else return .false
  credential = identity~activate(principal,username)
  ingress = service~session(credential,"sip")
  detail = .table~new
  detail["uri"] = uri
  detail["to"] = toHeader
  detail["contact"] = contact
  detail["peerAddress"] = peerAddress
  detail["peerPort"] = peerPort
  detail["mediaPort"] = mediaPort
  result = ingress~invoke(action,detail)
  allowed = result~ok == .true & result~value == "SIP_ADMITTED"
  identity~retire
  return allowed
denied:
  identity~retire
  return .false

::requires "sip_ldap_identity.cls"
::requires "ApplicationAuthorization.cls"

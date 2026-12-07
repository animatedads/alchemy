/* IMAP connection adapter for Rasen Falcon Auth and Secured Dispatch.
 * A server creates one connection object per TLS connection. Neither the
 * bearer nor the dispatcher, surface, role catalogue, or policy is exposed
 * to the wire. LOGIN only attributes identity; IMAP_ENTER also needs the
 * method grant. Each mailbox decision is a protected method invocation,
 * followed by the existing trusted core's provider call.
 */
::class ImapRFAction public
::constant DOMAIN "MAIL.IMAP"
::constant FRONT_DOOR "imap"
::method readActions class
  return .array~of("IMAP_ENTER","IMAP_NAMESPACE","IMAP_LIST","IMAP_STATUS","IMAP_SELECT","IMAP_EXAMINE","IMAP_CLOSE","IMAP_IDLE","IMAP_FETCH","IMAP_SEARCH","IMAP_COPY_SOURCE","IMAP_UNSELECT")
::method mutationActions class
  return .array~of("IMAP_CLOSE_EXPUNGE","IMAP_CREATE","IMAP_DELETE","IMAP_RENAME_SOURCE","IMAP_RENAME_DESTINATION","IMAP_SUBSCRIBE","IMAP_UNSUBSCRIBE","IMAP_APPEND","IMAP_STORE","IMAP_COPY_DESTINATION","IMAP_MOVE_SOURCE","IMAP_MOVE_DESTINATION","IMAP_EXPUNGE","IMAP_UID_EXPUNGE")
::method allActions class
  out = self~readActions
  do action over self~mutationActions
    out~append(action)
  end
  return out
/* Trusted configuration helper: routes/ceilings only, never grants. */
::method configure class
  use strict arg config
  do action over self~allActions
    config~allowSurface(self~DOMAIN,"IMAPMAILBOXACCESSSURFACE",action)
    config~action(self~DOMAIN,self~FRONT_DOOR,action,"MAILBOX",action,.array~of("principal","mailbox"),action \== "IMAP_ENTER")
  end
  return config

/* Trusted identity admission adapter. The login/resolve API remains scoped
 * to MAIL.IMAP. Read group membership is a prerequisite for the service;
 * actual methods still require centrally compiled bindings and checkpoints.
 * No client-provided identity, role, or directory attributes are accepted. */
::class ImapRFIdentityAuthority public
::method init
  expose auth
  use strict arg auth
  .ImapNativeCryptoSwitch~requireActive
  if auth~class \== .RFAuthentication then raise syntax 88.900 array("IMAP_RF_AUTHENTICATION_REQUIRED")
::method login
  expose auth
  use strict arg user,credential
  .ImapNativeCryptoSwitch~requireActive
  return auth~login(user,credential)
::method resolve
  expose auth
  use strict arg token,domain
  signal on any name denied
  .ImapNativeCryptoSwitch~requireActive
  if domain \== .ImapRFAction~DOMAIN then return .nil
  identity = auth~resolve(token,domain)
  if identity == .nil then return .nil
  if identity["ROLES"]["MAIL_READ"] \== .true then return .nil
  return identity
denied:
  return .nil
::method revoke
  expose auth
  use strict arg token
  .ImapNativeCryptoSwitch~requireActive
  return auth~revoke(token)

/* Trusted RoleAuthority binding-store adapter. Intersect approved MAIL_READ
 * and MAIL_MUTATE bindings with current directory groups. Role compilation
 * and explicit DENY rules remain in the estate. Other centrally approved
 * roles are preserved (including explicit DENY roles).
 * The wrapped store owns persistence; the local epoch also observes group
 * changes to invalidate cached compilation. Recheck current group state
 * each call; do not treat login-time memberships as cached authorization. */
::class ImapRFDirectoryBindingStore public
::method init
  expose store directoryRoles observed
  use strict arg store,directoryRoles
  if store == .nil | directoryRoles~class \== .RFDirectoryRoles then raise syntax 88.900 array("IMAP_RF_BINDING_AUTHORITY_REQUIRED")
  observed = .table~new
::method bind
  expose store
  use strict arg binding
  return store~bind(binding)
::method revoke
  expose store
  use strict arg id,at,by
  return store~revoke(id,at,by)
::method snapshot
  expose store
  return store~snapshot
::method inForce
  expose store directoryRoles
  use strict arg principal,at
  current = directoryRoles~rolesFor(principal,.ImapRFAction~DOMAIN)
  out = .array~new
  if current["MAIL_READ"] \== .true then return out
  do binding over store~inForce(principal,at)
    if binding~roleId == "MAIL_MUTATE" & current["MAIL_MUTATE"] \== .true then iterate
    out~append(binding)
  end
  return out
::method epoch
  expose store directoryRoles observed
  use strict arg principal
  current = directoryRoles~rolesFor(principal,.ImapRFAction~DOMAIN)
  fingerprint = store~epoch(principal)||":"||(current["MAIL_READ"] == .true)||":"||(current["MAIL_MUTATE"] == .true)
  previous = observed[principal]
  if previous == .nil then observed[principal] = .array~of(fingerprint,store~epoch(principal))
  else if previous[1] \== fingerprint then observed[principal] = .array~of(fingerprint,previous[2]+1)
  return observed[principal][2]

/* Trusted service bootstrap always uses dev5 zonal configuration. No
 * legacyUnzoned flag and no caller-supplied ApplicationAuthorization
 * object are accepted by the production RF connection. Country policy
 * and actual transport/data lineage come from deployment authority. */
::class ImapRFConfiguration subclass AuthorizationConfiguration public
::method init
  use strict arg family,version,author,approver,effectiveFrom,effectiveUntil,store,zoneAuthority,countries
  .ImapNativeCryptoSwitch~requireActive
  if store~class \== .ImapRFDirectoryBindingStore | zoneAuthority == .nil then raise syntax 88.900 array("IMAP_ZONAL_AUTHORITY_REQUIRED")
  if \zoneAuthority~zoneBook~isA(.StorageZoneBook) then raise syntax 88.900 array("IMAP_SHARED_ZONE_BOOK_REQUIRED")
  self~init:super(family,version,author,approver,effectiveFrom,effectiveUntil,store,zoneAuthority)
  self~defineDomain(.ImapRFAction~DOMAIN,countries)
  .ImapRFAction~configure(self)

::class ImapRFService public
::attribute identityAuthority get
::method init
  expose service identityAuthority
  use strict arg config,identityAuthority,surfaceFactory,resolverFactory,ring,accessAuthority,permissionAuthority,gatewayPackages
  .ImapNativeCryptoSwitch~requireActive
  if config~class \== .ImapRFConfiguration | identityAuthority~class \== .ImapRFIdentityAuthority then raise syntax 88.900 array("IMAP_ZONAL_AUTHORITY_REQUIRED")
  service = config~start(.ImapRFAction~DOMAIN,identityAuthority,surfaceFactory,resolverFactory,ring,accessAuthority,permissionAuthority,gatewayPackages)
::method session
  expose service
  use strict arg credential
  return service~session(credential,.ImapRFAction~FRONT_DOOR)
::method auditEvents
  expose service
  return service~auditEvents

/* The authenticator and dispatcher are shared trusted host objects. The
 * token and identity are private to this connection. Logout and transport
 * termination revoke the token, even if the session ended in an error.
 */
::class ImapRFConnection subclass ImapAuthenticationProvider public
::method init
  expose auth service ingress token identity providerFactory sessionCreated
  use strict arg auth, service, providerFactory
  .ImapNativeCryptoSwitch~requireActive
  if auth~class \== .ImapRFIdentityAuthority | service~class \== .ImapRFService then raise syntax 88.900 array("IMAP_RF_AUTHORITY_REQUIRED")
  if service~identityAuthority \== auth then raise syntax 88.900 array("IMAP_RF_AUTHORITY_MISMATCH")
  if providerFactory == .nil then raise syntax 88.900 array("IMAP_MAILBOX_PROVIDER_FACTORY_REQUIRED")
  if \providerFactory~hasMethod("FORPRINCIPAL") then raise syntax 88.900 array("IMAP_MAILBOX_PROVIDER_FACTORY_REQUIRED")
  token = .nil
  ingress = .nil
  identity = .nil; sessionCreated = .false
::method newSession
  expose sessionCreated
  use strict arg tlsActive = .false, maxLineBytes = 1048576, sessionId = ""
  .ImapNativeCryptoSwitch~requireActive
  if sessionCreated then raise syntax 88.900 array("IMAP_CONNECTION_ALREADY_USED")
  sessionCreated = .true
  /* Before LOGIN the placeholder cannot read or mutate any mailbox. */
  return .ImapServerSession~new(self,.ImapMailboxProvider~new,self,tlsActive,maxLineBytes,sessionId)
::method mailboxProviderFor
  expose providerFactory identity
  use strict arg candidate
  signal on any name denied
  if identity == .nil then return .nil
  if candidate \== identity then return .nil
  return providerFactory~forPrincipal(identity~principalId,.ImapRFAction~DOMAIN)
denied:
  return .nil
::method sessionActive
  expose auth token identity
  signal on any name denied
  .ImapNativeCryptoSwitch~requireActive
  if token == .nil | identity == .nil then return .false
  current = auth~resolve(token,.ImapRFAction~DOMAIN)
  if current == .nil then return .false
  if current["PRINCIPAL"] \== identity~principalId then return .false
  return .true
denied:
  return .false
::method mechanisms
  return .array~of("LOGIN")
::method authenticateLogin
  expose auth service ingress token identity
  use strict arg user, credential, context = .nil
  signal on any name failed
  .ImapNativeCryptoSwitch~requireActive
  if token \== .nil then return .ImapServerResult~failure("IMAP_CONNECTION_ALREADY_BOUND")
  if context == .nil then return .ImapServerResult~failure("IMAP_TLS_REQUIRED")
  if context~tlsActive \== .true then return .ImapServerResult~failure("IMAP_TLS_REQUIRED")
  token = auth~login(user,credential)
  if token == .nil then return .ImapServerResult~failure("AUTHENTICATION_FAILED")
  current = auth~resolve(token,.ImapRFAction~DOMAIN)
  if current == .nil then signal failed
  identity = .ImapServerIdentity~new(current["PRINCIPAL"],"LOGIN","RASENFALCON")
  ingress = service~session(token)
  if \self~authorize(identity,"IMAP_ENTER")~ok then signal failed
  return .ImapServerResult~success(identity)
failed:
  self~endSession
  return .ImapServerResult~failure("AUTHENTICATION_FAILED")
::method authorize
  expose auth service ingress token identity
  use strict arg candidate, action, mailbox = "", context = .nil
  signal on any name denied
  .ImapNativeCryptoSwitch~requireActive
  if candidate == .nil | token == .nil | identity == .nil then signal denied
  /* Exact object identity, not a request-provided principal string. */
  if candidate \== identity then signal denied
  if action~class \== .String | mailbox~class \== .String then signal denied
  if ingress == .nil then signal denied
  detail = .table~new
  detail["principal"] = identity~principalId
  detail["mailbox"] = mailbox
  result = ingress~invoke(action,detail)
  if result == .nil then signal denied
  if result~ok \== .true then signal denied
  if result~value \== "ALLOW" then signal denied
  return .ImapServerResult~success(.true)
denied:
  return .ImapServerResult~failure("IMAP_AUTHORIZATION_DENIED")
::method endSession
  expose auth token identity ingress
  old = token
  token = .nil
  ingress = .nil
  identity = .nil
  if old == .nil then return .true
  signal on any name failed
  .ImapNativeCryptoSwitch~requireActive
  return auth~revoke(old)
failed:
  return .false

/* Server-owned surface. The host factory must bind it to the verified
 * principal and an authoritative mailbox policy; no client can create it.
 * Each exact action has its own effective protected Method object.
 * The resource decision is separate from the role grant. A provider is NOT
 * an authentication authority; the mailbox policy must enforce ownership.
 */
::class ImapMailboxAccessSurface subclass AlchemyObject public
::method init
  expose principal mailboxAuthority
  use strict arg sealer, capAuthority, principal, mailboxAuthority
  if principal == "" | mailboxAuthority == .nil then raise syntax 88.900 array("IMAP_MAILBOX_AUTHORITY_REQUIRED")
  if mailboxAuthority~class == .ImapTestAllowAllMailboxAuthority then raise syntax 88.900 array("IMAP_TEST_AUTHORITY_FORBIDDEN")
  meta = .directory~new
  meta["PURPOSE"] = "IMAP mailbox access admission"
  meta["PACKAGE_VERSION"] = "0.1-dev17"
  meta["AUTHORSHIP"] = .array~of("CHATGPT")
  meta["STANDARDS"] = .array~of("IMAP","ALCHEMY")
  meta["DESIGN_LIMITATIONS"] = .array~of("Admission, not atomic provider transaction")
  self~init:super(meta,sealer,capAuthority)
::method checkResource private
  expose principal mailboxAuthority
  use strict arg candidatePrincipal,action,mailbox
  signal on any name denied
  if candidatePrincipal \== principal then signal denied
  result = mailboxAuthority~authorize(.ImapServerIdentity~new(principal,"LOGIN","RASENFALCON"),action,mailbox)
  if result == .nil then signal denied
  if result~ok \== .true then signal denied
  return "ALLOW"
denied:
  return "DENY"
::method imap_enter protected
  expose principal
  use strict arg candidatePrincipal,mailbox
  if candidatePrincipal \== principal | mailbox \== "" then return "DENY"
  return "ALLOW"
::method imap_namespace protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_NAMESPACE",mailbox)
::method imap_list protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_LIST",mailbox)
::method imap_status protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_STATUS",mailbox)
::method imap_select protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_SELECT",mailbox)
::method imap_examine protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_EXAMINE",mailbox)
::method imap_close protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_CLOSE",mailbox)
::method imap_idle protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_IDLE",mailbox)
::method imap_fetch protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_FETCH",mailbox)
::method imap_search protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_SEARCH",mailbox)
::method imap_copy_source protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_COPY_SOURCE",mailbox)
::method imap_unselect protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_UNSELECT",mailbox)
::method imap_close_expunge protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_CLOSE_EXPUNGE",mailbox)
::method imap_create protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_CREATE",mailbox)
::method imap_delete protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_DELETE",mailbox)
::method imap_rename_source protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_RENAME_SOURCE",mailbox)
::method imap_rename_destination protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_RENAME_DESTINATION",mailbox)
::method imap_subscribe protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_SUBSCRIBE",mailbox)
::method imap_unsubscribe protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_UNSUBSCRIBE",mailbox)
::method imap_append protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_APPEND",mailbox)
::method imap_store protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_STORE",mailbox)
::method imap_copy_destination protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_COPY_DESTINATION",mailbox)
::method imap_move_source protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_MOVE_SOURCE",mailbox)
::method imap_move_destination protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_MOVE_DESTINATION",mailbox)
::method imap_expunge protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_EXPUNGE",mailbox)
::method imap_uid_expunge protected
  use strict arg candidatePrincipal,mailbox
  return self~checkResource(candidatePrincipal,"IMAP_UID_EXPUNGE",mailbox)

::requires "ImapServer.cls"
::requires "RasenFalconAuth.cls"
::requires "ApplicationAuthorization.cls"
::requires "ImapNativeCrypto.cls"

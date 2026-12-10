/* MI-hosted NotNotes service BOOTSTRAP.  Architecture: Tom Dyer.
 * Trusted service provisioning only; gateway gets SecuredIngress, never
 * this bootstrap, the configuration, live document or registrar.
 * All method permissions live in ApplicationAuthorization (dev6).
 * Zonal admission uses the deployment's single StorageZoneBook.
 */
::class NotNotesEstateService public

::constant SERVICE_NAME "NOTNOTES.READ"
::constant DOMAIN "NOTNOTES.MI"
::constant LABEL "UK-RESIDENT"

::method configuration class
  use strict arg zoneAuthority, storeScope, countrySet = "GB"
  if zoneAuthority == .nil then raise syntax 88.900 array("NotNotes requires live trusted zone authority")
  storeScope = storeScope~string~strip
  if storeScope == "" then raise syntax 88.900 array("exact store scope required")
  if left(storeScope,6) \== "STORE:" then raise syntax 88.900 array("NotNotes scope must be STORE:<id>")
  now = .DateTime~new
  earlier = now - .TimeSpan~new(0,0,0,0,2)
  cfg = .AuthorizationConfiguration~new("NOTNOTES","MI1","SERVICE","SECURITY",earlier,.nil,.nil,zoneAuthority)
  cfg~defineDomain("NOTNOTES.MI",countrySet)
  cfg~allowSurface("NOTNOTES.MI","NOTNOTESREADSURFACE","READPAGE")
  cfg~allowSurface("NOTNOTES.MI","NOTNOTESREADSURFACE","READDOCUMENT")
  cfg~defineRole("READER","1","Read documents in exact store",countrySet)
  cfg~grant("READER","PAGE",100,"ALLOW","NOTNOTESREADSURFACE","READPAGE",storeScope)
  cfg~grant("READER","DOCUMENT",100,"ALLOW","NOTNOTESREADSURFACE","READDOCUMENT",storeScope)
  cfg~entryRule("NOTNOTES.MI","ACTIVE",100,"ALLOW")
  cfg~action("NOTNOTES.MI","mi","list","DOCUMENTS","READPAGE",.Array~of("start","count"))
  cfg~action("NOTNOTES.MI","mi","read","DOCUMENTS","READDOCUMENT",.Array~of("key"))
  /* No approve, sign, delete, custom method or arbitrary document send.
   * A legitimate approval requires authenticated actor, SecurityManager,
   * capability consumption and atomic document+proof+audit persistence. */
  cfg~seal
  return cfg

::method start class
  use strict arg config, app, storeScope, authenticator, resolverFactory, authRing, accessAuthority, permissionAuthority, gatewayPackages
  if config == .nil | app == .nil | authenticator == .nil | resolverFactory == .nil then -
    raise syntax 88.900 array("NotNotes trusted host dependencies missing")
  if authRing == .nil | accessAuthority == .nil | permissionAuthority == .nil then -
    raise syntax 88.900 array("NotNotes trusted signing/auth authorities missing")
  if gatewayPackages == .nil then raise syntax 88.900 array("gateway package list required")
  surface = .NotNotesReadSurface~new(app,.AlchemyMacSealer~new(authRing),.AlchemyCapabilityAuthority~new(authRing))
  registry = .SecuredSurfaceRegistry~new
  registry~admit("DOCUMENTS",surface,storeScope,.Array~of("READPAGE","READDOCUMENT"))~seal
  factory = .NotNotesEstateSurfaceFactory~new(registry)
  /* The returned service exposes only sealed session entry and detached audit,
   * never the registry, protected target, role catalogue or configuration. */
  return config~start("NOTNOTES.MI",authenticator,factory,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages)

::class NotNotesEstateSurfaceFactory
::method init
  expose registry
  use strict arg registry
::method forPrincipal
  expose registry
  use strict arg principal,domain
  return registry

::requires "ApplicationAuthorization.cls"
::requires "NotNotesReadSurface.cls"

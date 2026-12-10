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
  countrySet = countrySet~string~upper~strip
  if countrySet \== "GB" then raise syntax 88.900 array("UK-only NotNotes service cannot widen its country ceiling")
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
  self~requireNativeCrypto
  surface = .NotNotesReadSurface~new(app,.AlchemyMacSealer~new(authRing),.AlchemyCapabilityAuthority~new(authRing))
  registry = .SecuredSurfaceRegistry~new
  registry~admit("DOCUMENTS",surface,storeScope,.Array~of("READPAGE","READDOCUMENT"))~seal
  factory = .NotNotesEstateSurfaceFactory~new(registry)
  /* The returned service exposes only sealed session entry and detached audit,
   * never the registry, protected target, role catalogue or configuration. */
  return config~start("NOTNOTES.MI",authenticator,factory,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages)

/* Security's MACs and digest assertions must really use the resident
 * Foreign Runtime provider, not an interpreted fallback. Public fixed test
 * vectors are safe for a broker probe; this is only a boot/readiness gate. */
::method requireNativeCrypto class private
  switch = .CryptoLibraryBuild~referenceSwitch
  if switch == .nil then raise syntax 88.900 array("NotNotes MI requires Crypto Foreign Runtime")
  sha = .Directory~new
  sha["data_hex"] = "hex:616263"
  attempt = switch~invokePure("crypto.sha256.digest/1",sha)
  self~checkNative(attempt,"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","SHA256")
  mac = .Directory~new
  mac["key_hex"] = "000102030405060708090a0b0c0d0e0f"
  mac["data_hex"] = "hex:00"
  attempt = switch~invokePure("crypto.siphash128.mac/1",mac)
  self~checkNative(attempt,"da87c1d86b99af44347659119b22fc45","SIPHASH128")
  return .true
::method checkNative class private
  use strict arg attempt,expected,label
  if attempt == .nil then raise syntax 88.900 array("native "||label||" unavailable")
  if \attempt~handled then raise syntax 88.900 array("native "||label||" did not complete")
  evidence = attempt~evidence
  if evidence == .nil then raise syntax 88.900 array("native "||label||" has no evidence")
  if evidence~providerId \== "foreign.openssl.crypto" | evidence~outcomeCode \== "COMPLETED" then -
    raise syntax 88.900 array("native "||label||" did not complete on local Foreign Runtime")
  if attempt~value~string~lower \== expected then -
    raise syntax 88.900 array("native "||label||" wrong vector")
  return .true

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

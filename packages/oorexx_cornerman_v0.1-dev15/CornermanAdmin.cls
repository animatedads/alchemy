/* CornermanAdmin.cls -- the company admin's scope: zonal role authorization,
 * the company surface, TOTP elevation
 *
 *  Architecture: Tom Dyer (7 Dec 2026 15:05: roles, method by method; 17:12:
 *                the operator's CLI binds company admins, TOTP second
 *                factor; 19:57-19:58: zonal role authorization, a Tom-signed
 *                zone file, companies declare where their clients are,
 *                admin console first)
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Kit:          alchemy_secured_dispatch_v0.1-dev6 (AuthorizationConfiguration,
 *                ApplicationAuthorization, SecuredIngress, zonal gate),
 *                oorexx_access_roles_v0.1-dev3, StorageZoning (ChatGPT);
 *                oorexx_callback_auth (TotpVerifier, OtpAuthUri)
 *  Expectations: tests/admin/expected.txt AD01-AD15 (REQ-00008337) and
 *                tests/zones/expected.txt ZN01-ZN10 (REQ-00008427)
 *
 *  Scope CORNERMAN.ADMIN, one per node. Role CORNERMAN.COMPANY.ADMIN on
 *  scope COMPANY:<policy id>, bound only by the operator (cornerman.rex
 *  bind); its countries come from the zone file, each binding's from the
 *  company's RECIPIENTS. Entry needs ACCOUNT_STATE ACTIVE and ADMIN_ELEVATED
 *  YES: a TOTP code accepted on this web session in the last 15 minutes.
 *  The surface, CmCompanySurface, holds the company's records by count and
 *  category; it reaches no tenant's content.
 */

::requires "ApplicationAuthorization.cls"
::requires "AlchemyObject.cls"
::requires "TotpAuthenticator.cls"
::requires "AuthCodec.cls"
::requires "CornermanZones.cls"
::requires "CornermanRoles.cls"
::requires "CornermanSurfaces.cls"
::requires "CornermanFiles.cls"
::requires "CornermanSignin.cls"
::requires "CornermanAuthority.cls"
::requires "CornermanConsole.cls"
::requires "RexxSqlBackend.cls"

::class CmAdminAuthority public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
::constant DOMAIN "CORNERMAN.ADMIN"
::constant ROLE "CORNERMAN.COMPANY.ADMIN"
::constant ELEVATION_SECONDS 900
::attribute ready get
::attribute problem get
::attribute config get
::attribute zones get

::method init
  expose ready problem config svc zones store totpStore elevations box clock signin registries
  use strict arg owner, signinArg, kit, secretsDir, root, vaultMasterHex, clockArg
  svc = owner
  signin = signinArg
  clock = clockArg
  ready = .false
  problem = ""
  registries = .table~new
  elevations = .table~new
  sep = .File~separator
  /* dev9: the one zone file the doors read too, so both scopes check the
     same live book; built here only when the kit carries none          */
  zf = .nil
  if kit~hasIndex("ZONEFILE") then zf = kit~ZONEFILE
  if zf == .nil then zf = .CmZoneFile~new(secretsDir || sep || "zone.book", secretsDir || sep || "zone.key")
  if \zf~ok then do
    problem = "zone authority unavailable:" zf~problem
    return
  end
  roleCountries = zf~roles[self~ROLE]
  if roleCountries == .nil then do
    problem = "the zone file gives no countries for" self~ROLE
    return
  end
  zones = .CmZoneAuthority~new(zf, self)
  box = .ShFileBox~new(vaultMasterHex)
  store = .CmRoleBindingStore~new(root || sep || "admin_roles.sqlite")
  totpStore = .CmTotpStore~new(root || sep || "admin_totp.sqlite")
  signal on syntax name broken
  earlier = .DateTime~fromUtcIsoDate("2026-01-01T00:00:00.000000Z")
  cfg = .AuthorizationConfiguration~new(self~DOMAIN, "1", "SERVICE", "TOM", earlier, .nil, store, zones)
  cfg~defineDomain(self~DOMAIN, zf~nodeZoneCountries)
  do m over .CmCompanySurface~SURFACEMETHODS~makeArray(" ")
    cfg~allowSurface(self~DOMAIN, "CMCOMPANYSURFACE", m)
  end
  cfg~defineRole(self~ROLE, "1", "Company administrator", roleCountries)
  cfg~grant(self~ROLE, "COMPANY", 100, "ALLOW", "CMCOMPANYSURFACE", "*")
  need = .directory~new
  need["ADMIN_ELEVATED"] = "YES"
  cfg~entryRule(self~DOMAIN, "ADMIN:ELEVATED", 100, "ALLOW", "*", need)
  cfg~action(self~DOMAIN, "wire", "accounts", "COMPANY", "ACCOUNTS", .array~of("filter"))
  cfg~action(self~DOMAIN, "wire", "events", "COMPANY", "EVENTS", .array~of("kind"))
  cfg~action(self~DOMAIN, "wire", "summaries", "COMPANY", "SUMMARIESTICKET")
  cfg~action(self~DOMAIN, "wire", "suspend", "COMPANY", "SUSPEND", .array~of("refs"))
  cfg~action(self~DOMAIN, "wire", "resume", "COMPANY", "RESUME", .array~of("refs"))
  cfg~action(self~DOMAIN, "wire", "bind", "COMPANY", "BIND", .array~of("ref", "role"))
  cfg~action(self~DOMAIN, "wire", "revoke", "COMPANY", "REVOKE", .array~of("ref", "role"))
  /* dev10 (SV07): the company narrows Tom's service list */
  cfg~action(self~DOMAIN, "wire", "services", "COMPANY", "SERVICES")
  cfg~action(self~DOMAIN, "wire", "serviceoff", "COMPANY", "SERVICEOFF", .array~of("refs"))
  cfg~action(self~DOMAIN, "wire", "serviceon", "COMPANY", "SERVICEON", .array~of("refs"))
  cfg~seal
  config = cfg
  appService = cfg~start(self~DOMAIN, .CmAdminAuthenticator~new(self, signin), self, .CmResolverFactory~new, kit~RING, kit~ACCESS, kit~PERMISSION, .array~of(.CmAdminConsole~gatewayPackage))
  self~setService(appService, kit)
  ready = .true
  return
broken:
  problem = "admin assembly failed:" condition("O")["CODE"] condition("O")["ADDITIONAL"]~makeString("L", " ")
  return

::method setService private
  expose appService kitDir
  use strict arg appService, kitDir

::method session
  /* the sealed ingress for one web session (trusted page handler only) */
  expose appService
  use strict arg sessionId
  return appService~session(sessionId, "wire")

::method auditEvents
  expose appService
  return appService~auditEvents

/* ---- who is whose admin ---- */
::method companyOf
  /* the company policy of the principal's account, or .nil (CmZoneAuthority) */
  expose signin svc
  use strict arg principal
  acc = signin~accountById(.CmAuthority~accountOf(principal))
  if acc == .nil then return .nil
  return svc~policyFor(acc~EMAIL)

::method bindAdmin
  /* the operator's CLI only (AD02, ZN03, ZN04) */
  expose config store svc
  use strict arg acc, companyId
  p = svc~policyFor(acc~EMAIL)
  if p == .nil then return "NOT_IN_COMPANY"
  if p~id \== companyId then return "NOT_IN_COMPANY"
  if p~recipients = "" then return "NO_RECIPIENTS"
  principal = .CmAuthority~principalOf(acc~ACCOUNT)
  do row over store~bindingsOf(principal)
    if row["REVOKED_AT"] = "" & row["ROLE"] = self~ROLE then return "ALREADY"
  end
  id = "D" || randomBytes(12)~c2x
  ok = config~bindRole(id, principal, self~ROLE, "COMPANY:" || companyId~upper, .DateTime~new - .TimeSpan~new(0, 0, 1), .nil, "OPERATOR", p~recipients)
  if \ok then return "REFUSED"
  return "BOUND"

::method revokeAdmin
  expose store
  use strict arg acc
  n = store~revokeAll(.CmAuthority~principalOf(acc~ACCOUNT), .DateTime~new, "OPERATOR")
  return n

::method isAdmin
  expose store
  use strict arg acc
  do row over store~bindingsOf(.CmAuthority~principalOf(acc~ACCOUNT))
    if row["REVOKED_AT"] = "" & row["ROLE"] = self~ROLE then return .true
  end
  return .false

::method purgeUser
  expose store totpStore registries
  use strict arg accountId
  p = .CmAuthority~principalOf(accountId)
  registries~remove(p)
  x = store~purgePrincipal(p)
  x = totpStore~purge(accountId)

::method close
  expose store totpStore
  if var("STORE") then if store \== .nil then store~close
  if var("TOTPSTORE") then if totpStore \== .nil then totpStore~close

/* ---- the surface factory contract ---- */
::method forPrincipal
  /* AD14: the company surface only while the account is in the company */
  expose svc signin registries kitDir
  use strict arg principalId, domainId
  acc = signin~accountById(.CmAuthority~accountOf(principalId))
  if acc == .nil then return .nil
  p = svc~policyFor(acc~EMAIL)
  if p == .nil then return .nil
  key = principalId || ":" || p~id
  reg = registries[key]
  if reg \== .nil then return reg
  s = .CmCompanySurface~new(kitDir~SEALER, kitDir~CAPABILITIES, svc, p~id, acc)
  reg = .SecuredSurfaceRegistry~new
  reg~admit("COMPANY", s, "COMPANY:" || p~id~upper, .CmCompanySurface~SURFACEMETHODS~makeArray(" "))
  reg~seal
  if registries~items >= 1024 then registries~empty
  registries[key] = reg
  return reg

/* ---- TOTP (AD04, AD05) ---- */
::method totpBegin
  /* the otpauth URI, shown once; the seed sealed under the vault key */
  expose totpStore box
  use strict arg acc
  if \self~isAdmin(acc) then return .WireUIResult~failure("NOT_ADMIN", "this account holds no admin role")
  if totpStore~confirmed(acc~ACCOUNT) then return .WireUIResult~failure("ENROLLED", "the authenticator is already enrolled")
  secret = .AuthBase32~encode(randomBytes(20))
  totpStore~put(acc~ACCOUNT, box~seal(secret, "totp|" || acc~ACCOUNT))
  cred = .TotpCredential~new(acc~ACCOUNT, secret, "Cornerman", acc~EMAIL)
  return .WireUIResult~success(.CmAdminAuthority~dir1("uri", .OtpAuthUri~fromCredential(cred)), "TOTP_ENROLMENT")

::method totpConfirm
  expose totpStore
  use strict arg acc, code
  cred = self~credentialOf(acc)
  if cred == .nil then return .WireUIResult~failure("NOT_ENROLLING", "begin the enrolment first")
  if totpStore~confirmed(acc~ACCOUNT) then return .WireUIResult~failure("ENROLLED", "the authenticator is already enrolled")
  r = self~verify(acc, cred, code)
  if \r~ok then return .WireUIResult~failure(r~code, "that code was not accepted")
  totpStore~confirm(acc~ACCOUNT)
  return .WireUIResult~success(.nil, "TOTP_ENROLLED")

::method elevate
  /* one accepted code opens the admin scope on this web session for 15 minutes */
  expose totpStore elevations clock
  use strict arg acc, code, sessionRef
  if \self~isAdmin(acc) then return .WireUIResult~failure("NOT_ADMIN", "this account holds no admin role")
  if \totpStore~confirmed(acc~ACCOUNT) then return .WireUIResult~failure("NOT_ENROLLED", "enrol an authenticator first")
  cred = self~credentialOf(acc)
  r = self~verify(acc, cred, code)
  if \r~ok then return .WireUIResult~failure(r~code, "that code was not accepted")
  numeric digits 20
  elevations[sessionRef] = .array~of(acc~ACCOUNT, clock~now~fullDate + self~ELEVATION_SECONDS * 1000000)
  return .WireUIResult~success(.CmAdminAuthority~dir1("seconds", self~ELEVATION_SECONDS), "ELEVATED")

::method elevated
  expose elevations clock signin
  use strict arg sessionId
  numeric digits 20
  ref = .ShSignin~hash(sessionId)
  e = elevations[ref]
  if e == .nil then return .false
  acc = signin~resolve(sessionId)
  if acc == .nil then do
    elevations~remove(ref)
    return .false
  end
  if acc~ACCOUNT \== e[1] | clock~now~fullDate >= e[2] then do
    elevations~remove(ref)
    return .false
  end
  return .true

::method endElevation
  expose elevations
  use strict arg sessionId
  elevations~remove(.ShSignin~hash(sessionId))

::method credentialOf private
  expose totpStore box
  use strict arg acc
  sealed = totpStore~get(acc~ACCOUNT)
  if sealed == .nil then return .nil
  secret = box~unseal(sealed, "totp|" || acc~ACCOUNT)
  if secret == .nil then return .nil
  return .TotpCredential~new(acc~ACCOUNT, secret, "Cornerman", acc~EMAIL)

::method verify private
  /* a code is accepted once: the last accepted step is kept (AD05) */
  expose totpStore clock
  use strict arg acc, cred, code
  if \code~isA(.String) then return .TotpVerificationResult~new(.false, "INVALID_CODE")
  if code~strip~length <> 6 | code~strip~verify("0123456789") > 0 then return .TotpVerificationResult~new(.false, "INVALID_CODE")
  r = .TotpVerifier~verify(cred, code, clock~now~ticks, 1)
  if \r~ok then return r
  if r~counter <= totpStore~lastCounter(acc~ACCOUNT) then return .TotpVerificationResult~new(.false, "REPLAY", r~counter)
  totpStore~setCounter(acc~ACCOUNT, r~counter)
  return r

::method dir1 class
  use strict arg k, v
  d = .directory~new
  d[k] = v
  return d

::routine randomBytes
  use strict arg n
  s = .stream~new("/dev/urandom")
  s~open("read")
  b = s~charIn(, n)
  s~close
  if b~length <> n then raise syntax 98.948 array("CSPRNG unavailable")
  return b

/* ------------------------------------------------------------------ */
::class CmAdminAuthenticator public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
/* resolve(credential, domain): the web session, its account state and its
   elevation; the kit's Access Control requires both                     */
::method init
  expose owner signin
  use strict arg owner, signin
::method resolve
  expose owner signin
  use strict arg credential, domain
  if domain \== .CmAdminAuthority~DOMAIN then return .nil
  acc = signin~resolve(credential)
  if acc == .nil then return .nil
  d = .directory~new
  d["PRINCIPAL"] = .CmAuthority~principalOf(acc~ACCOUNT)
  d["APPLICATION"] = domain
  a = .directory~new
  a["ACCOUNT_STATE"] = signin~accountState(acc~ACCOUNT)
  if owner~elevated(credential) then a["ADMIN_ELEVATED"] = "YES"
  else a["ADMIN_ELEVATED"] = "NO"
  d["ATTRIBUTES"] = a
  return d

/* ------------------------------------------------------------------ */
::class CmTotpStore public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
::method init
  expose session
  use strict arg dbPath
  session = .RexxSqlSqliteSession~open(dbPath)
  r = session~execute("CREATE TABLE IF NOT EXISTS totp (account TEXT PRIMARY KEY, sealed TEXT, confirmed TEXT, last_counter TEXT)")
  if r~status = "ERROR" then raise syntax 88.900 array("totp DDL failed:" r~message)
::method close
  expose session
  if session \== .nil then session~close
  session = .nil
::method q private
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v~string))
  end
  r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("totp store:" r~message)
  return r
::method put
  use strict arg account, sealed
  self~q("INSERT OR REPLACE INTO totp (account, sealed, confirmed, last_counter) VALUES (?, ?, '', '-1')", .array~of(account, sealed~c2x))
::method get
  use strict arg account
  r = self~q("SELECT sealed FROM totp WHERE account = ?", .array~of(account))
  if r~rowCount = 0 then return .nil
  return r~rows[1]["SEALED"]~x2c
::method confirmed
  use strict arg account
  r = self~q("SELECT confirmed FROM totp WHERE account = ?", .array~of(account))
  if r~rowCount = 0 then return .false
  return r~rows[1]["CONFIRMED"] = "YES"
::method confirm
  use strict arg account
  self~q("UPDATE totp SET confirmed = 'YES' WHERE account = ?", .array~of(account))
::method lastCounter
  use strict arg account
  r = self~q("SELECT last_counter FROM totp WHERE account = ?", .array~of(account))
  if r~rowCount = 0 then return -1
  return r~rows[1]["LAST_COUNTER"]
::method setCounter
  use strict arg account, counter
  self~q("UPDATE totp SET last_counter = ? WHERE account = ?", .array~of(counter, account))
::method purge
  expose session
  use strict arg account
  self~q("DELETE FROM totp WHERE account = ?", .array~of(account))
  /* dev9: dev8 sent VACUUM to an unexposed variable; found when a tenant
     move first ran with the admin scope ready (CS14 with a zone file)   */
  x = session~execute("VACUUM")
  return .true

/* ------------------------------------------------------------------ */
::class CmCompanySurface public subclass AlchemyObject
/* module_version and module_lastChanged are class methods here: a constant
   is also a public instance method, which the surface registry refuses */
::method module_version class
  return "0.1-dev10"
::method module_lastChanged class
  return "2026-12-08"
/* One company's records. Every method is PROTECTED, reached only by the
   admin scope's dispatcher (AD01); each answers counts, categories and
   account digests, never a tenant's content (AD10).                     */
::method SURFACEMETHODS class
  return "ACCOUNTS EVENTS SUMMARIESTICKET SUSPEND RESUME BIND REVOKE SERVICES SERVICEOFF SERVICEON"

::method init
  expose service company admin
  use strict arg sealer, capAuth, service, company, admin
  self~init:super(surfaceMetadata("Cornerman company administration (counts and categories)"), sealer, capAuth)

::method ACCOUNTS protected
  expose service company
  use strict arg filter
  return projected(service~adminAccounts(company, filter))
::method EVENTS protected
  expose service company
  use strict arg kind
  return projected(service~adminEvents(company, kind))
::method SUMMARIESTICKET protected
  expose service company admin
  return projected(service~adminSummariesTicket(admin, company))
::method SERVICES protected
  expose service company
  return projected(service~adminServiceList(company))
::method SERVICEOFF protected
  expose service company admin
  use strict arg refs
  return projected(service~adminServiceToggle(admin, company, refs, "OFF"))
::method SERVICEON protected
  expose service company admin
  use strict arg refs
  return projected(service~adminServiceToggle(admin, company, refs, "ON"))
::method SUSPEND protected
  expose service company admin
  use strict arg refs
  return projected(service~adminSetState(admin, company, refs, "SUSPENDED"))
::method RESUME protected
  expose service company admin
  use strict arg refs
  return projected(service~adminSetState(admin, company, refs, "ACTIVE"))
::method BIND protected
  expose service company admin
  use strict arg ref, role
  return projected(service~adminBind(admin, company, ref, role))
::method REVOKE protected
  expose service company admin
  use strict arg ref, role
  return projected(service~adminRevoke(admin, company, ref, role))

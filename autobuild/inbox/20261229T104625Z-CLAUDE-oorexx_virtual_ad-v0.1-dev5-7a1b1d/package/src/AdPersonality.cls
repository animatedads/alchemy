/* AdPersonality.cls - the adapter: it makes the estate's real LDAP server
   answer as Active Directory does. The server, its BER, filters, paging and
   sessions are oorexx_ldap_identity's, unmodified; this file fills the four
   places that package leaves open: personality, authenticator, authority and
   matching rules, and puts AD's rules on delete and move.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

::class AdPersonality subclass DirectoryPersonality public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-29"
::method init
  expose domain sealed cache cacheUsn cacheTime
  use strict arg domain, sealed              /* sealed: may passwords pass here? */
  self~init:super("virtual-active-directory/0.1")
  cache = .directory~new; cacheUsn = -1; cacheTime = -1
::method project
  expose domain cache cacheUsn cacheTime
  use strict arg entity, directory
  if cacheUsn <> domain~usn | cacheTime <> domain~time then do
    cache = .directory~new; cacheUsn = domain~usn; cacheTime = domain~time
  end
  id = entity~entityId
  if \cache~hasIndex(id) then cache[id] = self~build(id)
  return cache[id]
::method build private
  expose domain
  use strict arg id
  a = .LdapAttributeSet~new
  kind = domain~kindOf(id); dn = domain~dnOf(id); name = domain~nameOf(id)
  do c over .AdSchema~classesOf(kind)~makeArray(" "); a~add("objectClass", c); end
  a~put("distinguishedName", dn); a~put("name", name); a~put("objectGUID", id)
  select
    when kind = "OU" then a~put("ou", name)
    when kind = "DOMAIN" then a~put("dc", name)
    otherwise a~put("cn", name)
  end
  if domain~sidOf(id) <> "" then a~put("objectSid", domain~sidOf(id))
  made = domain~get(id, "whenCreated"); changed = made; high = 0
  do key over domain~factNames(id)
    parse value domain~stampOf(id, key) with . w . at
    if at <> "", at > high then high = at
    if w <> "", w > changed then changed = w
    if .AdSchema~writable~lower~wordpos(key) = 0 then iterate
    if wordpos(key, "member useraccountcontrol lockouttime pwdlastset unicodepwd samaccountname displayname") > 0 then iterate
    a~put(key, domain~get(id, key))
  end
  a~put("whenCreated", .AdClock~generalized(made)); a~put("whenChanged", .AdClock~generalized(changed)); a~put("uSNChanged", high)
  if wordpos(kind, "USER COMPUTER GROUP") > 0 then a~put("sAMAccountName", domain~get(id, "sAMAccountName"))
  if kind = "GPO", domain~get(id, "displayName") <> "" then a~put("displayName", domain~get(id, "displayName"))
  if kind = "DOMAIN" then do
    a~put("maxPwdAge", 0 - domain~get(id, "maxPwdDays") * 864000000000); a~put("lockoutDuration", 0 - domain~get(id, "lockoutMinutes") * 600000000)
  end
  if kind = "GROUP" then do m over domain~members(id); a~add("member", domain~dnOf(m)); end
  do g over domain~parents(id); a~add("memberOf", domain~dnOf(g)); end
  if kind = "USER" | kind = "COMPUTER" then do
    if domain~get(id, "displayName") <> "" then a~put("displayName", domain~get(id, "displayName"))
    a~put("userAccountControl", domain~control(id))
    primary = 513; if kind = "COMPUTER" then primary = 515
    a~put("primaryGroupID", primary)
    set = domain~get(id, "pwdLastSet"); t = 0
    if set <> "", set <> 0 then t = .AdClock~fileTime(set)
    a~put("pwdLastSet", t)
    n = domain~get(id, "badCount"); if n = "" then n = 0
    a~put("badPwdCount", n)
    if domain~isLocked(id) then a~put("lockoutTime", .AdClock~fileTime(domain~get(id, "lockedAt")))
    if domain~get(id, "accountExpires") = "" then a~put("accountExpires", .AdSchema~NEVER)
  end
  if domain~get(id, "protected") = "TRUE" then a~put("protectedFromAccidentalDeletion", "TRUE")
  if domain~get(id, "isCriticalSystemObject") = "TRUE" then a~put("isCriticalSystemObject", "TRUE")
  return .LdapEntry~new(dn, a, id)
::method importAdd
  expose domain sealed
  use strict arg entry, directory
  a = entry~attributes
  classes = a~get("objectClass")~makeString("L", " ")~lower
  select
    when wordpos("computer", classes) > 0 then kind = "COMPUTER"
    when wordpos("user", classes) > 0 then kind = "USER"
    when wordpos("group", classes) > 0 then kind = "GROUP"
    when wordpos("organizationalunit", classes) > 0 then kind = "OU"
    when wordpos("grouppolicycontainer", classes) > 0 then kind = "GPO"
    when wordpos("container", classes) > 0 then kind = "CONTAINER"
    otherwise return .DirectoryResult~failure("LDAP_OBJECT_CLASS_VIOLATION", classes)
  end
  if a~has("unicodePwd"), \sealed then return .DirectoryResult~failure("AD_PASSWORD_NEEDS_SEALED_CONNECTION")
  attrs = .directory~new
  do n over a~names
    if wordpos(n, "objectclass cn ou name") > 0 then iterate
    if n = "protectedfromaccidentaldeletion" then attrs["protected"] = a~first(n)
    else attrs[n] = a~first(n)
  end
  p = .LdapDn~parse(entry~dn)
  return domain~add(kind, p~value~parentText, p~value~rdns[1]~avas[1]~value, attrs)
::method importModify
  expose domain sealed
  use strict arg dn, mods, directory, matchingRegistry = .nil
  id = domain~idByDn(dn)
  if id = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", dn)
  own = .array~new
  do m over mods
    n = m~attributeName~lower
    if n = "unicodepwd", \sealed then return .DirectoryResult~failure("AD_PASSWORD_NEEDS_SEALED_CONNECTION")
    if n = "protectedfromaccidentaldeletion" then own~append(.LdapModification~new(m~operation, "protected", m~values))
    else own~append(m)
  end
  return domain~modify(id, own)

/* Bind: with a password, or with a ticket that the controller issued. The
   session then carries the ticket's own list of groups. */
::class AdAuthenticator subclass LdapAuthenticator public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-28"
::method init
  expose domain
  use strict arg domain
::method bind
  expose domain
  use strict arg name, credential
  if name = "TICKET" then do
    body = domain~accept(credential)
    if body = "" then return .LdapBindResult~new(.false, "AD_TICKET_NOT_ACCEPTED")
    return .LdapBindResult~new(.true, "OK", body)
  end
  id = domain~idByLogon(name); now = domain~time
  code = domain~check(id, .DirectoryCanonical~hash(domain~keyFor(credential) || ":" || now), now)
  /* 525 is told as 52e, so that a stranger cannot find out who exists */
  if code = "525" then code = "52e"
  if code <> "OK" then return .LdapBindResult~new(.false, "80090308: AcceptSecurityContext error, data" code)
  return .LdapBindResult~new(.true, "OK", domain~issue(id))

/* everybody who is logged on may read; Domain Admins, Enterprise Admins and
   Administrators may write. Delegated rights are not modelled. */
::class AdAuthority subclass LdapOperationAuthority public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-29"
::method init
  expose domain
  use strict arg domain
::method authorize
  expose domain
  use strict arg session, action, resourceId, targetDn = ""
  if \session~authenticated then return .DirectoryResult~failure("LDAP_AUTHENTICATION_REQUIRED")
  if action = "LDAP_SEARCH" | action = "LDAP_COMPARE" then return .DirectoryResult~success(.true)
  if domain~mayWrite(session~principalId) then return .DirectoryResult~success(.true)
  return .DirectoryResult~failure("ACL_DENY", targetDn)

::class AdConversation subclass LdapConversationService public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-28"
::method init
  expose domain
  use strict arg domain, sealed
  self~init:super(domain~directory, .AdPersonality~new(domain, sealed), .AdAuthenticator~new(domain), .AdAuthority~new(domain), "virtual-ad", .nil, .AdMatchingRules~new(domain))
::method search
  expose domain
  use strict arg session, baseDn, scope = "SUB", filterText = "(objectClass=*)", requested = .nil
  if baseDn <> "", session~authenticated then if domain~idByDn(baseDn) = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", baseDn)
  return self~search:super(session, baseDn, scope, filterText, requested)
::method delete
  expose domain
  use strict arg session, dn
  auth = self~authorizeOperation(session, "LDAP_DELETE", dn)
  if \auth~ok then return auth
  id = domain~idByDn(dn)
  if id = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", dn)
  return domain~delete(id)
::method modifyDn
  expose domain
  use strict arg session, dn, newDn
  auth = self~authorizeOperation(session, "LDAP_MODIFY_DN", dn)
  if \auth~ok then return auth
  id = domain~idByDn(dn)
  if id = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", dn)
  p = .LdapDn~parse(newDn)
  if \p~ok then return .DirectoryResult~failure("LDAP_INVALID_DN", newDn)
  return domain~move(id, p~value~rdns[1]~canonicalText, p~value~parentText)

/* the real server; only what it says of itself is AD's */
::class AdLdapServer subclass LdapWireServer public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-28"
::method init
  expose domain association
  use strict arg domain, conversation, port, association
  self~init:super(conversation, "virtual", port, domain~baseDn)
/* The server calls this once before it reads each request. The wait for the
   next request is here, because the class methods of LdapSocketIO are guarded:
   a wait inside them stops every other LDAP conversation of the process. */
::method pollPersistentOperations private unguarded
  expose association
  use strict arg sender, registry
  self~pollPersistentOperations:super(sender, registry)
  association~awaitRequest
::method rootDse private
  expose domain
  use strict arg requested, tlsActive = .false
  e = self~rootDse:super(.array~new, tlsActive)
  a = e~attributes
  a~put("defaultNamingContext", domain~baseDn); a~put("rootDomainNamingContext", domain~baseDn)
  a~put("dnsHostName", domain~dcName~lower || "." || domain~dnsName)
  a~put("highestCommittedUSN", domain~usn); a~put("currentTime", .AdClock~generalized(domain~time))
  a~put("vendorName", "virtual Active Directory over ooRexx Identity Directory")
  if requested == .nil then return e
  if requested~items = 0 | requested~hasItem("*") then return e
  out = .LdapAttributeSet~new
  do n over requested; do v over a~get(n); out~add(n, v); end; end
  return .LdapEntry~new("", out, "root-dse")

::requires "AdDomain.cls"
::requires "src/LdapConversation.cls"
::requires "src/LdapWireServer.cls"

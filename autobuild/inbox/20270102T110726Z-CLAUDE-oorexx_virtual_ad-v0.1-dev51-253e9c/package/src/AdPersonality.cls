/* AdPersonality.cls - the adapter: it makes the estate's real LDAP server
   answer as Active Directory does. The server, its BER, filters, paging and
   sessions are oorexx_ldap_identity's, unmodified; this file fills the four
   places that package leaves open: personality, authenticator, authority and
   matching rules, and puts AD's rules on delete and move.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

::class AdPersonality subclass DirectoryPersonality public
::constant module_version "0.1-dev51"
::constant module_lastChanged "2027-01-02"
::method init
  expose domain sealed
  use strict arg domain, sealed              /* sealed: may passwords pass here? */
  self~init:super("virtual-active-directory/0.1")
::method project
  expose domain
  use strict arg entity, directory
  cache = domain~shownEntries
  id = entity~entityId
  if \cache~hasIndex(id) then cache[id] = self~build(id)
  return cache[id]
::method build private
  expose domain
  use strict arg id
  a = .LdapAttributeSet~new
  kind = domain~kindOf(id); dn = domain~dnOf(id); name = domain~nameOf(id)
  do c over .AdSchema~classesOf(kind)~makeArray(" "); a~add("objectClass", c); end
  if domain~get(id, "managed") = "TRUE" then a~add("objectClass", "msDS-GroupManagedServiceAccount")
  a~put("distinguishedName", dn); a~put("name", name); a~put("objectGUID", id)
  if .AdSchema~categoryOf(kind) <> "" then a~put("objectCategory", "CN=" || .AdSchema~categoryOf(kind) || ",CN=Schema,CN=Configuration," || domain~configBase)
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
    if \.AdSchema~writes(key) then iterate
    if wordpos(key, "member useraccountcontrol lockouttime pwdlastset unicodepwd samaccountname displayname") > 0 then iterate
    if key = "serviceprincipalname" then do s over domain~spnsOf(id); a~add("servicePrincipalName", s); end
    else if key = "msds-allowedtodelegateto" then do s over domain~get(id, key)~makeArray("0a"x); a~add("msDS-AllowedToDelegateTo", s); end
    /* Windows keeps an access list here; this package gives the names in it */
    else if key = "msds-allowedtoactonbehalfofotheridentity" then do s over domain~get(id, key)~makeArray("0a"x); if domain~exists(s) then a~add("msDS-AllowedToActOnBehalfOfOtherIdentity", domain~dnOf(s)); end
    else if key = "msds-groupmsamembership" then do s over domain~get(id, key)~makeArray("0a"x); if domain~exists(s) then a~add("msDS-GroupMSAMembership", domain~dnOf(s)); end
    else a~put(key, domain~get(id, key))
  end
  a~put("whenCreated", .AdClock~generalized(made)); a~put("whenChanged", .AdClock~generalized(changed)); a~put("uSNChanged", high)
  if wordpos(kind, "USER COMPUTER GROUP") > 0 then a~put("sAMAccountName", domain~get(id, "sAMAccountName"))
  if kind = "GPO", domain~get(id, "displayName") <> "" then a~put("displayName", domain~get(id, "displayName"))
  if kind = "DOMAIN" then do
    a~put("maxPwdAge", 0 - domain~get(id, "maxPwdDays") * 864000000000); a~put("lockoutDuration", 0 - domain~get(id, "lockoutMinutes") * 600000000)
  end
  if kind = "GROUP" then do m over domain~members(id); a~add("member", domain~shownDn(m)); end
  do g over domain~parents(id); a~add("memberOf", domain~dnOf(g)); end
  if kind = "USER" | kind = "COMPUTER" then do
    if domain~get(id, "displayName") <> "" then a~put("displayName", domain~get(id, "displayName"))
    a~put("userAccountControl", domain~control(id))
    primary = 513; if kind = "COMPUTER" then primary = 515
    if domain~get(id, "isdc") = "TRUE" then primary = 516
    if domain~get(id, "readonly") = "TRUE" then do
      primary = 521; a~put("msDS-isRODC", "TRUE"); a~put("msDS-KrbTgtLink", domain~dnOf(domain~get(id, "krbtgtlink")))
      do pair over .array~of("allow msDS-RevealOnDemandGroup", "deny msDS-NeverRevealGroup", "reveal msDS-RevealedList", "auth msDS-AuthenticatedToAccountList")
        do m over domain~listed(id, pair~word(1)); a~add(pair~word(2), domain~dnOf(m)); end
      end
    end
    a~put("primaryGroupID", primary)
    set = domain~get(id, "pwdLastSet"); t = 0
    if set <> "", set <> 0 then t = .AdClock~fileTime(set)
    a~put("pwdLastSet", t)
    n = domain~get(id, "badCount"); if n = "" then n = 0
    a~put("badPwdCount", n)
    if domain~isLocked(id) then a~put("lockoutTime", .AdClock~fileTime(domain~get(id, "lockedAt")))
    a~put("lastLogon", domain~lastLogon(id)); a~put("logonCount", domain~logonCount(id))      /* of this controller only */
    if domain~get(id, "lastLogonTimestamp") <> "" then a~put("lastLogonTimestamp", domain~get(id, "lastLogonTimestamp"))
    if kind = "USER" then a~put("msDS-UserPasswordExpiryTimeComputed", domain~passwordEnds(id))
    if domain~get(id, "accountExpires") = "" then a~put("accountExpires", .AdSchema~NEVER)
  end
  if domain~get(id, "protected") = "TRUE" then a~put("protectedFromAccidentalDeletion", "TRUE")
  if kind = "USER" then if domain~psoOf(id) <> "" then a~put("msDS-ResultantPSO", domain~dnOf(domain~psoOf(id)))
  if kind = "FSP" then a~put("msDS-PrincipalName", domain~get(id, "label"))
  if kind = "TRUST" then do k over .array~of("trustPartner", "flatName", "trustDirection", "securityIdentifier", "trustAttributes"); a~put(k, domain~get(id, k)); end
  if kind = "SUBNET" then if domain~exists(domain~get(id, "inSite")) then a~put("siteObject", domain~dnOf(domain~get(id, "inSite")))
  if kind = "SITELINK" then do m over domain~joinedBy(id); a~add("siteList", domain~dnOf(m)); end
  if domain~get(id, "isdc") = "TRUE" then a~put("msDS-SiteName", .AdSites~new(domain)~ofServer(domain~get(id, "sAMAccountName")~strip("T", "$")))
  if domain~get(id, "isgc") = "TRUE" then a~put("msDS-isGC", "TRUE")
  if kind = "PSO" then do m over domain~subjects(id); a~add("msDS-PSOAppliesTo", domain~dnOf(m)); end
  /* the access list in our own words; from: the object that it comes from */
  do r over domain~rights(id); a~add("nTSecurityDescriptor", r[1] r[2] r[3]~translate("_", " ") domain~dnOf(r[4])); end
  do k over domain~ownAces(id); parse var k . ":" s ":" who ":" scope ":" right; if scope <> "t" then a~add("nTSecurityDescriptor", "BELOW" s~upper who scope right); end
  if domain~get(id, "noinherit") = "TRUE" then a~add("nTSecurityDescriptor", "NOINHERIT")
  if dn = "CN=Deleted Objects," || domain~baseDn then a~put("isDeleted", "TRUE")
  if kind = "DOMAIN" then if domain~binOn then a~put("msDS-EnabledFeature", "Recycle Bin Feature")
  if domain~get(id, "isCriticalSystemObject") = "TRUE" then a~put("isCriticalSystemObject", "TRUE")
  return .LdapEntry~new(dn, a, id)
/* one that lies in the bin, or what is left of it */
::method dead
  expose domain
  use strict arg id
  a = .LdapAttributeSet~new; kind = domain~get(id, "kind"); dn = domain~deadDn(id)
  do c over .AdSchema~classesOf(kind)~makeArray(" "); a~add("objectClass", c); end
  name = .AdDomain~parsed(dn)~value~rdns[1]~avas[1]~value
  a~put("distinguishedName", dn); a~put("name", name); a~put("cn", name); a~put("objectGUID", id)
  a~put("isDeleted", "TRUE"); a~put("msDS-LastKnownRDN", name~makeArray("0a"x)[1])
  if domain~lastParent(id) <> "" then a~put("lastKnownParent", domain~lastParent(id))
  if domain~get(id, "rid") <> "" then a~put("objectSid", domain~sidOf(id))
  do key over domain~factNames(id)
    if wordpos(key, "member useraccountcontrol lockouttime pwdlastset unicodepwd") = 0 then if .AdSchema~writes(key) then a~put(key, domain~get(id, key))
  end
  if wordpos(kind, "USER COMPUTER") > 0 then a~put("userAccountControl", domain~control(id))
  if domain~get(id, "protected") = "TRUE" then a~put("protectedFromAccidentalDeletion", "TRUE")
  made = domain~get(id, "whenCreated"); if made <> "" then a~put("whenCreated", .AdClock~generalized(made))
  a~put("whenChanged", .AdClock~generalized(domain~stampOf(id, "tombstone")~word(2)))
  return .LdapEntry~new(dn, a, id)
/* The kind of object that these classes make. The right to create is asked with
   the same answer, or somebody may call a computer a user */
::method kindMeant
  use strict arg classes
  do pair over .array~of("computer COMPUTER", "user USER", "group GROUP", "organizationalunit OU", "grouppolicycontainer GPO", "msds-passwordsettings PSO", "site SITE", "subnet SUBNET", "sitelink SITELINK", "container CONTAINER")
    if wordpos(pair~word(1), classes) > 0 then return pair~word(2)
  end
  return ""
::method importAdd
  expose domain sealed
  use strict arg entry, directory
  a = entry~attributes; classes = a~get("objectClass")~makeString("L", " ")~lower
  kind = self~kindMeant(classes); if kind = "" then return .DirectoryResult~failure("LDAP_OBJECT_CLASS_VIOLATION", classes)
  if a~has("unicodePwd"), \sealed then return .DirectoryResult~failure("AD_PASSWORD_NEEDS_SEALED_CONNECTION")
  attrs = .directory~new; if wordpos("msds-groupmanagedserviceaccount", classes) > 0 then attrs["managed"] = "TRUE"
  do n over a~names
    if wordpos(n, "objectclass cn ou name") > 0 then iterate
    if n = "protectedfromaccidentaldeletion" then attrs["protected"] = a~first(n)
    else if n = "sitelist" | n = "serviceprincipalname" | n = "msds-groupmsamembership" then attrs[n] = a~get(n)~makeString("L", "0a"x)
    else attrs[n] = a~first(n)
  end
  p = .LdapDn~parse(entry~dn)
  if \a~has("member") then return domain~add(kind, p~value~parentText, p~value~rdns[1]~avas[1]~value, attrs)
  /* a new group with its members: all of it or nothing */
  if kind <> "GROUP" then return .DirectoryResult~failure("LDAP_OBJECT_CLASS_VIOLATION", "member")
  do m over a~get("member"); if domain~idByDn(m) = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", m); end
  r = domain~add(kind, p~value~parentText, p~value~rdns[1]~avas[1]~value, attrs); if \r~ok then return r
  m = self~importModify(entry~dn, .array~of(.LdapModification~new("ADD", "member", a~get("member"))), directory)
  if \m~ok then do; ignore = domain~delete(r~value); return m; end
  return r
::method importModify
  expose domain sealed
  use strict arg dn, mods, directory, matchingRegistry = .nil
  id = domain~idByDn(dn)
  if id = "" then id = domain~deadByDn(dn)
  if id = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", dn)
  if \domain~exists(id) then return self~undelete(id, mods)
  if mods~items = 1 then if mods[1]~attributeName~lower = "enableoptionalfeature" then do
    if domain~kindOf(id) <> "DOMAIN" then return .DirectoryResult~failure("LDAP_OBJECT_CLASS_VIOLATION", dn)
    return domain~enableBin
  end
  if mods~items = 1 then if mods[1]~attributeName~lower = "serversite" then do; parse value mods[1]~values[1] with name siteDn; return domain~moveServer(name, siteDn); end
  own = .array~new
  do m over mods
    n = m~attributeName~lower
    if n = "unicodepwd", \sealed then return .DirectoryResult~failure("AD_PASSWORD_NEEDS_SEALED_CONNECTION")
    if n = "protectedfromaccidentaldeletion" then own~append(.LdapModification~new(m~operation, "protected", m~values))
    else own~append(m)
  end
  return domain~modify(id, own)
/* as AD has it: isDeleted goes, and there is a new distinguishedName */
::method undelete private
  expose domain
  use strict arg id, mods
  alive = .false; to = ""
  do m over mods
    n = m~attributeName~lower
    if n = "isdeleted", m~operation = "DELETE" then alive = .true
    if n = "distinguishedname", m~values~items = 1 then to = m~values[1]
  end
  p = .LdapDn~parse(to)
  if \alive | to = "" | \p~ok then return .DirectoryResult~failure("LDAP_UNWILLING_TO_PERFORM", "a deleted object can only be restored")
  parent = p~value~parentText; if domain~deadByDn(parent) <> "" then return .DirectoryResult~failure("AD_PARENT_DELETED", parent)
  return domain~restore(id, parent, .AdDomain~rdnOf(to))

/* Bind: with a password, or with a ticket that the controller issued. The
   session then carries the ticket's own list of groups. */
::class AdAuthenticator subclass LdapAuthenticator public
::constant module_version "0.1-dev51"
::constant module_lastChanged "2026-12-30"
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
  if domain~readOnly then do                    /* it may have to ask */
    if domain~voucher == .nil then return .LdapBindResult~new(.false, "80090308: AcceptSecurityContext error, data 52e")
    ticket = domain~voucher~signOn(name, domain~keyFor(credential))
    if ticket~word(1) = "NO" then return .LdapBindResult~new(.false, "80090308: AcceptSecurityContext error, data" ticket~word(2))
    return .LdapBindResult~new(.true, "OK", domain~accept(ticket))
  end
  id = domain~idByLogon(name); now = domain~time
  w = domain~watcher; if w \== .nil then w~caller = domain~dcName
  code = domain~check(id, .DirectoryCanonical~hash(domain~keyFor(credential) || ":" || now), now)
  if w \== .nil then w~validated(name, domain~dcName, code)
  /* 525 is told as 52e, so that a stranger cannot find out who exists */
  if code = "525" then code = "52e"
  if code <> "OK" then return .LdapBindResult~new(.false, "80090308: AcceptSecurityContext error, data" code)
  return .LdapBindResult~new(.true, "OK", domain~issue(id))

/* everybody who is logged on may read; Domain Admins, Enterprise Admins and
   Administrators may write. What others may do depends on the object and on the
   change: AdConversation asks AdDomain~permits. */
::class AdAuthority subclass LdapOperationAuthority public
::constant module_version "0.1-dev51"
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
::constant module_version "0.1-dev51"
::constant module_lastChanged "2027-01-02"
::method init
  expose domain
  use strict arg domain, sealed
  self~init:super(domain~directory, .AdPersonality~new(domain, sealed), .AdAuthenticator~new(domain), .AdAuthority~new(domain), "virtual-ad", .nil, .AdMatchingRules~new(domain))
::method search
  expose domain
  use strict arg session, baseDn, scope = "SUB", filterText = "(objectClass=*)", requested = .nil
  if baseDn <> "", session~authenticated then if domain~idByDn(baseDn) = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", baseDn)
  buried = .false
  if requested \== .nil then if requested~hasItem(.AdSchema~SHOW_DELETED) then do
    buried = .true; rest = .array~new
    do n over requested; if n <> .AdSchema~SHOW_DELETED then rest~append(n); end
    requested = .nil; if rest~items > 0 then requested = rest
  end
  if buried then if self~plain(session) then buried = .false          /* what was deleted, only administrators see */
  /* objectCategory=person means the object of the schema with that name */
  low = filterText~lower; at = low~pos("(objectcategory=")
  do while at > 0
    parse value filterText~substr(at + 16) with short ")"; full = short; k = .AdSchema~categoryOf(short~strip)
    if k <> "" then do; full = "CN=" || k || ",CN=Schema,CN=Configuration," || domain~configBase; filterText = filterText~left(at + 15) || full || filterText~substr(at + 16 + short~length); end
    low = filterText~lower; at = low~pos("(objectcategory=", at + 16 + full~length)
  end
  r = self~search:super(session, baseDn, scope, filterText, requested)
  if \r~ok then return r
  /* the configuration is a partition of its own: who asks the domain does not see it */
  config = ("CN=Configuration," || domain~configBase)~lower
  if baseDn~lower~right(config~length) \== config then do
    out = .array~new
    do e over r~value; if e~dn~lower~right(config~length) \== config then out~append(e); end
    r = .DirectoryResult~success(out)
  end
  if domain~lapsOn, session~authenticated then r = .DirectoryResult~success(self~withLaps(session, r~value, requested))
  /* people of the forest stand in groups by their own name, not as strangers */
  strangers = ("CN=ForeignSecurityPrincipals," || domain~baseDn)~lower; out = .array~new
  do e over r~value
    if e~dn~lower~right(strangers~length) == strangers then if domain~get(domain~idByDn(e~dn), "away") <> "" then iterate
    out~append(e)
  end
  r = .DirectoryResult~success(out)
  if \buried then do
    /* the container of the deleted is itself out of sight */
    out = .array~new; hidden = "CN=Deleted Objects," || domain~baseDn
    do e over r~value; if e~dn \== hidden then out~append(e); end
    return .DirectoryResult~success(out)
  end
  filter = .LdapFilter~parse(filterText)~value; out = r~value; p = self~personality
  do id over domain~deleted
    if wordpos(domain~get(id, "kind"), "SITE SUBNET SITELINK") > 0 then iterate
    if \self~inScope(domain~deadDn(id), baseDn, scope) then iterate
    e = p~dead(id)
    if .LdapFilter~matchesNode(filter, e~attributes, e~dn, self~matchingRegistry) then out~append(self~selectAttributes(e, requested))
  end
  return .DirectoryResult~success(out)
/* The passwords of LAPS are confidential: they are in no entry that is kept
   for everybody, and come in here, for him who may read them. So a filter on
   them finds nothing */
::method withLaps private
  expose domain
  use strict arg session, found, requested
  want = "*"; if requested \== .nil then if requested~items > 0 then want = requested~makeString("L", " ")~lower
  if want~pos("*") = 0, want~pos("mslaps-") = 0 then return found
  out = .array~new
  do e over found
    id = domain~idByDn(e~dn); if id = "" then do; out~append(e); iterate; end
    do x over domain~lapsShown(session~principalId, id)
      if want~pos("*") = 0, wordpos(x[1]~lower, want) = 0 then iterate
      a = e~attributes~copy; a~add(x[1], x[2]); e = .LdapEntry~new(e~dn, a, id)
    end
    out~append(e)
  end
  return out
/* is it somebody who is signed on and no administrator? */
::method plain private
  expose domain
  use strict arg session
  if \session~authenticated then return .false
  return \domain~mayWrite(session~principalId)
/* the configuration belongs to the forest: a domain's own administrators do
   not write there, unless their domain is the root */
::method shut private
  expose domain
  use strict arg session, dn
  if \session~authenticated | \domain~inConfig(dn) then return .false
  return \domain~mayConfigure(session~principalId)
::method denied private
  use strict arg dn
  return .DirectoryResult~failure("ACL_DENY", dn)
/* a read-only controller sends the writer elsewhere */
::method referred private
  use strict arg dn
  return .DirectoryResult~failure("AD_READ_ONLY", dn)
/* the right that a change to this attribute needs */
::method rightFor private
  use strict arg name
  low = name~lower
  if low = "unicodepwd" then return "reset"
  if wordpos(low, "ntsecuritydescriptor protectedfromaccidentaldeletion admincount") > 0 then return "wd"
  return "wp:" || low
::method modify
  expose domain
  use strict arg session, dn, mods
  w = domain~watcher; if w \== .nil then w~begin(session~principalId)
  r = self~modifyIt(session, dn, mods); if w \== .nil then w~flush
  return r
::method modifyIt private
  expose domain
  use strict arg session, dn, mods
  if domain~readOnly then return self~referred(dn)
  if self~shut(session, dn) then return self~denied(dn)
  /* the bin is a matter of the whole forest */
  if session~authenticated, mods~items = 1 then if mods[1]~attributeName~caselessEquals("enableOptionalFeature"), \domain~mayConfigure(session~principalId) then return self~denied(dn)
  if \self~plain(session) then return self~modify:super(session, dn, mods)
  id = domain~idByDn(dn); if id = "" then return self~denied(dn)
  do m over mods
    if wordpos(m~attributeName~lower, "enableoptionalfeature serversite") > 0 then return self~denied(dn)
    if m~attributeName~caselessEquals("servicePrincipalName") then if domain~ownName(session~principalId, id, m~values) then iterate
    /* to trust somebody with the tickets of others takes a right of the domain
       (SeEnableDelegationPrivilege), and no right to the account is enough */
    if m~attributeName~caselessEquals("msDS-AllowedToDelegateTo") then return self~denied(dn)
    if m~attributeName~caselessEquals("userAccountControl"), m~values~items = 1 then if domain~wouldTrust(id, m~values[1]) then return self~denied(dn)
    if \domain~permits(session~principalId, id, self~rightFor(m~attributeName)) then return self~denied(dn)
  end
  return self~personality~importModify(dn, mods, self~directory, self~matchingRegistry)
::method add
  expose domain
  use strict arg session, entry
  w = domain~watcher; if w \== .nil then w~begin(session~principalId)
  r = self~addIt(session, entry); if w \== .nil then w~flush
  return r
::method addIt private
  expose domain
  use strict arg session, entry
  if domain~readOnly then return self~referred(entry~dn)
  if self~shut(session, entry~dn) then return self~denied(entry~dn)
  if \self~plain(session) then return self~add:super(session, entry)
  p = .LdapDn~parse(entry~dn); if \p~ok then return .DirectoryResult~failure("LDAP_INVALID_DN", entry~dn)
  parent = domain~idByDn(p~value~parentText); if parent = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", p~value~parentText)
  a = entry~attributes; classes = a~get("objectClass")~makeString("L", " ")~lower; kind = self~personality~kindMeant(classes); if wordpos("msds-groupmanagedserviceaccount", classes) > 0 then kind = "COMPUTER"
  if kind = "" then return .DirectoryResult~failure("LDAP_OBJECT_CLASS_VIOLATION", classes)
  if \domain~permits(session~principalId, parent, "cc:" || kind~lower) then return self~denied(entry~dn)
  if a~has("unicodePwd") then return self~denied(entry~dn)
  /* who makes an account may fill it in, but for the trust with the tickets of
     others: that takes a right of the domain, here as at a change */
  if a~has("msDS-AllowedToDelegateTo") then return self~denied(entry~dn)
  if a~has("userAccountControl") then if domain~wouldTrust("", a~first("userAccountControl")) then return self~denied(entry~dn)
  return self~personality~importAdd(.LdapEntry~new(p~value~canonicalText, entry~attributes, entry~semanticEntityId), self~directory)
/* the object itself may be deleted, or the children of that kind of its parent */
::method mayDelete private
  expose domain
  use strict arg session, id
  if domain~permits(session~principalId, id, "sd") then return .true
  return domain~permits(session~principalId, domain~parentId(id), "dc:" || domain~kindOf(id)~lower)
::method delete
  expose domain
  use strict arg session, dn
  w = domain~watcher; if w \== .nil then w~begin(session~principalId)
  r = self~deleteIt(session, dn); if w \== .nil then w~flush
  return r
::method deleteIt private
  expose domain
  use strict arg session, dn
  if domain~readOnly then return self~referred(dn)
  if self~shut(session, dn) then return self~denied(dn)
  id = domain~idByDn(dn)
  if self~plain(session) then do
    if id = "" then return self~denied(dn)
    if \self~mayDelete(session, id) then return self~denied(dn)
    return domain~delete(id)
  end
  auth = self~authorizeOperation(session, "LDAP_DELETE", dn)
  if \auth~ok then return auth
  if id = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", dn)
  return domain~delete(id)
::method modifyDn
  expose domain
  use strict arg session, dn, newDn
  w = domain~watcher; if w \== .nil then w~begin(session~principalId)
  r = self~modifyDnIt(session, dn, newDn); if w \== .nil then w~flush
  return r
::method modifyDnIt private
  expose domain
  use strict arg session, dn, newDn
  if domain~readOnly then return self~referred(dn)
  if self~shut(session, dn) then return self~denied(dn)
  id = domain~idByDn(dn); p = .LdapDn~parse(newDn)
  if self~plain(session) then do
    if id = "" | \p~ok then return self~denied(dn)
    to = domain~idByDn(p~value~parentText); me = session~principalId
    if to = "" then return self~denied(dn)
    /* a move is a deletion here and a creation there; a rename writes the name */
    if to <> domain~parentId(id) then if \self~mayDelete(session, id) | \domain~permits(me, to, "cc:" || domain~kindOf(id)~lower) then return self~denied(dn)
    if \domain~permits(me, id, "wp:name") then return self~denied(dn)
    return domain~move(id, p~value~rdns[1]~canonicalText, p~value~parentText)
  end
  auth = self~authorizeOperation(session, "LDAP_MODIFY_DN", dn)
  if \auth~ok then return auth
  if id = "" then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", dn)
  if \p~ok then return .DirectoryResult~failure("LDAP_INVALID_DN", newDn)
  return domain~move(id, p~value~rdns[1]~canonicalText, p~value~parentText)

/* the real server; only what it says of itself is AD's */
::class AdLdapServer subclass LdapWireServer public
::constant module_version "0.1-dev51"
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
  a~put("defaultNamingContext", domain~baseDn); a~put("rootDomainNamingContext", "DC=" || domain~forestRoot~changestr(".", ",DC="))
  a~put("configurationNamingContext", "CN=Configuration," || domain~configBase)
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

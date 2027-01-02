/* AdDomain.cls - one domain controller's copy of a virtual AD domain.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026.

   The people, groups, computers and OUs are entities of the estate's real
   IdentityDirectory (oorexx_ldap_identity, unmodified). The directory holds
   what it has a place for: address (DN), login name, display name, state,
   membership. AD's own facts (SID, password, lockout, description, ...) stand
   beside it here, keyed by the same entity id, and never enter the core.

   Every attribute also has a stamp: version, time, origin, local USN. Two
   controllers that changed the same thing settle it as AD does: the higher
   version wins, then the later time, then the origin. Members are stamped one
   by one, so two additions to one group both survive.

   A refusal is a DirectoryResult whose code begins with AD_ or LDAP_. */
::options digits 20

::class AdDomain public
::constant module_version "0.1-dev50"
::constant module_lastChanged "2027-01-02"
::constant PROTECTED_LIFE 14400                      /* a ticket of somebody in Protected Users: four hours */
::constant ALLOWED_SKEW 300                          /* Kerberos: five minutes */
::attribute dnsName get
::attribute netbios get
::attribute baseDn get
::attribute domainSid get
::attribute dcName get
::attribute directory get
::attribute clock get
::attribute skew                             /* this controller's clock error */
::attribute usn get
::attribute watermarks get                   /* partner -> the USN we have up to */
::attribute ridNext
::attribute ridEnd
::attribute ridBlock
::attribute readOnly                         /* this copy cannot be written: a read-only controller */
::attribute voucher                          /* who asks a writable controller, for a read-only one; or .nil */
::attribute watcher                          /* the security log: it is told what is stored here first */
::attribute generation get                   /* grows when the copy is replaced */

::method init
  expose dnsName netbios baseDn domainSid dcName directory clock skew usn facts stamps kinds watermarks ridNext ridEnd ridBlock serial generation anc ancUsn readOnly voucher watcher
  use strict arg dnsName, dcName, clock
  readOnly = .false; voucher = .nil; watcher = .nil
  .AdCrypto~install
  dnsName = dnsName~lower
  dcName = dcName~upper
  parse var dnsName first "."
  netbios = first~upper~left(min(15, first~length))
  baseDn = "DC=" || dnsName~changestr(".", ",DC=")
  h = .DirectoryCanonical~hash("virtual-ad-sid:" || dnsName)
  domainSid = "S-1-5-21-" || x2d(h~substr(1, 8)) || "-" || x2d(h~substr(9, 8)) || "-" || x2d(h~substr(17, 8))
  skew = 0; ridBlock = 500; generation = 0
  self~empty
::method empty private
  expose visits dcName directory usn facts stamps kinds watermarks ridNext ridEnd serial generation anc ancUsn accounts view
  visits = .directory~new; accounts = .directory~new; view = .directory~new; view["of"] = ""
  directory = .IdentityDirectory~new("virtual-ad-" || dcName)
  facts = .directory~new; stamps = .directory~new; kinds = .directory~new
  watermarks = .directory~new
  usn = 0; serial = 0; ridNext = 0; ridEnd = -1; generation = generation + 1
  anc = .directory~new; ancUsn = -1
/* the entries as LDAP shows them, for all conversations with this controller.
   They are good until something changes, or the clock moves */
::method shownEntries
  expose view usn generation
  now = usn generation self~time
  if view["of"] <> now then do; view = .directory~new; view["of"] = now; end
  return view
::method time
  expose clock skew
  return clock~now + skew

/* ------------------------------------------------------------ the first day */
/* what dcpromo leaves behind. Only the first controller founds a domain; the
   others replicate it. */
::method found
  expose baseDn dnsName ridNext ridEnd ridBlock dcName
  use strict arg adminPassword, child = .false
  ridNext = 1000; ridEnd = 1000 + ridBlock - 1
  top = self~place("DOMAIN", "", baseDn, .array~of("name" word(dnsName~translate(" ", "."), 1)))
  do pair over .array~of("lockoutThreshold 5", "lockoutMinutes 30", "minPwdLength 7", "maxPwdDays 42", -
      "minPwdAge -864000000000", "pwdHistoryLength 24", "pwdProperties 1", "lockOutObservationWindow -18000000000", -
      "fsmoRid" dcName, "fsmoPdc" dcName)
    parse var pair key value
    self~store(top, key, value)
  end
  self~store(top, "krbtgtKey", .DirectoryCanonical~hash("krbtgt:" || dnsName || ":" || dcName))
  do c over .array~of("Users", "Computers", "Builtin", "LostAndFound", "Deleted Objects", "ForeignSecurityPrincipals")
    self~place("CONTAINER", top, "CN=" || c, .array~new)
  end
  controllers = self~place("OU", top, "OU=Domain Controllers", .array~new)
  system = self~place("CONTAINER", top, "CN=System", .array~of("isCriticalSystemObject TRUE"))
  self~place("CONTAINER", system, "CN=Password Settings Container", .array~of("isCriticalSystemObject TRUE"))
  policies = self~place("CONTAINER", system, "CN=Policies", .array~of("isCriticalSystemObject TRUE"))
  do g over .array~of(top "{31B2F340-016D-11D2-945F-00C04FB984F9} Default Domain Policy", controllers "{6AC1786C-016F-11D2-945F-00C04FB984F9} Default Domain Controllers Policy")
    parse var g where guid name
    id = self~place("GPO", policies, "CN=" || guid, .array~of("displayName" name, "gpacl:au GpoApply", "flags 0", "versionNumber 0", "isCriticalSystemObject TRUE"))
    self~store(where, "gPLink", "[LDAP://" || self~dnOf(id) || ";0]")
  end
  users = self~idByDn("CN=Users," || baseDn); builtin = self~idByDn("CN=Builtin," || baseDn)
  do g over .array~of("512 Domain Admins", "513 Domain Users", "515 Domain Computers", "516 Domain Controllers", "519 Enterprise Admins", "525 Protected Users")
    parse var g rid name; if rid = 519 & child then iterate      /* one forest, one of these */
    self~place("GROUP", users, "CN=" || name, .array~of("sAMAccountName" name, "rid" rid, "groupType -2147483646", "isCriticalSystemObject TRUE"))
  end
  self~place("GROUP", builtin, "CN=Administrators", .array~of("sAMAccountName Administrators", "rid 544", "groupType -2147483643", "isCriticalSystemObject TRUE"))
  admin = self~place("USER", users, "CN=Administrator", .array~of("sAMAccountName Administrator", "rid 500", "isCriticalSystemObject TRUE"))
  self~setKey(admin, adminPassword)
  self~store(admin, "neverExpires", "TRUE")
  self~store(admin, "enabled", "1")
  self~link(self~idByDn("CN=Domain Admins,CN=Users," || baseDn), admin, "1")
  self~link(self~idByDn("CN=Administrators,CN=Builtin," || baseDn), self~idByDn("CN=Domain Admins,CN=Users," || baseDn), "1")
  self~place("GROUP", builtin, "CN=Event Log Readers", .array~of("sAMAccountName Event Log Readers", "rid 573", "groupType -2147483643", "isCriticalSystemObject TRUE"))
  self~place("GROUP", builtin, "CN=Remote Management Users", .array~of("sAMAccountName Remote Management Users", "rid 580", "groupType -2147483643", "isCriticalSystemObject TRUE"))
  /* for read-only controllers: whose password may stand there, and whose never */
  self~place("GROUP", users, "CN=Read-only Domain Controllers", .array~of("sAMAccountName Read-only Domain Controllers", "rid 521", "groupType -2147483646", "isCriticalSystemObject TRUE"))
  self~place("GROUP", users, "CN=" || self~MAY_KEEP, .array~of("sAMAccountName" self~MAY_KEEP, "rid 571", "groupType -2147483644", "isCriticalSystemObject TRUE"))
  never = self~place("GROUP", users, "CN=" || self~NEVER_KEEP, .array~of("sAMAccountName" self~NEVER_KEEP, "rid 572", "groupType -2147483644", "isCriticalSystemObject TRUE"))
  do name over .array~of("Domain Admins", "Enterprise Admins", "Domain Controllers", "Read-only Domain Controllers")
    m = self~idBySam(name); if m <> "" then self~link(never, m, "1")
  end
  self~place("CONTAINER", system, "CN=AdminSDHolder", .array~of("isCriticalSystemObject TRUE", "noinherit TRUE"))
  if \child then .AdSites~new(self)~found       /* a child has the sites of its forest */
  self~place("CONTAINER", top, "CN=Managed Service Accounts", .array~new)
  self~guardAdmins
  return top

/* ------------------------------------------------------------ reading */
::method ids
  expose directory
  out = .array~new
  do e over directory~allEntries; out~append(e~entityId); end
  return out
::method kindOf
  expose kinds
  use strict arg id
  if kinds~hasIndex(id) then return kinds[id]
  return ""
::method exists
  expose directory
  use strict arg id
  return directory~entryById(id) \== .nil
::method dnOf
  expose directory
  use strict arg id
  e = directory~entryById(id)
  if e == .nil then return ""
  return e~dn
::method idByDn
  expose directory
  use strict arg dn
  e = directory~entryByDn(dn)
  if e \== .nil then return e~entityId
  /* the same name written another way: spaces, escapes */
  p = .AdDomain~parsed(dn)
  if \p~ok then return ""
  e = directory~entryByDn(p~value~canonicalText)
  if e == .nil then return ""
  return e~entityId
::method top
  expose baseDn
  return self~idByDn(baseDn)
::method parentId
  use strict arg id
  if self~kindOf(id) = "DOMAIN" then return ""
  p = .AdDomain~parsed(self~dnOf(id))
  if \p~ok then return ""
  return self~idByDn(p~value~parentText)
/* the values with a home in the core are read from the core */
::method get
  expose directory facts
  use strict arg id, key
  key = key~lower
  e = directory~entryById(id)
  if e \== .nil then select
    when key = "place" then do
      p = self~parentId(id); if p = "" then return "-" e~dn      /* the configuration, seen from a child domain */
      return p .AdDomain~rdnOf(e~dn)
    end
    when key~left(7) = "member:" then do
      if e~hasMember(key~substr(8)) then return "1"
      /* one that lies in the bin, or has not arrived yet, keeps its place */
      if \self~exists(key~substr(8)), facts~hasIndex(id) then if facts[id]~at(key) = 1 then return "1"
      return "0"
    end
    when e~kind = "PRINCIPAL", key = "enabled" then return (e~state = "ACTIVE")~string
    when e~kind = "PRINCIPAL", key = "samaccountname" then return e~loginName
    when e~kind = "PRINCIPAL", key = "displayname" then return e~displayName
    otherwise nop
  end
  if \facts~hasIndex(id) then return ""
  v = facts[id]~at(key)
  if v == .nil then return ""
  return v
::method factNames
  expose facts
  use strict arg id
  if \facts~hasIndex(id) then return .array~new
  return facts[id]~allIndexes~sort
::method stampNames
  expose stamps
  use strict arg id
  if \stamps~hasIndex(id) then return .array~new
  return stamps[id]~allIndexes~sort
::method stampOf
  expose stamps
  use strict arg id, key
  if \stamps~hasIndex(id) then return ""
  s = stamps[id]~at(key~lower)
  if s == .nil then return ""
  return s
/* a name is taken apart once. What is kept is only read */
::method parsed class
  expose known
  use strict arg dn
  if \var("known") then known = .directory~new
  if known~hasIndex(dn) then return known[dn]
  if known~items > 5000 then known = .directory~new
  p = .LdapDn~parse(dn); known[dn] = p
  return p
::method rdnOf class
  use strict arg dn
  p = .AdDomain~parsed(dn)
  a = p~value~rdns[1]~avas[1]
  return a~attributeType~upper || "=" || .LdapDn~escapeValue(a~value)
::method nameOf
  use strict arg id
  if self~kindOf(id) = "DOMAIN" then return self~get(id, "name")
  return .AdDomain~parsed(self~dnOf(id))~value~rdns[1]~avas[1]~value
::method policy
  use strict arg key
  return self~get(self~top, key)
::method idBySam
  expose directory facts accounts
  use strict arg sam
  /* where it was the last time; if it is not there any more, search */
  k = sam~lower
  if accounts~hasIndex(k) then do
    e = directory~entryById(accounts[k])
    if e \== .nil then do
      if e~kind = "PRINCIPAL" then do; if e~loginName~caselessEquals(sam) then return e~entityId; end
      else if e~kind = "GROUP" then if self~get(e~entityId, "samaccountname")~caselessEquals(sam) then return e~entityId
    end
    accounts~remove(k)
  end
  do e over directory~allEntries
    if e~kind = "PRINCIPAL" then do
      if e~loginName~caselessEquals(sam) then do; accounts[k] = e~entityId; return e~entityId; end
    end
    else if e~kind = "GROUP" then if self~get(e~entityId, "samaccountname")~caselessEquals(sam) then do; accounts[k] = e~entityId; return e~entityId; end
  end
  return ""
/* DOMAIN\user, user@domain, a DN or a plain account name */
::method idByLogon
  expose netbios dnsName directory
  use strict arg name
  if name~pos("\") > 0 then do
    parse var name dom "\" sam
    if \dom~caselessEquals(netbios), \dom~caselessEquals(dnsName) then return ""
    return self~idBySam(sam)
  end
  if name~pos("@") > 0 then do
    do e over directory~entriesOfKind("PRINCIPAL")
      if self~get(e~entityId, "userprincipalname")~caselessEquals(name) then return e~entityId
    end
    parse var name sam "@" dom
    if dom~caselessEquals(dnsName) then return self~idBySam(sam)
    return ""
  end
  if name~pos("=") > 0 then return self~idByDn(name)
  return self~idBySam(name)
::method sidOf
  expose domainSid
  use strict arg id
  if self~kindOf(id) = "FSP" then return self~get(id, "sid")
  if self~kindOf(id) = "DOMAIN" then return domainSid
  rid = self~get(id, "rid")
  if rid = "" then return ""
  if wordpos(rid, "544 573 580") > 0 then return "S-1-5-32-"rid
  return domainSid || "-" || rid
::method members
  expose directory
  use strict arg id
  e = directory~entryById(id)
  if e == .nil then return .array~new
  if e~kind <> "GROUP" then return .array~new
  out = .array~new
  do m over e~memberIds; if self~exists(m) then out~append(m); end
  return out
/* direct groups, without the primary group, as memberOf shows them */
::method parents
  expose directory
  use strict arg id
  out = .array~new
  do g over directory~entriesOfKind("GROUP")
    if g~hasMember(id) then out~append(g~entityId)
  end
  return out
/* every group above an account, through nesting; a loop does no harm.
   secure: only those that count for rights. A distribution group gives none,
   and what stands above it is not reached through it */
::method ancestors
  expose anc ancUsn usn
  use strict arg id, secure = .false
  if ancUsn \= usn then do; anc = .directory~new; ancUsn = usn; end
  if anc~hasIndex(secure || id) then return anc[secure || id]
  seen = .directory~new
  todo = self~parents(id)
  primary = ""
  if self~kindOf(id) = "USER" then primary = self~idBySam("Domain Users")
  if self~kindOf(id) = "COMPUTER" then do
    primary = "Domain Computers"; if self~get(id, "isdc") = "TRUE" then primary = "Domain Controllers"
    if self~get(id, "readonly") = "TRUE" then primary = "Read-only Domain Controllers"
    primary = self~idBySam(primary)
  end
  if primary <> "" then todo~append(primary)
  do while todo~items > 0
    g = todo[1]; todo~delete(1)
    if seen~hasIndex(g) then iterate
    if secure then if \self~givesRights(g) then iterate
    seen[g] = 1
    todo~appendAll(self~parents(g))
  end
  anc[secure || id] = seen
  return seen
::method tokenGroups; use strict arg id; return self~ancestors(id, .true)
/* a security group has the top bit in groupType, so the number is below zero */
::method givesRights
  use strict arg g
  t = self~get(g, "groupType"); if t = "" then return .true
  return t < 0 | t >= 2147483648
::method children
  expose directory
  use strict arg id
  suffix = ("," || self~dnOf(id))~lower
  out = .array~new
  do e over directory~allEntries
    if e~dn~lower~right(suffix~length) \== suffix then iterate
    if self~parentId(e~entityId) = id then out~append(e~entityId)
  end
  return out

/* ------------------------------------------------------------ writing */
/* one attribute, with a new stamp made here */
::method store
  expose dcName watcher
  use strict arg id, key, value
  if watcher \== .nil then watcher~noted(id, key, self~get(id, key), value)
  old = self~stampOf(id, key)
  version = 0
  if old <> "" then version = old~word(1)
  self~put(id, key, value, version + 1, self~time, dcName)
/* one attribute, with the stamp given: ours, or a partner's */
::method put
  expose directory facts stamps usn
  use strict arg id, key, value, version, when, origin
  low = key~lower
  usn = usn + 1
  if \stamps~hasIndex(id) then stamps[id] = .directory~new
  if \facts~hasIndex(id) then facts[id] = .directory~new
  stamps[id][low] = version when origin usn
  e = directory~entryById(id)
  r = .nil
  if e \== .nil then select
    when low = "place" then do; self~moveTo(id, value); return; end
    when low~left(7) = "member:" then do
      if value = 1 then r = directory~addGroupMember(id, key~substr(8))
      else r = directory~removeGroupMember(id, key~substr(8))
    end
    when e~kind = "PRINCIPAL", low = "enabled" then do
      state = "DISABLED"; if value = 1 then state = "ACTIVE"
      r = directory~updatePrincipal(id, .nil, .nil, state)
    end
    when e~kind = "PRINCIPAL", low = "samaccountname" then r = directory~updatePrincipal(id, .nil, value)
    when e~kind = "PRINCIPAL", low = "displayname" then r = directory~updatePrincipal(id, value)
    otherwise nop
  end
  if r \== .nil then do
    /* a member that has not arrived yet, or is already gone: keep the fact */
    if \r~ok then facts[id][low] = value
    else if low~left(7) = "member:" then facts[id]~remove(low)
    return
  end
  if value == "" then facts[id]~remove(low)
  else facts[id][low] = value
::method link
  use strict arg groupId, memberId, on
  self~store(groupId, "member:" || memberId, on)

/* a new object; facts are "name value" lines. No rules are checked here */
::method place
  expose directory serial dcName clock kinds
  use strict arg kind, parentId, rdn, lines
  serial = serial + 1
  h = .DirectoryCanonical~hash("virtual-ad-object:" || dcName || ":" || serial || ":" || clock~now || ":" || rdn)~lower
  id = h~substr(1, 8)"-"h~substr(9, 4)"-4"h~substr(14, 3)"-a"h~substr(18, 3)"-"h~substr(21, 12)
  dn = rdn
  if parentId <> "" then dn = rdn || "," || self~dnOf(parentId)
  self~create(id, kind, dn)
  self~store(id, "kind", kind)
  if parentId <> "" then self~store(id, "place", parentId rdn)
  self~store(id, "whenCreated", self~time)
  do line over lines
    parse var line key value
    self~store(id, key, value)
  end
  return id
::method create private
  expose directory kinds facts stamps
  use strict arg id, kind, dn
  name = .LdapDn~parse(dn)~value~rdns[1]~avas[1]~value
  select
    when kind = "USER" then r = directory~createPrincipal(id, dn, "PERSON", "", "")
    when kind = "COMPUTER" then r = directory~createPrincipal(id, dn, "NODE", "", "")
    when kind = "GROUP" then r = directory~createGroup(id, dn, name)
    otherwise r = directory~createResource(id, dn, "AD_" || kind, "virtual-ad://" || id, name)
  end
  if \r~ok then raise syntax 93.900 array("virtual AD: the directory refused" dn":" r~code)
  if kind = "USER" | kind = "COMPUTER" then directory~updatePrincipal(id, .nil, .nil, "DISABLED")
  kinds[id] = kind
  if \facts~hasIndex(id) then facts[id] = .directory~new
  if \stamps~hasIndex(id) then stamps[id] = .directory~new
/* a new address, and everything below goes with it */
::method moveTo private
  expose directory baseDn
  use strict arg id, value
  parse var value parentId rdn
  parentDn = self~dnOf(parentId)
  if parentDn = "" then parentDn = "CN=LostAndFound," || baseDn   /* its OU is gone */
  old = self~dnOf(id)
  new = rdn || "," || parentDn; if parentId = "-" then new = rdn
  if new == old then return
  holder = self~idByDn(new)
  if holder <> "", holder <> id then do
    /* two controllers made the same name: AD marks the loser */
    new = rdn || "\0ACNF:" || id || "," || parentDn
  end
  below = .array~new
  do e over directory~allEntries
    if e~dn~lower~right(old~length + 1) == ("," || old)~lower then below~append(e)
  end
  r = directory~renameEntity(id, new)
  if \r~ok then raise syntax 93.900 array("virtual AD: the directory refused to move" old":" r~code)
  do e over below
    directory~renameEntity(e~entityId, e~dn~left(e~dn~length - old~length) || new)
  end

/* ------------------------------------------------------------ the rules */
::method refuse private
  use strict arg code, detail = ""
  return .DirectoryResult~failure(code, detail)
::method takeRid
  expose ridNext ridEnd
  if ridNext > ridEnd then return 0
  ridNext = ridNext + 1
  return ridNext - 1
::method keyFor
  expose dnsName
  use strict arg password
  return .AdDomain~keyOf(dnsName, password)
::method keyOf class
  use strict arg dnsName, password
  return .DirectoryCanonical~hash("virtual-ad-key:" || dnsName~lower || ":" || password)
/* the last USN at which a password was set here, not learnt from a partner */
::method keyUsn
  expose keyUsn
  if \var("keyUsn") then return 0
  return keyUsn
::method setKey
  expose keyUsn usn
  use strict arg id, password
  was = self~get(id, "key")
  if was <> "", self~kindOf(id) = "USER" then self~store(id, "keyHistory", (was self~get(id, "keyHistory"))~subWord(1, 1024))
  self~store(id, "key", self~keyFor(password))
  self~store(id, "pwdLastSet", self~time)
  keyUsn = usn
/* Which password rules hold for this account: a directory. Ages and spans are
   in seconds, 0 = never; name says whose rules they are */
::method rule
  use strict arg id
  r = .directory~new; p = ""; if id <> "" then p = self~psoOf(id)
  if p = "" then do
    r["name"] = "the domain's own rules"; r["length"] = self~policy("minPwdLength"); r["history"] = self~policy("pwdHistoryLength")
    r["minAge"] = 0 - self~policy("minPwdAge") % 10000000; r["maxAge"] = self~policy("maxPwdDays") * 86400; r["complex"] = self~policy("pwdProperties") // 2 = 1
    r["threshold"] = self~policy("lockoutThreshold"); r["lock"] = self~policy("lockoutMinutes") * 60; r["window"] = 0 - self~policy("lockOutObservationWindow") % 10000000
    return r
  end
  parse value self~psoValues(p) with . length history minAge maxAge complex threshold lock window
  r["name"] = self~nameOf(p); r["length"] = length; r["history"] = history; r["minAge"] = 0 - minAge % 10000000; r["maxAge"] = 0 - maxAge % 10000000
  if maxAge = self~FOREVER then r["maxAge"] = 0
  r["complex"] = complex = "TRUE"; r["threshold"] = threshold; r["lock"] = 0 - lock % 10000000; r["window"] = 0 - window % 10000000
  if lock = self~FOREVER then r["lock"] = 0
  return r
::constant FOREVER "-9223372036854775808"
::method psoValues private
  use strict arg p
  v = ""; do k over .AdSchema~ofPso~makeArray(" "); v = v self~get(p, k); end
  return v~strip
::method psos private; return self~ofKind("PSO")
/* the living of one kind */
::method ofKind
  expose kinds
  use strict arg kind
  out = .array~new
  do p over kinds~allIndexes~sort; if kinds[p] = kind, self~exists(p) then out~append(p); end
  return out
/* the sites that a site link joins */
::method joinedBy
  use strict arg link
  out = .array~new
  do k over self~factNames(link)
    if k~left(3) = "at:" then if self~get(link, k) = 1, self~exists(k~substr(4)) then out~append(k~substr(4))
  end
  return out
/* the one password settings object that counts for a person, or "". One that
   is linked to the person beats all that come by groups. Of several the lowest
   precedence wins, then the lowest GUID. Only global security groups count */
::method psoOf
  use strict arg id
  if self~kindOf(id) <> "USER" then return ""
  all = self~psos; if all~items = 0 then return ""
  do way = 1 to 2
    rows = .array~new
    if way = 1 then who = .array~of(id)
    else do
      who = .array~new
      do g over self~tokenGroups(id)~allIndexes; if self~scopeOf(g) = "Global" then who~append(g); end
    end
    do p over all; do w over who
      if self~get(p, "applies:" || w) = 1 then rows~append(right(self~get(p, "msds-passwordsettingsprecedence"), 12) p)
    end; end
    if rows~items > 0 then return rows~sort[1]~word(2)
  end
  return ""
/* to whom is it linked? */
::method subjects
  use strict arg p
  out = .array~new
  do k over self~factNames(p)
    if k~left(8) = "applies:" then if self~get(p, k) = 1, self~exists(k~substr(9)) then out~append(k~substr(9))
  end
  return out
/* A person changes the own password. The old one is proved as at a sign-on.
   Answers OK, a code of check, or AGE, WEAK, HISTORY */
::method change
  use strict arg id, proof, stamp, password
  code = self~check(id, proof, stamp)
  if wordpos(code, "OK 532 773") = 0 then return code
  r = self~rule(id); set = self~get(id, "pwdLastSet")
  if self~time - set < r["minAge"] then return "AGE"
  if \self~passwordFits(id, password, self~get(id, "samaccountname")) then return "WEAK"
  if r["history"] > 0 then if wordpos(self~keyFor(password), (self~get(id, "key") self~get(id, "keyHistory"))~subWord(1, r["history"])) > 0 then return "HISTORY"
  self~setKey(id, password)
  return "OK"
::method passwordFits
  use strict arg id, password, sam
  r = self~rule(id)
  if password~length < r["length"] then return .false
  if \r["complex"] then return .true
  if sam~length > 2, password~lower~pos(sam~lower) > 0 then return .false
  sets = 0
  if password~verify(xrange("a", "z"), "M") > 0 then sets = sets + 1
  if password~verify(xrange("A", "Z"), "M") > 0 then sets = sets + 1
  if password~verify(xrange("0", "9"), "M") > 0 then sets = sets + 1
  if password~verify(xrange("a", "z") || xrange("A", "Z") || xrange("0", "9")) > 0 then sets = sets + 1
  return sets >= 3
/* a new user, computer, group, OU or container; attrs is a directory of
   lower-case LDAP names. Answers the id */
::method add
  use strict arg kind, parentDn, name, attrs
  parent = self~idByDn(parentDn)
  if parent = "" then return self~refuse("LDAP_NO_SUCH_OBJECT", parentDn)
  if wordpos(self~kindOf(parent), "DOMAIN OU CONTAINER") = 0 then return self~refuse("AD_NAMING_VIOLATION", parentDn)
  prefix = "CN="; if kind = "OU" then prefix = "OU="
  rdn = prefix || .LdapDn~escapeValue(name)
  if self~idByDn(rdn || "," || self~dnOf(parent)) <> "" then return self~refuse("LDAP_ALREADY_EXISTS", rdn || "," || self~dnOf(parent))
  account = wordpos(kind, "USER COMPUTER GROUP") > 0
  password = ""; uac = ""
  if account then do
    sam = attrs~at("samaccountname")
    if sam == .nil then sam = name
    if kind = "COMPUTER", sam~right(1) <> "$" then sam = sam || "$"
    if kind = "USER", sam~length > 20 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", "sAMAccountName is longer than 20")
    if sam~verify('"/\[]:;|=,+*?<>', "M") > 0 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", "sAMAccountName has a character that is not allowed")
    if self~idBySam(sam) <> "" then return self~refuse("AD_ACCOUNT_EXISTS", sam)
    if attrs~hasIndex("userprincipalname") then if self~upnTaken(attrs["userprincipalname"], "") then return self~refuse("AD_UPN_NOT_UNIQUE", attrs["userprincipalname"])
    if attrs~hasIndex("unicodepwd") then do
      password = attrs["unicodepwd"]
      if \self~passwordFits("", password, sam) then return self~refuse("AD_PASSWORD_RESTRICTION", sam)
    end
    if attrs~hasIndex("useraccountcontrol") then uac = attrs["useraccountcontrol"]
    if kind = "USER", uac <> "", password = "" then if uac % 2 // 2 = 0 then return self~refuse("AD_PASSWORD_RESTRICTION", "an enabled account needs a password")
    rid = self~takeRid
    if rid = 0 then return self~refuse("AD_RID_POOL_EXHAUSTED", sam)
  end
  do key over attrs~allIndexes
    if wordpos(key, "samaccountname unicodepwd useraccountcontrol member objectclass cn ou name protected managed") > 0 then iterate
    if \.AdSchema~writes(key) then return self~refuse("LDAP_UNDEFINED_ATTRIBUTE_TYPE", key)
    if \self~hasPlaceFor(kind, key) then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", key)
  end
  if attrs~hasIndex("serviceprincipalname") then do s over attrs["serviceprincipalname"]~makeArray("0a"x)
    if s~pos("/") < 2 | s~words <> 1 | s~right(1) = "/" then return self~refuse("LDAP_CONSTRAINT_VIOLATION", s)
    do o over self~ownersOf(s); if \self~get(o, "samaccountname")~caselessEquals(sam) then return self~refuse("AD_SPN_NOT_UNIQUE", s); end
  end
  if kind = "PSO" then do
    if self~dnOf(parent) <> "CN=Password Settings Container,CN=System," || self~dnOf(self~top) then return self~refuse("AD_NAMING_VIOLATION", parentDn)
    v = ""
    do k over .AdSchema~ofPso~lower~makeArray(" ")
      if \attrs~hasIndex(k) then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", "needs" k)
      v = v attrs[k]
    end
    why = self~psoWrong(v~strip); if why <> "" then return self~refuse("LDAP_CONSTRAINT_VIOLATION", why)
  end
  linked = .array~new; managed = attrs~hasIndex("managed")
  if managed then do
    if self~kdsKey = "" then return self~refuse("AD_NO_KDS_KEY", name)
    if sam~length > 16 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", "sAMAccountName is longer than 15 and the $")
    if \attrs~hasIndex("msds-managedpasswordinterval") then attrs["msds-managedpasswordinterval"] = 30
    n = attrs["msds-managedpasswordinterval"]; if \n~datatype("W") then return self~refuse("LDAP_INVALID_ATTRIBUTE_SYNTAX", n)
    if n < 1 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", "msDS-ManagedPasswordInterval")
    if attrs~hasIndex("msds-groupmsamembership") then do
      do x over attrs["msds-groupmsamembership"]~makeArray("0a"x); if wordpos(self~kindOf(self~idByDn(x)), "USER COMPUTER GROUP") = 0 then return self~refuse("LDAP_NO_SUCH_MEMBER", x); end
      linked~append("msds-groupmsamembership")
    end
  end
  else if attrs~hasIndex("msds-managedpasswordinterval") | attrs~hasIndex("msds-groupmsamembership") then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", "only a managed account has that")
  if wordpos(kind, "SITE SUBNET SITELINK") > 0 then do
    if \self~dnOf(parent)~caselessEquals(.AdSites~homeOf(kind, self~configBase)) then return self~refuse("AD_NAMING_VIOLATION", parentDn)
    if kind = "SITE", \.AdSites~nameFits(name) then return self~refuse("AD_BAD_NAME", name)
    if kind = "SUBNET", \.AdSites~subnetFits(name) then return self~refuse("AD_BAD_NAME", name)
    if kind = "SITELINK" then do
      if \attrs~hasIndex("cost") then attrs["cost"] = 100
      if \attrs~hasIndex("replinterval") then attrs["replinterval"] = 180
      if \attrs~hasIndex("sitelist") then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", "needs siteList")
    end
    /* what a modify would refuse is refused here too, before anything stands */
    do k over .array~of("siteobject", "sitelist", "cost", "replinterval", "options")
      if \attrs~hasIndex(k) then iterate
      why = self~siteValue(kind, k, attrs[k]~makeArray("0a"x)); if why <> "" then return self~refuse(why, attrs[k])
      linked~append(k)
    end
  end
  id = self~place(kind, parent, rdn, .array~new)
  if managed then do; self~store(id, "managed", "TRUE"); self~store(id, "kdsid", self~kdsKey); end
  do k over linked; ignore = self~modifyOne(id, k, "REPLACE", attrs[k]~makeArray("0a"x), .true); end
  if kind = "GPO" then do; self~store(id, "gpacl:au", "GpoApply"); self~store(id, "flags", 0); self~store(id, "versionNumber", 0); end
  if account then do
    self~store(id, "sAMAccountName", sam); self~store(id, "rid", rid)
    if kind = "GROUP", \attrs~hasIndex("grouptype") then self~store(id, "groupType", "-2147483646")
  end
  if attrs~hasIndex("protected") then self~store(id, "protected", attrs["protected"])
  do key over attrs~allIndexes~sort
    if wordpos(key, "samaccountname unicodepwd useraccountcontrol member objectclass cn ou name protected managed") > 0 | linked~hasItem(key) then iterate
    self~store(id, key, attrs[key])
  end
  if password <> "" then self~setKey(id, password)
  if kind = "COMPUTER" then self~store(id, "enabled", "1")
  if managed then self~renewOne(id)
  if uac <> "" then self~setControl(id, uac)
  return .DirectoryResult~success(id)
/* some attributes belong to some kinds of object only */
::method hasPlaceFor private
  use strict arg kind, key
  if key = "gplink" & kind = "SITE" then return .true
  if wordpos(key, "gplink gpoptions") > 0 then return kind = "DOMAIN" | kind = "OU"
  if wordpos(key, "flags versionnumber") > 0 then return kind = "GPO"
  if wordpos(key, "lockoutthreshold lockoutduration maxpwdage minpwdlength minpwdage pwdhistorylength pwdproperties lockoutobservationwindow") > 0 then return kind = "DOMAIN"
  if key = "siteobject" then return kind = "SUBNET"
  if key = "mslaps-passwordexpirationtime" then return kind = "COMPUTER" & self~lapsOn
  if wordpos(key, "msds-revealondemandgroup msds-neverrevealgroup") > 0 then return kind = "COMPUTER"
  if wordpos(key, "sitelist cost replinterval options") > 0 then return kind = "SITELINK"
  if key = "msds-psoappliesto" | wordpos(key, .AdSchema~ofPso~lower) > 0 then return kind = "PSO"
  return .true
/* do the nine values of a password settings object go together? "" = yes */
::method psoWrong private
  use strict arg v
  parse var v rank length history minAge maxAge complex threshold lock window
  do n over .array~of(rank, length, history, minAge, maxAge, threshold, lock, window); if \n~datatype("W") then return "a number is not a number"; end
  if rank < 1 then return "the precedence is 1 or more"
  if length < 0 | length > 255 then return "the length is 0 to 255"
  if history < 0 | history > 1024 then return "the history is 0 to 1024"
  if threshold < 0 | threshold > 65535 then return "the lockout threshold is 0 to 65535"
  if complex <> "TRUE" & complex <> "FALSE" then return "complexity is TRUE or FALSE"
  if max(minAge, maxAge, lock, window) > 0 then return "a span is not above zero"
  if maxAge <> self~FOREVER, maxAge >= minAge then return "the greatest age must be above the least"
  if lock <> self~FOREVER, lock <> 0, lock > window then return "the lockout lasts at least as long as its window"
  return ""
/* may a subnet or a site link have this? "" = yes, or the code of the refusal */
::method siteValue private
  use strict arg kind, key, values
  if \self~hasPlaceFor(kind, key) then return "LDAP_OBJECT_CLASS_VIOLATION"
  if key = "siteobject" | key = "sitelist" then do
    do dn over values; if self~kindOf(self~idByDn(dn)) <> "SITE" then return "LDAP_NO_SUCH_MEMBER"; end
    return ""
  end
  if values~items = 0 then return ""
  v = values[1]; if \v~datatype("W") then return "LDAP_INVALID_ATTRIBUTE_SYNTAX"
  parse value word("1-99999 15-10080 0-7", wordpos(key, "cost replinterval options")) with low "-" high
  if v < low | v > high then return "LDAP_CONSTRAINT_VIOLATION"
  return ""
::method upnTaken private
  expose directory
  use strict arg upn, butId
  do e over directory~entriesOfKind("PRINCIPAL")
    if e~entityId <> butId, self~get(e~entityId, "userprincipalname")~caselessEquals(upn) then return .true
  end
  return .false
::method setControl private
  use strict arg id, uac
  on = 1; if uac % 2 // 2 = 1 then on = 0
  if self~get(id, "enabled") <> on then self~store(id, "enabled", on)
  never = ""; if uac % 65536 // 2 = 1 then never = "TRUE"
  if self~get(id, "neverExpires") <> never then self~store(id, "neverExpires", never)
  do i = 1 to 3
    k = self~BITS~word(i * 2); v = ""; if uac % self~BITS~word(i * 2 - 1) // 2 = 1 then v = "TRUE"
    if k = "trustedfordelegation", self~get(id, "readonly") = "TRUE" | self~get(id, "isdc") = "TRUE" then iterate
    if self~get(id, k) <> v then self~store(id, k, v)
  end
::constant BITS "524288 trustedfordelegation 16777216 trustedtoauth 1048576 notdelegated"
/* does this number trust the account with more than it has now? */
::method wouldTrust
  use strict arg id, uac
  if \uac~datatype("W") then return .false; now = 0; if id <> "" then now = self~control(id)
  /* 8192 and 67108864 are what a controller and a read-only one have */
  do bit over .array~of(524288, 16777216, 8192, 67108864); if uac % bit // 2 > now % bit // 2 then return .true; end
  return .false
::method control
  use strict arg id
  kind = self~kindOf(id)
  v = 512
  if kind = "COMPUTER" then do
    v = 4096
    if self~get(id, "isdc") = "TRUE" then v = .AdSchema~SERVER_TRUST
    if self~get(id, "readonly") = "TRUE" then v = .AdSchema~PARTIAL_SECRETS
  end
  if self~get(id, "enabled") <> 1 then v = v + 2
  if self~get(id, "neverExpires") = "TRUE" then v = v + 65536
  do i = 1 to 3; b = self~BITS~word(i * 2 - 1); if self~get(id, self~BITS~word(i * 2)) = "TRUE", v % b // 2 = 0 then v = v + b; end
  return v
/* may this one be in that group? by the scopes in groupType */
::method scopeOf
  use strict arg id
  t = self~get(id, "groupType"); if t = "" then return "foreign"
  if t < 0 then t = t + 4294967296
  if t % 8 // 2 = 1 then return "Universal"
  if t % 4 // 2 = 1 then return "DomainLocal"
  return "Global"
::method nestingFits
  use strict arg groupId, memberId, outer = (self~scopeOf(groupId)), inner = (self~scopeOf(memberId))
  if self~kindOf(memberId) = "FSP" then do
    if outer = "DomainLocal" then return .true
    return outer = "Universal" & self~get(memberId, "away") <> "" & self~get(memberId, "scope") <> "DomainLocal"
  end
  if self~kindOf(memberId) <> "GROUP" then return .true
  if outer = "Global" then return inner = "Global"
  if outer = "Universal" then return inner <> "DomainLocal"
  return .true

/* may this group become one of that type? "" = yes. Every member and every
   group above it must still fit; and from Global to DomainLocal, or back, the
   way goes through Universal */
::method groupTypeWrong private
  use strict arg id, value
  if \value~datatype("W") then return "LDAP_INVALID_ATTRIBUTE_SYNTAX" value
  v = value; if v < 0 then v = v + 4294967296
  rest = v; if rest >= 2147483648 then rest = rest - 2147483648
  if v < 0 | wordpos(rest, "2 4 8") = 0 then return "LDAP_UNWILLING_TO_PERFORM the specified group type is invalid"
  if self~get(id, "iscriticalsystemobject") = "TRUE" then return "AD_CRITICAL_OBJECT" self~nameOf(id)
  old = self~scopeOf(id); new = word("Global DomainLocal Universal", wordpos(rest, "2 4 8")); if new = old then return ""
  if old <> "Universal", new <> "Universal" then return "LDAP_UNWILLING_TO_PERFORM from" old "to" new "it goes by way of Universal"
  do m over self~members(id); if \self~nestingFits(id, m, new) then return "AD_GROUP_NESTING" new "group cannot hold" self~nameOf(m); end
  do g over self~parents(id); if \self~nestingFits(g, id, , new) then return "AD_GROUP_NESTING" self~scopeOf(g) "group cannot hold a" new "group"; end
  return ""

/* service principal names: under which account does a service run? One
   attribute with many values, and it travels as one: who wrote last, wins */
::method spnsOf
  use strict arg id
  v = self~get(id, "serviceprincipalname"); if v = "" then return .array~new
  return v~makeArray("0a"x)
::method holdersOf
  expose directory
  use strict arg spn
  out = .array~new; low = "0a"x || spn~lower || "0a"x
  do e over directory~entriesOfKind("PRINCIPAL")
    v = self~get(e~entityId, "serviceprincipalname"); if v = "" then iterate
    if ("0a"x || v~lower || "0a"x)~pos(low) > 0 then out~append(e~entityId)
  end
  return out
/* Whose is this service name? Who holds it, and the computer that it means:
   HOST/NAME belongs to NAME without being written anywhere, and so do the names
   under which a controller is asked */
::method ownersOf
  use strict arg spn
  out = self~holdersOf(spn); parse lower var spn kind "/" at; parse var at at "/" .; parse var at at ":" .; parse var at name "." rest
  if rest <> "" & rest <> self~dnsName~lower then return out
  id = self~idBySam(name"$"); if id = "" then return out
  if kind = "host" | (self~get(id, "isdc") = "TRUE" & wordpos(kind, "ldap gc dns kerberos cifs") > 0) then if \out~hasItem(id) then out~append(id)
  return out
/* Managed service accounts. Such an account is a computer with the fact managed.
   Nobody types its password. Every controller works it out from the key of the
   domain, the account, and how many intervals have gone by; so all come to the
   same one without asking each other. kds:ID holds "secret from made" */
::method addKdsKey
  use strict arg from
  made = self~time; secret = .DirectoryCanonical~hash("kds:" || self~domainSid || ":" || self~dcName || ":" || made || ":" || self~factNames(self~top)~items)
  guid = secret~left(8)"-"secret~substr(9, 4)"-"secret~substr(13, 4)"-"secret~substr(17, 4)"-"secret~substr(21, 12)
  self~store(self~top, "kds:"guid, secret from made); return guid
::method kdsKeys
  out = .array~new; do k over self~factNames(self~top); if k~left(4)~lower = "kds:" then out~append(k~substr(5) self~get(self~top, k)~subWord(2)); end
  return out
/* the newest key that counts already, or "" */
::method kdsKey private
  best = ""; at = -1
  do k over self~kdsKeys; if k~word(2) <= self~time, k~word(2) > at then do; best = k~word(1); at = k~word(2); end; end
  return best
::method renewOne private
  use strict arg id
  n = (self~time - self~get(id, "whenCreated")) % (self~get(id, "msds-managedpasswordinterval") * 86400)
  if self~get(id, "epoch") = n then return
  self~setKey(id, self~managedSecret(id, n)); self~store(id, "epoch", n)
/* a read-only controller: is the password that it has of a managed account one of an interval that is over? */
::method isStale
  use strict arg id
  if self~get(id, "managed") <> "TRUE" | self~get(id, "key") = "" then return .false
  made = self~get(id, "whenCreated"); span = self~get(id, "msds-managedpasswordinterval") * 86400
  return self~stampOf(id, "key")~word(2) < made + (self~time - made) % span * span
::method managedSecret private
  use strict arg id, n
  return .DirectoryCanonical~hash(self~get(self~top, "kds:" || self~get(id, "kdsid"))~word(1) || ":" || id || ":" || n)
::method renewManaged
  if self~readOnly then return
  if self~kdsKeys~items = 0 then return
  do id over self~ofKind("COMPUTER"); if self~get(id, "managed") = "TRUE" then self~renewOne(id); end
/* "OK key until old" for one of body, old: the password before this one, or "-", the ticket of a machine, or why not */
::method managedKeyFor
  use strict arg body, name
  id = self~idBySam(name); if id = "" then return "NAME"
  if self~get(id, "managed") <> "TRUE" then return "NAME"
  yes = .false; who = body~word(1) body~subWord(4)~translate(" ", ",")
  do s over self~get(id, "msds-groupmsamembership")~makeArray("0a"x); if s <> "", wordpos(s, who) > 0 then yes = .true; end
  if \yes then return "ACCESS"
  if self~get(id, "enabled") <> 1 then return "533"
  span = self~get(id, "msds-managedpasswordinterval") * 86400; n = self~get(id, "epoch"); old = "-"; if n > 0 then old = self~keyFor(self~managedSecret(id, n - 1))
  return "OK" self~get(id, "key") (self~get(id, "whenCreated") + (n + 1) * span) old
/* a computer may give itself names of its own host, and no others */
::method ownName
  use strict arg body, id, names
  if body~word(1) <> id | self~kindOf(id) <> "COMPUTER" | names~items = 0 then return .false
  host = self~get(id, "samaccountname")~strip("T", "$")~lower
  do s over names
    parse lower var s "/" at ":" .
    if at <> host, at <> host || "." || self~dnsName then return .false
  end
  return .true

/* LDAP modify: all of it or none of it. mods holds LdapModification */
::method modify
  use strict arg id, mods
  if self~kindOf(id) = "PSO" then do
    v = .directory~new; do k over .AdSchema~ofPso~lower~makeArray(" "); v[k] = self~get(id, k); end
    do m over mods; k = m~attributeName~lower; if v~hasIndex(k) then do; v[k] = "?"; if m~values~items = 1 then v[k] = m~values[1]; end; end
    t = ""; do k over .AdSchema~ofPso~lower~makeArray(" "); t = t v[k]; end
    why = self~psoWrong(t~strip); if why <> "" then return self~refuse("LDAP_CONSTRAINT_VIOLATION", why)
  end
  do pass = 1 to 2
    do m over mods
      r = self~modifyOne(id, m~attributeName~lower, m~operation, m~values, pass = 2)
      if \r~ok then return r
    end
  end
  return .DirectoryResult~success(id)
::method modifyOne private
  use strict arg id, key, op, values, doIt
  kind = self~kindOf(id)
  value = ""; if values~items > 0 then value = values[1]
  many = wordpos(key, "serviceprincipalname msds-allowedtodelegateto msds-allowedtoactonbehalfofotheridentity msds-groupmsamembership member msds-psoappliesto sitelist ntsecuritydescriptor msds-revealondemandgroup msds-neverrevealgroup") > 0
  if op = "DELETE" & key <> "member" then value = ""
  if \.AdSchema~writes(key), key <> "protected", key <> "ntsecuritydescriptor" then return self~refuse("LDAP_UNDEFINED_ATTRIBUTE_TYPE", key)
  if \self~hasPlaceFor(kind, key) then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", key)
  if \many, values~items > 1 then return self~refuse("LDAP_SINGLE_VALUE_ATTRIBUTE", key)
  select
    when key = "member" then do
      if kind <> "GROUP" then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", "member")
      wanted = .array~new
      do dn over values
        /* somebody of a domain that we trust: <SID=S-1-...;CORP\ann> */
        if dn~left(5) = "<SID=" then do
          parse var dn "=" sid ";" label ">"
          if self~trustOfSid(sid) = "" then return self~refuse("LDAP_NO_SUCH_MEMBER", dn)
          m = self~guestBySid(sid)
          if m = "" then do
            within = self~forestSid(sid); parse var label label ";" itsScope ";" itsClass ";" hexDn
            if within, itsScope = "DomainLocal" then return self~refuse("AD_GROUP_NESTING", "a domain local group means nothing in another domain")
            if self~scopeOf(id) = "Global" | (self~scopeOf(id) = "Universal" & \within) then return self~refuse("AD_GROUP_NESTING", self~scopeOf(id) "group cannot hold somebody of another domain")
            if \doIt then iterate
            if within then m = self~placeAway(sid, label, itsScope, itsClass, x2c(hexDn))
            else m = self~place("FSP", self~idByDn("CN=ForeignSecurityPrincipals," || self~dnOf(self~top)), "CN=" || sid, .array~of("sid" sid, "label" label))
          end
        end
        else m = self~idByDn(dn)
        if m = "" then do k over self~members(id); if self~get(k, "away")~caselessEquals(dn) then m = k; end
        if m = "" then return self~refuse("LDAP_NO_SUCH_MEMBER", dn)
        if wordpos(self~kindOf(m), "USER COMPUTER GROUP FSP") = 0 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", dn)
        has = self~get(id, "member:" || m)
        if op = "ADD" then if has = 1 then if \doIt then return self~refuse("AD_MEMBER_IN_GROUP", dn)
        if op = "DELETE" then if has <> 1 then if \doIt then return self~refuse("AD_MEMBER_NOT_IN_GROUP", dn)
        if op <> "DELETE" then if \self~nestingFits(id, m) then return self~refuse("AD_GROUP_NESTING", self~scopeOf(id) "group cannot hold a" self~scopeOf(m) "group")
        wanted~append(m)
      end
      if \doIt then return .DirectoryResult~success(id)
      if op = "REPLACE" | (op = "DELETE" & values~items = 0) then do m over self~members(id)
        if \wanted~hasItem(m) then self~link(id, m, "0")
      end
      do m over wanted
        on = 1; if op = "DELETE" then on = 0
        if self~get(id, "member:" || m) <> on then self~link(id, m, on)
      end
    end
    when key = "grouptype" then do
      if kind <> "GROUP" then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", key)
      why = self~groupTypeWrong(id, value); if why <> "" then return self~refuse(why~word(1), why~subWord(2))
      if doIt then self~store(id, "groupType", value)
    end
    when key = "serviceprincipalname" then do
      now = self~spnsOf(id); if op = "REPLACE" | (op = "DELETE" & values~items = 0) then now = .array~new
      do s over values
        if s~pos("/") < 2 | s~words <> 1 | s~right(1) = "/" then return self~refuse("LDAP_CONSTRAINT_VIOLATION", s)
        at = 0; do i = 1 to now~items; if now[i]~caselessEquals(s) then at = i; end
        if op = "DELETE" then do; if at = 0 then do; if \doIt then return self~refuse("LDAP_NO_SUCH_ATTRIBUTE", s); end; else now~delete(at); iterate; end
        if at > 0 then do; if op = "ADD", \doIt then return self~refuse("LDAP_ATTRIBUTE_OR_VALUE_EXISTS", s); iterate; end
        /* a controller of today looks whether another account has it. Two
           controllers that have not talked yet cannot know */
        do o over self~ownersOf(s); if o <> id then return self~refuse("AD_SPN_NOT_UNIQUE", s); end
        now~append(s)
      end
      if doIt then self~store(id, key, now~makeString("L", "0a"x))
    end
    when key = "msds-managedpasswordinterval" then return self~refuse("LDAP_CONSTRAINT_VIOLATION", "it is fixed when the account is made")
    when key = "msds-groupmsamembership", self~get(id, "managed") <> "TRUE" then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", key)
    when key = "unicodepwd", self~get(id, "managed") = "TRUE" then return self~refuse("LDAP_UNWILLING_TO_PERFORM", "the domain makes this password")
    when wordpos(key, "msds-allowedtodelegateto msds-allowedtoactonbehalfofotheridentity msds-groupmsamembership") > 0 then do
      now = .array~new; if op <> "REPLACE", \(op = "DELETE" & values~items = 0) then if self~get(id, key) <> "" then now = self~get(id, key)~makeArray("0a"x)
      do s over values
        if key <> "msds-allowedtodelegateto" then do; s = self~idByDn(s); if wordpos(self~kindOf(s), "USER COMPUTER GROUP") = 0 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", key); end
        else if s~pos("/") < 2 | s~words <> 1 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", s)
        at = 0; do i = 1 to now~items; if now[i]~caselessEquals(s) then at = i; end
        if op = "DELETE" then do; if at > 0 then now~delete(at); else if \doIt then return self~refuse("LDAP_NO_SUCH_ATTRIBUTE", key); end
        else if at = 0 then now~append(s)
      end
      if doIt then self~store(id, key, now~makeString("L", "0a"x))
    end
    when key = "msds-psoappliesto" then do
      wanted = .array~new
      do dn over values
        m = self~idByDn(dn)
        if m = "" then return self~refuse("LDAP_NO_SUCH_MEMBER", dn)
        if wordpos(self~kindOf(m), "USER GROUP") = 0 then return self~refuse("AD_PSO_SUBJECT", dn)
        wanted~append(m)
      end
      if \doIt then return .DirectoryResult~success(id)
      if op = "REPLACE" | (op = "DELETE" & values~items = 0) then do m over self~subjects(id)
        if \wanted~hasItem(m) then self~store(id, "applies:" || m, 0)
      end
      on = 1; if op = "DELETE" then on = 0
      do m over wanted; if (self~get(id, "applies:" || m) = 1) <> on then self~store(id, "applies:" || m, on); end
    end
    when key = "msds-revealondemandgroup" | key = "msds-neverrevealgroup" then do
      if self~get(id, "readonly") <> "TRUE" then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", key)
      head = "allow"; if key = "msds-neverrevealgroup" then head = "deny"
      wanted = .array~new; now = self~listed(id, head)
      do dn over values
        m = self~idByDn(dn); if m = "" then return self~refuse("LDAP_NO_SUCH_MEMBER", dn)
        if wordpos(self~kindOf(m), "USER COMPUTER GROUP") = 0 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", dn)
        if op = "DELETE", \now~hasItem(m), \doIt then return self~refuse("LDAP_NO_SUCH_ATTRIBUTE", dn)
        wanted~append(m)
      end
      if \doIt then return .DirectoryResult~success(id)
      if op = "REPLACE" | (op = "DELETE" & values~items = 0) then do m over now
        if \wanted~hasItem(m) then self~store(id, head":"m, 0)
      end
      on = 1; if op = "DELETE" then on = 0
      do m over wanted; if (self~get(id, head":"m) = 1) <> on then self~store(id, head":"m, on); end
    end
    when wordpos(key, "siteobject sitelist cost replinterval options") > 0 then do
      why = self~siteValue(kind, key, values); if why <> "" then return self~refuse(why, value)
      ids = .array~new; if key~left(4) = "site" then do dn over values; ids~append(self~idByDn(dn)); end
      if key = "sitelist" then do
        now = self~joinedBy(id); left = .set~new
        if op = "ADD" | (op = "DELETE" & ids~items > 0) then left~putAll(now)
        do s over ids; if op = "DELETE" then left~remove(s); else left~put(s); end
        if left~items = 0 then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", "a site link needs a site")
        if \doIt then return .DirectoryResult~success(id)
        do s over now; if \left~hasIndex(s) then self~store(id, "at:" || s, 0); end
        do s over left; if \now~hasItem(s) then self~store(id, "at:" || s, 1); end
        return .DirectoryResult~success(id)
      end
      if \doIt then return .DirectoryResult~success(id)
      if key = "siteobject" then do; to = ""; if ids~items > 0, op <> "DELETE" then to = ids[1]; self~store(id, "inSite", to); end
      else self~store(id, key, value)
    end
    when key = "ntsecuritydescriptor" then do
      if doIt then do v over values; r = self~grant(id, v); if \r~ok then return r; end
    end
    when key = "admincount" then do
      if value <> "", value <> 0, value <> 1 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", key)
      if doIt then self~store(id, key, value)
    end
    when key = "useraccountcontrol" then do
      if \value~datatype("W") then return self~refuse("LDAP_INVALID_ATTRIBUTE_SYNTAX", value)
      if kind = "USER", value % 2 // 2 = 0, self~get(id, "key") = "" then return self~refuse("AD_PASSWORD_RESTRICTION", "an enabled account needs a password")
      if doIt then self~setControl(id, value)
    end
    when key = "unicodepwd" then do
      if \self~passwordFits(id, value, self~get(id, "samaccountname")) then return self~refuse("AD_PASSWORD_RESTRICTION", self~nameOf(id))
      if doIt then self~setKey(id, value)
    end
    when key = "pwdlastset" then do
      if value <> 0 & value <> -1 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", "pwdLastSet takes 0 or -1")
      if doIt then do
        if value = 0 then self~store(id, "pwdLastSet", 0)
        else self~store(id, "pwdLastSet", self~time)
      end
    end
    when key = "lockouttime" then do
      if value <> 0 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", "lockoutTime takes 0")
      if doIt then do; self~store(id, "lockedAt", ""); self~store(id, "badCount", 0); end
    end
    when key = "samaccountname" then do
      other = self~idBySam(value)
      if value = "" | (other <> "" & other <> id) then return self~refuse("AD_ACCOUNT_EXISTS", value)
      if doIt then self~store(id, key, value)
    end
    when key = "userprincipalname" then do
      if value <> "" then if self~upnTaken(value, id) then return self~refuse("AD_UPN_NOT_UNIQUE", value)
      if doIt then self~store(id, key, value)
    end
    when key = "msds-logontimesyncinterval" then do
      if kind <> "DOMAIN" then return self~refuse("LDAP_OBJECT_CLASS_VIOLATION", key)
      if value <> "" then do
        if \value~datatype("W") then return self~refuse("LDAP_INVALID_ATTRIBUTE_SYNTAX", value)
        if value < 0 | value > 100000 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", key)
      end
      if doIt then self~store(id, key, value)
    end
    when wordpos(key, "minpwdage lockoutobservationwindow") > 0 then do
      if \value~datatype("W") then return self~refuse("LDAP_INVALID_ATTRIBUTE_SYNTAX", value)
      if value > 0 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", key)
      if doIt then self~store(id, key, value)
    end
    when wordpos(key, "lockoutthreshold minpwdlength pwdhistorylength pwdproperties") > 0 then do
      if \value~datatype("W") then return self~refuse("LDAP_INVALID_ATTRIBUTE_SYNTAX", value)
      if value < 0 | value > 999 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", key)
      if doIt then self~store(id, key, value)
    end
    when wordpos(key, "maxpwdage lockoutduration") > 0 then do     /* AD: a span below zero, in 100 ns */
      if \value~datatype("W") then return self~refuse("LDAP_INVALID_ATTRIBUTE_SYNTAX", value)
      if value > 0 then return self~refuse("LDAP_CONSTRAINT_VIOLATION", key)
      if key = "maxpwdage", doIt then self~store(id, "maxPwdDays", 0 - value % 864000000000)
      if key = "lockoutduration", doIt then self~store(id, "lockoutMinutes", 0 - value % 600000000)
    end
    when key = "accountexpires" then do
      if \value~datatype("W") then return self~refuse("LDAP_INVALID_ATTRIBUTE_SYNTAX", value)
      if doIt then self~store(id, key, value)
    end
    otherwise if doIt then self~store(id, key, value)
  end
  return .DirectoryResult~success(id)
::method move
  use strict arg id, newRdn, newParentDn
  if self~kindOf(id) = "DOMAIN" | self~get(id, "iscriticalsystemobject") = "TRUE" & self~parentId(id) <> self~idByDn(newParentDn) then return self~refuse("AD_CRITICAL_OBJECT", self~dnOf(id))
  parent = self~idByDn(newParentDn)
  if parent = "" then return self~refuse("LDAP_NO_SUCH_OBJECT", newParentDn)
  if self~get(id, "protected") = "TRUE", parent <> self~parentId(id) then return self~refuse("AD_ACCESS_DENIED", "protected from accidental deletion")
  if wordpos(self~kindOf(parent), "DOMAIN OU CONTAINER") = 0 then return self~refuse("AD_NAMING_VIOLATION", newParentDn)
  if (","self~dnOf(parent))~lower~right(self~dnOf(id)~length + 1) == (","self~dnOf(id))~lower then return self~refuse("AD_NAMING_VIOLATION", "an object cannot move below itself")
  rdn = .AdDomain~rdnOf(newRdn)
  other = self~idByDn(rdn || "," || self~dnOf(parent))
  if other <> "", other <> id then return self~refuse("LDAP_ALREADY_EXISTS", self~dnOf(other))
  self~store(id, "place", parent rdn)
  return .DirectoryResult~success(id)
::method delete
  use strict arg id
  if \self~exists(id) then return self~refuse("LDAP_NO_SUCH_OBJECT", id)
  if self~kindOf(id) = "DOMAIN" | self~get(id, "iscriticalsystemobject") = "TRUE" then return self~refuse("AD_CRITICAL_OBJECT", self~dnOf(id))
  if self~get(id, "protected") = "TRUE" then return self~refuse("AD_ACCESS_DENIED", "protected from accidental deletion")
  /* a site holds its controllers */
  if self~kindOf(id) = "SITE" then if self~serversIn(id) then return self~refuse("AD_NOT_ALLOWED_ON_NON_LEAF", self~dnOf(id))
  if self~children(id)~items > 0 then return self~refuse("AD_NOT_ALLOWED_ON_NON_LEAF", self~dnOf(id))
  if self~binOn then self~store(id, "binned", "TRUE")
  self~store(id, "tombstone", self~dnOf(id))
  self~bury(id)
  return .DirectoryResult~success(id)
/* the entity leaves the directory; its stamps stay, so that the deletion
   can be told to the partners. With the Recycle Bin on it keeps all that it
   had, and its groups keep its place. Without, a shell is left: the name, the
   SID, the account name and where it stood */
::method bury private
  expose directory facts ancUsn
  use strict arg id
  whole = self~get(id, "binned") = "TRUE"; e = directory~entryById(id); home = .directory~new
  home["place"] = self~get(id, "place")
  if e~kind = "PRINCIPAL" then do k over .array~of("enabled", "samaccountname", "displayname"); home[k] = self~get(id, k); end
  own = .array~new; if e~kind = "GROUP" then own = e~memberIds
  above = self~parents(id)
  do g over above; directory~removeGroupMember(g, id); end
  directory~deleteEntity(id)
  if \facts~hasIndex(id) then facts[id] = .directory~new
  f = facts[id]
  do k over home~allIndexes; if home[k] \== "" then f[k] = home[k]; end
  if whole then do
    do g over above; facts[g]["member:" || id] = 1; end
    do m over own; f["member:" || m] = 1; end
  end
  else do k over f~allIndexes
    if wordpos(k, self~SHELL) = 0 then f~remove(k)
  end
  ancUsn = -1
/* what a deleted object keeps when the Recycle Bin is off */
::constant SHELL "kind place rid samaccountname grouptype whencreated tombstone"
::constant LIFETIME 15552000                 /* 180 days, for both kinds */

/* a controller goes to another site */
::method moveServer
  use strict arg name, siteDn
  s = self~idByDn(siteDn); if self~kindOf(s) <> "SITE" then return self~refuse("LDAP_NO_SUCH_MEMBER", siteDn)
  c = self~configId
  do k over self~factNames(c)
    if k~left(4) <> "srv:" | \k~substr(k~pos("\") + 1)~caselessEquals(name) then iterate
    if self~get(c, k) <> s then self~store(c, k, s)
    return .DirectoryResult~success(c)
  end
  return self~refuse("AD_NO_SERVER", name)

/* ------------------------------------------------------------ the configuration */
/* One partition for the whole forest, below the name of its root. Each domain
   holds all of it, with the same ids and stamps, and what is changed in one
   travels to the others. Where a controller stands is a fact at its top:
   "srv:FLAT\NAME" and the id of the site */
::method configBase
  return "DC=" || self~forestRoot~changestr(".", ",DC=")
::method configId
  return self~idByDn("CN=Configuration," || self~configBase)
/* What is switched on once for all domains stands at the top of the
   configuration, and travels with it */
::constant FORESTWIDE "recyclebin lapsschema"
::method forestHas
  use strict arg key
  c = self~configId; if c = "" then return .false
  return self~get(c, key) = "TRUE"
::method inConfig
  use strict arg dn
  c = "cn=configuration," || self~configBase~lower
  return dn~lower~right(c~length) == c
/* is there a controller of any domain in this site? */
::method serversIn
  use strict arg site
  c = self~configId; do k over self~factNames(c); if k~left(4) = "srv:" then if self~get(c, k) = site then return .true; end
  return .false
/* The changes of the configuration, as lines. whole: for a new domain, with
   the containers; the partition itself has another place there */
::method configSince
  expose kinds usn
  use strict arg since, asker, whole = .false
  if since > usn then since = 0
  out = .array~new; c = self~configId
  do row over self~changesSince(since, asker)
    parse var row id key .; kind = self~kindOf(id)
    if id = c then do; if key~left(4) = "srv:" | wordpos(key, self~FORESTWIDE) > 0 | (whole & key <> "place" & key <> "whencreated") then out~append(row); iterate; end
    if wordpos(kind, "SITE SUBNET SITELINK") > 0 then out~append(row)
    else if whole, kind = "CONTAINER" then if self~inConfig(self~dnOf(id)) then out~append(row)
  end
  return out
/* a new child domain takes the configuration of the one above it */
::method shareConfig
  use strict arg from
  id = from~configId; dn = from~dnOf(id)
  self~create(id, "CONTAINER", dn); self~store(id, "place", "-" dn)
  self~learn("@"from~dcName, from~configSince(0, "", .true), from~usn)
/* In a child domain its own administrators do not rule the forest: only the
   Enterprise Admins of the root write here */
::method mayConfigure
  expose dnsName
  use strict arg body
  if self~forestRoot = dnsName then return .true
  do row over self~forest; if row~word(4) = "-" then root = row~word(3); end
  return wordpos(root"-519", body~word(4)~translate(" ", ",")) > 0

/* ------------------------------------------------------------ Windows LAPS */
::method lapsOn
  return self~forestHas("lapsSchema")
::method lapsExtend
  self~store(self~configId, "lapsSchema", "TRUE"); return .true
/* a computer asks when its password is over: "OK filetime", or 0 when there is none */
::method lapsState
  use strict arg body
  id = body~word(1); if self~kindOf(id) <> "COMPUTER" then return "NO ACCESS"
  if \self~lapsOn then return "NO SCHEMA"
  n = self~get(id, "mslaps-passwordexpirationtime"); if n = "" then n = 0
  return "OK" n
/* it brings a new one. Nobody gave a computer the right to write this: it must
   have been granted, to SELF, above it. way: CLEAR, or who may decrypt it */
::method lapsPut
  use strict arg body, until, way, json, keep = 0
  id = body~word(1); if self~kindOf(id) <> "COMPUTER" then return "NO ACCESS"
  if \self~lapsOn then return "NO SCHEMA"
  do k over .array~of("mslaps-password", "mslaps-passwordexpirationtime"); if \self~allows(.set~of(id), id, "wp:"k) then return "NO ACCESS"; end
  blob = ""
  if way <> "CLEAR" then do
    parse value way~reverse with who "\" .; who = self~idBySam(who~reverse); if who = "" then return "NO PRINCIPAL"
    blob = who c2x(json); json = ""
  end
  /* as many of the older ones as the policy says; only encrypted ones are kept */
  old = self~get(id, "mslaps-encryptedpassword"); past = self~get(id, "mslaps-encryptedpasswordhistory"); if old <> "" then past = (old","past)~strip("T", ","); left = ""
  do n over past~makeArray(",")~section(1, keep); left = left","n; end
  self~store(id, "mslaps-encryptedpasswordhistory", left~substr(2)); self~store(id, "mslaps-password", json); self~store(id, "mslaps-encryptedpassword", blob); self~store(id, "mslaps-passwordexpirationtime", until)
  return "OK"
/* what this reader sees of it: an array of name and value, or nothing. The
   encrypted one is shown as what it is, a blob, after the name of the group */
::method lapsShown
  use strict arg body, id
  out = .array~new; if self~kindOf(id) <> "COMPUTER" then return out
  if self~get(id, "mslaps-password") || self~get(id, "mslaps-encryptedpassword") || self~get(id, "mslaps-encryptedpasswordhistory") = "" then return out
  if \self~permits(body, id, "rp:mslaps-password") then return out
  if self~get(id, "mslaps-password") <> "" then out~append(.array~of("msLAPS-Password", self~get(id, "mslaps-password")))
  do pair over .array~of("msLAPS-EncryptedPassword" self~get(id, "mslaps-encryptedpassword"), "msLAPS-EncryptedPasswordHistory" self~get(id, "mslaps-encryptedpasswordhistory")); do blob over pair~subWord(2)~makeArray(",")
    n = "(gone)"; if self~exists(blob~word(1)) then n = self~get(blob~word(1), "sAMAccountName"); out~append(.array~of(pair~word(1), c2x(n) .DirectoryCanonical~hash(blob)~upper))
  end; end
  return out
/* The key is given to the members of one group. An administrator of another
   kind who may read the blob has nothing of it */
::method lapsOpen
  use strict arg body, id, which = 0
  if \self~permits(body, id, "rp:mslaps-password") then return "NO ACCESS"
  blob = self~get(id, "mslaps-encryptedpassword"); if which > 0 then do; all = self~get(id, "mslaps-encryptedpasswordhistory")~makeArray(","); blob = ""; if which <= all~items then blob = all[which]; end
  parse var blob who hex; if who = "" then return "NO NONE"
  if wordpos(who, body~word(1) body~word(4)~translate(" ", ",")) = 0 then return "NO ACCESS"
  return "OK" hex

/* ------------------------------------------------------------ the Recycle Bin */
::method binOn
  return self~forestHas("recycleBin")
/* there is no way back. What was deleted before can not be restored any more */
::method enableBin
  if self~binOn then return self~refuse("AD_FEATURE_ENABLED", "Recycle Bin Feature")
  self~store(self~configId, "recycleBin", "TRUE")
  return .DirectoryResult~success(self~top)
/* "" it lives or never was; WHOLE and SHELL can be restored; GONE can not */
::method remains
  use strict arg id
  if self~exists(id) then return ""
  if self~get(id, "tombstone") = "" then return ""
  if self~time - self~stampOf(id, "tombstone")~word(2) > self~LIFETIME then return "GONE"
  if self~binOn then do; if self~get(id, "binned") = "TRUE" then return "WHOLE"; return "GONE"; end
  return "SHELL"
/* all that Restore-ADObject could bring back */
::method deleted
  expose facts
  out = .array~new
  do id over facts~allIndexes~sort
    if wordpos(self~remains(id), "WHOLE SHELL") > 0 then out~append(id)
  end
  return out
/* its address among the deleted objects */
::method deadDn
  expose baseDn facts
  use strict arg id
  parse value facts[id]~at("place") with . rdn
  return rdn || "\0ADEL:" || id || ",CN=Deleted Objects," || baseDn
::method deadByDn
  use strict arg dn
  p = .AdDomain~parsed(dn); if \p~ok then return ""
  name = p~value~rdns[1]~avas[1]~value; at = name~pos("0a"x || "DEL:")
  if at = 0 then return ""
  id = name~substr(at + 5)
  if wordpos(self~remains(id), "WHOLE SHELL") = 0 then return ""
  return id
/* where it stood: the address of today, also when the parent was moved */
::method lastParent
  expose facts
  use strict arg id
  parse value facts[id]~at("place") with parentId .
  if self~exists(parentId) then return self~dnOf(parentId)
  if self~remains(parentId) <> "" then return self~deadDn(parentId)
  return ""
/* bring it back; parentDn and rdn may be empty: as they were */
::method restore
  expose facts stamps directory
  use strict arg id, parentDn = "", rdn = ""
  how = self~remains(id)
  if how <> "WHOLE" & how <> "SHELL" then return self~refuse("LDAP_NO_SUCH_OBJECT", id)
  f = facts[id]; kind = f["kind"]
  parse value f["place"] with parentId wasRdn
  if rdn = "" then rdn = wasRdn
  if parentDn <> "" then parentId = self~idByDn(parentDn)
  if parentId = "" then return self~refuse("AD_PARENT_DELETED", parentDn)
  if \self~exists(parentId) then return self~refuse("AD_PARENT_DELETED", self~lastParent(id))
  if wordpos(self~kindOf(parentId), "DOMAIN OU CONTAINER") = 0 then return self~refuse("AD_NAMING_VIOLATION", self~dnOf(parentId))
  if self~idByDn(rdn || "," || self~dnOf(parentId)) <> "" then return self~refuse("LDAP_ALREADY_EXISTS", rdn || "," || self~dnOf(parentId))
  sam = self~get(id, "samaccountname")
  if sam <> "" then if self~idBySam(sam) <> "" then return self~refuse("AD_ACCOUNT_EXISTS", sam)
  upn = self~get(id, "userprincipalname")
  if upn <> "" then if self~upnTaken(upn, id) then return self~refuse("AD_UPN_NOT_UNIQUE", upn)
  if f["place"] \== parentId rdn then self~store(id, "place", parentId rdn)
  if how = "WHOLE" then self~store(id, "binned", "")
  self~store(id, "tombstone", "")
  self~revive(id)
  if how = "SHELL" then do
    /* what is lost is lost everywhere: also at a partner that never saw the deletion */
    do k over stamps[id]~allIndexes~sort
      if wordpos(k, self~SHELL) = 0, k~left(7) <> "member:" then do; v = ""; if k = "enabled" then v = 0; self~store(id, k, v); end
      if k~left(7) = "member:" then self~store(id, k, 0)
    end
    do g over directory~entriesOfKind("GROUP")
      if self~stampOf(g~entityId, "member:" || id) <> "" then self~store(g~entityId, "member:" || id, 0)
    end
  end
  return .DirectoryResult~success(id)
/* the facts say that it lives; build the entity from them */
::method revive private
  expose directory facts baseDn ancUsn
  use strict arg id
  f = facts[id]; kind = f["kind"]
  parse value f["place"] with parentId rdn
  parentDn = self~dnOf(parentId); if parentDn = "" then parentDn = "CN=LostAndFound," || baseDn
  dn = rdn || "," || parentDn
  if self~idByDn(dn) <> "" then dn = rdn || "\0ACNF:" || id || "," || parentDn
  sam = self~get(id, "samaccountname"); other = ""; if sam <> "" then other = self~idBySam(sam)
  self~create(id, kind, dn); f~remove("place")
  e = directory~entryById(id)
  if e~kind = "PRINCIPAL" then do
    state = "DISABLED"; if f~at("enabled") = 1 then state = "ACTIVE"
    shown = f~at("displayname"); if other <> "" then sam = .nil
    directory~updatePrincipal(id, shown, sam, state)
    do k over .array~of("enabled", "samaccountname", "displayname"); f~remove(k); end
  end
  if other <> "" then self~store(id, "samaccountname", "$DUPLICATE-" || d2x(self~get(id, "rid"))~lower)
  key = "member:" || id
  do g over directory~entriesOfKind("GROUP")
    if facts[g~entityId]~at(key) = 1 then do; directory~addGroupMember(g~entityId, id); facts[g~entityId]~remove(key); end
  end
  if kind = "GROUP" then do k over f~allIndexes
    if k~left(7) <> "member:" then iterate
    if f[k] = 1, self~exists(k~substr(8)) then do; directory~addGroupMember(id, k~substr(8)); f~remove(k); end
  end
  ancUsn = -1

/* ------------------------------------------------------------ who are you */
/* The part of a logon that the directory decides. proof is
   hash(key || ":" || stamp). Answers OK, or a Windows sub-code:
   525 no such user, 52e bad password, 533 disabled, 701 account expired,
   532 password expired, 773 must change password, 775 locked out */
::method check
  use strict arg id, proof, stamp, count = .true
  if id = "" then return "525"
  now = self~time
  locked = self~isLocked(id)
  if locked then return "775"
  key = self~get(id, "key")
  if key = "" | .DirectoryCanonical~hash(key || ":" || stamp) \== proof then do
    if count then self~badPassword(id)
    return "52e"
  end
  if self~get(id, "enabled") <> 1 then return "533"
  ends = self~get(id, "accountExpires")
  if ends <> "", ends <> 0, ends <> .AdSchema~NEVER then if .AdClock~fromFileTime(ends) <= now then return "701"
  if self~kindOf(id) = "USER" then do
    set = self~get(id, "pwdLastSet")
    if set = 0 then return "773"
    if self~isPasswordOld(id) then return "532"
  end
  if self~get(id, "badCount") > 0 then self~store(id, "badCount", 0)
  if count then do; self~mark(id); self~seen(id); end
  return "OK"
/* lastLogon and logonCount: this controller's own book. It is no change of the
   directory: no stamp, no number, and no partner ever hears of it */
::method mark
  expose visits view
  use strict arg id
  visits[id] = .AdClock~fileTime(self~time) self~logonCount(id) + 1; view~remove(id)
::method lastLogon
  expose visits
  use strict arg id
  if visits~hasIndex(id) then return visits[id]~word(1)
  return 0
::method logonCount
  expose visits
  use strict arg id
  if visits~hasIndex(id) then return visits[id]~word(2)
  return 0
/* When did this account last sign on? lastLogonTimestamp goes to all controllers,
   and so that it does not travel at every logon, a value younger than 14 days is
   left as it is. So it may be up to 14 days too old, on purpose. The domain may
   set other days in msDS-LogonTimeSyncInterval; 0: it is not written any more */
::constant SEEN_EVERY 14
::method unseen
  use strict arg id
  days = self~policy("msDS-LogonTimeSyncInterval"); if days = "" then days = self~SEEN_EVERY
  if days = 0 then return .false
  was = self~get(id, "lastLogonTimestamp"); if was = "" then return .true
  return self~time - .AdClock~fromFileTime(was) >= days * 86400
::method seen
  use strict arg id
  if self~readOnly then return
  if self~unseen(id) then self~store(id, "lastLogonTimestamp", .AdClock~fileTime(self~time))
/* until when the password is good, as a file time: 0 = it has to be changed now */
::method passwordEnds
  use strict arg id
  set = self~get(id, "pwdLastSet"); if self~get(id, "neverExpires") = "TRUE" then return .AdSchema~NEVER
  if set = "" | set = 0 then return 0
  most = self~rule(id)["maxAge"]; if most = 0 then return .AdSchema~NEVER
  return .AdClock~fileTime(set + most)
::method isPasswordOld
  use strict arg id
  if self~get(id, "neverExpires") = "TRUE" then return .false
  set = self~get(id, "pwdLastSet")
  if set = "" | set = 0 then return .false
  most = self~rule(id)["maxAge"]
  return most > 0 & set + most < self~time
::method isLocked
  use strict arg id
  at = self~get(id, "lockedAt")
  if at = "" | self~get(id, "managed") = "TRUE" then return .false      /* a wrong guess must not stop a service that nobody types a password for */
  last = self~rule(id)["lock"]
  return last = 0 | at + last > self~time            /* 0: until somebody unlocks it */
::method badPassword private
  use strict arg id
  r = self~rule(id); limit = r["threshold"]
  n = self~get(id, "badCount"); if n = "" then n = 0
  /* an old mistake is forgotten */
  last = self~get(id, "badAt"); if last <> "" then if self~time - last >= r["window"] then n = 0
  self~store(id, "badAt", self~time)
  if self~get(id, "lockedAt") <> "" then do; self~store(id, "lockedAt", ""); n = 0; end
  self~store(id, "badCount", n + 1)
  if limit > 0, n + 1 >= limit then self~store(id, "lockedAt", self~time)

/* A ticket names the groups as they were when it was issued. So a person who
   has just been added to a group must log on again, as in real life. */
/* more: the SIDs of universal groups of other domains, from the catalog */
::method issue
  use strict arg id, more = ""
  all = .set~new; all~putAll(self~tokenGroups(id)~allIndexes)
  if more <> "" then self~welcome(all, more)
  groups = ""; do g over all~makeArray~sort; groups = groups g; end
  return self~sealTicket(id, groups)
/* the groups here that hold one of these SIDs of the forest; what has no
   place here stays in the ticket as a SID */
::method welcome private
  use strict arg all, sids
  do s over sids~makeArray(" ")
    g = self~guestBySid(s); if g = "" then g = self~ownBySid(s)
    if g = "" then do; all~put(s); iterate; end
    if self~kindOf(g) = "FSP" then all~put(s); else all~put(g)
    all~putAll(self~tokenGroups(g)~allIndexes)
  end
::method ownBySid
  expose domainSid directory
  use strict arg sid
  if \sid~abbrev(domainSid"-") then return ""
  rid = sid~substr(domainSid~length + 2)
  do e over directory~entriesOfKind("PRINCIPAL"); if self~get(e~entityId, "rid") = rid then return e~entityId; end
  return ""
/* is this account in Protected Users, itself or through a group? */
::method protects
  use strict arg id
  g = self~idBySam("Protected Users"); if g = "" then return .false
  return self~tokenGroups(id)~hasIndex(g)
::method sealTicket private
  use strict arg id, groups
  life = 36000; if self~protects(id) then life = self~PROTECTED_LIFE
  body = id self~time (self~time + life) groups~strip~translate(",", " ")
  return body .DirectoryCanonical~hash(self~ticketKey || ":" || body)
/* a read-only controller has a key of its own, and never that of the domain */
::method ticketKey private
  if self~readOnly then return self~ownKey(self~me)
  return self~policy("krbtgtKey")
::method me; return self~idBySam(self~dcName || "$")
/* ------------------------------------------------------------ other domains */
/* A trust is an object CN=PARTNER in CN=System: trustDirection 1 = inbound
   (they trust us: our people may go there), 2 = outbound (we trust them: their
   people may come here), 3 = both; trustAttributes 4 = quarantined, 16 =
   selective authentication; and a key that both sides must have */
::method trusts
  expose kinds
  out = .array~new
  do t over kinds~allIndexes~sort; if kinds[t] = "TRUST", self~exists(t) then out~append(t); end
  return out
/* by DNS name or NetBIOS name */
::method trustFor
  use strict arg name
  do t over self~trusts
    if self~get(t, "trustPartner")~caselessEquals(name) | self~get(t, "flatName")~caselessEquals(name) then return t
  end
  return ""
/* the trust by which somebody with this SID may come here */
::method trustOfSid
  use strict arg sid
  do t over self~trusts
    if sid~abbrev(self~get(t, "securityIdentifier")"-"), self~get(t, "trustDirection") >= 2 then return t
  end
  if self~forestSid(sid) then do row over self~forest; if sid~abbrev(row~word(3)"-") then return self~wayTo(row~word(1)); end
  return ""

/* ------------------------------------------------------------ the forest */
/* "dns FLAT sid parent" of each domain, "-" at the root. The same in all
   domains; a domain alone is a forest too */
::method forest
  expose dnsName netbios domainSid
  out = .array~new; top = self~top
  if top <> "" then do k over self~factNames(top); if k~left(4) = "dom:" then out~append(k~substr(5) self~get(top, k)); end
  if out~items = 0 then out~append(dnsName netbios domainSid "-")
  return out
::method forestRoot
  do row over self~forest; if row~word(4) = "-" then return row~word(1); end
/* the DNS name of a domain of this forest, given either of its names; or "" */
::method homeIn
  use strict arg name
  do row over self~forest; if row~word(1)~caselessEquals(name) | row~word(2)~caselessEquals(name) then return row~word(1); end
  return ""
/* a SID of another domain of the forest */
::method forestSid
  expose domainSid
  use strict arg sid
  if sid~abbrev(domainSid"-") then return .false
  do row over self~forest; if sid~abbrev(row~word(3)"-") then return .true; end
  return .false
::method isWithin
  use strict arg trust
  return self~get(trust, "trustAttributes") % 32 // 2 = 1
/* The trust that leads to a domain whose people may come here: its own, if
   there is one, or else the next step up or down the tree. "" = none */
::method wayTo
  expose dnsName
  use strict arg name
  target = self~homeIn(name); if target = "" then target = name
  t = self~trustFor(target); if t <> "" then if self~get(t, "trustDirection") >= 2 then return t
  if self~homeIn(target) = "" | target = dnsName then return ""
  if target~right(dnsName~length + 1) = "."dnsName then do
    below = target~left(target~length - dnsName~length - 1); t = self~trustFor(below~substr(below~lastPos(".") + 1)"."dnsName)
  end
  else do; parse var dnsName . "." above; t = self~trustFor(above); end
  if t <> "" then if self~get(t, "trustDirection") >= 2 then return t
  return ""
/* parent or child: that trust belongs to the forest, and nobody takes it away */
::method isKin
  expose dnsName
  use strict arg name
  if self~homeIn(name) = "" then return .false
  parse var name . "." up; parse var dnsName . "." mine
  return up~caselessEquals(dnsName) | mine~caselessEquals(name)
/* somebody of another domain of the forest, to stand in a group here */
::method placeAway
  use strict arg sid, label, scope, class, dn
  return self~place("FSP", self~idByDn("CN=ForeignSecurityPrincipals," || self~dnOf(self~top)), "CN=" || sid, .array~of("sid" sid, "label" label, "scope" scope, "class" class, "away" dn))
/* the DN by which a member is known: that of its own domain */
::method shownDn
  use strict arg id
  dn = self~get(id, "away"); if dn = "" then dn = self~dnOf(id)
  return dn

/* bits that are added; an empty key keeps the old one */
::method setTrust
  expose baseDn
  use strict arg dns, flat, sid, bits, key, attributes = ""
  id = self~trustFor(dns)
  if id = "" then id = self~place("TRUST", self~idByDn("CN=System," || baseDn), "CN=" || dns~lower, .array~of("trustPartner" dns~lower, "flatName" flat~upper, "securityIdentifier" sid, "trustDirection 0", "trustAttributes" word("4 32", 1 + (self~homeIn(dns) <> ""))))
  was = self~get(id, "trustDirection"); now = was
  do b over .array~of(1, 2); if bits % b // 2 = 1, was % b // 2 = 0 then now = now + b; end
  if now <> was then self~store(id, "trustDirection", now)
  if key <> "" then self~store(id, "trustKey", key)
  if attributes <> "" then self~store(id, "trustAttributes", attributes)
  return id
::method dropTrust
  use strict arg dns, bits
  id = self~trustFor(dns); if id = "" then return .false
  was = self~get(id, "trustDirection"); now = was
  do b over .array~of(1, 2); if bits % b // 2 = 1, was % b // 2 = 1 then now = now - b; end
  if now > 0 then self~store(id, "trustDirection", now)
  else do; self~store(id, "tombstone", self~dnOf(id)); self~bury(id); end
  return .true
::method guestBySid
  expose directory
  use strict arg sid
  e = self~idByDn("CN=" || sid || ",CN=ForeignSecurityPrincipals," || self~dnOf(self~top))
  return e
/* what another domain is told of one of ours: the SID, then those of the
   global and universal groups. Domain local groups mean nothing elsewhere */
::method sidsOf
  use strict arg id
  out = self~sidOf(id)
  do g over self~tokenGroups(id)~allIndexes~sort; if self~kindOf(g) = "GROUP" then if self~scopeOf(g) <> "DomainLocal" then out = out self~sidOf(g); end
  return out
/* a ticket for somebody of another domain: our groups that hold one of the SIDs.
   SIDs that are not of that domain are thrown away */
::method admit
  use strict arg trust, sids
  prefix = self~get(trust, "securityIdentifier")"-"; all = .set~new; me = sids~word(1)
  if self~isWithin(trust) then do              /* one forest: no SID is thrown away */
    all = .set~new; self~welcome(all, sids~subWord(2)); g = self~guestBySid(me)
    if g <> "" then do; all~putAll(self~tokenGroups(g)~allIndexes); me = g; end
    groups = ""; do g over all~makeArray~sort; groups = groups g; end
    return self~sealTicket(me, groups)
  end
  do s over sids~makeArray(" ")
    if \s~abbrev(prefix) then iterate
    g = self~guestBySid(s); if g = "" then iterate
    if s = me then me = g
    all~putAll(self~tokenGroups(g)~allIndexes)
  end
  groups = ""; do g over all~makeArray~sort; groups = groups g; end
  return self~sealTicket(me, groups)
/* the domain that a name points at: "" = this one */
::method foreignPart
  expose netbios dnsName directory
  use strict arg name
  if name~pos("\") > 0 then do
    parse var name dom "\" .
    if dom~caselessEquals(netbios) | dom~caselessEquals(dnsName) then return ""
    return dom
  end
  if name~pos("@") = 0 then return ""
  parse var name "@" dom
  if dom~caselessEquals(dnsName) then return ""
  do e over directory~entriesOfKind("PRINCIPAL"); if self~get(e~entityId, "userprincipalname")~caselessEquals(name) then return ""; end
  return dom
/* the body of a good ticket, or "" */
::method accept unguarded                      /* it may wait for another controller: nobody is kept from the directory meanwhile */
  use strict arg ticket
  body = self~acceptHere(ticket); if body \== "ASK" then return body
  return self~voucher~vouch(ticket)
::method acceptHere private
  use strict arg ticket
  parse var ticket id from until rest
  k = ticket~lastPos(" ")
  if k = 0 | \until~datatype("W") then return ""
  body = ticket~left(k - 1); seal = ticket~substr(k + 1); by = ""
  key = self~ticketKey; if key = "" then return ""
  if .DirectoryCanonical~hash(key || ":" || body) \== seal then do
    /* not our seal. A read-only controller has to ask; a writable one knows
       the keys of all read-only ones */
    if self~readOnly then do; if self~voucher == .nil then return ""; return "ASK"; end
    do r over self~readOnes; key = self~ownKey(r); if key <> "" then if .DirectoryCanonical~hash(key || ":" || body) == seal then by = r; end
    if by = "" then return ""
  end
  if until < self~time | from > self~time + self~ALLOWED_SKEW then return ""
  if by <> "" then do
    /* what it says of groups is not believed, nor that it may speak for everybody */
    if \self~exists(id) then return ""
    if self~keeps(by, id) <> "Allow" then return ""
    groups = ""; do g over self~tokenGroups(id)~allIndexes~sort; groups = groups g; end
    return id from until groups~strip~translate(",", " ")
  end
  return body

/* ------------------------------------------------------------ read-only controllers */
/* The computer of one has the facts readonly, allow:ID and deny:ID (whose
   password it may keep), reveal:ID (whose password it was given, and which
   version of it), auth:ID (who signed on through it), and krbtgtlink: the
   account whose key seals its tickets. They stand in the directory of the
   writable ones, as in AD */
::constant MAY_KEEP "Allowed RODC Password Replication Group"
::constant NEVER_KEEP "Denied RODC Password Replication Group"
::method readOnes
  out = .array~new
  do id over self~ofKind("COMPUTER"); if self~get(id, "readonly") = "TRUE" then out~append(id); end
  return out
::method ownKey
  use strict arg rodc
  if rodc = "" then return ""
  return self~get(self~get(rodc, "krbtgtlink"), "key")
/* may this one keep that one's password? In the words of
   Get-ADAccountResultantPasswordReplicationPolicy */
::method keeps
  use strict arg rodc, id
  if id = rodc | id = self~get(rodc, "krbtgtlink") then return "Allow"
  if self~get(id, "samaccountname")~lower~left(7) = "krbtgt_" then return "DenyExplicit"
  who = self~tokenGroups(id)~copy; who[id] = 1; may = .false
  do k over self~factNames(rodc)
    parse var k head ":" m; if m = "" then iterate
    if self~get(rodc, k) <> 1 | \who~hasIndex(m) then iterate
    if head = "deny" then return "DenyExplicit"
    if head = "allow" then may = .true
  end
  if may then return "Allow"
  return "DenyImplicit"
/* the living that stand in a list of a read-only controller. Of reveal, only
   those whose password is still the one that was given */
::method listed
  use strict arg rodc, head
  out = .array~new
  do k over self~factNames(rodc)
    if \k~abbrev(head":") then iterate
    m = k~substr(head~length + 2); v = self~get(rodc, k); if \self~exists(m) then iterate
    if head = "reveal" then do; if v <> self~stampOf(m, "key")~word(1) then iterate; end
    else if v <> 1 then iterate
    out~append(m)
  end
  return out
/* one password for a read-only controller, as rows for keepSecret; .nil = no */
::method secretFor
  use strict arg rodc, id
  if \self~exists(id) then return .nil
  if self~keeps(rodc, id) <> "Allow" | self~get(id, "key") = "" then return .nil
  version = self~stampOf(id, "key")~word(1)
  if self~get(rodc, "reveal:"id) <> version then self~store(rodc, "reveal:"id, version)
  out = .array~new
  do key over .array~of("key", "keyhistory", "pwdlastset")
    parse value self~stampOf(id, key) with v when origin .; if v = "" then iterate
    out~append(id key v when origin c2x(self~get(id, key)))
  end
  return out
::method keepSecret
  use strict arg rows
  do row over rows
    parse var row id key version when origin hex
    if self~exists(id) then self~put(id, key, x2c(hex), version, when, origin)
  end

/* may the bearer of this ticket change the directory? */
::method mayWrite
  use strict arg body
  groups = body~word(4)~translate(" ", ",")
  do name over .array~of("Domain Admins", "Enterprise Admins", "Administrators")
    id = self~idBySam(name)
    if id <> "", wordpos(id, groups) > 0 then return .true
  end
  return .false

/* ------------------------------------------------------------ rights */
/* Who may do what is a fact at the object: "ace:" A or D (allow, deny) ":" the
   id of a person or group ":" T (this object) or S.KIND (all of that kind
   below; S.* any) ":" the right. Rights: reset, wp:ATTRIBUTE, cc:KIND and
   dc:KIND (make and delete children), sd (delete it), wd (change the rights),
   ga (all). The fact noinherit stops what comes from above.
   Administrators may do everything and have no such facts. */
::method holders private
  expose stamps facts usn aceUsn aceIds
  if \var("aceUsn") then aceUsn = -1
  if aceUsn = usn then return aceIds
  aceUsn = usn; aceIds = .directory~new
  do id over facts~allIndexes
    if \self~exists(id) then iterate
    list = .array~new
    do k over facts[id]~allIndexes; if k~left(4) = "ace:" then list~append(k); end
    if list~items > 0 then aceIds[id] = list~sort
  end
  return aceIds
/* the access list of one object as it works out: rows of an array: allow or
   deny, who, right, the id it comes from. In the order in which they count:
   its own before those from above, the nearest first, deny before allow */
::method rights
  use strict arg id
  out = .array~new; all = self~holders; kind = self~kindOf(id); node = id
  if all~items = 0 then return out
  do forever
    if all~hasIndex(node) then do sign over .array~of("d", "a")
      do k over all[node]
        parse var k . ":" s ":" who ":" scope ":" right
        if s <> sign then iterate
        if node = id then hit = scope = "t"
        else hit = scope = "s.*" | scope = "s." || kind~lower
        if hit then out~append(.array~of(sign~upper, who, right, node))
      end
    end
    if self~get(node, "noinherit") = "TRUE" then leave
    node = self~parentId(node); if node = "" then leave
  end
  return out
/* sids: a set of ids, the person and all groups */
::method allows
  use strict arg sids, id, right
  parse var right verb ":" .
  do r over self~rights(id)
    if \sids~hasIndex(r[2]) then if r[2] <> "self" | \sids~hasIndex(id) then iterate
    if r[3] = "ga" | r[3] = right | (pos(":", right) > 0 & r[3] = verb":*") then return r[1] = "A"
  end
  return .false
/* the bearer of this ticket */
::method permits
  use strict arg body, id, right
  if self~mayWrite(body) then return .true
  sids = .set~new; sids~put(body~word(1))
  do g over body~word(4)~translate(" ", ",")~makeArray(" "); sids~put(g); end
  return self~allows(sids, id, right)
/* one change to the access list, as text: "A who scope right", or "-" in place
   of A or D to take out all that names who; INHERIT, NOINHERIT, RESET */
::method grant
  use strict arg id, text
  parse lower var text sign who scope right
  select
    when text = "INHERIT" then self~store(id, "noinherit", "")
    when text = "NOINHERIT" then self~store(id, "noinherit", "TRUE")
    when text = "RESET" then do; self~store(id, "noinherit", ""); do k over self~ownAces(id); self~store(id, k, ""); end; end
    when sign = "-" then do k over self~ownAces(id); if k~pos(":"who":") > 0 then self~store(id, k, ""); end
    when sign = "a" | sign = "d" then do
      if self~get(id, "ace:"sign":"who":"scope":"right) <> 1 then self~store(id, "ace:"sign":"who":"scope":"right, 1)
    end
    otherwise return self~refuse("LDAP_CONSTRAINT_VIOLATION", text)
  end
  return .DirectoryResult~success(id)
::method ownAces
  use strict arg id
  all = self~holders; if all~hasIndex(id) then return all[id]
  return .array~new
/* Once in an hour the PDC emulator gives all protected groups, and everybody
   in them by whatever way, the access list of AdminSDHolder, and cuts them off
   from what is granted above them. Who leaves such a group keeps all this. */
::constant GUARDED "Domain Admins,Enterprise Admins,Administrators"
::method guardAdmins
  expose baseDn
  holder = self~idByDn("CN=AdminSDHolder,CN=System," || baseDn); if holder = "" then return 0
  todo = .array~new; seen = .set~new; n = 0
  do g over self~GUARDED~makeArray(","); todo~append(self~idBySam(g)); end
  dc = self~idBySam("Domain Controllers"); if dc <> "" then seen~put(dc)
  do while todo~items > 0
    x = todo[1]; todo~delete(1); if x = "" | seen~hasIndex(x) then iterate
    seen~put(x); todo~appendAll(self~members(x))
  end
  want = .set~new; do k over self~ownAces(holder); if k~pos(":t:") > 0 then want~put(k); end
  do x over seen
    was = n
    if self~get(x, "adminCount") <> 1 then do; self~store(x, "adminCount", 1); n = was + 1; end
    if self~get(x, "noinherit") <> "TRUE" then do; self~store(x, "noinherit", "TRUE"); n = was + 1; end
    has = .set~new; has~putAll(self~ownAces(x))
    do k over has; if \want~hasIndex(k) then do; self~store(x, k, ""); n = was + 1; end; end
    do k over want; if \has~hasIndex(k) then do; self~store(x, k, 1); n = was + 1; end; end
  end
  return n

/* ------------------------------------------------------------ replication */
/* what has changed here since a USN, as lines a partner can read:
   id, key, version, time, origin, value in hex */
::method changesSince
  expose stamps usn
  /* what the asker made itself, it has. own: the asker is a read-only
     controller, and may know the secrets of these objects only */
  use strict arg since, asker = "", own = .nil
  rows = .array~new
  do id over stamps~allIndexes
    do key over stamps[id]~allIndexes
      parse value stamps[id][key] with version when origin at
      if own \== .nil, wordpos(key, .AdSchema~LAPS) > 0 then iterate
      if own \== .nil, wordpos(key, .AdSchema~SECRETS) > 0 then if \own~hasIndex(id) then iterate
      if at > since, origin <> asker then rows~append(at~right(12) id key version when origin c2x(self~get(id, key)))
    end
  end
  out = .array~new
  do row over rows~sort; out~append(row~substr(14)); end
  return out
/* take a partner's changes. Answers how many were news to us */
::method learn
  expose stamps usn kinds
  use strict arg partner, lines, upTo
  fresh = .array~new
  do line over lines
    parse var line id key version when origin hex
    mine = self~stampOf(id, key)
    /* what a read-only copy noted by itself gives way to whatever arrives */
    if self~readOnly then if mine~word(3) = self~dcName then mine = ""
    if mine <> "" then do
      parse var mine v w o .
      if v > version then iterate
      if v = version, w > when then iterate
      if v = version, w = when, o >= origin then iterate
    end
    fresh~append(.array~of(id, key, version, when, origin, x2c(hex)))
  end
  places = .directory~new; dead = .set~new; rise = .directory~new; done = .set~new; sorts = .directory~new
  do f over fresh
    if f[2] = "place" then places[f[1]] = f[6]
    if f[2] = "kind" then sorts[f[1]] = f[6]
    if f[2] = "tombstone", f[6] <> "" then dead~put(f[1])      /* also: made and deleted since we last asked */
    if f[2] = "binned" then do; self~put(f[1], f[2], f[6], f[3], f[4], f[5]); done~put(f); end
  end
  /* The dead leave first, so that a new object can take their name. One that
     has something below it here waits until all have found their place */
  do until \found
    found = .false
    do f over fresh
      if f[2] <> "tombstone" | f[6] = "" | done~hasIndex(f) then iterate
      if \self~exists(f[1]) then iterate
      if self~children(f[1])~items > 0 then iterate
      self~put(f[1], f[2], f[6], f[3], f[4], f[5]); self~bury(f[1]); done~put(f); found = .true
    end
  end
  /* what a partner has restored rises */
  do f over fresh
    if f[2] <> "tombstone" | f[6] <> "" then iterate
    if self~exists(f[1]) | self~get(f[1], "tombstone") = "" then iterate
    self~put(f[1], f[2], f[6], f[3], f[4], f[5]); done~put(f); rise[f[1]] = 1
  end
  do f over fresh; if f[2] = "place", rise~hasIndex(f[1]) then do; self~put(f[1], f[2], f[6], f[3], f[4], f[5]); done~put(f); end; end
  /* objects first, then where they stand, then the rest, links last */
  do id over rise~allIndexes; self~adopt(id, "", places, rise, sorts); end
  do f over fresh
    if f[2] = "kind", \self~exists(f[1]), self~get(f[1], "tombstone") = "", \dead~hasIndex(f[1]) then self~adopt(f[1], f[6], places, rise, sorts)
  end
  do pass over .array~of("place", "", "samaccountname", "member:", "tombstone")
    do f over fresh
      select
        when f[2]~left(7) = "member:" then group = "member:"
        when f[2] = "place" | f[2] = "tombstone" | f[2] = "samaccountname" then group = f[2]
        otherwise group = ""
      end
      if group \== pass | done~hasIndex(f) then iterate
      if pass = "tombstone" then do
        if f[6] = "" then do; self~put(f[1], f[2], f[6], f[3], f[4], f[5]); iterate; end
        self~put(f[1], f[2], f[6], f[3], f[4], f[5])
        if self~exists(f[1]) then do
          /* made here below something deleted there: AD keeps the orphans */
          do c over self~children(f[1]); self~store(c, "place", self~lost self~get(c, "place")~word(2)); end
          self~bury(f[1])
        end
        iterate
      end
      if f[2] = "samaccountname", self~exists(f[1]) then do
        other = self~idBySam(f[6])
        if other <> "", other <> f[1] then do
          /* one account name, two controllers: the later one keeps it */
          self~put(f[1], f[2], f[6], f[3], f[4], f[5])
          parse value self~stampOf(other, "samaccountname") with . w o .
          loser = other
          if w > f[4] | (w = f[4] & o > f[5]) then loser = f[1]
          self~store(loser, "samaccountname", "$DUPLICATE-" || d2x(self~get(loser, "rid"))~lower)
          iterate
        end
      end
      self~put(f[1], f[2], f[6], f[3], f[4], f[5])
    end
  end
  self~watermarks[partner] = upTo
  return fresh~items
::method lost private
  expose baseDn
  return self~idByDn("CN=LostAndFound," || baseDn)
::method adopt private
  expose baseDn
  use strict arg id, kind, places, rise, sorts
  if self~exists(id) then return
  if rise~hasIndex(id) then do
    rise~remove(id); parse value self~get(id, "place") with parentId .
    self~adoptParent(parentId, places, rise, sorts); self~revive(id)
    return
  end
  if kind = "DOMAIN" then do; self~create(id, kind, baseDn); return; end
  parse value places~at(id) with parentId rdn
  if parentId = "-" then do; self~create(id, kind, rdn); return; end
  self~adoptParent(parentId, places, rise, sorts)
  parentDn = self~dnOf(parentId)
  if parentDn = "" then parentDn = "CN=LostAndFound," || baseDn
  dn = rdn || "," || parentDn
  if self~idByDn(dn) <> "" then dn = rdn || "\0ACNF:" || id || "," || parentDn
  self~create(id, kind, dn)
::method adoptParent private
  use strict arg id, places, rise, sorts
  if id = "" then return
  if self~exists(id) then return
  if self~get(id, "tombstone") <> "" then return
  if rise~hasIndex(id) then self~adopt(id, "", places, rise, sorts)
  else if places~hasIndex(id) then do; kind = sorts~at(id); if kind == .nil then kind = "OU"; self~adopt(id, kind, places, rise, sorts); end

/* ------------------------------------------------------------ rewind */
::method freeze
  expose visits dnsName dcName usn serial ridNext ridEnd ridBlock skew watermarks stamps kinds
  out = .array~of("VIRTUAL-AD 1", "domain" dnsName, "dc" dcName, "count" usn serial ridNext ridEnd ridBlock skew)
  do p over watermarks~allIndexes~sort; out~append("have" p watermarks[p]); end
  /* parents before children, so that they can be built in this order */
  living = .array~new
  do id over self~ids; living~append(right(self~dnOf(id)~countStr(",") * 1, 4) id); end
  do row over living~sort
    id = row~word(2)
    out~append("object" id self~kindOf(id) c2x(self~dnOf(id)))
  end
  do id over stamps~allIndexes~sort
    do key over stamps[id]~allIndexes~sort
      out~append("fact" id key stamps[id][key] c2x(self~get(id, key)))
    end
  end
  do id over visits~allIndexes~sort; out~append("visit" id visits[id]); end
  return out~makeString("L", "0a"x)
::method thaw
  expose visits usn serial ridNext ridEnd ridBlock skew watermarks stamps kinds facts directory keyUsn
  use strict arg text
  keyUsn = 0
  self~empty
  held = .array~new
  do line over text~makeArray("0a"x)
    parse var line key rest
    select
      when key = "count" then do; parse var rest n1 n2 n3 n4 n5 n6; end
      when key = "have" then do; parse var rest p n; watermarks[p] = n; end
      when key = "object" then do
        parse var rest id kind hex
        self~create(id, kind, x2c(hex))
      end
      when key = "fact" then held~append(rest)
      when key = "visit" then do; parse var rest id book; visits[id] = book; end
      otherwise nop
    end
  end
  do links = 0 to 1
    do row over held
      parse var row id key version when origin at hex
      if (key~left(7) = "member:") <> links then iterate
      if key <> "place" | \self~exists(id) then self~put(id, key, x2c(hex), version, when, origin)
      stamps[id][key] = version when origin at
    end
  end
  usn = n1; serial = n2; ridNext = n3; ridEnd = n4; ridBlock = n5; skew = n6
  self~forgetGroups
::method forgetGroups private
  expose ancUsn
  ancUsn = -1
/* all that it holds, for a judge to read: no password, no key made from one */
::method inventory
  expose usn kinds
  out = .array~new
  rows = .directory~new
  do id over self~ids; rows[self~dnOf(id)] = id; end
  do dn over rows~allIndexes~sort
    id = rows[dn]; t = self~kindOf(id) dn
    do key over self~factNames(id)
      if wordpos(key, "key keyhistory krbtgtkey trustkey forestkey kind samaccountname") > 0 | key~left(7) = "member:" then iterate
      if key~left(3) = "at:" | key = "insite" then iterate
      if key~left(4) = "srv:" then do; t = t || " |" key~upper"=" || self~nameOf(self~get(id, key)); iterate; end
      t = t || " |" key"="self~get(id, key)
    end
    if wordpos(self~kindOf(id), "USER COMPUTER GROUP") > 0 then t = t || " | account="self~get(id, "samaccountname")
    if wordpos(self~kindOf(id), "USER COMPUTER") > 0 then t = t || " | enabled="self~get(id, "enabled")
    names = .array~new; do m over self~members(id); names~append(self~dnOf(m)); end
    if names~items > 0 then t = t || " | members="names~sort~makeString("L", "; ")
    if self~kindOf(id) = "SUBNET" then if self~exists(self~get(id, "inSite")) then t = t || " | site="self~nameOf(self~get(id, "inSite"))
    if self~kindOf(id) = "SITELINK" then do
      names = .array~new; do m over self~joinedBy(id); names~append(self~nameOf(m)); end; t = t || " | sites="names~sort~makeString("L", "; ")
    end
    out~append(t)
  end
  return out~makeString("L", "0a"x)
::method digest
  return .DirectoryCanonical~hash(self~freeze)

::requires "AdSchema.cls"
::requires "AdCrypto.cls"
::requires "AdSites.cls"
::requires "src/LdapDirectoryPersonality.cls"
::requires "src/IdentityDirectory.cls"

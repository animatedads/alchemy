/* AdForest.cls - several domains in one forest: the global catalog. It holds
   a part of every object of all domains, and who is in which universal group.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026.

   Which domains there are, and the way from one to another over the trusts,
   is in AdDomain: forest, homeIn, wayTo. The catalog comes from a controller
   of each domain, line by line, and is as old as the last visit. */
::options digits 20

::class AdCatalog public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-01"
::constant KEPT "objectClass cn name ou dc sAMAccountName userPrincipalName mail displayName givenName sn telephoneNumber objectSid objectGUID distinguishedName groupType userAccountControl dNSHostName ipAddress msDS-isGC msDS-SiteName"
::attribute held get                         /* domain -> (stamp, entries, when, site) */
::attribute stamp get
::method init
  expose domain held stamp own ownOf shape
  use strict arg domain
  held = .directory~new; stamp = 0; own = .array~new; ownOf = ""; shape = .AdPersonality~new(domain, .true)
/* the other domains whose part is not here yet */
::method lacks
  expose domain held
  out = .array~new
  do row over domain~forest; if row~word(1) <> domain~dnsName, \held~hasIndex(row~word(1)) then out~append(row~word(1)); end
  return out
::method drop
  expose held stamp
  if held~items > 0 then do; held = .directory~new; stamp = stamp + 1; end
/* for freezing and rewinding: what is held is replaced, never changed */
::method swap
  expose held stamp
  use strict arg to
  held = to; stamp = stamp + 1

/* ------------------------------------------------------------ our own part */
::method ownPart private
  expose domain own ownOf shape
  now = domain~usn domain~generation; if ownOf == now then return own
  own = .array~new; config = (",CN=Configuration," || domain~configBase)~lower
  do id over domain~ids
    if wordpos(domain~kindOf(id), "DOMAIN OU CONTAINER USER COMPUTER GROUP") = 0 then iterate
    if (","domain~dnOf(id))~lower~right(config~length) == config then iterate
    full = shape~project(domain~directory~entryById(id), domain~directory)~attributes
    a = .LdapAttributeSet~new
    do n over self~KEPT~makeArray(" "); do v over full~get(n); a~add(n, v); end; end
    /* the members of a universal group only: those of others stay at home */
    if domain~kindOf(id) = "GROUP" then if domain~scopeOf(id) = "Universal" then do v over full~get("member"); a~add("member", v); end
    own~append(.LdapEntry~new(domain~dnOf(id), a, id))
  end
  ownOf = now
  return own
/* our part as lines, for the catalog of another domain */
::method lines
  expose domain
  out = .array~new
  do e over self~ownPart
    t = "E" c2x(e~dn) e~semanticEntityId
    do n over e~attributes~names; t = t n":" || self~hexes(e~attributes~get(n)); end
    out~append(t)
  end
  return out
::method hexes private
  use strict arg values
  t = ""; do v over values; t = t","c2x(v); end
  return t~substr(2)
::method take
  expose held stamp
  use strict arg dns, mark, lines, when, site
  list = .array~new
  do line over lines
    parse var line . hex id rest; a = .LdapAttributeSet~new
    do pair over rest~makeArray(" "); parse var pair n ":" values; do v over values~makeArray(","); a~add(n, x2c(v)); end; end
    list~append(.LdapEntry~new(x2c(hex), a, id))
  end
  held[dns] = .array~of(mark, list, when, site); stamp = stamp + 1
/* nothing new there, and that is known as of now */
::method same
  expose held
  use strict arg dns, when, site
  held[dns] = .array~of(held[dns][1], held[dns][2], when, site)

/* ------------------------------------------------------------ asking it */
::method all
  expose held
  out = .array~new; out~appendAll(self~ownPart)
  do dns over held~allIndexes~sort; out~appendAll(held[dns][2]); end
  return out
::method bySid
  use strict arg sid
  do e over self~all; if e~attributes~first("objectSid") == sid then return e; end
  return .nil
/* the SIDs of the universal groups that hold one of these, by whatever way,
   without those that are given already */
::method universals
  use strict arg sids
  all = self~all; in = .set~new; given = .set~new; do s over sids~makeArray(" "); given~put(s); end
  crews = .array~new
  do e over all
    if given~hasIndex(e~attributes~first("objectSid")) then in~put(e~dn~lower)
    /* a distribution group gives no rights, and is no way to a group above it */
    if e~attributes~has("member") then if \(e~attributes~first("groupType") > 0) then crews~append(e)
  end
  more = ""
  do until \grown
    grown = .false
    do e over crews
      if in~hasIndex(e~dn~lower) then iterate
      do m over e~attributes~get("member")
        if \in~hasIndex(m~lower) then iterate
        in~put(e~dn~lower); more = more e~attributes~first("objectSid"); grown = .true; leave
      end
    end
  end
  return more~strip
/* "name address site" of the catalog servers of the other domains */
::method otherServers
  expose held
  out = .array~new
  do dns over held~allIndexes~sort
    do e over held[dns][2]; if e~attributes~first("msDS-isGC") = "TRUE" then out~append(e~attributes~first("dNSHostName") e~attributes~first("ipAddress")); end
  end
  return out

/* Port 3268: LDAP over the catalog. It is read, never written */
::class AdCatalogConversation subclass AdConversation public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-29"
::method init
  expose catalog
  use strict arg domain, catalog
  self~init:super(domain, .false)
::method search
  expose catalog
  use strict arg session, baseDn, scope = "SUB", filterText = "(objectClass=*)", requested = .nil
  if \session~authenticated then return self~search:super(session, baseDn, scope, filterText, requested)
  p = .LdapFilter~parse(filterText); if \p~ok then return .DirectoryResult~failure("LDAP_INVALID_FILTER", filterText)
  valid = .LdapFilter~validate(p~value, self~matchingRegistry); if \valid~ok then return valid
  out = .array~new; seen = baseDn = ""
  do e over catalog~all
    if baseDn <> "" then do
      if e~dn~caselessEquals(baseDn) then seen = .true
      if \self~inScope(e~dn, baseDn, scope) then iterate
    end
    if .LdapFilter~matchesNode(p~value, e~attributes, e~dn, self~matchingRegistry) then out~append(self~selectAttributes(e, requested))
  end
  if \seen then return .DirectoryResult~failure("LDAP_NO_SUCH_OBJECT", baseDn)
  return .DirectoryResult~success(out)
::method no private; use strict arg dn; return .DirectoryResult~failure("LDAP_UNWILLING_TO_PERFORM", "the global catalog is read only")
::method modify; use strict arg session, dn, mods; return self~no(dn)
::method add; use strict arg session, entry; return self~no(entry~dn)
::method delete; use strict arg session, dn; return self~no(dn)
::method modifyDn; use strict arg session, dn, newDn; return self~no(dn)

::requires "AdDomain.cls"
::requires "AdPersonality.cls"
::requires "src/LdapConversation.cls"
::requires "src/LdapFilter.cls"

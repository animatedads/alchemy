/* AdLab.cls - a whole virtual AD: controllers, members, one clock; freeze
   and rewind; and the question it is all for: "what would this do?"
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

::class AdLab public
::constant module_version "0.1-dev48"
::constant module_lastChanged "2027-01-01"
::attribute clock get
::attribute dnsName get
::attribute controllers get                  /* name -> AdController */
::attribute members get                      /* computer -> AdClient */
::attribute parent                           /* the lab of the domain above this one, or .nil */
::attribute peers                            /* the labs of the other domains on this network */
::method init
  expose clock dnsName controllers members peers heard began guard parent
  parent = .nil
  use strict arg dnsName, clock = (.AdClock~new)
  heard = .directory~new; began = clock~now; guard = clock~now
  peers = .array~new
  controllers = .directory~new; members = .directory~new
/* the first controller founds the domain */
::method firstController
  expose clock dnsName controllers
  use strict arg name, mac, ip, vlan, adminPassword, gateway = "", mask = "255.255.255.0", site = "Default-First-Site-Name", above = .nil
  d = .AdDomain~new(dnsName, name, clock)
  d~found(adminPassword, above \== .nil); self~parent = above
  if above \== .nil then self~joinForest(d, ip)
  self~enrol(d, name, ip, mask, site, above == .nil)
  if above \== .nil then do                    /* the forest learns where the new controller stands */
    up = above~first~domain; up~learn("@"d~dcName, d~configSince(0, up~dcName), d~usn)
  end
  c = .AdController~new(d, mac, ip, vlan, gateway, mask)
  controllers[name~upper] = c
  c~start
  return c
/* The new domain below another one: a trust both ways that nobody asked for,
   the name of each in the DNS of the other, the list of domains in all of
   them, and the Enterprise Admins of the root among the administrators */
::method joinForest private
  expose dnsName parent
  use strict arg d, ip
  up = parent~first~domain; key = .DirectoryCanonical~hash("virtual-ad-kin:"up~dnsName":"dnsName); root = up~forest~items = 1
  if root then do; up~store(up~top, "forestKey", .DirectoryCanonical~hash("virtual-ad-forest:"up~dnsName)); up~store(up~top, "dom:"up~dnsName, up~netbios up~domainSid "-"); up~link(up~idBySam("Enterprise Admins"), up~idBySam("Administrator"), "1"); end
  mine = d~netbios d~domainSid up~dnsName; d~store(d~top, "forestKey", up~get(up~top, "forestKey")); d~store(d~top, "dom:"dnsName, mine)
  do row over up~forest
    d~store(d~top, "dom:"row~word(1), row~subWord(2))
    do p over self~peers; if p~dnsName = row~word(1) then do; o = p~first~domain; o~store(o~top, "dom:"dnsName, mine); end; end
  end
  d~shareConfig(up)
  ignore = up~setTrust(dnsName, d~netbios, d~domainSid, 3, key, 32); ignore = d~setTrust(up~dnsName, up~netbios, up~domainSid, 3, key, 32)
  up~store(up~top, "fwd:"dnsName, ip); d~store(d~top, "fwd:"up~dnsName, parent~addresses)
  do row over d~forest
    if row~word(4) <> "-" then iterate
    g = d~placeAway(row~word(3)"-519", row~word(2)"\Enterprise Admins", "Universal", "group", "CN=Enterprise Admins,CN=Users,DC="row~word(1)~changestr(".", ",DC="))
    d~link(d~idByDn("CN=Administrators,CN=Builtin," || d~baseDn), g, "1")
  end
/* the controller that founded this domain */
::method first
  expose controllers
  do c over controllers~allItems; if c~domain~get(c~domain~top, "krbtgtKey") <> "", c~waker == .nil then return c; end
  return .nil
::method addresses
  expose controllers
  out = ""; do n over controllers~allIndexes~sort; out = out","controllers[n]~ipAddress; end
  return out~substr(2)
/* the domains next to this one in the tree learn of one more controller */
::method tellKin private
  expose dnsName parent
  do p over self~peers
    if p \== parent, p~parent \== self then iterate
    o = p~first~domain; o~store(o~top, "fwd:"dnsName, self~addresses)
  end
/* a further controller. It is on the network but knows nothing until it has
   replicated: connect it, then call lab~replicate */
::method nextController
  expose clock dnsName controllers
  use strict arg name, mac, ip, vlan, from, gateway = "", mask = "255.255.255.0", site = "Default-First-Site-Name", readOnly = .false
  self~enrol(controllers[from~upper]~domain, name, ip, mask, site, .false)
  if readOnly then self~seal(controllers[from~upper]~domain, name)
  d = .AdDomain~new(dnsName, name, clock); d~readOnly = readOnly
  c = .AdController~new(d, mac, ip, vlan, gateway, mask)
  if readOnly then d~voucher = c~voucher
  controllers[name~upper] = c
  c~start; self~tellKin
  return c
/* the account of a new controller becomes that of a read-only one: the two
   lists as they are by default, and an account whose key seals its tickets */
::method seal private
  use strict arg domain, name
  id = domain~idBySam(name || "$"); users = "CN=Users," || domain~baseDn
  number = 10000 + x2d(.DirectoryCanonical~hash("rodc:" || name~upper)~left(6)) // 50000
  do while domain~idBySam("krbtgt_"number) <> ""; number = number + 1; end
  a = .directory~new; a["samaccountname"] = "krbtgt_"number; a["description"] = "Key Distribution Center service account for read-only domain controller"
  r = domain~add("USER", users, "krbtgt_"number, a)
  if \r~ok then raise syntax 93.900 array("virtual AD: read-only controller" name "not enrolled:" r~code r~detail)
  do x over .array~of(id, r~value); domain~setKey(x, .DirectoryCanonical~hash("rodc secret:" || x || ":" || domain~time)); end
  domain~store(r~value, "enabled", 0); domain~store(r~value, "isCriticalSystemObject", "TRUE")
  domain~store(id, "readonly", "TRUE"); domain~store(id, "krbtgtlink", r~value)
  domain~store(id, "allow:" || domain~idBySam(domain~MAY_KEEP), 1)
  do g over .array~of(domain~NEVER_KEEP, "Administrators"); domain~store(id, "deny:" || domain~idBySam(g), 1); end
  do x over .array~of(id, r~value); domain~store(id, "reveal:" || x, domain~stampOf(x, "key")~word(1)); end
::method enrol private
  use strict arg domain, name, ip, mask, site, first
  site = .AdSites~new(domain)~settle(site, ip, mask, first)
  a = .directory~new
  a["samaccountname"] = name~upper || "$"; a["ipaddress"] = ip; a["dnshostname"] = name~lower || "." || domain~dnsName
  a["operatingsystem"] = "Windows Server (virtual)"
  r = domain~add("COMPUTER", "OU=Domain Controllers," || domain~baseDn, name~upper, a)
  if \r~ok then raise syntax 93.900 array("virtual AD: controller" name "not enrolled:" r~code r~detail)
  domain~store(r~value, "isdc", "TRUE"); domain~store(r~value, "isgc", "TRUE")
  domain~store(domain~configId, "srv:"domain~netbios"\"name~upper, .AdSites~new(domain)~idOf(site))
/* any TcpEndpoint becomes a machine that can join */
::method member
  expose clock members dnsName
  use strict arg endpoint, dnsServer, gateway = "", mask = "255.255.255.0", site = ""
  c = .AdClient~new(.AdNet~new(endpoint, dnsServer, gateway, mask), clock, endpoint~name~upper, site)
  members[endpoint~name~upper] = c
  return c
/* every controller asks every partner it knows, over the network. Answers
   one line per link that failed */
::method replicate
  expose controllers
  use strict arg rounds = 2
  bad = .array~new
  do n = 1 to rounds
    do name over controllers~allIndexes~sort
      c = controllers[name]
      if \c~running then iterate
      known = c~partners
      /* a new controller knows nobody yet: it asks the founder */
      if known~items = 0 then do other over controllers~allIndexes~sort
        if other = name then iterate
        code = c~pull(other, controllers[other]~ipAddress)
        if n = rounds, code <> 0 then bad~append(name "<-" other code)
      end
      do p over known
        code = c~pull(p)
        if n = rounds, code <> 0 then bad~append(name "<-" p code)
      end
    end
  end
  return bad
/* Time goes by. Controllers of one site tell each other within 15 seconds;
   between sites the links set the pace, three hours if nobody changed it. A
   site that no link joins to another hears nothing from it by itself */
::method pass
  expose clock controllers heard began guard
  use strict arg seconds, first = .true          /* first: the clock is moved by this one */
  if first then do; clock~advance(seconds); do p over self~peers; p~pass(seconds, .false); end; end
  if seconds < 15 then return .array~new
  if guard > clock~now | clock~now - guard >= 3600 then do
    guard = clock~now
    do c over controllers~allItems
      if c~running, c~domain~policy("fsmoPdc")~caselessEquals(c~domain~dcName) then c~domain~guardAdmins
    end
  end
  bad = .array~new; turn = .set~new
  do n = 1 to 2
    do name over controllers~allIndexes~sort
      c = controllers[name]
      if \c~running | \c~awake then iterate
      do p over c~partners
        k = name"<-"p
        if \turn~hasIndex(k) then do
          pace = .AdSites~new(c~domain)~pace(name, p); if pace = "" then iterate
          last = heard~at(k); if last == .nil then last = began; if last > clock~now then last = began
          if pace > 15, clock~now - last < pace then iterate
          turn~put(k); heard[k] = clock~now
        end
        code = c~pull(p)
        if n = 2, code <> 0 then bad~append(name "<-" p code)
      end
      if n = 2 then bad~appendAll(self~forestPass(c, name))
    end
  end
  return bad
/* What controllers fetch from other domains of the forest: each the changes of
   the configuration, a catalog also their part. The links set the pace, as
   within a domain; without a link nothing comes by itself */
::method forestPass private
  expose clock heard began
  use strict arg c, name
  bad = .array~new
  do row over c~domain~forest
    parse var row dns flat .; if dns = c~domain~dnsName then iterate
    pace = .AdSites~new(c~domain)~paceTo(name, flat); if pace = "" then iterate
    k = name"<="dns; last = heard~at(k); if last == .nil then last = began; if last > clock~now then last = began
    if pace > 15, clock~now - last < pace, \(c~isCatalog & c~catalog~lacks~hasItem(dns)) then iterate
    heard[k] = clock~now
    code = c~pullForest(dns); if code <> 0 then bad~append(name "<-" dns code)
  end
  return bad
/* a machine that joined long ago: it and the founder know the same secret */
::method preJoin
  expose dnsName controllers
  use strict arg client, founder
  d = controllers[founder~upper]~domain
  secret = "Machine-1" || .DirectoryCanonical~hash("joined:" || dnsName || ":" || client~computer)~left(40)
  a = .directory~new
  a["samaccountname"] = client~computer || "$"; a["unicodepwd"] = secret
  a["ipaddress"] = client~net~endpoint~ipAddress; a["dnshostname"] = client~computer~lower || "." || dnsName
  r = d~add("COMPUTER", "CN=Computers," || d~baseDn, client~computer, a)
  if \r~ok then raise syntax 93.900 array("virtual AD:" client~computer "cannot be a member:" r~code r~detail)
  client~joined(dnsName, .AdDomain~keyOf(dnsName, secret))
/* call this at the end: it ends the LDAP threads */
::method close
  expose controllers
  use strict arg first = .true
  if first then do p over self~peers; p~close(.false); end
  do n over controllers~allIndexes; controllers[n]~hangUp; end

/* ------------------------------------------------------------ rewind */
::method freeze
  expose controllers clock members heard
  f = .directory~new
  f["clock"] = clock~now; f["dc"] = .directory~new; f["pc"] = .directory~new; f["log"] = .directory~new; f["gc"] = .directory~new; f["heard"] = heard~copy; f["at"] = .directory~new; f["ev"] = .directory~new
  do n over controllers~allIndexes; f["dc"][n] = controllers[n]~domain~freeze; f["gc"][n] = controllers[n]~catalog~held~copy; f["log"][n] = controllers[n]~strangers~copy; f["ev"][n] = controllers[n]~events~freeze; end
  do n over members~allIndexes
    m = members[n]
    f["pc"][n] = .array~of(m~dnsName, m~machineKey, m~skew, m~session, m~controller, .nil, .nil); if m~log \== .nil then f["pc"][n][7] = m~log~freeze
    if m~local \== .nil then f["pc"][n][8] = m~local~freeze
    f["at"][n] = m~whereabouts
    if m~agent \== .nil then f["pc"][n][6] = m~agent~freeze
  end
  return f
::method thaw
  expose controllers clock members heard
  use strict arg f
  heard = f["heard"]~copy
  clock~advance(f["clock"] - clock~now)
  do n over controllers~allIndexes
    if \f["dc"]~hasIndex(n) then iterate
    self~thawOne(n, f); controllers[n]~events~thaw(f["ev"][n])
    controllers[n]~catalog~swap(f["gc"][n]~copy); controllers[n]~quarantined = .false; controllers[n]~strangers = f["log"][n]~copy
  end
  do n over members~allIndexes
    if f["pc"]~hasIndex(n) then do
      members[n]~recall(f["pc"][n]); if f["pc"][n][7] \== .nil then members[n]~log~thaw(f["pc"][n][7]); if f["pc"][n][8] \== .nil then members[n]~local~thaw(f["pc"][n][8]); ignore = members[n]~whereabouts(f["at"][n])
      if members[n]~agent \== .nil, f["pc"][n][6] \== .nil then members[n]~agent~thaw(f["pc"][n][6])
    end
  end
/* one controller only, as when somebody restores a snapshot of a virtual
   machine. Its partners will notice */
::method thawOne
  expose controllers
  use strict arg name, f
  c = controllers[name~upper]; up = c~running
  c~stop; c~domain~thaw(f["dc"][name~upper]); c~forget
  if up then c~start

/* ------------------------------------------------------------ what if */
/* Run the work, see what it did to people, put everything back. work has
   one method, run. Answers an AdImpact; the output is in impact~output */
::method rehearse
  expose controllers
  use strict arg work, controller = ""
  if controller = "" then controller = controllers~allIndexes~sort[1]
  held = self~freeze; others = .array~new; do p over self~peers; others~append(p~freeze); end; links = .directory~new
  do n over controllers~allIndexes                  /* what "status" shows is put back too */
    links[n] = .directory~new; l = controllers[n]~links
    do p over l~allIndexes; links[n][p] = l[p]~copy; end
  end
  /* what AdminSDHolder does within the hour belongs to the answer */
  controllers[controller~upper]~domain~guardAdmins
  before = .AdPicture~new(controllers[controller~upper]~domain, self~pinned)
  shown = work~run
  self~replicate
  controllers[controller~upper]~domain~guardAdmins
  after = .AdPicture~new(controllers[controller~upper]~domain, self~pinned)
  impact = .AdImpact~new(before, after, shown)
  self~thaw(held); do i = 1 to others~items; self~peers[i]~thaw(others[i]); end
  do n over links~allIndexes; controllers[n]~links = links[n]; end
  return impact

/* the machines with a site in their registry: subnets do not move them */
::method pinned private
  expose members
  out = .directory~new; do n over members~allIndexes; if members[n]~pinned <> "" then out[n"$"] = members[n]~pinned; end
  return out

/* who exists, who can log on, who is in what, by whatever route */
::class AdPicture public
::constant module_version "0.1-dev48"
::constant module_lastChanged "2027-01-02"
::attribute names get
::attribute dns get
::attribute kinds get
::attribute able get
::attribute groups get
::attribute secrets get
::attribute rules get                        /* id -> what is set for it -> how it reads */
::attribute shut get                         /* machine -> person -> the policy that forbids to sign on */
::attribute old get                          /* people whose password has run out */
::attribute bin get                          /* id -> WHOLE or SHELL: what could be restored */
::attribute pso get                          /* id -> whose password rules hold for this person */
::attribute doors get                        /* FLAT|in or FLAT|out -> 1: the trusts */
::attribute guests get                       /* somebody of another domain -> the groups here */
::attribute reach get                        /* "who may do what" -> the names it holds for */
::attribute places get                       /* machine -> its site or "-", and who answers there */
::attribute whose get
::attribute away get                         /* people of other domains of the forest, who stand in groups here */
::attribute catalogs get                     /* this domain needs a catalog: how many it has itself; "" = a domain alone */
::attribute vault get                        /* read-only controller -> account -> may, has: whose password it may keep, and has */
::attribute given get                        /* what a site gives to whoever signs on there */
::attribute paces get                        /* "DC2 hears DC1" -> how soon */
::attribute facts get                        /* id -> everything else that is known of it, but no secret */
::method init
  expose names dns kinds able groups secrets rules shut old facts bin pso reach doors guests places paces given away catalogs whose vault
  whose = ""; away = .set~new; catalogs = ""
  use strict arg d, pinned = (.directory~new)
  places = .directory~new; paces = .directory~new; w = .AdSites~new(d); servers = w~servers
  do id over d~ids
    if d~kindOf(id) <> "COMPUTER" then iterate
    if d~get(id, "isdc") = "TRUE" then do; places[id] = w~ofServer(d~nameOf(id)); iterate; end
    if d~get(id, "ipAddress") = "" | pinned~hasIndex(d~get(id, "sAMAccountName")~upper) then iterate
    s = w~of(d~get(id, "ipAddress")); if s = "" then places[id] = "-"; else places[id] = s w~answering(s, servers)~makeString("L", ", ")
  end
  if d~forest~items > 1 then do; catalogs = 0; whose = d~netbios; end
  do id over d~ids
    if d~kindOf(id) = "FSP" then if d~get(id, "away") <> "" then away~put(id)
    if catalogs <> "", d~get(id, "isgc") = "TRUE" then catalogs = catalogs + 1
  end
  all = .array~new; do s over servers~allItems; all~appendAll(s); end
  hidden = d~idBySam(d~NEVER_KEEP); readers = d~readOnes
  deaf = .set~new; do r over readers; deaf~put(d~nameOf(r)~upper); end
  do me over all; do you over all; if me <> you, \deaf~hasIndex(you~upper) then paces[me "hears" you] = .AdSites~paceText(w~pace(me, you)); end; end
  doors = .directory~new; guests = .directory~new
  do t over d~trusts; flat = d~get(t, "flatName"); dir = d~get(t, "trustDirection"); if dir >= 2 then doors[flat"|out"] = 1; if dir // 2 = 1 then doors[flat"|in"] = 1; end
  do id over d~ids; if d~kindOf(id) = "FSP" then do; g = .directory~new; do a over d~ancestors(id)~allIndexes; g[a] = d~nameOf(a); end; guests[d~get(id, "label")] = g; end; end
  pso = .directory~new; bin = .directory~new; do id over d~deleted; if wordpos(d~get(id, "kind"), "TRUST FSP SITE SUBNET SITELINK") > 0 then iterate; bin[id] = d~remains(id); end
  facts = .directory~new; q = .AdPolicy~new(d)
  names = .directory~new; dns = .directory~new; kinds = .directory~new; able = .directory~new
  groups = .directory~new; secrets = .directory~new
  do id over d~ids
    names[id] = d~nameOf(id); dns[id] = d~dnOf(id); kinds[id] = d~kindOf(id)
    if kinds[id] = "GPO" then names[id] = "policy '" || d~get(id, "displayName") || "'"
    facts[id] = .directory~new
    do key over d~factNames(id)
      if wordpos(key, "key keyhistory badat krbtgtkey trustkey label sid kind place whencreated pwdlastset badcount ridavailable versionnumber admincount isgc scope class away readonly krbtgtlink managed epoch kdsid lastlogontimestamp mslaps-password mslaps-encryptedpassword mslaps-encryptedpasswordhistory mslaps-passwordexpirationtime") > 0 | key~left(7) = "reveal:" | key~left(5) = "auth:" | key~left(7) = "member:" then iterate
      v = d~get(id, key); show = key "=" v
      if key~left(3) = "gp:" then do; parse var key . ":" side ":" type ":" hex; show = word("computer user", 1 + (side = "u")) q~shown(type, x2c(hex), v); end
      if key~left(4) = "kds:" then show = "a key for managed service accounts"
      if key = "msds-groupmsamembership" then do; show = "its password may be fetched by:"; do s over v~makeArray("0a"x); if d~exists(s) then show = show d~nameOf(s); end; end
      if key = "lapsschema" then show = "the schema has the attributes of LAPS, for good"
      if key = "recyclebin" then show = "the Recycle Bin is on, for good"
      if key~left(8) = "applies:" then do; if v <> 1 | \d~exists(key~substr(9)) then iterate; show = "for" d~nameOf(key~substr(9)); end
      if key~left(4) = "srv:" then iterate
      if key~left(6) = "allow:" | key~left(5) = "deny:" then do; parse var key which ":" m; if v <> 1 | \d~exists(m) then iterate; show = word("denied allowed", 1 + (which = "allow")) "list of passwords:" d~nameOf(m); end
      if key~left(3) = "at:" then do; if v <> 1 | \d~exists(key~substr(4)) then iterate; show = "joins" d~nameOf(key~substr(4)); end
      if key = "insite" then do; if \d~exists(v) then iterate; show = "belongs to" d~nameOf(v); end
      if key~left(4) = "ace:" then do
        parse var key . ":" sign ":" to ":" scope ":" right
        name = "the object itself"; if to <> "self" then name = d~nameOf(to)
        show = word("allow deny", 1 + (sign = "d")) name || ":" right || word("(here) (below)", 1 + (scope <> "t"))
      end
      if key = "noinherit" then show = "cut off from the rights that are granted above it"
      if key~left(6) = "gpacl:" then show = q~who(key~substr(7)) "has" v
      if key = "gplink" then do
        show = "links:"
        do l over .AdPolicy~parseLinks(v)
          g = d~idByDn(l["dn"]); n = "(not found)"; if g <> "" then n = d~get(g, "displayName")
          show = show "'"n"'" || copies(" enforced", l["enforced"]) || copies(" disabled", l["disabled"])
        end
      end
      if key~left(4) = "fwd:" then show = "questions for" key~substr(5) "go to" v
      facts[id][key] = show
    end
    if wordpos(kinds[id], "USER COMPUTER") = 0 then iterate
    if d~get(id, "sAMAccountName") <> "" then names[id] = d~get(id, "sAMAccountName")
    able[id] = d~get(id, "enabled") = 1 & \d~isLocked(id)
    secrets[id] = d~get(id, "key")
    if kinds[id] = "USER" then pso[id] = d~rule(id)["name"]
    set = .directory~new
    do g over d~ancestors(id)~allIndexes; if g = hidden then if d~get(g, "member:"id) <> 1 then iterate; set[g] = d~nameOf(g); end      /* that administrators are in it by way of their groups goes without saying */
    groups[id] = set
  end
  vault = .directory~new
  do r over readers
    box = .directory~new; box["may"] = .set~new; box["has"] = .set~new; box["has"]~putAll(d~listed(r, "reveal")); own = d~get(r, "krbtgtlink")
    do id over able~allIndexes; if id = r | id = own then do; box["has"]~remove(id); iterate; end; if d~keeps(r, id) = "Allow" then box["may"]~put(id); end
    vault[r] = box
  end
  /* what was granted to people and groups that are no administrators */
  reach = .directory~new; to = .set~new
  do id over d~ids; do k over d~ownAces(id); parse var k . ":" . ":" who ":" .; if d~exists(who) then to~put(who); end; end
  if to~items > 0 then do id over kinds~allIndexes
    kind = kinds[id]; if d~rights(id)~items = 0 then iterate
    ask = .array~of("ga do anything with", "wd change the rights of")
    if kind = "USER" then ask~appendAll(.array~of("reset reset the password of", "wp:lockouttime unlock"))
    if kind = "GROUP" then ask~append("wp:member change the members of")
    if kind = "COMPUTER", d~lapsOn then ask~append("rp:mslaps-password read the password of the local administrator of")
    if wordpos(kind, "OU CONTAINER DOMAIN") > 0 then ask~appendAll(.array~of("cc:user make accounts in", "wp:gplink link policies to"))
    do who over to
      me = .set~new; me~put(who)
      do q over ask
        parse var q right text
        if \d~allows(me, id, right) then iterate
        key = d~nameOf(who) || "|" || text
        if \reach~hasIndex(key) then reach[key] = .directory~new
        reach[key][id] = names[id]
        if right = "ga" then leave
      end
    end
  end
  /* Group Policy, as it will be after the next refresh and the next sign-on.
     Controllers do not apply policy here, so they are left out */
  rules = .directory~new; shut = .directory~new; old = .directory~new; p = .AdPolicy~new(d); above = .directory~new
  do id over able~allIndexes; above[id] = p~groupsOf(id); end
  given = .directory~new
  do id over d~ofKind("SITE")
    if d~get(id, "gPLink") = "" then iterate
    do s over p~ofSite(names[id])["sets"]; given[names[id]"|"s[1]":"s[2]] = p~shown(s[1], s[2], s[3]) || " ('" || d~get(s[4], "displayName") || "')"; end
  end
  do id over able~allIndexes
    if d~get(id, "isdc") = "TRUE" then iterate
    if kinds[id] = "COMPUTER" then do
      s = pinned~at(d~get(id, "sAMAccountName")~upper); if s == .nil then s = w~of(d~get(id, "ipAddress"))
      r = p~result("C", "", "", id, above[id], s)
    end
    else do; r = p~personal(id, above[id]); if d~isPasswordOld(id) then old[id] = 1; end
    rules[id] = .directory~new
    do s over r["sets"]
      k = s[1]":"s[2]; if s[1] = "script" then k = k":"s[4]
      rules[id][k] = p~shown(s[1], s[2], s[3]) || " ('" || d~get(s[4], "displayName") || "')"
    end
    if kinds[id] <> "COMPUTER" then iterate
    shut[id] = .directory~new
    do u over able~allIndexes
      if kinds[u] <> "USER" then iterate
      g = .AdPolicy~forbids(r["sets"], u, above[u]); if g <> "" then shut[id][u] = d~get(g, "displayName")
    end
  end

::class AdImpact public
::constant module_version "0.1-dev48"
::constant module_lastChanged "2026-12-30"
::attribute lines get
::attribute output get
::method init
  expose lines output
  use strict arg a, b, output
  lines = .array~new; severe = .array~new
  left = .directory~new; left["WHOLE"] = 0; left["SHELL"] = 0; back = .directory~new; back["WHOLE"] = ", whole"; back["SHELL"] = ", without password, groups and attributes"
  strong = "Domain Admins,Enterprise Admins,Administrators"
  admins = 0; hadAdmins = 0
  do id over a~dns~allIndexes
    if b~dns~hasIndex(id) then do
      if b~dns[id] \== a~dns[id] then lines~append("MOVED   " a~dns[id] "->" b~dns[id])
      iterate
    end
    lines~append("DELETED " a~dns[id])
    if b~bin~hasIndex(id) then left[b~bin[id]] = left[b~bin[id]] + 1
  end
  do id over b~dns~allIndexes
    if a~dns~hasIndex(id) then iterate
    if b~away~hasIndex(id) then iterate            /* a member of another domain is not made here */
    if a~bin~hasIndex(id) then lines~append("RESTORED" b~dns[id] || back[a~bin[id]])
    else lines~append("CREATED " b~dns[id])
  end
  do id over a~able~allIndexes
    who = a~names[id]
    if a~able[id], a~groups[id]~hasItem("Domain Admins") then hadAdmins = hadAdmins + 1
    if \b~able~hasIndex(id) then do
      if a~able[id], a~kinds[id] = "COMPUTER" then severe~append("BROKEN  " who": the computer loses its trust with the domain")
      else if a~able[id] then severe~append("LOGON   " who "can no longer log on: the account is gone")
      iterate
    end
    if b~able[id], b~groups[id]~hasItem("Domain Admins") then admins = admins + 1
    if a~able[id], \b~able[id] then severe~append("LOGON   " who "can no longer log on")
    if \a~able[id], b~able[id] then lines~append("LOGON   " who "can now log on")
    if a~secrets[id] \== b~secrets[id] then lines~append("PASSWORD" who "has a new password")
    do g over a~groups[id]~allIndexes
      if \b~groups[id]~hasIndex(g) then lines~append("LOSES   " who "loses" a~groups[id][g])
    end
    do g over b~groups[id]~allIndexes
      if a~groups[id]~hasIndex(g) then iterate
      if (","strong",")~pos("," || b~groups[id][g] || ",") > 0 then severe~append("POWER   " who "gains" b~groups[id][g])
      else lines~append("GAINS   " who "gains" b~groups[id][g])
    end
  end
  do id over b~able~allIndexes
    if a~able~hasIndex(id) then iterate
    if b~able[id], b~groups[id]~hasItem("Domain Admins") then do
      admins = admins + 1; severe~append("POWER   " b~names[id] "is new and is a Domain Admin")
    end
  end
  if left["WHOLE"] > 0 then lines~append("BIN     " left["WHOLE"] "deleted: Restore-ADObject brings it back whole, for 180 days")
  if left["SHELL"] > 0 then lines~append("BIN     " left["SHELL"] "deleted, and the Recycle Bin is off: Restore-ADObject brings back no password, no groups and no attributes")
  lost = 0
  do id over a~bin~allIndexes; if \b~bin~hasIndex(id), \b~dns~hasIndex(id) then lost = lost + 1; end
  if lost > 0 then severe~append("BIN      what was deleted before can not be restored any more (" || lost || ")")
  /* what no other line tells: so that "NOTHING" is true */
  do id over b~facts~allIndexes
    if \a~facts~hasIndex(id) then iterate
    do k over a~facts[id]~allIndexes~sort; if \b~facts[id]~hasIndex(k) then lines~append("CHANGED " b~names[id]": no longer" a~facts[id][k]); end
    do k over b~facts[id]~allIndexes~sort; if a~facts[id]~at(k) \== b~facts[id][k] then lines~append("CHANGED " b~names[id]":" b~facts[id][k]); end
  end
  /* read-only controllers: whose password may stand there, and whose does */
  do r over a~vault~allIndexes~sort
    n = a~names[r]~strip("T", "$"); x = a~vault[r]; y = b~vault~at(r)
    if y == .nil then do
      left = self~class~some(a, x["has"], b~able)
      if left <> "" then severe~append("SECRETS " n "is out of the domain, but these passwords were on it. Set them anew:" left)
      iterate
    end
    more = .set~new; boss = .set~new; do id over y["may"]; if \x["may"]~hasIndex(id) then do; if b~groups[id]~hasItem("Administrators") then boss~put(id); else more~put(id); end; end
    less = .set~new; kept = .set~new; do id over x["may"]; if \b~able~hasIndex(id) | y["may"]~hasIndex(id) then iterate; less~put(id); if y["has"]~hasIndex(id) then kept~put(id); end
    dull = .set~new; do id over x["has"]; if b~able~hasIndex(id), \y["has"]~hasIndex(id) then dull~put(id); end
    come = .set~new; do id over y["has"]; if \x["has"]~hasIndex(id) then come~put(id); end
    if boss~items > 0 then severe~append("SECRETS " n "may now keep the password of an administrator:" self~class~some(b, boss, b~able))
    if more~items > 0 then lines~append("SECRETS " n "may now keep the password of" self~class~some(b, more, b~able))
    if less~items > 0 then lines~append("SECRETS " n "may no longer keep the password of" self~class~some(b, less, b~able)": without the line to a writable controller no sign-on there")
    if kept~items > 0 then severe~append("SECRETS " n "still has the password of" self~class~some(b, kept, b~able)": only a new one makes it worthless")
    if dull~items > 0 then lines~append("SECRETS " n "has only an old password of" self~class~some(b, dull, b~able))
    if come~items > 0 then lines~append("SECRETS " n "now has the password of" self~class~some(b, come, b~able))
  end
  /* the global catalog */
  if a~catalogs <> "", a~catalogs <> b~catalogs then do
    if b~catalogs = 0 then severe~append("CATALOG  no controller of" b~whose "is a global catalog any more: nobody but the Administrator signs on when no other one can be reached")
    else lines~append("CATALOG " b~whose "has" b~catalogs "global catalog" || word(" s", 1 + (b~catalogs > 1))~strip "(was" a~catalogs || ")")
  end
  /* sites: who is where, who answers there, and how soon controllers hear each other */
  do id over b~places~allIndexes
    if \a~places~hasIndex(id) then iterate
    if a~places[id] == b~places[id] then iterate
    pc = b~names[id]~strip("T", "$")
    parse value a~places[id] with was by; parse value b~places[id] with now to
    if was = "-" then was = "no site"
    select
      when by to = "", now <> "-", was <> "no site" then lines~append("SITE    " pc "is now in" now "(was" was || ")")
      when now = "-" then severe~append("SITE    " pc "is in no site any more (was" was || "): it takes whatever controller it finds")
      when now <> was then lines~append("SITE    " pc "is now in" now "(was" was || "), where" to "answers")
      otherwise lines~append("SITE    " pc "in" now "is now answered by" to "(was" by || ")")
    end
  end
  do k over b~paces~allIndexes~sort
    if \a~paces~hasIndex(k) then iterate
    if a~paces[k] == b~paces[k] then iterate
    if b~paces[k] = "never" then severe~append("SITE    " k "no more by itself: no site link joins their sites")
    else lines~append("SITE    " k b~paces[k] "(was" a~paces[k] || ")")
  end
  /* other domains */
  all = .set~new; all~putAll(a~doors~allIndexes); all~putAll(b~doors~allIndexes)
  do k over all~makeArray~sort
    parse var k flat "|" way; if a~doors~hasIndex(k) = b~doors~hasIndex(k) then iterate
    if way = "out" then text = "the people of" flat; else text = "our people"; there = "here"; if way = "in" then there = "in" flat
    if b~doors~hasIndex(k) then lines~append("TRUST   " text "can now sign on" there)
    else severe~append("TRUST   " text "can no longer sign on" there)
    if way = "out", \b~doors~hasIndex(k) then do g over a~guests~allIndexes~sort
      if g~abbrev(flat"\") then severe~append("TRUST   " g "loses" a~guests[g]~allItems~sort~makeString("L", ", "))
    end
  end
  do g over b~guests~allIndexes~sort
    was = a~guests~at(g); if was == .nil then was = .directory~new
    do x over b~guests[g]~allIndexes
      if was~hasIndex(x) then iterate
      if (","strong",")~pos("," || b~guests[g][x] || ",") > 0 then severe~append("POWER   " g "gains" b~guests[g][x]); else lines~append("GAINS   " g "gains" b~guests[g][x])
    end
    do x over was~allIndexes; if \b~guests[g]~hasIndex(x) then lines~append("LOSES   " g "loses" was[x]); end
  end
  /* rights that were given or lost */
  all = .set~new; all~putAll(a~reach~allIndexes); all~putAll(b~reach~allIndexes)
  do key over all~makeArray~sort
    parse var key who "|" text; x = a~reach~at(key); y = b~reach~at(key)
    if x == .nil then x = .directory~new; if y == .nil then y = .directory~new
    up = .array~new; down = .array~new
    do id over y~allIndexes; if \x~hasIndex(id) then do
      if b~kinds[id] = "DOMAIN", wordpos(text~word(1), "do change") > 0 then severe~append("POWER   " who "can now" text "the whole domain")
      else if (","strong",")~pos("," || y[id] || ",") > 0 then severe~append("POWER   " who "can now" text y[id])
      else if b~groups~hasIndex(id) & text <> "unlock" then do
        if b~groups[id]~hasItem("Domain Admins") then severe~append("POWER   " who "can now" text y[id] || ", a Domain Admin"); else up~append(y[id])
      end
      else up~append(y[id])
    end; end
    whole = b~reach~at(who || "|do anything with"); if whole == .nil then whole = .directory~new
    do id over x~allIndexes; if \y~hasIndex(id), b~dns~hasIndex(id), \whole~hasIndex(id) then down~append(x[id]); end
    if up~items > 0 then lines~append("RIGHTS  " who "can now" text":" up~sort~makeString("L", ", "))
    if down~items > 0 then lines~append("RIGHTS  " who "can no longer" text":" down~sort~makeString("L", ", "))
  end
  do id over b~pso~allIndexes
    if a~pso~hasIndex(id) then if a~pso[id] \== b~pso[id] then lines~append("PASSRULE" b~names[id] "now has" b~pso[id] "(was:" a~pso[id] || ")")
  end
  /* linked, and yet for nobody */
  do id over b~kinds~allIndexes
    if b~kinds[id] <> "PSO" | b~pso~hasItem(b~names[id]) then iterate
    if a~dns~hasIndex(id) then if a~facts[id]~items = b~facts[id]~items then iterate
    do k over b~facts[id]~allIndexes; if k~left(8) = "applies:" then do; severe~append("PASSRULE" b~names[id] "holds for nobody now: only people and global security groups count, and the lowest precedence wins"); leave; end; end
  end
  do id over b~old~allIndexes
    if \a~old~hasIndex(id), b~able[id] then severe~append("EXPIRED " b~names[id]": the password is now too old; it must be changed at the next sign-on")
  end
  do id over b~rules~allIndexes~sort
    if \a~rules~hasIndex(id) then iterate
    do k over a~rules[id]~allIndexes~sort
      if \b~rules[id]~hasIndex(k) then lines~append("POLICY  " b~names[id]~strip("T", "$") "no longer has" a~rules[id][k])
    end
    do k over b~rules[id]~allIndexes~sort
      if a~rules[id]~at(k) \== b~rules[id][k] then lines~append("POLICY  " b~names[id]~strip("T", "$") "gets" b~rules[id][k])
    end
  end
  all = .set~new; all~putAll(a~given~allIndexes); all~putAll(b~given~allIndexes)
  do k over all~makeArray~sort
    parse var k at "|" .; if a~given~at(k) == b~given~at(k) then iterate
    if b~given~hasIndex(k) then lines~append("POLICY   whoever signs on in the site" at "gets" b~given[k] || ", unless the domain or an OU says otherwise")
    else lines~append("POLICY   whoever signs on in the site" at "no longer gets" a~given[k])
  end
  /* a machine that forgets everybody is locked when no controller answers */
  k = "reg:" || .AdPolicyAgent~CACHED~lower
  do id over b~rules~allIndexes~sort
    if \a~rules~hasIndex(id) | b~kinds[id] <> "COMPUTER" then iterate
    if b~rules[id]~at(k) == a~rules[id]~at(k) | b~rules[id]~at(k) == .nil then iterate
    parse value b~rules[id][k] with "= " n .
    if n = 0 then severe~append("OFFLINE  nobody can sign on at" b~names[id]~strip("T", "$") "while no controller answers")
  end
  do pc over b~shut~allIndexes~sort
    if \a~shut~hasIndex(pc) then iterate
    lost = .array~new; free = 0
    do u over b~able~allIndexes
      if b~kinds[u] <> "USER" | \b~able[u] then iterate
      if \b~shut[pc]~hasIndex(u) then do; free = free + 1; if a~shut[pc]~hasIndex(u) then lines~append("SIGN-ON " b~names[u] "can now sign on at" b~names[pc]~strip("T", "$")); end
      else if a~able~hasIndex(u) then if a~able[u], \a~shut[pc]~hasIndex(u) then lost~append(u)
    end
    if lost~items > 0, free = 0 then severe~append("SIGN-ON  nobody can sign on at" b~names[pc]~strip("T", "$") "any more ('" || b~shut[pc][lost[1]] || "')")
    else do u over lost; severe~append("SIGN-ON " b~names[u] "can no longer sign on at" b~names[pc]~strip("T", "$") "('" || b~shut[pc][u] || "')"); end
  end
  if hadAdmins > 0, admins = 0 then severe~append("LOCKOUT  nobody is left who can log on as a Domain Admin")
  lines = lines~sort
  do s over severe~sort; lines~append("!!" s); end
  if lines~items = 0 then lines~append("NOTHING  the directory is as it was")
::method some class
  use strict arg picture, ids, alive
  out = .array~new; do id over ids; if alive~hasIndex(id) then out~append(picture~names[id]); end
  return out~sort~makeString("L", ", ")
::method severe
  expose lines
  out = .array~new
  do l over lines; if l~left(2) = "!!" then out~append(l~substr(4)); end
  return out
::method string
  expose lines
  return lines~makeString("L", "0a"x)

::requires "AdController.cls"
::requires "AdSites.cls"
::requires "AdClient.cls"

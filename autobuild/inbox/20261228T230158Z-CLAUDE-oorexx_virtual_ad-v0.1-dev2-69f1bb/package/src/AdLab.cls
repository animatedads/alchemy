/* AdLab.cls - a whole virtual AD: controllers, members, one clock; freeze
   and rewind; and the question it is all for: "what would this do?"
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

::class AdLab public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-28"
::attribute clock get
::attribute dnsName get
::attribute controllers get                  /* name -> AdController */
::attribute members get                      /* computer -> AdClient */
::method init
  expose clock dnsName controllers members
  use strict arg dnsName, clock = (.AdClock~new)
  controllers = .directory~new; members = .directory~new
/* the first controller founds the domain */
::method firstController
  expose clock dnsName controllers
  use strict arg name, mac, ip, vlan, adminPassword, gateway = "", mask = "255.255.255.0", site = "Default-First-Site-Name"
  d = .AdDomain~new(dnsName, name, clock)
  d~found(adminPassword)
  self~enrol(d, name, ip, site)
  c = .AdController~new(d, mac, ip, vlan, gateway, mask)
  controllers[name~upper] = c
  c~start
  return c
/* a further controller. It is on the network but knows nothing until it has
   replicated: connect it, then call lab~replicate */
::method nextController
  expose clock dnsName controllers
  use strict arg name, mac, ip, vlan, from, gateway = "", mask = "255.255.255.0", site = "Default-First-Site-Name"
  self~enrol(controllers[from~upper]~domain, name, ip, site)
  d = .AdDomain~new(dnsName, name, clock)
  c = .AdController~new(d, mac, ip, vlan, gateway, mask)
  controllers[name~upper] = c
  c~start
  return c
::method enrol private
  use strict arg domain, name, ip, site
  a = .directory~new
  a["samaccountname"] = name~upper || "$"; a["ipaddress"] = ip; a["dnshostname"] = name~lower || "." || domain~dnsName
  a["operatingsystem"] = "Windows Server (virtual)"
  r = domain~add("COMPUTER", "OU=Domain Controllers," || domain~baseDn, name~upper, a)
  if \r~ok then raise syntax 93.900 array("virtual AD: controller" name "not enrolled:" r~code r~detail)
  domain~store(r~value, "isdc", "TRUE"); domain~store(r~value, "site", site)
/* any TcpEndpoint becomes a machine that can join */
::method member
  expose clock members dnsName
  use strict arg endpoint, dnsServer, gateway = "", mask = "255.255.255.0", site = "Default-First-Site-Name"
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
/* Time goes by. Controllers of one site tell each other within 15 seconds,
   those of different sites every three hours: AD's defaults */
::method pass
  expose clock controllers sites
  use strict arg seconds
  if \var("sites") then sites = clock~now
  clock~advance(seconds)
  if seconds < 15 then return .array~new
  far = clock~now - sites >= 10800
  if far then sites = clock~now
  bad = .array~new
  do n = 1 to 2
    do name over controllers~allIndexes~sort
      c = controllers[name]
      if \c~running | \c~awake then iterate
      do p over c~partners
        if \far, self~siteOf(c~domain, p) <> self~siteOf(c~domain, name) then iterate
        code = c~pull(p)
        if n = 2, code <> 0 then bad~append(name "<-" p code)
      end
    end
  end
  return bad
::method siteOf private
  use strict arg d, name
  id = d~idBySam(name || "$")
  if id = "" then return ""
  return d~get(id, "site")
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
  do n over controllers~allIndexes; controllers[n]~hangUp; end

/* ------------------------------------------------------------ rewind */
::method freeze
  expose controllers clock members
  f = .directory~new
  f["clock"] = clock~now; f["dc"] = .directory~new; f["pc"] = .directory~new
  do n over controllers~allIndexes; f["dc"][n] = controllers[n]~domain~freeze; end
  do n over members~allIndexes
    m = members[n]
    f["pc"][n] = .array~of(m~dnsName, m~machineKey, m~skew, m~session, m~controller)
  end
  return f
::method thaw
  expose controllers clock members
  use strict arg f
  clock~advance(f["clock"] - clock~now)
  do n over controllers~allIndexes
    if \f["dc"]~hasIndex(n) then iterate
    self~thawOne(n, f)
    controllers[n]~quarantined = .false
  end
  do n over members~allIndexes
    if f["pc"]~hasIndex(n) then members[n]~recall(f["pc"][n])
  end
/* one controller only, as when somebody restores a snapshot of a virtual
   machine. Its partners will notice */
::method thawOne
  expose controllers
  use strict arg name, f
  c = controllers[name~upper]; up = c~running
  c~stop; c~domain~thaw(f["dc"][name~upper])
  if up then c~start

/* ------------------------------------------------------------ what if */
/* Run the work, see what it did to people, put everything back. work has
   one method, run. Answers an AdImpact; the output is in impact~output */
::method rehearse
  expose controllers
  use strict arg work, controller = ""
  if controller = "" then controller = controllers~allIndexes~sort[1]
  held = self~freeze
  before = .AdPicture~new(controllers[controller~upper]~domain)
  shown = work~run
  self~replicate
  after = .AdPicture~new(controllers[controller~upper]~domain)
  impact = .AdImpact~new(before, after, shown)
  self~thaw(held)
  return impact

/* who exists, who can log on, who is in what, by whatever route */
::class AdPicture public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-28"
::attribute names get
::attribute dns get
::attribute kinds get
::attribute able get
::attribute groups get
::attribute secrets get
::method init
  expose names dns kinds able groups secrets
  use strict arg d
  names = .directory~new; dns = .directory~new; kinds = .directory~new; able = .directory~new
  groups = .directory~new; secrets = .directory~new
  do id over d~ids
    names[id] = d~nameOf(id); dns[id] = d~dnOf(id); kinds[id] = d~kindOf(id)
    if wordpos(kinds[id], "USER COMPUTER") = 0 then iterate
    if d~get(id, "sAMAccountName") <> "" then names[id] = d~get(id, "sAMAccountName")
    able[id] = d~get(id, "enabled") = 1 & \d~isLocked(id)
    secrets[id] = d~get(id, "key")
    set = .directory~new
    do g over d~ancestors(id)~allIndexes; set[g] = d~nameOf(g); end
    groups[id] = set
  end

::class AdImpact public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-28"
::attribute lines get
::attribute output get
::method init
  expose lines output
  use strict arg a, b, output
  lines = .array~new; severe = .array~new
  strong = "Domain Admins,Enterprise Admins,Administrators"
  admins = 0; hadAdmins = 0
  do id over a~dns~allIndexes
    if b~dns~hasIndex(id) then do
      if b~dns[id] \== a~dns[id] then lines~append("MOVED   " a~dns[id] "->" b~dns[id])
      iterate
    end
    lines~append("DELETED " a~dns[id])
  end
  do id over b~dns~allIndexes
    if \a~dns~hasIndex(id) then lines~append("CREATED " b~dns[id])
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
  if hadAdmins > 0, admins = 0 then severe~append("LOCKOUT  nobody is left who can log on as a Domain Admin")
  lines = lines~sort
  do s over severe~sort; lines~append("!!" s); end
  if lines~items = 0 then lines~append("NOTHING  the directory is as it was")
::method severe
  expose lines
  out = .array~new
  do l over lines; if l~left(2) = "!!" then out~append(l~substr(4)); end
  return out
::method string
  expose lines
  return lines~makeString("L", "0a"x)

::requires "AdController.cls"
::requires "AdClient.cls"

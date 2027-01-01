/* AdSites.cls - sites, subnets and site links: which place an address belongs
   to, which controllers answer there, and how often two controllers talk.
   All of it stands in the directory, below CN=Sites,CN=Configuration, so each
   controller judges by its own copy.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */

::class AdSites public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2026-12-30"
::constant DEFAULT "Default-First-Site-Name"
::constant LINK "DEFAULTIPSITELINK"
::attribute domain get
::method init
  expose domain
  use strict arg domain
/* the container of one kind */
::method homeOf class
  use strict arg kind, baseDn                    /* the root domain of the forest has it */
  top = "CN=Sites,CN=Configuration," || baseDn
  if kind = "SUBNET" then return "CN=Subnets," || top
  if kind = "SITELINK" then return "CN=IP,CN=Inter-Site Transports," || top
  return top
/* what the first day of a forest leaves behind */
::method found
  expose domain
  must = .array~of("isCriticalSystemObject TRUE")
  /* a partition of its own: what is granted in the domain stops here */
  config = domain~place("CONTAINER", domain~top, "CN=Configuration", .array~of("isCriticalSystemObject TRUE", "noinherit TRUE"))
  home = domain~place("CONTAINER", config, "CN=Sites", must)
  first = domain~place("SITE", home, "CN=" || self~DEFAULT, .array~new)
  ignore = domain~place("CONTAINER", home, "CN=Subnets", must)
  transports = domain~place("CONTAINER", home, "CN=Inter-Site Transports", must)
  ip = domain~place("CONTAINER", transports, "CN=IP", must)
  ignore = domain~place("SITELINK", ip, "CN=" || self~LINK, .array~of("cost 100", "replInterval 180", "at:" || first 1))

/* ------------------------------------------------------------ names and numbers */
/* a name goes into DNS, so it is made of letters, digits and hyphens */
::method nameFits class
  use strict arg name
  if name = "" | name~length > 63 then return .false
  return name~verify(xrange("a", "z") || xrange("A", "Z") || "0123456789-_") = 0
::method numberOf class
  use strict arg ip
  numeric digits 12
  n = 0; parts = ip~makeArray(".")
  if parts~items <> 4 then return -1
  do p over parts
    if \p~datatype("W") | p~length > 3 then return -1
    if p < 0 | p > 255 then return -1
    n = n * 256 + p
  end
  return n
/* "10.0.20.0/24": the address must be the first of its range */
::method subnetFits class
  use strict arg text
  numeric digits 12
  if text~countStr("/") <> 1 then return .false
  parse var text net "/" bits
  n = self~numberOf(net); if n < 0 | \bits~datatype("W") then return .false
  if bits < 0 | bits > 32 | bits~length > 2 then return .false
  return n // (2 ** (32 - bits)) = 0
::method covers class
  use strict arg subnet, ip
  numeric digits 12
  parse var subnet net "/" bits
  size = 2 ** (32 - bits); n = self~numberOf(ip)
  if n < 0 then return .false
  return n % size = self~numberOf(net) % size
/* the subnet that an address and a mask stand for */
::method subnetOf class
  use strict arg ip, mask
  numeric digits 12
  m = self~numberOf(mask); size = 4294967296 - m; bits = 32; s = size
  do while s > 1; s = s % 2; bits = bits - 1; end
  n = self~numberOf(ip) % size * size
  return n % 16777216 || "." || n % 65536 // 256 || "." || n % 256 // 256 || "." || n // 256 || "/" || bits

/* ------------------------------------------------------------ who is where */
::method idOf
  expose domain
  use strict arg name
  if name = "" then return ""
  id = domain~idByDn("CN=" || .LdapDn~escapeValue(name) || "," || .AdSites~homeOf("SITE", domain~configBase))
  if domain~kindOf(id) <> "SITE" then return ""
  return id
/* the site of an address: the narrowest subnet that holds it. "" = none */
::method of
  expose domain
  use strict arg ip
  best = -1; hit = ""
  if ip = "" then return ""
  do s over domain~ofKind("SUBNET")
    name = domain~nameOf(s); parse var name . "/" bits
    if bits <= best then iterate
    if \.AdSites~covers(name, ip) then iterate
    best = bits; hit = domain~get(s, "inSite")
  end
  if hit = "" then return ""
  if \domain~exists(hit) then return ""
  return domain~nameOf(hit)
/* the site of a controller, by its name */
::method ofServer
  expose domain
  use strict arg name, flat = (domain~netbios)
  id = domain~get(domain~configId, "srv:" || flat || "\" || name)
  if id <> "" then if domain~exists(id) then return domain~nameOf(id)
  if self~idOf(self~DEFAULT) <> "" then return self~DEFAULT
  all = domain~ofKind("SITE"); if all~items = 0 then return self~DEFAULT
  return domain~nameOf(all[1])
/* how soon a controller hears the nearest one of another domain of the forest */
::method paceTo
  expose domain
  use strict arg me, flat
  mine = self~ofServer(me); best = ""; key = "srv:"flat"\"
  do k over domain~factNames(domain~configId)
    if \k~caselessMatch(1, key) then iterate
    w = self~way(mine, self~ofServer(k~substr(key~length + 1), flat)); if w = "" then iterate
    n = w~word(2) * 60; if w~word(3) = 1 then n = 15
    if best = "" | n < best then best = n
  end
  return best
/* site in upper case -> array of the names of its controllers */
::method servers
  expose domain
  out = .directory~new
  do e over domain~directory~entriesOfKind("PRINCIPAL")
    if domain~get(e~entityId, "isdc") <> "TRUE" then iterate
    name = e~loginName~strip("T", "$")~upper; s = self~ofServer(name)~upper
    if \out~hasIndex(s) then out[s] = .array~new
    out[s]~append(name)
  end
  do s over out~allIndexes; out[s] = out[s]~sort; end
  return out
/* The controllers that answer for a site: its own. A site without any is
   looked after by the site that is nearest by the cost of the links; of
   several, the one with the most controllers, then the first by name */
::method answering
  use strict arg site, servers = (self~servers)
  if servers~hasIndex(site~upper) then return servers[site~upper]
  best = ""; who = .array~new
  do s over servers~allIndexes~sort
    if \self~writableIn(servers[s]) then iterate      /* a read-only one looks after its own site only */
    w = self~way(site, s); if w = "" then iterate
    rank = right(w~word(1), 12, 0) right(9999 - servers[s]~items, 4, 0) s
    if best = "" | rank << best then do; best = rank; who = servers[s]; end
  end
  own = .array~new; do n over who; if \self~isReadOnly(n) then own~append(n); end
  return own
::method isReadOnly private
  expose domain
  use strict arg name
  return domain~get(domain~idBySam(name || "$"), "readonly") = "TRUE"
::method writableIn private
  use strict arg names
  do n over names; if \self~isReadOnly(n) then return .true; end
  return .false

/* ------------------------------------------------------------ the links */
/* minutes, as they are used: the nearest multiple of 15, and never below it */
::method minutes class
  use strict arg n
  if n = "" then n = 180
  return min(10080, max(15, (n + 7) % 15 * 15))
/* The cheapest way between two sites, over several links if need be: "cost
   minutes told". The slowest link sets the pace; told is 1 when all links on
   the way pass on changes at once (options 1). "" = no way */
::method way
  expose domain
  use strict arg from, to
  if from~caselessEquals(to) then return "0 0 1"
  a = self~idOf(from); b = self~idOf(to)
  if a = "" | b = "" then return ""
  links = .array~new
  do l over domain~ofKind("SITELINK")
    ends = domain~joinedBy(l); if ends~items < 2 then iterate
    cost = domain~get(l, "cost"); if cost = "" then cost = 100
    o = domain~get(l, "options"); if o = "" then o = 0
    links~append(.array~of(cost, .AdSites~minutes(domain~get(l, "replInterval")), o // 2, ends))
  end
  best = .directory~new; best[a] = "0 0 1"
  do until \better
    better = .false
    do l over links; do here over l[4]
      if \best~hasIndex(here) then iterate
      parse value best[here] with c m told
      c = c + l[1]; m = max(m, l[2]); told = told * l[3]
      do there over l[4]
        if there = here then iterate
        if best~hasIndex(there) then if best[there]~word(1) < c | (best[there]~word(1) = c & best[there]~word(2) <= m) then iterate
        best[there] = c m told; better = .true
      end
    end; end
  end
  if best~hasIndex(b) then return best[b]
  return ""
/* How long until one controller hears another by itself, in seconds: 15 in one
   site or over links that pass on changes at once. "" = never */
::method pace
  use strict arg me, partner
  w = self~way(self~ofServer(me), self~ofServer(partner))
  if w = "" then return ""
  if w~word(3) = 1 then return 15
  return w~word(2) * 60
::method paceText class
  use strict arg seconds
  if seconds = "" then return "never"
  if seconds < 60 then return "within" seconds "seconds"
  return "every" seconds % 60 "minutes"

/* ------------------------------------------------------------ a new controller */
/* The model names a site: it is made if it is not there, with the subnet of
   the controller, and joins the link that all sites have at first. With the
   first controller the default site gets that name. Without a name the
   subnets decide, as when a server is promoted. Answers the site */
::method settle
  expose domain
  use strict arg site, ip, mask, first
  if \.AdSites~nameFits(site) then raise syntax 93.900 array("virtual AD: a site cannot have the name" site)
  named = \site~caselessEquals(self~DEFAULT)
  if \named, \first then do
    hit = self~of(ip); if hit <> "" then return hit
    if self~idOf(site) = "" then return self~ofServer(domain~dcName)
  end
  if \named then return self~DEFAULT
  id = self~idOf(site)
  if id = "", first then do
    id = self~idOf(self~DEFAULT)
    domain~store(id, "place", domain~parentId(id) "CN=" || site)
  end
  if id = "" then do
    id = domain~place("SITE", domain~idByDn(.AdSites~homeOf("SITE", domain~configBase)), "CN=" || site, .array~new)
    link = domain~idByDn("CN=" || self~LINK || "," || .AdSites~homeOf("SITELINK", domain~configBase))
    if link <> "" then domain~store(link, "at:" || id, 1)
  end
  if self~of(ip) = "" then ignore = domain~place("SUBNET", domain~idByDn(.AdSites~homeOf("SUBNET", domain~configBase)), "CN=" || .AdSites~subnetOf(ip, mask), .array~of("inSite" id))
  return domain~nameOf(id)

::requires "src/LdapDn.cls"

/* Ipv6.cls - optional IPv6 overloadable class set, v2.7.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Clean room. Core switch knows only registerIpv6 hook; without
   this module ipv6 commands refuse module-not-loaded by name.
   Subclass Ipv6Service and overload raFor/slaac/dhcpv6Assign/
   ndResolve/aclEval to change behaviour. Deterministic, tick
   based, no sockets. IPv6 has no broadcast and no ARP: ND NS/NA
   to solicited-node multicast, RA/SLAAC, DHCPv6. */

::class Ipv6Addr public
::method expand class
  /* return 8 groups of 4 hex, or "" if invalid */
  use arg a
  a = a~strip~lower
  if a = "" then return ""
  if a~pos(".") > 0 then return "" /* v4-mapped refused by name upstream */
  p = a~pos("::")
  if p > 0 then do
    if a~pos("::", p + 2) > 0 then return ""
    left = a~left(p - 1); right = a~substr(p + 2)
    lg = .array~new; rg = .array~new
    if left \= "" then lg = left~makeArray(":")
    if right \= "" then rg = right~makeArray(":")
    if lg~items + rg~items > 7 then return ""
    groups = .array~new
    do g over lg; groups~append(g); end
    do i = 1 to 8 - lg~items - rg~items; groups~append("0"); end
    do g over rg; groups~append(g); end
  end
  else groups = a~makeArray(":")
  if groups~items \= 8 then return ""
  out = ""
  do g over groups
    if g = "" | g~length > 4 | \g~datatype("X") then return ""
    out = out || right(g, 4, "0")
  end
  return out
::method valid class
  use arg a
  return .Ipv6Addr~expand(a) \= ""
::method normalize class
  use arg a
  e = .Ipv6Addr~expand(a)
  if e = "" then return ""
  groups = .array~new
  do i = 1 to 8
    g = e~substr((i - 1) * 4 + 1, 4)~strip("L", "0")
    if g = "" then g = "0"
    groups~append(g)
  end
  /* longest zero run >=2 -> :: */
  bestStart = 0; bestLen = 0; curStart = 0; curLen = 0
  do i = 1 to 8
    if groups[i] = "0" then do
      if curLen = 0 then curStart = i
      curLen = curLen + 1
      if curLen > bestLen then do; bestLen = curLen; bestStart = curStart; end
    end
    else curLen = 0
  end
  if bestLen < 2 then return groups~makeString("L",":")
  left = ""; right = ""
  do i = 1 to bestStart - 1; left = left || groups[i]":"; end
  do i = bestStart + bestLen to 8; right = right || groups[i]":"; end
  return left~strip("T", ":") || "::" || right~strip("T", ":")
::method prefixOf class
  use arg a, plen
  e = .Ipv6Addr~expand(a)
  if e = "" then return ""
  bits = ""
  do i = 1 to 32; bits = bits || right(e~substr(i,1)~x2b, 4, "0"); end
  bits = bits~left(plen) || copies("0", 128 - plen)
  hex = ""
  do i = 1 to 32; hex = hex || bits~substr((i-1)*4+1, 4)~b2x; end
  groups = .array~new
  do i = 1 to 8; groups~append(hex~substr((i-1)*4+1, 4)); end
  return .Ipv6Addr~normalize(groups~makeString("L",":"))
::method inPrefix class
  use arg a, prefix, plen
  return .Ipv6Addr~prefixOf(a, plen) = .Ipv6Addr~prefixOf(prefix, plen)
::method eui64 class
  /* MAC aa.bbcc.ddee / aa:bb:cc:dd:ee:ff -> IID, U/L bit flipped */
  use arg mac
  m = mac~changestr(".", "")~changestr(":", "")~changestr("-", "")~upper
  if m~length \= 12 | \m~datatype("X") then return ""
  first = m~left(2)~x2d
  if (first // 4) >= 2 then first = first - 2; else first = first + 2
  iid = right(first~d2x, 2, "0") || m~substr(3, 4) || "fffe" || m~right(6)
  s = "::" || (iid~left(4)) || ":" || (iid~substr(5,4)) || ":" || -
    (iid~substr(9,4)) || ":" || (iid~right(4))
  return .Ipv6Addr~normalize(s)~substr(3)
::method linkLocal class
  use arg mac
  iid = .Ipv6Addr~eui64(mac)
  if iid = "" then return ""
  return "fe80::" || iid
::method solicitedNode class
  use arg a
  e = .Ipv6Addr~expand(a)
  if e = "" then return ""
  return "ff02::1:ff" || (e~substr(27, 2)) || ":" || (e~right(4))
::method isLinkLocal class
  use arg a
  e = .Ipv6Addr~expand(a)
  return e~left(3) = "fe8" | e~left(3) = "fe9" | -
    e~left(3) = "fea" | e~left(3) = "feb"
::method withIid class
  use arg prefix, plen, iid
  p = .Ipv6Addr~expand(.Ipv6Addr~prefixOf(prefix, plen))
  i = .Ipv6Addr~expand("::" || iid)
  if p = "" | i = "" then return ""
  groups = .array~new
  do k = 1 to 8
    if k * 16 <= plen then groups~append(p~substr((k-1)*4+1,4))
    else groups~append(i~substr((k-1)*4+1,4))
  end
  return .Ipv6Addr~normalize(groups~makeString("L",":"))

::class Ipv6Host public subclass NetworkEndpoint
::method init
  expose v6addrs v6gateway v6dns dadState dhcpv6State raLog
  use arg name, mac, ip4
  self~init:super(name, mac, ip4, 1, "IPv6 host", "dual-stack")
  v6addrs = .array~new; v6gateway = ""; v6dns = ""
  dadState = "none"; dhcpv6State = "idle"; raLog = .array~new
  v6addrs~append(.Ipv6Addr~linkLocal(mac))
::method v6addrs; expose v6addrs; return v6addrs
::method v6gateway; expose v6gateway; return v6gateway
::method v6dns; expose v6dns; return v6dns
::method linkLocalAddr
  expose v6addrs
  do a over v6addrs; if .Ipv6Addr~isLinkLocal(a) then return a; end
  return ""
::method globalAddr
  expose v6addrs
  do a over v6addrs; if \.Ipv6Addr~isLinkLocal(a) then return a; end
  return ""
::method applyRa
  /* SLAAC: prefix + EUI-64 IID, gateway = RA source link-local.
     managed flag -> DHCPv6 stateful; other-config -> stateless. */
  expose v6addrs v6gateway v6dns dadState dhcpv6State raLog
  use arg ra
  raLog~append(ra["text"])
  if ra["managed"] then do
    dhcpv6State = "solicit-stateful (M flag: address from DHCPv6, not SLAAC)"
    v6gateway = ra["source"]
    return "RA received: M flag set, SLAAC address NOT formed;" -
      "DHCPv6 stateful required, gateway" ra["source"]
  end
  addr = .Ipv6Addr~withIid(ra["prefix"], ra["plen"], -
    .Ipv6Addr~eui64(self~macAddress))
  dadState = "tentative"
  /* DAD: NS to solicited-node multicast, no NA -> unique */
  dadState = "preferred (DAD NS to" .Ipv6Addr~solicitedNode(addr) -
    "unanswered)"
  if \v6addrs~hasItem(addr) then v6addrs~append(addr)
  v6gateway = ra["source"]
  if ra["otherConfig"], ra["dns"] \= "" then v6dns = ra["dns"]
  return "SLAAC" addr "/"ra["plen"] "gateway" v6gateway dadState
::method applyDhcpv6
  expose v6addrs v6dns dhcpv6State
  use arg lease
  if lease["addr"] \= "", \v6addrs~hasItem(lease["addr"]) then -
    v6addrs~append(lease["addr"])
  if lease["dns"] \= "" then v6dns = lease["dns"]
  dhcpv6State = "bound" lease["addr"] "dns" v6dns
  return "DHCPv6" dhcpv6State

::class Ipv6Service public
::method init
  expose unicastRouting ifs routes neighbors acls dhcpPools bindings -
    ospf ospfIfs bgp nat66 raGuardDrops ndDrops tick seed dhcpSeq
  unicastRouting = .false; ifs = .directory~new
  routes = .array~new; neighbors = .directory~new
  acls = .directory~new; dhcpPools = .directory~new
  bindings = .directory~new; ospf = .directory~new
  ospfIfs = .directory~new; bgp = .directory~new
  nat66 = .array~new; raGuardDrops = 0; ndDrops = 0
  tick = 0; seed = 1; dhcpSeq = 256
::method unicastRouting; expose unicastRouting; return unicastRouting
::method ifState
  expose ifs; use arg name
  if \ifs~hasIndex(name) then do
    ifs[name] = .directory~new
    d = ifs[name]
    d["addrs"] = .array~new; d["linkLocal"] = ""; d["enabled"] = .false
    d["raSuppress"] = .false; d["raGuard"] = .false
    d["raGuardTrust"] = .false; d["ndInspection"] = .false
    d["dhcpv6Guard"] = .false; d["dhcpServer"] = ""
    d["aclIn"] = ""; d["aclOut"] = ""; d["managed"] = .false
    d["otherConfig"] = .false; d["dns"] = ""; d["autoconfig"] = .false
  end
  return ifs[name]
::method ensureLinkLocal
  use arg sw, f
  d = self~ifState(f["name"])
  if d["linkLocal"] = "" then -
    d["linkLocal"] = .Ipv6Addr~linkLocal(sw~hwMac)
  d["enabled"] = .true
  return d
::method raFor
  /* overloadable: build RA for interface, or named refusal */
  expose unicastRouting
  use arg sw, f
  d = self~ifState(f["name"])
  if \d["enabled"] then -
    return .nil
  if \unicastRouting then -
    return "no-ra ipv6 unicast-routing off (host gets no SLAAC/gateway)"
  if d["raSuppress"] then return "no-ra ipv6 nd ra suppress on" f["name"]
  do a over d["addrs"]
    parse var a addr "/" plen
    if \.Ipv6Addr~isLinkLocal(addr) then do
      ra = .directory~new
      ra["prefix"] = .Ipv6Addr~prefixOf(addr, plen); ra["plen"] = plen
      ra["source"] = d["linkLocal"]; ra["managed"] = d["managed"]
      ra["otherConfig"] = d["otherConfig"]; ra["dns"] = d["dns"]
      ra["text"] = "RA from" d["linkLocal"] "prefix" ra["prefix"]"/"plen -
        "M="d["managed"] "O="d["otherConfig"] "lifetime 1800"
      return ra
    end
  end
  return "no-ra no global prefix on" f["name"]
::method sendRa
  use arg sw, ifaceName, host
  f = sw~ifaceByName(ifaceName)
  if f = .nil then return "% No such interface" ifaceName
  ra = self~raFor(sw, f)
  if ra = .nil then return "% IPv6 not enabled on" ifaceName
  if ra~class = .String then return ra
  return host~applyRa(ra)
::method rogueRa
  /* RA arriving on a host port: RA guard drops it by name */
  expose raGuardDrops
  use arg sw, ifaceName, roguePrefix, rogueSource
  d = self~ifState(ifaceName)
  if d["raGuard"], \d["raGuardTrust"] then do
    raGuardDrops = raGuardDrops + 1
    return "DROP ra-guard rogue RA" roguePrefix "from" rogueSource -
      "on" ifaceName "(host port; legitimate router port needs trust)"
  end
  return "RA accepted" roguePrefix "from" rogueSource "on" ifaceName -
    "(no RA guard: hosts would SLAAC rogue prefix/gateway)"
::method dhcpv6Assign
  /* overloadable */
  expose dhcpPools dhcpSeq bindings
  use arg poolName, host
  if \dhcpPools~hasIndex(poolName) then -
    return "% No DHCPv6 pool" poolName
  p = dhcpPools[poolName]
  dhcpSeq = dhcpSeq + 1
  addr = .Ipv6Addr~withIid(p["prefix"], p["plen"], (dhcpSeq~d2x))
  lease = .directory~new
  lease["addr"] = addr; lease["dns"] = p["dns"]
  bindings[addr] = host~macAddress
  return host~applyDhcpv6(lease) "pool" poolName
::method ndResolve
  /* overloadable: NS to solicited-node multicast, NA reply.
     No broadcast, no ARP in IPv6. */
  expose neighbors
  use arg addr, mac, ifaceName
  if \.Ipv6Addr~valid(addr) then return "% Invalid IPv6 address" addr
  neighbors[addr] = .directory~new
  neighbors[addr]["mac"] = mac; neighbors[addr]["iface"] = ifaceName
  neighbors[addr]["state"] = "REACHABLE"
  return "NS ->" .Ipv6Addr~solicitedNode(addr) "(solicited-node multicast," -
    "not broadcast/ARP); NA" addr "is-at" mac "REACHABLE"
::method naSpoof
  expose bindings ndDrops
  use arg sw, ifaceName, addr, claimedMac
  d = self~ifState(ifaceName)
  if d["ndInspection"] then do
    if bindings~hasIndex(addr), bindings[addr] \= claimedMac then do
      ndDrops = ndDrops + 1
      return "DROP nd-inspection spoofed NA" addr "claimed" claimedMac -
        "binding" bindings[addr] "(first-hop security)"
    end
    if \bindings~hasIndex(addr) then do
      ndDrops = ndDrops + 1
      return "DROP nd-inspection NA" addr "no binding (static host" -
        "disappears, DAI-style)"
    end
  end
  return self~ndResolve(addr, claimedMac, ifaceName)
::method aclEval
  /* overloadable */
  expose acls
  use arg aclName, proto, src, dst
  if aclName = "" then return "PERMIT no-aclv6"
  if \acls~hasIndex(aclName) then -
    return "PERMIT aclv6-missing" aclName "(fail-open, named)"
  do r over acls[aclName]
    if r["proto"] = "ipv6" | r["proto"] = proto then do
      if self~aclAddrMatch(r["src"], src), -
         self~aclAddrMatch(r["dst"], dst) then do
        r["hits"] = r["hits"] + 1
        return r["action"]~upper "aclv6" aclName "seq" r["seq"] -
          "hits" r["hits"]
      end
    end
  end
  return "DENY aclv6" aclName "implicit deny any any"
::method aclAddrMatch
  use arg pat, addr
  if pat = "any" then return .true
  parse var pat p "/" plen
  if plen = "" then return .Ipv6Addr~normalize(p) = .Ipv6Addr~normalize(addr)
  return .Ipv6Addr~inPrefix(addr, p, plen)
::method packet
  expose unicastRouting
  use arg sw, inIf, proto, src, dst
  d = self~ifState(inIf)
  v = self~aclEval(d["aclIn"], proto, src, dst)
  if v~word(1) = "DENY" then return "DROP" v
  if \unicastRouting then -
    return "DROP ipv6 unicast-routing off (forwarding disabled; " -
      "interface address alone does not route)"
  /* NAT66/NPT rewrite */
  out = dst; srcOut = src
  do n over self~nat66List()
    if .Ipv6Addr~inPrefix(src, n["inside"], n["plen"]) then do
      e = .Ipv6Addr~expand(src)~right(16)
      iid = (e~left(4)) || ":" || (e~substr(5,4)) || ":" || (e~substr(9,4)) || ":" || (e~right(4))
      srcOut = .Ipv6Addr~withIid(n["outside"], n["plen"], iid)
      return "FORWARD nptv6" src "->" srcOut "dst" dst -
        "(prefix rewrite, checksum-neutral; NAT66 stateful not used)"
    end
  end
  return "FORWARD ipv6" proto src "->" dst "via" inIf v
::method nat66List; expose nat66; return nat66
::method ping6
  expose unicastRouting neighbors
  use arg sw, dst
  if \.Ipv6Addr~valid(dst) then -
    return "% Invalid IPv6 address" dst "(ping ipv6 needs IPv6 literal)"
  o = "Sending 5, 100-byte ICMPv6 Echos to" dst
  if .Ipv6Addr~isLinkLocal(dst) then -
    return o || "0a"x || "% Link-local destination needs egress" -
      "interface: ping ipv6" dst "%<interface> (zone id)"
  /* own address? */
  do name over self~ifsKeys()
    d = self~ifState(name)
    do a over d["addrs"]
      parse var a addr "/" .
      if .Ipv6Addr~normalize(addr) = .Ipv6Addr~normalize(dst) then -
        return o || "0a"x || "!!!!!" || "0a"x || -
          "Success rate is 100 percent (5/5) own" name
    end
    if .Ipv6Addr~normalize(d["linkLocal"]) = -
       .Ipv6Addr~normalize(dst) then -
      return o || "0a"x || "!!!!!" || "0a"x || -
        "Success rate is 100 percent (5/5) own link-local" name
  end
  if neighbors~hasIndex(.Ipv6Addr~normalize(dst)) then -
    return o || "0a"x || "!!!!!" || "0a"x || -
      "Success rate is 100 percent (5/5) neighbor REACHABLE"
  do r over self~routesList()
    if .Ipv6Addr~inPrefix(dst, r["prefix"], r["plen"]) then do
      if \unicastRouting then -
        return o || "0a"x || "....." || "0a"x || -
          "Success rate is 0 percent (0/5) ipv6 unicast-routing off"
      return o || "0a"x || "!!!!!" || "0a"x || -
        "Success rate is 100 percent (5/5) via" r["nextHop"] r["iface"]
    end
  end
  return o || "0a"x || "....." || "0a"x || -
    "Success rate is 0 percent (0/5) % No IPv6 route to" dst
::method ifsKeys; expose ifs; return ifs~allIndexes
::method routesList; expose routes; return routes

::method handle
  /* pat/toks from session; curIf directory or .nil; line raw */
  expose unicastRouting dhcpPools acls ospf ospfIfs bgp nat66 routes neighbors
  use arg pat, toks, sw, curIf, line
  select
    when pat = "ipv6 unicast-routing" then do
      unicastRouting = .true
      return "ipv6 unicast-routing on (forwarding + RA enabled)"
    end
    when pat = "no ipv6 unicast-routing" then do
      unicastRouting = .false
      return "% ipv6 unicast-routing off: addresses stay, forwarding/RA stop"
    end
    when pat = "ipv6 route * * *" | pat = "ipv6 route * *" then do
      tmp = toks[3]; parse var tmp prefix "/" plen
      if plen = "" then plen = 128
      if \.Ipv6Addr~valid(prefix) then -
        return "% Invalid IPv6 prefix" toks[3]
      r = .directory~new
      r["prefix"] = .Ipv6Addr~prefixOf(prefix, plen); r["plen"] = plen
      r["nextHop"] = toks[4]; r["iface"] = ""
      if toks~items > 4 then r["iface"] = toks[5]
      if .Ipv6Addr~isLinkLocal(toks[4]), r["iface"] = "" then -
        return "% Link-local next-hop" toks[4] -
          "requires egress interface: ipv6 route" toks[3] toks[4] "<interface>"
      routes~append(r)
      return "S "r["prefix"]"/"plen "via" r["nextHop"] r["iface"]
    end
    when pat = "ipv6 dhcp pool *" then do
      p = .directory~new
      p["prefix"] = ""; p["plen"] = 64; p["dns"] = ""
      dhcpPools[toks[4]] = p
      return "ipv6 dhcp pool" toks[4] "(address prefix / dns-server next)"
    end
    when pat = "address prefix *" then do
      /* last pool created */
      name = dhcpPools~allIndexes~sort~lastItem
      tmp = toks[3]; parse var tmp prefix "/" plen
      dhcpPools[name]["prefix"] = prefix; dhcpPools[name]["plen"] = plen
      return "DHCPv6 pool" name "prefix" toks[3]
    end
    when pat = "dns-server *" then do
      name = dhcpPools~allIndexes~sort~lastItem
      dhcpPools[name]["dns"] = toks[2]
      return "DHCPv6 pool" name "dns-server" toks[2]
    end
    when pat = "ipv6 access-list * * * * *" then do
      /* ipv6 access-list NAME permit|deny proto src dst */
      name = toks[3]
      if \acls~hasIndex(name) then acls[name] = .array~new
      r = .directory~new
      r["action"] = toks[4]; r["proto"] = toks[5]
      r["src"] = toks[6]; r["dst"] = toks[7]; r["hits"] = 0
      r["seq"] = (acls[name]~items + 1) * 10
      acls[name]~append(r)
      return "aclv6" name "seq" r["seq"] toks[4] toks[5] toks[6] toks[7]
    end
    when pat = "ipv6 router ospf *" then do
      ospf["pid"] = toks[4]
      if \unicastRouting then -
        return "% OSPFv3 process" toks[4] "configured but ipv6" -
          "unicast-routing off: no adjacency, no routes"
      return "router ospfv3" toks[4] "(ipv6 ospf <pid> area on interfaces)"
    end
    when pat = "router-id *" then do
      ospf["routerId"] = toks[2]
      return "OSPFv3 router-id" toks[2] "(still IPv4-shaped 32-bit)"
    end
    when pat = "router bgp *" then do
      bgp["asn"] = toks[3]; bgp["defaultIpv4"] = .true
      bgp["afIpv6"] = .false; bgp["neighbors"] = .directory~new
      return "router bgp" toks[3]
    end
    when pat = "no bgp default ipv4-unicast" then do
      bgp["defaultIpv4"] = .false
      return "% no bgp default ipv4-unicast: neighbors now need" -
        "explicit activate in each address-family or session never comes up"
    end
    when pat = "bgp neighbor * remote-as *" then do
      if bgp["neighbors"] = .nil then bgp["neighbors"] = .directory~new
      n = .directory~new
      n["remoteAs"] = toks[5]; n["activated6"] = .false
      n["activated4"] = bgp["defaultIpv4"]
      bgp["neighbors"][toks[3]] = n
      return "neighbor" toks[3] "remote-as" toks[5]
    end
    when pat = "address-family ipv6" then do
      bgp["afIpv6"] = .true
      return "address-family ipv6 unicast (neighbor <ip> activate here)"
    end
    when pat = "neighbor * activate" then do
      if bgp["neighbors"] = .nil | -
         \bgp["neighbors"]~hasIndex(toks[2]) then -
        return "% No BGP neighbor" toks[2]
      if bgp["afIpv6"] then bgp["neighbors"][toks[2]]["activated6"] = .true
      return "neighbor" toks[2] "activate ipv6"
    end
    when pat = "exit-address-family" then do
      bgp["afIpv6"] = .false; return ""
    end
    when pat = "ipv6 nat prefix * *" then do
      /* ipv6 nat prefix inside/64 outside/64 : NPTv6 */
      tmp = toks[4]; parse var tmp inside "/" plen
      tmp = toks[5]; parse var tmp outside "/" .
      n = .directory~new
      n["inside"] = inside; n["outside"] = outside; n["plen"] = plen
      nat66~append(n)
      return "NPTv6" toks[4] "<->" toks[5] -
        "(NAT66 stateful discouraged; prefix rewrite named)"
    end
    when pat = "clear ipv6 neighbors" then do
      neighbors~empty
      return "IPv6 neighbor cache cleared (ND, not ARP)"
    end
    otherwise nop
  end
  /* config-if */
  if curIf = .nil then return "% Invalid input (ipv6) at '^' marker."
  d = self~ifState(curIf["name"])
  select
    when pat = "ipv6 enable" then do
      self~ensureLinkLocal(sw, curIf)
      return curIf["name"] "link-local" d["linkLocal"] "(EUI-64)"
    end
    when pat = "ipv6 address * link-local" then do
      if \.Ipv6Addr~isLinkLocal(toks[3]) then -
        return "% Link-local address must be fe80::/10:" toks[3]
      d["linkLocal"] = .Ipv6Addr~normalize(toks[3]); d["enabled"] = .true
      return curIf["name"] "link-local" d["linkLocal"]
    end
    when pat = "ipv6 address autoconfig" then do
      self~ensureLinkLocal(sw, curIf); d["autoconfig"] = .true
      return curIf["name"] "SLAAC autoconfig (needs RA; unicast-routing" -
        "on the router, not here)"
    end
    when pat = "ipv6 address *" then do
      tmp = toks[3]; parse var tmp addr "/" plen
      if plen = "" then plen = 64
      if \.Ipv6Addr~valid(addr) then -
        return "% Invalid IPv6 address" toks[3]
      self~ensureLinkLocal(sw, curIf)
      a = .Ipv6Addr~normalize(addr)"/"plen
      if \d["addrs"]~hasItem(a) then d["addrs"]~append(a)
      if \unicastRouting then -
        return curIf["name"] a "link-local" d["linkLocal"] -
          "% warning: ipv6 unicast-routing off, no RA/forwarding"
      return curIf["name"] a "link-local" d["linkLocal"]
    end
    when pat = "no ipv6 address *" then do
      tmp = toks[4]; parse var tmp addr "/" plen
      if plen = "" then plen = 64
      a = .Ipv6Addr~normalize(addr)"/"plen
      d["addrs"]~removeItem(a)
      return "removed" a "from" curIf["name"]
    end
    when pat = "ipv6 nd ra suppress" then do
      d["raSuppress"] = .true; return "RA suppressed on" curIf["name"]
    end
    when pat = "no ipv6 nd ra suppress" then do
      d["raSuppress"] = .false; return "RA enabled on" curIf["name"]
    end
    when pat = "ipv6 nd managed-config-flag" then do
      d["managed"] = .true
      return "M flag: hosts use DHCPv6 stateful, not SLAAC address"
    end
    when pat = "ipv6 nd other-config-flag" then do
      d["otherConfig"] = .true
      return "O flag: SLAAC address + DHCPv6 stateless options"
    end
    when pat = "ipv6 nd raguard" then do
      d["raGuard"] = .true
      return "RA guard on" curIf["name"] "(host port)"
    end
    when pat = "ipv6 nd raguard trust" then do
      d["raGuard"] = .true; d["raGuardTrust"] = .true
      return "RA guard trust on" curIf["name"] "(router port)"
    end
    when pat = "ipv6 nd inspection" then do
      d["ndInspection"] = .true
      return "ND inspection on" curIf["name"] "(first-hop security)"
    end
    when pat = "ipv6 dhcp guard" then do
      d["dhcpv6Guard"] = .true
      return "DHCPv6 guard on" curIf["name"]
    end
    when pat = "ipv6 dhcp server *" then do
      d["dhcpServer"] = toks[4]
      return "DHCPv6 server pool" toks[4] "on" curIf["name"]
    end
    when pat = "ipv6 traffic-filter * in" then do
      d["aclIn"] = toks[3]; return "aclv6" toks[3] "in on" curIf["name"]
    end
    when pat = "ipv6 traffic-filter * out" then do
      d["aclOut"] = toks[3]; return "aclv6" toks[3] "out on" curIf["name"]
    end
    when pat = "ipv6 ospf * area *" then do
      ospfIfs[curIf["name"]] = toks[5]
      self~ensureLinkLocal(sw, curIf)
      if \unicastRouting then -
        return "% OSPFv3 on" curIf["name"] "area" toks[5] -
          "but ipv6 unicast-routing off: adjacency never forms"
      return "OSPFv3" curIf["name"] "area" toks[5] -
        "via link-local" d["linkLocal"] "(not global address)"
    end
    otherwise return "% Invalid input (ipv6) at '^' marker."
  end
::method showIpv6
  expose unicastRouting ifs routes neighbors acls dhcpPools ospf ospfIfs bgp nat66 raGuardDrops ndDrops
  use arg pat, toks, sw
  select
    when pat = "show ipv6 interface brief" | pat = "show ipv6 interface" then do
      o = "IPv6 unicast-routing:" unicastRouting
      do f over sw~ifaces
        d = self~ifState(f["name"])
        if \d["enabled"] then iterate
        o = o || "0a"x || f["name"] "up/up" -
          "FE80:: link-local" d["linkLocal"]
        do a over d["addrs"]; o = o || "0a"x || "    "a; end
        if f["ip"] \= "" then -
          o = o || "0a"x || "    IPv4" f["ip"] "(dual-stack)"
      end
      if o~pos("link-local") = 0 then -
        o = o || "0a"x || "% No IPv6-enabled interfaces (ipv6 enable/address per interface)"
      return o
    end
    when pat = "show ipv6 route" then do
      o = "IPv6 Routing Table (unicast-routing" unicastRouting")"
      do name over ifs~allIndexes~sort
        d = ifs[name]
        do a over d["addrs"]
          parse var a addr "/" plen
          o = o || "0a"x || "C " .Ipv6Addr~prefixOf(addr, plen)"/"plen -
            "directly connected" name
          o = o || "0a"x || "L "addr"/128" "directly connected" name
        end
      end
      do r over routes
        o = o || "0a"x || "S "r["prefix"]"/"r["plen"] -
          "via" r["nextHop"] r["iface"]
      end
      return o
    end
    when pat = "show ipv6 neighbors" then do
      o = "IPv6 Neighbor Cache (ND NS/NA, no ARP, no broadcast)"
      do a over neighbors~allIndexes~sort
        n = neighbors[a]
        o = o || "0a"x || a n["mac"] n["state"] n["iface"]
      end
      if neighbors~items = 0 then o = o || "0a"x || "% empty"
      return o
    end
    when pat = "show ipv6 access-list" then do
      o = "IPv6 access lists"
      do name over acls~allIndexes~sort
        o = o || "0a"x || "IPv6 access list" name
        do r over acls[name]
          o = o || "0a"x || "    seq" r["seq"] r["action"] r["proto"] -
            r["src"] r["dst"] "("r["hits"]" matches)"
        end
        o = o || "0a"x || "    implicit deny any any"
      end
      return o
    end
    when pat = "show ipv6 dhcp pool" | pat = "show ipv6 dhcp binding" then do
      o = "DHCPv6 pools"
      do name over dhcpPools~allIndexes~sort
        p = dhcpPools[name]
        o = o || "0a"x || name p["prefix"]"/"p["plen"] "dns" p["dns"]
      end
      return o
    end
    when pat = "show ipv6 ospf neighbor" then do
      if \unicastRouting then -
        return "% OSPFv3 down: ipv6 unicast-routing off"
      o = "OSPFv3 neighbors (adjacency over link-local)"
      do name over ospfIfs~allIndexes~sort
        d = self~ifState(name)
        o = o || "0a"x || name "area" ospfIfs[name] "FULL via" d["linkLocal"]
      end
      if ospfIfs~items = 0 then o = o || "0a"x || "% none (ipv6 ospf <pid> area <n> per interface)"
      return o
    end
    when pat = "show bgp ipv6 unicast summary" then do
      o = "BGP IPv6 unicast summary AS" bgp["asn"]
      if bgp["neighbors"] \= .nil then -
        do ip over bgp["neighbors"]~allIndexes~sort
          n = bgp["neighbors"][ip]
          if n["activated6"] then st = "Established"
          else st = "Idle (not activated in address-family ipv6)"
          o = o || "0a"x || ip "remote-as" n["remoteAs"] st
        end
      return o
    end
    when pat = "show ipv6 nat translations" then do
      o = "NPTv6 translations (NAT66 stateful not configured)"
      do n over nat66
        o = o || "0a"x || n["inside"]"/"n["plen"] "<->" n["outside"]"/"n["plen"]
      end
      return o
    end
    when pat = "show ipv6 first-hop-security" then do
      return "RA guard drops" raGuardDrops "ND inspection drops" ndDrops
    end
    otherwise return "% Invalid show ipv6"
  end
::method runningLines
  expose unicastRouting ifs dhcpPools acls ospf bgp nat66 routes
  o = .array~new
  if unicastRouting then o~append("ipv6 unicast-routing")
  do name over dhcpPools~allIndexes~sort
    p = dhcpPools[name]
    o~append("ipv6 dhcp pool" name)
    if p["prefix"] \= "" then o~append(" address prefix" p["prefix"]"/"p["plen"])
    if p["dns"] \= "" then o~append(" dns-server" p["dns"])
  end
  do name over acls~allIndexes~sort
    do r over acls[name]
      o~append("ipv6 access-list" name r["action"] r["proto"] r["src"] r["dst"])
    end
  end
  do r over routes
    o~append("ipv6 route" r["prefix"]"/"r["plen"] r["nextHop"] r["iface"])
  end
  do n over nat66
    o~append("ipv6 nat prefix" n["inside"]"/"n["plen"] n["outside"]"/"n["plen"])
  end
  return o

::requires "NetworkEndpoint.cls"

/* AdController.cls - a virtual domain controller: a machine on the switch
   with one copy of the domain.
     53/udp        DNS: A and SRV records of the domain (estate DNS server)
     88/tcp        logon                       our own simple form
     135/tcp       where is the directory's port?          our own form
     49667/tcp     replication, RID pools                  our own form
     389/tcp       LDAP: the estate's real server, real LDAP bytes
     464/tcp       a person changes the own password
     9389/tcp      AD web services: where AD PowerShell goes. The same LDAP
                   here, not Microsoft's SOAP
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

::class AdController subclass TcpEndpoint public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::constant RPC_PORT 49667
::attribute domain get
::attribute net get
::attribute events get                       /* the security log */
::attribute voucher get                      /* asks a writable controller, when this one is read-only */
::attribute running get
::attribute wall                             /* the firewall of this machine (Fable's CageWall), or .nil */
::attribute waker                            /* asked before each piece of work; .nil: nobody */
::attribute quarantined                      /* it was put back to an old copy, and a partner noticed */
::attribute catalog get                      /* the part of the whole forest that a global catalog holds */
::attribute strangers                        /* who asked from an address on no subnet: "time address name" */
::attribute links                            /* partner -> directory of the last results */
::method init
  expose domain net zone zoneUsn zoneGeneration associations running links keyMark quarantined waker strangers catalog zoneStamp voucher events
  use strict arg domain, mac, ip, vlan, gateway = "", mask = "255.255.255.0"
  self~init:super(domain~dcName, mac, ip, vlan, "Windows Server", "Host"); self~wall = .nil
  net = .AdNet~new(self, ip, gateway, mask)
  zone = .nil; zoneUsn = -1; zoneGeneration = -1; associations = .set~new; running = .false; links = .directory~new
  keyMark = 0; quarantined = .false; waker = .nil; strangers = .array~new; catalog = .AdCatalog~new(domain); zoneStamp = 0; voucher = .AdVoucher~new(self); events = .AdEvents~new(domain); domain~watcher = events
::method start
  expose domain running
  self~listen(389, .AdLdapPort~new(self, 389, .false))
  self~listen(9389, .AdLdapPort~new(self, 9389, .true))
  self~listen(88, .AdLinePort~new(self, "LOGON"))
  self~listen(464, .AdLinePort~new(self, "KPASSWD"))
  self~listen(135, .AdLinePort~new(self, "MAP"))
  self~listen(445, .AdLinePort~new(self, "SYSVOL"))
  self~listen(self~RPC_PORT, .AdLinePort~new(self, "REPLICA"))
  running = .true
/* the directory service stops; the machine, and its DNS, still run */
::method stop
  expose running
  do port over .array~of(389, 9389, 3268, 88, 464, 135, 445, self~RPC_PORT); self~listen(port, .nil); end
  self~hangUp
  running = .false
/* Each LDAP conversation is a thread of the real server that waits for
   bytes. A program must end them, or it will not end itself. */
::method hangUp
  expose associations
  do a over associations~makeArray; a~finish; end
  associations = .set~new
::method associate
  expose associations
  use strict arg a
  associations~put(a)
::method dissociate
  expose associations
  use strict arg a
  a~finish
  if associations~hasItem(a) then associations~remove(a)

/* has it a copy of the domain? A new controller asks its founder first */
::method awake
  expose domain waker
  if domain~top <> "" then do; self~servesCatalog; return .true; end
  if waker \== .nil then waker~wake
  return domain~top <> ""

/* ------------------------------------------------------------ the global catalog */
/* It answers at port 3268 only when it holds a part of every domain */
::method servesCatalog
  expose domain catalog running
  is = domain~get(domain~idBySam(domain~dcName || "$"), "isgc") = "TRUE"
  if \is then catalog~drop
  if is then is = catalog~lacks~items = 0
  if \running then return is
  open = self~listeners~hasIndex(3268); if open then open = self~listeners[3268] \== .nil
  if is, \open then self~listen(3268, .AdLdapPort~new(self, 3268, .false, .AdCatalogConversation~new(domain, catalog)))
  if \is, open then self~listen(3268, .nil)
  return is
::method isCatalog
  expose domain
  return domain~get(domain~idBySam(domain~dcName || "$"), "isgc") = "TRUE"
/* everything that this controller wants from another domain. 0 or 1722 */
::method pullForest
  use strict arg dns
  code = self~pullConfig(dns); if code = 0, self~isCatalog then code = self~pullPart(dns)
  return code
/* what has changed in the configuration of the forest, from whichever
   controller of that domain answers; how far we know each is in the question */
::method pullConfig
  expose domain
  use strict arg dns
  have = ""; do p over domain~watermarks~allIndexes~sort; if p~left(1) = "@" then have = have p"="domain~watermarks[p]; end
  a = self~askForest(dns, "CONFIG" domain~dcName || have); if a == .nil then return 1722
  parse value a[a~items] with . yes who upTo; if yes <> "OK" then return 1722
  a~delete(a~items); domain~learn("@"who, a, upTo)
  return 0
/* fetch the part of another domain. Answers 0 or 1722 */
::method pullPart
  expose domain net catalog
  use strict arg dns
  mark = "-"; if catalog~held~hasIndex(dns) then mark = catalog~held[dns][1]
  a = self~askForest(dns, "PARTIAL" mark); if a == .nil then return 1722
  parse value a[a~items] with . yes new site; if yes <> "OK" then return 1722
  if new = mark then catalog~same(dns, domain~time, site)
  else do; a~delete(a~items); catalog~take(dns, new, a, domain~time, site); end
  ignore = self~servesCatalog
  return 0
/* one line to some controller of a domain of this forest, or .nil */
::method askForest private
  expose domain net
  use strict arg dns, what, owner = ("_ldap._tcp.dc._msdcs."dns)
  rows = net~lookup(owner, "SRV"); if rows~isA(.String) then return .nil
  do row over rows~sort
    ip = net~lookup(row~word(4)); if ip~isA(.String) then iterate; if ip[1] = self~ipAddress then iterate
    s = self~dial(ip[1]); if s~isA(.String) then iterate
    a = s~ask("FOREST" self~forestSeal(what) what); s~close
    if a \== .nil then if a[a~items]~word(2) = "OK" then return a
  end
  return .nil
::method forestSeal private
  expose domain
  use strict arg what, now = (self~domain~time)
  return now .DirectoryCanonical~hash(domain~get(domain~top, "forestKey")":"now":"what)
::method forestAnswer private
  expose domain catalog
  use strict arg rest
  parse var rest now mac what
  if abs(now - domain~time) > domain~ALLOWED_SKEW | self~forestSeal(what, now)~word(2) \== mac then return .array~of("END NO ACCESS")
  parse var what verb more
  if verb = "CONFIG" then do
    parse var more who have; since = 0; me = "@"domain~dcName"="
    do h over have~makeArray(" "); if h~abbrev(me) then since = h~substr(me~length + 1); end
    return domain~configSince(since, who)~~append("END OK" domain~dcName domain~usn)
  end
  if verb = "PARTIAL" then do
    mark = domain~dcName":"domain~usn":"domain~generation; site = self~siteHere(domain~dcName)
    if more = mark then return .array~of("END OK" mark site)
    return catalog~lines~~append("END OK" mark site)
  end
  if verb = "UNIVERSAL" then do
    if \self~servesCatalog then return .array~of("END NO CATALOG")
    return .array~of("END OK" catalog~universals(more))
  end
  return .array~of("END NO WHAT")
/* The universal groups of other domains that hold somebody of ours. Nobody
   signs on in a forest of several domains without this answer; only the
   Administrator does, or there would be no way to mend it. */
::method universals private
  expose domain catalog
  use strict arg id
  if domain~forest~items < 2 | domain~kindOf(id) <> "USER" then return ""
  sids = domain~sidsOf(id)
  if self~servesCatalog then return catalog~universals(sids)
  a = self~askForest("", "UNIVERSAL" sids, "_ldap._tcp.gc._msdcs."domain~forestRoot)
  if a \== .nil then return a[a~items]~subWord(3)
  if domain~get(id, "rid") = 500 then return ""
  return "NO-GC"

/* ------------------------------------------------------------ DNS */
/* Does the firewall let this frame in? It looks at what begins something: the
   first packet of a connection, a ping, a question to DNS or to the locator.
   Answers to what this machine asked come in. A refusal is silence */
::method letsIn private
  use strict arg frame
  if \self~wall~active | frame["dstIp"] <> self~ipAddress then return .true
  kind = ""; p = frame["payload"]
  select
    when p = "tcp-syn" then kind = "tcp"
    when p~left(5) = "TCP1 " then do; s = .TcpSegment~decode(p); if s \== .nil then if .TcpSegment~hasFlag(s["flags"], "SYN"), \.TcpSegment~hasFlag(s["flags"], "ACK") then kind = "tcp"; end
    when p = "echo-request" then kind = "icmp"
    when frame["proto"] = "udp", wordpos(frame["dstPort"], "53 389") > 0 then kind = "udp"
    otherwise nop
  end
  if kind = "" then return .true
  return self~wall~verdict(kind, frame["srcIp"], frame["dstPort"]) = "allow"
::method receiveFrame
  use arg frame
  if self~variedOff then return "DROP endpoint-varied-off" self~name
  if self~wall \== .nil then if \self~letsIn(frame) then return "DROP firewall" self~name
  if self~queueDepth > 200 then self~clearQueue
  if frame["proto"] = "tcp", frame["payload"] = "tcp-syn", frame["dstIp"] = self~ipAddress, wordpos(frame["dstMac"]~upper, self~macAddress "FFFF.FFFF.FFFF") > 0 then do
    /* the port test of the switch package's hosts: a word, not TCP */
    word = "tcp-rst"; h = self~listeners[frame["dstPort"]]
    if h \== .nil then word = "tcp-syn-ack"
    return self~sendFrame(frame["srcMac"], "tcp", self~ipAddress, frame["srcIp"], frame["dstPort"], 64, "", word)
  end
  if frame["proto"] = "udp", frame["dstPort"] = 123, frame["dstIp"] = self~ipAddress, wordpos(frame["dstMac"]~upper, self~macAddress "FFFF.FFFF.FFFF") > 0 then do
    dg = .UdpDatagram~decode(frame["payload"]); if dg == .nil then return self~receiveFrame:super(frame)
    reply = self~timeReply(dg["data"]); if reply == .nil then return "DROP ntp-no-answer" self~name
    return self~sendFrame(frame["srcMac"], "udp", self~ipAddress, frame["srcIp"], dg["srcPort"], .UdpDatagram~frameSize(reply), "", .UdpDatagram~encode(123, reply))
  end
  if frame["proto"] <> "udp" | frame["dstPort"] <> 53 | frame["dstIp"] <> self~ipAddress | wordpos(frame["dstMac"]~upper, self~macAddress "FFFF.FFFF.FFFF") = 0 then return self~receiveFrame:super(frame)
  if \self~awake then return "DROP dns-not-ready" self~name
  p = frame["payload"]
  if p~left(10) = "dns-query:" then do     /* the token form of the switch package's hosts */
    host = p~substr(11); ip = self~addressOf(host); own = "."self~domain~dnsName
    if ip = "", ("."host~strip("T", "."))~lower~right(own~length) <> own then do; far = self~net~lookup(host); if far~isA(.Array) then if far~items > 0 then ip = far[1]; end
    if ip = "" then word = "dns-nxdomain:" || host
    else word = "dns-answer:" || host || ":" || ip
    return self~sendFrame(frame["srcMac"], "udp", self~ipAddress, frame["srcIp"], 50000, 64, "", word)
  end
  dg = .UdpDatagram~decode(p)
  if dg == .nil then return self~receiveFrame:super(frame)
  reply = self~resolve(dg["data"])
  if reply == .nil then return "DROP dns-not-a-query"
  return self~sendFrame(frame["srcMac"], "udp", self~ipAddress, frame["srcIp"], dg["srcPort"], .UdpDatagram~frameSize(reply), "", .UdpDatagram~encode(53, reply))
/* the time of this controller, right or wrong. Stratum 1 is the PDC emulator of
   the first domain; each step away from it is one more */
::method timeReply
  expose domain
  use strict arg ask
  if \self~awake then return .nil
  n = 1; up = domain~dnsName; ref = "LOCL"
  do 20 while up <> "-" & up <> ""
    here = up; up = "-"; do row over domain~forest; if row~word(1) = here then up = row~word(4); end
    if up <> "-" & up <> "" then n = n + 1
  end
  if \domain~policy("fsmoPdc")~caselessEquals(domain~dcName) then n = n + 1
  if n > 1 then do; ref = ""; ip = self~addressOf(domain~policy("fsmoPdc")~lower"."domain~dnsName); if ip <> "", ip <> self~ipAddress then do p over ip~makeArray("."); ref = ref || d2c(p, 1); end; end
  return .AdTime~answer(ask, domain~time, n, ref)
/* our own zone, or a conditional forwarder that names the zone asked for */
::method resolve
  expose domain net
  use strict arg ask
  name = .AdNet~nameText(ask~substr(13))~lower~strip("T", ".")
  /* the longest name wins: a child zone stands below ours */
  top = domain~dnsName; zone = ""; if name = top | name~right(top~length + 1) = "."top then zone = top
  do k over domain~factNames(domain~top)
    if k~left(4) <> "fwd:" then iterate
    f = k~substr(5); if name = f | name~right(f~length + 1) = "."f then if f~length > zone~length then if domain~get(domain~top, k) <> "" then zone = f
  end
  if zone <> "", zone <> top then do
    k = "fwd:"zone
    do ip over domain~get(domain~top, k)~makeArray(",")
      if ip = self~ipAddress then iterate
      r = net~askDns(ip, ask); if r \== .nil then return r
    end
    return ask~left(2) || "8182"x || ask~substr(5, 2) || "000000000000"x || ask~substr(13)     /* SERVFAIL */
  end
  return self~zone~answer(ask)
::method addressOf
  expose domain
  use strict arg host
  host = host~strip("T", ".")~lower
  if host = domain~dnsName then return self~ipAddress
  suffix = "." || domain~dnsName
  if host~right(suffix~length) <> suffix then return ""
  id = domain~idBySam(host~left(host~length - suffix~length) || "$")
  if id = "" then return ""
  return domain~get(id, "ipAddress")
/* the AD-integrated zone, from the computer accounts */
::method zone
  expose domain zone zoneUsn zoneGeneration zoneStamp catalog
  if zoneUsn = domain~usn, zone \== .nil, zoneGeneration = domain~generation, zoneStamp = catalog~stamp then return zone
  top = domain~dnsName || "."; me = domain~dcName~lower || "." || top
  rows = .array~new
  rows~append(.DnsRdata~record(top, "SOA", 3600, .array~of(me, "hostmaster." || top, domain~usn, 900, 600, 86400, 3600)))
  rows~append(.DnsRdata~record(top, "NS", 3600, .array~of(me)))
  seen = .set~new; covers = .directory~new
  /* every site has its records; one without a controller, those of the nearest */
  places = .AdSites~new(domain); servers = places~servers
  do s over domain~ofKind("SITE")
    do who over places~answering(domain~nameOf(s), servers)
      if \covers~hasIndex(who) then covers[who] = .array~new
      covers[who]~append(domain~nameOf(s))
    end
  end
  do e over domain~directory~entriesOfKind("PRINCIPAL")
    id = e~entityId
    if domain~kindOf(id) <> "COMPUTER" then iterate
    ip = domain~get(id, "ipAddress"); host = e~loginName~strip("T", "$")~lower
    if ip = "" | .DnsWire~encodeName(host || "." || top) == .nil then iterate
    rows~append(.DnsRdata~record(host || "." || top, "A", 1200, .array~of(ip)))
    if domain~get(id, "isdc") <> "TRUE" then iterate
    names = .array~of("88 _kerberos._tcp.dc._msdcs", "389 _ldap._tcp.dc._msdcs", "389 _ldap._tcp", "88 _kerberos._tcp")
    if covers~hasIndex(host~upper) then do s over covers[host~upper]; names~append("389 _ldap._tcp." || s || "._sites.dc._msdcs"); end
    /* a read-only controller stands in DNS for its own site only */
    ro = domain~get(id, "readonly") = "TRUE"; if ro then names = names~section(5)
    if domain~get(id, "isgc") = "TRUE", \ro then do; names~append("3268 _gc._tcp"); if domain~forestRoot = domain~dnsName then names~append("3268 _ldap._tcp.gc._msdcs"); end
    if domain~policy("fsmoPdc")~caselessEquals(host) then names~append("389 _ldap._tcp.pdc._msdcs")
    do n over names
      parse var n port owner
      rows~append(.DnsRdata~record(owner || "." || top, "SRV", 600, .array~of(0, 100, port, host || "." || top)))
    end
    if \ro, \seen~hasIndex(ip) then do; rows~append(.DnsRdata~record(top, "A", 600, .array~of(ip))); seen~put(ip); end
  end
  /* the catalog servers of all domains stand in the zone of the root */
  if domain~forestRoot = domain~dnsName then do row over catalog~otherServers; rows~append(.DnsRdata~record("_ldap._tcp.gc._msdcs." || top, "SRV", 600, .array~of(0, 100, 3268, row~word(1) || "."))); end
  zoneStamp = catalog~stamp
  zone = .DnsSnapshot~new(top, rows); zoneUsn = domain~usn; zoneGeneration = domain~generation
  return zone

/* ------------------------------------------------------------ logon */
::method answerLine
  expose domain events
  use strict arg service, line, address = ""
  parse var line verb rest; events~caller = ""; signon = service = "LOGON" & (verb = "AS" | verb = "PDC")
  if signon then do; events~begin(""); events~caller = rest~word(4); end
  if service = "KPASSWD" then do; id = domain~idByLogon(x2c(rest~word(1))); events~begin(id); events~caller = address; end
  out = self~answered(service, line); events~flush; if out~items = 0 then return out
  parse value out[out~items] with . yes code .; if yes = "OK" then code = "OK"
  select
    when signon then do
      /* the console of this controller signs on again for each line: that is no news. And the PDC emulator only confirms what another has written down */
      if code = "OK", verb = "PDC" | (address = "" & rest~word(4)~caselessEquals(domain~dcName)) then nop
      else if rest~word(5) = "NTLM" then events~validated(x2c(rest~word(1)), rest~word(4), code)
      else events~logon(x2c(rest~word(1)), code, address)
    end
    when service = "LOGON", verb = "SVC", yes <> "" then do
      body = ""; hex = rest~word(1); if code = "OK" then body = x2c(out[out~items]~word(3))
      name = "-"; if body <> "" then name = domain~get(body~word(1), "samaccountname")
      if name = "" then name = "-"
      if code <> "NO-DC" then events~service(name, rest~word(3), code, address)
    end
    when service = "LOGON", verb = "PROXY", yes <> "" then do          /* the person's name, and the address of the server */
      name = domain~get(x2c(rest~word(4))~word(1), "samaccountname"); if name <> "" then events~service(name, rest~word(3), code, address)
    end
    when service = "KPASSWD" then do
      if wordpos(code, "AGE WEAK HISTORY") > 0, id <> "" then events~notChanged(id)
      else if code <> "OK" then events~logon(x2c(rest~word(1)), code, address, "kadmin/changepw")
    end
    otherwise nop
  end
  return out
::method answered private
  expose domain catalog events
  use strict arg service, line
  parse var line verb rest
  if \self~awake then return .array~of("END NO NO-DC")
  if service = "LOGON" then domain~renewManaged
  select
    when service = "SYSVOL" then return .AdPolicy~new(domain)~answer(line)
    when service = "MAP" then return .array~of("END" self~RPC_PORT)
    when service = "LOGON", verb = "SALT" then do      /* whose is this name? */
      part = domain~foreignPart(x2c(rest)); if part = "" then return .array~of("END OK" domain~dnsName domain~netbios 0)
      t = domain~wayTo(part); if t = "" then return .array~of("END NO 52e")
      do row over domain~forest; if row~word(1)~caselessEquals(part) | row~word(2)~caselessEquals(part) then return .array~of("END OK" row~subWord(1, 2) 1); end
      if domain~get(t, "trustDirection") < 2 then return .array~of("END NO 52e")
      return .array~of("END OK" domain~get(t, "trustPartner") domain~get(t, "flatName") 1)
    end
    when service = "LOGON", verb = "SITE" then return .array~of("END OK" self~whereIs(rest~word(1), rest~word(2)))
    when service = "LOGON", verb = "CROSS" then return .array~of(self~crossed(rest))
    when service = "LOGON", verb = "AS", domain~readOnly then return .array~of(self~branchLogon(rest))
    when service = "LOGON", verb = "SVC" then return .array~of(self~serviceTicket(rest))
    when service = "LOGON", verb = "GMSA" then do      /* GMSA ticket-of-the-machine name */
      if domain~readOnly then do; a = self~upward("GMSA" rest); if a == .nil then return .array~of("END NO NO-DC"); return a; end
      body = domain~accept(x2c(rest~word(1))); if body = "" then return .array~of("END NO TICKET")
      a = domain~managedKeyFor(body, x2c(rest~word(2))); if a~word(1) <> "OK" then a = "NO" a; return .array~of("END" a)
    end
    when service = "LOGON", wordpos(verb, "LAPS LAPSSET") > 0 then do      /* LAPS ticket-of-the-machine; LAPSSET ticket until way json */
      if domain~readOnly then do; a = self~upward(verb rest); if a == .nil then return .array~of("END NO NO-DC"); return a; end
      body = domain~accept(x2c(rest~word(1))); if body = "" then return .array~of("END NO TICKET")
      if verb = "LAPS" then return .array~of("END" domain~lapsState(body))
      events~begin(body); return .array~of("END" domain~lapsPut(body, rest~word(2), x2c(rest~word(3)), x2c(rest~word(4)), rest~word(5)))
    end
    when service = "REPLICA", verb = "LAPSKNOWN" then return .array~of("END" word("NO OK", 1 + domain~lapsOn))
    when service = "REPLICA", verb = "LAPSOPEN" then do; body = domain~accept(x2c(rest~word(1))); if body = "" then return .array~of("END NO TICKET"); return .array~of("END" domain~lapsOpen(body, rest~word(2), rest~word(3))); end
    when service = "REPLICA", verb = "LAPSADD" then do
      if domain~readOnly then return .array~of("END NO READONLY")
      body = domain~accept(x2c(rest~word(1))); if body = "" then return .array~of("END NO ACCESS"); if \domain~mayWrite(body) | \domain~mayConfigure(body) then return .array~of("END NO ACCESS")
      events~begin(body); domain~lapsExtend; return .array~of("END OK")
    end
    when service = "REPLICA", verb = "KDSLIST" then return domain~kdsKeys~~append("END OK")
    when service = "REPLICA", verb = "KDSADD" then do
      if domain~readOnly then return .array~of("END NO READONLY")
      body = domain~accept(x2c(rest~word(1))); if \domain~mayWrite(body) then return .array~of("END NO ACCESS")
      events~begin(body); return .array~of("END OK" domain~addKdsKey(rest~word(2)))
    end
    when service = "LOGON", verb = "PROXY" then return .array~of(self~onBehalf(rest))
    when service = "LOGON", verb = "FORWARD" then return .array~of(self~handOver(rest))
    when service = "LOGON", verb = "RO" then return self~forReadOnly(rest)
    when service = "KPASSWD", domain~readOnly then do
      a = self~upward("PASSWD" c2x(line)); if a == .nil then return .array~of("END NO NO-DC")
      if a[1]~word(2) = "OK" then do; id = domain~idByLogon(x2c(rest~word(1))); if id <> "" then if domain~get(id, "key") <> "" then ignore = self~fetchSecret(id); end
      return a
    end
    /* what would be written here, or needs the key of a trust, a writable one does */
    when service = "REPLICA", domain~readOnly, wordpos(verb, "TRUST NAME FORWARD") > 0 | (verb = "OPTIONS" & rest~words > 2) then return self~handUp(line)
    when service = "REPLICA", domain~readOnly, wordpos(verb, "TAKE GIVE RIDS") > 0 then return .array~of("END NO READONLY")
    when service = "REPLICA", verb = "PREPOP" then do        /* PREPOP ticket hub DN */
      parse var rest hex hub hexDn .; if \domain~readOnly then return .array~of("END NO WRITABLE")
      if \domain~mayWrite(domain~accept(x2c(hex))) then return .array~of("END NO ACCESS")
      if \self~partners~hasItem(hub~upper) then return .array~of("END NO PARTNER")
      id = domain~idByDn(x2c(hexDn)); if id = "" then return .array~of("END NO NAME")
      return .array~of("END" self~fetchSecret(id, hub~upper))
    end
    when service = "LOGON", verb = "AS" | verb = "PDC" then do
      parse var rest hexName when proof computer how .          /* how: NTLM, when a server asks for somebody who came by it */
      if verb = "AS" then do
        part = domain~foreignPart(x2c(hexName))
        if part <> "" then return .array~of(self~guest(part, x2c(hexName), when, proof, computer, how))
      end
      if abs(when - domain~time) > domain~ALLOWED_SKEW then return .array~of("END NO SKEW")
      id = domain~idByLogon(x2c(hexName))
      code = domain~check(id, proof, when)
      if code = "52e", verb = "AS" then code = self~askPdc(rest)
      if code <> "OK" then return .array~of("END NO" code)
      if verb = "PDC" then return .array~of("END OK")
      if how = "NTLM", domain~protects(id) then return .array~of("END NO 52f")
      more = self~universals(id); if more = "NO-GC" then return .array~of("END NO NO-GC")
      return .array~of("END OK" domain~issue(id, more))
    end
    when service = "KPASSWD", verb = "CHANGE" then do
      parse var rest hexName when proof hexNew .
      if abs(when - domain~time) > domain~ALLOWED_SKEW then return .array~of("END NO SKEW")
      id = domain~idByLogon(x2c(hexName)); if id = "" then return .array~of("END NO 52e")
      code = domain~change(id, proof, when, x2c(hexNew))
      /* set anew at the PDC emulator, and not known here yet: he does it */
      if code = "52e" then code = self~changeAtPdc(line)
      if code <> "OK" then return .array~of("END NO" code)
      self~settle
      return .array~of("END OK")
    end
    when service = "REPLICA", verb = "FOREST" then return self~forestAnswer(rest)
    when service = "REPLICA", verb = "OPTIONS" then do      /* OPTIONS ticket controller [1|0] */
      parse var rest hex name on .; id = domain~idBySam(name"$"); if domain~get(id, "isdc") <> "TRUE" then return .array~of("END NO NAME")
      if on <> "" then do; if \domain~mayWrite(domain~accept(x2c(hex))) then return .array~of("END NO ACCESS"); domain~store(id, "isgc", word("FALSE TRUE", on + 1)); ignore = self~servesCatalog; end
      return .array~of("END OK" (domain~get(id, "isgc") = "TRUE") (domain~get(id, "readonly") = "TRUE"))
    end
    when service = "REPLICA", verb = "KEEPS" then return .array~of("END OK" domain~keeps(domain~idByDn(x2c(rest~word(1))), domain~idByDn(x2c(rest~word(2)))))
    when service = "REPLICA", verb = "EVENTS" then do        /* EVENTS ticket after most|- ids */
      parse var rest hex after most ids; body = domain~accept(x2c(hex)); if \self~mayRead(body) then return .array~of("END NO ACCESS")
      if most = "-" then most = 100000
      return events~read(after, ids~strip, most)
    end
    when service = "REPLICA", verb = "CLEARLOG" | verb = "SIZELOG" then do
      body = domain~accept(x2c(rest~word(1))); if \domain~mayWrite(body) then return .array~of("END NO ACCESS")
      if verb = "CLEARLOG" then events~clear(body); else events~shrink(rest~word(2))
      return .array~of("END OK")
    end
    when service = "REPLICA", verb = "READONES" then do
      out = .array~new; do r over domain~readOnes; out~append(domain~nameOf(r)~upper domain~get(r, "ipAddress")); end
      return out~~append("END OK")
    end
    when service = "REPLICA", verb = "SITES" then do
      out = .array~new; do s over domain~ofKind("SITE"); out~append(domain~nameOf(s)); end
      return out~~append("END OK")
    end
    when service = "REPLICA", verb = "DOMAINS" then return domain~forest~~append("END OK")
    when service = "REPLICA", verb = "WHOIS" then do        /* by SID, or by the DN of a stranger */
      e = .nil; key = x2c(rest)
      do id over domain~ofKind("FSP"); if domain~get(id, "sid") == key | domain~get(id, "away")~caselessEquals(key) then return .array~of("END OK" domain~get(id, "sid") word("user" domain~get(id, "class"), 1 + (domain~get(id, "class") <> "")) c2x(domain~get(id, "away")) domain~get(id, "label")); end
      e = catalog~bySid(key); if e == .nil then return .array~of("END NO NAME")
      flat = ""; do row over domain~forest; if key~abbrev(row~word(3)"-") then flat = row~word(2); end
      return .array~of("END OK" key e~attributes~get("objectClass")~lastItem c2x(e~dn) flat"\"e~attributes~first("sAMAccountName"))
    end
    when service = "REPLICA", verb = "PULL" then do
      parse var rest since who itsUsn
      /* we know changes of his that he does not know himself: USN rollback */
      if domain~watermarks~hasIndex(who) then if domain~watermarks[who] > itsUsn then return .array~of("END ROLLBACK")
      if self~quarantined then return .array~of("HIM", "END ROLLBACK")
      /* one whose account was deleted gets nothing any more */
      if domain~idBySam(who"$") = "" then do id over domain~deleted
        if domain~get(id, "samaccountname")~caselessEquals(who"$") then return .array~of("END DENIED")
      end
      own = .nil; asker = domain~idBySam(who"$")
      if domain~get(asker, "readonly") = "TRUE" then do; own = .set~new; own~put(asker); own~put(domain~get(asker, "krbtgtlink")); end
      out = domain~changesSince(since, who, own)
      out~append("END" domain~usn)
      return out
    end
    when service = "REPLICA", verb = "RIDS" then do
      if \domain~policy("fsmoRid")~caselessEquals(domain~dcName) then return .array~of("END NO NOT-MASTER")
      range = self~grant
      return .array~of("END OK" range)
    end
    when service = "REPLICA", verb = "ROLES" then return .array~of("END OK" domain~policy("fsmoPdc") domain~policy("fsmoRid"))
    when service = "REPLICA", verb = "TAKE" then return .array~of(self~takeRole(rest))
    when service = "REPLICA", verb = "GIVE" then do
      parse var rest hex key to
      if \domain~mayWrite(domain~accept(x2c(hex))) then return .array~of("END NO ACCESS")
      if \domain~policy(key)~caselessEquals(domain~dcName) then return .array~of("END NO NOT-HOLDER")
      domain~store(domain~top, key, to)
      return .array~of("END OK")
    end
    when service = "REPLICA", verb = "DOMAIN" then return .array~of("END OK" domain~dnsName domain~netbios domain~domainSid)
    when service = "REPLICA", verb = "TRUSTS" then do
      out = .array~new
      do t over domain~trusts; out~append("TRUST" domain~get(t, "trustPartner") domain~get(t, "flatName") domain~get(t, "securityIdentifier") domain~get(t, "trustDirection") domain~get(t, "trustAttributes") t); end
      do k over domain~factNames(domain~top); if k~left(4) = "fwd:" then out~append("FORWARD" k~substr(5) domain~get(domain~top, k)); end
      return out~~append("END OK")
    end
    when service = "REPLICA", wordpos(verb, "TRUST NAME FORWARD") > 0 then return .array~of(self~trustWork(verb, rest))
    when service = "REPLICA", verb = "WHERE" then return .array~of("END OK" domain~dcName self~siteHere(domain~dcName) domain~policy("fsmoPdc") self~servesCatalog domain~readOnly)
    when service = "REPLICA", wordpos(verb, "STATE SYNC META") > 0 then do
      parse var rest hex rest
      if \domain~mayWrite(domain~accept(x2c(hex))) then return .array~of("END NO ACCESS")
      if verb = "STATE" then return self~state
      if verb = "META" then return self~metadata(x2c(rest))
      parse upper var rest partner .
      if \self~partners~hasItem(partner) then return .array~of("END NO PARTNER")
      return .array~of("END OK" self~pull(partner))
    end
    when service = "REPLICA", verb = "NOTIFY" then return .array~of("END" self~pull(rest))
    otherwise return .array~of("END NO WHAT")
  end
/* ------------------------------------------------------------ a read-only controller */
/* It sends a line to a writable one, sealed with its own key. Answers the
   lines, or .nil when none can be reached */
::method upward private
  expose domain net
  use strict arg what, hub = ""
  key = domain~ownKey(domain~me); if key = "" then return .nil
  do p over self~partners
    if hub <> "", p <> hub then iterate
    ip = self~partnerIp(p); if ip = "" then iterate
    s = net~open(ip, 88); if s~isA(.String) then iterate
    now = domain~time; a = s~ask("RO" domain~dcName now .DirectoryCanonical~hash(key":"now":"what) what); s~close
    if a \== .nil then return a
  end
  return .nil
/* the other side of it, on a writable one */
::method forReadOnly private
  expose domain
  use strict arg rest
  parse var rest name now mac what
  rodc = domain~idBySam(name"$"); key = ""
  if domain~get(rodc, "readonly") = "TRUE", \domain~readOnly then key = domain~ownKey(rodc)
  if key = "" then return .array~of("END NO ACCESS")
  if .DirectoryCanonical~hash(key":"now":"what) \== mac then return .array~of("END NO ACCESS")
  if abs(now - domain~time) > domain~ALLOWED_SKEW then return .array~of("END NO SKEW")
  parse var what verb more
  select
    when verb = "AS" then do
      a = self~answerLine("LOGON", "AS" more)
      if a[1]~word(2) = "OK" then do
        id = ""; who = x2c(more~word(1)); if domain~foreignPart(who) = "" then id = domain~idByLogon(who)
        if id <> "" then if domain~get(rodc, "auth:"id) <> 1 then domain~store(rodc, "auth:"id, 1)
      end
      return a
    end
    when verb = "PASSWD" then return self~answerLine("KPASSWD", x2c(more))
    when verb = "SEEN" then do; id = more~strip; if \domain~exists(id) then return .array~of("END NO 525"); if domain~keeps(rodc, id) <> "Allow" then return .array~of("END NO ACCESS"); domain~seen(id); return .array~of("END OK"); end
    when wordpos(verb, "SVC PROXY FORWARD GMSA LAPS LAPSSET") > 0 then return self~answerLine("LOGON", verb more)
    when verb = "VOUCH" then do; body = domain~accept(x2c(more)); if body = "" then return .array~of("END NO TICKET"); return .array~of("END OK" c2x(body)); end
    when verb = "SECRET" then do; a = domain~secretFor(rodc, more~strip); if a == .nil then return .array~of("END NO 8453"); return a~~append("END OK"); end
    otherwise return .array~of("END NO WHAT")
  end
/* get one password. Answers "OK", or "NO" and a Windows error number */
::method fetchSecret private
  expose domain
  use strict arg id, hub = ""
  a = self~upward("SECRET" id, hub); if a == .nil then return "NO 1722"
  last = a[a~items]; a~delete(a~items); if last~word(2) <> "OK" then return last~subWord(2)
  domain~keepSecret(a); return "OK"
/* Somebody signs on. Whose password is here, and whose computer's too, needs
   nobody else. All others are asked for at a writable controller, and their
   password is kept from then on, if that is allowed */
::method branchLogon private
  expose domain
  use strict arg rest
  parse var rest hexName when proof computer how .
  if abs(when - domain~time) > domain~ALLOWED_SKEW then return "END NO SKEW"
  name = x2c(hexName); id = ""; code = ""; away = domain~foreignPart(name) <> ""
  if \away then id = domain~idByLogon(name)
  known = .false; if id <> "" then known = domain~get(id, "key") <> ""
  if known then do
    code = domain~check(id, proof, when, .false); if code = "OK", how = "NTLM", domain~protects(id) then return "END NO 52f"
    host = computer = ""; if \host then host = domain~get(domain~idBySam(computer"$"), "key") <> ""
    /* this one cannot write it down; head office does, when it can be reached */
    if code = "OK", domain~unseen(id) then ignore = self~upward("SEEN" id)
    if code = "OK", host then do; more = self~universals(id); if more <> "NO-GC" then domain~mark(id); if more <> "NO-GC" then return "END OK" domain~issue(id, more); end
  end
  a = self~upward("AS" rest)
  if a == .nil then do
    if away then return "END NO NO-PEER"
    if \known | code = "OK" then return "END NO NO-DC"
    if code = "52e" then code = domain~check(id, proof, when)     /* counted here, as nobody else can */
    return "END NO" code
  end
  answer = a[a~items]
  /* head office lets this one in: a lock that was only noted here is over */
  if answer~word(2) = "OK", id <> "" then do key over .array~of("lockedAt", "badCount")
    if domain~stampOf(id, key)~word(3) = domain~dcName, domain~get(id, key) <> "" then domain~store(id, key, "")
  end
  if answer~word(2) = "OK", id <> "", code <> "OK" then if self~fetchSecret(id) = "OK" then do
    more = self~universals(id); if more <> "NO-GC" then return "END OK" domain~issue(id, more)
  end
  return answer
/* the same with name and key, for a simple bind: a ticket, or "NO why" */
::method signOn
  expose domain
  use strict arg name, key
  now = domain~time
  parse value self~branchLogon(c2x(name) now .DirectoryCanonical~hash(key":"now)) with . yes rest
  if yes = "OK" then return rest
  return "NO" rest
/* a ticket that is not of our making: what is in it, or "" */
::method vouchFor
  a = self~upward("VOUCH" c2x(arg(1))); if a == .nil then return ""
  if a[1]~word(2) <> "OK" then return ""
  return x2c(a[1]~word(3))
/* a line for the RPC port of a writable controller, and then its changes */
::method handUp private
  use strict arg line
  do p over self~partners
    s = self~dial(self~partnerIp(p)); if s~isA(.String) then iterate
    a = s~ask(line); s~close; if a == .nil then iterate
    ignore = self~pull(p); return a
  end
  return .array~of("END NO NO-DC")

/* SVC ticket when host: a ticket for one machine. In it stand the ids of the
   person and the groups, sealed with the key of that machine. DA and DU stand
   for Domain Admins and Domain Users, which every member machine knows */
::method serviceTicket private
  expose domain
  use strict arg rest
  parse var rest hex when host .
  if abs(when - domain~time) > domain~ALLOWED_SKEW then return "END NO SKEW"
  body = domain~accept(x2c(hex)); if body = "" then return "END NO TICKET"
  if host~pos("/") > 0 then do
    /* by the name of the service. Two accounts with one name: which key? */
    a = domain~holdersOf(host); if a~items = 0 then return "END NO NAME"
    if a~items > 1 then return "END NO TWICE"
    h = a[1]
  end
  else h = domain~idBySam(host"$")
  if h = "" then return "END NO NAME"
  if domain~get(h, "enabled") = 0 then return "END NO NAME"
  parse var body id from . groups .; groups = groups~translate(" ", ",")
  if domain~readOnly then if domain~isStale(h) then ignore = self~fetchSecret(h)      /* without the line the old one has to do */
  /* after twenty minutes a ticket alone is not enough: is the account still good? */
  if domain~exists(id), domain~time - from > 1200, domain~get(id, "enabled") = 0 then return "END NO 533"
  key = domain~get(h, "key"); if domain~get(h, "isdc") = "TRUE" then key = "-"
  if key = "" then do
    if \domain~readOnly then return "END NO NAME"
    a = self~upward("SVC" rest); if a == .nil then return "END NO NO-DC"
    return a[a~items]
  end
  ids = id groups
  if wordpos(domain~idBySam("Domain Admins"), groups) > 0 then ids = ids "DA"
  if wordpos(domain~idBySam("Domain Users"), groups) > 0 then ids = ids "DU"
  hex = c2x(ids~space); return "END OK" hex .DirectoryCanonical~hash(key":"hex":"when)

/* A server shows the ticket that somebody brought to it (evidence: ids, time,
   seal), and its own. Whose are they? Array of server, person, ids; or a word.
   Nobody else can make this seal: it is of the key of that server */
::method shown private
  expose domain
  use strict arg hex, when, ids, at, seal
  if abs(when - domain~time) > domain~ALLOWED_SKEW then return "SKEW"
  body = domain~accept(x2c(hex)); if body = "" then return "TICKET"
  server = body~word(1); if \domain~exists(server) then return "TICKET"
  key = domain~get(server, "key"); if key = "" then return "ASK"
  if .DirectoryCanonical~hash(key":"ids":"at) \== seal | domain~time - at > 36000 then return "TICKET"
  ids = x2c(ids); id = ids~word(1); if domain~kindOf(id) <> "USER" & domain~kindOf(id) <> "COMPUTER" then return "HOP"      /* of another domain: not modelled */
  if domain~get(id, "enabled") = 0 then return "533"
  /* "This account is sensitive and cannot be delegated" */
  if domain~get(id, "notdelegated") = "TRUE" | domain~protects(id) then return "SENSITIVE"
  return .array~of(server, id, ids, body~word(4)~translate(" ", ","))
/* PROXY ticket when service evidence: a ticket for one service, on behalf of
   the person. Two ways to be allowed: the service stands in the list of the
   server, or the service itself lets the server in */
::method onBehalf private
  expose domain
  use strict arg rest
  parse var rest hex when service ids at seal how .
  a = self~shown(hex, when, ids, at, seal)
  if a == "ASK" then do; if \domain~readOnly then return "END NO TICKET"; a = self~upward("PROXY" rest); if a == .nil then return "END NO NO-DC"; return a[a~items]; end
  if a~isA(.String) then return "END NO" a
  h = domain~holdersOf(service); if h~items = 0 then return "END NO NAME"; if h~items > 1 then return "END NO TWICE"; h = h[1]
  if domain~get(h, "enabled") = 0 then return "END NO NAME"
  yes = .false
  /* the list works for a caller who came by remoting only with "use any
     authentication protocol" (Microsoft Learn, the second hop). For somebody
     who showed his own ticket to the service the list is enough. In Windows a
     flag in the ticket says so; here the server says it, and is believed */
  if domain~get(a[1], "trustedtoauth") = "TRUE" | how = "KERBEROS" then do s over domain~get(a[1], "msds-allowedtodelegateto")~makeArray("0a"x); if s~caselessEquals(service) then yes = .true; end
  if \yes then do s over domain~get(h, "msds-allowedtoactonbehalfofotheridentity")~makeArray("0a"x); if s <> "", wordpos(s, a[1] a[4]) > 0 then yes = .true; end
  if \yes then return "END NO HOP"
  key = domain~get(h, "key"); if key = "" then do; if \domain~readOnly then return "END NO NAME"; a = self~upward("PROXY" rest); if a == .nil then return "END NO NO-DC"; return a[a~items]; end
  return "END OK" ids .DirectoryCanonical~hash(key":"ids":"when)
/* FORWARD ticket when evidence: only for a server that is trusted for every
   service. It gets the person's own ticket, good for everything he may do */
::method handOver private
  expose domain
  use strict arg rest
  parse var rest hex when ids at seal .
  a = self~shown(hex, when, ids, at, seal)
  if a == "ASK" then do; if \domain~readOnly then return "END NO TICKET"; a = self~upward("FORWARD" rest); if a == .nil then return "END NO NO-DC"; return a[a~items]; end
  if a~isA(.String) then return "END NO" a
  if domain~get(a[1], "trustedfordelegation") <> "TRUE" then return "END NO HOP"
  return "END OK" c2x(domain~issue(a[2]))

/* administrators, and the group that is made for it */
::method mayRead private
  expose domain
  use strict arg body
  if body = "" then return .false
  if domain~mayWrite(body) then return .true
  return wordpos(domain~idBySam("Event Log Readers"), body~word(4)~translate(" ", ",")) > 0

/* one line to a controller of another domain, sealed with the key of the trust.
   Answers what stands after END, or why there is no answer */
::method cross private
  expose domain net
  use strict arg trust, what, name = "-", more = ""
  dns = domain~get(trust, "trustPartner"); rows = net~lookup("_ldap._tcp.dc._msdcs."dns, "SRV")
  if rows~isA(.String) then return "NO NO-PEER"
  now = domain~time; hex = c2x(name)
  mac = .DirectoryCanonical~hash(domain~get(trust, "trustKey")":"now":"what":"hex)
  do row over rows~sort
    ip = net~lookup(row~word(4)); if ip~isA(.String) then iterate
    s = net~open(ip[1], 88); if s~isA(.String) then iterate
    a = s~ask("CROSS" domain~dnsName now mac what hex more); s~close
    if a \== .nil then return a[1]~subWord(2)
  end
  return "NO NO-PEER"
/* the other side of it: they trust us, and ask about one of ours */
::method crossed private
  expose domain
  use strict arg rest
  parse var rest caller now mac what hex when proof how .
  t = domain~trustFor(caller); if t = "" then return "END NO XTRUST"
  if domain~get(t, "trustDirection") // 2 = 0 then return "END NO XTRUST"
  if abs(now - domain~time) > domain~ALLOWED_SKEW then return "END NO SKEW"
  if .DirectoryCanonical~hash(domain~get(t, "trustKey")":"now":"what":"hex) \== mac then return "END NO XTRUST"
  if what = "PING" then return "END OK"
  /* not ours: hand it on, if both ways are within the forest */
  part = domain~foreignPart(x2c(hex))
  if part <> "" then do
    on = domain~wayTo(part); if on = "" then return "END NO 52e"
    if \domain~isWithin(t) | \domain~isWithin(on) then return "END NO 52e"
    more = ""; if when <> "" then more = when proof how
    return "END" self~cross(on, what, x2c(hex), more)
  end
  id = domain~idByLogon(x2c(hex)); if id = "" then return "END NO 52e"
  if what = "NAME" then do; scope = "-"; if domain~kindOf(id) = "GROUP" then scope = domain~scopeOf(id); return "END OK" domain~sidOf(id) scope domain~kindOf(id)~lower c2x(domain~dnOf(id)) domain~get(id, "samaccountname"); end
  code = domain~check(id, proof, when); if code = "52e" then code = self~askPdc(hex when proof)
  if code <> "OK" then return "END NO" code
  if how = "NTLM", domain~protects(id) then return "END NO 52f"
  more = self~universals(id); if more = "NO-GC" then return "END NO NO-GC"
  return "END OK" (domain~sidsOf(id) more)~strip
/* somebody of another domain wants to sign on here */
::method guest private
  expose domain
  use strict arg part, name, when, proof, computer, how
  t = domain~wayTo(part); if t = "" then return "END NO 52e"
  if domain~get(t, "trustDirection") < 2 then return "END NO 52e"
  parse value self~cross(t, "LOGON", name, when proof how) with yes sids
  if yes <> "OK" then return "END NO" sids
  ticket = domain~admit(t, sids)
  if domain~get(t, "trustAttributes") % 16 // 2 = 1 then do
    /* selective authentication: only where it is allowed at the computer */
    id = ""; if computer <> "" then id = domain~idBySam(computer"$"); fits = id <> ""
    if fits then fits = domain~permits(domain~accept(ticket), id, "auth")
    if \fits then return "END NO 1935"
  end
  return "END OK" ticket
::method trustWork private
  expose domain
  use strict arg verb, rest
  parse var rest hex rest
  body = domain~accept(x2c(hex)); if body = "" then return "END NO ACCESS"
  if verb = "NAME" then do
    name = x2c(rest); part = domain~foreignPart(name)
    if part = "" then do; id = domain~idByLogon(name); if id = "" then return "END NO NAME"; return "END OK HERE" c2x(domain~dnOf(id)); end
    t = domain~wayTo(part); if t = "" then return "END NO NAME"
    if domain~get(t, "trustDirection") < 2 then return "END NO NAME"
    parse value self~cross(t, "NAME", name) with yes sid scope class hexDn sam
    if yes <> "OK" then do; if sid = "52e" then return "END NO NAME"; return "END NO" sid; end
    if domain~forestSid(sid) then do row over domain~forest; if sid~abbrev(row~word(3)"-") then return "END OK FOREST" sid scope class hexDn row~word(2)"\"sam; end
    return "END OK THERE" sid domain~get(t, "flatName")"\"sam
  end
  if \domain~mayWrite(body) then return "END NO ACCESS"
  if verb = "FORWARD" then do
    parse lower var rest op zone ips; if ips = "" & op = "drop" then if domain~get(domain~top, "fwd:"zone) = "" then return "END NO ZONE"
    domain~store(domain~top, "fwd:"zone, ips~space(1, ",")~translate(",", " ")); return "END OK"
  end
  parse var rest op dns more
  select
    when op = "SET" then do; parse var more flat sid bits key attributes; if key = "-" then key = ""; domain~setTrust(dns, flat, sid, bits, key, attributes~strip); return "END OK"; end
    when op = "DROP" then do; t = domain~trustFor(dns); if t <> "" then if domain~isWithin(t), domain~isKin(domain~get(t, "trustPartner")) then return "END NO KIN"; if domain~dropTrust(dns, more) then return "END OK"; return "END NO NOTRUST"; end
    when op = "TEST" then do; t = domain~trustFor(dns); if t = "" then return "END NO NOTRUST"; if domain~get(t, "trustDirection") < 2 then return "END NO NOTRUST"; return "END" self~cross(t, "PING"); end
    otherwise return "END NO WHAT"
  end
/* this controller becomes the PDC emulator or the RID master. The holder gives
   the role away. If he cannot be reached, only force takes it */
::method takeRole private
  expose domain
  use strict arg rest
  parse var rest hex key force
  if \domain~mayWrite(domain~accept(x2c(hex))) then return "END NO ACCESS"
  if wordpos(key, "fsmoPdc fsmoRid") = 0 then return "END NO ROLE"
  holder = domain~policy(key); me = domain~dcName
  if holder~caselessEquals(me) then return "END OK HAD"
  s = self~dial(self~partnerIp(holder)); a = .nil
  if \s~isA(.String) then do; a = s~ask("GIVE" hex key me); s~close; end
  if a \== .nil then do
    parse value a[1] with . yes why
    if yes = "OK", self~pull(holder) = 0, domain~policy(key)~caselessEquals(me) then return "END OK MOVED"
    if yes <> "OK" then do; ignore = self~pull(holder); return "END NO" why; end
  end
  if force <> 1 then return "END NO HOLDER"
  domain~store(domain~top, key, me)
  /* nobody knows which blocks the lost master gave out last: leave a gap */
  if key = "fsmoRid" then do
    from = domain~get(domain~top, "ridAvailable"); if from = "" then from = 1000 + domain~ridBlock
    domain~store(domain~top, "ridAvailable", from + 10000)
  end
  return "END OK SEIZED"
/* a password that is wrong here may be right at the PDC emulator, which
   hears of every change at once */
::method askPdc private
  expose domain net
  use strict arg rest
  pdc = domain~policy("fsmoPdc")
  if pdc~caselessEquals(domain~dcName) then return "52e"
  s = net~open(self~partnerIp(pdc), 88)
  if s~isA(.String) then return "52e"
  a = s~ask("PDC" rest); s~close
  if a == .nil then return "52e"
  parse value a[1] with . yes code
  if yes = "OK" then return "OK"
  if wordpos(code, "532 773") > 0 then return code
  return "52e"

::method changeAtPdc private
  expose domain net
  use strict arg line
  pdc = domain~policy("fsmoPdc")
  if pdc~caselessEquals(domain~dcName) then return "52e"
  s = net~open(self~partnerIp(pdc), 464)
  if s~isA(.String) then return "52e"
  a = s~ask(line); s~close
  if a == .nil then return "52e"
  parse value a[1] with . yes code
  if yes <> "OK" then return code
  ignore = self~pull(pdc)
  return "OK"

/* ------------------------------------------------------------ for repadmin and dcdiag */
::method siteHere
  expose domain
  use strict arg name
  return .AdSites~new(domain)~ofServer(name)
/* A machine asks where it is: its site by its address, my site, and whether I
   am one of those that answer there. Who is on no subnet goes into the log */
::method whereIs private
  expose domain strangers
  use strict arg ip, name
  s = .AdSites~new(domain); site = s~of(ip); near = 0
  if site = "" then do; strangers~append(domain~time ip name); site = "-"; end
  else if s~answering(site)~hasItem(domain~dcName) then near = 1
  return site s~ofServer(domain~dcName) near
/* netlogon.log, as the real one writes it */
::method netlogonLog
  expose domain strangers
  out = .array~new
  do row over strangers
    parse var row when ip name; parse value .AdClock~iso(when) with y "-" m "-" d hour
    out~append(m"/"d hour "[1024]" domain~netbios": NO_CLIENT_SITE:" name ip)
  end
  return out
/* what this controller knows of itself, its partners and the holders of roles */
::method state private
  expose domain links quarantined
  me = domain~dcName
  out = .array~of("DC" me domain~idBySam(me"$") self~siteHere(me) domain~time domain~usn (quarantined = 1)~string domain~ridNext domain~ridEnd)
  do p over self~partners
    l = links~at(p); id = domain~idBySam(p"$")
    if l == .nil then out~append("LINK" p id self~siteHere(p) "- - 0 0 -")
    else do
      ok = l["success"]; if ok = "" then ok = "-"; first = l~at("first"); if first == .nil | l["failures"] = 0 then first = "-"
      out~append("LINK" p id self~siteHere(p) l["attempt"] ok l["failures"] l["result"] first)
    end
  end
  do key over .array~of("fsmoPdc", "fsmoRid")
    holder = domain~policy(key)~upper; code = 0
    if holder \== me then do; s = self~dial(self~partnerIp(holder)); if s~isA(.String) then code = 1722; else s~close; end
    out~append("HOLDER" key holder code)
  end
  out~append("END OK"); return out
/* who changed what, where and when: LDAP name, version, time, origin, USN here */
::method metadata private
  expose domain
  use strict arg dn
  id = domain~idByDn(dn); if id = "" then id = domain~deadByDn(dn)
  if id = "" then return .array~of("END NO OBJECT")
  best = .directory~new; out = .array~new
  do k over domain~stampNames(id)
    parse value domain~stampOf(id, k) with version when origin at
    parse var k head ":" who
    if wordpos(head, "member applies allow deny reveal auth") > 0 then do
      name = domain~dnOf(who); if name = "" then name = "(deleted)" who
      sign = "ABSENT"; if domain~get(id, k) <> 0 then sign = "PRESENT"
      attr = "member"; if head = "applies" then attr = "msDS-PSOAppliesTo"; if wordpos(head, "allow deny reveal auth") > 0 then attr = .AdSchema~outside(k)
      out~append("LINKED" sign attr version when origin at c2x(name)); iterate
    end
    name = .AdSchema~outside(k); if name = "" then iterate
    row = version when origin at
    if best~hasIndex(name) then do; if best[name]~word(2) > when then iterate; if best[name]~word(2) = when, best[name]~word(1) >= version then iterate; end
    best[name] = row
  end
  do n over best~allIndexes~sort; out~append("ATTR" n best[n]); end
  out~append("END OK"); return out

/* ------------------------------------------------------------ partners */
::method partnerIp
  expose domain
  use strict arg name
  id = domain~idBySam(name || "$")
  if id = "" then return ""
  return domain~get(id, "ipAddress")
::method partners
  expose domain
  out = .array~new
  do e over domain~directory~entriesOfKind("PRINCIPAL")
    if domain~get(e~entityId, "isdc") <> "TRUE" then iterate
    if domain~get(e~entityId, "readonly") = "TRUE" then iterate      /* nobody hears a read-only one */
    n = e~loginName~strip("T", "$")
    if \n~caselessEquals(domain~dcName) then out~append(n~upper)
  end
  return out~sort
::method dial private
  expose net
  use strict arg ip
  if ip = "" then return "NO-ROUTE"
  s = net~open(ip, 135)
  if s~isA(.String) then return s
  a = s~ask("MAP"); s~close
  if a == .nil then return "TIMEOUT"
  return net~open(ip, a[1]~word(2))
/* fetch what a partner has that we have not. Answers 0 or a Windows error
   number: 1722 not reachable, 8456 refused because its past does not fit */
::method pull
  expose domain links quarantined
  use strict arg partner, ip = ""
  partner = partner~upper
  if ip = "" then ip = self~partnerIp(partner)
  if \links~hasIndex(partner) then do
    links[partner] = .directory~new
    links[partner]["failures"] = 0; links[partner]["success"] = ""; links[partner]["result"] = 0
  end
  l = links[partner]; l["attempt"] = domain~time
  since = 0
  if domain~watermarks~hasIndex(partner) then since = domain~watermarks[partner]
  s = self~dial(ip); a = .nil
  if \s~isA(.String) then do; a = s~ask("PULL" since domain~dcName domain~usn); s~close; end
  if a == .nil then code = 1722
  else do
    parse value a[a~items] with . upTo
    a~delete(a~items)
    if upTo = "ROLLBACK" then do
      code = 8456
      if \self~asksRolledBack(partner, a) then quarantined = .true
    end
    else if upTo = "DENIED" then code = 8453
    else if upTo < since then code = 8456   /* the partner was put back to an old copy */
    else do; domain~learn(partner, a, upTo); code = 0; end
  end
  l["result"] = code
  if code = 0 then do; l["success"] = domain~time; l["failures"] = 0; end
  else do
    if l["failures"] = 0 then l["first"] = domain~time
    l["failures"] = l["failures"] + 1
  end
  return code
/* "ROLLBACK" says that one of the two is out of date: which? */
::method asksRolledBack private
  use strict arg partner, answer
  return answer~hasItem("HIM")
/* account numbers come in blocks from one controller, the RID master */
::method grant private
  expose domain
  top = domain~top; from = domain~get(top, "ridAvailable")
  if from = "" then from = 1000 + domain~ridBlock
  domain~store(top, "ridAvailable", from + domain~ridBlock)
  return from (from + domain~ridBlock - 1)
::method topUp
  expose domain
  if domain~readOnly then return
  if \self~running then return
  if domain~ridEnd - domain~ridNext + 1 > domain~ridBlock / 2 then return
  if domain~ridNext <= domain~ridEnd then return      /* the next block is asked for when this one ends */
  master = domain~policy("fsmoRid")
  if master~caselessEquals(domain~dcName) then range = self~grant
  else do
    s = self~dial(self~partnerIp(master))
    if s~isA(.String) then return
    a = s~ask("RIDS" domain~dcName); s~close
    if a == .nil then return
    parse value a[1] with . yes range
    if yes <> "OK" then return
  end
  parse var range from to
  domain~ridNext = from; domain~ridEnd = to
/* the copy was put back: what was told to the PDC emulator before does not count */
::method forget
  expose keyMark
  keyMark = 0
/* after each piece of work: a new password is told to the PDC emulator */
::method settle
  expose domain keyMark
  high = domain~keyUsn
  if high <= keyMark then return
  keyMark = high
  pdc = domain~policy("fsmoPdc")
  if pdc~caselessEquals(domain~dcName) then return
  s = self~dial(self~partnerIp(pdc))
  if s~isA(.String) then return
  s~ask("NOTIFY" domain~dcName); s~close

/* LDAP: the bytes that arrive are handed to a thread of the real server */
::class AdLdapPort public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-30"
::method init
  expose controller port conversation
  use strict arg controller, port, sealed, conversation = .nil
  if conversation == .nil then conversation = .AdConversation~new(controller~domain, sealed)
::method onConnect
  expose controller port conversation
  use arg conn
  a = .AdAssociation~new
  conn~appData["association"] = a
  controller~associate(a)
  .AdLdapServer~new(controller~domain, conversation, port, a)~serveClientAsync(a)
::method onData
  expose controller
  use arg conn, data
  /* talk to other controllers only from here: the server's thread must
     never wait for the network that this thread is holding */
  controller~topUp
  a = conn~appData["association"]; v = controller~voucher; v~busy = a
  out = a~exchange(data)
  /* what the server's thread wants to know from another controller */
  do while a~order \== .nil; out = a~settle(v~run(a~order[1], a~order[2])); end
  v~busy = .nil
  controller~settle
  if out \== "" then conn~send(out)
::method onPeerClose
  use arg conn
  self~onClose(conn, "closed")
  conn~close
::method onClose
  expose controller
  use arg conn, why
  controller~dissociate(conn~appData["association"])

/* A read-only controller asks a writable one about tickets and simple binds.
   The LDAP server's thread must not touch the network, nor the controller,
   which are held while it works: it gives the errand to its association */
::class AdVoucher public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-30"
::attribute busy unguarded
::method init
  expose controller busy
  use strict arg controller; busy = .nil
::method vouch unguarded; return self~ask("VOUCH", arg(1))
::method signOn unguarded; use strict arg name, key; return self~ask("SIGN", c2x(name) key)
::method ask unguarded private
  use strict arg what, text
  a = self~busy; if a \== .nil then return a~errand(what, text)
  return self~run(what, text)
::method run unguarded
  expose controller
  use strict arg what, text
  if what = "VOUCH" then return controller~vouchFor(text)
  return controller~signOn(x2c(text~word(1)), text~word(2))

/* the seam between the wire and the real server's thread. The two take
   turns, so a run is the same every time */
::class AdAssociation public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-30"
::attribute order get                        /* what the server's thread asks of the one that holds the network */
::method init
  expose inbox outbox waiting over order reply
  inbox = ""; outbox = ""; waiting = .false; over = .false; order = .nil; reply = .nil
::method exchange
  expose inbox outbox waiting over order
  use strict arg data
  inbox = inbox || data; waiting = .false
  guard on when waiting | over | order \== .nil
  out = outbox; outbox = ""
  return out
/* the server's thread: here is an errand; wait until it is run */
::method errand
  expose order reply
  use strict arg what, text
  order = .array~of(what, text)
  guard on when reply \== .nil
  r = reply; reply = .nil
  return r
/* the thread that holds the network: here is the answer; go on */
::method settle
  expose outbox waiting over order reply
  use strict arg text
  order = .nil; reply = text
  guard on when waiting | over | order \== .nil
  out = outbox; outbox = ""
  return out
::method finish
  expose over
  over = .true
/* until a whole request is here, or the conversation is over */
::method awaitRequest
  expose inbox waiting over
  if \.AdStream~whole(inbox) then do
    waiting = .true
    guard on when .AdStream~whole(inbox) | over
    waiting = .false
  end
::method ldapNativeHandle
  return self
::method ldapWaitReadable
  expose inbox
  use arg seconds
  if .AdStream~whole(inbox) then return 1
  return -1
::method ldapRecv
  expose inbox
  use strict arg wanted
  if inbox == "" then return .nil
  part = inbox~left(min(wanted, inbox~length))
  inbox = inbox~substr(part~length + 1)
  return part
::method ldapSend
  expose outbox
  use strict arg bytes
  outbox = outbox || bytes
  return bytes~length
::method ldapClose
  self~finish

::class AdLinePort public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-31"
::method init
  expose controller service
  use strict arg controller, service
::method onConnect
  use arg conn
  conn~appData["held"] = ""
::method onData
  expose controller service
  use arg conn, data
  held = conn~appData["held"] || data
  do while held~pos("0a"x) > 0
    parse var held line "0a"x held
    out = .mutableBuffer~new
    ip = ""; if conn~hasMethod("REMOTEIP") then ip = conn~remoteIp
    do row over controller~answerLine(service, line, ip); out~append(row, "0a"x); end
    conn~send(out~string)
  end
  conn~appData["held"] = held
::method onPeerClose
  use arg conn
  conn~close

::requires "AdPersonality.cls"
::requires "AdPolicy.cls"
::requires "AdForest.cls"
::requires "AdNet.cls"
::requires "AdTime.cls"
::requires "AdEvents.cls"
::requires "DnsSnapshot.cls"
::requires "DnsRdata.cls"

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
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-29"
::constant RPC_PORT 49667
::attribute domain get
::attribute net get
::attribute running get
::attribute waker                            /* asked before each piece of work; .nil: nobody */
::attribute quarantined                      /* it was put back to an old copy, and a partner noticed */
::attribute strangers                        /* who asked from an address on no subnet: "time address name" */
::attribute links                            /* partner -> directory of the last results */
::method init
  expose domain net zone zoneUsn zoneGeneration associations running links keyMark quarantined waker strangers
  use strict arg domain, mac, ip, vlan, gateway = "", mask = "255.255.255.0"
  self~init:super(domain~dcName, mac, ip, vlan, "Windows Server", "Host")
  net = .AdNet~new(self, ip, gateway, mask)
  zone = .nil; zoneUsn = -1; zoneGeneration = -1; associations = .set~new; running = .false; links = .directory~new
  keyMark = 0; quarantined = .false; waker = .nil; strangers = .array~new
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
  do port over .array~of(389, 9389, 88, 464, 135, 445, self~RPC_PORT); self~listen(port, .nil); end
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
  if domain~top <> "" then return .true
  if waker \== .nil then waker~wake
  return domain~top <> ""

/* ------------------------------------------------------------ DNS */
::method receiveFrame
  use arg frame
  if self~variedOff then return "DROP endpoint-varied-off" self~name
  if self~queueDepth > 200 then self~clearQueue
  if frame["proto"] = "tcp", frame["payload"] = "tcp-syn", frame["dstIp"] = self~ipAddress, wordpos(frame["dstMac"]~upper, self~macAddress "FFFF.FFFF.FFFF") > 0 then do
    /* the port test of the switch package's hosts: a word, not TCP */
    word = "tcp-rst"; h = self~listeners[frame["dstPort"]]
    if h \== .nil then word = "tcp-syn-ack"
    return self~sendFrame(frame["srcMac"], "tcp", self~ipAddress, frame["srcIp"], frame["dstPort"], 64, "", word)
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
/* our own zone, or a conditional forwarder that names the zone asked for */
::method resolve
  expose domain net
  use strict arg ask
  name = .AdNet~nameText(ask~substr(13))~lower~strip("T", ".")
  top = domain~dnsName
  if name = top | name~right(top~length + 1) = "."top then return self~zone~answer(ask)
  do k over domain~factNames(domain~top)
    if k~left(4) <> "fwd:" then iterate
    zone = k~substr(5); if name <> zone, name~right(zone~length + 1) <> "."zone then iterate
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
  expose domain zone zoneUsn zoneGeneration
  if zoneUsn = domain~usn, zone \== .nil, zoneGeneration = domain~generation then return zone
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
    if domain~policy("fsmoPdc")~caselessEquals(host) then names~append("389 _ldap._tcp.pdc._msdcs")
    do n over names
      parse var n port owner
      rows~append(.DnsRdata~record(owner || "." || top, "SRV", 600, .array~of(0, 100, port, host || "." || top)))
    end
    if \seen~hasIndex(ip) then do; rows~append(.DnsRdata~record(top, "A", 600, .array~of(ip))); seen~put(ip); end
  end
  zone = .DnsSnapshot~new(top, rows); zoneUsn = domain~usn; zoneGeneration = domain~generation
  return zone

/* ------------------------------------------------------------ logon */
::method answerLine
  expose domain
  use strict arg service, line
  parse var line verb rest
  if \self~awake then return .array~of("END NO NO-DC")
  select
    when service = "SYSVOL" then return .AdPolicy~new(domain)~answer(line)
    when service = "MAP" then return .array~of("END" self~RPC_PORT)
    when service = "LOGON", verb = "SALT" then do      /* whose is this name? */
      part = domain~foreignPart(x2c(rest)); if part = "" then return .array~of("END OK" domain~dnsName domain~netbios 0)
      t = domain~trustFor(part); if t = "" then return .array~of("END NO 52e")
      if domain~get(t, "trustDirection") < 2 then return .array~of("END NO 52e")
      return .array~of("END OK" domain~get(t, "trustPartner") domain~get(t, "flatName") 1)
    end
    when service = "LOGON", verb = "SITE" then return .array~of("END OK" self~whereIs(rest~word(1), rest~word(2)))
    when service = "LOGON", verb = "CROSS" then return .array~of(self~crossed(rest))
    when service = "LOGON", verb = "AS" | verb = "PDC" then do
      parse var rest hexName when proof computer
      if verb = "AS" then do
        part = domain~foreignPart(x2c(hexName))
        if part <> "" then return .array~of(self~guest(part, x2c(hexName), when, proof, computer~strip))
      end
      if abs(when - domain~time) > domain~ALLOWED_SKEW then return .array~of("END NO SKEW")
      id = domain~idByLogon(x2c(hexName))
      code = domain~check(id, proof, when)
      if code = "52e", verb = "AS" then code = self~askPdc(rest)
      if code <> "OK" then return .array~of("END NO" code)
      if verb = "PDC" then return .array~of("END OK")
      return .array~of("END OK" domain~issue(id))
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
    when service = "REPLICA", verb = "PULL" then do
      parse var rest since who itsUsn
      /* we know changes of his that he does not know himself: USN rollback */
      if domain~watermarks~hasIndex(who) then if domain~watermarks[who] > itsUsn then return .array~of("END ROLLBACK")
      if self~quarantined then return .array~of("HIM", "END ROLLBACK")
      out = domain~changesSince(since, who)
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
    when service = "REPLICA", verb = "WHERE" then return .array~of("END OK" domain~dcName self~siteHere(domain~dcName) domain~policy("fsmoPdc"))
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
  parse var rest caller now mac what hex when proof .
  t = domain~trustFor(caller); if t = "" then return "END NO XTRUST"
  if domain~get(t, "trustDirection") // 2 = 0 then return "END NO XTRUST"
  if abs(now - domain~time) > domain~ALLOWED_SKEW then return "END NO SKEW"
  if .DirectoryCanonical~hash(domain~get(t, "trustKey")":"now":"what":"hex) \== mac then return "END NO XTRUST"
  if what = "PING" then return "END OK"
  id = domain~idByLogon(x2c(hex)); if id = "" then return "END NO 52e"
  if what = "NAME" then return "END OK" domain~sidOf(id) domain~get(id, "samaccountname")
  code = domain~check(id, proof, when); if code = "52e" then code = self~askPdc(hex when proof)
  if code <> "OK" then return "END NO" code
  return "END OK" domain~sidsOf(id)
/* somebody of another domain wants to sign on here */
::method guest private
  expose domain
  use strict arg part, name, when, proof, computer
  t = domain~trustFor(part); if t = "" then return "END NO 52e"
  if domain~get(t, "trustDirection") < 2 then return "END NO 52e"
  parse value self~cross(t, "LOGON", name, when proof) with yes sids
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
    t = domain~trustFor(part); if t = "" then return "END NO NAME"
    if domain~get(t, "trustDirection") < 2 then return "END NO NAME"
    parse value self~cross(t, "NAME", name) with yes sid sam
    if yes <> "OK" then do; if sid = "52e" then return "END NO NAME"; return "END NO" sid; end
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
    when op = "DROP" then do; if domain~dropTrust(dns, more) then return "END OK"; return "END NO NOTRUST"; end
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
    if head = "member" | head = "applies" then do
      name = domain~dnOf(who); if name = "" then name = "(deleted)" who
      sign = "ABSENT"; if domain~get(id, k) = 1 then sign = "PRESENT"
      attr = "member"; if head = "applies" then attr = "msDS-PSOAppliesTo"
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
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-28"
::method init
  expose controller port conversation
  use strict arg controller, port, sealed
  conversation = .AdConversation~new(controller~domain, sealed)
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
  out = conn~appData["association"]~exchange(data)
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

/* the seam between the wire and the real server's thread. The two take
   turns, so a run is the same every time */
::class AdAssociation public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-28"
::method init
  expose inbox outbox waiting over
  inbox = ""; outbox = ""; waiting = .false; over = .false
::method exchange
  expose inbox outbox waiting over
  use strict arg data
  inbox = inbox || data; waiting = .false
  guard on when waiting | over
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
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-29"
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
    do row over controller~answerLine(service, line); out~append(row, "0a"x); end
    conn~send(out~string)
  end
  conn~appData["held"] = held
::method onPeerClose
  use arg conn
  conn~close

::requires "AdPersonality.cls"
::requires "AdPolicy.cls"
::requires "AdNet.cls"
::requires "DnsSnapshot.cls"
::requires "DnsRdata.cls"

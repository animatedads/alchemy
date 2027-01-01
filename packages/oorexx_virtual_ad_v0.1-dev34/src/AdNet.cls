/* AdNet.cls - what a machine needs from the virtual network to use a domain:
   an address resolved, a name looked up, a byte stream opened. It works on
   any TcpEndpoint of oorexx_cisco_switch, so every byte passes the switch,
   the router and their access lists.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

::class AdNet public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-31"
::constant PATIENCE 25                       /* ticks: the switch's TCP gives up after 5 retries */
::attribute endpoint get
::attribute gateway
::attribute mask
::attribute dnsServer                        /* one address, or more with blanks between */
::method init
  expose endpoint gateway mask dnsServer nextId nextPort
  use strict arg endpoint, dnsServer = "", gateway = "", mask = "255.255.255.0"
  nextId = 1; nextPort = 50000
::method sameNet private
  expose mask
  use strict arg a, b
  parse var a a1 "." a2 "." a3 "." a4
  parse var b b1 "." b2 "." b3 "." b4
  parse var mask m1 "." m2 "." m3 "." m4
  am = bitand(d2c(a1) || d2c(a2) || d2c(a3) || d2c(a4), d2c(m1) || d2c(m2) || d2c(m3) || d2c(m4))
  bm = bitand(d2c(b1) || d2c(b2) || d2c(b3) || d2c(b4), d2c(m1) || d2c(m2) || d2c(m3) || d2c(m4))
  return am == bm
/* the MAC to send to, or "" */
::method hop
  expose endpoint gateway
  use strict arg ip
  target = ip
  if \self~sameNet(endpoint~ipAddress, ip) then target = gateway
  if target = "" then return ""
  before = endpoint~queueDepth
  endpoint~sendFrame("FFFF.FFFF.FFFF", "arp", endpoint~ipAddress, target, 0, 64, "", "arp-request:" || target)
  endpoint~pump
  frames = endpoint~received; if frames~items < before then before = 0     /* it was emptied meanwhile */
  do i = before + 1 to frames~items
    p = frames[i]["payload"]
    if p~left(11 + target~length) = "arp-reply:" || target || ":" then return p~substr(12 + target~length)
  end
  return ""
/* a stream, or a word: NO-ROUTE, REFUSED, TIMEOUT */
::method open
  expose endpoint
  use strict arg ip, port
  if ip = endpoint~ipAddress then do      /* to itself: never on the wire */
    h = .nil; if endpoint~hasMethod("LISTENERS") then h = endpoint~listeners[port]
    if h == .nil then return "REFUSED"
    s = .AdStream~new(endpoint)
    s~conn = .AdLoop~new(h, s)
    return s
  end
  mac = self~hop(ip)
  if mac = "" then return "NO-ROUTE"
  s = .AdStream~new(endpoint)
  s~conn = endpoint~connect(mac, ip, port, , s)
  do self~PATIENCE while s~conn~state = "SYN-SENT"; endpoint~advanceTick; end
  if s~conn~state = "ESTABLISHED" then return s
  if s~conn~closeReason = "reset by peer" then return "REFUSED"
  return "TIMEOUT"
/* the DNS servers in turn: the next is asked only when one does not answer,
   not when it says no */
::method lookup
  expose dnsServer
  use strict arg name, type = "A"
  answer = "NO-DNS"
  do server over dnsServer~makeArray(" ") while answer == "NO-DNS"
    answer = self~lookupAt(server, name, type)
  end
  return answer
/* DNS, asked with the estate's own wire code. Answers an array: for A the
   addresses, for SRV lines "priority weight port host"; or a word:
   NXDOMAIN, NO-DNS, SERVFAIL */
::method lookupAt private
  expose endpoint nextId nextPort
  use strict arg dnsServer, name, type
  if name~right(1) <> "." then name = name || "."
  wire = .DnsWire~encodeName(name)
  if wire == .nil then return "NXDOMAIN"
  nextId = nextId + 1; nextPort = nextPort + 1
  id = d2c(nextId // 65536, 2); port = nextPort
  ask = id || "01000001000000000000"x || wire || d2c(.DnsTypes~code(type), 2) || "0001"x
  reply = .nil
  if dnsServer = endpoint~ipAddress, endpoint~hasMethod("ZONE") then reply = endpoint~resolve(ask)
  if reply == .nil then reply = self~askDns(dnsServer, ask)
  if reply == .nil then return "NO-DNS"
  return self~readReply(reply)
/* what time is it there? SNTP, UDP 123. The packet, or .nil: no answer */
::method askTime
  expose endpoint nextId
  use strict arg ip, now
  nextId = nextId + 1; ask = .AdTime~question(now, nextId)
  if ip = endpoint~ipAddress then do; if endpoint~hasMethod("TIMEREPLY") then return endpoint~timeReply(ask); return .nil; end
  reply = self~askUdp(ip, 123, ask, ask~right(8), 25); if reply == .nil then return .nil
  if reply~length < 48 then return .nil
  return reply
/* one question to one server, as bytes. .nil: no answer */
::method askDns
  use strict arg dnsServer, ask
  return self~askUdp(dnsServer, 53, ask, ask~left(2), 1)
/* the answer is known by some bytes of the question that it gives back */
::method askUdp private
  expose endpoint nextPort
  use strict arg server, service, ask, id, at
  nextPort = nextPort + 1; port = nextPort; reply = .nil
  do try = 1 to 2 while reply == .nil
    mac = self~hop(server)
    if mac = "" then return .nil
    before = endpoint~queueDepth
    data = .UdpDatagram~encode(port, ask)
    endpoint~sendFrame(mac, "udp", endpoint~ipAddress, server, service, .UdpDatagram~frameSize(ask), "", data)
    endpoint~pump
    frames = endpoint~received; if frames~items < before then before = 0
    do i = before + 1 to frames~items
      f = frames[i]
      if f["proto"] <> "udp" | f["dstPort"] <> port then iterate
      dg = .UdpDatagram~decode(f["payload"])
      if dg \== .nil then if dg["data"]~substr(at, id~length) == id then reply = dg["data"]
    end
  end
  return reply
::method readReply private
  use strict arg reply
  code = c2d(reply~substr(4, 1)) // 16
  if code = 3 then return "NXDOMAIN"
  if code <> 0 then return "SERVFAIL"
  count = c2d(reply~substr(7, 2))
  at = .DnsWire~readName(reply, 13)["next"] + 4
  out = .array~new
  do count
    at = .DnsWire~readName(reply, at)["next"]
    kind = c2d(reply~substr(at, 2)); size = c2d(reply~substr(at + 8, 2)); rd = at + 10
    select
      when kind = 1 then out~append(c2d(reply~substr(rd, 1))"."c2d(reply~substr(rd + 1, 1))"."c2d(reply~substr(rd + 2, 1))"."c2d(reply~substr(rd + 3, 1)))
      when kind = 33 then out~append(c2d(reply~substr(rd, 2)) c2d(reply~substr(rd + 2, 2)) c2d(reply~substr(rd + 4, 2)) .AdNet~nameText(reply~substr(rd + 6, size - 6)))
      otherwise nop
    end
    at = rd + size
  end
  return out
::method nameText class
  use strict arg wire
  out = ""; i = 1
  do forever
    n = c2d(wire~substr(i, 1))
    if n = 0 then return out~strip("T", ".")~lower
    out = out || wire~substr(i + 1, n) || "."; i = i + n + 1
  end

/* one TCP conversation. It is the socket that oorexx_ldap_identity's own
   client talks to (the LDAP... methods are its hooks), and a line reader */
::class AdStream public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-31"
::attribute conn
::method init
  expose endpoint buffer pending
  use strict arg endpoint
  buffer = ""; pending = ""
/* does this begin with a whole LDAP message? */
::method whole class unguarded
  use strict arg bytes
  if bytes~length < 2 then return .false
  n = c2d(bytes~substr(2, 1)); head = 2
  if n >= 128 then do
    k = n - 128
    if bytes~length < 2 + k then return .false
    n = 0; if k > 0 then n = c2d(bytes~substr(3, k))
    head = 2 + k
  end
  return bytes~length >= head + n
::method onConnect
  use arg conn
::method onData
  expose buffer
  use arg conn, data
  buffer = buffer || data
::method onPeerClose
  use arg conn
  conn~close
/* wait for bytes: let the virtual time of the wire go by */
::method wait private
  expose endpoint buffer conn
  do 25 while buffer == ""
    if conn~state <> "ESTABLISHED" then leave
    endpoint~advanceTick
  end
  return buffer \== ""
::method capabilities
  c = .directory~new
  c["STREAM"] = .true; c["SENDER"] = .true; c["LISTENER"] = .false
  return c
/* LDAP bytes are only collected here, and travel in settle: the caller of
   ldapSend holds the lock of LdapSocketIO, and the answer needs it */
::method ldapNativeHandle
  return self
::method ldapWaitReadable
  expose buffer
  use arg seconds
  if buffer == "" then return -1
  return 1
::method ldapRecv
  expose buffer
  use strict arg wanted
  if buffer == "" then return .nil
  part = buffer~left(min(wanted, buffer~length))
  buffer = buffer~substr(part~length + 1)
  return part
::method ldapSend
  expose pending
  use strict arg bytes
  pending = pending || bytes
  return bytes~length
::method ldapClose
  nop
/* send what was collected, and wait until a whole message is here */
::method settle
  expose pending conn buffer
  if pending \== "" then do; data = pending; pending = ""; conn~send(data); end
  do while \.AdStream~whole(buffer)
    held = buffer; buffer = ""
    more = self~wait
    buffer = held || buffer
    if \more then return
  end
::method leave
  expose pending conn
  if pending \== "" then conn~send(pending)
  pending = ""
  self~close
::method close
  expose conn
  if conn~state = "ESTABLISHED" | conn~state = "CLOSE-WAIT" then conn~close
/* that many bytes, or .nil when they do not come */
::method exactly
  expose buffer
  use strict arg n
  do while buffer~length < n
    held = buffer; buffer = ""; more = self~wait; buffer = held || buffer
    if \more then return .nil
  end
  part = buffer~left(n); buffer = buffer~substr(n + 1); return part
/* the bytes up to a mark, and the mark; .nil when it does not come */
::method upTo
  expose buffer
  use strict arg mark
  do while buffer~pos(mark) = 0
    held = buffer; buffer = ""; more = self~wait; buffer = held || buffer
    if \more then return .nil
  end
  n = buffer~pos(mark) + mark~length - 1; part = buffer~left(n); buffer = buffer~substr(n + 1); return part
/* one line out; the lines back up to END, that one last. .nil: no answer */
::method ask
  expose conn buffer
  use strict arg line
  conn~send(line || "0a"x)
  out = .array~new
  do forever
    do while buffer~pos("0a"x) = 0
      held = buffer; buffer = ""
      more = self~wait
      buffer = held || buffer
      if \more then return .nil
    end
    parse var buffer row "0a"x buffer
    out~append(row)
    if row~word(1) = "END" then return out
  end

/* a machine that talks to itself: the two ends of a conversation, with the
   words of Muse's TcpConnection that are used here */
::class AdLoop public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-28"
::attribute state
::attribute closeReason
::method init
  expose state closeReason handler stream far
  use strict arg handler, stream
  state = "ESTABLISHED"; closeReason = ""; far = .AdLoopFar~new(self)
  if handler~hasMethod("ONCONNECT") then handler~onConnect(far)
::method send
  expose state handler far
  use strict arg data
  if state <> "ESTABLISHED" then return "% closed"
  handler~onData(far, data)
  return "sent"
::method close
  expose state handler far
  if state <> "ESTABLISHED" then return
  state = "CLOSED"
  if handler~hasMethod("ONPEERCLOSE") then handler~onPeerClose(far)
::method arrived
  expose stream
  use strict arg data
  stream~onData(self, data)
::class AdLoopFar public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-31"
::attribute appData get
::method init
  expose near appData
  use strict arg near
  appData = .directory~new
::method send
  expose near
  use strict arg data
  near~arrived(data)
  return "sent"
::method close
  expose near
  near~state = "CLOSED"

::requires "Tcp.cls"
::requires "Udp.cls"
::requires "DnsWire.cls"
::requires "DnsTypes.cls"
::requires "AdTime.cls"

/* ProxyWire.cls - byte streams over TCP or XTP, and HTTP/1.1 messages on them.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.
   Everything above this file sees a ProxyChannel and does not know which network it is on.
   One activity may read a channel while another writes it: no method here holds a lock while
   it waits.                                                                               */

/* ---- carriers: ready(seconds), take(count), give(bytes), finish, close ---- */
::class TcpCarrier public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant kind "tcp"
::attribute sock get unguarded
::method init
  expose sock number
  use strict arg sock
  number = sock~string
  dummy = sock~ioctl("FIONBIO", 1)
::method ready unguarded
  expose number
  use strict arg seconds, what = "READ"
  return proxySocketReady(number, what, seconds)
/* "" at the end, .nil when it broke */
::method take unguarded
  expose sock
  use strict arg count
  return sock~recv(count)
::method give unguarded
  expose sock
  use strict arg bytes, seconds
  at = 1
  do while at <= bytes~length
    if \self~ready(seconds, "WRITE") then return .false
    sent = sock~send(bytes~substr(at, min(65536, bytes~length - at + 1)))
    if sent == .nil then return .false
    if \sent~datatype("W") then return .false
    if sent <= 0 then return .false
    at = at + sent
  end
  return .true
::method finish unguarded
  expose number
  call SockShutDown number, 1
  return 0
/* ends it from another activity: whoever waits on it wakes up and closes it */
::method drop unguarded
  expose number
  call SockShutDown number, 2
  return 0
::method close unguarded
  expose sock
  return sock~close
/* whoever listens on the way cannot read it: only the machine itself */
::method private unguarded
  expose sock
  p = sock~getPeerName
  if p == .nil then return .false
  return p~address~left(4) == "127."
::method peer unguarded
  expose sock
  p = sock~getPeerName
  if p == .nil then return "tcp ?"
  return "tcp" p~address

/* an XTP interactive context to or from a named service (oorexx_xtp, docs/SESSIONS.md) */
::class XtpCarrier public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant kind "xtp"
::method init
  expose session held ended broken
  use strict arg session
  held = ""
  ended = .false
  broken = .false
::method ready unguarded
  expose session held ended broken
  use strict arg seconds, what = "READ"
  if what == "WRITE" then return \broken
  if held \== "" | ended | broken then return .true
  signal on syntax name lost
  chunk = session~read(65536, trunc(seconds * 1000))
  flag = session~lastFlag
  if flag == "END" then ended = .true
  held = chunk
  return held \== "" | ended
  lost:
  broken = .true
  return .true
::method take unguarded
  expose held ended broken
  use strict arg count
  do while held == "" & \ended & \broken
    if self~ready(5) then nop
  end
  if held \== "" then do
    out = held~left(min(count, held~length))
    held = held~substr(out~length + 1)
    return out
  end
  if broken then return .nil
  return ""
::method give unguarded
  expose session broken
  use strict arg bytes, seconds
  if bytes == "" then return .true
  signal on syntax name lost
  dummy = session~write(bytes, .false, trunc(seconds * 1000))
  return .true
  lost:
  broken = .true
  return .false
::method finish unguarded
  expose session
  signal on syntax name gone
  return session~shutdown
  gone:
  return 0
::method close unguarded
  expose session
  signal on syntax name gone
  dummy = session~close(2000)
  gone:
  return 0
::method drop unguarded
  expose session broken
  broken = .true
  signal on syntax name gone
  return session~abort
  gone:
  return 0
::method private unguarded
  expose session
  signal on syntax name gone
  return session~info["PROTECTION"] == "encrypt"
  gone:
  return .false
::method peer unguarded
  expose session
  signal on syntax name gone
  i = session~info
  return "xtp" i["SERVICE"] "protection" i["PROTECTION"]
  gone:
  return "xtp ?"

/* XTP is loaded only by a proxy or a browser that uses it */
::class XtpAccess public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method package class
  expose package
  if \var("PACKAGE") then package = .context~package~loadPackage("XtpSession.cls")
  return package
::method keys class
  expose installed
  use strict arg file
  if \var("INSTALLED") then installed = .set~new
  if file == "" | installed~hasIndex(file) then return ""
  p = .context~package~loadPackage("XtpServiceKeys.cls")
  k = p~findClass("XtpServiceKeys")~new(.array~of(p~findClass("XtpFileKeySource")~new(file)))
  outcome = k~refresh
  if outcome["COUNT"] < 1 then return "the XTP key file gave no key:" file outcome["ERRORS"]
  installed~put(file)
  return ""
/* libxtp has one route table for a program. Ours is added to the one that is there. */
::method routes class
  use strict arg peers, file
  if peers~items = 0 then return ""
  t = "09"x
  nl = "0a"x
  text = ""
  names = .set~new
  do p over peers
    names~put(p[1])
  end
  was = value("XTP_ROUTE_FILE", , "ENVIRONMENT")
  if was \== "" & was \== file then if .File~new(was)~exists then do
    s = .stream~new(was)
    s~open("read")
    do l over s~makeArray
      if \names~hasIndex(l~translate(" ", t)~word(1)) then text = text || l || nl
    end
    s~close
  end
  if text == "" then text = "#peer" || t || "layer" || t || "carrier" || t || "destination" || t || "interface" || t || "metric" || t || "enabled" || t || "wire_filters" || t || "multicast" || nl
  do p over peers
    text = text || p[1] || t || p[2] || t || p[3] || t || p[4] || t || p[5] || t || "100" || t || "1" || t || t || "0" || nl
  end
  s = .stream~new(file)
  if s~open("write replace") \== "READY:" then return "the XTP route table cannot be written:" file
  s~charOut(text)
  s~close
  call value "XTP_ROUTE_FILE", file, "ENVIRONMENT"
  return ""
::method listen class
  use strict arg peer, service, mustProtect
  return self~package~findClass("XtpSessionListener")~new(peer, service, mustProtect)
::method open class
  use strict arg peer, service, seconds
  return .XtpCarrier~new(self~package~findClass("XtpSession")~open(peer, service, trunc(seconds * 1000)))

/* ---- connecting out over TCP, to an address that was examined ---- */
::class ProxyAddress subclass InetAddress
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* InetAddress would send even a plain number through SockGetHostByName, which only one
   activity may use at a time */
::method init
  expose ip number
  use strict arg ip, number
::method makeStem
  expose ip number
  a.!addr = ip
  a.!family = "AF_INET"
  a.!port = number
  return a.

::class TcpDial public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* a TcpCarrier, or .nil; from: the address of ours that the connection leaves by, or "" */
::method to class unguarded
  use strict arg ip, port, seconds, from = ""
  sock = .Socket~new("AF_INET", "SOCK_STREAM", "IPPROTO_TCP")
  if from \== "" then if sock~bind(.ProxyAddress~new(from, 0)) \= 0 then do
    sock~close
    return .nil
  end
  dummy = sock~ioctl("FIONBIO", 1)
  rc = sock~connect(.ProxyAddress~new(ip, port))
  if rc \= 0 then do
    ok = proxySocketReady(sock~string, "WRITE", seconds)
    if ok then do
      /* a second connect tells how the first one ended */
      rc = sock~connect(.ProxyAddress~new(ip, port))
      if rc \= 0 then ok = sock~errno~pos("ISCONN") > 0
    end
    if \ok then do
      sock~close
      return .nil
    end
  end
  return .TcpCarrier~new(sock)

::class TcpDoor public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose sock number
  use strict arg ip, port
  sock = .Socket~new("AF_INET", "SOCK_STREAM", "IPPROTO_TCP")
  dummy = sock~setOption("SO_REUSEADDR", 1)
  if sock~bind(.ProxyAddress~new(ip, port)) \= 0 then raise syntax 88.900 array("cannot listen on" ip || ":" || port sock~errno)
  if sock~listen(100) \= 0 then raise syntax 88.900 array("cannot listen on" ip || ":" || port sock~errno)
  number = sock~string
/* the next carrier, or .nil when a second passed without one */
::method next unguarded
  expose sock number
  if \proxySocketReady(number, "READ", 1) then return .nil
  s = sock~accept
  if s == .nil then return .nil
  return .TcpCarrier~new(s)
::method close unguarded
  expose sock
  return sock~close

::class XtpDoor public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose listener
  use strict arg peer, service, mustProtect
  listener = .XtpAccess~listen(peer, service, mustProtect)
::method next unguarded
  expose listener
  s = listener~accept(1000)
  if s == .nil then return .nil
  return .XtpCarrier~new(s)
::method close unguarded
  expose listener
  return listener~close

/* ---- a carrier with a buffer in front, for messages ---- */
::class ProxyChannel public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute carrier get unguarded
::attribute seconds unguarded
::method init
  expose carrier seconds held over
  use strict arg carrier, seconds
  held = ""
  over = .false
/* more bytes into the buffer: 1 came, 0 the end, -1 nothing in time or broken */
::method more unguarded
  expose carrier held over seconds
  use strict arg wait = (seconds)
  if over then return 0
  if \carrier~ready(wait) then return -1
  chunk = carrier~take(65536)
  if chunk == .nil then return -1
  if chunk == "" then do
    over = .true
    return 0
  end
  held = held || chunk
  return 1
/* the head of a message with its empty line; "" when the other side is finished before it
   began; .nil when it is broken, too long or too slow */
::method head unguarded
  expose held
  use strict arg wait, most = 65536
  do forever
    do while held~left(2) == "0d0a"x                /* an empty line before a request is allowed */
      held = held~substr(3)
    end
    p = held~pos("0d0a0d0a"x)
    if p > 0 then leave
    if held~length > most then return .nil
    rc = self~more(wait)
    if rc = 0 & held == "" then return ""
    if rc \= 1 then return .nil
  end
  out = held~left(p + 3)
  held = held~substr(p + 4)
  return out
/* up to that many bytes; "" at the end, .nil when broken */
::method some unguarded
  expose held
  use strict arg most
  if held == "" then do
    rc = self~more
    if rc = 0 then return ""
    if rc < 0 then return .nil
  end
  out = held~left(min(most, held~length))
  held = held~substr(out~length + 1)
  return out
::method line unguarded
  expose held
  do forever
    p = held~pos("0d0a"x)
    if p > 0 then leave
    if held~length > 8192 then return .nil
    if self~more \= 1 then return .nil
  end
  out = held~left(p - 1)
  held = held~substr(p + 2)
  return out
/* what is here already and was not asked for */
::method rest unguarded
  expose held
  out = held
  held = ""
  return out
::method put unguarded
  expose carrier seconds
  use strict arg bytes
  return carrier~give(bytes, seconds)
::method finish unguarded
  expose carrier
  return carrier~finish
::method close unguarded
  expose carrier
  return carrier~close

/* ---- the head of a message: the first line and the fields in their order ---- */
::class ProxyHead public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute first unguarded
::method init
  expose first names values
  use strict arg first = ""
  names = .array~new
  values = .array~new
/* .nil when it is not a head we would pass on. A bare line feed, a folded line, a blank
   before the colon: two programs may read these differently, so nobody gets them. */
::method read class
  use strict arg text
  if text~right(4) == "0d0a0d0a"x then text = text~left(text~length - 4)
  bare = text~changeStr("0d0a"x, "")
  if bare~verify("0d0a00"x, "M") > 0 then return .nil
  lines = text~makeArray("0d0a"x)
  if lines~items = 0 then return .nil
  h = self~new(lines[1])
  do i = 2 to lines~items
    parse value lines[i] with name ":" value
    if lines[i]~pos(":") = 0 | name == "" then return .nil
    if name~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!#$%&'*+-.^_`|~") > 0 then return .nil
    h~add(name, value~strip("B", "2009"x))
  end
  return h
::method add unguarded
  expose names values
  use strict arg name, value
  names~append(name)
  values~append(value)
  return self
::method has unguarded
  expose names
  use strict arg name
  do n over names
    if n~caselessEquals(name) then return .true
  end
  return .false
/* all fields of that name as one, "" when there is none */
::method get unguarded
  expose names values
  use strict arg name
  out = ""
  do i = 1 to names~items
    if \names[i]~caselessEquals(name) then iterate
    if out == "" then out = values[i]
    else out = out || ", " || values[i]
  end
  return out
::method remove unguarded
  expose names values
  use strict arg name
  do i = names~items to 1 by -1
    if names[i]~caselessEquals(name) then do
      names~delete(i)
      values~delete(i)
    end
  end
  return self
::method set unguarded
  use strict arg name, value
  self~remove(name)
  return self~add(name, value)
::method names unguarded
  expose names
  return names~copy
::method copyHead unguarded
  expose first names values
  h = self~class~new(first)
  do i = 1 to names~items
    h~add(names[i], values[i])
  end
  return h
::method text unguarded
  expose first names values
  out = .MutableBuffer~new(first || "0d0a"x)
  do i = 1 to names~items
    out~append(names[i], ": ", values[i], "0d0a"x)
  end
  out~append("0d0a"x)
  return out~string
/* a word of a list field, as no-store in cache-control */
::method hasToken unguarded
  use strict arg name, token
  do w over self~get(name)~lower~makeArray(",")
    if w~strip == token then return .true
  end
  return .false
/* the value of a directive, "" when it is not there */
::method directive unguarded
  use strict arg name, which
  do w over self~get(name)~lower~makeArray(",")
    parse var w k "=" v
    if k~strip == which & w~pos("=") > 0 then return v~strip~strip("B", '"')
  end
  return ""
/* fields that are for one connection only (RFC 9110, 7.6.1) */
::method dropHop unguarded
  do w over self~get("connection")~makeArray(",")
    if w~strip \== "" then self~remove(w~strip)
  end
  do n over .array~of("connection", "keep-alive", "proxy-connection", "proxy-authenticate", "proxy-authorization", "te", "trailer", "transfer-encoding", "upgrade")
    self~remove(n)
  end
  return self
::method status unguarded
  expose first
  s = first~word(2)
  if s~length \= 3 | \s~datatype("W") then return 0
  return s
/* how the body is told: "none", "chunked", a number of bytes, "close"; "bad" when it is told in
   two ways, which is how one message is made to look like two */
::method framing unguarded
  use strict arg isRequest, method = ""
  te = self~get("transfer-encoding")~lower~strip
  cl = self~get("content-length")
  if te \== "" & cl \== "" then return "bad"
  if \isRequest then do
    s = self~status
    if method == "HEAD" | s = 204 | s = 304 | s % 100 = 1 then return "none"
  end
  if te \== "" then do
    if te == "chunked" then return "chunked"
    return "bad"
  end
  if cl \== "" then do
    one = ""
    do w over cl~makeArray(",")
      w = w~strip
      if w == "" | w~verify("0123456789") > 0 | w~length > 15 then return "bad"
      if one \== "" & one \== w then return "bad"
      one = w
    end
    numeric digits 18
    return one % 1
  end
  if isRequest then return "none"
  return "close"

/* ---- a body, chunk coding taken off ---- */
::class ProxyBody public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute whole get unguarded          /* it ended as it should */
::method init
  expose channel framing left whole
  use strict arg channel, framing
  whole = framing == "none"
  left = 0
  if framing~datatype("W") then do
    left = framing
    whole = left = 0
  end
/* the next bytes, "" at the end, .nil when it broke off */
::method next unguarded
  expose channel framing left whole
  numeric digits 18
  if whole then return ""
  if framing == "chunked" then do
    if left = 0 then do
      size = channel~line
      if size == .nil then return .nil
      parse var size size ";" .
      size = size~strip
      if size == "" | size~length > 8 | \size~datatype("X") then return .nil
      left = size~x2d(12)
      if left = 0 then do
        do forever
          t = channel~line
          if t == .nil then return .nil
          if t == "" then leave
        end
        whole = .true
        return ""
      end
    end
    out = channel~some(min(65536, left))
    if out == .nil then return .nil
    if out == "" then return .nil
    left = left - out~length
    if left = 0 then do
      e = channel~line
      if e == .nil then return .nil
      if e \== "" then return .nil
    end
    return out
  end
  if framing == "close" then do
    out = channel~some(65536)
    if out == "" then whole = .true
    return out
  end
  out = channel~some(min(65536, left))
  if out == .nil then return .nil
  if out == "" then return .nil
  left = left - out~length
  if left = 0 then whole = .true
  return out
/* all of it, .nil when it broke or is longer than most */
::method all unguarded
  use strict arg most
  buffer = .MutableBuffer~new
  do forever
    c = self~next
    if c == .nil then return .nil
    if c == "" then return buffer~string
    buffer~append(c)
    if buffer~length > most then return .nil
  end

::routine proxySocketReady public
  /* of its own, not Socket~select: that one holds the socket while it waits, and the other
     direction of a tunnel would wait with it */
  use strict arg number, what, seconds
  r.0 = 0
  w.0 = 0
  e.0 = 0
  if what == "READ" then do
    r.0 = 1
    r.1 = number
  end
  else do
    w.0 = 1
    w.1 = number
  end
  whole = trunc(seconds)
  rc = SockSelect("r.", "w.", "e.", whole)
  return rc > 0
::requires "socket.cls"
::requires "rxsock" LIBRARY

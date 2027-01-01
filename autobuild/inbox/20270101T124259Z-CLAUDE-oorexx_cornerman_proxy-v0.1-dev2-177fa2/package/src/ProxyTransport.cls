/* ProxyTransport.cls - communications for the Cornerman browser that go through our proxy, over XTP or TCP.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.

     place = .ProxyPlace~xtp("NEWYORK1", "web.proxy", "tom", token)       or ~tcp(ip, port, user, token)
     browser = .RexxmasBrowser~new(100, .ProxyTransport~new(place, policy))
     session = .BrowserSession~new(rules, , .ProxyTransport~new(place, rules~policy))

   It keeps the contract at the top of WebTransport.cls: the browser's policy examines every
   request and redirect as before, and cookies stay with the browser.
   HTTPS: first the proxy is asked whether it holds the page for this session. If not, a tunnel is
   opened and TLS runs here, end to end with the site, with the certificate and name verified here.
   With passKeys = .true the keys of that one connection are then passed to the proxy, so that the page
   can be searched and kept there; only over a protected channel, and not unless that is said.   */

::class ProxyPlace public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute sign get unguarded
::method tcp class
  use strict arg ip, port, user, token, label = "", route = ""
  return self~new("tcp", ip, port, user, token, label, route)
::method xtp class
  use strict arg peer, service, user, token, label = "", route = ""
  return self~new("xtp", peer, service, user, token, label, route)
::method init
  expose kind one two sign
  use strict arg kind, one, two, user, token, label, route
  if label \== "" then user = user || "+" || label
  if route \== "" then user = user || "@" || route
  sign = "Basic" (user || ":" || token)~encodeBase64
::method dial unguarded
  expose kind one two
  use strict arg seconds
  if kind == "tcp" then return .TcpDial~to(one, two, seconds)
  signal on syntax name failed
  return .XtpAccess~open(one, two, seconds)
  failed:
  return .nil
::method string unguarded
  expose kind one two
  return kind one two

::class ProxyTransport public subclass WebTransport
::method module_version class unguarded
  return "0.1-dev2"
::method module_lastChanged class unguarded
  return "2027-01-01"
::attribute passKeys unguarded
::attribute lastAnswer get unguarded     /* what the proxy said it did, for the last request */
::method init
  expose place idle passKeys lastAnswer
  use strict arg place, policy = (.WebPolicy~interactive)
  self~init:super(policy)
  idle = .queue~new
  passKeys = .false
  lastAnswer = ""

/* ---- connections to the proxy that may be used again ---- */
::method idleOne private
  expose idle
  if idle~items = 0 then return .nil
  return idle~pull
::method putBack private
  expose idle
  use strict arg channel
  if idle~items >= 4 then do
    channel~close
    return
  end
  idle~queue(channel)
::method freshOne private unguarded
  expose place
  c = place~dial(self~policy~timeoutSeconds)
  if c == .nil then return .nil
  return .ProxyChannel~new(c, self~policy~timeoutSeconds)
::method hangUp unguarded
  /* closes what is idle: when the browser is finished */
  do forever
    c = self~idleOne
    if c == .nil then return
    c~close
  end

/* one message to the proxy and its answer: directory head, body; or problem */
::method talk private unguarded
  expose place
  use strict arg head, body = ""
  d = .directory~new
  head~set("Proxy-Authorization", place~sign)
  if body \== "" | head~first~word(1) \== "GET" then head~set("Content-Length", body~length)
  do try = 1 to 2
    channel = .nil
    if try = 1 then channel = self~idleOne
    used = channel \== .nil
    if \used then channel = self~freshOne
    if channel == .nil then do
      d["problem"] = "no connection to the proxy at" place
      return d
    end
    text = ""
    if channel~put(head~text || body) then text = channel~head(self~policy~timeoutSeconds * 3, 262144)
    if text == .nil | text == "" then do
      channel~close
      /* an idle connection may have been closed by the proxy meanwhile; only reading is asked again */
      if used & head~first~word(1) == "GET" then iterate
      d["problem"] = "the proxy did not answer"
      return d
    end
    leave
  end
  answer = .ProxyHead~read(text)
  if answer == .nil then do
    channel~close
    d["problem"] = "the proxy's answer could not be read"
    return d
  end
  reader = .ProxyBody~new(channel, answer~framing(.false, head~first~word(1)))
  got = reader~all(self~policy~maxBodyBytes)
  if got == .nil then do
    channel~close
    d["problem"] = "the page broke off, or is over" self~policy~maxBodyBytes "bytes"
    return d
  end
  if reader~whole & \answer~hasToken("connection", "close") & answer~framing(.false, head~first~word(1)) \== "close" then self~putBack(channel)
  else channel~close
  d["problem"] = ""
  d["head"] = answer
  d["body"] = got
  return d

::method headFor private unguarded
  use strict arg method, url, headers
  h = .ProxyHead~new(method url["text"] "HTTP/1.1")
  host = url["host"]
  if \((url["scheme"] == "http" & url["port"] = 80) | (url["scheme"] == "https" & url["port"] = 443)) then host = host || ":" || url["port"]
  h~add("Host", host)
  do n over headers~allIndexes~sort
    h~add(n, headers[n])
  end
  return h

::method fill private unguarded
  expose lastAnswer
  use strict arg outcome, answer, body
  outcome["status"] = answer~status
  outcome["body"] = body
  d = .directory~new
  do n over answer~names
    d[n~lower] = answer~get(n)
  end
  outcome["headers"] = d
  if answer~has("x-cornerman-proxy") then lastAnswer = answer~get("x-cornerman-proxy")

/* ---- the two ways out that WebTransport has, by the proxy ---- */
::method viaPlain private unguarded
  use strict arg outcome, url, ip, method, reqBody, headers
  got = self~talk(self~headFor(method, url, headers), reqBody)
  if got["problem"] \== "" then do
    outcome["error"] = got["problem"]
    return
  end
  if got["head"]~status = 407 then do
    outcome["error"] = "the proxy does not know this user and token"
    return
  end
  if got["head"]~get("x-cornerman-proxy")~left(7) == "REFUSED" then do
    outcome["error"] = got["body"]~translate(" ", "0a"x)~strip
    if got["head"]~status = 403 then outcome["refused"] = "PROXY"
    return
  end
  self~fill(outcome, got["head"], got["body"])

::method viaTls private unguarded
  expose place passKeys lastAnswer
  use strict arg outcome, url, ip, method, reqBody, headers
  channel = self~freshOne
  if channel == .nil then do
    outcome["error"] = "no connection to the proxy at" place
    return
  end
  private = channel~carrier~private
  if private & method == "GET" then do
    self~putBack(channel)
    h = self~headFor("GET", url, headers)
    h~set("Cache-Control", "only-if-cached")
    got = self~talk(h)
    if got["problem"] == "" then if got["head"]~get("x-cornerman-proxy")~left(3) == "HIT" then do
      self~fill(outcome, got["head"], got["body"])
      return
    end
    channel = self~freshOne
    if channel == .nil then do
      outcome["error"] = "no connection to the proxy at" place
      return
    end
  end
  tls = .nil
  context = .nil
  signal on syntax name failed
  h = .ProxyHead~new("CONNECT" url["host"] || ":" || url["port"] "HTTP/1.1")
  h~add("Host", url["host"] || ":" || url["port"])
  h~add("Proxy-Authorization", place~sign)
  if private & passKeys then h~add("X-Cornerman-Keys", "will-follow")
  text = ""
  if channel~put(h~text) then text = channel~head(self~policy~timeoutSeconds * 2)
  answer = .nil
  if text \== .nil then if text \== "" then answer = .ProxyHead~read(text)
  s = 0
  if answer \== .nil then s = answer~status
  if s \= 200 then do
    outcome["error"] = "the proxy opened no tunnel (" || s || ")"
    if answer \== .nil then do
      why = .ProxyBody~new(channel, answer~framing(.false))~all(4096)
      if why \== .nil then outcome["error"] = why~translate(" ", "0a"x)~strip
      if s = 403 then outcome["refused"] = "PROXY"
    end
    channel~close
    return
  end
  lastAnswer = answer~get("x-cornerman-proxy")
  welcome = lastAnswer~pos("keys=welcome") > 0
  cfg = .ApiHttpTransportConfig~new
  cfg~bridgeDirectory = self~bridgeDirectory
  cfg~caFile = self~caFile
  cfg~verifyPeer = .true
  cfg~httpVersionPolicy = "HTTP1_ONLY"
  cfg~readTimeout = self~policy~timeoutSeconds
  cfg~writeTimeout = self~policy~timeoutSeconds
  context = .ApiTlsClientContext~new(cfg)
  if welcome then dummy = .TlsKeyTap~install(context~sslContext)
  tls = .ApiTlsClientSession~new(context, .ChannelSocket~new(channel), url["host"], cfg)
  if \tls~handshake then do
    outcome["error"] = "TLS fetch failed: TLS_HANDSHAKE_FAILED" tls~lastError
    self~closeAll(tls, channel, context)
    return
  end
  h = self~headFor(method, url, headers)
  h~first = method url["path"] "HTTP/1.1"
  h~set("Connection", "close")
  if reqBody \== "" | method \== "GET" then h~set("Content-Length", reqBody~length)
  inner = .ProxyChannel~new(.TlsCarrier~new(tls), self~policy~timeoutSeconds)
  text = ""
  if tls~writeAll(h~text || reqBody) then text = inner~head(self~policy~timeoutSeconds, 262144)
  answer = .nil
  if text \== .nil then if text \== "" then answer = .ProxyHead~read(text)
  body = .nil
  if answer \== .nil then body = .ProxyBody~new(inner, answer~framing(.false, method))~all(self~policy~maxBodyBytes)
  lines = ""
  if welcome then lines = .TlsKeyTap~take(context~sslContext)
  self~closeAll(tls, channel, context)
  if answer == .nil then outcome["error"] = "TLS fetch failed: no answer that can be read"
  else if body == .nil then outcome["error"] = "TLS fetch failed: the page broke off, or is over" self~policy~maxBodyBytes "bytes"
  else self~fill(outcome, answer, body)
  if lines \== "" then self~passKeyLines(lines)
  return
  failed:
  outcome["error"] = "estate TLS transport unavailable:" condition("O")~message
  self~closeAll(tls, channel, context)
  return
::method closeAll private unguarded
  use strict arg tls, channel, context
  signal on syntax name gone
  if tls \== .nil then tls~close
  gone:
  signal on syntax name goneToo
  channel~close
  if context \== .nil then context~close
  goneToo:
  return
::method passKeyLines private unguarded
  use strict arg lines
  got = self~ask("POST", "/keys", lines)
  if got["problem"] == "" then if got["head"]~status = 200 then return .true
  self~note("the proxy did not take the keys")
  return .false

/* ---- the proxy's own pages, for programs ---- */
::method ask unguarded
  use strict arg method, path, body = ""
  h = .ProxyHead~new(method "http://proxy.cornerman" || path "HTTP/1.1")
  h~add("Host", "proxy.cornerman")
  if method == "POST" then h~add("X-Cornerman-Control", "1")
  return self~talk(h, body)
/* what this session has read: array of directories rank, id, url, title, text */
::method search unguarded
  use strict arg question
  got = self~ask("GET", "/search?as=text&q=" || .ProxyDesk~forAddress(question))
  out = .array~new
  if got["problem"] \== "" then return out
  lines = got["body"]~makeArray("0a"x)
  do i = 2 to lines~items
    if lines[i] == "" then iterate
    d = .directory~new
    parse value lines[i] with rank "09"x id "09"x url "09"x title "09"x text
    d["rank"] = rank
    d["id"] = id
    d["url"] = url
    d["title"] = title
    d["text"] = text
    out~append(d)
  end
  return out

/* the key lines of one TLS context (native/tls_keytap.c) */
::class TlsKeyTap public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method library class
  expose library
  if \var("LIBRARY") then do
    file = .context~package~name
    dir = file~left(file~lastPos("/") - 1)
    library = .foreign~load(dir~left(dir~lastPos("/")) || "bridge/tls_keytap.bridge.json")
  end
  return library
::method install class unguarded
  use strict arg context
  return self~library~install(context) = 1
::method take class unguarded
  use strict arg context
  out = .foreign~buffer(8192)
  n = self~library~take(context, out, 8192)
  text = ""
  if n > 0 then text = out~bytes~left(n)
  out~close
  return text

/* a ProxyChannel with the face of a socket, for the API Client's TLS session */
::class ChannelSocket
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant errno ""
::method init
  expose channel first
  use strict arg channel
  first = channel~rest
::method select unguarded
  expose channel first
  use strict arg reads, writes, excepts, seconds
  if writes~items > 0 then return channel~carrier~ready(seconds, "WRITE")
  if first \== "" then return 1
  return channel~carrier~ready(seconds)
::method recv unguarded
  expose channel first
  use strict arg count
  if first \== "" then do
    out = first~left(min(count, first~length))
    first = first~substr(out~length + 1)
    return out
  end
  c = channel~carrier~take(count)
  if c == .nil then return ""                    /* broken: the TLS session treats it as closed */
  return c
::method send unguarded
  expose channel
  use strict arg bytes
  if channel~put(bytes) then return bytes~length
  return -1
::method close unguarded
  return 0

/* what is inside the TLS connection, as a carrier for a ProxyChannel */
::class TlsCarrier
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant kind "tls"
::method init
  expose tls
  use strict arg tls
::method ready unguarded
  return .true
::method take unguarded
  expose tls
  use strict arg count
  return tls~read(count)
::method close unguarded
  return 0
::requires "WebTransport.cls"
::requires "ProxyWire.cls"
::requires "ProxyDesk.cls"
::requires "ApiHttpTransport.cls"
::requires "foreign.cls"

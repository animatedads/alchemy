/* ProxyServer.cls - the proxy: listens over TCP and XTP, asks web servers or other proxies of
   ours, keeps what may be kept, and lets every interrogator look.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.
   docs/DESIGN.md says how the parts work together. An HTTPS connection is never ended here:
   it passes through, end to end between the browser and the site.                            */

::class ProxyServer public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant CONTROL "proxy.cornerman"
::attribute rules get unguarded
::attribute cache get unguarded
::attribute book get unguarded
::attribute log get unguarded
::attribute counts get unguarded
::attribute names unguarded            /* the book of names; a test may put its own here */

::method init
  expose rules cache book log chain doors running clients counts prefetching names
  use strict arg rules, log = (.ProxyLog~new(""))
  if rules~problem \== "" then raise syntax 88.900 array("the rules are not usable:" rules~problem)
  if \rules~hasUsers then raise syntax 88.900 array("the rules name no user: a proxy that anyone may use is not started")
  cache = .ProxyCache~new(rules~number("CACHE-BYTES"), rules~number("CACHE-ITEM"))
  book = .SessionBook~new(rules, cache, log)
  /* the order matters: trackers go before a page is kept or read */
  chain = .array~of(.TrackerInterrogator~new(rules), .PrefetchInterrogator~new(rules), .LibraryInterrogator~new(rules))
  do p over rules~plugins
    k = .context~package~loadPackage(p[1])~findClass(p[2])
    if k == .nil then raise syntax 88.900 array("there is no public class" p[2] "in" p[1])
    chain~append(k~new(rules))
  end
  doors = .array~new
  running = .false
  clients = .identityTable~new
  counts = .ProxyCounts~new
  prefetching = .PrefetchLine~new(self)
  names = .NameBook~new

/* opens every listener; answers when all are open */
::method listen unguarded
  expose rules doors running log
  running = .true
  problem = .XtpAccess~routes(rules~xtpPeers, "/tmp/" || rules~name || ".xtp-routes")
  if problem \== "" then raise syntax 88.900 array(problem)
  if rules~xtpKeys \== "" then do
    problem = .XtpAccess~keys(rules~xtpKeys)
    if problem \== "" then raise syntax 88.900 array(problem)
  end
  do l over rules~listeners
    if l[1] == "tcp" then do
      if l[2]~left(4) \== "127." & \rules~switch("TCP-CLEAR") then ,
        raise syntax 88.900 array("tcp" l[2] "would carry tokens and pages in clear over the network; use xtp, or say tcp-clear on")
      door = .TcpDoor~new(l[2], l[3])
    end
    else door = .XtpDoor~new(l[2], l[3], \rules~switch("XTP-CLEAR"))
    doors~append(door)
    log~line("LISTEN" l~toString("L", " "))
    self~start("accepting", door)
  end
  self~start("sweeping")
  return self
::method isRunning unguarded
  expose running
  return running
::method stop unguarded
  expose running doors book prefetching
  running = .false
  prefetching~stop
  do d over doors
    d~close
  end
  do c over self~clientsNow
    c~drop
  end
  do s over book~all
    dummy = book~end(s~key, "stop")
  end
::method accepting unguarded
  expose running rules log
  use strict arg door
  do while running
    carrier = self~nextOf(door)
    if carrier == .nil then iterate
    if \self~enter(carrier) then do
      log~line("FULL" carrier~peer)
      carrier~close
      iterate
    end
    self~start("serve", carrier)
  end
::method nextOf private unguarded
  expose running log
  use strict arg door
  signal on syntax name failed
  return door~next
  failed:
  if running then do
    log~line("LISTENER" condition("O")~message)
    call SysSleep 1
  end
  return .nil
::method enter private
  expose clients rules
  use strict arg carrier
  if clients~items >= rules~number("CONNECTIONS") then return .false
  clients[carrier] = carrier
  return .true
::method leave private
  expose clients
  use strict arg carrier
  clients~remove(carrier)
::method clientsNow private
  expose clients
  return clients~allItems
::method sweeping unguarded
  expose running book
  do while running
    call SysSleep 2
    self~sweepOnce(book)
  end
::method sweepOnce private unguarded
  expose log
  use strict arg book
  signal on syntax name failed
  book~sweep
  return
  failed:
  log~line("SWEEP" condition("O")~message)

/* ---- one connection of a client ---- */
::method serve unguarded
  expose rules log
  use strict arg carrier
  signal on syntax name failed
  channel = .ProxyChannel~new(carrier, rules~number("TIMEOUT"))
  wait = rules~number("TIMEOUT")
  do while self~oneRequest(channel, wait)
    wait = 60
  end
  carrier~close
  self~leave(carrier)
  return
  failed:
  c = condition("O")
  log~line("FAILED" c~message "at line" c~position)
  carrier~close
  self~leave(carrier)
  return

/* .true when another request may follow on this connection */
::method oneRequest private unguarded
  expose rules book log counts
  use strict arg channel, wait
  text = channel~head(wait)
  if text == .nil then return .false
  if text == "" then return .false
  head = .ProxyHead~read(text)
  if head == .nil then return self~say(channel, 400, "the request could not be read")
  parse value head~first with method target version extra
  if extra \== "" | wordpos(version, "HTTP/1.1 HTTP/1.0") = 0 | \method~datatype("U") | target == "" then return self~say(channel, 400, "the request line could not be read")
  framing = head~framing(.true)
  if framing == "bad" then return self~say(channel, 400, "the length of the request is told in two ways")
  known = book~enter(head)
  if known == .nil then do
    counts~add("denied")
    log~line("DENIED" channel~carrier~peer)
    h = .ProxyHead~new("HTTP/1.1 407 Proxy Authentication Required")
    h~add("Proxy-Authenticate", 'Basic realm="Cornerman proxy"')
    return self~sendWhole(channel, h, "text/plain", "This proxy needs a user and a token." || "0a"x, .false, method)
  end
  session = known["session"]
  again = version == "HTTP/1.1" & \head~hasToken("connection", "close") & \head~hasToken("proxy-connection", "close")
  body = .ProxyBody~new(channel, framing)
  if method == "CONNECT" then do
    self~tunnel(channel, head, target, known)
    return .false
  end
  if head~get("expect")~lower == "100-continue" then do
    if \channel~put("HTTP/1.1 100 Continue" || "0d0a0d0a"x) then return .false
    head~remove("expect")
  end
  if target~left(1) == "/" then target = "http://" || head~get("host") || target
  url = .WebUrl~parseURL(target)
  if url["host"] == self~CONTROL then return .ProxyDesk~new(self)~answer(channel, head, method, url, body, session, known["route"]) & again
  x = .ProxyExchange~new(self, session, method, url, head)
  x~version = version
  x~secureChannel = channel~carrier~private
  x~route = known["route"]
  x~body = body
  kept = self~exchange(x, channel)
  /* what the client sent and nobody read would be taken for its next request */
  if \body~whole then return .false
  return again & kept

/* a short answer of our own */
::method say unguarded
  use strict arg channel, status, why, x = .nil, method = "GET"
  h = .ProxyHead~new("HTTP/1.1" status self~reason(status))
  if x \== .nil then self~stamp(h, x, "REFUSED")
  dummy = self~sendWhole(channel, h, "text/plain; charset=utf-8", "Cornerman proxy:" why || "0a"x, .false, method)
  return .false
::method reason unguarded
  use strict arg status
  select
    when status = 200 then return "OK"
    when status = 304 then return "Not Modified"
    when status = 400 then return "Bad Request"
    when status = 403 then return "Forbidden"
    when status = 404 then return "Not Found"
    when status = 502 then return "Bad Gateway"
    when status = 504 then return "Gateway Timeout"
    when status = 508 then return "Loop Detected"
    otherwise return "Status"
  end
::method sendWhole unguarded
  use strict arg channel, head, type, body, again = .true, method = "GET"
  if type \== "" then head~set("Content-Type", type)
  head~set("Content-Length", body~length)
  if \again then head~set("Connection", "close")
  if method == "HEAD" then body = ""
  if \channel~put(head~text || body) then return .false
  return again
::method stamp unguarded
  expose rules
  use strict arg head, x, how
  text = how || "; route=" || x~route
  do n over x~counted
    text = text || ";" n || "=" || x~counted[n]
  end
  head~set("X-Cornerman-Proxy", text)
  head~add("Via", "1.1" rules~name)
  return head

/* ---- interrogators ---- */
::method ask private unguarded
  expose chain log
  use strict arg what, x, head = .nil, body = .nil
  do i over chain
    if \i~hasMethod(what) then iterate
    body = self~askOne(i, what, x, head, body)
    if x~refused \== "" then leave
  end
  return body
::method askOne private unguarded
  expose log
  use strict arg i, what, x, head, body
  signal on syntax name failed
  select
    when what == "REQUEST" then i~request(x)
    when what == "ANSWER" then i~answer(x, head)
    when what == "PAGE" then return i~page(x, head, body)
    otherwise i~seen(x, head, body)
  end
  return body
  failed:
  log~line("INTERROGATOR" i~class~id what condition("O")~message)
  return body

/* ---- one request, answered from the shelf or by asking ---- */
::method exchange unguarded
  expose rules cache log counts
  use strict arg x, channel = .nil
  head = x~head
  /* a request that has been here goes round in a circle */
  if (", " || head~get("via") || ",")~pos(" " || rules~name || ",") > 0 then return self~end(x, channel, 508, "this request has been through" rules~name "already")
  wanted = head~get("x-cornerman-route")
  if wanted \== "" then x~route = wanted
  do n over head~names
    if n~left(12)~lower == "x-cornerman-" then head~remove(n)
  end
  onlyKept = head~hasToken("cache-control", "only-if-cached")
  fresh = head~hasToken("cache-control", "no-cache") | head~directive("cache-control", "max-age") == "0" | head~get("pragma")~lower == "no-cache"
  head~dropHop
  self~ask("REQUEST", x)
  if x~refused \== "" then return self~end(x, channel, x~refused, x~reason)
  url = x~url
  if wordpos(url["scheme"], "http https") = 0 | \.WebPolicy~goodHost(url["host"]) then return self~end(x, channel, 400, "not an address this proxy takes")
  if x~route == "" then x~route = rules~routeFor(url["host"])
  if \rules~routes~hasIndex(x~route) then return self~end(x, channel, 400, "there is no route" x~route)
  if url["scheme"] == "https" then do
    if \x~secureChannel then return self~end(x, channel, 403, "https pages in clear only over a protected channel; use CONNECT")
    if x~method \== "GET" & x~method \== "HEAD" then return self~end(x, channel, 403, "https: only reading, use CONNECT for this")
  end
  signed = x~isSigned
  may = x~method == "GET" | x~method == "HEAD"
  copy = .nil
  if may & \head~has("range") then do
    copy = self~onShelf(x, signed)
    if copy \== .nil then if \fresh & copy["until"] > cache~class~now then return self~fromShelf(x, channel, copy, "HIT")
  end
  if onlyKept then return self~end(x, channel, 504, "not kept here")
  if url["scheme"] == "https" & signed then return self~end(x, channel, 403, "an https request with cookie or password goes by CONNECT")
  /* two who ask the same at the same time */
  claim = ""
  if x~method == "GET" & \signed & \fresh & \head~has("range") then do
    claim = "SHARED" x~route url["text"]
    if \cache~claim(claim) then do
      claim = ""
      cache~await("SHARED" x~route url["text"])
      copy = self~onShelf(x, signed)
      if copy \== .nil then if copy["until"] > cache~class~now then return self~fromShelf(x, channel, copy, "HIT")
    end
  end
  x~claim = claim
  signal on syntax name failed
  kept = self~fetch(x, channel, copy)
  self~letGo(x)
  return kept
  failed:
  self~letGo(x)
  raise propagate
::method letGo private unguarded
  expose cache
  use strict arg x
  if x~claim \== "" then cache~release(x~claim)
  x~claim = ""

::method onShelf private unguarded
  expose cache
  use strict arg x, signed
  copy = .nil
  if x~session \== .nil then copy = cache~find(x~session~key, x~route, x~url["text"], x~head)
  if copy \== .nil then return copy
  copy = cache~find("SHARED", x~route, x~url["text"], x~head)
  /* who is signed in gets a page made for everybody only when its server says it is for all */
  if copy \== .nil & signed then if \copy["head"]~hasToken("cache-control", "public") then return .nil
  return copy

::method fromShelf private unguarded
  expose cache counts
  use strict arg x, channel, copy, how
  numeric digits 18
  counts~add("hits")
  h = copy["head"]~copyHead
  body = copy["body"]
  x~status = h~status
  x~type = h~get("content-type")
  x~took = how
  h~set("Age", max(0, cache~class~now - copy["at"]))
  self~stamp(h, x, how)
  if channel \== .nil then do
    tag = x~head~get("if-none-match")
    since = x~head~get("if-modified-since")
    same = tag \== "" & h~get("etag") \== "" & tag~pos(h~get("etag")) > 0
    if tag == "" & since \== "" then same = since == h~get("last-modified")
    if same then do
      h~first = "HTTP/1.1 304 Not Modified"
      h~remove("content-length")
      ok = channel~put(h~text)
    end
    else ok = self~sendWhole(channel, h, "", body, .true, x~method)
  end
  else ok = .true
  x~result(h, body)
  self~finished(x, h, body)
  return ok

/* what is done when the user has the answer */
::method finished private unguarded
  expose log
  use strict arg x, head, body
  if x~session \== .nil then x~session~note(x~took x~status x~method x~url["text"])
  log~line(x~took x~status x~method x~url["scheme"] || "://" || x~url["host"] "route" x~route "for" x~who)
  if body \== .nil & x~method == "GET" then self~ask("SEEN", x, head, body)

::method end private unguarded
  expose counts log
  use strict arg x, channel, status, why
  x~status = status
  x~reason = why
  x~took = "REFUSED"
  if status = 403 then counts~add("refused")
  if x~session \== .nil then x~session~note("REFUSED" status x~method x~url["text"] "(" || why || ")")
  log~line("REFUSED" status x~method x~url["scheme"] || "://" || x~url["host"] why "for" x~who)
  if channel \== .nil then self~say(channel, status, why, x, x~method)
  return .false

/* ---- asking the server, or the next proxy ---- */
::method fetch private unguarded
  expose rules cache counts log
  use strict arg x, channel, copy
  route = rules~routes[x~route]
  head = x~head
  if copy \== .nil then do
    h = copy["head"]
    if h~get("etag") \== "" then head~set("If-None-Match", h~get("etag"))
    else if h~get("last-modified") \== "" then head~set("If-Modified-Since", h~get("last-modified"))
    else copy = .nil
  end
  counts~add("asked")
  if x~url["scheme"] == "https" & route[1] == "direct" then do
    got = self~fetchSecure(x)
    if got["problem"] \== "" then return self~end(x, channel, 502, got["problem"])
    answer = got["head"]
    return self~answered(x, channel, copy, answer, .nil, got["body"])
  end
  up = self~upstream(route, x~url)
  if up["problem"] \== "" then return self~end(x, channel, up["status"], up["problem"])
  line = .ProxyChannel~new(up["carrier"], rules~number("TIMEOUT"))
  signal on syntax name failed
  kept = self~talk(x, channel, copy, line, up)
  line~close
  return kept
  failed:
  line~close
  raise propagate

::method talk private unguarded
  expose rules
  use strict arg x, channel, copy, line, up
  h = x~head~copyHead
  url = x~url
  host = url["host"]
  if \((url["scheme"] == "http" & url["port"] = 80) | (url["scheme"] == "https" & url["port"] = 443)) then host = host || ":" || url["port"]
  h~set("Host", host)
  h~set("Accept-Encoding", "identity")
  h~set("Connection", "close")
  target = url["path"]
  if up["peer"] then do
    target = url["text"]
    h~set("Proxy-Authorization", up["sign"])
    h~add("Via", "1.1" rules~name)
  end
  if x~purpose == "PREFETCH" then h~set("Sec-Purpose", "prefetch")
  h~first = x~method target "HTTP/1.1"
  framing = "none"
  if x~body \== .nil then framing = x~head~framing(.true)
  body = x~body
  if body \== .nil then if \body~whole & framing == "none" then do
    /* the length was told as chunks, and dropHop took that away */
    h~set("Transfer-Encoding", "chunked")
    framing = "chunked"
  end
  if \line~put(h~text) then return self~end(x, channel, 502, "the server took no request")
  if body \== .nil then do
    do while \body~whole
      c = body~next
      if c == .nil then return self~end(x, channel, 400, "the request broke off")
      if c == "" then leave
      if framing == "chunked" then c = c~length~d2x || "0d0a"x || c || "0d0a"x
      if \line~put(c) then return self~end(x, channel, 502, "the server broke off")
    end
    if framing == "chunked" then dummy = line~put("0" || "0d0a0d0a"x)
  end
  do forever
    text = line~head(rules~number("TIMEOUT"))
    if text == .nil then return self~end(x, channel, 504, "the server did not answer in time")
    if text == "" then return self~end(x, channel, 502, "the server closed without an answer")
    answer = .ProxyHead~read(text)
    if answer == .nil then return self~end(x, channel, 502, "the server's answer could not be read")
    if answer~status = 0 then return self~end(x, channel, 502, "the server's answer could not be read")
    if answer~status >= 200 then leave
  end
  if up["peer"] & answer~status = 407 then return self~end(x, channel, 502, "the proxy of route" x~route "does not know us")
  framing = answer~framing(.false, x~method)
  if framing == "bad" then return self~end(x, channel, 502, "the length of the answer is told in two ways")
  return self~answered(x, channel, copy, answer, .ProxyBody~new(line, framing), .nil)

/* the head is here. body: a ProxyBody to read, or whole: all of it already */
::method answered private unguarded
  expose rules cache counts
  use strict arg x, channel, copy, answer, body, whole
  told = answer~get("content-length")
  answer~dropHop
  answer~remove("content-length")
  do n over answer~names
    if n~left(12)~lower == "x-cornerman-" then answer~remove(n)
  end
  if copy \== .nil & answer~status = 304 then do
    merged = copy["head"]~copyHead
    do n over .array~of("cache-control", "expires", "date")
      if answer~has(n) then merged~set(n, answer~get(n))
    end
    j = .CacheJudge~judge(rules, "GET", x~url["host"], .ProxyHead~new, merged, x~purpose)
    copy = cache~renew(copy, answer, j["seconds"])
    counts~add("renewed")
    /* the condition was ours; the client's own, if it had one, is weighed by fromShelf */
    if \x~hadCondition then do
      x~head~remove("if-none-match")
      x~head~remove("if-modified-since")
    end
    return self~fromShelf(x, channel, copy, "RENEWED")
  end
  x~status = answer~status
  x~type = answer~get("content-type")
  x~took = "MISS"
  self~ask("ANSWER", x, answer)
  if x~method == "HEAD" then do
    if told \== "" then answer~set("Content-Length", told)
    self~stamp(answer, x, "PASS")
    x~took = "PASS"
    if channel \== .nil then ok = channel~put(answer~text)
    else ok = .true
    self~finished(x, answer, .nil)
    return ok
  end
  j = .CacheJudge~judge(rules, x~method, x~url["host"], x~head, answer, x~purpose)
  if j["shelf"] == "SESSION" & x~session == .nil then j["shelf"] = ""
  /* nobody else waits for something that will not be there for them */
  if j["shelf"] \== "SHARED" then self~letGo(x)
  textual = wordpos(x~type, "text/html text/plain application/xhtml+xml text/markdown") > 0
  limit = rules~number("BODY-BYTES")
  hold = whole \== .nil | j["shelf"] \== "" | textual | channel == .nil
  if told~datatype("W") & whole == .nil then if told > limit then hold = .false
  if \hold & channel == .nil then return self~end(x, channel, 502, "the answer is over" limit "bytes")
  if hold & whole == .nil then do
    buffer = .MutableBuffer~new
    do forever
      c = body~next
      if c == .nil then return self~end(x, channel, 502, "the server broke off in the middle")
      if c == "" then leave
      buffer~append(c)
      if buffer~length > limit then leave
    end
    whole = buffer~string
    if whole~length > limit then do
      if channel == .nil then return self~end(x, channel, 502, "the answer is over" limit "bytes")
      return self~passOn(x, channel, answer, body, whole)
    end
  end
  if \hold then return self~passOn(x, channel, answer, body, "", told)
  if answer~get("content-encoding")~lower~strip == "gzip" then do
    /* it was asked for as plain text; some servers send this all the same */
    plain = gunzipped(whole, limit)
    if plain \== .nil then do
      whole = plain
      answer~remove("content-encoding")
      answer~remove("content-md5")
    end
  end
  readable = \answer~has("content-encoding")
  if textual & readable then do
    changed = self~ask("PAGE", x, answer, whole)
    if changed \== whole then do
      whole = changed
      do n over .array~of("content-md5", "digest", "repr-digest", "content-digest", "accept-ranges")
        answer~remove(n)
      end
      /* another text than the server's: its strong tag would claim that they are the same */
      tag = answer~get("etag")
      if tag \== "" & tag~left(2) \== "W/" then answer~set("ETag", "W/" || tag)
    end
  end
  if j["shelf"] \== "" then do
    shelf = "SHARED"
    if j["shelf"] == "SESSION" then shelf = x~session~key
    if cache~store(shelf, x~route, x~url["text"], x~head, answer, whole, j["seconds"]) then x~shelf = j["shelf"]
  end
  self~letGo(x)
  self~stamp(answer, x, x~took)
  ok = .true
  if channel \== .nil then ok = self~sendWhole(channel, answer, "", whole, .true, x~method)
  if answer~status = 204 | answer~status = 304 then whole = ""
  x~result(answer, whole)
  if \readable then whole = .nil
  self~finished(x, answer, whole)
  return ok

/* too big or not text: through without being held */
::method passOn private unguarded
  use strict arg x, channel, answer, body, begun, told = ""
  self~letGo(x)
  x~took = "PASS"
  self~stamp(answer, x, "PASS")
  chunks = .false
  close = .false
  if body~whole then nop
  else if told~datatype("W") & begun == "" then answer~set("Content-Length", told)
  else if x~version == "HTTP/1.1" then do
    answer~set("Transfer-Encoding", "chunked")
    chunks = .true
  end
  else close = .true
  if close then answer~set("Connection", "close")
  if body~whole & begun == "" then if wordpos(answer~status, "204 304") = 0 then answer~set("Content-Length", 0)
  if \channel~put(answer~text) then return .false
  c = begun
  do forever
    if c \== "" then do
      if chunks then c = c~length~d2x || "0d0a"x || c || "0d0a"x
      if \channel~put(c) then return .false
    end
    c = body~next
    if c == .nil then return .false        /* the client sees it broken off, as it was */
    if c == "" then leave
  end
  if chunks then if \channel~put("0" || "0d0a0d0a"x) then return .false
  self~finished(x, answer, .nil)
  return \close

/* ---- the way out ---- */
/* directory: carrier, peer, sign, problem, status */
::method upstream unguarded
  expose rules names
  use strict arg route, url
  d = .directory~new
  d["problem"] = ""
  d["status"] = 502
  d["peer"] = route[1] \== "direct"
  d["sign"] = ""
  seconds = rules~number("TIMEOUT")
  signal on syntax name failed
  select
    when route[1] == "direct" then do
      ip = self~addressFor(url, d)
      if ip == "" then return d
      d["carrier"] = .TcpDial~to(ip, url["port"], seconds, rules~exitAddress)
      if d["carrier"] == .nil then d["problem"] = "no connection to" url["host"] || ":" || url["port"]
    end
    when route[1] == "tcp" then do
      d["sign"] = "Basic" (route[4] || ":" || route[5])~encodeBase64
      d["carrier"] = .TcpDial~to(route[2], route[3], seconds)
      if d["carrier"] == .nil then d["problem"] = "no connection to the proxy" route[2] || ":" || route[3]
    end
    otherwise do
      d["sign"] = "Basic" (route[4] || ":" || route[5])~encodeBase64
      d["carrier"] = .XtpAccess~open(route[2], route[3], seconds)
    end
  end
  return d
  failed:
  d["problem"] = "no connection by this route:" condition("O")~message
  return d
/* the address to connect to, examined: a proxy inside the estate must not be a way into it */
::method addressFor private unguarded
  expose rules names
  use strict arg url, d
  ip = names~of(url["host"])
  if ip == "" then do
    d["problem"] = "no address for" url["host"]
    return ""
  end
  if \.WebPolicy~isPublic(ip) then if \rules~isPrivateAllowed(ip, url["port"]) then do
    d["problem"] = url["host"] "is" ip || ", which is not on the public internet"
    d["status"] = 403
    return ""
  end
  return ip

/* a page over HTTPS that the proxy asks for itself: only for what needs no sign-in */
::method fetchSecure private unguarded
  expose rules
  use strict arg x
  d = .directory~new
  d["problem"] = ""
  ip = self~addressFor(x~url, d)
  if ip == "" then return d
  signal on syntax name failed
  cfg = .ProxyTls~config(rules~number("TIMEOUT"), rules~number("BODY-BYTES"))
  headers = .directory~new
  do n over x~head~names
    if wordpos(n~lower, "host content-length accept-encoding") = 0 then headers[n~lower] = x~head~get(n)
  end
  headers["accept-encoding"] = "identity"
  if x~purpose == "PREFETCH" then headers["sec-purpose"] = "prefetch"
  transport = .ApiHttpsTransport~new(cfg, .ProxyDialer~new(ip, rules~number("TIMEOUT"), rules~exitAddress))
  r = transport~execute(.ApiRequest~new("proxy", x~method, x~url["text"], headers))
  transport~close
  if r~errorCode \== "" then do
    detail = ""
    if r~headers~hasIndex("x-oorexx-transport-detail") then detail = r~headers["x-oorexx-transport-detail"]
    d["problem"] = "https:" r~errorCode detail
    return d
  end
  h = .ProxyHead~new("HTTP/1.1" r~status self~reason(r~status))
  do n over r~headers~allIndexes~sort
    h~add(n, r~headers[n])
  end
  d["head"] = h
  d["body"] = r~body
  return d
  failed:
  d["problem"] = "https:" condition("O")~message
  return d

/* ---- prefetch: the same way as any request, for nobody ---- */
::method prefetch unguarded
  expose prefetching
  use strict arg address, from
  prefetching~put(address, from~route)
::method prefetchOne unguarded
  expose rules cache counts log
  use strict arg address, route
  signal on syntax name failed
  h = .ProxyHead~new("")
  h~add("User-Agent", "Cornerman-Proxy/0.1 (prefetch)")
  h~add("Accept", "text/html,application/xhtml+xml")
  x = .ProxyExchange~new(self, .nil, "GET", .WebUrl~parseURL(address), h)
  x~purpose = "PREFETCH"
  x~route = route
  x~secureChannel = .true
  if cache~find("SHARED", route, address, h) \== .nil then return
  counts~add("prefetched")
  dummy = self~exchange(x)
  return
  failed:
  log~line("PREFETCH" condition("O")~message)
::method prefetchPending unguarded
  expose prefetching
  return prefetching~pending

/* a page for the desk (compare): asked for afresh by one route */
::method retrieve unguarded
  use strict arg session, address, route, agent
  h = .ProxyHead~new("")
  h~add("User-Agent", agent)
  h~add("Accept", "text/html,*/*;q=0.5")
  h~add("Accept-Language", "en-GB,en")
  h~add("Cache-Control", "no-cache")
  x = .ProxyExchange~new(self, session, "GET", .WebUrl~parseURL(address), h)
  x~purpose = "COMPARE"
  x~route = route
  x~secureChannel = .true
  dummy = self~exchange(x)
  return x

/* ---- HTTPS, through ---- */
::method tunnel private unguarded
  expose rules counts log
  use strict arg channel, head, target, known
  session = known["session"]
  parse var target host ":" port
  url = .WebUrl~parseURL("https://" || target || "/")
  x = .ProxyExchange~new(self, session, "CONNECT", url, head)
  x~route = known["route"]
  if head~get("x-cornerman-route") \== "" then x~route = head~get("x-cornerman-route")
  if (", " || head~get("via") || ",")~pos(" " || rules~name || ",") > 0 then return self~end(x, channel, 508, "this request has been through" rules~name "already")
  if port == "" | \.WebPolicy~goodHost(url["host"]) then return self~end(x, channel, 400, "CONNECT needs a host and a port")
  if \rules~mayConnect(url["port"]) & \rules~isPrivateAllowed(url["host"], url["port"]) then do
    /* a private test site is listed by its address */
    ip = self~nameOf(url["host"])
    if \rules~isPrivateAllowed(ip, url["port"]) then return self~end(x, channel, 403, "CONNECT to port" url["port"] "is not allowed")
  end
  self~ask("REQUEST", x)
  if x~refused \== "" then return self~end(x, channel, x~refused, x~reason)
  if x~route == "" then x~route = rules~routeFor(url["host"])
  if \rules~routes~hasIndex(x~route) then return self~end(x, channel, 400, "there is no route" x~route)
  up = self~upstream(rules~routes[x~route], url)
  if up["problem"] \== "" then return self~end(x, channel, up["status"], up["problem"])
  line = .ProxyChannel~new(up["carrier"], rules~number("TIMEOUT"))
  if up["peer"] then do
    h = .ProxyHead~new("CONNECT" url["host"] || ":" || url["port"] "HTTP/1.1")
    h~add("Host", url["host"] || ":" || url["port"])
    h~add("Proxy-Authorization", up["sign"])
    h~add("Via", "1.1" rules~name)
    dummy = line~put(h~text)
    text = line~head(rules~number("TIMEOUT"))
    a = .nil
    if text \== .nil then if text \== "" then a = .ProxyHead~read(text)
    s = 0
    if a \== .nil then s = a~status
    if s \= 200 then do
      line~close
      return self~end(x, channel, 502, "the proxy of route" x~route "answered" s)
    end
  end
  /* recorded only when the browser says that its keys will follow, over a channel that is fit for them */
  recording = .nil
  if head~get("x-cornerman-keys") == "will-follow" & rules~switch("SEARCH") & rules~number("CAPTURE-BYTES") > 0 then ,
    if channel~carrier~private & rules~mayCapture(url["host"]) then recording = .TlsRecording~new(url["text"], x~route, rules~number("CAPTURE-BYTES"))
  h = .ProxyHead~new("HTTP/1.1 200 Connection established")
  how = "TUNNEL"
  if recording \== .nil then how = "TUNNEL; keys=welcome"
  h~add("X-Cornerman-Proxy", how || "; route=" || x~route)
  if \channel~put(h~text) then do
    line~close
    return .false
  end
  counts~add("tunnels")
  x~status = 200
  x~took = "TUNNEL"
  session~note("TUNNEL" url["host"] || ":" || url["port"] "route" x~route)
  log~line("TUNNEL" url["host"] "route" x~route "for" x~who)
  t = .ProxyTunnel~new(channel, line, recording, rules~number("TUNNEL-IDLE"))
  t~run
  line~close
  channel~close
  if recording \== .nil then do
    session~vault~finished(recording)
    self~interrogate(session)
  end
  return .false
::method nameOf unguarded
  expose names
  use strict arg host
  return names~of(host)

/* recordings whose keys are here become pages: kept on the session's own shelf and in its library */
::method interrogate unguarded
  expose log counts
  use strict arg session
  n = 0
  do pair over session~vault~matched
    n = n + self~readRecording(session, pair[1], pair[2])
  end
  return n
::method readRecording private unguarded
  expose rules cache log counts
  use strict arg session, recording, keys
  signal on syntax name failed
  t = recording~open(keys)
  host = .WebUrl~parseURL(recording~url)["host"]
  if \t~ok then do
    session~note("UNREAD https://" || host "(" || t~reason || ")")
    log~line("UNREAD" host t~reason)
    return 0
  end
  asked = .ProxyChannel~new(.TextCarrier~new(t~client), 1)
  came = .ProxyChannel~new(.TextCarrier~new(t~server), 1)
  n = 0
  do forever
    text = asked~head(1)
    if text == .nil then leave
    if text == "" then leave
    request = .ProxyHead~read(text)
    if request == .nil then do
      session~note("UNREAD https://" || host "(not HTTP/1.1)")
      leave
    end
    parse value request~first with method target .
    dummy = .ProxyBody~new(asked, request~framing(.true))~all(rules~number("CAPTURE-BYTES"))
    text = came~head(1)
    if text == .nil then leave
    if text == "" then leave
    answer = .ProxyHead~read(text)
    if answer == .nil then leave
    framing = answer~framing(.false, method)
    if framing == "bad" then leave
    body = .ProxyBody~new(came, framing)~all(rules~number("CAPTURE-BYTES"))
    if body == .nil then leave
    n = n + 1
    x = .ProxyExchange~new(self, session, method, .WebUrl~parseURL(recording~url~strip("T", "/") || target), request)
    x~route = recording~route
    x~status = answer~status
    x~wasOpened = .true
    x~took = "OPENED"
    answer~dropHop
    answer~remove("content-length")
    if answer~get("content-encoding")~lower~strip == "gzip" then do
      plain = gunzipped(body, rules~number("BODY-BYTES"))
      if plain \== .nil then do
        body = plain
        answer~remove("content-encoding")
      end
    end
    if answer~has("content-encoding") then iterate
    x~type = answer~get("content-type")
    counts~add("opened")
    j = .CacheJudge~judge(rules, method, x~url["host"], request, answer, "BROWSE", .true)
    if j["shelf"] \== "" then dummy = cache~store(session~key, x~route, x~url["text"], request, answer, body, j["seconds"])
    self~finished(x, answer, body)
  end
  return n
  failed:
  log~line("UNREAD" condition("O")~message)
  return 0

/* ------------------------------------------------------------------ */
::class ProxyExchange public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute server get unguarded
::attribute session get unguarded
::attribute method get unguarded
::attribute url get unguarded
::attribute head get unguarded
::attribute counted get unguarded
::attribute hadCondition get unguarded
::attribute version unguarded
::attribute body unguarded
::attribute secureChannel unguarded
::attribute route unguarded
::attribute purpose unguarded       /* BROWSE, PREFETCH or COMPARE */
::attribute status unguarded
::attribute type get unguarded
::attribute refused get unguarded
::attribute reason unguarded
::attribute took unguarded
::attribute claim unguarded
::attribute shelf unguarded
::attribute wasOpened unguarded
::attribute gotHead get unguarded
::attribute gotBody get unguarded
::method init
  expose server session method url head counted hadCondition version body secureChannel route purpose status type refused reason took claim shelf wasOpened gotHead gotBody full
  use strict arg server, session, method, url, head
  counted = .directory~new
  hadCondition = head~has("if-none-match") | head~has("if-modified-since")
  version = "HTTP/1.1"
  body = .nil
  secureChannel = .false
  route = ""
  purpose = "BROWSE"
  status = 0
  type = ""
  full = ""
  refused = ""
  reason = ""
  took = ""
  claim = ""
  shelf = ""
  wasOpened = .false
  gotHead = .nil
  gotBody = .nil
::attribute type set unguarded
  expose type full
  use strict arg full
  parse lower var full type ";" .
  type = type~strip
::method charset unguarded
  expose full
  use strict arg bytes
  parse lower var full "charset=" c ";" .
  c = c~strip~strip("B", '"')
  if c \== "" then return c
  /* a page may say it itself, near its beginning */
  parse value bytes~left(1024)~lower with "charset=" c .
  return c~strip("L", '"')~strip("L", "'")~translate(" ", '"''/>')~word(1)
::method goTo unguarded
  expose url
  use strict arg address
  url = .WebUrl~parseURL(address)
::method refuse unguarded
  expose refused reason
  use strict arg status, why
  refused = status
  reason = why
::method count unguarded
  expose counted server
  use strict arg what
  if \counted~hasIndex(what) then counted[what] = 0
  counted[what] = counted[what] + 1
  server~counts~add(what)
::method who unguarded
  expose session purpose
  if session == .nil then return purpose~lower
  return session~key
::method isSigned unguarded
  expose head
  return head~has("cookie") | head~has("authorization")
/* asked for by a page of another site, and not by going there */
::method isThirdParty unguarded
  expose head url
  if head~get("sec-fetch-dest") == "document" | head~get("sec-fetch-mode") == "navigate" then return .false
  s = head~get("sec-fetch-site")
  if s \== "" then return s == "cross-site"
  return .false
/* a page someone goes to, as far as the request tells: browsers of today say it, ours and old
   ones ask for HTML first */
::method isDocument unguarded
  expose head wasOpened
  d = head~get("sec-fetch-dest")
  if d \== "" then return d == "document"
  return head~get("accept")~lower~left(9) == "text/html"
/* a script, style sheet, frame, or what a script asks for */
::method isPart unguarded
  expose head
  d = head~get("sec-fetch-dest")
  return d \== "" & d \== "document"
::method result unguarded
  expose gotHead gotBody
  use strict arg gotHead, gotBody

/* both directions of a tunnel; the bytes are looked at by nobody */
::class ProxyTunnel public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose client server recording idle last over
  use strict arg client, server, recording, idle
  over = .false
  last = .ProxyCache~now
::method run unguarded
  expose client server recording over
  back = self~start("pass", server, client, "CAME")
  self~pass(client, server, "SENT")
  dummy = back~result
::method pass unguarded
  expose recording idle last over
  use strict arg from, to, which
  signal on syntax name broken
  c = from~rest
  do forever
    if c \== "" then do
      last = .ProxyCache~now
      if recording \== .nil then do
        if which == "SENT" then recording~sent(c)
        else recording~came(c)
      end
      if \to~put(c) then leave
    end
    do while \from~carrier~ready(1)
      if over then return 0
      if .ProxyCache~now - last > idle then do
        over = .true
        return 0
      end
    end
    c = from~carrier~take(65536)
    if c == .nil then leave
    if c == "" then do
      /* this side has said all; the other may still be answering */
      dummy = to~finish
      if which == "CAME" then over = .true
      return 0
    end
  end
  broken:
  over = .true
  return 0

/* text read as if it came over a network */
::class TextCarrier
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant kind "text"
::method init
  expose text
  use strict arg text
::method ready unguarded
  return .true
::method take unguarded
  expose text
  use strict arg count
  out = text
  text = ""
  return out
::method close unguarded
  return 0

::class PrefetchLine
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant LONGEST 100
::method init
  expose server waiting known workers stopped
  use strict arg server
  waiting = .queue~new
  known = .set~new
  workers = 0
  stopped = .false
::method put
  expose waiting known workers stopped
  use strict arg address, route
  if stopped | waiting~items >= self~LONGEST then return
  if known~hasIndex(route address) then return
  known~put(route address)
  waiting~queue(.array~of(address, route))
  if workers < 2 then do
    workers = workers + 1
    self~start("work")
  end
::method next
  expose waiting workers stopped
  if waiting~items = 0 | stopped then do
    workers = workers - 1
    return .nil
  end
  return waiting~pull
::method done
  expose known
  use strict arg address, route
  known~remove(route address)
::method work unguarded
  expose server
  do forever
    job = self~next
    if job == .nil then return
    server~prefetchOne(job[1], job[2])
    self~done(job[1], job[2])
  end
::method pending
  expose waiting workers
  return waiting~items + workers
::method stop
  expose stopped
  stopped = .true

/* names and addresses, for a minute: one lookup at a time in the process (see WebPolicy.cls) */
::class NameBook public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose table asker seconds
  use strict arg asker = (.NameLookUp), seconds = 60
  table = .directory~new
::method of unguarded
  expose asker
  use strict arg host
  ip = self~held(host)
  if ip \== "" then return ip
  ip = asker~ask(host)
  if ip \== "" then self~hold(host, ip)
  return ip
::method held
  expose table
  use strict arg host
  if \table~hasIndex(host) then return ""
  if table[host][2] < .ProxyCache~now then return ""
  return table[host][1]
::method hold
  expose table seconds
  use strict arg host, ip
  if table~items > 5000 then table = .directory~new
  table[host] = .array~of(ip, .ProxyCache~now + seconds)

::class ProxyCounts
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose table
  table = .directory~new
::method add
  expose table
  use strict arg what
  if \table~hasIndex(what) then table[what] = 0
  table[what] = table[what] + 1
::method of
  expose table
  use strict arg what
  if \table~hasIndex(what) then return 0
  return table[what]
::method all
  expose table
  return table~copy

::class ProxyDialer subclass ApiSocketConnector
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose ip seconds from
  use strict arg ip, seconds, from
::method connect
  expose ip seconds from
  use strict arg url, config, request = .nil, session = .nil
  c = .TcpDial~to(ip, url~port, seconds, from)
  if c == .nil then return .nil
  return c~sock

::class ProxyTls public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* the browser's own settings for TLS: certificates and names are verified */
::method config class unguarded
  use strict arg seconds, most
  t = .WebTransport~new
  cfg = .ApiHttpTransportConfig~new
  cfg~bridgeDirectory = t~bridgeDirectory
  cfg~caFile = t~caFile
  cfg~verifyPeer = .true
  cfg~followRedirects = .false
  cfg~httpVersionPolicy = "HTTP1_ONLY"
  cfg~readTimeout = seconds
  cfg~writeTimeout = seconds
  cfg~maxBodyBytes = most
  return cfg

/* one line for each step, through the estate's logging framework. Hosts and outcomes, never an
   address with its path, a header or a word of a page. */
::class ProxyLog public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose log
  use strict arg file, echo = .false
  service = .LogService~new("cornerman-proxy")
  service~addTarget(.ProxyLogFile~new("file", file, echo))
  service~addRule(.LogRule~new("proxy", "cornerman-proxy", "PROXYLOG", "LINE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
  log = service~loggerFor(self, "LINE")
::method line
  expose log
  use strict arg text
  log~log(.Log~INFO, text)
::class ProxyLogFile subclass LogMemoryTarget
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose file echo
  use strict arg name, file, echo
  self~init:super(name)
::method accept public
  expose file echo
  use strict arg event
  line = .DateTime~new~toTimeZone(0)~isoDate~left(19) || "Z" event~payload~string~translate("", xrange("00"x, "1f"x), " ")
  if file \== "" then do
    call lineout file, line
    call lineout file
    /* two files of 5 MB at most: a log must not fill the disk of its node */
    if .File~new(file)~length > 5000000 then do
      call SysFileDelete file || ".1"
      call SysFileMove file, file || ".1"
    end
  end
  if echo then .stderr~~lineout(line)~flush
  return .true

::routine gunzipped public
  use strict arg data, limit
  signal on syntax name damaged
  if data~length < 18 | data~left(3) \== "1f8b08"x then return .nil
  flags = data~substr(4, 1)~c2d
  p = 11
  if flags % 4 // 2 then p = p + 2 + data~substr(p + 1, 1)~c2d * 256 + data~substr(p, 1)~c2d
  if flags % 8 // 2 then p = data~pos("00"x, p) + 1
  if flags % 16 // 2 then p = data~pos("00"x, p) + 1
  if flags % 2 // 2 then p = p + 2
  return .Compress~new~inflate(data~substr(p, data~length - p - 7), limit)
  damaged:
  return .nil
::requires "ProxyRules.cls"
::requires "ProxyWire.cls"
::requires "ProxyCache.cls"
::requires "ProxySessions.cls"
::requires "ProxyInterrogators.cls"
::requires "ProxyDesk.cls"
::requires "WebTransport.cls"
::requires "ApiHttpTransport.cls"
::requires "Compress.cls"
::requires "LoggingCore.cls"

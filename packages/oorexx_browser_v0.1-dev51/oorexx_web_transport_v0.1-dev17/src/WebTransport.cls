/* WebTransport.cls - requests to web servers, under a policy.
   Architecture: Tom Dyer. First version (HTTP.cls): Muse (Meta Muse),
   22 Dec 2026. This version: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. It knows nothing of pages or JavaScript.

   The contract, which any other transport for the browser must keep:
     fetch(request)      request: directory with url, and optionally method,
                         body, contentType, purpose, initiator, extra (headers of
                         a page's script, see WebPolicy~cleanExtra). Answers a
                         directory: status, headers, body, url (the last one),
                         error ("" when it worked), refused (a WebPolicy code
                         or "").
     fetchAll(requests)  an array of them, several at the same time; answers
                         an array in the same order
     pageStarted         a new page: its request budget starts again
     scriptCookies(url), setScriptCookie(url, text)   what a page may see
     nameFor(host)       optional: the user-agent that this host gets
     log                 array of lines, one for each request
     heldSends           requests that wait for approval; arm(held), disarm

   Every request and redirect is examined by the policy, the connection goes
   to the address that was examined, gzip is read in ooRexx with a size limit
   (no shell, no temporary files), and every wait has a time limit. Cookies
   and policy belong to the object: two transports share nothing.
   Style sheets and scripts that a page asks for (purpose PART) are kept as
   long as their server allows, see KeptFiles; so are they the object's own.
   HTTPS: the estate's API Client v0.4.1, by ChatGPT, over OpenSSL and
   Foreign Runtime; certificate and host name are verified.               */

::class WebTransport public
::method module_version class unguarded
  return "0.1-dev17"
::method module_lastChanged class unguarded
  return "2027-01-02"
::attribute userAgent unguarded
::attribute bridgeDirectory unguarded
::attribute caFile unguarded
::attribute policy get unguarded
::attribute cookies get unguarded
::attribute kept get unguarded
::attribute log get unguarded
::method init unguarded
  expose policy cookies kept log userAgent bridgeDirectory caFile
  use strict arg policy = (.WebPolicy~interactive)
  cookies = .WebCookies~new
  kept = .KeptFiles~new
  log = .array~new
  userAgent = "ooRexx-WebTransport/0.1"
  bridgeDirectory = value("WEB_TRANSPORT_BRIDGES",, "ENVIRONMENT")
  if bridgeDirectory == "" then bridgeDirectory = self~besideApiClient
  caFile = value("WEB_TRANSPORT_CA_FILE",, "ENVIRONMENT")
  if caFile == "" then do f over .array~of("/etc/ssl/certs/ca-certificates.crt", "/etc/pki/tls/certs/ca-bundle.crt", "/etc/ssl/ca-bundle.pem")
    if .File~new(f)~exists then do
      caFile = f
      leave
    end
  end

::method besideApiClient private unguarded
  /* the API Client package keeps bridge/ beside src/ */
  file = .ApiHttpsTransport~package~name
  dir = file~left(file~lastPos("/") - 1)
  return dir~left(dir~lastPos("/")) || "bridge"

::method fetch unguarded
  use strict arg request
  d = .directory~new
  d["method"] = "GET"
  d["body"] = ""
  d["contentType"] = ""
  d["extra"] = ""
  d["purpose"] = "PAGE"
  d["initiator"] = ""
  do k over request~allIndexes
    d[k] = request[k]
  end
  return self~fetchURL(d["url"], 5, d["method"], d["body"], d["contentType"], d["purpose"], d["initiator"], d["extra"])

/* The waiting is done side by side; the answers keep the order of the
   questions. Each request passes the policy as if it were alone. */
::method fetchAll unguarded
  expose policy
  use strict arg requests
  answers = .array~new(max(1, requests~items))
  n = min(policy~parallel, requests~items)
  if n <= 1 then do
    do i = 1 to requests~items
      answers[i] = self~fetch(requests[i])
    end
    return answers
  end
  jobs = .FetchJobs~new(requests, answers)
  running = .array~new
  do n
    running~append(.FetchWorker~new(self, jobs)~start("work"))
  end
  do r over running
    dummy = r~result                       /* waits for that worker's end */
  end
  return answers

::method nameFor unguarded
  expose policy userAgent
  use strict arg host
  return policy~nameFor(host, userAgent)
::method pageStarted unguarded
  expose policy
  policy~newPage
  return self
::method heldSends unguarded
  expose policy
  return policy~heldSends
::method arm unguarded
  expose policy
  use strict arg held
  policy~arm(held)
  return self
::method disarm unguarded
  expose policy
  policy~disarm
  return self
::method forget unguarded
  /* all that sites have left here */
  expose cookies kept
  cookies~clear
  kept~clear
  return self
::method scriptCookies unguarded
  expose cookies
  use strict arg url
  if url~pos("://") = 0 then return ""
  return cookies~header(.WebUrl~parseURL(url), 1)
::method setScriptCookie unguarded
  expose cookies policy
  use strict arg url, text
  if url~pos("://") = 0 then return self
  cookies~store(.WebUrl~parseURL(url), text, policy, 1)
  return self
::method note private
  expose log
  use strict arg line
  log~append(time() line)
  if log~items > 200 then log~delete(1)
  return self

/* ---- one request, with its redirects ----
   purpose and initiator: see WebPolicy~examine. A request that a page
   on one origin causes to another carries no cookie and stores none,
   unless it is a page the user goes to. */
::method fetchURL private unguarded
  expose policy cookies kept
  use strict arg url, redirectsLeft = 5, method = "GET", reqBody = "", contentType = "", purpose = "PAGE", initiator = "", extra = ""
  method = method~upper
  if contentType~verify(xrange("00"x, "1f"x), "M") > 0 then contentType = ""
  current = url
  do forever
    outcome = .directory~new
    outcome["status"] = 0
    outcome["body"] = ""
    outcome["url"] = current
    outcome["error"] = ""
    outcome["refused"] = ""
    outcome["headers"] = .directory~new
    parsed = .WebUrl~parseURL(current)
    if parsed["scheme"] \== "" then outcome["url"] = parsed["text"]
    policy~prepare(parsed["host"])
    own = initiator~pos("://") = 0
    if \own then own = .WebUrl~sameOrigin(initiator, outcome["url"])
    /* a script's headers go to the page's own site only, also after a redirect */
    if own & purpose == "SCRIPT" then added = .WebPolicy~cleanExtra(extra, method)
    else added = ""
    verdict = policy~examine(parsed, method, purpose, initiator, reqBody, added)
    if verdict["code"] \== "" then do
      self~note("REFUSED" verdict["code"] method outcome["url"])
      outcome["refused"] = verdict["code"]
      outcome["error"] = "refused (" || verdict["code"] || "):" verdict["detail"]
      return outcome
    end
    credentials = own | (purpose == "PAGE" & method == "GET")
    /* the policy has said yes to this address, kept or not */
    part = purpose == "PART" & method == "GET"
    copy = .nil
    if part then copy = kept~find(credentials outcome["url"])
    if copy~identityHash \== .nil~identityHash then if copy["until"] > self~now then do
      self~note("KEPT" outcome["url"])
      kept~fill(outcome, copy)
      return outcome
    end
    self~note(method outcome["url"])
    tag = ""
    if copy~identityHash \== .nil~identityHash then tag = copy["etag"]
    self~exchange(outcome, parsed, verdict["ip"], method, reqBody, contentType, credentials, tag, added)
    if part then if outcome["error"] == "" then do
      if outcome["status"] = 304 & tag \== "" then do
        kept~fill(outcome, kept~renew(copy, outcome["headers"], self~now))
        return outcome
      end
      kept~take(credentials outcome["url"], outcome, self~now)
    end
    if outcome["error"] \== "" then return outcome
    if wordpos(outcome["status"], "301 302 303 307 308") = 0 then return outcome
    if \outcome["headers"]~hasIndex("location") then return outcome
    if redirectsLeft <= 0 then do
      outcome["error"] = "too many redirects"
      return outcome
    end
    redirectsLeft = redirectsLeft - 1
    target = .WebUrl~resolve(outcome["url"], outcome["headers"]["location"])
    next = .WebUrl~parseURL(target)
    if parsed["scheme"] == "https" & next["scheme"] == "http" then do
      outcome["error"] = "refused (DOWNGRADE): a redirect from https to http"
      outcome["refused"] = "DOWNGRADE"
      return outcome
    end
    if outcome["status"] = 307 | outcome["status"] = 308 then do
      if method \== "GET" & \.WebUrl~sameOrigin(outcome["url"], target) then do
        outcome["error"] = "refused (EFFECT): the data would have been sent on to" next["host"]
        outcome["refused"] = "EFFECT"
        return outcome
      end
    end
    else do
      if method \== "HEAD" then method = "GET"
      reqBody = ""
      contentType = ""
    end
    current = target
  end

::method exchange private unguarded
  expose policy cookies userAgent
  use strict arg outcome, url, ip, method, reqBody, contentType, credentials, tag = "", added = ""
  headers = .directory~new
  if tag \== "" then headers["if-none-match"] = tag
  headers["accept"] = "text/html,application/xhtml+xml,text/css,application/json;q=0.9,*/*;q=0.5"
  headers["accept-encoding"] = "identity"
  headers["accept-language"] = "en-GB,en"
  do line over added~makeArray("0a"x)
    parse var line name ": " value
    headers[name] = value
  end
  headers["user-agent"] = policy~nameFor(url["host"], userAgent)
  if credentials then do
    cookie = cookies~header(url)
    if cookie \== "" then headers["cookie"] = cookie
  end
  if reqBody \== "" then do
    if contentType == "" then contentType = "application/x-www-form-urlencoded"
    headers["content-type"] = contentType
  end
  if url["scheme"] == "https" then self~viaTls(outcome, url, ip, method, reqBody, headers)
  else self~viaPlain(outcome, url, ip, method, reqBody, headers)
  policy~addBytes(outcome["body"]~length)
  if outcome["error"] \== "" then return
  if credentials & outcome["headers"]~hasIndex("set-cookie") then ,
    cookies~store(url, outcome["headers"]["set-cookie"], policy)
  if outcome["body"]~left(2) == "1f8b"x then do
    plain = self~gunzip(outcome["body"], policy~maxBodyBytes)
    if plain~identityHash == .nil~identityHash then do
      outcome["body"] = ""
      outcome["error"] = "the compressed page is damaged or over" policy~maxBodyBytes "bytes"
    end
    else outcome["body"] = plain
  end

::method viaTls private unguarded
  expose policy userAgent bridgeDirectory caFile
  use strict arg outcome, url, ip, method, reqBody, headers
  signal on syntax name httpsFailed
  cfg = .ApiHttpTransportConfig~new
  cfg~bridgeDirectory = bridgeDirectory
  cfg~caFile = caFile
  cfg~verifyPeer = .true
  cfg~followRedirects = .false
  cfg~httpVersionPolicy = "HTTP1_ONLY"
  cfg~userAgent = headers["user-agent"]
  cfg~readTimeout = policy~timeoutSeconds
  cfg~writeTimeout = policy~timeoutSeconds
  cfg~maxBodyBytes = policy~maxBodyBytes
  transport = .ApiHttpsTransport~new(cfg, .PinnedConnector~new(ip, policy~timeoutSeconds))
  if reqBody == "" then request = .ApiRequest~new("browser", method, url["text"], headers)
  else request = .ApiRequest~new("browser", method, url["text"], headers, reqBody)
  response = transport~execute(request)
  transport~close
  outcome["status"] = response~status
  outcome["body"] = response~body
  outcome["headers"] = response~headers
  if response~errorCode \== "" then do
    detail = ""
    if response~headers~hasIndex("x-oorexx-transport-detail") then ,
      detail = response~headers["x-oorexx-transport-detail"]
    outcome["error"] = "TLS fetch failed:" response~errorCode detail
  end
  return
  httpsFailed:
  outcome["error"] = "estate TLS transport unavailable:" condition("O")["MESSAGE"]
  return

::method viaPlain private unguarded
  expose policy
  use strict arg outcome, url, ip, method, reqBody, headers
  crlf = "0d0a"x
  connector = .PinnedConnector~new(ip, policy~timeoutSeconds)
  sock = connector~connectTo(url["port"])
  if sock~identityHash == .nil~identityHash then do
    outcome["error"] = "connect failed to" url["host"] || ":" || url["port"] connector~lastError
    return
  end
  hostHeader = url["host"]
  if url["port"] \= 80 then hostHeader = hostHeader || ":" || url["port"]
  request = method url["path"] "HTTP/1.1" || crlf || "host:" hostHeader || crlf || "connection: close" || crlf
  do name over headers~allIndexes~sort
    request = request || name || ":" headers[name] || crlf
  end
  if reqBody \== "" | method \== "GET" then request = request || "content-length:" reqBody~length || crlf
  request = request || crlf || reqBody
  deadline = self~now + policy~timeoutSeconds * 3
  do while request \== ""
    if \.PinnedConnector~ready(sock, "WRITE", policy~timeoutSeconds) then do
      sock~close
      outcome["error"] = "the server did not take the request in time"
      return
    end
    sent = sock~send(request~left(min(65536, request~length)))
    if sent~identityHash == .nil~identityHash then sent = -1
    if \sent~datatype("W") | sent <= 0 then leave
    request = request~substr(sent + 1)
  end
  raw = .MutableBuffer~new
  do forever
    if self~now > deadline | \.PinnedConnector~ready(sock, "READ", policy~timeoutSeconds) then do
      sock~close
      outcome["error"] = "the server did not answer in time"
      return
    end
    chunk = sock~recv(16384)
    if chunk~identityHash == .nil~identityHash then leave
    if chunk == "" then leave
    raw~append(chunk)
    if raw~length > policy~maxBodyBytes + 65536 then do
      sock~close
      outcome["error"] = "the page is over" policy~maxBodyBytes "bytes"
      return
    end
  end
  sock~close
  signal on syntax name badAnswer
  head = .ApiHttpParser~parseHead(raw~string)
  if head~identityHash == .nil~identityHash then do
    outcome["error"] = "no HTTP headers in response"
    return
  end
  outcome["status"] = head~status
  outcome["headers"] = head~headers
  body = head~bodyPrefix
  if head~headers~hasIndex("transfer-encoding") then ,
    if head~headers["transfer-encoding"]~lower~pos("chunked") > 0 then ,
      body = .ApiHttpParser~decodeChunked(body, policy~maxBodyBytes)
  outcome["body"] = body
  return
  badAnswer:
  outcome["error"] = "the answer is not HTTP this browser reads:" condition("O")["MESSAGE"]
  return

::method now private unguarded
  numeric digits 17
  return .DateTime~new~ticks

::method gunzip private unguarded
  use strict arg data, limit
  signal on syntax name damaged
  if data~length < 18 then return .nil
  if data~substr(3, 1) \== "08"x then return .nil
  flags = data~substr(4, 1)~c2d
  p = 11
  if flags % 4 // 2 then p = p + 2 + data~substr(p + 1, 1)~c2d * 256 + data~substr(p, 1)~c2d
  if flags % 8 // 2 then p = data~pos("00"x, p) + 1
  if flags % 16 // 2 then p = data~pos("00"x, p) + 1
  if flags % 2 // 2 then p = p + 2
  return .Compress~new~inflate(data~substr(p, data~length - p - 7), limit)
  damaged:
  return .nil

/* ------------------------------------------------------------------ */
::class KeptFiles public
/* Style sheets and scripts of pages, for the next page that asks (Tom Dyer,
   24 Dec 2026: "one time fetch and hold"). Only what the server allows:
   Cache-Control with max-age, without no-store or no-cache, no Set-Cookie, and
   no Vary by cookie. When the time is over and the server gave an ETag, the
   server is asked whether the file has changed. One transport is one account's:
   from the time a file takes, nobody can tell what another person has read. */
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-24"
::constant MOST 24000000              /* characters in all; the file not used for longest goes first */
::method init
  self~clear
::method clear
  expose files size turn
  files = .directory~new
  size = 0
  turn = 0
::method items
  expose files
  return files~items
::method find
  expose files turn
  use strict arg key
  f = files[key]
  if f~identityHash == .nil~identityHash then return .nil
  turn = turn + 1
  f["turn"] = turn
  return f
::method fill unguarded
  use strict arg outcome, f
  outcome["status"] = 200
  outcome["body"] = f["body"]
  outcome["headers"] = f["headers"]~copy
::method seconds private unguarded
  /* how long the server lets it be kept; 0: not at all */
  use strict arg headers
  if headers~hasIndex("set-cookie") then return 0
  if headers~hasIndex("vary") then do
    v = headers["vary"]~lower
    if v~pos("cookie") > 0 | v~pos("*") > 0 then return 0
  end
  if \headers~hasIndex("cache-control") then return 0
  most = 0
  do word over headers["cache-control"]~lower~space(0)~makeArray(",")
    if wordpos(word~word(1), "no-store no-cache") > 0 | word~left(9) == "no-cache=" then return 0
    if word~left(8) == "max-age=" then if word~substr(9)~datatype("W") then most = min(31536000, max(0, word~substr(9)))
  end
  return most
::method take
  expose files size turn
  use strict arg key, outcome, now
  numeric digits 17
  old = files~remove(key)
  if old~identityHash \== .nil~identityHash then size = size - old["body"]~length
  if outcome["status"] \= 200 then return
  h = outcome["headers"]
  if \h~hasIndex("content-type") then return
  type = h["content-type"]~lower
  if type~pos("css") = 0 & type~pos("javascript") = 0 & type~pos("ecmascript") = 0 then return
  long = self~seconds(h)
  if long = 0 then return
  n = outcome["body"]~length
  if n = 0 | n > self~MOST % 4 then return
  f = .directory~new
  f["body"] = outcome["body"]
  f["headers"] = h~copy
  f["until"] = now + long
  f["etag"] = ""
  if h~hasIndex("etag") then if h["etag"]~verify(xrange("00"x, "1f"x), "M") = 0 then f["etag"] = h["etag"]
  turn = turn + 1
  f["turn"] = turn
  files[key] = f
  size = size + n
  do while size > self~MOST
    first = .nil
    do k over files~allIndexes
      if first~identityHash == .nil~identityHash then first = k
      else if files[k]["turn"] < files[first]["turn"] then first = k
    end
    size = size - files~remove(first)["body"]~length
  end
::method renew
  use strict arg f, headers, now
  numeric digits 17
  f["until"] = now + self~seconds(headers)
  return f

/* ------------------------------------------------------------------ */
::class FetchJobs
/* The questions not yet taken, and the answers. Guarded: two workers never
   get the same question. */
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-23"
::method init
  expose requests answers at
  use strict arg requests, answers
  at = 0
::method next
  expose requests at
  if at >= requests~items then return .nil
  at = at + 1
  return .array~of(at, requests[at])
::method answer
  expose answers
  use strict arg place, outcome
  answers[place] = outcome

::class FetchWorker
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-23"
::method init
  expose transport jobs
  use strict arg transport, jobs
::method work unguarded
  expose transport jobs
  do forever
    job = jobs~next
    if job~identityHash == .nil~identityHash then return 1
    jobs~answer(job[1], self~one(job[2]))
  end
::method one private unguarded
  /* a request that fails fails alone */
  expose transport
  use strict arg request
  signal on syntax name failed
  return transport~fetch(request)
  failed:
  d = .directory~new
  d["status"] = 0
  d["headers"] = .directory~new
  d["body"] = ""
  d["url"] = request["url"]
  d["error"] = "the request failed:" condition("O")["MESSAGE"]
  d["refused"] = ""
  return d

/* ------------------------------------------------------------------ */
/* The address that the policy has looked up. InetAddress would send even a plain number
   through SockGetHostByName, which only one activity may use at a time. */
::class PinnedAddress subclass InetAddress
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method init
  expose ip number
  use strict arg ip, number
  if \.WebPolicy~isAddress(ip) then do; raised = .array~of("not an address:" ip); raise syntax 93.900 additional (raised); end
::method makeStem
  expose ip number
  a.!addr = ip
  a.!family = "AF_INET"
  a.!port = number
  return a.

::class PinnedConnector public subclass ApiSocketConnector
/* Connects to the address the policy examined, whatever the name says now,
   and gives up after a time. TLS still checks the certificate against the
   name. */
::method module_version class unguarded
  return "0.1-dev4"
::method module_lastChanged class unguarded
  return "2026-12-24"
::attribute lastError get unguarded
::method init unguarded
  expose ip seconds lastError
  use strict arg ip, seconds
  lastError = ""
::method connect unguarded
  use strict arg url, config, request = .nil, session = .nil
  return self~connectTo(url~port)
::method connectTo unguarded
  expose ip seconds lastError
  use strict arg port
  sock = .Socket~new("AF_INET", "SOCK_STREAM", "IPPROTO_TCP")
  dummy = sock~ioctl("FIONBIO", 1)
  rc = sock~connect(.PinnedAddress~new(ip, port))
  if rc \= 0 then do
    if \.PinnedConnector~ready(sock, "WRITE", seconds) then do
      lastError = "(no answer in" seconds "seconds)"
      sock~close
      return .nil
    end
    /* a second connect tells how the first one ended */
    rc = sock~connect(.PinnedAddress~new(ip, port))
    if rc \= 0 then if sock~errno~pos("ISCONN") = 0 then do
      lastError = "(" || sock~errno || ")"
      sock~close
      return .nil
    end
  end
  return sock
::method ready class unguarded
  use strict arg sock, what, seconds
  none1 = .array~new
  none2 = .array~new
  one = .array~of(sock)
  if what == "READ" then n = sock~select(one, none1, none2, seconds)
  else n = sock~select(none1, one, none2, seconds)
  if n~identityHash == .nil~identityHash then return 0
  return n > 0

::requires "WebUrl.cls"
::requires "WebPolicy.cls"
::requires "WebCookies.cls"
::requires "rxsock" LIBRARY
::requires "ApiHttpTransport.cls"
::requires "Compress.cls"

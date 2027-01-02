/* WebPolicy.cls - what a transport may reach.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026.
   Lane: cornerman-browser.

   One WebPolicy guards every request of a WebTransport and each redirect.
   It knows nothing of pages or JavaScript: only who asked (purpose) and
   from which address (initiator).                                        */

::class WebPolicy public
::method module_version class unguarded
  return "0.1-dev16"
::method module_lastChanged class unguarded
  return "2027-01-01"
::attribute controlled get unguarded  /* driven by a program, not a person */
::attribute maxRequests unguarded
::attribute maxSessionRequests unguarded
::attribute maxBodyBytes unguarded
::attribute maxSessionBytes unguarded
::attribute timeoutSeconds unguarded
::attribute parallel unguarded       /* requests at the same time, 1 to 16 */
::attribute effects unguarded  /* HOLD, ALLOW or NEVER */
::attribute requests get unguarded
::attribute bytes get unguarded
::attribute refusals get unguarded

::method init unguarded
  expose sites denied private controlled maxRequests maxSessionRequests maxBodyBytes maxSessionBytes timeoutSeconds parallel effects requests bytes pageRequests refusals heldSends armed resolved compatible chrome
  use strict arg controlled = 1
  sites = .array~new
  compatible = .array~new
  chrome = 140
  denied = .array~new
  private = .array~new
  maxRequests = 40
  maxSessionRequests = 2000
  maxBodyBytes = 4194304
  maxSessionBytes = 268435456
  timeoutSeconds = 20
  parallel = 6
  effects = "HOLD"
  requests = 0
  bytes = 0
  pageRequests = 0
  refusals = .array~new
  heldSends = .array~new
  armed = .nil
  resolved = .directory~new

/* A person types the address: any site, but a page out on the internet
   still may not send requests into this machine or its network. */
::method interactive class unguarded
  p = self~new(0)
  p~allowSite("*")
  p~effects = "ALLOW"
  p~maxRequests = 200
  p~maxSessionRequests = 0
  p~maxSessionBytes = 0
  p~maxBodyBytes = 8388608
  return p

/* One setting as text: 1 taken, 0 a bad value, -1 not a transport setting.
     site example.com          this host and every host below it
     site =www.example.com     this host only
     site *                    any public host
     deny example.net          never, whatever site says
     private 127.0.0.1:8792    one address and port off the public internet
     effects HOLD|ALLOW|NEVER  requests that send data (POST and the like)
     page-requests N, session-requests N, body-bytes N, session-bytes N,
     timeout N, parallel N
     compatible-name HOST      this host, and those below it, get our name in the
                               form that sites with a list of browsers know. No
                               other host does; * is refused: the plain name is
                               the rule and this the exception. See nameFor
     compatible-chrome N       the version of Chrome it says it is like     */
::method setting unguarded
  expose chrome
  use strict arg key, value
  value = value~lower
  select
    when key == "site" then return self~allowSite(value)
    when key == "deny" then return self~denySite(value)
    when key == "compatible-name" then return self~compatibleName(value)
    when key == "compatible-chrome" then do
      if \value~datatype("W") then return 0
      if value < 1 | value > 999 then return 0
      chrome = value % 1
      return 1
    end
    when key == "private" then return self~allowPrivate(value)
    when key == "effects" then do
      if wordpos(value~upper, "HOLD ALLOW NEVER") = 0 then return 0
      self~effects = value~upper
      return 1
    end
    otherwise nop
  end
  at = wordpos(key, "page-requests session-requests body-bytes session-bytes timeout parallel")
  if at = 0 then return -1
  if \value~datatype("W") then return 0
  if value <= 0 then return 0
  select
    when at = 1 then self~maxRequests = value
    when at = 2 then self~maxSessionRequests = value
    when at = 3 then self~maxBodyBytes = value
    when at = 4 then self~maxSessionBytes = value
    when at = 5 then self~timeoutSeconds = value
    otherwise self~parallel = min(value, 16)
  end
  return 1

::method goodHost class unguarded
  use strict arg h
  if h == "" | h~length > 253 then return 0
  if h~verify("abcdefghijklmnopqrstuvwxyz0123456789.-_") > 0 then return 0
  return h~left(1) \== "." & h~left(1) \== "-" & h~pos("..") = 0

::method allowSite unguarded
  expose sites
  use strict arg pattern
  if pattern \== "*" then if \.WebPolicy~goodHost(pattern~strip("L", "=")~lower) then return 0
  sites~append(pattern~lower)
  return 1
::method compatibleName unguarded
  expose compatible
  use strict arg pattern
  if \.WebPolicy~goodHost(pattern~strip("L", "=")~lower) then return 0
  compatible~append(pattern~lower)
  return 1
/* The user-agent for a host. In the compatible form our own name is still in
   it, as search engines do it: "like" Chrome, and who we are. It gets past a
   list of known browsers. It does not say that we are one of them, so a site
   that wants no programs can still see that this is one. */
::method nameFor unguarded
  expose compatible chrome
  use strict arg host, plain
  host = host~lower
  do c over compatible
    if .WebPolicy~covers(c, host) then ,
      return "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko; compatible;" plain || ") Chrome/" || chrome || ".0.0.0 Safari/537.36"
  end
  return plain
::method denySite unguarded
  expose denied
  use strict arg pattern
  if \.WebPolicy~goodHost(pattern~strip("L", "=")~lower) then return 0
  denied~append(pattern~lower)
  return 1
::method allowPrivate unguarded
  expose private
  use strict arg hostPort
  parse var hostPort ip ":" port
  if \.WebPolicy~isAddress(ip) | \port~datatype("W") then return 0
  private~append(ip || ":" || port)
  return 1

::method covers class unguarded
  use strict arg pattern, host
  if pattern == "*" then return 1
  if pattern~left(1) == "=" then return pattern~substr(2) == host
  return host == pattern | host~right(pattern~length + 1) == "." || pattern

::method siteOf unguarded
  /* the pattern, other than *, that allows this host; "" when none does */
  expose sites
  use strict arg host
  do s over sites
    if s == "*" then iterate
    if .WebPolicy~covers(s, host) then return s~strip("L", "=")
  end
  return ""

::method siteAllowed unguarded
  expose sites denied
  use strict arg host
  h = host~lower~strip("T", ".")
  do d over denied
    if .WebPolicy~covers(d, h) then return 0
  end
  do s over sites
    if .WebPolicy~covers(s, h) then return 1
  end
  return 0

::method sitesText unguarded
  expose sites
  return sites~toString("L", " ")

::method isAddress class unguarded
  use strict arg ip
  parts = ip~makeArray(".")
  if parts~items \= 4 then return 0
  do p over parts
    if \p~datatype("W") | p~length > 3 then return 0
    if p < 0 | p > 255 then return 0
  end
  return 1

/* On the public internet? Everything reserved, shared, local or multicast
   is not: 169.254.169.254 (cloud metadata) and 100.64/10 included. */
::method isPublic class unguarded
  use strict arg ip
  if \.WebPolicy~isAddress(ip) then return 0
  parse var ip a "." b "." c "." .
  select
    when a = 0 | a = 10 | a = 127 | a >= 224 then return 0
    when a = 100 & b >= 64 & b <= 127 then return 0
    when a = 169 & b = 254 then return 0
    when a = 172 & b >= 16 & b <= 31 then return 0
    when a = 192 & b = 168 then return 0
    when a = 192 & b = 0 & (c = 0 | c = 2) then return 0
    when a = 192 & b = 88 & c = 99 then return 0
    when a = 198 & (b = 18 | b = 19) then return 0
    when a = 198 & b = 51 & c = 100 then return 0
    when a = 203 & b = 0 & c = 113 then return 0
    otherwise return 1
  end

::method resolveHost
  /* name to one address, kept for the session: the address that was checked
     is the address that is connected to, so a name cannot change its answer
     between the two (DNS rebinding) */
  expose resolved
  use strict arg host
  if resolved~hasIndex(host) then return resolved[host]
  ip = self~lookUp(host)
  resolved[host] = ip
  return ip

/* Requests may run on several activities. What they share here (counts,
   addresses, approvals) is behind guarded methods; nothing waits for the
   network inside one: prepare looks a name up before examine is asked. */
::method heldSends
  expose heldSends
  return heldSends
::method prepare unguarded
  use strict arg host
  host = host~lower
  if \.WebPolicy~goodHost(host) then return
  if \self~siteAllowed(host) then return
  if self~knows(host) then return
  self~remember(host, self~lookUp(host))
::method knows
  expose resolved
  use strict arg host
  return resolved~hasIndex(host)
::method remember
  /* the first answer stays */
  expose resolved
  use strict arg host, ip
  if \resolved~hasIndex(host) then resolved[host] = ip
::method lookUp private unguarded
  use strict arg host
  return .NameLookUp~ask(host)
::method newPage
  expose pageRequests heldSends
  pageRequests = 0
  heldSends = .array~new
  return self

/* May this request go out? Answers a directory: code ("" for yes), detail,
   ip. purpose: PAGE (someone goes there), FORM (a form is sent), SCRIPT
   (JavaScript asks) or PART (script, stylesheet or module of a page).
   initiator: the address of the page that asks, or "". */
::method examine
  expose controlled maxRequests maxSessionRequests maxSessionBytes effects requests bytes pageRequests private armed heldSends
  use strict arg url, method, purpose, initiator, body = "", extra = ""
  d = .directory~new
  d["ip"] = ""
  host = url["host"]~lower
  if wordpos(url["scheme"], "http https") = 0 then return self~refuse(d, "SCHEME", "only http and https:" url["scheme"], url)
  if \.WebPolicy~goodHost(host) then return self~refuse(d, "HOST", "not a host name this browser accepts", url)
  if \self~siteAllowed(host) then return self~refuse(d, "SITE", host "is not on this session's list of sites", url)
  if wordpos(method, "GET HEAD POST PUT PATCH DELETE") = 0 then return self~refuse(d, "METHOD", "method" method, url)
  if method \== "GET" & method \== "HEAD" & effects \== "ALLOW" then do
    if \self~isArmed(method, url["text"], purpose, body, extra) then do
      if effects == "HOLD" then do
        h = .directory~new
        h["method"] = method
        h["url"] = url["text"]
        h["purpose"] = purpose
        h["body"] = body
        h["extra"] = extra
        heldSends~append(h)
      end
      return self~refuse(d, "EFFECT", "this would send data with" method, url)
    end
    armed = .nil
  end
  if maxRequests > 0 & pageRequests >= maxRequests then return self~refuse(d, "BUDGET", "the page used its" maxRequests "requests", url)
  if maxSessionRequests > 0 & requests >= maxSessionRequests then return self~refuse(d, "BUDGET", "the session used its" maxSessionRequests "requests", url)
  if maxSessionBytes > 0 & bytes >= maxSessionBytes then return self~refuse(d, "BUDGET", "the session used its" maxSessionBytes "bytes", url)
  ip = self~resolveHost(host)
  if ip == "" then return self~refuse(d, "DNS", "no IPv4 address for" host, url)
  if \.WebPolicy~isPublic(ip) then do
    ok = private~hasItem(ip || ":" || url["port"])
    if \ok & \controlled then do
      ok = 1
      if initiator~pos("://") > 0 then do
        from = .WebUrl~parseURL(initiator)
        fromIp = self~resolveHost(from["host"]~lower)
        ok = \.WebPolicy~isPublic(fromIp)
      end
    end
    if \ok then return self~refuse(d, "PRIVATE", host "is" ip || ", which is not on the public internet", url)
  end
  else if controlled then if url["port"] \= 80 & url["port"] \= 443 then return self~refuse(d, "PORT", "port" url["port"], url)
  requests = requests + 1
  pageRequests = pageRequests + 1
  d["code"] = ""
  d["detail"] = ""
  d["ip"] = ip
  return d

/* The headers that a page's script may add to a request: lines "name: value", in lower case and in order.
   Left out: what is the browser's own to say, and what would make a GET do something else. What comes in
   here may come from a hostile page, so reading is strict. The answer given in again comes out unchanged. */
::constant OWNHEADERS "accept-charset accept-encoding connection content-length content-type cookie cookie2 date dnt expect host if-none-match keep-alive origin referer te trailer transfer-encoding upgrade user-agent via"
::constant TURNHEADERS "x-http-method x-http-method-override x-method-override"
::constant MOSTEXTRA 8000
::method cleanExtra class unguarded
  use strict arg text, method
  if text == "" then return ""
  if text~length > self~MOSTEXTRA then return ""
  found = .directory~new
  do line over text~makeArray("0a"x)
    parse var line name ":" value
    name = name~strip~lower
    value = value~strip
    if name == "" | name~length > 64 | value == "" then iterate
    if name~verify("abcdefghijklmnopqrstuvwxyz0123456789-_") > 0 then iterate
    if value~verify(xrange("00"x, "1f"x) || "7f"x, "M") > 0 then iterate
    if wordpos(name, self~OWNHEADERS) > 0 then iterate
    if name~abbrev("sec-") | name~abbrev("proxy-") | name~abbrev("access-control-") then iterate
    if wordpos(name, self~TURNHEADERS) > 0 then if wordpos(method~upper, "GET HEAD") > 0 then iterate
    if found~items = 40 then leave
    found[name] = value
  end
  out = .MutableBuffer~new
  do name over found~allIndexes~sort
    out~append(name || ": " || found[name] || "0a"x)
  end
  return out~string

::method refuse private unguarded
  expose refusals
  use strict arg d, code, detail, url
  d["code"] = code
  d["detail"] = detail
  if refusals~items >= 200 then refusals~delete(1)
  refusals~append(code detail "[" || url["scheme"] || "://" || url["host"] || "]")
  return d

::method addBytes
  expose bytes
  use strict arg n
  bytes = bytes + n
  return self

/* One approved request, once: exactly this method and address, and for a
   form exactly this data. */
::method arm
  expose armed
  use strict arg held
  armed = held
  return self
::method disarm
  expose armed
  armed = .nil
  return self
::method isArmed private unguarded
  expose armed
  use strict arg method, url, purpose, body, extra
  if armed~identityHash == .nil~identityHash then return 0
  if armed["method"] \== method | armed["url"] \== url | armed["purpose"] \== purpose then return 0
  /* a yes is for what was shown: the same data, and the same headers */
  if armed["body"] \== body then return 0
  shown = ""
  if armed~hasIndex("extra") then shown = armed["extra"]
  return shown == extra

/* One name at a time in the whole process. SockGetHostByName keeps its answer in one
   static place, so two activities in it at once can end the process (seen by the
   Cornerman chat, 24 Dec 2026) or could read each other's address, and here the
   address is what the policy judges. */
::class NameLookUp public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::method ask class                      /* guarded on purpose: this is the lock */
  use strict arg host
  if .WebPolicy~isAddress(host) then return host
  drop answer.
  ip = ""
  if SockGetHostByName(host, "answer.!") = 1 then ip = answer.!addr
  if \.WebPolicy~isAddress(ip) then ip = ""
  return ip
::requires "rxsock" LIBRARY
::requires "WebUrl.cls"

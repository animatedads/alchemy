/* ProxyInterrogators.cls - the processes that every request and answer passes.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.

   An interrogator is a class with any of these methods; ProxyInterrogator has them all, doing
   nothing. One of your own: rule "interrogator FILE CLASS"; its init gets the rules.
     request(x)         before anything is fetched. It may change x~url (with x~goTo), x~head, or
                        refuse with x~refuse(status, why)
     answer(x, head)    the head of the answer, from the server and not yet kept
     page(x, head, body)  a text body, whole; answers the body that goes on
     seen(x, head, body)  after the user got it: nothing here can change it or hold it up
   x is a ProxyExchange. An interrogator that fails is left out of that exchange, and logged. */

::class ProxyInterrogator public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::attribute rules get unguarded
::method init
  expose rules
  use strict arg rules
::method request unguarded
::method answer unguarded
::method page unguarded
  use strict arg x, head, body
  return body
::method seen unguarded

/* ---- trackers: refused, and taken out of pages and addresses ---- */
::class TrackerInterrogator public subclass ProxyInterrogator
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
/* parameters that only say who clicked where */
::constant PARAMETERS "gclid gclsrc dclid fbclid msclkid yclid twclid ttclid igshid mc_eid mc_cid _hsenc _hsmi mkt_tok oly_anon_id oly_enc_id vero_id wickedid gbraid wbraid srsltid"

::method request unguarded
  use strict arg x
  rules = self~rules
  if \rules~switch("STRIP") then return
  hit = rules~trackerOf(x~url["host"])
  if hit \== "" then do
    x~count("blocked")
    x~refuse(403, "tracker" hit)
    return
  end
  if x~method == "CONNECT" then return
  text = self~cleanAddress(x~url["text"])
  if text \== x~url["text"] then do
    x~count("parameters")
    x~goTo(text)
  end
  h = x~head
  r = h~get("referer")
  if r \== "" then do
    from = .WebUrl~parseURL(r)
    if from["host"] \== x~url["host"] then h~set("Referer", .WebUrl~originOf(from) || "/")
  end
  if x~isThirdParty then if h~has("cookie") then do
    h~remove("cookie")
    x~count("cookies")
  end

::method cleanAddress unguarded
  use strict arg address
  p = address~pos("?")
  if p = 0 then return address
  keep = .array~new
  gone = .false
  do pair over address~substr(p + 1)~makeArray("&")
    parse lower var pair name "="
    if name~left(4) == "utm_" | wordpos(name, self~PARAMETERS) > 0 | self~rules~parameters~hasIndex(name) then gone = .true
    else keep~append(pair)
  end
  if \gone then return address
  if keep~items = 0 then return address~left(p - 1)
  return address~left(p) || keep~toString("L", "&")

::method answer unguarded
  use strict arg x, head
  if \self~rules~switch("STRIP") then return
  if x~isThirdParty then if head~has("set-cookie") then do
    head~remove("set-cookie")
    x~count("cookies")
  end

::method page unguarded
  use strict arg x, head, body
  if \self~rules~switch("STRIP") then return body
  if x~type \== "text/html" then return body
  cuts = .array~new
  do t over .PageReader~tags(body, "script img iframe link embed object source a area")
    name = t["name"]
    if name == "a" | name == "area" then do
      if .PageReader~attribute(t, "ping") \== .nil then do
        /* the link stays, without telling a third place that it was used */
        cuts~append(.array~of(t["from"], t["to"], self~without(t["text"], "ping")))
      end
      iterate
    end
    src = .nil
    do a over .array~of("src", "href", "data", "srcset")
      src = .PageReader~attribute(t, a)
      if src \== .nil then leave
    end
    if src == .nil then iterate
    u = .WebUrl~parseURL(.WebUrl~resolve(x~url["text"], src~strip))
    if u["host"] == "" then iterate
    bad = self~rules~trackerOf(u["host"]) \== ""
    /* a picture of one point from another site shows nothing: it counts visitors */
    if \bad & name == "img" & u["host"] \== x~url["host"] then do
      w = .PageReader~attribute(t, "width")
      h = .PageReader~attribute(t, "height")
      if w \== .nil & h \== .nil then bad = wordpos(w~strip, "0 1") > 0 & wordpos(h~strip, "0 1") > 0
    end
    if \bad then iterate
    x~count("elements")
    to = t["to"]
    if name == "script" then to = t["end"]
    cuts~append(.array~of(t["from"], to, ""))
  end
  if cuts~items = 0 then return body
  out = .MutableBuffer~new
  at = 1
  do c over cuts
    if c[1] < at then iterate
    out~append(body~substr(at, c[1] - at), c[3])
    at = c[2] + 1
  end
  out~append(body~substr(at))
  return out~string

::method without private unguarded
  use strict arg text, name
  p = text~caselessPos(" " || name || "=")
  if p = 0 then return text
  q = p + name~length + 2
  c = text~substr(q, 1)
  if c == '"' | c == "'" then e = text~pos(c, q + 1) + 1
  else e = text~verify(" >", "M", q)
  if e <= q then return text
  return text~left(p - 1) || text~substr(e)

/* ---- pages that this page leads to, fetched before they are asked for ---- */
::class PrefetchInterrogator public subclass ProxyInterrogator
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
/* Only pages: never pictures or files (Tom Dyer, 31 Dec 2026). Without cookie or password, so an
   address that does something for a signed-in user does nothing for us; and addresses that say
   they do something are left alone all the same. */
::constant ACTIONS "logout log-out signout sign-out logoff delete remove unsubscribe cancel cart basket checkout buy order vote like add edit download login signin sign-in register share print"
::constant PAGES "html htm xhtml php asp aspx jsp do cgi shtml"
::method seen unguarded
  use strict arg x, head, body
  rules = self~rules
  most = rules~number("PREFETCH")
  if most = 0 | x~type \== "text/html" | x~purpose \== "BROWSE" | \x~isDocument then return
  if x~isSigned then return
  if \rules~mayPrefetch(x~url["host"]) then return
  n = 0
  do link over .PageReader~links(body, x~url["text"])
    if n >= most then leave
    if \self~worth(link, x~url) then iterate
    n = n + 1
    x~server~prefetch(link, x)
  end
::method worth unguarded
  use strict arg link, from
  u = .WebUrl~parseURL(link)
  if \.WebUrl~sameOrigin(link, from["text"]) then return .false
  if u["text"] == from["text"] then return .false
  if u["path"]~pos("?") > 0 then return .false
  last = u["path"]~substr(u["path"]~lastPos("/") + 1)
  p = last~lastPos(".")
  if p > 0 then if wordpos(last~substr(p + 1)~lower, self~PAGES) = 0 then return .false
  do part over u["path"]~lower~makeArray("/")
    if part == "" then iterate
    if wordpos(part, self~ACTIONS) > 0 then return .false
    if wordpos(part~translate(" ", "-_.")~word(1), self~ACTIONS) > 0 then return .false
  end
  return .true

/* ---- what was read goes into the session's own library ---- */
::class LibraryInterrogator public subclass ProxyInterrogator
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::method seen unguarded
  use strict arg x, head, body
  if \self~rules~switch("SEARCH") | x~session == .nil then return
  if x~purpose \== "BROWSE" | x~status \= 200 then return
  if x~type \== "text/html" & x~type \== "text/plain" & x~type \== "application/xhtml+xml" & x~type \== "text/markdown" then return
  if \x~isDocument & x~type \== "text/html" then return
  if x~isPart then return
  x~session~library~put(x~url["text"], x~type, body, x~charset(body), x~wasOpened)
::requires "PageReader.cls"
::requires "ProxyRules.cls"

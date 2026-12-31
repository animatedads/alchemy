/* ProxyDesk.cls - the proxy's own pages, at http://proxy.cornerman/ for whoever browses through it.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.
     /                       the session: search box, what it holds, the last things done
     /search?q=              everything this session has read; &as=text for programs
     /page?id=&q=            one page as it was read, the finds marked
     /compare?url=&a=&b=     one address by two routes, side by side
     POST /keys              key lines of the browser's own HTTPS connections (docs/KEYS.md)
     POST /purge /end        empty this session's shelf and library; end the session
   A web site cannot reach any of this in the user's name: a request that a page of another site
   causes is refused, and a POST needs a field that a page cannot add without being asked first. */
::class ProxyDesk public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::method init
  expose server
  use strict arg server
::method answer
  expose server
  use strict arg channel, head, method, url, body, session, route
  site = head~get("sec-fetch-site")
  if site \== "" & site \== "none" & site \== "same-origin" then return server~say(channel, 403, "another site may not ask this", .nil, method)
  parse value url["path"] with path "?" query
  f = self~fields(query)
  as = f["as"] == "text"
  if method == "POST" then do
    if head~get("x-cornerman-control") \== "1" then return server~say(channel, 403, "X-Cornerman-Control is missing")
    text = body~all(262144)
    if text == .nil then return server~say(channel, 400, "too long, or broken off")
    select
      when path == "/keys" then return self~keys(channel, session, text)
      when path == "/purge" then do
        n = server~cache~purge(session~key)
        session~library~end
        dummy = server~book~end(session~key, "purge")
        return self~plain(channel, "purged" n)
      end
      when path == "/end" then do
        dummy = server~book~end(session~key)
        return self~plain(channel, "ended")
      end
      otherwise return server~say(channel, 404, "there is nothing here")
    end
  end
  if method \== "GET" & method \== "HEAD" then return server~say(channel, 400, "GET or POST")
  select
    when path == "/" then return self~html(channel, "Cornerman proxy", self~home(session), method)
    when path == "/search" then return self~search(channel, session, f["q"], as, method)
    when path == "/page" then return self~page(channel, session, f["id"], f["q"], method)
    when path == "/compare" then return self~compare(channel, session, f["url"], f["a"], f["b"], as, method)
    otherwise return server~say(channel, 404, "there is nothing here", .nil, method)
  end

::method fields private
  use strict arg query
  d = .directory~new
  do n over .array~of("q", "id", "url", "a", "b", "as")
    d[n] = ""
  end
  do pair over query~makeArray("&")
    parse var pair n "=" v
    if d~hasIndex(n) then d[n] = self~unescape(v)
  end
  return d
::method unescape private
  use strict arg v
  v = v~translate(" ", "+")
  out = ""
  do forever
    parse var v a "%" +1 h +2 rest
    out = out || a
    if a~length = v~length then return out
    if h~length = 2 & h~datatype("X") then out = out || h~x2c
    else out = out || "%" || h
    v = rest
  end
::method escaped class
  use strict arg text
  return text~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")~changeStr('"', "&quot;")
::method forAddress class
  use strict arg text
  out = ""
  do i = 1 to text~length
    c = text~subChar(i)
    if c~datatype("A") | "-_.~"~pos(c) > 0 then out = out || c
    else out = out || "%" || c~c2x
  end
  return out

::method plain private
  expose server
  use strict arg channel, text
  h = .ProxyHead~new("HTTP/1.1 200 OK")
  h~add("Cache-Control", "no-store")
  return server~sendWhole(channel, h, "text/plain; charset=utf-8", text || "0a"x)
::method html private
  expose server
  use strict arg channel, title, inside, method
  h = .ProxyHead~new("HTTP/1.1 200 OK")
  h~add("Cache-Control", "no-store")
  h~add("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'")
  h~add("X-Content-Type-Options", "nosniff")
  h~add("Referrer-Policy", "no-referrer")
  page = "<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'><title>" || .ProxyDesk~escaped(title) || "</title>" ,
    || "<style>body{font:16px/1.5 system-ui,sans-serif;max-width:60rem;margin:1.5rem auto;padding:0 1rem;color:#1b1f24;background:#fff}h1{font-size:1.3rem}input{font:inherit;padding:.4rem;width:min(32rem,70%)}button{font:inherit;padding:.4rem .9rem}li{margin:0 0 1rem}mark{background:#ffe58a}small,.u{color:#57606a;overflow-wrap:anywhere}pre{white-space:pre-wrap;overflow-wrap:anywhere}table{border-collapse:collapse}td,th{text-align:left;padding:.2rem .8rem .2rem 0;vertical-align:top;overflow-wrap:anywhere}@media(prefers-color-scheme:dark){body{color:#e6e6e6;background:#16181c}a{color:#8ab4f8}mark{background:#7a5c00;color:#fff}small,.u{color:#9aa4af}}</style>" || inside
  return server~sendWhole(channel, h, "text/html; charset=utf-8", page, .true, method)
::method box private
  use strict arg q
  return '<form action="/search"><input name=q aria-label="Search what you have read" value="' || .ProxyDesk~escaped(q) || '"> <button>Search</button></form>'

::method home private
  expose server
  use strict arg session
  e = .ProxyDesk
  c = server~counts
  out = "<h1>What you have read</h1>" || self~box("") ,
    || "<p>" || session~library~items "pages in this session. HTTPS recordings that wait for a key:" session~vault~waiting || ".</p><h1>This proxy</h1><table>"
  do pair over .array~of("hits Answered from the cache", "asked Asked of a server", "renewed Still good, said the server", "prefetched Fetched before they were asked for", "tunnels HTTPS connections", "opened HTTPS answers read with their keys", "blocked Tracker requests refused", "elements Tracker elements taken out of pages", "parameters Addresses with tracking taken off")
    parse var pair n text
    out = out || "<tr><td>" || text || "<td>" || c~of(n)
  end
  out = out || "</table><h1>Last done</h1><pre>"
  list = session~recent
  do i = list~items to max(1, list~items - 49) by -1
    out = out || e~escaped(list[i]) || "0a"x
  end
  return out || "</pre>"

::method search private
  expose server
  use strict arg channel, session, q, as, method
  r = session~library~search(q)
  e = .ProxyDesk
  if as then do
    /* a line for each find: rank, id, address, title, words around it. Tabs between. */
    out = "matches" r["matches"] "of" r["of"] "pending" r["pending"]
    if r["problem"] \== "" then out = "problem" r["problem"]
    do h over r["found"]
      t = "09"x
      out = out || "0a"x || h["rank"] || t || h["page"]["id"] || t || h["page"]["url"] || t || clean(h["page"]["title"]) || t || clean(h["parts"][1] || "<<" || h["parts"][2] || ">>" || h["parts"][3])
    end
    return self~plain(channel, out)
  end
  out = "<h1><a href=/>What you have read</a></h1>" || self~box(q)
  if r["problem"] \== "" then out = out || "<p>" || e~escaped(r["problem"]) || "</p>"
  else out = out || "<p><small>" || r["matches"] "of" r["of"] "pages. Asked:" e~escaped(r["argument"]) || "</small></p>"
  if r["pending"] > 0 then out = out || "<p>" || r["pending"] "pages are still being read; search again in a moment.</p>"
  out = out || "<ol>"
  do h over r["found"]
    p = h["page"]
    title = p["title"]
    if title == "" then title = p["url"]
    out = out || '<li><a rel=noreferrer href="' || e~escaped(p["url"]) || '">' || e~escaped(title) || "</a> <small>" || h["rank"] ,
      || ' · <a href="/page?id=' || p["id"] || "&amp;q=" || e~forAddress(q) || '">as you read it</a></small><br><span class=u>' || e~escaped(p["url"]) || "</span><br>" ,
      || e~escaped(h["parts"][1]) || "<mark>" || e~escaped(h["parts"][2]) || "</mark>" || e~escaped(h["parts"][3])
  end
  return self~html(channel, "Search:" q, out || "</ol>", method)

::method page private
  expose server
  use strict arg channel, session, id, q, method
  p = session~library~page(id)
  if p == .nil then return server~say(channel, 404, "this session has no such page", .nil, method)
  e = .ProxyDesk
  out = "<h1>" || e~escaped(p["title"]) || '</h1><p class=u><a rel=noreferrer href="' || e~escaped(p["url"]) || '">' || e~escaped(p["url"]) || "</a>"
  if p["opened"] then out = out || "<br><small>Read inside HTTPS with the key your browser passed back.</small>"
  text = p["text"]
  if q \== "" then text = session~library~marked(p, q, "01"x, "02"x)
  text = e~escaped(text)~changeStr("01"x, "<mark>")~changeStr("02"x, "</mark>")
  return self~html(channel, p["title"], out || "</p><pre>" || text || "</pre>", method)

::method compare private
  expose server
  use strict arg channel, session, address, a, b, as, method
  if address == "" | a == "" | b == "" then return server~say(channel, 400, "compare needs url, a and b", .nil, method)
  u = .WebUrl~parseURL(address)
  if wordpos(u["scheme"], "http https") = 0 then return server~say(channel, 400, "compare needs an http or https address", .nil, method)
  do r over .array~of(a, b)
    if \server~rules~routes~hasIndex(r) then return server~say(channel, 400, "there is no route" r, .nil, method)
  end
  /* at the same time, so that the two differ by their place and not by their hour */
  m = server~start("retrieve", session, u["text"], b, "Cornerman-Proxy/0.1 (compare)")
  x1 = server~retrieve(session, u["text"], a, "Cornerman-Proxy/0.1 (compare)")
  x2 = m~result
  d = .PageCompare~of(x1, x2)
  if as then do
    out = "same" d["same"]
    do x over .array~of(x1, x2)
      out = out || "0a"x || "route" x~route "status" x~status "bytes" d["bytes" x~route] "title" clean(d["title" x~route])
    end
    do l over d["onlyA"]
      out = out || "0a"x || "-" l
    end
    do l over d["onlyB"]
      out = out || "0a"x || "+" l
    end
    return self~plain(channel, out)
  end
  e = .ProxyDesk
  out = "<h1>" || e~escaped(u["text"]) || "</h1><table><tr><th><th>" || e~escaped(a) || "<th>" || e~escaped(b)
  do row over .array~of("status", "bytes", "title")
    out = out || "<tr><td>" || row
    do x over .array~of(x1, x2)
      out = out || "<td>" || e~escaped(d[row x~route])
    end
  end
  out = out || "</table>"
  if d["same"] then return self~html(channel, "Compare", out || "<p>The same text by both routes.</p>", method)
  do pair over .array~of(.array~of(a, d["onlyA"]), .array~of(b, d["onlyB"]))
    out = out || "<h1>Only by" e~escaped(pair[1]) || "</h1><pre>"
    do l over pair[2]
      out = out || e~escaped(l) || "0a"x
    end
    out = out || "</pre>"
  end
  return self~html(channel, "Compare", out, method)

::method keys private
  expose server
  use strict arg channel, session, text
  if \channel~carrier~private then return server~say(channel, 403, "keys only over a protected channel")
  if \server~rules~switch("SEARCH") then return server~say(channel, 403, "this proxy reads no recordings")
  n = session~vault~takeKeys(text)
  if n < 0 then return server~say(channel, 400, "not key log lines")
  opened = server~interrogate(session)
  return self~plain(channel, "keys" n "opened" opened)

/* two answers for one address: the lines of text that only one of them has */
::class PageCompare public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::constant MOST 200
::method of class
  use strict arg x1, x2
  d = .directory~new
  sides = .array~new
  do x over .array~of(x1, x2)
    body = x~gotBody
    title = ""
    text = ""
    if body == .nil then text = "no answer:" x~reason
    else if x~type == "text/html" then do
      w = .PageReader~words(body)
      title = w["title"]
      text = w["text"]
    end
    else text = body
    if body == .nil then body = ""
    d["status" x~route] = x~status
    d["bytes" x~route] = body~length
    d["title" x~route] = title
    sides~append(text)
  end
  d["same"] = sides[1] == sides[2] & x1~status = x2~status
  d["onlyA"] = self~missing(sides[1], sides[2])
  d["onlyB"] = self~missing(sides[2], sides[1])
  return d
::method missing class private
  use strict arg one, other
  there = .set~new
  do l over other~makeArray("0a"x)
    there~put(l~space)
  end
  out = .array~new
  do l over one~makeArray("0a"x)
    if l~space == "" then iterate
    if there~hasIndex(l~space) then iterate
    if out~items >= self~MOST then leave
    out~append(l~space)
  end
  return out

::routine clean
  use strict arg text
  return text~translate(" ", xrange("00"x, "1f"x))~space
::requires "ProxyWire.cls"
::requires "PageReader.cls"

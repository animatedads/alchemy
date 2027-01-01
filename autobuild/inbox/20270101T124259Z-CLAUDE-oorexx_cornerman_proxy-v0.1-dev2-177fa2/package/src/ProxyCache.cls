/* ProxyCache.cls - answers kept for the next one who asks, and how long.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.

   Two shelves. SHARED: what any user of this proxy may be given. A session's own shelf: what
   was answered to a request with a cookie or a password, or marked private, or read inside
   HTTPS. Nothing goes from a session's shelf to the shared one, whatever the rules say.
   Our own period (rule "cache") goes before what the server says about time.                */

::class CacheJudge public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* directory: shelf "SHARED", "SESSION" or "" (not kept), seconds, why */
::method judge class unguarded
  use strict arg rules, method, host, asked, answer, purpose = "BROWSE", opened = .false
  numeric digits 18
  d = .directory~new
  d["shelf"] = ""
  d["seconds"] = 0
  d["why"] = ""
  if method \== "GET" then return self~not(d, "method")
  s = answer~status
  if wordpos(s, "200 301 308") = 0 then return self~not(d, "status" s)
  if answer~get("vary")~pos("*") > 0 then return self~not(d, "vary *")
  if asked~has("range") then return self~not(d, "range")
  if asked~hasToken("cache-control", "no-store") then return self~not(d, "asked no-store")
  parse value answer~get("content-type")~lower with type ";" .
  own = rules~ownPeriod(host, type~strip)
  if own == 0 then return self~not(d, "our rule")
  noStore = answer~hasToken("cache-control", "no-store")
  if noStore & own == "" then return self~not(d, "no-store")
  d["shelf"] = "SHARED"
  mine = opened | noStore | answer~has("set-cookie") | answer~hasToken("cache-control", "private") | answer~directive("cache-control", "private") \== ""
  if \mine then do
    signed = asked~has("authorization") | asked~has("cookie")
    if signed then mine = \answer~hasToken("cache-control", "public")
  end
  if mine then d["shelf"] = "SESSION"
  if own \== "" then do
    d["seconds"] = own
    d["why"] = "our period"
    return d
  end
  if answer~hasToken("cache-control", "no-cache") | answer~get("pragma")~lower~pos("no-cache") > 0 then do
    d["why"] = "ask again each time"
  end
  else do
    age = answer~directive("cache-control", "max-age")
    if d["shelf"] == "SHARED" then if answer~directive("cache-control", "s-maxage")~datatype("W") then age = answer~directive("cache-control", "s-maxage")
    if age~datatype("W") then do
      d["seconds"] = age
      if answer~get("age")~datatype("W") then d["seconds"] = max(0, age - answer~get("age"))
      d["why"] = "max-age"
    end
    else if answer~has("expires") then do
      ends = self~when(answer~get("expires"))
      begins = self~when(answer~get("date"))
      if begins == "" then begins = .DateTime~new~toTimeZone(0)~ticks
      if ends \== "" then d["seconds"] = max(0, ends - begins)
      d["why"] = "expires"
    end
    else do
      d["seconds"] = rules~number("CACHE-DEFAULT")
      d["why"] = "our default period"
      if purpose == "PREFETCH" then d["seconds"] = max(d["seconds"], rules~number("PREFETCH-HOLD"))
    end
  end
  d["seconds"] = min(d["seconds"], rules~number("CACHE-MOST"))
  if d["seconds"] = 0 & \answer~has("etag") & \answer~has("last-modified") then return self~not(d, "no time and nothing to ask by")
  return d
::method not class private unguarded
  use strict arg d, why
  d["shelf"] = ""
  d["why"] = why
  return d
/* "Sun, 06 Nov 1994 08:49:37 GMT" as seconds, or "" */
::method when class unguarded
  use strict arg text
  signal on syntax name notADate
  parse var text . "," day month year clock zone .
  if zone \== "GMT" | \day~datatype("W") | \year~datatype("W") then return ""
  m = wordpos(month~lower, "jan feb mar apr may jun jul aug sep oct nov dec")
  if m = 0 then return ""
  parse var clock h ":" n ":" s
  numeric digits 18
  return .DateTime~new(year, m, day, h, n, s, 0, 0)~ticks
  notADate:
  return ""

::class ProxyCache public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose shelves size turn busy releases most mostItem
  use strict arg most, mostItem
  releases = 0
  shelves = .stringTable~new
  busy = .directory~new
  size = 0
  turn = 0
/* seconds since the beginning of 2025. Since 1970 they have 10 digits, and whoever
   compared them with the 9 digits that ooRexx starts with would be wrong by up to 10 s (dev1 was) */
::method now class unguarded
  numeric digits 18
  return .DateTime~new~toTimeZone(0)~ticks - 1735689600
::method items
  expose shelves
  n = 0
  do list over shelves~allItems
    n = n + list~items
  end
  return n
::attribute size get

/* the kept answer for this request, fresh or not, or .nil. shelf: "SHARED" or a session's id */
::method find
  expose shelves turn
  use strict arg shelf, route, url, asked
  key = shelf route url
  if \shelves~hasIndex(key) then return .nil
  do e over shelves[key]
    if \self~fits(e, asked) then iterate
    turn = turn + 1
    e["turn"] = turn
    return e
  end
  return .nil
/* an answer that varies by a field is for those who ask with the same field */
::method fits private
  use strict arg e, asked
  do n over e["vary"]~allIndexes
    if asked~get(n) \== e["vary"][n] then return .false
  end
  return .true
::method store
  expose shelves size turn most mostItem
  use strict arg shelf, route, url, asked, answer, body, seconds
  numeric digits 18
  if body~length > mostItem then return .false
  vary = .directory~new
  do v over answer~get("vary")~lower~makeArray(",")
    v = v~strip
    /* we ask servers for plain text always, so this one never differs */
    if v == "" | v == "accept-encoding" then iterate
    vary[v] = asked~get(v)
  end
  key = shelf route url
  e = .directory~new
  e["key"] = key
  e["vary"] = vary
  h = answer~copyHead
  h~remove("set-cookie")
  h~remove("age")
  e["head"] = h
  e["body"] = body
  e["at"] = self~class~now
  e["until"] = e["at"] + seconds
  e["seconds"] = seconds
  turn = turn + 1
  e["turn"] = turn
  if \shelves~hasIndex(key) then shelves[key] = .array~new
  list = shelves[key]
  do i = list~items to 1 by -1
    if self~sameVary(list[i]["vary"], vary) then do
      size = size - list[i]["body"]~length
      list~delete(i)
    end
  end
  list~append(e)
  size = size + body~length
  do while size > most
    self~dropOldest
  end
  return .true
::method sameVary private
  use strict arg a, b
  if a~items \= b~items then return .false
  do n over a~allIndexes
    if \b~hasIndex(n) then return .false
    if a[n] \== b[n] then return .false
  end
  return .true
::method dropOldest private
  expose shelves size
  oldest = .nil
  do list over shelves~allItems
    do e over list
      if oldest == .nil then oldest = e
      else if e["turn"] < oldest["turn"] then oldest = e
    end
  end
  if oldest == .nil then do
    size = 0
    return
  end
  list = shelves[oldest["key"]]
  list~delete(list~index(oldest))
  if list~items = 0 then shelves~remove(oldest["key"])
  size = size - oldest["body"]~length
/* the server said 304: the kept one is good for another period */
::method renew
  use strict arg e, answer, seconds
  numeric digits 18
  h = e["head"]
  do n over .array~of("date", "expires", "cache-control", "etag", "last-modified")
    if answer~has(n) then h~set(n, answer~get(n))
  end
  e["at"] = self~class~now
  e["until"] = e["at"] + seconds
  e["seconds"] = seconds
  return e
/* a whole shelf, or one address on it (every route) */
::method purge
  expose shelves size
  use strict arg shelf, url = ""
  n = 0
  do key over shelves~allIndexes
    if key~word(1) \== shelf then iterate
    if url \== "" then if key~word(3) \== url then iterate
    do e over shelves[key]
      size = size - e["body"]~length
      n = n + 1
    end
    shelves~remove(key)
  end
  return n

/* Two who ask for the same thing at the same time: the first fetches, the others wait for it.
   claim answers .true to the first. Who was made to wait looks on the shelf once more and, when
   nothing is there, fetches for itself without a claim: an answer that may not be kept must not
   put its askers in a row. */
::method claim
  expose busy
  use strict arg what
  if busy~hasIndex(what) then return .false
  busy[what] = 1
  return .true
::method release
  expose busy releases
  use strict arg what
  busy~remove(what)
  /* guard looks again only when a variable gets a value, not when something in a directory
     changes: this assignment is what wakes those who wait */
  releases = releases + 1
  return .true
::method await
  expose busy releases
  use strict arg what
  guard on when \busy~hasIndex(what) & releases >= 0
  return .true

/* WebCookies.cls - the cookies of one transport.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. */

::class WebCookies public
/* Cookies for one session, in memory only. A Domain attribute is honoured
   only up to a site the policy names, since the browser has no list of
   public suffixes; otherwise the cookie belongs to its host alone. */
::method module_version class unguarded
  return "0.1-dev2"
::method module_lastChanged class unguarded
  return "2026-12-23"
::method init unguarded
  expose jar
  jar = .array~new
::method clear
  expose jar
  jar = .array~new
  return self
::method items
  expose jar
  return jar~items

::method splitHeader class unguarded
  /* several Set-Cookie headers arrive joined by ", "; the comma inside an
     Expires date is not followed by name= */
  use strict arg text
  out = .array~new
  current = ""
  do piece over text~makeArray(",")
    parse var piece name "=" rest
    isNew = rest \== "" | piece~pos("=") > 0
    if isNew then isNew = name~strip \== "" & name~strip~pos(" ") = 0 & name~pos(";") = 0
    if current \== "" & \isNew then current = current || "," || piece
    else do
      if current \== "" then out~append(current~strip)
      current = piece
    end
  end
  if current~strip \== "" then out~append(current~strip)
  return out

::method store
  use strict arg url, headerText, policy, fromScript = 0
  do one over .WebCookies~splitHeader(headerText)
    self~storeOne(url, one, policy, fromScript)
  end
  return self

::method storeOne private unguarded
  expose jar
  use strict arg url, text, policy, fromScript
  parse var text pair ";" attributes
  parse var pair name "=" value
  if pair~pos("=") = 0 then return
  name = name~strip
  value = value~strip
  if name == "" | (name || value)~verify(xrange("00"x, "1f"x) || ";" || "7f"x, "M") > 0 | text~length > 4096 then return
  host = url["host"]~lower
  c = .directory~new
  c["name"] = name
  c["value"] = value
  c["host"] = host
  c["hostOnly"] = 1
  c["secure"] = 0
  c["httpOnly"] = 0
  c["path"] = "/"
  dir = url["path"]
  parse var dir dir "?" .
  slash = dir~lastPos("/")
  if slash > 1 then c["path"] = dir~left(slash - 1)
  gone = 0
  do a over attributes~makeArray(";")
    parse var a k "=" v
    k = k~strip~lower
    v = v~strip
    select
      when k == "secure" then c["secure"] = 1
      when k == "httponly" then c["httpOnly"] = 1
      when k == "path" then if v~left(1) == "/" then c["path"] = v
      when k == "max-age" then if v~datatype("W") then if v <= 0 then gone = 1
      when k == "expires" then if .WebCookies~past(v) then if \attributes~lower~contains("max-age") then gone = 1
      when k == "domain" then do
        v = v~strip("L", ".")~lower
        if v \== host & v \== "" then do
          if host~right(v~length + 1) \== "." || v then return      /* not this host's to set */
          site = policy~siteOf(v)
          if site \== "" then do
            c["host"] = v
            c["hostOnly"] = 0
          end
        end
      end
      otherwise nop
    end
  end
  if fromScript & c["httpOnly"] then return
  if c["secure"] & url["scheme"] \== "https" then return
  do i = jar~items to 1 by -1
    o = jar[i]
    if o["name"] == name & o["host"] == c["host"] & o["path"] == c["path"] then do
      if fromScript & o["httpOnly"] then return
      jar~delete(i)
    end
  end
  if gone then return
  if jar~items >= 300 then jar~delete(1)
  jar~append(c)

::method past class unguarded
  use strict arg text
  signal on syntax name unknown
  parse value text~changeStr("-", " ") with . day month year clock .
  m = (wordpos(month~left(3)~lower, "jan feb mar apr may jun jul aug sep oct nov dec"))
  if m = 0 | \day~datatype("W") | \year~datatype("W") then return 0
  if year < 100 then year = year + 2000
  parse var clock hh ":" mm ":" ss
  if \hh~datatype("W") | \mm~datatype("W") | \ss~datatype("W") then return 0
  when = .DateTime~new(year, m, day, hh, mm, ss, 0, 0)
  return when < .DateTime~new
  unknown:
  return 0

::method header
  /* the Cookie header for a request; script: only what a page may read */
  expose jar
  use strict arg url, script = 0
  host = url["host"]~lower
  path = url["path"]
  parse var path path "?" .
  out = ""
  do c over jar
    if c["hostOnly"] then do
      if c["host"] \== host then iterate
    end
    else if host \== c["host"] & host~right(c["host"]~length + 1) \== "." || c["host"] then iterate
    if c["secure"] & url["scheme"] \== "https" then iterate
    if script & c["httpOnly"] then iterate
    p = c["path"]
    if p \== "/" then do
      if path~left(p~length) \== p then iterate
      if path~length > p~length & p~right(1) \== "/" & path~substr(p~length + 1, 1) \== "/" then iterate
    end
    if out \== "" then out = out || "; "
    out = out || c["name"] || "=" || c["value"]
  end
  return out


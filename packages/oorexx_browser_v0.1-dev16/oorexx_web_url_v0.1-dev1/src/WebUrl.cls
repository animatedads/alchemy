/* WebUrl.cls - web addresses: reading, comparing and joining them.
   Architecture: Tom Dyer. Resolving first written by Muse (Meta Muse),
   22 Dec 2026; this version Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. Requires nothing: no network, no page, no JavaScript. */

::class WebUrl public
::method module_version class unguarded
  return "0.1-dev1"
::method module_lastChanged class unguarded
  return "2026-12-23"

::method cleanURL class unguarded
  /* what a URL may not hold is escaped; a line break can then not add a
     header to the request */
  use strict arg text
  text = text~strip~changeStr("0d"x, "")~changeStr("0a"x, "")~changeStr("09"x, "")
  bad = xrange("00"x, "20"x) || '"<>`' || xrange("7f"x, "ff"x)
  if text~verify(bad, "M") = 0 then return text
  out = .MutableBuffer~new
  do i = 1 to text~length
    c = text~subchar(i)
    if bad~pos(c) > 0 then out~append("%", c~c2x)
    else out~append(c)
  end
  return out~string

::method parseURL class unguarded
  use strict arg url
  out = .directory~new
  out["scheme"] = ""
  out["host"] = ""
  out["port"] = 80
  out["path"] = "/"
  out["text"] = url
  p = pos("://", url)
  if p = 0 then return out
  scheme = lower(left(url, p - 1))
  if scheme~verify("abcdefghijklmnopqrstuvwxyz0123456789+.-") > 0 then return out
  out["scheme"] = scheme
  if scheme == "https" then out["port"] = 443
  rest = .WebUrl~cleanURL(substr(url, p + 3))
  rest = rest~changeStr("\", "/")
  parse var rest rest "#" .
  stop = rest~verify("/?", "M")
  if stop = 0 then stop = rest~length + 1
  authority = rest~left(stop - 1)
  path = rest~substr(stop)
  if path~left(1) \== "/" then path = "/" || path
  /* user:password@host is refused: it is how one host is made to look
     like another */
  if authority~pos("@") > 0 then out["host"] = "@"
  else do
    parse var authority host ":" port
    out["host"] = lower(host)~strip("T", ".")
    if authority~pos(":") > 0 then do
      if port~datatype("W") & port~length <= 5 then out["port"] = port + 0
      else if port \== "" then out["host"] = "@"
    end
    if out["port"] < 1 | out["port"] > 65535 then out["host"] = "@"
  end
  out["path"] = path
  out["text"] = .WebUrl~originOf(out) || path
  return out

::method originOf class unguarded
  use strict arg parsed
  origin = parsed["scheme"] || "://" || parsed["host"]
  if (parsed["scheme"] == "http" & parsed["port"] = 80) | (parsed["scheme"] == "https" & parsed["port"] = 443) then return origin
  return origin || ":" || parsed["port"]

::method sameOrigin class unguarded
  use strict arg a, b
  if a~pos("://") = 0 | b~pos("://") = 0 then return a~pos("://") = b~pos("://")
  return .WebUrl~originOf(.WebUrl~parseURL(a)) == .WebUrl~originOf(.WebUrl~parseURL(b))

::method hasScheme class unguarded
  use strict arg ref
  colon = ref~pos(":")
  if colon < 2 then return 0
  stop = ref~verify("/?#", "M")
  if stop > 0 & stop < colon then return 0
  return ref~left(colon - 1)~lower~verify("abcdefghijklmnopqrstuvwxyz0123456789+.-") = 0

::method resolve class unguarded
  use strict arg base, ref
  ref = ref~strip
  if .WebUrl~hasScheme(ref) then return ref
  if base == "" then return ref
  if pos("://", base) = 0 then do
    /* filesystem base (loadFile): join ref onto base's directory */
    if left(ref, 1) = "/" | left(ref, 1) = "#" then return ref
    lastSlash = lastpos("/", base)
    if lastSlash = 0 then return ref
    return left(base, lastSlash) || ref
  end
  parsed = .WebUrl~parseURL(base)
  origin = .WebUrl~originOf(parsed)
  if ref == "" then return parsed["text"]
  if left(ref, 2) = "//" then return parsed["scheme"] || ":" || ref
  if left(ref, 1) = "#" then return base
  path = parsed["path"]
  parse var path path "?" .
  if left(ref, 1) = "?" then return origin || path || ref
  stop = ref~verify("?#", "M")
  suffix = ""
  if stop > 0 then do
    suffix = ref~substr(stop)
    ref = ref~left(stop - 1)
  end
  if left(ref, 1) = "/" then full = ref
  else full = left(path, lastpos("/", path)) || ref
  parts = .array~new
  segments = full~makeArray("/")
  do seg over segments
    if seg == ".." then do
      if parts~items > 0 then parts~delete(parts~items)
    end
    else if seg \== "." then if seg \== "" then parts~append(seg)
  end
  out = "/" || parts~toString("L", "/")
  last = full~substr(full~lastPos("/") + 1)
  if out \== "/" then if last == "" | last == "." | last == ".." then out = out || "/"
  return origin || out || suffix

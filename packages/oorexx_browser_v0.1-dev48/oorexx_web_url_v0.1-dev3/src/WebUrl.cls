/* WebUrl.cls - web addresses: reading, comparing and joining them.
   Architecture: Tom Dyer. Resolving first written by Muse (Meta Muse),
   22 Dec 2026; this version Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. Requires nothing: no network, no page, no JavaScript. */

::class WebUrl public
::method module_version class unguarded
  return "0.1-dev3"
::method module_lastChanged class unguarded
  return "2027-01-02"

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
  parse value substr(url, p + 3) with rest "#" .
  rest = .WebUrl~cleanURL(rest)
  parse var rest rest "?" +0 query
  rest = rest~changeStr("\", "/") || query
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
    name = .WebHost~ascii(out["host"])
    if name \== "" then out["host"] = name
    if authority~pos(":") > 0 then do
      if port~datatype("W") & port~length <= 5 then out["port"] = port % 1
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
  if \ref~left(1)~datatype("M") then return 0
  stop = ref~verify("/?#", "M")
  if stop > 0 & stop < colon then return 0
  return ref~left(colon - 1)~lower~verify("abcdefghijklmnopqrstuvwxyz0123456789+.-") = 0

/* A reference on a page, as an address: as the URL standard says, so that this browser goes where others go.
   What is no address at all comes back as it was; the policy refuses it. */
::method resolve class unguarded
  use strict arg base, ref
  ref = ref~strip("B", xrange("00"x, "20"x))
  if ref~verify("090a0d"x, "M") > 0 then ref = ref~changeStr("09"x, "")~changeStr("0a"x, "")~changeStr("0d"x, "")
  parsed = .nil
  if base~pos("://") > 0 then parsed = .WebUrl~parseURL(base)
  if .WebUrl~hasScheme(ref) then do
    parse var ref scheme ":" rest
    scheme = scheme~lower
    if scheme \== "http" & scheme \== "https" then return scheme || ":" || rest
    near = 0                                     /* http:x on an http page is a neighbour */
    if parsed~identityHash \== .nil~identityHash then near = parsed["scheme"] == scheme & rest~left(2)~translate("/", "\") \== "//"
    if \near then return .WebUrl~absolute(scheme, rest, ref)
    ref = rest
  end
  if base == "" then return ref
  if parsed~identityHash == .nil~identityHash then do
    /* filesystem base (loadFile): join ref onto base's directory */
    if left(ref, 1) = "/" | left(ref, 1) = "#" then return ref
    lastSlash = lastpos("/", base)
    if lastSlash = 0 then return ref
    return left(base, lastSlash) || ref
  end
  parse var ref path "#" +0 fragment
  parse var path path "?" +0 query
  if parsed["scheme"] \== "http" & parsed["scheme"] \== "https" then web = 0
  else web = 1
  if web then path = path~translate("/", "\")
  if path~left(2) == "//" then return .WebUrl~absolute(parsed["scheme"], path || query || fragment, ref)
  parse value parsed["path"] with basePath "?" +0 baseQuery
  select
    when path == "" then do
      path = basePath
      if query == "" then query = baseQuery
    end
    when path~left(1) == "/" then path = .WebUrl~withoutDots(path)
    otherwise path = .WebUrl~withoutDots(left(basePath, lastpos("/", basePath)) || path)
  end
  return .WebUrl~originOf(parsed) || .WebUrl~written(path, query, fragment)

/* rest is what follows "http:" */
::method absolute class private unguarded
  use strict arg scheme, rest, given
  parse var rest front "#" +0 fragment
  parse var front front "?" +0 query
  front = front~translate("/", "\")~strip("L", "/")
  parse var front authority "/" +0 path
  at = authority~lastPos("@")
  who = authority~left(at)
  host = authority~substr(at + 1)
  port = ""
  if host~left(1) == "[" then do
    p = host~pos("]")
    if p = 0 then return given
    port = host~substr(p + 1)
    host = host~left(p)
  end
  else parse var host host ":" +0 port
  if host == "" then return given
  if host~left(1) \== "[" then do
    name = .WebHost~ascii(host)
    if name == "" then return given
    host = name
  end
  if port \== "" then do
    if port~left(1) \== ":" then return given
    port = port~substr(2)
    if port~verify("0123456789") > 0 then return given
    port = port~strip("L", "0")
    if port~length > 5 then return given
    if port \== "" then if port > 65535 then return given
    if scheme == "http" & port == "80" then port = ""
    if scheme == "https" & port == "443" then port = ""
    if port \== "" then port = ":" || port
  end
  if path == "" then path = "/"
  return scheme || "://" || who || host || port || .WebUrl~written(.WebUrl~withoutDots(path), query, fragment)

::method withoutDots class private unguarded
  use strict arg path
  if path~pos("/.") = 0 then if path~caselessPos("/%2e") = 0 then return path
  out = .array~new
  parts = path~substr(2)~makeArray("/")
  if path~right(1) == "/" then parts~append("")
  do i = 1 to parts~items
    plain = parts[i]~lower~changeStr("%2e", ".")
    if plain \== "." & plain \== ".." then do
      out~append(parts[i])
      iterate
    end
    if plain == ".." then if out~items > 0 then out~delete(out~items)
    if i = parts~items then out~append("")
  end
  return "/" || out~toString("L", "/")

::method written class private unguarded
  use strict arg path, query, fragment
  return .WebUrl~escaped(path, '"<>`{}^') || .WebUrl~escaped(query, '"<>' || "'") || .WebUrl~escaped(fragment, '"<>`')
::method escaped class private unguarded
  use strict arg text, more
  bad = xrange("00"x, "20"x) || more || xrange("7f"x, "ff"x)
  if text~verify(bad, "M") = 0 then return text
  out = .MutableBuffer~new
  do i = 1 to text~length
    c = text~subchar(i)
    if bad~pos(c) > 0 then out~append("%", c~c2x)
    else out~append(c)
  end
  return out~string

/* A host name as it goes to the name server: lower case, letters of other scripts as xn-- (RFC 3492), a number as
   the IPv4 address that it stands for. "" when it can be none. Letters that look like others (full width and so on)
   are no part of this: such a name is refused. */
::class WebHost public
::method ascii class unguarded
  use strict arg host
  if host~verify("abcdefghijklmnopqrstuvwxyz0123456789.-_") = 0 then return .WebHost~number(host)
  if host~pos("%") > 0 then do
    out = ""
    do while host \== ""
      parse var host part "%" +0 rest
      out = out || part
      if rest == "" then leave
      if \datatype(rest~substr(2, 2), "X") | rest~length < 3 then return ""
      out = out || rest~substr(2, 2)~x2c
      host = rest~substr(4)
    end
    host = out
  end
  host = host~lower
  if host~verify(xrange("00"x, "20"x) || '#/:<>?@[\]^|%"`{}' || "7f"x, "M") > 0 then return ""
  if host~verify(xrange("80"x, "ff"x), "M") = 0 then return .WebHost~number(host)
  host = host~changeStr("e38082"x, ".")                 /* the full stop of Chinese and Japanese */
  out = ""
  do piece over host~makeArray(".")
    if piece~verify(xrange("80"x, "ff"x), "M") > 0 then do
      piece = .WebHost~punycode(piece)
      if piece == "" then return ""
    end
    out = out || "." || piece
  end
  if host~right(1) == "." then out = out || "."
  return .WebHost~number(out~substr(2))
::method punycode class private unguarded
  use strict arg label
  points = .array~new
  plain = ""
  i = 1
  do while i <= label~length
    b = label~subchar(i)~c2d
    select
      when b < 128 then do; size = 1; v = b; end
      when b >= 194 & b < 224 then do; size = 2; v = b - 192; end
      when b >= 224 & b < 240 then do; size = 3; v = b - 224; end
      otherwise return ""
    end
    if i + size - 1 > label~length then return ""
    do k = 1 to size - 1
      c = label~subchar(i + k)~c2d
      if c < 128 | c > 191 then return ""
      v = v * 64 + c - 128
    end
    i = i + size
    v = .WebHost~small(v)
    if v = 0 then return ""
    points~append(v)
    if v < 128 then plain = plain || v~d2c
  end
  if label~left(4) == "xn--" then return ""
  out = plain
  if plain \== "" then out = out || "-"
  n = 128; delta = 0; bias = 72; done = plain~length; first = 1
  do while done < points~items
    next = 65536
    do v over points
      if v >= n & v < next then next = v
    end
    delta = delta + (next - n) * (done + 1)
    n = next
    do v over points
      if v < n then delta = delta + 1
      if v \= n then iterate
      q = delta
      do k = 36 by 36
        t = min(26, max(1, k - bias))
        if q < t then leave
        d = t + (q - t) // (36 - t)
        out = out || "abcdefghijklmnopqrstuvwxyz0123456789"~subchar(d + 1)
        q = (q - t) % (36 - t)
      end
      out = out || "abcdefghijklmnopqrstuvwxyz0123456789"~subchar(q + 1)
      if first then delta = delta % 700
      else delta = delta % 2
      first = 0
      done = done + 1
      delta = delta + delta % done
      k = 0
      do while delta > 455
        delta = delta % 35
        k = k + 36
      end
      bias = k + 36 * delta % (delta + 38)
      delta = 0
    end
    delta = delta + 1
    n = n + 1
  end
  out = "xn--" || out
  if out~length > 63 then return ""
  return out
/* the small letter for a capital of Latin, Greek and Cyrillic; 0 for what this browser takes in no name */
::method small class private unguarded
  use strict arg v
  select
    when v < 128 then return v
    when v = 183 then return v
    when v < 192 | v = 215 | v = 247 then return 0
    when v < 223 then return v + 32
    when v < 256 then return v
    when v = 304 | v = 306 | v = 307 | v = 319 | v = 320 | v = 329 | v = 383 then return 0
    when v < 312 | (v > 329 & v < 376) then return v + 1 - v // 2
    when v = 376 then return 255
    when v < 384 then return v + v // 2
    when v = 902 then return 940
    when v >= 904 & v <= 906 then return v + 37
    when v = 908 then return 972
    when v = 910 | v = 911 then return v + 63
    when v >= 913 & v <= 939 then return v + 32
    when v >= 912 & v <= 974 then return v
    when v >= 1024 & v <= 1039 then return v + 80
    when v >= 1040 & v <= 1071 then return v + 32
    when v >= 1072 & v <= 1119 then return v
    when v >= 1168 & v <= 1215 then return v + 1 - v // 2
    when v >= 1488 & v <= 1514 then return v
    when v >= 1569 & v <= 1618 | v >= 1657 & v <= 1747 then return v
    when v >= 2305 & v <= 3455 | v >= 3585 & v <= 3662 then return v
    when v >= 12353 & v <= 12438 | v >= 12449 & v <= 12542 then return v
    when v >= 19968 & v <= 40959 | v >= 44032 & v <= 55203 then return v
    otherwise return 0
  end
::method number class private unguarded
  use strict arg host
  numeric digits 20
  text = host
  if text~right(1) == "." then text = text~left(text~length - 1)
  last = text~substr(text~lastPos(".") + 1)
  if last == "" then return host
  if last~verify("0123456789") > 0 then if \last~abbrev("0x") | last~substr(3)~verify("0123456789abcdef") > 0 then return host
  parts = text~makeArray(".")
  if parts~items > 4 then return ""
  value = 0
  do i = 1 to parts~items
    p = parts[i]
    select
      when p == "" then return ""
      when p~abbrev("0x") then do
        p = p~substr(3)
        if p~verify("0123456789abcdef") > 0 | p~length > 12 then return ""
        if p == "" then p = 0
        else p = p~x2d
      end
      when p~verify("0123456789") > 0 | p~length > 15 then return ""
      when p~left(1) == "0" & p~length > 1 then do
        if p~verify("01234567") > 0 then return ""
        n = 0
        do k = 1 to p~length
          n = n * 8 + p~subchar(k)
        end
        p = n
      end
      otherwise p = p + 0
    end
    if i < parts~items then do
      if p > 255 then return ""
      value = value + p * 256 ** (4 - i)
    end
    else do
      if p >= 256 ** (5 - i) then return ""
      value = value + p
    end
  end
  return value % 16777216 || "." || value % 65536 // 256 || "." || value % 256 // 256 || "." || value // 256

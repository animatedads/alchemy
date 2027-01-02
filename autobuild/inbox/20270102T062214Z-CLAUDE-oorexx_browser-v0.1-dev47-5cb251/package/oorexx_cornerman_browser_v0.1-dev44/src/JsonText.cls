/* JsonText.cls - JSON text to objects and back, strictly.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. Objects are directories, arrays are arrays, null is
   .nil, true and false are .JsonFlag objects, a number is a .JsonNumber and
   text is a String. json.cls is not used here because it returns \u escapes
   above U+007F unchanged. */

::class JsonFlag public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"
::attribute value get
::method init
  expose value
  use strict arg value
::method true class
  expose t
  if \var("t") then t = self~new(1)
  return t
::method false class
  expose f
  if \var("f") then f = self~new(0)
  return f
::method of class
  use strict arg v
  if v then return self~true
  return self~false

::class JsonNumber public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"
::method init
  expose text
  use strict arg text
::method string
  expose text
  return text

::class JsonText public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"

::method write class
  use strict arg v
  if v~identityHash == .nil~identityHash then return "null"
  if v~isA(.JsonNumber) then return v~string
  if v~isA(.JsonFlag) then if v~value then return "true"; else return "false"
  if v~isA(.Array) then do
    out = .MutableBuffer~new("[")
    do i = 1 to v~items
      if i > 1 then out~append(",")
      out~append(self~write(v[i]))
    end
    return out~append("]")~string
  end
  if v~isA(.MapCollection) then do
    out = .MutableBuffer~new("{")
    first = 1
    do k over v~allIndexes~sort
      if \first then out~append(",")
      first = 0
      out~append(self~quote(k), ":", self~write(v[k]))
    end
    return out~append("}")~string
  end
  return self~quote(v~string)

::method quote class
  use strict arg s
  s = s~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0a"x, "\n")~changeStr("0d"x, "\r")~changeStr("09"x, "\t")
  if s~verify(xrange("00"x, "1f"x) || "7f"x, "M") > 0 then do i = 0 to 31
    s = s~changeStr(d2c(i), "\u00" || d2x(i, 2)~lower)
  end
  return '"' || s || '"'

::method number class
  use strict arg n
  return .JsonNumber~new(n)

::method utf8 class
  use strict arg cp
  select
    when cp < 128 then return d2c(cp)
    when cp < 2048 then return d2c(192 + cp % 64) || d2c(128 + cp // 64)
    when cp < 65536 then return d2c(224 + cp % 4096) || d2c(128 + cp % 64 // 64) || d2c(128 + cp // 64)
    otherwise return d2c(240 + cp % 262144) || d2c(128 + cp % 4096 // 64) || d2c(128 + cp % 64 // 64) || d2c(128 + cp // 64)
  end

/* The object, or raises syntax 88.900 with the place. */
::method read class
  use strict arg text
  r = .JsonReader~new(text)
  v = r~value(0)
  r~finish
  return v

::class JsonReader
::constant module_version "0.1-dev41"
::constant module_lastChanged "2027-01-02"
::method init
  expose text at
  use strict arg text
  at = 1
::method wrong
  expose at
  use strict arg why
  raised = .array~of("JSON:" why "at" at)
  raise syntax 88.900 additional (raised)
::method skip
  expose text at
  at = text~verify("20090a0d"x, "N", at)
  if at = 0 then at = text~length + 1
::method finish
  expose text at
  self~skip
  if at <= text~length then self~wrong("text after the end")
::method value
  expose text at
  use strict arg depth
  if depth > 32 then self~wrong("nested too deep")
  self~skip
  c = text~substr(at, 1)
  select
    when c == "{" then do
      d = .directory~new
      at = at + 1
      self~skip
      if text~substr(at, 1) == "}" then do
        at = at + 1
        return d
      end
      do forever
        self~skip
        if text~substr(at, 1) \== '"' then self~wrong("a name is missing")
        name = self~text
        self~skip
        if text~substr(at, 1) \== ":" then self~wrong("a colon is missing")
        at = at + 1
        if d~hasIndex(name) then self~wrong("a name is there twice")
        d[name] = self~value(depth + 1)
        self~skip
        c = text~substr(at, 1)
        at = at + 1
        if c == "}" then return d
        if c \== "," then self~wrong("a comma is missing")
      end
    end
    when c == "[" then do
      a = .array~new
      at = at + 1
      self~skip
      if text~substr(at, 1) == "]" then do
        at = at + 1
        return a
      end
      do forever
        a~append(self~value(depth + 1))
        self~skip
        c = text~substr(at, 1)
        at = at + 1
        if c == "]" then return a
        if c \== "," then self~wrong("a comma is missing")
      end
    end
    when c == '"' then return self~text
    when text~substr(at, 4) == "true" then do
      at = at + 4
      return .JsonFlag~true
    end
    when text~substr(at, 5) == "false" then do
      at = at + 5
      return .JsonFlag~false
    end
    when text~substr(at, 4) == "null" then do
      at = at + 4
      return .nil
    end
    otherwise do
      stop = text~verify("-+0123456789.eE", "N", at)
      if stop = 0 then stop = text~length + 1
      n = text~substr(at, stop - at)
      if \n~datatype("N") then self~wrong("not a value")
      at = stop
      return .JsonNumber~new(n)
    end
  end
::method text
  expose text at
  at = at + 1
  out = .MutableBuffer~new
  do forever
    stop = text~verify('"\' || xrange("00"x, "1f"x), "M", at)
    if stop = 0 then self~wrong("text does not end")
    out~append(text~substr(at, stop - at))
    c = text~subchar(stop)
    at = stop + 1
    if c == '"' then return out~string
    if c \== "\" then self~wrong("a control character")
    e = text~substr(at, 1)
    at = at + 1
    p = '"\/bfnrt'~pos(e)
    if p > 0 & e \== "" then out~append(('"\/' || "080c0a0d09"x)~subchar(p))
    else if e == "u" then do
      code = self~hex
      if code >= 55296 & code <= 56319 then do
        if text~substr(at, 2) \== "\u" then self~wrong("half a character")
        at = at + 2
        low = self~hex
        if low < 56320 | low > 57343 then self~wrong("half a character")
        code = 65536 + (code - 55296) * 1024 + low - 56320
      end
      else if code >= 56320 & code <= 57343 then self~wrong("half a character")
      out~append(.JsonText~utf8(code))
    end
    else self~wrong("an unknown escape")
  end
::method hex
  expose text at
  h = text~substr(at, 4)
  if h~verify("0123456789abcdefABCDEF") > 0 then self~wrong("a bad \u escape")
  at = at + 4
  return h~x2d

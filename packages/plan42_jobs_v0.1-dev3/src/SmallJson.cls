/* SmallJson.cls -- reads JSON: directories, arrays and texts; .nil for null.
 * From known_api.cls of plan42_statements 0.1-dev61.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
/* .nil when it is no JSON */
::routine jsonRead public
  use strict arg text
  reader = .JsonReader~new(text)
  signal on syntax
  return reader~all
syntax:
  return .nil

::class JsonReader public
::method init
  expose text at
  use strict arg text
  at = 1

::method all
  expose text at
  thing = self~one(0)
  self~blanks
  if at <= text~length then raise syntax 93.900 array("more than one value")
  return thing

::method blanks
  expose text at
  next = text~verify(" " || "090a0d"x, "N", at)
  if next = 0 then next = text~length + 1
  at = next

::method one
  expose text at
  use strict arg depth
  if depth > 60 then raise syntax 93.900 array("too deep")
  self~blanks
  sign = text~subchar(at)
  select case sign
    when "{" then do
      out = .directory~new
      at = at + 1
      self~blanks
      if text~subchar(at) == "}" then do
        at = at + 1
        return out
      end
      do forever
        self~blanks
        if text~subchar(at) \== '"' then raise syntax 93.900 array("no name")
        key = self~quoted
        self~blanks
        if text~subchar(at) \== ":" then raise syntax 93.900 array("no colon")
        at = at + 1
        out[key] = self~one(depth + 1)
        self~blanks
        mark = text~subchar(at)
        at = at + 1
        if mark == "}" then return out
        if mark \== "," then raise syntax 93.900 array("no comma")
      end
    end
    when "[" then do
      out = .array~new
      at = at + 1
      self~blanks
      if text~subchar(at) == "]" then do
        at = at + 1
        return out
      end
      do forever
        out~append(self~one(depth + 1))
        self~blanks
        mark = text~subchar(at)
        at = at + 1
        if mark == "]" then return out
        if mark \== "," then raise syntax 93.900 array("no comma")
      end
    end
    when '"' then return self~quoted
    otherwise nop
  end
  stop = text~verify("+-.0123456789abcdefghijklmnopqrstuvwxyzE", "N", at)
  if stop = 0 then stop = text~length + 1
  word = text~substr(at, stop - at)
  at = stop
  select case word
    when "true" then return .true
    when "false" then return .false
    when "null" then return .nil
    otherwise nop
  end
  if \word~datatype("N") then raise syntax 93.900 array("no value")
  return word

::method quoted
  expose text at
  out = .mutableBuffer~new
  at = at + 1
  do forever
    stop = text~verify('"\', "M", at)
    if stop = 0 then raise syntax 93.900 array("no end of a text")
    out~append(text~substr(at, stop - at))
    at = stop + 1
    if text~subchar(stop) == '"' then return out~string
    sign = text~subchar(at)
    at = at + 1
    select case sign
      when "n" then out~append("0a"x)
      when "t" then out~append("09"x)
      when "r" then out~append("0d"x)
      when "b" then out~append("08"x)
      when "f" then out~append("0c"x)
      when '"', "\", "/" then out~append(sign)
      when "u" then do
        code = self~four
        if code >= 55296 & code <= 56319 then do
          if text~substr(at, 2) \== "\u" then raise syntax 93.900 array("half a sign")
          at = at + 2
          low = self~four
          if low < 56320 | low > 57343 then raise syntax 93.900 array("half a sign")
          code = (code - 55296) * 1024 + low - 56320 + 65536
        end
        out~append(utf8(code))
      end
      otherwise raise syntax 93.900 array("no such sign")
    end
  end

::method four
  expose text at
  digits = text~substr(at, 4)
  if \digits~datatype("X") | digits~pos(" ") > 0 then raise syntax 93.900 array("no four digits")
  at = at + 4
  return digits~x2d

::routine utf8
  use strict arg code
  select
    when code < 128 then return d2c(code)
    when code < 2048 then return d2c(192 + code % 64) || d2c(128 + code // 64)
    when code < 65536 then return d2c(224 + code % 4096) || d2c(128 + code % 64 // 64) || d2c(128 + code // 64)
    otherwise return d2c(240 + code % 262144) || d2c(128 + code % 4096 // 64) || d2c(128 + code % 64 // 64) || d2c(128 + code // 64)
  end

::options digits 20

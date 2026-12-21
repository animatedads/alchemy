/* CmTeachJson.cls -- JSON for Cornerman Teach: a reader that keeps types, and the canonical writer.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026. Package oorexx_cornerman_teach v0.1-dev2.
 *
 * Why its own: a lesson version is signed by the device over the SHA-256 of its canonical JSON, written by
 * the Java client (org.rasenfalcon.cornerman.teach.Canon and Json). The server must produce the same bytes
 * (SR08). That needs the type of every value (3 and "3" differ), which ooRexx's json.cls does not give the
 * same way across builds, and the Java client's escapes: " \ \n \r \t as two characters, every other
 * character below 0x20 or above 0x7E as \u followed by four lower-case hex digits of each UTF-16 unit.
 *
 * Values read: .Directory (object, keys exact), .Array (list), .String (string, held as UTF-8),
 * .CmTeachNum (number, keeps its text), .CmTeachJson~TRUE / ~FALSE, .nil (null).               */

::options digits 20

::class CmTeachJson public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-19"

::method TRUE class
  expose t
  if \var("t") then t = .CmTeachBool~new(.true)
  return t

::method FALSE class
  expose f
  if \var("f") then f = .CmTeachBool~new(.false)
  return f

/* ---------------- reader ---------------- */
::method parse class
  use strict arg text
  r = .CmTeachJsonReader~new(text)
  v = r~value
  r~skipSpace
  if r~pos <= text~length then raise syntax 93.900 array("JSON: trailing data at" r~pos)
  return v

/* ---------------- canonical writer ---------------- */
::method canonical class
  /* keys sorted (code-unit order of their UTF-16 form, which for the ASCII keys used is byte order) */
  use strict arg v
  if v == .nil then return "null"
  if v~isA(.CmTeachBool) then return v~text
  if v~isA(.CmTeachNum) then return self~wholeNumber(v~text)
  if v~isA(.Directory) then do
    keys = v~allIndexes~sort
    out = "{"
    sep = ""
    do k over keys
      out = out || sep || self~quote(k) || ":" || self~canonical(v[k])
      sep = ","
    end
    return out || "}"
  end
  if v~isA(.Array) then do
    out = "["
    sep = ""
    do e over v
      out = out || sep || self~canonical(e)
      sep = ","
    end
    return out || "]"
  end
  return self~quote(v~string)

::method wholeNumber class
  /* the Java client's Canon: a whole number is written as a long (3.0 and 1e2 as 3 and 100); a fraction
     is refused, as Canon refuses it, so such a body can never match a client digest */
  use strict arg t
  numeric digits 40
  if \datatype(t, "N") then raise syntax 93.900 array("JSON: not a number:" t)
  w = trunc(t)
  if w <> t then raise syntax 93.900 array("FRACTION_NOT_ALLOWED" t)
  if w~abs > 9223372036854775807 then raise syntax 93.900 array("JSON: number out of range:" t)
  return w

::method quote class
  /* UTF-8 string to a JSON string literal, escaped exactly as the Java client escapes */
  use strict arg s
  out = .MutableBuffer~new('"')
  i = 1
  n = s~length
  do while i <= n
    c = s~subchar(i)
    b = c~c2d
    select
      when c == '"' then do
        out~append('\"')
        i = i + 1
      end
      when c == '\' then do
        out~append('\\')
        i = i + 1
      end
      when b = 10 then do
        out~append('\n')
        i = i + 1
      end
      when b = 13 then do
        out~append('\r')
        i = i + 1
      end
      when b = 9 then do
        out~append('\t')
        i = i + 1
      end
      when b < 32 | b = 127 then do
        out~append('\u' || b~d2x(4)~lower)
        i = i + 1
      end
      when b < 128 then do
        out~append(c)
        i = i + 1
      end
      otherwise do
        parse value self~decodeUtf8(s, i) with cp used
        i = i + used
        if cp > 65535 then do
          v = cp - 65536
          hi = 55296 + v % 1024
          lo = 56320 + v // 1024
          out~append('\u' || hi~d2x(4)~lower || '\u' || lo~d2x(4)~lower)
        end
        else out~append('\u' || cp~d2x(4)~lower)
      end
    end
  end
  out~append('"')
  return out~string

::method decodeUtf8 class
  /* code point and bytes used at position i; a malformed byte stands for itself (U+FFFD) */
  use strict arg s, i
  b0 = s~subchar(i)~c2d
  select
    when b0 >= 240 then do
      need = 3
      cp = b0 - 240
    end
    when b0 >= 224 then do
      need = 2
      cp = b0 - 224
    end
    when b0 >= 192 then do
      need = 1
      cp = b0 - 192
    end
    otherwise return 65533 1
  end
  if i + need > s~length then return 65533 1
  do k = 1 to need
    bk = s~subchar(i + k)~c2d
    if bk < 128 | bk >= 192 then return 65533 1
    cp = cp * 64 + (bk - 128)
  end
  return cp (need + 1)

::method encodeUtf8 class
  use strict arg cp
  if cp < 128 then return cp~d2c
  if cp < 2048 then return (192 + cp % 64)~d2c || (128 + cp // 64)~d2c
  if cp < 65536 then return (224 + cp % 4096)~d2c || (128 + (cp % 64) // 64)~d2c || (128 + cp // 64)~d2c
  return (240 + cp % 262144)~d2c || (128 + (cp % 4096) // 64)~d2c || (128 + (cp % 64) // 64)~d2c || (128 + cp // 64)~d2c

::method sha256 class
  /* SHA-256 of the canonical form, lower-case hex, through the estate crypto (Foreign Runtime) */
  use strict arg v
  return .SHA256~new(self~canonical(v))~digest~lower

::method pretty class
  /* readable JSON for files people read (the plugin manifest): keys in the order given by .Directory~allIndexes
     sorted, two-space indent; same escapes as canonical */
  use strict arg v, ind = ""
  nl = "0a"x
  if v == .nil then return "null"
  if v~isA(.CmTeachBool) then return v~text
  if v~isA(.CmTeachNum) then return self~wholeNumber(v~text)
  if v~isA(.Directory) then do
    if v~items = 0 then return "{}"
    out = "{"
    sep = ""
    do k over v~allIndexes~sort
      out = out || sep || nl || ind || "  " || self~quote(k) || ": " || self~pretty(v[k], ind || "  ")
      sep = ","
    end
    return out || nl || ind || "}"
  end
  if v~isA(.Array) then do
    if v~items = 0 then return "[]"
    out = "["
    sep = ""
    do e over v
      out = out || sep || nl || ind || "  " || self~pretty(e, ind || "  ")
      sep = ","
    end
    return out || nl || ind || "]"
  end
  return self~quote(v~string)

::method get class
  /* a value from an object by key, or the default */
  use strict arg obj, key, default = ""
  if obj == .nil then return default
  if \obj~isA(.Directory) then return default
  if \obj~hasIndex(key) then return default
  v = obj[key]
  if v == .nil then return default
  return v

::method text class
  /* any scalar as plain text: strings as they are, numbers and booleans by their JSON text */
  use strict arg v
  if v == .nil then return ""
  if v~isA(.CmTeachNum) then return v~text
  if v~isA(.CmTeachBool) then return v~text
  return v~string

::method write class
  /* plain (not canonical) JSON for answers: keys in sorted order too, so answers are stable */
  use strict arg v
  return self~canonical(v)

::method str class
  /* a .Directory built from name/value pairs; numbers given as .CmTeachNum, strings as strings */
  use arg ...
  d = .Directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

/* ------------------------------------------------------------------ */
::class CmTeachNum public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-19"
::attribute text get

::method init
  expose text
  use strict arg text

::method string
  expose text
  return text

/* ------------------------------------------------------------------ */
::class CmTeachBool public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-19"
::attribute value get

::method init
  expose value
  use strict arg value

::method text
  expose value
  if value then return "true"
  return "false"

::method string
  return self~text

/* ------------------------------------------------------------------ */
::class CmTeachJsonReader public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-19"
::attribute pos get

::method init
  expose s pos
  use strict arg s
  pos = 1

::method skipSpace
  expose s pos
  do while pos <= s~length
    c = s~subchar(pos)
    if c \== " " & c \== "09"x & c \== "0a"x & c \== "0d"x then leave
    pos = pos + 1
  end

::method value
  expose s pos
  self~skipSpace
  if pos > s~length then raise syntax 93.900 array("JSON: unexpected end")
  c = s~subchar(pos)
  if c == "{" then return self~object
  if c == "[" then return self~array
  if c == '"' then return self~string
  if s~substr(pos, 4) == "true" then do
    pos = pos + 4
    return .CmTeachJson~TRUE
  end
  if s~substr(pos, 5) == "false" then do
    pos = pos + 5
    return .CmTeachJson~FALSE
  end
  if s~substr(pos, 4) == "null" then do
    pos = pos + 4
    return .nil
  end
  return self~number

::method object
  expose s pos
  d = .Directory~new
  pos = pos + 1
  self~skipSpace
  if s~subchar(pos) == "}" then do
    pos = pos + 1
    return d
  end
  do forever
    self~skipSpace
    k = self~string
    self~skipSpace
    if s~subchar(pos) \== ":" then raise syntax 93.900 array("JSON: expected : at" pos)
    pos = pos + 1
    d[k] = self~value
    self~skipSpace
    c = s~subchar(pos)
    pos = pos + 1
    if c == "}" then return d
    if c \== "," then raise syntax 93.900 array("JSON: expected , or } at" (pos - 1))
  end

::method array
  expose s pos
  a = .Array~new
  pos = pos + 1
  self~skipSpace
  if s~subchar(pos) == "]" then do
    pos = pos + 1
    return a
  end
  do forever
    a~append(self~value)
    self~skipSpace
    c = s~subchar(pos)
    pos = pos + 1
    if c == "]" then return a
    if c \== "," then raise syntax 93.900 array("JSON: expected , or ] at" (pos - 1))
  end

::method string
  expose s pos
  if s~subchar(pos) \== '"' then raise syntax 93.900 array("JSON: expected a string at" pos)
  pos = pos + 1
  out = .MutableBuffer~new
  do forever
    if pos > s~length then raise syntax 93.900 array("JSON: unterminated string")
    c = s~subchar(pos)
    pos = pos + 1
    if c == '"' then leave
    if c \== '\' then do
      out~append(c)
      iterate
    end
    e = s~subchar(pos)
    pos = pos + 1
    select
      when e == "n" then out~append("0a"x)
      when e == "r" then out~append("0d"x)
      when e == "t" then out~append("09"x)
      when e == "b" then out~append("08"x)
      when e == "f" then out~append("0c"x)
      when e == "u" then do
        cp = s~substr(pos, 4)~x2d
        pos = pos + 4
        /* a high surrogate followed by \u low surrogate makes one code point */
        if cp >= 55296 & cp <= 56319 then do
          if s~substr(pos, 2) == "\u" then do
            lo = s~substr(pos + 2, 4)~x2d
            if lo >= 56320 & lo <= 57343 then do
              pos = pos + 6
              cp = 65536 + (cp - 55296) * 1024 + (lo - 56320)
            end
          end
        end
        out~append(.CmTeachJson~encodeUtf8(cp))
      end
      otherwise out~append(e)
    end
  end
  return out~string

::method number
  expose s pos
  start = pos
  do while pos <= s~length
    if verify(s~subchar(pos), "+-0123456789.eE") \= 0 then leave
    pos = pos + 1
  end
  if pos = start then raise syntax 93.900 array("JSON: bad value at" start)
  return .CmTeachNum~new(s~substr(start, pos - start))

::requires "crypto.cls"

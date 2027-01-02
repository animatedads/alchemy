/* JSJson.cls - reads JSON, and nothing but JSON.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026, lane cornerman-browser.
   It takes the place of two readers that gave a text to the JavaScript evaluator:
   one when it was no JSON, the other (Response.json) always. A page that reads a
   stranger's text with JSON.parse relies on it that the text is never run.      */
::class JSJsonReader public
::constant module_version "0.9-dev12"
::constant module_lastChanged "2026-12-27"
::constant DEEPEST 1000

::method read class
  /* interp, text -> a value of the script; a SyntaxError of the script otherwise */
  use strict arg interp, text
  reader = self~new(interp, text)
  value = reader~value(0)
  reader~ended
  return value

::method init
  expose interp s at n escape count white
  use strict arg interp, s
  n = s~length
  at = 1
  count = 0
  white = "20090a0d"x
  escape = s~pos("\")                       /* the next backslash, 0 when there is none: looked for once */

/* JSON.parse(text, reviver): every value goes through the function, the inner ones first */
::method revive class
  use strict arg interp, holder, key, fn
  v = holder~jsGet(key)
  if v~isA(.JSObject) then do
    do k over v~jsKeys
      new = self~revive(interp, v, k, fn)
      if new~isA(.JSUndefined) then v~jsDelete(k)
      else v~jsSet(k, new)
    end
  end
  return interp~callFunction(fn, holder, .array~of(.JSString~new(key), v))

::method wrong private
  expose interp at n s
  use strict arg what
  if at > n then where = "at the end of the text"
  else where = "at position" at - 1
  interp~throwError("SyntaxError", "JSON.parse:" what where)

::method skip private
  expose s at n white
  at = s~verify(white, , at)
  if at = 0 then at = n + 1

::method ended
  expose at n
  self~skip
  if at <= n then self~wrong("unexpected text")

::method value
  expose interp s at n count
  use strict arg depth
  if depth > self~DEEPEST then self~wrong("too deep")
  count = count + 1
  if count // 8 = 0 then interp~securityLoopTick("JSON.parse")   /* the script's time counts here too */
  self~skip
  c = s~substr(at, 1)
  select
    when c == '"' then return .JSString~new(self~text)
    when c == "{" then do
      obj = interp~makeObject
      at = at + 1
      self~skip
      if s~substr(at, 1) == "}" then do
        at = at + 1
        return obj
      end
      do forever
        self~skip
        if s~substr(at, 1) \== '"' then self~wrong("a name in quotes is expected")
        key = self~text
        self~skip
        if s~substr(at, 1) \== ":" then self~wrong("a colon is expected")
        at = at + 1
        /* a name __proto__ is a property here and changes no prototype */
        if key == "__proto__" then obj~defineData(key, self~value(depth + 1), 1, 1, 1)
        else obj~jsSet(key, self~value(depth + 1))
        self~skip
        c = s~substr(at, 1)
        at = at + 1
        if c == "}" then return obj
        if c \== "," then do
          at = at - 1
          self~wrong("a comma or } is expected")
        end
      end
    end
    when c == "[" then do
      elems = .array~new
      at = at + 1
      self~skip
      if s~substr(at, 1) == "]" then do
        at = at + 1
        return interp~makeArray(elems)
      end
      do forever
        elems~append(self~value(depth + 1))
        self~skip
        c = s~substr(at, 1)
        at = at + 1
        if c == "]" then return interp~makeArray(elems)
        if c \== "," then do
          at = at - 1
          self~wrong("a comma or ] is expected")
        end
      end
    end
    when c == "t" & s~match(at, "true") then do
      at = at + 4
      return .JSBoolean~true
    end
    when c == "f" & s~match(at, "false") then do
      at = at + 5
      return .JSBoolean~false
    end
    when c == "n" & s~match(at, "null") then do
      at = at + 4
      return .JSNull~instance
    end
    when "-0123456789"~pos(c) > 0 then return self~number
    otherwise self~wrong("unexpected text")
  end

::method number private
  expose s at n
  e = s~verify("-+0123456789.eE", , at)
  if e = 0 then e = n + 1
  t = s~substr(at, e - at)
  /* -?(0|[1-9][0-9]*)(.[0-9]+)?([eE][+-]?[0-9]+)? */
  parse value t~translate("E", "e") with whole "E" power
  good = 1
  if t~caselessPos("e") > 0 then do
    if power~left(1) == "+" | power~left(1) == "-" then power = power~substr(2)
    good = power~datatype("W") & power~verify("0123456789") = 0
  end
  if whole~left(1) == "-" then whole = whole~substr(2)
  parse var whole int "." part
  if whole~pos(".") > 0 then good = good & part \== "" & part~verify("0123456789") = 0
  good = good & int \== "" & int~verify("0123456789") = 0
  if int~length > 1 & int~left(1) == "0" then good = 0
  if \good then self~wrong("bad number")
  at = e
  numeric digits 17
  return .JSNumber~new(t / 1)                /* + 0 would leave 1.50 */

::method text private
  /* the string that begins at at */
  expose s at n escape
  from = at + 1
  q = s~pos('"', from)
  if q = 0 then do
    at = n + 1
    self~wrong("a string has no end")
  end
  if escape > 0 & escape < from then escape = s~pos("\", from)
  if escape = 0 | escape > q then do
    out = s~substr(from, q - from)
    if out~verify(.String~cntrl~left(32), "M") > 0 then self~wrong("a control character in a string")
    at = q + 1
    return out
  end
  out = .MutableBuffer~new
  do forever
    q = s~pos('"', from)
    if q = 0 then do
      at = n + 1
      self~wrong("a string has no end")
    end
    if escape > 0 & escape < from then escape = s~pos("\", from)
    if escape = 0 | escape > q then leave
    out~append(s~substr(from, escape - from))
    c = s~substr(escape + 1, 1)
    from = escape + 2
    k = '"\/bfnrt'~pos(c)
    if k > 0 & c \== "" then out~append('225c2f080c0a0d09'x~subchar(k))
    else if c == "u" then do
      cp = self~hex4(from)
      from = from + 4
      if cp >= 55296 & cp <= 56319 & s~substr(from, 2) == "\u" then do
        low = self~hex4(from + 2)
        if low >= 56320 & low <= 57343 then do
          cp = 65536 + (cp - 55296) * 1024 + low - 56320
          from = from + 6
        end
      end
      out~append(self~utf8(cp))
    end
    else do
      at = escape
      self~wrong("bad escape")
    end
  end
  out~append(s~substr(from, q - from))
  at = q + 1
  return out~string

::method utf8 private
  use strict arg cp
  if cp < 128 then return cp~d2c
  if cp < 2048 then return (192 + cp % 64)~d2c || (128 + cp // 64)~d2c
  if cp < 65536 then return (224 + cp % 4096)~d2c || (128 + (cp % 64) // 64)~d2c || (128 + cp // 64)~d2c
  return (240 + cp % 262144)~d2c || (128 + (cp % 4096) // 64)~d2c || (128 + (cp % 64) // 64)~d2c || (128 + cp // 64)~d2c

::method hex4 private
  expose s at
  use strict arg from
  h = s~substr(from, 4)
  if h~verify("0123456789abcdefABCDEF") > 0 then do
    at = from
    self~wrong("bad \u escape")
  end
  return h~x2d

::requires "JSObject.cls"

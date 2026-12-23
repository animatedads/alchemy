/* RulesSay.cls -- answers as data and as JSON text. In an answer a plain
 *  string is text; a number is a RulesNumber and true or false is a
 *  JSONBoolean, so "18" and 18 never change places on the way out.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesFields.cls"

::class RulesNumber public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-23"
::attribute value get
::method init
  expose value
  use strict arg value
  value = value / 1
::method string
  expose value
  return value
::method makeString
  expose value
  return value

::class RulesSay public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-23"
::method num class
  use strict arg v
  return .RulesNumber~new(v)
::method bool class
  use strict arg v
  if v then return .JSONBoolean~true
  return .JSONBoolean~false
/* a value of a field in our normal form, as an answer carries it */
::method value class
  use strict arg f, v
  if v == .nil then return .nil
  if v~isA(.Array) then do; a = .array~new; do x over v; if x~isA(.Array) then a~append(x); else a~append(self~value(f, x)); end; return a; end
  select
    when f~type == "NUMBER" then return self~num(v)
    when f~type == "BOOLEAN" then return self~bool(v == "true")
    when f~type == "DATE" then return .RulesField~pretty("DATE", v)
    otherwise return v~string
  end

/* parsed JSON to our values: text is text, a number is a RulesNumber */
::method typed class
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do i = 1 to v~items; if v[i] == .nil then a[i] = .nil; else a[i] = self~typed(v[i]); end; return a; end
  if v~isA(.JSONBoolean) then return v
  if v~class == .String then if v~datatype("N") then return self~num(v)
  return v~string
/* JSON text to our values, or .nil when it is not JSON */
::method read class
  use strict arg text
  signal on syntax name bad
  return self~typed(.json~new~fromJson(text))
bad:
  return .nil
/* a value of an answer back to what a field reads */
::method raw class
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.RulesNumber) then return v~value
  if v~isA(.JSONBoolean) | v~isA(.Array) | v~isA(.Directory) then return v
  return .JsonString~new(v~string)

/* JSON text with the names in order, so the same answer is the same text */
::method json class
  use strict arg v
  if v == .nil then return "null"
  if v~isA(.Directory) then do
    a = .array~new
    do k over v~allIndexes~sort; a~append(self~quoted(k) || ":" || self~json(v[k])); end
    return "{" || a~makeString("L", ",") || "}"
  end
  if v~isA(.Array) then do; a = .array~new; do x over v; a~append(self~json(x)); end; return "[" || a~makeString("L", ",") || "]"; end
  if v~isA(.JSONBoolean) then do; if v~value then return "true"; return "false"; end
  if v~isA(.RulesNumber) then do; s = v~string~changeStr("E+", "E"); return s; end
  return self~quoted(v~string)
::method quoted class
  use strict arg s
  if s~verify('"\' || xrange("00"x, "1F"x), "match") = 0 then return '"' || s || '"'
  out = .MutableBuffer~new('"')
  do i = 1 to s~length
    c = s~subchar(i)
    select
      when c == '"' | c == "\" then out~append("\", c)
      when c == "0A"x then out~append("\n")
      when c == "0D"x then out~append("\r")
      when c == "09"x then out~append("\t")
      when c < "20"x & c~c2d < 32 then out~append("\u00", c~c2x)
      otherwise out~append(c)
    end
  end
  return out~append('"')~string

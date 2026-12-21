/* SchemaCheck.cls -- the part of JSON Schema 2020-12 that Teach's manifest uses, for tests (TP03).
 * The core validates arguments for real (PM03); this checks that Teach's schemas say what Teach answers.
 * Keywords: $ref (#/$defs/...), type, const, enum, pattern (the three forms Teach uses; any other is an error),
 * minLength, maxLength, minimum, minItems, maxItems, properties, required, additionalProperties false, items, anyOf.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026.                                           */
::options digits 20

::class SchemaCheck public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-21"

::method errors class
  use strict arg value, schema, root = (schema), path = "$"
  out = .Array~new
  self~walk(value, schema, root, path, out)
  return out

::method walk class
  use strict arg v, s, root, path, out
  if s~hasIndex("$ref") then do
    ref = s["$ref"]
    if ref~left(8) \== "#/$defs/" then do
      out~append(path ": unsupported $ref" ref)
      return
    end
    name = ref~substr(9)
    defs = .CmTeachJson~get(root, "$defs", .nil)
    if defs == .nil then do
      out~append(path ": no $defs for" ref)
      return
    end
    self~walk(v, defs[name], root, path, out)
    return
  end
  if s~hasIndex("anyOf") then do
    ok = .false
    do alt over s["anyOf"]
      if self~errors(v, alt, root, path)~items = 0 then ok = .true
    end
    if \ok then out~append(path ": matches none of anyOf")
  end
  if s~hasIndex("type") then do
    types = s["type"]
    if \types~isA(.Array) then types = .array~of(types)
    ok = .false
    do t over types
      if self~isType(v, t) then ok = .true
    end
    if \ok then do
      out~append(path ": not" types~makeString("L", "|"))
      return
    end
  end
  if s~hasIndex("const") then if .CmTeachJson~text(v) \== .CmTeachJson~text(s["const"]) then out~append(path ": not" .CmTeachJson~text(s["const"]))
  if s~hasIndex("enum") then do
    ok = .false
    do e over s["enum"]
      if .CmTeachJson~text(v) == .CmTeachJson~text(e) then ok = .true
    end
    if \ok then out~append(path ": not in enum")
  end
  if self~isType(v, "string") then do
    if s~hasIndex("minLength") then if v~length < s["minLength"]~text then out~append(path ": shorter than" s["minLength"]~text)
    if s~hasIndex("maxLength") then if v~length > s["maxLength"]~text then out~append(path ": longer than" s["maxLength"]~text)
    if s~hasIndex("pattern") then do
      r = self~pattern(v, s["pattern"])
      if r \== "" then out~append(path ":" r)
    end
  end
  if v~isA(.CmTeachNum) & s~hasIndex("minimum") then if v~text < s["minimum"]~text then out~append(path ": below minimum")
  if v~isA(.Array) then do
    if s~hasIndex("minItems") then if v~items < s["minItems"]~text then out~append(path ": fewer than" s["minItems"]~text "items")
    if s~hasIndex("maxItems") then if v~items > s["maxItems"]~text then out~append(path ": more than" s["maxItems"]~text "items")
    if s~hasIndex("items") then do i = 1 to v~items
      self~walk(v[i], s["items"], root, path"["i"]", out)
    end
  end
  if v~isA(.Directory) then do
    props = .CmTeachJson~get(s, "properties", .Directory~new)
    if s~hasIndex("required") then do r over s["required"]
      if \v~hasIndex(r) then out~append(path ": missing" r)
    end
    do k over v~allIndexes~sort
      if props~hasIndex(k) then self~walk(v[k], props[k], root, path"."k, out)
      else if s~hasIndex("additionalProperties") then if \s["additionalProperties"]~value then out~append(path ": unexpected property" k)
    end
  end

::method isType class
  use strict arg v, t
  select
    when t == "null" then return v == .nil
    when t == "boolean" then return v~isA(.CmTeachBool)
    when t == "integer" then do
      if \v~isA(.CmTeachNum) then return .false
      return datatype(v~text, "W")
    end
    when t == "number" then return v~isA(.CmTeachNum)
    when t == "object" then return v~isA(.Directory)
    when t == "array" then return v~isA(.Array)
    when t == "string" then return v \== .nil & \v~isA(.Directory) & \v~isA(.Array) & \v~isA(.CmTeachNum) & \v~isA(.CmTeachBool)
    otherwise return .false
  end

::method pattern class
  /* "" when it matches; the forms Teach uses: ^https?:// and ^[class]{n} or {m,n} anchored at both ends */
  use strict arg v, p
  if p == "^https?://" then do
    if v~left(7) == "http://" | v~left(8) == "https://" then return ""
    return "does not start with http:// or https://"
  end
  if p~left(2) == "^[" & p~right(2) == "}$" then do
    parse var p "^[" cls "]{" range "}$"
    parse var range lo "," hi
    if hi == "" & range~pos(",") = 0 then hi = lo
    allowed = ""
    i = 1
    do while i <= cls~length
      c = cls~subchar(i)
      if i + 2 <= cls~length & cls~subchar(i + 1) == "-" then do
        do k = c~c2d to cls~subchar(i + 2)~c2d
          allowed = allowed || k~d2c
        end
        i = i + 3
      end
      else do
        allowed = allowed || c
        i = i + 1
      end
    end
    if v~length < lo | v~length > hi then return "length" v~length "outside" lo"-"hi
    if v~verify(allowed) > 0 then return "character outside [" || cls || "]"
    return ""
  end
  return "pattern form not supported by the test checker:" p

::requires "CmTeachJson.cls"

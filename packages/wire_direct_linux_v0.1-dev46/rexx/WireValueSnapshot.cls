/* Deep-copy Wire data without interpreting workspace semantics, coercing
 * strings to numbers, or serialising live capability objects. */
::class WireValueSnapshot public
::method copyValue class
  use strict arg value, depth = 0
  if depth > 64 then raise syntax 88.900 array("WIRE_DATA_NESTING_LIMIT")
  if value == .nil then return .nil
  if value~isA(.String) then return value
  if value~isA(.JsonBoolean) then return value
  if value~isA(.MapCollection) then do
    copied = .table~new
    do key over value~allIndexes
      if \key~isA(.String) then raise syntax 88.900 array("WIRE_DATA_KEY_REQUIRED")
      copied[key] = self~copyValue(value[key], depth + 1)
    end
    return copied
  end
  if value~isA(.Array) then do
    copied = .array~new
    do item over value
      copied~append(self~copyValue(item, depth + 1))
    end
    return copied
  end
  raise syntax 88.900 array("WIRE_DATA_ONLY")
::method same class
  use strict arg a, b
  if a == .nil | b == .nil then return a == b
  if a~isA(.MapCollection) then do
    if \b~isA(.MapCollection) then return .false
    if a~items \= b~items then return .false
    do key over a~allIndexes
      if \b~hasIndex(key) then return .false
      if \self~same(a[key], b[key]) then return .false
    end
    return .true
  end
  if a~isA(.Array) then do
    if \b~isA(.Array) then return .false
    if a~items \= b~items then return .false
    do i = 1 to a~items
      if \self~same(a[i], b[i]) then return .false
    end
    return .true
  end
  if a~isA(.JsonBoolean) then do
    if \b~isA(.JsonBoolean) then return .false
    return a~value == b~value
  end
  if \a~isA(.String) | \b~isA(.String) then return .false
  return a == b
::requires "json.cls"

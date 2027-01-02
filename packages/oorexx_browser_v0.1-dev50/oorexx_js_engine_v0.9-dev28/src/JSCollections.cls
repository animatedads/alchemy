/* Rexxmas - Map/Set/WeakMap/WeakSet and Date, entirely in ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).

   Integration contract (parent wires this in):
     .JSCollections~install(interp)          -- once, after JSBuiltins
     .JSCollections~callNative(id, interp, thisVal, args, isNew, func)
       for native ids starting "Map", "Set", "WeakMap", "WeakSet",
       "Date" (exact ids are listed in callNative's select).
   If interp has addProto(name, proto) the prototypes are registered
   there; otherwise they are kept in a class variable and on each
   constructor as hidden [[CollectionProto]], which is also how the
   constructors find their prototype, so several engines in one
   process each construct instances of their own prototype.

   Storage: entries live in a hidden slot as a Rexx array of Rexx
   directories {key, value, deleted} (for Set/WeakSet the key and
   value are the same JS value).
   Deletion is a tombstone, as in the spec's entry list, so order
   and in-progress forEach behave sensibly; ooRexx .array~remove
   leaves a sparse hole instead of shifting, which is why entries
   are never physically removed. A hidden [[Brand]] JSString
   ("Map"/"Set"/"WeakMap"/"WeakSet"/"Date") is the brand check.

   Known deviations, by design:
   - Date is UTC-only: local getters/setters are aliases of the UTC
     ones, getTimezoneOffset() is 0, a zone-less ISO date-time is
     read as UTC, and toString() always says GMT+0000.
   - WeakMap/WeakSet hold strong references (ooRexx has no weak
     reference to build on), so entries are never GC-collected, and
     symbol keys are rejected: object keys only.
   - Date.parse / new Date(string) accept the ISO subset documented
     at parseISO; other formats ("01/02/2020", "Jan 1 2020") are NaN.
   - A constructor called without new throws, except when thisVal is
     an uninitialised object whose prototype chain contains the
     collection prototype: that is the engine's class-super() call
     shape (class MyMap extends Map), so the instance is initialised
     in place. Map.call(someMapLike) therefore initialises instead
     of throwing; plain Map() still throws. */

/* Publish the class in .environment: package classes are not
   there, and JSBuiltins.cls (which routes Map/Set/WeakMap/WeakSet/
   Date native ids here and calls install) does not ::require this
   file, so .JSCollections would not resolve inside it. Same
   precedent as REXXMAS.DISPATCH in JSObject.cls. */
.environment["JSCOLLECTIONS"] = .JSCollections

::class JSCollections public
::constant module_version "0.9-dev28"
::constant module_lastChanged "2027-01-02"

/* ---- installation ---- */

::method install class unguarded
  expose installedProtos installedFor
  use strict arg interp
  installedProtos = .directory~new
  installedFor = interp
  .JSCollections~installMap(interp)
  .JSCollections~installSet(interp)
  .JSCollections~installWeak(interp, "WeakMap")
  .JSCollections~installWeak(interp, "WeakSet")
  .JSCollections~installDate(interp)
  return interp

/* Create proto + ctor, register, declare the global. Returns proto.
   The caller then defines the prototype methods. */
::method forgetEngine class unguarded
  expose installedProtos installedFor
  use strict arg interp
  if \var("installedFor") then return
  if installedFor~identityHash \== interp~identityHash then return
  drop installedProtos installedFor
::method installShell class unguarded
  expose installedProtos
  use strict arg interp, name, arity
  proto = .JSObject~new(interp~proto("Object"), name)
  installedProtos[name] = proto
  if interp~hasMethod("ADDPROTO") then dummy = interp~addProto(name, proto)
  /* a Date has no toStringTag: what toString says of it is its class */
  if name \== "Date" then dummy = proto~defineData(.JSSymbol~wellKnown("toStringTag"), ,
    .JSString~new(name), 0, 0, 1)
  ctor = interp~makeNative(name, name, arity, 1)
  ctor~defineHidden("[[CollectionProto]]", proto)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  interp~declareGlobal(name, ctor)
  return proto

::method ctorOf class unguarded
  use strict arg proto
  return proto~jsGetOwn("constructor")

::method installMap class unguarded
  use strict arg interp
  proto = .JSCollections~installShell(interp, "Map", 0)
  .JSBuiltins~defMethod(interp, proto, "get", "Map.prototype.get", 1)
  .JSBuiltins~defMethod(interp, proto, "set", "Map.prototype.set", 2)
  .JSBuiltins~defMethod(interp, proto, "has", "Map.prototype.has", 1)
  .JSBuiltins~defMethod(interp, proto, "delete", "Map.prototype.delete", 1)
  .JSBuiltins~defMethod(interp, proto, "clear", "Map.prototype.clear", 0)
  .JSBuiltins~defMethod(interp, proto, "forEach", "Map.prototype.forEach", 1)
  .JSBuiltins~defMethod(interp, proto, "keys", "Map.prototype.keys", 0)
  .JSBuiltins~defMethod(interp, proto, "values", "Map.prototype.values", 0)
  /* entries and Symbol.iterator are the same function, per spec */
  entriesFn = interp~makeNative("entries", "Map.prototype.entries", 0)
  proto~defineHidden("entries", entriesFn)
  dummy = proto~defineData(.JSSymbol~wellKnown("iterator"), entriesFn, 1, 0, 1)
  sizeGetter = interp~makeNative("get size", "Map.prototype.size", 0)
  dummy = proto~defineAccessor("size", sizeGetter, .nil, 0, 1)
  return proto

::method installSet class unguarded
  use strict arg interp
  proto = .JSCollections~installShell(interp, "Set", 0)
  .JSBuiltins~defMethod(interp, proto, "add", "Set.prototype.add", 1)
  .JSBuiltins~defMethod(interp, proto, "has", "Set.prototype.has", 1)
  .JSBuiltins~defMethod(interp, proto, "delete", "Set.prototype.delete", 1)
  .JSBuiltins~defMethod(interp, proto, "clear", "Set.prototype.clear", 0)
  .JSBuiltins~defMethod(interp, proto, "forEach", "Set.prototype.forEach", 1)
  .JSBuiltins~defMethod(interp, proto, "entries", "Set.prototype.entries", 0)
  /* values, keys and Symbol.iterator are the same function */
  valuesFn = interp~makeNative("values", "Set.prototype.values", 0)
  proto~defineHidden("values", valuesFn)
  proto~defineHidden("keys", valuesFn)
  dummy = proto~defineData(.JSSymbol~wellKnown("iterator"), valuesFn, 1, 0, 1)
  sizeGetter = interp~makeNative("get size", "Set.prototype.size", 0)
  dummy = proto~defineAccessor("size", sizeGetter, .nil, 0, 1)
  return proto

::method installWeak class unguarded
  use strict arg interp, name
  proto = .JSCollections~installShell(interp, name, 0)
  if name == "WeakMap" then do
    .JSBuiltins~defMethod(interp, proto, "get", "WeakMap.prototype.get", 1)
    .JSBuiltins~defMethod(interp, proto, "set", "WeakMap.prototype.set", 2)
    .JSBuiltins~defMethod(interp, proto, "has", "WeakMap.prototype.has", 1)
    .JSBuiltins~defMethod(interp, proto, "delete", "WeakMap.prototype.delete", 1)
  end
  else do
    .JSBuiltins~defMethod(interp, proto, "add", "WeakSet.prototype.add", 1)
    .JSBuiltins~defMethod(interp, proto, "has", "WeakSet.prototype.has", 1)
    .JSBuiltins~defMethod(interp, proto, "delete", "WeakSet.prototype.delete", 1)
  end
  /* no size, no iteration: deliberately not defined */
  return proto

::method installDate class unguarded
  use strict arg interp
  proto = .JSCollections~installShell(interp, "Date", 7)
  ctor = .JSCollections~ctorOf(proto)
  .JSBuiltins~defMethod(interp, ctor, "now", "Date.now", 0)
  .JSBuiltins~defMethod(interp, ctor, "parse", "Date.parse", 1)
  .JSBuiltins~defMethod(interp, ctor, "UTC", "Date.UTC", 7)
  names = "getTime valueOf toISOString toJSON toString toDateString " ,
    "toTimeString toUTCString getTimezoneOffset setTime"
  do nm over names~makeArray(" ")
    arity = 0
    if nm == "setTime" then arity = 1
    .JSBuiltins~defMethod(interp, proto, nm, "Date.prototype."nm, arity)
  end
  /* UTC getters and their local aliases (UTC-only Date) */
  fields = "FullYear Month Date Day Hours Minutes Seconds Milliseconds"
  do f over fields~makeArray(" ")
    .JSBuiltins~defMethod(interp, proto, "getUTC"f, "Date.prototype.getUTC"f, 0)
    .JSBuiltins~defMethod(interp, proto, "get"f, "Date.prototype.get"f, 0)
  end
  /* setters: Day has no setter, the rest mirror the getters */
  setFields = "FullYear Month Date Hours Minutes Seconds Milliseconds"
  do f over setFields~makeArray(" ")
    .JSBuiltins~defMethod(interp, proto, "setUTC"f, "Date.prototype.setUTC"f, 1)
    .JSBuiltins~defMethod(interp, proto, "set"f, "Date.prototype.set"f, 1)
  end
  toPrim = interp~makeNative("[Symbol.toPrimitive]", ,
    "Date.prototype.toPrimitive", 1)
  dummy = proto~defineData(.JSSymbol~wellKnown("toPrimitive"), toPrim, 0, 0, 1)
  return proto

/* ---- shared helpers ---- */

/* Prototype for a new instance: the constructor's own hidden slot
   first (correct per engine), then interp's registry, then the
   class variable, then Object. */
::method protoFor class unguarded
  expose installedProtos
  use strict arg interp, func, name
  if func~isObject then do
    p = func~jsGetOwn("[[CollectionProto]]")
    if p~identityHash \== .nil~identityHash then do
      if p~isObject then return p
    end
  end
  p = interp~proto(name)
  if p~identityHash \== .nil~identityHash then do
    if p~isObject then return p
  end
  if var("installedProtos") then do
    p = installedProtos[name]
    if p~identityHash \== .nil~identityHash then return p
  end
  return interp~proto("Object")

::method slotFor class unguarded
  use strict arg brand
  if brand == "Map" then return "[[MapEntries]]"
  if brand == "Set" then return "[[SetEntries]]"
  if brand == "WeakMap" then return "[[WeakMapEntries]]"
  if brand == "WeakSet" then return "[[WeakSetEntries]]"
  return "[[DateValue]]"

/* Brand check. Returns the hidden slot content, or throws TypeError
   naming the method, e.g. "Map.prototype.get called on incompatible
   receiver". */
::method requireBrand class unguarded
  use strict arg interp, thisVal, brand, label
  if thisVal~isObject then do
    brandVal = thisVal~jsGetOwn("[[Brand]]")
    if brandVal~identityHash \== .nil~identityHash then do
      if brandVal~isA(.JSString) then do
        if brandVal~value == brand then do
          slotVal = thisVal~jsGetOwn(.JSCollections~slotFor(brand))
          if slotVal~identityHash \== .nil~identityHash then return slotVal
        end
      end
    end
  end
  interp~throwTypeError(label" called on incompatible receiver")

::method hasBrand class unguarded
  use strict arg thisVal, brand
  if \thisVal~isObject then return 0
  brandVal = thisVal~jsGetOwn("[[Brand]]")
  if brandVal~identityHash == .nil~identityHash then return 0
  if \brandVal~isA(.JSString) then return 0
  return brandVal~value == brand

/* Is thisVal an uninitialised object inheriting from proto? That is
   the class-super() shape; see the header note. */
::method isSubclassInstance class unguarded
  use strict arg thisVal, proto
  if \thisVal~isObject then return 0
  if thisVal~jsGetOwn("[[Brand]]")~identityHash \== .nil~identityHash then return 0
  cur = thisVal~getProto
  do while cur~isObject
    if cur~identityHash == proto~identityHash then return 1
    cur = cur~getProto
  end
  return 0

/* SameValueZero: strict equality, except NaN equals NaN.
   -0/+0 are already strictly equal in JSConvert. */
::method sameValueZero class unguarded
  use strict arg a, b
  if a~isA(.JSNumber) then do
    if b~isA(.JSNumber) then do
      if a~value = "NaN" then return b~value = "NaN"
    end
  end
  return .JSConvert~strictEqual(a, b)

/* -0 is stored as +0, per spec, for Map keys and Set values. */
::method normalizeZero class unguarded
  use strict arg v
  if v~isA(.JSNumber) then do
    if v~isNegZero then return .JSNumber~new(0)
  end
  return v

::method newEntry class unguarded
  use strict arg key, val
  entry = .directory~new
  entry["key"] = key
  entry["value"] = val
  entry["deleted"] = 0
  return entry

/* Index (1-based) of the live entry with this key, or 0.
   For Set/WeakSet the stored "key" is the value itself. */
::method findEntry class unguarded
  use strict arg entries, key
  if entries~isA(.JSEntryList) then do
    i = entries~placeOf(key)
    if i = 0 then return 0
    /* the table is trusted only as far as the key at that place is the one asked for */
    if .JSCollections~sameValueZero(entries[i]["key"], key) then return i
  end
  do i = 1 to entries~items
    entry = entries[i]
    if \entry["deleted"] then do
      if .JSCollections~sameValueZero(entry["key"], key) then return i
    end
  end
  return 0

::method liveCount class unguarded
  use strict arg entries
  if entries~isA(.JSEntryList) then return entries~liveItems
  n = 0
  do i = 1 to entries~items
    if \entries[i]["deleted"] then n = n + 1
  end
  return n

/* Map/WeakMap set on a raw entry list. Returns the entry index. */
::method entriesSet class unguarded
  use strict arg entries, key, val
  key = .JSCollections~normalizeZero(key)
  idx = .JSCollections~findEntry(entries, key)
  if idx > 0 then do
    entries[idx]["value"] = val
    return idx
  end
  entries~append(.JSCollections~newEntry(key, val))
  return entries~items

/* Set/WeakSet add on a raw entry list. Returns 1 if newly added. */
::method entriesAdd class unguarded
  use strict arg entries, val
  val = .JSCollections~normalizeZero(val)
  if .JSCollections~findEntry(entries, val) > 0 then return 0
  entries~append(.JSCollections~newEntry(val, val))
  return 1

::method entriesDelete class unguarded
  use strict arg entries, key
  idx = .JSCollections~findEntry(entries, key)
  if idx = 0 then return 0
  entries[idx]["deleted"] = 1
  if entries~isA(.JSEntryList) then entries~gone(entries[idx]["key"])
  entries[idx]["key"] = .JSUndefined~instance
  entries[idx]["value"] = .JSUndefined~instance
  return 1

::method entriesClear class unguarded
  use strict arg entries
  do i = 1 to entries~items
    entries[i]["deleted"] = 1
    entries[i]["key"] = .JSUndefined~instance
    entries[i]["value"] = .JSUndefined~instance
  end
  if entries~isA(.JSEntryList) then entries~allGone
  return entries

/* Fresh branded instance object (or initialise a subclass instance
   passed as existing). */
::method makeInstance class unguarded
  use strict arg interp, func, brand, existing = .nil
  if existing~identityHash \== .nil~identityHash then obj = existing
  else obj = .JSObject~new(.JSCollections~protoFor(interp, func, brand), brand)
  obj~defineHidden("[[Brand]]", .JSString~new(brand))
  if brand == "Date" then do
    obj~setJsClass("Date")
    obj~defineHidden("[[DateValue]]", .JSNumber~new("NaN"))
  end
  else obj~defineHidden(.JSCollections~slotFor(brand), .JSEntryList~new)
  return obj

/* Constructor prologue shared by Map/Set/WeakMap/WeakSet: enforce
   new (with the subclass-instance exception), make the object.
   Returns the object; the caller fills it from the iterable arg. */
::method constructCollection class unguarded
  use strict arg interp, thisVal, isNew, func, brand
  if isNew then return .JSCollections~makeInstance(interp, func, brand)
  proto = .JSCollections~protoFor(interp, func, brand)
  if .JSCollections~isSubclassInstance(thisVal, proto) then do
    return .JSCollections~makeInstance(interp, func, brand, thisVal)
  end
  interp~throwTypeError("Constructor "brand" requires 'new'")

/* Fill a Map/WeakMap from the constructor iterable argument.
   Each entry must be an object; its [0]/[1] come from iterating it
   (arrays, and other iterables, both work that way). */
::method fillPairs class unguarded
  use strict arg interp, obj, brand, argVal
  if argVal~isA(.JSUndefined) then return obj
  if argVal~isA(.JSNull) then return obj
  entries = obj~jsGetOwn(.JSCollections~slotFor(brand))
  do entryVal over interp~iterableItems(argVal)
    if \entryVal~isObject then do
      interp~throwTypeError("Iterator value " ,
        .JSConvert~inspect(entryVal)" is not an entry object")
    end
    pair = interp~iterableItems(entryVal)
    k = .JSBuiltins~argAt(pair, 1)
    v = .JSBuiltins~argAt(pair, 2)
    if brand == "WeakMap" then do
      if \k~isObject then do
        interp~throwTypeError("Invalid value used as weak map key")
      end
    end
    dummy = .JSCollections~entriesSet(entries, k, v)
  end
  return obj

::method fillValues class unguarded
  use strict arg interp, obj, brand, argVal
  if argVal~isA(.JSUndefined) then return obj
  if argVal~isA(.JSNull) then return obj
  entries = obj~jsGetOwn(.JSCollections~slotFor(brand))
  do v over interp~iterableItems(argVal)
    if brand == "WeakSet" then do
      if \v~isObject then do
        interp~throwTypeError("Invalid value used in weak set")
      end
    end
    dummy = .JSCollections~entriesAdd(entries, v)
  end
  return obj

/* forEach over the live entry list. kind "Map": cb(value, key, map);
   kind "Set": cb(value, value, set). Entries added during the walk
   are visited; entries deleted before their turn are skipped. */
::method forEachEntries class unguarded
  use strict arg interp, thisVal, entries, kind, label, args
  cb = .JSBuiltins~argAt(args, 1)
  if \cb~isA(.JSFunction) then do
    interp~throwTypeError(label": callback is not a function")
  end
  cbThis = .JSBuiltins~argAt(args, 2)
  i = 1
  do while i <= entries~items
    entry = entries[i]
    if \entry["deleted"] then do
      if kind == "Map" then do
        cbArgs = .array~of(entry["value"], entry["key"], thisVal)
      end
      else cbArgs = .array~of(entry["value"], entry["value"], thisVal)
      dummy = interp~callFunction(cb, cbThis, cbArgs)
    end
    i = i + 1
  end
  return .JSUndefined~instance

/* The iterator of keys(), values() and entries(): it walks the list itself, so
   what is added before it ends is visited and what is deleted is not. Once
   past the end it stays ended. */
::method liveIterator class unguarded
  use strict arg interp, entries, kind, what
  iter = .JSBuiltins~makeIterator(interp, .array~new)
  iter~defineHidden("[[IterEntries]]", entries)
  iter~defineHidden("[[IterKind]]", .JSString~new(kind))
  iter~defineHidden("[[IterWhat]]", .JSString~new(what))
  return iter

/* the next value of a live iterator, .nil at the end */
::method liveNext class unguarded
  use strict arg interp, iter
  entries = iter~jsGetOwn("[[IterEntries]]")
  i = iter~jsGetOwn("[[IterIndex]]")~value
  if i < 0 then return .nil
  do while i < entries~items
    i = i + 1
    entry = entries[i]
    if entry["deleted"] then iterate
    iter~defineHidden("[[IterIndex]]", .JSNumber~new(i))
    what = iter~jsGetOwn("[[IterWhat]]")~value
    if what == "keys" then return entry["key"]
    if what == "values" then return entry["value"]
    key = entry["key"]
    if iter~jsGetOwn("[[IterKind]]")~value == "Set" then key = entry["value"]
    return interp~makeArray(.array~of(key, entry["value"]))
  end
  iter~defineHidden("[[IterIndex]]", .JSNumber~new(-1))
  return .nil

/* ---- Date calendar math (pure ooRexx, proleptic Gregorian) ----
   days-from-civil / civil-from-days after Howard Hinnant's
   algorithms. Day 0 is 1970-01-01. All values are Rexx numbers;
   epoch milliseconds need numeric digits 17. */

::method floorDiv class unguarded
  use strict arg a, b
  numeric digits 17
  q = trunc(a / b)
  if a - q * b < 0 then q = q - 1
  return q

::method daysFromCivil class unguarded
  use strict arg y, m, d
  numeric digits 17
  if m <= 2 then y = y - 1
  era = .JSCollections~floorDiv(y, 400)
  yoe = y - era * 400
  if m > 2 then mp = m - 3
  else mp = m + 9
  doy = trunc((153 * mp + 2) / 5) + d - 1
  doe = yoe * 365 + trunc(yoe / 4) - trunc(yoe / 100) + doy
  return era * 146097 + doe - 719468

/* Returns a directory {year, month, day} for a day count. */
::method civilFromDays class unguarded
  use strict arg z
  numeric digits 17
  z = z + 719468
  era = .JSCollections~floorDiv(z, 146097)
  doe = z - era * 146097
  yoe = trunc((doe - trunc(doe / 1460) + trunc(doe / 36524) ,
    - trunc(doe / 146096)) / 365)
  y = yoe + era * 400
  doy = doe - (365 * yoe + trunc(yoe / 4) - trunc(yoe / 100))
  mp = trunc((5 * doy + 2) / 153)
  d = doy - trunc((153 * mp + 2) / 5) + 1
  if mp < 10 then m = mp + 3
  else m = mp - 9
  if m <= 2 then y = y + 1
  out = .directory~new
  out["year"] = y
  out["month"] = m
  out["day"] = d
  return out

/* TimeClip: NaN for non-finite or out of the +-8.64e15 ms range,
   otherwise truncate toward zero; -0 becomes +0. Input and output
   are Rexx numeric strings ("NaN" possible). */
::method timeClip class unguarded
  use strict arg t
  numeric digits 17
  if t = "NaN" then return "NaN"
  if t = "Infinity" then return "NaN"
  if t = "-Infinity" then return "NaN"
  if t > 8640000000000000 then return "NaN"
  if t < -8640000000000000 then return "NaN"
  t = trunc(t)
  if t = 0 then return 0
  return t

/* MakeDate from broken-down fields, with spec normalisation:
   month and day/time overflow roll over (month 13 is next January,
   day 0 is the last day of the previous month, hour 25 rolls).
   Fields are Rexx numbers, already truncated; month is 0-based.
   Any non-finite field makes the whole thing NaN. */
::method makeDateMs class unguarded
  use strict arg y, mo, d, h, mi, s, ms
  numeric digits 17
  do f over .array~of(y, mo, d, h, mi, s, ms)
    if f = "NaN" then return "NaN"
    if f = "Infinity" then return "NaN"
    if f = "-Infinity" then return "NaN"
  end
  y = y + .JSCollections~floorDiv(mo, 12)
  mo = mo - 12 * .JSCollections~floorDiv(mo, 12)
  days = .JSCollections~daysFromCivil(y, mo + 1, 1) + (d - 1)
  t = (((days * 24 + h) * 60 + mi) * 60 + s) * 1000 + ms
  return .JSCollections~timeClip(t)

/* One numeric field argument: absent takes the default, present
   (even undefined) converts with ToNumber and truncates. */
::method fieldArg class unguarded
  use strict arg args, idx, defaultVal
  numeric digits 17
  if idx > args~items then return defaultVal
  n = .JSConvert~toNumber(args[idx])
  if n = "NaN" then return "NaN"
  if n = "Infinity" then return "Infinity"
  if n = "-Infinity" then return "-Infinity"
  return trunc(n)

/* new Date(y, mo, ...) / Date.UTC(y, mo, ...): years 0..99 mean
   1900..1999 in both. isUTC only changes the absent-month default:
   Date.UTC(2020) is January, while the constructor needs 2+ args
   to reach here at all. */
::method dateFromFields class unguarded
  use strict arg args, isUTC
  numeric digits 17
  y = .JSCollections~fieldArg(args, 1, "NaN")
  if isUTC then mo = .JSCollections~fieldArg(args, 2, 0)
  else mo = .JSCollections~fieldArg(args, 2, "NaN")
  d = .JSCollections~fieldArg(args, 3, 1)
  h = .JSCollections~fieldArg(args, 4, 0)
  mi = .JSCollections~fieldArg(args, 5, 0)
  s = .JSCollections~fieldArg(args, 6, 0)
  ms = .JSCollections~fieldArg(args, 7, 0)
  if y \= "NaN" then do
    if y \= "Infinity" then do
      if y \= "-Infinity" then do
        if y >= 0 then do
          if y <= 99 then y = y + 1900
        end
      end
    end
  end
  return .JSCollections~makeDateMs(y, mo, d, h, mi, s, ms)

/* Current time as epoch ms. .DateTime ticks are local-naive epoch
   seconds, so subtract the local offset to get UTC; microseconds
   give millisecond resolution. */
::method nowMs class unguarded
  numeric digits 17
  now = .DateTime~new
  offset = now~offset~string
  /* offset looks like "-05:00:00.000000" or "00:00:00.000000" */
  sign = 1
  rest = offset
  if left(rest, 1) == "-" then do
    sign = -1
    rest = substr(rest, 2)
  end
  else if left(rest, 1) == "+" then rest = substr(rest, 2)
  parse var rest oh ":" om ":" os "." .
  offsetMs = sign * (((oh * 60) + om) * 60 + os) * 1000
  return now~ticks * 1000 + trunc(now~microseconds / 1000) - offsetMs

/* Break epoch ms into fields. Returns .nil for an invalid date,
   else a directory {year, month (1-12), day, weekday (0=Sun),
   hours, minutes, seconds, milliseconds}. */
::method breakDown class unguarded
  use strict arg t
  numeric digits 17
  if t = "NaN" then return .nil
  days = .JSCollections~floorDiv(t, 86400000)
  rem = t - days * 86400000
  civil = .JSCollections~civilFromDays(days)
  out = .directory~new
  out["year"] = civil["year"]
  out["month"] = civil["month"]
  out["day"] = civil["day"]
  out["weekday"] = (days + 4) - 7 * .JSCollections~floorDiv(days + 4, 7)
  out["hours"] = trunc(rem / 3600000)
  rem = rem - out["hours"] * 3600000
  out["minutes"] = trunc(rem / 60000)
  rem = rem - out["minutes"] * 60000
  out["seconds"] = trunc(rem / 1000)
  out["milliseconds"] = rem - out["seconds"] * 1000
  return out

/* ISO year: 0000..9999 zero-padded to 4, otherwise a sign and
   6 digits (+010000, -000001), per spec. */
::method isoYear class unguarded
  use strict arg y
  numeric digits 17
  if y >= 0 then do
    if y <= 9999 then return right(y, 4, "0")
    return "+"right(y, 6, "0")
  end
  return "-"right(-y, 6, "0")

::method isoString class unguarded
  use strict arg parts
  return .JSCollections~isoYear(parts["year"]) || ,
    "-" || right(parts["month"], 2, "0") || ,
    "-" || right(parts["day"], 2, "0") || ,
    "T" || right(parts["hours"], 2, "0") || ,
    ":" || right(parts["minutes"], 2, "0") || ,
    ":" || right(parts["seconds"], 2, "0") || ,
    "." || right(parts["milliseconds"], 3, "0") || "Z"

::method dayName class unguarded
  use strict arg weekday
  return word("Sun Mon Tue Wed Thu Fri Sat", weekday + 1)

::method monthName class unguarded
  use strict arg month
  return word("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", month)

/* Year for toString/toUTCString: zero-padded to 4 in 0..9999,
   otherwise as-is. */
::method plainYear class unguarded
  use strict arg y
  if y >= 0 then do
    if y <= 9999 then return right(y, 4, "0")
  end
  return y

/* "Thu Jan 01 1970" */
::method dateString class unguarded
  use strict arg parts
  return .JSCollections~dayName(parts["weekday"]) || ,
    " " || .JSCollections~monthName(parts["month"]) || ,
    " " || right(parts["day"], 2, "0") || ,
    " " || .JSCollections~plainYear(parts["year"])

/* "00:00:00 GMT+0000 (Coordinated Universal Time)" */
::method timeString class unguarded
  use strict arg parts
  return right(parts["hours"], 2, "0") || ,
    ":" || right(parts["minutes"], 2, "0") || ,
    ":" || right(parts["seconds"], 2, "0") || ,
    " GMT+0000 (Coordinated Universal Time)"

/* A date as text: ISO first, else "Mon, 05 Jan 2026 10:00:00 GMT", "Jan 5, 2026", "1/5/2026 3:04 PM",
   "Mon Jan 05 2026 10:00:00 GMT+0100 (CET)". A time without a zone is UTC here. */
::method parseDate class unguarded
  use strict arg s
  numeric digits 17
  ms = .JSCollections~parseISO(s)
  if ms \== "NaN" then return ms
  months = "jan feb mar apr may jun jul aug sep oct nov dec"
  do while s~pos("(") > 0                      /* (Coordinated Universal Time) */
    parse var s before "(" . ")" after
    s = before after
  end
  s = s~lower~translate(" ", ",")~space
  year = ""; month = ""; day = ""; time = ""; offset = 0
  numbers = .array~new
  do w over s~makeArray(" ")
    select
      when w~pos(":") > 0 then do
        zone = w~verify("0123456789:.", "N")
        if zone > 0 then do
          rest = w~substr(zone)
          w = w~left(zone - 1)
          if rest == "z" then nop
          else if rest == "am" | rest == "pm" then half = rest
          else return "NaN"
        end
        time = w
      end
      when w == "am" | w == "pm" then half = w
      when wordpos(w, "gmt utc ut z") > 0 then nop
      when wordpos(w, "est edt cst cdt mst mdt pst pdt") > 0 then offset = word("-5 -4 -6 -5 -7 -6 -8 -7", wordpos(w, "est edt cst cdt mst mdt pst pdt")) * 60
      when w~left(4) == "gmt+" | w~left(4) == "gmt-" | w~left(4) == "utc+" | w~left(4) == "utc-" then offset = .JSCollections~zoneMinutes(w~substr(4))
      when (w~left(1) == "+" | w~left(1) == "-") & time \== "" then offset = .JSCollections~zoneMinutes(w)
      when w~pos("/") > 0 then do
        parse var w a "/" b "/" c
        if \datatype(a, "W") | \datatype(b, "W") then return "NaN"
        if a~length = 4 then parse value a b c with year month day
        else parse value a b c with month day year
      end
      when w~length >= 3 & wordpos(w~left(3), months) > 0 & w~datatype("M") then month = wordpos(w~left(3), months)
      when w~length >= 3 & wordpos(w~left(3), "sun mon tue wed thu fri sat") > 0 then nop
      when w~datatype("W") then numbers~append(w)
      when w~length <= 4 & datatype(w~left(max(0, w~length - 2)), "W") & wordpos(w~right(2), "st nd rd th") > 0 then return "NaN"
      when w~countStr("-") = 2 then do         /* 05-Jan-2026 */
        parse var w a "-" b "-" c
        if \datatype(a, "W") | \datatype(c, "W") | wordpos(b~left(3), months) = 0 then return "NaN"
        month = wordpos(b~left(3), months)
        day = a
        year = c
      end
      otherwise return "NaN"
    end
  end
  do n over numbers
    if day == "" & n~length <= 2 then day = n
    else if year == "" then year = n
    else return "NaN"
  end
  if month == "" | year == "" then return "NaN"
  if day == "" then day = 1
  if year~length <= 2 then year = year + 1900 + 100 * (year < 50)
  if \datatype(year, "W") | \datatype(day, "W") | \datatype(month, "W") then return "NaN"
  if month < 1 | month > 12 | day < 1 | day > 31 then return "NaN"
  h = 0; m = 0; sec = 0
  if time \== "" then do
    parse var time h ":" m ":" sec
    if sec == "" then sec = 0
    if \datatype(h, "W") | \datatype(m, "W") | \datatype(sec, "N") then return "NaN"
    if var("half") then do
      if h > 12 | h < 1 then return "NaN"
      h = h // 12 + 12 * (half == "pm")
    end
    if h > 24 | m > 59 | sec >= 60 then return "NaN"
  end
  if offset == "NaN" then return "NaN"
  return .JSCollections~makeDateMs(year, month - 1, day, h, m, trunc(sec), trunc((sec - trunc(sec)) * 1000)) - offset * 60000
::method zoneMinutes class private unguarded
  use strict arg z
  sign = z~left(1)
  z = z~substr(2)~changeStr(":", "")
  if \datatype(z, "W") then return "NaN"
  if z~length <= 2 then z = z || "00"
  n = z % 100 * 60 + z // 100
  if sign == "-" then return -n
  return n

/* Parse the ISO subset Date.parse accepts here:
     YYYY | YYYY-MM | YYYY-MM-DD
     [+-]YYYYYY-MM-DD            (signed six-digit year)
     date (T|space) HH:mm [:ss [.fraction]] [Z | +HH:mm | +HHmm | -...]
   A date alone is UTC midnight; a zone-less time is read as UTC
   (UTC-only Date). Month must be 1..12, day 1..31 (Feb 30 rolls
   into March, as in browsers), hour 0..24 (24 only with zero
   minutes/seconds), minute/second 0..59. Anything else is "NaN".
   Returns epoch ms as a Rexx number, or "NaN". */
::method parseISO class unguarded
  use strict arg s
  numeric digits 17
  s = strip(s)
  len = length(s)
  pos = 1
  sign = 1
  yearDigits = 4
  if len >= 1 then do
    c = left(s, 1)
    if c == "+" then do
      pos = 2
      yearDigits = 6
    end
    else if c == "-" then do
      sign = -1
      pos = 2
      yearDigits = 6
    end
  end
  year = .JSCollections~digitsAt(s, pos, yearDigits)
  if year = "NaN" then return "NaN"
  year = sign * year
  pos = pos + yearDigits
  month = 1
  day = 1
  if pos > len then do
    return .JSCollections~makeDateMs(year, 0, 1, 0, 0, 0, 0)
  end
  if substr(s, pos, 1) \== "-" then return "NaN"
  month = .JSCollections~digitsAt(s, pos + 1, 2)
  if month = "NaN" then return "NaN"
  if month < 1 then return "NaN"
  if month > 12 then return "NaN"
  pos = pos + 3
  if pos > len then do
    return .JSCollections~makeDateMs(year, month - 1, 1, 0, 0, 0, 0)
  end
  if substr(s, pos, 1) \== "-" then return "NaN"
  day = .JSCollections~digitsAt(s, pos + 1, 2)
  if day = "NaN" then return "NaN"
  if day < 1 then return "NaN"
  if day > 31 then return "NaN"
  pos = pos + 3
  if pos > len then do
    return .JSCollections~makeDateMs(year, month - 1, day, 0, 0, 0, 0)
  end
  sep = substr(s, pos, 1)
  if sep \== "T" then do
    if sep \== "t" then do
      if sep \== " " then return "NaN"
    end
  end
  pos = pos + 1
  hour = .JSCollections~digitsAt(s, pos, 2)
  if hour = "NaN" then return "NaN"
  if substr(s, pos + 2, 1) \== ":" then return "NaN"
  minute = .JSCollections~digitsAt(s, pos + 3, 2)
  if minute = "NaN" then return "NaN"
  pos = pos + 5
  second = 0
  milli = 0
  if pos <= len then do
    if substr(s, pos, 1) == ":" then do
      second = .JSCollections~digitsAt(s, pos + 1, 2)
      if second = "NaN" then return "NaN"
      pos = pos + 3
      if pos <= len then do
        if substr(s, pos, 1) == "." then do
          fracStart = pos + 1
          fracEnd = fracStart
          do while fracEnd <= len
            if \datatype(substr(s, fracEnd, 1), "W") then leave
            fracEnd = fracEnd + 1
          end
          if fracEnd = fracStart then return "NaN"
          frac = substr(s, fracStart, fracEnd - fracStart)
          milli = left(frac"000", 3) % 1
          pos = fracEnd
        end
      end
    end
  end
  if hour > 24 then return "NaN"
  if minute > 59 then return "NaN"
  if second > 59 then return "NaN"
  if hour = 24 then do
    if minute \= 0 then return "NaN"
    if second \= 0 then return "NaN"
    if milli \= 0 then return "NaN"
  end
  offsetMs = 0
  if pos <= len then do
    zc = substr(s, pos, 1)
    if zc == "Z" then pos = pos + 1
    else if zc == "z" then pos = pos + 1
    else if zc == "+" then do
      parsed = .JSCollections~parseZone(s, pos, 1)
      if \parsed~isA(.Directory) then return "NaN"
      offsetMs = parsed["offsetMs"]
      pos = parsed["pos"]
    end
    else if zc == "-" then do
      parsed = .JSCollections~parseZone(s, pos, -1)
      if \parsed~isA(.Directory) then return "NaN"
      offsetMs = parsed["offsetMs"]
      pos = parsed["pos"]
    end
    else return "NaN"
  end
  if pos <= len then do
    if strip(substr(s, pos)) \== "" then return "NaN"
  end
  t = .JSCollections~makeDateMs(year, month - 1, day, ,
    hour, minute, second, milli)
  if t = "NaN" then return "NaN"
  return .JSCollections~timeClip(t - offsetMs)

/* Exactly n decimal digits at pos, as a number, or "NaN". */
::method digitsAt class unguarded
  use strict arg s, pos, n
  if pos + n - 1 > length(s) then return "NaN"
  chunk = substr(s, pos, n)
  do i = 1 to n
    if \datatype(substr(chunk, i, 1), "W") then return "NaN"
  end
  return chunk % 1

/* Zone offset at pos: sign already known; HH:mm or HHmm.
   Returns a directory {offsetMs, pos} or "NaN". */
::method parseZone class unguarded
  use strict arg s, pos, sign
  numeric digits 17
  oh = .JSCollections~digitsAt(s, pos + 1, 2)
  if oh = "NaN" then return "NaN"
  nextPos = pos + 3
  if substr(s, nextPos, 1) == ":" then nextPos = nextPos + 1
  om = .JSCollections~digitsAt(s, nextPos, 2)
  if om = "NaN" then return "NaN"
  if oh > 23 then return "NaN"
  if om > 59 then return "NaN"
  out = .directory~new
  out["offsetMs"] = sign * (oh * 60 + om) * 60000
  out["pos"] = nextPos + 2
  return out

/* The [[DateValue]] of a Date, as a Rexx number or "NaN".
   Throws TypeError on a non-Date receiver. */
::method dateValue class unguarded
  use strict arg interp, thisVal, label
  stored = .JSCollections~requireBrand(interp, thisVal, "Date", label)
  if stored~isNegZero then return 0
  return stored~value

::method storeDateValue class unguarded
  use strict arg thisVal, t
  thisVal~defineHidden("[[DateValue]]", .JSNumber~new(t))
  return t

/* Date constructor value from its arguments (see callNative). */
::method dateCtorValue class unguarded
  use strict arg interp, args
  numeric digits 17
  if args~items = 0 then return .JSCollections~nowMs
  if args~items >= 2 then return .JSCollections~dateFromFields(args, 0)
  v = args[1]
  if .JSCollections~hasBrand(v, "Date") then do
    return .JSCollections~dateValue(interp, v, "Date constructor")
  end
  prim = .JSConvert~toPrimitive(v, "default")
  if prim~isA(.JSString) then return .JSCollections~parseDate(prim~value)
  return .JSCollections~timeClip(.JSConvert~toNumber(prim))

/* Setter helper: replace the named fields of a valid date from
   args (absent trailing fields keep their current values, present
   ones convert), store and return the new time. An invalid date
   stays invalid, except that setFullYear/setMonth/setDate on an
   invalid date start from the epoch, per spec -- handled by the
   caller passing startFromEpoch. fieldNames is a word list drawn
   from: year month day hours minutes seconds milliseconds, where
   month is 0-based in args. */
::method dateSetFields class unguarded
  use strict arg interp, thisVal, label, args, fieldNames, startFromEpoch
  numeric digits 17
  t = .JSCollections~dateValue(interp, thisVal, label)
  if t = "NaN" then do
    if startFromEpoch then t = 0
    else return .JSNumber~new("NaN")
  end
  parts = .JSCollections~breakDown(t)
  y = parts["year"]
  mo = parts["month"] - 1
  d = parts["day"]
  h = parts["hours"]
  mi = parts["minutes"]
  s = parts["seconds"]
  ms = parts["milliseconds"]
  idx = 0
  do f over fieldNames~makeArray(" ")
    idx = idx + 1
    if idx <= args~items then do
      n = .JSConvert~toNumber(args[idx])
      if n \= "NaN" then do
        if n \= "Infinity" then do
          if n \= "-Infinity" then n = trunc(n)
        end
      end
      select
        when f == "year" then y = n
        when f == "month" then mo = n
        when f == "day" then d = n
        when f == "hours" then h = n
        when f == "minutes" then mi = n
        when f == "seconds" then s = n
        otherwise ms = n
      end
    end
  end
  newT = .JSCollections~makeDateMs(y, mo, d, h, mi, s, ms)
  dummy = .JSCollections~storeDateValue(thisVal, newT)
  return .JSNumber~new(newT)

/* ---- native dispatch ---- */

::method callNative class unguarded
  use strict arg id, interp, thisVal, args, isNew, func
  numeric digits 17
  select
    /* ---- Map ---- */
    when id == "Map" then do
      obj = .JSCollections~constructCollection(interp, thisVal, isNew, func, "Map")
      return .JSCollections~fillPairs(interp, obj, "Map", ,
        .JSBuiltins~argAt(args, 1))
    end
    when id == "Map.prototype.get" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      idx = .JSCollections~findEntry(entries, .JSBuiltins~argAt(args, 1))
      if idx = 0 then return .JSUndefined~instance
      return entries[idx]["value"]
    end
    when id == "Map.prototype.set" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      dummy = .JSCollections~entriesSet(entries, ,
        .JSBuiltins~argAt(args, 1), .JSBuiltins~argAt(args, 2))
      return thisVal
    end
    when id == "Map.prototype.has" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      idx = .JSCollections~findEntry(entries, .JSBuiltins~argAt(args, 1))
      return .JSConvert~bool(idx > 0)
    end
    when id == "Map.prototype.delete" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      gone = .JSCollections~entriesDelete(entries, .JSBuiltins~argAt(args, 1))
      return .JSConvert~bool(gone)
    end
    when id == "Map.prototype.clear" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      dummy = .JSCollections~entriesClear(entries)
      return .JSUndefined~instance
    end
    when id == "Map.prototype.forEach" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      return .JSCollections~forEachEntries(interp, thisVal, entries, ,
        "Map", id, args)
    end
    when id == "Map.prototype.keys" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      return .JSCollections~liveIterator(interp, entries, "Map", "keys")
    end
    when id == "Map.prototype.values" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      return .JSCollections~liveIterator(interp, entries, "Map", "values")
    end
    when id == "Map.prototype.entries" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", id)
      return .JSCollections~liveIterator(interp, entries, "Map", "entries")
    end
    when id == "Map.prototype.size" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Map", ,
        "get Map.prototype.size")
      return .JSNumber~new(.JSCollections~liveCount(entries))
    end

    /* ---- Set ---- */
    when id == "Set" then do
      obj = .JSCollections~constructCollection(interp, thisVal, isNew, func, "Set")
      return .JSCollections~fillValues(interp, obj, "Set", ,
        .JSBuiltins~argAt(args, 1))
    end
    when id == "Set.prototype.add" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Set", id)
      dummy = .JSCollections~entriesAdd(entries, .JSBuiltins~argAt(args, 1))
      return thisVal
    end
    when id == "Set.prototype.has" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Set", id)
      idx = .JSCollections~findEntry(entries, .JSBuiltins~argAt(args, 1))
      return .JSConvert~bool(idx > 0)
    end
    when id == "Set.prototype.delete" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Set", id)
      gone = .JSCollections~entriesDelete(entries, .JSBuiltins~argAt(args, 1))
      return .JSConvert~bool(gone)
    end
    when id == "Set.prototype.clear" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Set", id)
      dummy = .JSCollections~entriesClear(entries)
      return .JSUndefined~instance
    end
    when id == "Set.prototype.forEach" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Set", id)
      return .JSCollections~forEachEntries(interp, thisVal, entries, ,
        "Set", id, args)
    end
    when id == "Set.prototype.values" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Set", id)
      return .JSCollections~liveIterator(interp, entries, "Set", "values")
    end
    when id == "Set.prototype.entries" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Set", id)
      return .JSCollections~liveIterator(interp, entries, "Set", "entries")
    end
    when id == "Set.prototype.size" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "Set", ,
        "get Set.prototype.size")
      return .JSNumber~new(.JSCollections~liveCount(entries))
    end

    /* ---- WeakMap ---- */
    when id == "WeakMap" then do
      obj = .JSCollections~constructCollection(interp, thisVal, isNew, func, ,
        "WeakMap")
      return .JSCollections~fillPairs(interp, obj, "WeakMap", ,
        .JSBuiltins~argAt(args, 1))
    end
    when id == "WeakMap.prototype.get" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "WeakMap", id)
      k = .JSBuiltins~argAt(args, 1)
      if \k~isObject then return .JSUndefined~instance
      idx = .JSCollections~findEntry(entries, k)
      if idx = 0 then return .JSUndefined~instance
      return entries[idx]["value"]
    end
    when id == "WeakMap.prototype.set" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "WeakMap", id)
      k = .JSBuiltins~argAt(args, 1)
      if \k~isObject then do
        interp~throwTypeError("Invalid value used as weak map key")
      end
      dummy = .JSCollections~entriesSet(entries, k, .JSBuiltins~argAt(args, 2))
      return thisVal
    end
    when id == "WeakMap.prototype.has" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "WeakMap", id)
      k = .JSBuiltins~argAt(args, 1)
      if \k~isObject then return .JSBoolean~false
      idx = .JSCollections~findEntry(entries, k)
      return .JSConvert~bool(idx > 0)
    end
    when id == "WeakMap.prototype.delete" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "WeakMap", id)
      k = .JSBuiltins~argAt(args, 1)
      if \k~isObject then return .JSBoolean~false
      gone = .JSCollections~entriesDelete(entries, k)
      return .JSConvert~bool(gone)
    end

    /* ---- WeakSet ---- */
    when id == "WeakSet" then do
      obj = .JSCollections~constructCollection(interp, thisVal, isNew, func, ,
        "WeakSet")
      return .JSCollections~fillValues(interp, obj, "WeakSet", ,
        .JSBuiltins~argAt(args, 1))
    end
    when id == "WeakSet.prototype.add" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "WeakSet", id)
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then do
        interp~throwTypeError("Invalid value used in weak set")
      end
      dummy = .JSCollections~entriesAdd(entries, v)
      return thisVal
    end
    when id == "WeakSet.prototype.has" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "WeakSet", id)
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then return .JSBoolean~false
      idx = .JSCollections~findEntry(entries, v)
      return .JSConvert~bool(idx > 0)
    end
    when id == "WeakSet.prototype.delete" then do
      entries = .JSCollections~requireBrand(interp, thisVal, "WeakSet", id)
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then return .JSBoolean~false
      gone = .JSCollections~entriesDelete(entries, v)
      return .JSConvert~bool(gone)
    end

    /* ---- Date ---- */
    when id == "Date" then do
      if isNew then do
        obj = .JSCollections~makeInstance(interp, func, "Date")
        dummy = .JSCollections~storeDateValue(obj, ,
          .JSCollections~dateCtorValue(interp, args))
        return obj
      end
      proto = .JSCollections~protoFor(interp, func, "Date")
      if .JSCollections~isSubclassInstance(thisVal, proto) then do
        obj = .JSCollections~makeInstance(interp, func, "Date", thisVal)
        dummy = .JSCollections~storeDateValue(obj, ,
          .JSCollections~dateCtorValue(interp, args))
        return obj
      end
      /* Date() without new: a string for the current time */
      parts = .JSCollections~breakDown(.JSCollections~nowMs)
      return .JSString~new(.JSCollections~dateString(parts) || ,
        " " || .JSCollections~timeString(parts))
    end
    when id == "Date.now" then do
      return .JSNumber~new(.JSCollections~nowMs)
    end
    when id == "Date.parse" then do
      s = .JSConvert~toStringJS(.JSBuiltins~argAt(args, 1))
      return .JSNumber~new(.JSCollections~parseDate(s))
    end
    when id == "Date.UTC" then do
      return .JSNumber~new(.JSCollections~dateFromFields(args, 1))
    end
    when left(id, 15) == "Date.prototype." then do
      return .JSCollections~dateMethod(id, interp, thisVal, args)
    end
    otherwise do
      interp~throwTypeError("unknown native function "id)
    end
  end

/* All Date.prototype.* ids. Local getters/setters alias the UTC
   ones (UTC-only Date). */
::method dateMethod class unguarded
  use strict arg id, interp, thisVal, args
  numeric digits 17
  name = substr(id, 16)
  t = .JSCollections~dateValue(interp, thisVal, id)
  select
    when name == "getTime" then return .JSNumber~new(t)
    when name == "valueOf" then return .JSNumber~new(t)
    when name == "setTime" then do
      newT = .JSCollections~timeClip( ,
        .JSConvert~toNumber(.JSBuiltins~argAt(args, 1)))
      dummy = .JSCollections~storeDateValue(thisVal, newT)
      return .JSNumber~new(newT)
    end
    when name == "toISOString" then do
      if t = "NaN" then interp~throwError("RangeError", "Invalid time value")
      parts = .JSCollections~breakDown(t)
      return .JSString~new(.JSCollections~isoString(parts))
    end
    when name == "toJSON" then do
      if t = "NaN" then return .JSNull~instance
      parts = .JSCollections~breakDown(t)
      return .JSString~new(.JSCollections~isoString(parts))
    end
    when name == "toString" then do
      if t = "NaN" then return .JSString~new("Invalid Date")
      parts = .JSCollections~breakDown(t)
      return .JSString~new(.JSCollections~dateString(parts) || ,
        " " || .JSCollections~timeString(parts))
    end
    when name == "toDateString" then do
      if t = "NaN" then return .JSString~new("Invalid Date")
      parts = .JSCollections~breakDown(t)
      return .JSString~new(.JSCollections~dateString(parts))
    end
    when name == "toTimeString" then do
      if t = "NaN" then return .JSString~new("Invalid Date")
      parts = .JSCollections~breakDown(t)
      return .JSString~new(.JSCollections~timeString(parts))
    end
    when name == "toUTCString" then do
      if t = "NaN" then return .JSString~new("Invalid Date")
      parts = .JSCollections~breakDown(t)
      return .JSString~new(.JSCollections~dayName(parts["weekday"]) || ,
        ", " || right(parts["day"], 2, "0") || ,
        " " || .JSCollections~monthName(parts["month"]) || ,
        " " || .JSCollections~plainYear(parts["year"]) || ,
        " " || right(parts["hours"], 2, "0") || ,
        ":" || right(parts["minutes"], 2, "0") || ,
        ":" || right(parts["seconds"], 2, "0") || " GMT")
    end
    when name == "getTimezoneOffset" then do
      if t = "NaN" then return .JSNumber~new("NaN")
      return .JSNumber~new(0)
    end
    when name == "toPrimitive" then do
      hint = .JSConvert~toStringJS(.JSBuiltins~argAt(args, 1))
      if hint == "number" then return .JSNumber~new(t)
      if hint == "string" then do
        return .JSCollections~dateMethod("Date.prototype.toString", ,
          interp, thisVal, .array~new)
      end
      if hint == "default" then do
        return .JSCollections~dateMethod("Date.prototype.toString", ,
          interp, thisVal, .array~new)
      end
      interp~throwTypeError("Invalid hint: "hint)
    end
    when left(name, 3) == "get" then do
      return .JSCollections~dateGetter(name, t)
    end
    when left(name, 3) == "set" then do
      return .JSCollections~dateSetter(id, name, interp, thisVal, args)
    end
    otherwise do
      interp~throwTypeError("unknown native function "id)
    end
  end

::method dateGetter class unguarded
  use strict arg name, t
  numeric digits 17
  if t = "NaN" then return .JSNumber~new("NaN")
  field = name
  if left(field, 6) == "getUTC" then field = "get"substr(field, 7)
  parts = .JSCollections~breakDown(t)
  select
    when field == "getFullYear" then return .JSNumber~new(parts["year"])
    when field == "getMonth" then return .JSNumber~new(parts["month"] - 1)
    when field == "getDate" then return .JSNumber~new(parts["day"])
    when field == "getDay" then return .JSNumber~new(parts["weekday"])
    when field == "getHours" then return .JSNumber~new(parts["hours"])
    when field == "getMinutes" then return .JSNumber~new(parts["minutes"])
    when field == "getSeconds" then return .JSNumber~new(parts["seconds"])
    when field == "getMilliseconds" then do
      return .JSNumber~new(parts["milliseconds"])
    end
    otherwise return .JSUndefined~instance
  end

::method dateSetter class unguarded
  use strict arg id, name, interp, thisVal, args
  field = name
  if left(field, 6) == "setUTC" then field = "set"substr(field, 7)
  select
    when field == "setFullYear" then do
      return .JSCollections~dateSetFields(interp, thisVal, id, args, ,
        "year month day", 1)
    end
    when field == "setMonth" then do
      return .JSCollections~dateSetFields(interp, thisVal, id, args, ,
        "month day", 1)
    end
    when field == "setDate" then do
      return .JSCollections~dateSetFields(interp, thisVal, id, args, ,
        "day", 1)
    end
    when field == "setHours" then do
      return .JSCollections~dateSetFields(interp, thisVal, id, args, ,
        "hours minutes seconds milliseconds", 0)
    end
    when field == "setMinutes" then do
      return .JSCollections~dateSetFields(interp, thisVal, id, args, ,
        "minutes seconds milliseconds", 0)
    end
    when field == "setSeconds" then do
      return .JSCollections~dateSetFields(interp, thisVal, id, args, ,
        "seconds milliseconds", 0)
    end
    when field == "setMilliseconds" then do
      return .JSCollections~dateSetFields(interp, thisVal, id, args, ,
        "milliseconds", 0)
    end
    otherwise do
      interp~throwTypeError("unknown native function "id)
    end
  end

::requires "JSValues.cls"
::requires "JSObject.cls"
::requires "JSBuiltins.cls"

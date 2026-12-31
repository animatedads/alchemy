/* OcSundry.cls -- small things that real programs use and that had no place yet: NSEdgeInsets, NSGetSizeAndAlignment,
 *  +[NSDate dateWithString:], the delegate of an NSCache, the name of the operating system.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-31. */
::requires "OcWeb.cls"
::options digits 60
::class OcSundry public subclass OcWeb
::constant module_version "0.33"
::constant module_lastChanged "2026-12-31"
::constant YC_NSDate "dateWithString:"
::constant YI_NSDate "initWithString:"
::constant YI_NSCache "delegate setDelegate:"
::constant YI_NSProcessInfo "operatingSystem operatingSystemName"
::constant YC_NSValue "valueWithEdgeInsets:"
::constant YI_NSValue "edgeInsetsValue"
::constant sundryNames "NSEdgeInsetsMake NSEdgeInsetsEqual NSGetSizeAndAlignment"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "YI_"; if ofClass then k = "YC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" ")); return l
::method moreConstant unguarded
  use strict arg w
  if w == "NSEdgeInsetsZero" then return .OcV~new("{NSEdgeInsets}", self~newStruct("{NSEdgeInsets}", .true))
  if w == "NSMACHOperatingSystem" then return .OcV~new("ulong", 5)
  return self~moreConstant:super(w)
::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~sundryNames) > 0 then return .true; return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  k = wordpos(w, self~sundryNames); if k = 0 then return self~callC:super(w, nodes)
  if nodes~items \= word("4 2 3", k) then self~refuse("ARGUMENTS", w "is given" nodes~items "argument(s)")
  a = .array~new; do x over nodes; a~append(self~eval(x)); end
  select case k
    when 1 then return self~build2("{NSEdgeInsets}", "top left bottom right", a)
    when 2 then do
      do f over .array~of("top", "left", "bottom", "right"); if self~field(a[1]~v, f) \= self~field(a[2]~v, f) then return self~bool(.false); end
      return self~bool(.true)
    end
    otherwise do
      if a[1]~v == .nil then self~refuse("NULL_POINTER", "NSGetSizeAndAlignment is given NULL for the type")
      s = self~cText(self~convert(a[1], "cstr")); r = self~sizeAndAlign(s, 1)
      if a[2]~v \== .nil then self~store(self~pointed(self~typedAgain(a[2])), .OcV~new("ulong", r[1]))
      if a[3]~v \== .nil then self~store(self~pointed(self~typedAgain(a[3])), .OcV~new("ulong", r[2]))
      return self~arith("+", a[1], .OcV~new("long", r[3] - 1))      /* the same text, further on */
    end
  end
/* the size and the alignment of the first type of an encoding, and where the next one begins: on a machine of 64 bits */
::method sizeAndAlign private unguarded
  use strict arg s, i
  do while i <= s~length & "rnNoORV0123456789+-"~pos(s~subchar(i)) > 0; i = i + 1; end      /* the places that a method's encoding has between its types, too */
  if i > s~length then self~throwNew("NSInvalidArgumentException", "NSGetSizeAndAlignment(): unsupported type encoding spec '' at '' in '" || s || "'")
  c = s~subchar(i); i = i + 1
  k = "cCBsSiIlLfqQd@#:*D"~pos(c)
  select
    when c == "v" then return .array~of(0, 1, i)
    when k > 0 then do
      n = word("1 1 1 2 2 4 4 4 4 4 8 8 8 8 8 8 8 16", k)
      if c == "@" then do; if s~subchar(i) == "?" then i = i + 1; else if s~subchar(i) == '"' then i = s~pos('"', i + 1) + 1; end
      return .array~of(n, n, i)
    end
    when c == "^" then do; if s~subchar(i) == "?" then return .array~of(8, 8, i + 1); r = self~sizeAndAlign(s, i); return .array~of(8, 8, r[3]); end
    when c == "[" then do
      j = s~verify("0123456789", , i); if j = 0 | j = i then signal bad; n = s~substr(i, j - i); r = self~sizeAndAlign(s, j)
      if s~subchar(r[3]) \== "]" then signal bad; return .array~of(n * r[1], r[2], r[3] + 1)
    end
    when c == "{" | c == "(" then do
      close = word("} )", (c == "(") + 1); size = 0; most = 1
      do while i <= s~length & s~subchar(i) \== "=" & s~subchar(i) \== close; i = i + 1; end
      if s~subchar(i) == "=" then do
        i = i + 1
        do while i <= s~length & s~subchar(i) \== close
          if s~subchar(i) == '"' then do; i = s~pos('"', i + 1) + 1; iterate; end
          if s~subchar(i) == "b" then self~refuse("NOT_HERE", "NSGetSizeAndAlignment of a struct with bit-fields")
          r = self~sizeAndAlign(s, i); i = r[3]; most = max(most, r[2])
          if c == "(" then size = max(size, r[1]); else size = (size + r[2] - 1) % r[2] * r[2] + r[1]
        end
      end
      if s~subchar(i) \== close then signal bad
      return .array~of((size + most - 1) % most * most, most, i + 1)
    end
    otherwise nop
  end
bad:
  self~throwNew("NSInvalidArgumentException", "NSGetSizeAndAlignment(): unsupported type encoding spec '" || c || "' at '" || s~substr(i - 1) || "' in '" || s || "'")

/* ---- NSValue with the four edges ---- */
::method xc_nsvalue_valueWithEdgeInsets_ unguarded
  use strict arg c, args
  r = self~valued(self~kindOfStruct("{NSEdgeInsets}"), self~copyStruct(args[1]~v)); r~v~data["t"] = "{NSEdgeInsets}"; return r
::method xi_nsvalue_edgeInsetsValue unguarded
  use strict arg o, args
  return self~unvalued(o, self~kindOfStruct("{NSEdgeInsets}"), "{NSEdgeInsets}")

/* ---- a date as it is written by description: 2001-03-24 10:45:32 +0600. Anything else is no date ---- */
::method dateWritten private unguarded
  use strict arg s
  if s~length \= 25 | s~translate("9999999999", "0123456789") \== "9999-99-99 99:99:99" s~substr(21, 1) || "9999" | "+-"~pos(s~substr(21, 1)) = 0 then return .nil
  parse var s y "-" m "-" d " " h ":" mi ":" sec " " .; oh = s~substr(22, 2); om = s~substr(24, 2)
  if m < 1 | m > 12 | d < 1 | d > 31 | h > 23 | mi > 59 | sec > 59 then return .nil
  off = oh * 3600 + om * 60; if s~substr(21, 1) == "-" then off = -off
  return self~daysTo(y + 0, m + 0, d + 0) * 86400 + h * 3600 + mi * 60 + sec - off
::method xc_nsdate_dateWithString_ unguarded
  use strict arg c, args
  n = self~dateWritten(self~needText(args, 1, "dateWithString:")); if n == .nil then return .OcV~new("@NSDate", .nil); return self~dated(n)
::method xi_nsdate_initWithString_ unguarded
  use strict arg o, args
  n = self~dateWritten(self~needText(args, 1, "initWithString:")); if n == .nil then return .OcV~new("@NSDate", .nil); return self~redated(o, n)

/* ---- the delegate of an NSCache is told before something goes: when the cache is full, and when the program takes it out ---- */
::method xi_nscache_delegate unguarded
  use strict arg o, args
  self~cacheOf(o); if o~data~hasIndex("delegate") then return self~lent(o~data["delegate"][1]); return self~nilObject
::method xi_nscache_setDelegate_ unguarded
  use strict arg o, args
  self~cacheOf(o); if args[1]~v == .nil then o~data~remove("delegate"); else o~data["delegate"] = .array~of(args[1]~v); return self~void
::method cacheTells private unguarded
  use strict arg o, key
  if \o~data~hasIndex("delegate") then return
  g = o~data["delegate"][1]; if \self~responds(g, "cache:willEvictObject:") then return
  t = self~cacheOf(o)~data; i = t~at(key); if i = 0 then return
  self~send(.OcV~new("@", g), "cache:willEvictObject:", .array~of(.OcV~new("@NSCache", o), .OcV~new("@", t~values[i])))
::method xi_nscache_setObject_forKey_ unguarded
  use strict arg o, args
  t = self~cacheOf(o)~data; m = o~data["max"]
  if m > 0 & args[1]~v \== .nil & args[2]~v \== .nil then if t~keys~items >= m then if t~at(args[2]~v) = 0 then self~cacheTells(o, t~keys[1])
  return self~xi_nscache_setObject_forKey_:super(o, args)
::method xi_nscache_removeObjectForKey_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then self~cacheTells(o, args[1]~v); return self~xi_nscache_removeObjectForKey_:super(o, args)
::method xi_nscache_removeAllObjects unguarded
  use strict arg o, args
  if o~data~isA(.directory) then if o~data~hasIndex("delegate") then do
    l = self~cacheOf(o)~data~keys~copy; do i = l~items to 1 by -1; self~cacheTells(o, l[i]); end
  end
  return self~xi_nscache_removeAllObjects:super(o, args)

/* ---- the system, made up as the rest of NSProcessInfo is ---- */
::method xi_nsprocessinfo_operatingSystem unguarded
  use strict arg o, args
  self~madeUp; return .OcV~new("ulong", 5)
::method xi_nsprocessinfo_operatingSystemName unguarded
  use strict arg o, args
  self~madeUp; return self~ns("NSMACHOperatingSystem")

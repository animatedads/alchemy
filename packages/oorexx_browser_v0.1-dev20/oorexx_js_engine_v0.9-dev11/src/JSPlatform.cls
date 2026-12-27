/* Rexxmas - JS platform classes, entirely in ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).

   Engine-level platform surface (no DOM/browser): URL,
   URLSearchParams, Headers, Request, Response, fetch,
   AbortController/AbortSignal, Event/CustomEvent/EventTarget,
   FormData, TextEncoder/TextDecoder, atob/btoa, structuredClone,
   crypto (getRandomValues/randomUUID; subtle is NOT implemented
   and crypto.subtle is undefined), performance, Intl.NumberFormat
   and Intl.DateTimeFormat (en-GB/en-US shapes; other locales fall
   back to en-GB), the full typed array family, DataView,
   ArrayBuffer and DOMException. Native ids are all prefixed "platform."; the
   parent routes those here from JSBuiltins~callNative and calls
   .JSPlatform~install(interp) during JSBuiltins~install.

   fetch() host seam (the contract):
     engine~registerFetcher(hostObj)   -- Rexxmas facade, or
     .JSPlatform~setFetcher(interp, hostObj)
   hostObj is either
   (a) a plain ooRexx object with a method
         fetch(requestDirectory) -> responseDirectory
       requestDirectory is a .directory:
         url     - absolute URL string
         method  - upper-case method string
         headers - .directory, lower-case names -> string values
         body    - body string, or .nil when there is no body
         signal  - the JS AbortSignal object (extra; may be ignored)
         request - the JS Request object (extra)
       responseDirectory is a .directory:
         status     - number (default 200)
         statusText - string (default: derived from status)
         headers    - .directory of name -> value, or a Rexx array
                      of 2-element Rexx arrays {name, value}, or a
                      JS Headers object (default: none)
         body       - string, or .nil for no body (default .nil)
         url        - final URL after redirects (default: request
                      URL); redirected - 1/0 (default 0)
       Raising a syntax condition signals a network error: fetch
       rejects with TypeError "fetch failed: <message>", unless the
       condition's ADDITIONAL carries a JS value, which is used as
       the rejection reason verbatim. The host call is synchronous;
       the returned Promise still settles asynchronously. If the
       signal aborts before or during the host call, fetch rejects
       with the signal's reason.
   (b) a JS function called as fetcher(url, init) where init is a
       JS object {method, headers (plain object), body, signal};
       it may return a Response, a Promise of one, or throw.
   With no fetcher registered, fetch rejects with
   TypeError "fetch failed: no fetcher registered".

   Storage: each instance carries a hidden [[Brand]] JSString and
   a hidden [[PlatformData]] Rexx directory with the real state.
   Pair lists (URLSearchParams/Headers/FormData) are Rexx arrays
   of directories {name, value}; deletion leaves a tombstone
   (deleted=1) so in-progress iteration is not disturbed.

   Known deviations, by design:
   - Strings are byte strings. TextEncoder passes valid UTF-8 byte
     sequences through and encodes other bytes >= 128 as Latin-1
     code points; TextDecoder returns a string holding UTF-8
     bytes. There is no UTF-16 layer to convert to or from.
   - URL: no IDNA/punycode (non-ASCII host bytes percent-encode),
     no IPv4 number parsing (127.1 stays "127.1"), backslash is a
     slash only for special schemes, opaque-path schemes keep
     their path verbatim apart from space/control encoding.
   - EventTarget is a single target: no bubbling/capture tree,
     eventPhase is 2 (AT_TARGET) during dispatch. Listener
     exceptions propagate to the dispatchEvent caller instead of
     being reported. AbortSignal.timeout uses the engine timer
     queue, so it follows the engine loop mode (virtual clock in
     tests: advanceTime/drainEventLoop fire it).
   - Headers has no guard/forbidden-header filtering. FormData
     values are strings (Blob/File out of scope); a FormData body
     serialises application/x-www-form-urlencoded, not multipart.
   - Request/Response bodies are held whole in memory; text(),
     json() and arrayBuffer() are the body readers (no streams,
     no blob()). Body consumption is single-use, as in spec.
   - Typed arrays (all eleven, incl. BigInt64/BigUint64 and
     Uint8ClampedArray) and DataView share the ArrayBuffer's
     hidden Rexx byte array, so views alias. Indices are accessor
     properties (one native pair per index; creating a very large
     typed array is slow, ~4s at 10,000 elements), which means
     out-of-range index assignment creates an ordinary property
     instead of being ignored, and indices are configurable --
     the engine has no integer-indexed exotic object. Float
     elements are stored as exact IEEE 754 binary32/64 and read
     back as the shortest decimal that round-trips through
     binary64. ArrayBuffers are never detached or resizable:
     no transfer()/resize() success path (resize throws, as it
     does for a non-resizable buffer). Species constructors are
     not honoured by map/filter/slice/subarray and friends;
     they return the receiver's own brand.
   - This file ::requires JSValues/JSObject/JSParser only.
     JSBuiltins.cls ::requires this file, so requiring JSBuiltins
     back is a circular ::requires that ooRexx rejects; the few
     JSBuiltins helpers needed (defMethod/argAt/makeIterator/JSON)
     are replicated locally, and .JSCollections resolves through
     .environment, where JSCollections.cls publishes itself.
   - Intl covers en-GB/en-US shapes only; other locales fall back
     to en-GB (resolvedOptions reports en-GB). DateTimeFormat is
     UTC, matching the engine's UTC-only Date.
   - crypto.getRandomValues reads /dev/urandom when available,
     falling back to ooRexx RANDOM seeded from the clock.
   - A constructor called without new throws, except when thisVal
     is an uninitialised object inheriting from the class
     prototype (the engine's class-super() shape), which is
     initialised in place; Intl formatters may be called without
     new, as in spec. AbortSignal cannot be constructed directly. */

/* Publish in .environment: JSBuiltins.cls routes platform.* ids
   here and calls install, and per-file scoping means .JSPlatform
   would not otherwise resolve inside it. Same precedent as
   JSCollections.cls. */
.environment["JSPLATFORM"] = .JSPlatform

::class JSPlatform public
::constant module_version "0.9-dev1"
::constant module_lastChanged "2026-12-24"

/* ---- installation ---- */

::method install class unguarded
  use strict arg interp
  .JSPlatform~installEvent(interp)
  .JSPlatform~installAbort(interp)
  .JSPlatform~installBytes(interp)
  .JSPlatform~installUrl(interp)
  .JSPlatform~installHeaders(interp)
  .JSPlatform~installFormData(interp)
  .JSPlatform~installRequestResponse(interp)
  .JSPlatform~installTextCodec(interp)
  .JSPlatform~installDomException(interp)
  .JSPlatform~installIntl(interp)
  .JSPlatform~installGlobals(interp)
  return interp

/* Create proto + ctor, register the prototype, declare the global.
   Returns the proto; the caller defines methods/accessors. */
::method installShell class unguarded
  use arg interp, name, arity, parentName = "Object"
  parentProto = interp~proto(parentName)
  if parentProto~identityHash == .nil~identityHash then do
    parentProto = interp~proto("Object")
  end
  proto = .JSObject~new(parentProto, name)
  dummy = interp~addProto(name, proto)
  dummy = proto~defineData(.JSSymbol~wellKnown("toStringTag"), ,
    .JSString~new(name), 0, 0, 1)
  ctor = .JSPlatform~makeNative(interp, name, "platform.ctor."name, arity, 1)
  ctor~defineHidden("[[PlatformProto]]", proto)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  interp~declareGlobal(name, ctor)
  return proto

::method ctorOf class unguarded
  use strict arg proto
  return proto~jsGetOwn("constructor")

/* Define prototype methods from a word list of name or name:arity. */
::method defMethods class unguarded
  use strict arg interp, className, proto, specs
  do spec over specs~makeArray(" ")
    parse var spec nm ":" ar
    if ar == "" then ar = 0
    .JSPlatform~defNativeMethod(interp, proto, nm, ,
      "platform."className"."nm, ar)
  end
  return proto

::method defStatics class unguarded
  use strict arg interp, className, ctor, specs
  do spec over specs~makeArray(" ")
    parse var spec nm ":" ar
    if ar == "" then ar = 0
    .JSPlatform~defNativeMethod(interp, ctor, nm, ,
      "platform.static."className"."nm, ar)
  end
  return ctor

/* Accessors from a word list; a leading + means also a setter. */
::method defAccessors class unguarded
  use strict arg interp, className, proto, specs
  do spec over specs~makeArray(" ")
    nm = spec
    setter = .nil
    if left(nm, 1) == "+" then do
      nm = substr(nm, 2)
      setter = .JSPlatform~makeNative(interp, "set "nm, ,
        "platform."className".set."nm, 1)
    end
    getter = .JSPlatform~makeNative(interp, "get "nm, ,
      "platform."className".get."nm, 0)
    dummy = proto~defineAccessor(nm, getter, setter, 1, 1)
  end
  return proto

::method defIterator class unguarded
  use strict arg interp, className, proto
  entriesFn = proto~jsGetOwn("entries")
  if entriesFn~identityHash == .nil~identityHash then do
    entriesFn = .JSPlatform~makeNative(interp, "entries", ,
      "platform."className".entries", 0)
    proto~defineHidden("entries", entriesFn)
  end
  dummy = proto~defineData(.JSSymbol~wellKnown("iterator"), ,
    entriesFn, 1, 0, 1)
  return proto

::method installEvent class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "EventTarget", 0)
  .JSPlatform~defMethods(interp, "EventTarget", proto, ,
    "addEventListener:2 removeEventListener:2 dispatchEvent:1")
  proto = .JSPlatform~installShell(interp, "Event", 1)
  .JSPlatform~defAccessors(interp, "Event", proto, ,
    "type bubbles cancelable composed defaultPrevented target " ,
    "currentTarget eventPhase timeStamp isTrusted srcElement " ,
    "returnValue cancelBubble")
  .JSPlatform~defMethods(interp, "Event", proto, ,
    "preventDefault stopPropagation stopImmediatePropagation " ,
    "composedPath")
  ctor = .JSPlatform~ctorOf(proto)
  do pair over .array~of("NONE 0", "CAPTURING_PHASE 1", ,
      "AT_TARGET 2", "BUBBLING_PHASE 3")
    parse var pair nm val
    dummy = ctor~defineData(nm, .JSNumber~new(val), 0, 0, 0)
    dummy = proto~defineData(nm, .JSNumber~new(val), 0, 0, 0)
  end
  proto = .JSPlatform~installShell(interp, "CustomEvent", 1, "Event")
  .JSPlatform~defAccessors(interp, "CustomEvent", proto, "detail")
  return interp

::method installAbort class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "AbortSignal", 0, "EventTarget")
  .JSPlatform~defAccessors(interp, "AbortSignal", proto, ,
    "aborted reason +onabort")
  .JSPlatform~defMethods(interp, "AbortSignal", proto, "throwIfAborted")
  ctor = .JSPlatform~ctorOf(proto)
  .JSPlatform~defStatics(interp, "AbortSignal", ctor, ,
    "abort:1 timeout:1 any:1")
  proto = .JSPlatform~installShell(interp, "AbortController", 0)
  .JSPlatform~defAccessors(interp, "AbortController", proto, "signal")
  .JSPlatform~defMethods(interp, "AbortController", proto, "abort:1")
  return interp

::method installBytes class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "ArrayBuffer", 1)
  .JSPlatform~defAccessors(interp, "ArrayBuffer", proto, ,
    "byteLength detached resizable maxByteLength")
  .JSPlatform~defMethods(interp, "ArrayBuffer", proto, "slice:2 resize:1")
  ctor = .JSPlatform~ctorOf(proto)
  .JSPlatform~defStatics(interp, "ArrayBuffer", ctor, "isView:1")
  taMethods = "set:1 subarray:2 slice:2 fill:1 copyWithin:2 " ,
    "reverse sort:1 toReversed toSorted:1 with:2 indexOf:1 " ,
    "lastIndexOf:1 includes:1 join:1 at:1 forEach:1 map:1 " ,
    "filter:1 reduce:1 reduceRight:1 find:1 findIndex:1 " ,
    "findLast:1 findLastIndex:1 every:1 some:1 entries keys " ,
    "values toString toLocaleString"
  do brand over .JSPlatform~typedBrands~makeArray(" ")
    proto = .JSPlatform~installShell(interp, brand, 3)
    .JSPlatform~defAccessors(interp, brand, proto, ,
      "length byteLength byteOffset buffer")
    .JSPlatform~defMethods(interp, brand, proto, taMethods)
    valuesFn = proto~jsGetOwn("values")
    dummy = proto~defineData(.JSSymbol~wellKnown("iterator"), ,
      valuesFn, 1, 0, 1)
    size = .JSPlatform~elemSize(brand)
    dummy = proto~defineData("BYTES_PER_ELEMENT", ,
      .JSNumber~new(size), 0, 0, 0)
    ctor = .JSPlatform~ctorOf(proto)
    dummy = ctor~defineData("BYTES_PER_ELEMENT", ,
      .JSNumber~new(size), 0, 0, 0)
    .JSPlatform~defStatics(interp, brand, ctor, "from:1 of")
  end
  proto = .JSPlatform~installShell(interp, "DataView", 1)
  .JSPlatform~defAccessors(interp, "DataView", proto, ,
    "buffer byteLength byteOffset")
  .JSPlatform~defMethods(interp, "DataView", proto, ,
    "getInt8:1 getUint8:1 getInt16:1 getUint16:1 getInt32:1 " ,
    "getUint32:1 getFloat32:1 getFloat64:1 getBigInt64:1 " ,
    "getBigUint64:1 setInt8:2 setUint8:2 setInt16:2 setUint16:2 " ,
    "setInt32:2 setUint32:2 setFloat32:2 setFloat64:2 " ,
    "setBigInt64:2 setBigUint64:2")
  return interp

::method installUrl class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "URLSearchParams", 1)
  .JSPlatform~defAccessors(interp, "URLSearchParams", proto, "size")
  .JSPlatform~defMethods(interp, "URLSearchParams", proto, ,
    "get:1 getAll:1 set:2 append:2 delete:2 has:2 entries keys " ,
    "values forEach:2 toString sort")
  .JSPlatform~defIterator(interp, "URLSearchParams", proto)
  proto = .JSPlatform~installShell(interp, "URL", 1)
  .JSPlatform~defAccessors(interp, "URL", proto, ,
    "+href +protocol +username +password +host +hostname +port " ,
    "+pathname +search searchParams +hash origin")
  .JSPlatform~defMethods(interp, "URL", proto, "toString toJSON")
  ctor = .JSPlatform~ctorOf(proto)
  .JSPlatform~defStatics(interp, "URL", ctor, "canParse:2 parse:2")
  return interp

::method installHeaders class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "Headers", 1)
  .JSPlatform~defMethods(interp, "Headers", proto, ,
    "get:1 set:2 append:2 delete:1 has:1 entries keys values " ,
    "forEach:2 getSetCookie")
  .JSPlatform~defIterator(interp, "Headers", proto)
  return interp

::method installFormData class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "FormData", 0)
  .JSPlatform~defMethods(interp, "FormData", proto, ,
    "append:3 get:1 getAll:1 set:3 delete:1 has:1 entries keys " ,
    "values forEach:2")
  .JSPlatform~defIterator(interp, "FormData", proto)
  return interp

::method installRequestResponse class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "Request", 1)
  .JSPlatform~defAccessors(interp, "Request", proto, ,
    "url method headers signal bodyUsed mode credentials cache " ,
    "redirect referrer referrerPolicy integrity keepalive " ,
    "destination")
  .JSPlatform~defMethods(interp, "Request", proto, ,
    "text json arrayBuffer clone")
  proto = .JSPlatform~installShell(interp, "Response", 1)
  .JSPlatform~defAccessors(interp, "Response", proto, ,
    "status statusText ok headers url bodyUsed redirected type")
  .JSPlatform~defMethods(interp, "Response", proto, ,
    "text json arrayBuffer clone")
  ctor = .JSPlatform~ctorOf(proto)
  .JSPlatform~defStatics(interp, "Response", ctor, ,
    "json:2 error redirect:2")
  return interp

::method installTextCodec class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "TextEncoder", 0)
  .JSPlatform~defAccessors(interp, "TextEncoder", proto, "encoding")
  .JSPlatform~defMethods(interp, "TextEncoder", proto, ,
    "encode:1 encodeInto:2")
  proto = .JSPlatform~installShell(interp, "TextDecoder", 0)
  .JSPlatform~defAccessors(interp, "TextDecoder", proto, ,
    "encoding fatal ignoreBOM")
  .JSPlatform~defMethods(interp, "TextDecoder", proto, "decode:2")
  return interp

::method installDomException class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "DOMException", 1)
  .JSPlatform~defAccessors(interp, "DOMException", proto, ,
    "name message code")
  .JSPlatform~defMethods(interp, "DOMException", proto, "toString")
  return interp

::method installIntl class unguarded
  use strict arg interp
  proto = .JSPlatform~installShell(interp, "NumberFormat", 0)
  /* NumberFormat is not a global; it lives on Intl. The shell
     declared it, so take it back off the global object. */
  dummy = interp~globalObject~jsDelete("NumberFormat")
  .JSPlatform~defAccessors(interp, "NumberFormat", proto, "format")
  .JSPlatform~defMethods(interp, "NumberFormat", proto, ,
    "formatToParts:1 resolvedOptions")
  proto = .JSPlatform~installShell(interp, "DateTimeFormat", 0)
  dummy = interp~globalObject~jsDelete("DateTimeFormat")
  .JSPlatform~defAccessors(interp, "DateTimeFormat", proto, "format")
  .JSPlatform~defMethods(interp, "DateTimeFormat", proto, ,
    "formatToParts:1 resolvedOptions")
  intl = .JSObject~new(interp~proto("Object"), "Intl")
  dummy = intl~defineData(.JSSymbol~wellKnown("toStringTag"), ,
    .JSString~new("Intl"), 0, 0, 1)
  nfCtor = .JSPlatform~ctorOf(interp~proto("NumberFormat"))
  dtfCtor = .JSPlatform~ctorOf(interp~proto("DateTimeFormat"))
  intl~defineHidden("NumberFormat", nfCtor)
  intl~defineHidden("DateTimeFormat", dtfCtor)
  .JSPlatform~defNativeMethod(interp, intl, "getCanonicalLocales", ,
    "platform.Intl.getCanonicalLocales", 1)
  .JSPlatform~defNativeMethod(interp, intl, "supportedValuesOf", ,
    "platform.Intl.supportedValuesOf", 1)
  interp~declareGlobal("Intl", intl)
  return interp

::method installGlobals class unguarded
  use strict arg interp
  interp~declareGlobal("fetch", ,
    .JSPlatform~makeNative(interp, "fetch", "platform.global.fetch", 1))
  interp~declareGlobal("atob", ,
    .JSPlatform~makeNative(interp, "atob", "platform.global.atob", 1))
  interp~declareGlobal("btoa", ,
    .JSPlatform~makeNative(interp, "btoa", "platform.global.btoa", 1))
  interp~declareGlobal("structuredClone", ,
    .JSPlatform~makeNative(interp, "structuredClone", ,
      "platform.global.structuredClone", 1))
  cryptoProto = .JSObject~new(interp~proto("Object"), "Crypto")
  dummy = interp~addProto("Crypto", cryptoProto)
  dummy = cryptoProto~defineData(.JSSymbol~wellKnown("toStringTag"), ,
    .JSString~new("Crypto"), 0, 0, 1)
  .JSPlatform~defMethods(interp, "Crypto", cryptoProto, ,
    "getRandomValues:1 randomUUID")
  cryptoObj = .JSPlatform~makeInstance(interp, "Crypto", .directory~new)
  interp~declareGlobal("crypto", cryptoObj)
  perfProto = .JSObject~new(interp~proto("Object"), "Performance")
  dummy = interp~addProto("Performance", perfProto)
  dummy = perfProto~defineData(.JSSymbol~wellKnown("toStringTag"), ,
    .JSString~new("Performance"), 0, 0, 1)
  .JSPlatform~defAccessors(interp, "Performance", perfProto, "timeOrigin")
  .JSPlatform~defMethods(interp, "Performance", perfProto, ,
    "now toJSON getEntries getEntriesByType:1 getEntriesByName:1 mark:1 measure:1 clearMarks clearMeasures")
  perfData = .directory~new
  perfData["epochOrigin"] = .JSPlatform~epochMs(interp)
  perfData["elapsedOrigin"] = time("E")
  perfData["lastNow"] = 0
  perfObj = .JSPlatform~makeInstance(interp, "Performance", perfData)
  interp~declareGlobal("performance", perfObj)
  return interp

/* ---- fetcher registry (see header contract) ---- */

::method setFetcher class unguarded
  expose fetchers
  use strict arg interp, fetcher
  if \var("fetchers") then fetchers = .table~new
  fetchers[interp~identityHash] = fetcher
  return fetcher

::method forgetEngine class unguarded
  /* the fetcher knows its page, and the page everything on it */
  expose fetchers
  use strict arg interp
  if var("fetchers") then fetchers~remove(interp~identityHash)
::method fetcherFor class unguarded
  expose fetchers
  use strict arg interp
  if interp~hasMethod("FETCHER") then do
    f = interp~fetcher
    if f~identityHash \== .nil~identityHash then return f
  end
  if \var("fetchers") then return .nil
  if fetchers~hasIndex(interp~identityHash) then do
    return fetchers[interp~identityHash]
  end
  return .nil

/* ---- shared helpers ---- */

/* Every platform native function carries its owning interpreter.
   With several engines in one process, member-call dispatch can
   arrive with the most recently created interpreter instead of
   the one that owns the function/object (observed with
   AbortSignal.timeout scheduling on the wrong engine's timer
   queue), so callNative resolves the real interpreter from the
   function first, then the receiver's data. */
::method makeNative class unguarded
  use arg interp, name, nativeId, arity = 0, constructable = 0
  fn = interp~makeNative(name, nativeId, arity, constructable)
  fn~defineHidden("[[Interp]]", interp)
  return fn

::method resolveInterp class unguarded
  use strict arg interp, thisVal, func
  if func~isA(.JSFunction) then do
    owner = func~jsGetOwn("[[Interp]]")
    if owner~identityHash \== .nil~identityHash then return owner
  end
  data = .JSPlatform~dataOf(thisVal)
  if data~identityHash \== .nil~identityHash then do
    if data~hasIndex("interp") then return data["interp"]
  end
  return interp

::method arg class unguarded
  use strict arg args, idx
  if idx <= args~items then return args[idx]
  return .JSUndefined~instance

::method str class unguarded
  use strict arg v
  return .JSConvert~toStringJS(v)

::method epochMs class unguarded
  use strict arg interp
  numeric digits 17
  if interp~hasMethod("REALNOWMS") then return interp~realNowMs
  parse value date("B") with days
  t = time("L")
  parse var t hh ":" mm ":" ss "." frac
  return ((days * 24 + hh) * 60 + mm) * 60000 + ss * 1000 + ,
    left(frac"000", 3)

::method hasBrand class unguarded
  use strict arg v, brand
  if \v~isA(.JSValue) then return 0
  if \v~isObject then return 0
  brandVal = v~jsGetOwn("[[Brand]]")
  if brandVal~identityHash == .nil~identityHash then return 0
  if \brandVal~isA(.JSString) then return 0
  return brandVal~value == brand

::method brandOf class unguarded
  use strict arg v
  if \v~isA(.JSValue) then return ""
  if \v~isObject then return ""
  brandVal = v~jsGetOwn("[[Brand]]")
  if brandVal~identityHash == .nil~identityHash then return ""
  if \brandVal~isA(.JSString) then return ""
  return brandVal~value

/* Data directory of a branded instance; brands is a word list.
   Throws TypeError naming the label on a wrong receiver. */
::method requireData class unguarded
  use strict arg interp, thisVal, brands, label
  brand = .JSPlatform~brandOf(thisVal)
  if brand \== "" then do
    if wordpos(brand, brands) > 0 then do
      data = thisVal~jsGetOwn("[[PlatformData]]")
      if data~identityHash \== .nil~identityHash then return data
    end
  end
  interp~throwTypeError(label" called on incompatible receiver")

::method dataOf class unguarded
  use strict arg v
  if \v~isA(.JSValue) then return .nil
  if \v~isObject then return .nil
  return v~jsGetOwn("[[PlatformData]]")

::method makeInstance class unguarded
  use arg interp, brand, data, existing = .nil
  if existing~identityHash \== .nil~identityHash then do
    obj = existing
    dummy = obj~setJsClass(brand)
  end
  else do
    proto = interp~proto(brand)
    if proto~identityHash == .nil~identityHash then do
      proto = interp~proto("Object")
    end
    obj = .JSObject~new(proto, brand)
  end
  if \data~hasIndex("interp") then data["interp"] = interp
  obj~defineHidden("[[Brand]]", .JSString~new(brand))
  obj~defineHidden("[[PlatformData]]", data)
  return obj

/* Is thisVal an uninitialised object inheriting from brand's
   prototype? That is the class-super() shape. */
::method isSubclassInstance class unguarded
  use strict arg interp, thisVal, brand
  if \thisVal~isObject then return 0
  if thisVal~jsGetOwn("[[Brand]]")~identityHash \== .nil~identityHash then do
    return 0
  end
  proto = interp~proto(brand)
  if proto~identityHash == .nil~identityHash then return 0
  cur = thisVal~getProto
  do while cur~isObject
    if cur~identityHash == proto~identityHash then return 1
    cur = cur~getProto
  end
  return 0

/* Constructor prologue: enforce new (subclass exception), make or
   initialise the object with the given data directory. */
::method construct class unguarded
  use strict arg interp, thisVal, isNew, brand, data
  if isNew then return .JSPlatform~makeInstance(interp, brand, data)
  if .JSPlatform~isSubclassInstance(interp, thisVal, brand) then do
    return .JSPlatform~makeInstance(interp, brand, data, thisVal)
  end
  interp~throwTypeError("Failed to construct '"brand"': " ,
    "Please use the 'new' operator")

/* DOMException-shaped named error (AbortError and friends). */
::method namedError class unguarded
  use strict arg interp, name, message
  data = .directory~new
  data["name"] = name
  data["message"] = message
  return .JSPlatform~makeInstance(interp, "DOMException", data)

::method throwNamed class unguarded
  use strict arg interp, name, message
  raise syntax 93.900 additional ( ,
    .array~of(.JSPlatform~namedError(interp, name, message)))

::method throwValue class unguarded
  use strict arg v
  raise syntax 93.900 additional (.array~of(v))

/* Option bag access: obj may be undefined/null/non-object. */
::method optGet class unguarded
  use strict arg interp, obj, name
  if \obj~isObject then return .JSUndefined~instance
  return interp~memberGet(obj, name)

::method optString class unguarded
  use strict arg interp, obj, name, defaultVal
  v = .JSPlatform~optGet(interp, obj, name)
  if v~isA(.JSUndefined) then return defaultVal
  return .JSConvert~toStringJS(v)

::method optBool class unguarded
  use strict arg interp, obj, name, defaultVal
  v = .JSPlatform~optGet(interp, obj, name)
  if v~isA(.JSUndefined) then return defaultVal
  return .JSConvert~truthy(v)

::method optNumber class unguarded
  use strict arg interp, obj, name, defaultVal
  v = .JSPlatform~optGet(interp, obj, name)
  if v~isA(.JSUndefined) then return defaultVal
  return .JSConvert~toNumber(v)

::method resolvedPromise class unguarded
  use strict arg interp, value
  p = interp~makePromise
  interp~resolvePromise(p, value)
  return p

::method rejectedPromise class unguarded
  use strict arg interp, reason
  p = interp~makePromise
  interp~rejectPromise(p, reason)
  return p

/* Character at 1-based i, or "" out of range. */
::method charAt class unguarded
  use strict arg s, i
  if i < 1 then return ""
  if i > length(s) then return ""
  return substr(s, i, 1)

::method isAlpha class unguarded
  use strict arg c
  if c == "" then return 0
  return pos(c, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ") > 0

::method isDigit class unguarded
  use strict arg c
  if c == "" then return 0
  return pos(c, "0123456789") > 0

::method isAlnum class unguarded
  use strict arg c
  if .JSPlatform~isAlpha(c) then return 1
  return .JSPlatform~isDigit(c)

/* ---- percent / UTF-8 / base64 byte coding ---- */

/* Percent-encode every byte not in safe (safe includes % when
   existing escapes are to be preserved). */
::method pctEncode class unguarded
  use strict arg s, safe
  out = ""
  do i = 1 to length(s)
    c = substr(s, i, 1)
    if pos(c, safe) > 0 then out = out || c
    else out = out || "%" || c2x(c)
  end
  return out

::method hexVal class unguarded
  use strict arg c
  p = pos(upper(c), "0123456789ABCDEF")
  if p = 0 then return -1
  return p - 1

/* Percent-decode; a stray % stays literal. plusAsSpace for the
   urlencoded form. Returns a byte string. */
::method pctDecode class unguarded
  use strict arg s, plusAsSpace
  out = ""
  i = 1
  do while i <= length(s)
    c = substr(s, i, 1)
    if c == "%" then do
      hi = .JSPlatform~hexVal(.JSPlatform~charAt(s, i + 1))
      lo = .JSPlatform~hexVal(.JSPlatform~charAt(s, i + 2))
      if hi >= 0 then do
        if lo >= 0 then do
          out = out || d2c(hi * 16 + lo)
          i = i + 3
          iterate
        end
      end
      out = out || c
      i = i + 1
    end
    else if c == "+" then do
      if plusAsSpace then out = out || " "
      else out = out || c
      i = i + 1
    end
    else do
      out = out || c
      i = i + 1
    end
  end
  return out

/* Length of the valid UTF-8 sequence starting at i, or 0.
   Rejects overlong forms, surrogates and values past U+10FFFF. */
::method utf8SeqLen class unguarded
  use strict arg s, i
  numeric digits 17
  b0 = c2d(substr(s, i, 1))
  if b0 < 128 then return 1
  if b0 < 194 then return 0
  if b0 < 224 then need = 2
  else if b0 < 240 then need = 3
  else if b0 < 245 then need = 4
  else return 0
  if i + need - 1 > length(s) then return 0
  do j = 1 to need - 1
    bj = c2d(substr(s, i + j, 1))
    if bj < 128 then return 0
    if bj > 191 then return 0
  end
  b1 = c2d(substr(s, i + 1, 1))
  if need = 3 then do
    if b0 = 224 then do
      if b1 < 160 then return 0
    end
    if b0 = 237 then do
      if b1 > 159 then return 0
    end
  end
  if need = 4 then do
    if b0 = 240 then do
      if b1 < 144 then return 0
    end
    if b0 = 244 then do
      if b1 > 143 then return 0
    end
  end
  return need

/* String -> UTF-8 bytes (Rexx array of ints). Valid UTF-8 already
   in the byte string passes through; a lone byte >= 128 is read
   as a Latin-1 code point and encoded properly. */
::method utf8Encode class unguarded
  use strict arg s
  if verify(s, xrange("80"x, "ff"x), "M") = 0 then do
    return .JSPlatform~stringToBytes(s)
  end
  bytes = .array~new
  i = 1
  do while i <= length(s)
    /* bulk-copy the ASCII run */
    rest = substr(s, i)
    hi = verify(rest, xrange("80"x, "ff"x), "M")
    if hi = 0 then do
      do b over .JSPlatform~stringToBytes(rest)
        bytes~append(b)
      end
      leave
    end
    if hi > 1 then do
      do b over .JSPlatform~stringToBytes(left(rest, hi - 1))
        bytes~append(b)
      end
      i = i + hi - 1
      iterate
    end
    n = .JSPlatform~utf8SeqLen(s, i)
    if n > 0 then do
      do j = 0 to n - 1
        bytes~append(c2d(substr(s, i + j, 1)))
      end
      i = i + n
    end
    else do
      b = c2d(substr(s, i, 1))
      bytes~append(192 + trunc(b / 64))
      bytes~append(128 + (b // 64))
      i = i + 1
    end
  end
  return bytes

::method utf8Decode class unguarded
  use strict arg s, fatal
  if verify(s, xrange("80"x, "ff"x), "M") = 0 then return s
  out = ""
  i = 1
  do while i <= length(s)
    rest = substr(s, i)
    hi = verify(rest, xrange("80"x, "ff"x), "M")
    if hi = 0 then do
      out = out || rest
      leave
    end
    if hi > 1 then do
      out = out || left(rest, hi - 1)
      i = i + hi - 1
      iterate
    end
    n = .JSPlatform~utf8SeqLen(s, i)
    if n > 0 then do
      out = out || substr(s, i, n)
      i = i + n
    end
    else do
      if fatal then return .nil
      out = out || "EFBFBD"x
      i = i + 1
      do while i <= length(s)
        b = c2d(substr(s, i, 1))
        if b < 128 then leave
        if b > 191 then leave
        i = i + 1
      end
    end
  end
  return out

::method bytesToString class unguarded
  use strict arg bytes
  buf = .mutableBuffer~new
  do b over bytes
    buf~append(d2c(b))
  end
  return buf~string

::method stringToBytes class unguarded
  use strict arg s
  bytes = .array~new
  do i = 1 to length(s)
    bytes~append(c2d(substr(s, i, 1)))
  end
  return bytes

::method base64Encode class unguarded
  use strict arg s
  /* ooRexx String encodeBase64 is C-implemented bulk. */
  return s~encodeBase64

::method base64Decode class unguarded
  use strict arg s
  /* Forgiving decode: strip ASCII whitespace, validate the
     alphabet, restore padding, then ooRexx decodeBase64 bulk. */
  cleaned = s
  do ws over .array~of("09"x, "0a"x, "0c"x, "0d"x, " ")
    cleaned = changestr(ws, cleaned, "")
  end
  if length(cleaned) // 4 = 1 then return .nil
  pad = 0
  do while length(cleaned) > 0
    if right(cleaned, 1) \== "=" then leave
    pad = pad + 1
    cleaned = left(cleaned, length(cleaned) - 1)
  end
  if pad > 2 then return .nil
  if pos("=", cleaned) > 0 then return .nil
  if length(cleaned) // 4 = 1 then return .nil
  alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" || ,
    "abcdefghijklmnopqrstuvwxyz0123456789+/"
  if verify(cleaned, alphabet) \= 0 then return .nil
  do while length(cleaned) // 4 \= 0
    cleaned = cleaned || "="
  end
  signal on syntax name badB64
  return cleaned~decodeBase64
  badB64:
  return .nil

::method pairAppend class unguarded
  use strict arg entries, name, value
  entry = .directory~new
  entry["name"] = name
  entry["value"] = value
  entry["deleted"] = 0
  entries~append(entry)
  return entries

::method pairSet class unguarded
  use strict arg entries, name, value, caseInsensitive
  found = 0
  do i = 1 to entries~items
    entry = entries[i]
    if \entry["deleted"] then do
      if .JSPlatform~pairNameEq(entry["name"], name, caseInsensitive) then do
        if found then entry["deleted"] = 1
        else do
          entry["name"] = name
          entry["value"] = value
          found = 1
        end
      end
    end
  end
  if \found then dummy = .JSPlatform~pairAppend(entries, name, value)
  return entries

::method pairNameEq class unguarded
  use strict arg a, b, caseInsensitive
  if caseInsensitive then return lower(a) == lower(b)
  return a == b

::method pairGet class unguarded
  use strict arg entries, name, caseInsensitive
  do i = 1 to entries~items
    entry = entries[i]
    if \entry["deleted"] then do
      if .JSPlatform~pairNameEq(entry["name"], name, caseInsensitive) then do
        return entry["value"]
      end
    end
  end
  return .nil

::method pairGetAll class unguarded
  use strict arg entries, name, caseInsensitive
  out = .array~new
  do i = 1 to entries~items
    entry = entries[i]
    if \entry["deleted"] then do
      if .JSPlatform~pairNameEq(entry["name"], name, caseInsensitive) then do
        out~append(entry["value"])
      end
    end
  end
  return out

::method pairHas class unguarded
  use strict arg entries, name, caseInsensitive
  return .JSPlatform~pairGet(entries, name, caseInsensitive) ,
    ~identityHash \== .nil~identityHash

/* Delete by name; when value is not .nil only entries whose value
   stringifies equal go (URLSearchParams/FormData delete(name,
   value)). Returns 1 when something was deleted. */
::method pairDelete class unguarded
  use strict arg interp, entries, name, caseInsensitive, value
  gone = 0
  do i = 1 to entries~items
    entry = entries[i]
    if \entry["deleted"] then do
      if .JSPlatform~pairNameEq(entry["name"], name, caseInsensitive) then do
        drop = 1
        if value~identityHash \== .nil~identityHash then do
          drop = .JSPlatform~pairValueString(entry["value"]) == value
        end
        if drop then do
          entry["deleted"] = 1
          gone = 1
        end
      end
    end
  end
  return gone

::method pairValueString class unguarded
  use strict arg v
  if v~isA(.JSValue) then return .JSConvert~toStringJS(v)
  return v

::method pairLive class unguarded
  use strict arg entries
  out = .array~new
  do i = 1 to entries~items
    if \entries[i]["deleted"] then out~append(entries[i])
  end
  return out

::method pairCount class unguarded
  use strict arg entries
  return .JSPlatform~pairLive(entries)~items

/* Headers view: sorted by name, duplicates comma-joined. Returns
   a Rexx array of directories {name, value} with string values. */
::method pairCombined class unguarded
  use strict arg entries
  names = .array~new
  byName = .directory~new
  do entry over .JSPlatform~pairLive(entries)
    nm = lower(entry["name"])
    if byName~hasIndex(nm) then do
      byName[nm] = byName[nm] || ", " || entry["value"]
    end
    else do
      byName[nm] = entry["value"]
      names~append(nm)
    end
  end
  names~sort
  out = .array~new
  do nm over names
    entry = .directory~new
    entry["name"] = nm
    entry["value"] = byName[nm]
    entry["deleted"] = 0
    out~append(entry)
  end
  return out

/* Snapshot JS items for keys/values/entries iteration. Values are
   wrapped: strings become JSString, JS values pass through. */
::method pairItems class unguarded
  use strict arg interp, liveEntries, what
  items = .array~new
  do entry over liveEntries
    v = entry["value"]
    if \v~isA(.JSValue) then v = .JSString~new(v)
    select
      when what == "keys" then items~append(.JSString~new(entry["name"]))
      when what == "values" then items~append(v)
      otherwise items~append(interp~makeArray( ,
        .array~of(.JSString~new(entry["name"]), v)))
    end
  end
  return items

::method pairForEach class unguarded
  use strict arg interp, thisVal, liveEntries, args, label
  cb = .JSPlatform~arg(args, 1)
  if \cb~isA(.JSFunction) then do
    interp~throwTypeError(label": callback is not a function")
  end
  cbThis = .JSPlatform~arg(args, 2)
  do entry over liveEntries
    v = entry["value"]
    if \v~isA(.JSValue) then v = .JSString~new(v)
    dummy = interp~callFunction(cb, cbThis, ,
      .array~of(v, .JSString~new(entry["name"]), thisVal))
  end
  return .JSUndefined~instance

/* Is v iterable in the JS sense (Symbol.iterator function)? */
::method isIterable class unguarded
  use strict arg interp, v
  if \v~isObject then return 0
  iterFn = interp~memberGet(v, .JSSymbol~wellKnown("iterator"))
  return iterFn~isA(.JSFunction)

/* Fill a pair list from a constructor init: sequence of pairs,
   record, or another pair-list instance. kind is "headers",
   "usp" or "formdata" and controls name/value normalisation via
   the normalisePair callback name. */
::method fillPairs class unguarded
  use strict arg interp, entries, init, kind
  if init~isA(.JSUndefined) then return entries
  if init~isA(.JSNull) then return entries
  if init~isObject then do
    brand = .JSPlatform~brandOf(init)
    if wordpos(brand, "URLSearchParams Headers FormData") > 0 then do
      srcData = .JSPlatform~dataOf(init)
      do entry over .JSPlatform~pairLive(srcData["entries"])
        dummy = .JSPlatform~appendPair(interp, entries, kind, ,
          entry["name"], entry["value"])
      end
      return entries
    end
    if .JSPlatform~isIterable(interp, init) then do
      do entryVal over interp~iterableItems(init)
        if \entryVal~isObject then do
          interp~throwTypeError("Iterator value " ,
            .JSConvert~inspect(entryVal)" is not an entry object")
        end
        pair = interp~iterableItems(entryVal)
        if pair~items \= 2 then do
          interp~throwTypeError("Iterator value " ,
            .JSConvert~inspect(entryVal) ,
            " is not a valid entry sequence")
        end
        dummy = .JSPlatform~appendPair(interp, entries, kind, ,
          pair[1], pair[2])
      end
      return entries
    end
    /* record */
    do k over init~jsKeys
      dummy = .JSPlatform~appendPair(interp, entries, kind, ,
        k, init~jsGet(k))
    end
    return entries
  end
  interp~throwTypeError("The provided value cannot be converted " ,
    "to a sequence")

/* Normalise and append one pair. name/value may be Rexx strings
   or JS values. */
::method appendPair class unguarded
  use strict arg interp, entries, kind, name, value
  if name~isA(.JSValue) then name = .JSConvert~toStringJS(name)
  select
    when kind == "headers" then do
      name = .JSPlatform~normalizeHeaderName(interp, name)
      if value~isA(.JSValue) then value = .JSConvert~toStringJS(value)
      value = .JSPlatform~normalizeHeaderValue(interp, value)
    end
    when kind == "formdata" then do
      if \value~isA(.JSValue) then value = .JSString~new(value)
      else if \value~isA(.JSString) then do
        value = .JSString~new(.JSConvert~toStringJS(value))
      end
    end
    otherwise do
      if value~isA(.JSValue) then value = .JSConvert~toStringJS(value)
    end
  end
  return .JSPlatform~pairAppend(entries, name, value)

::method normalizeHeaderName class unguarded
  use strict arg interp, name
  if name == "" then do
    interp~throwTypeError("Invalid header name: "name)
  end
  tokenChars = "abcdefghijklmnopqrstuvwxyz" || ,
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789" || ,
    "!#$%&'*+-.^_`|~"
  do i = 1 to length(name)
    if pos(substr(name, i, 1), tokenChars) = 0 then do
      interp~throwTypeError("Invalid header name: "name)
    end
  end
  return lower(name)

::method normalizeHeaderValue class unguarded
  use strict arg interp, value
  do i = 1 to length(value)
    c = substr(value, i, 1)
    if c == "00"x then do
      interp~throwTypeError("Invalid header value: "value)
    end
    if c == "0D"x then do
      interp~throwTypeError("Invalid header value: "value)
    end
    if c == "0A"x then do
      interp~throwTypeError("Invalid header value: "value)
    end
  end
  /* strip leading/trailing HTTP whitespace (space/tab) */
  do while length(value) > 0
    c = left(value, 1)
    if c == " " then value = substr(value, 2)
    else if c == "09"x then value = substr(value, 2)
    else leave
  end
  do while length(value) > 0
    c = right(value, 1)
    if c == " " then value = left(value, length(value) - 1)
    else if c == "09"x then value = left(value, length(value) - 1)
    else leave
  end
  return value

/* ---- URL parsing / serialising ----
   A parsed URL is a Rexx directory:
     scheme, hasAuthority, username, password, host, port (string,
     "" when absent/default), path, query (.nil or string),
     fragment (.nil or string), opaque (1 for mailto:-style).
   parseUrl returns .nil for an invalid URL. */

::method isSpecialScheme class unguarded
  use strict arg scheme
  return wordpos(scheme, "http https ws wss ftp file") > 0

::method defaultPort class unguarded
  use strict arg scheme
  select
    when scheme == "http" then return "80"
    when scheme == "ws" then return "80"
    when scheme == "https" then return "443"
    when scheme == "wss" then return "443"
    when scheme == "ftp" then return "21"
    otherwise return ""
  end

::method cleanUrlInput class unguarded
  use strict arg s
  /* remove tab/LF/CR anywhere, strip leading/trailing C0+space */
  out = ""
  do i = 1 to length(s)
    c = substr(s, i, 1)
    if c == "09"x then iterate
    if c == "0A"x then iterate
    if c == "0D"x then iterate
    out = out || c
  end
  do while length(out) > 0
    if c2d(left(out, 1)) > 32 then leave
    out = substr(out, 2)
  end
  do while length(out) > 0
    if c2d(right(out, 1)) > 32 then leave
    out = left(out, length(out) - 1)
  end
  return out

/* Scheme at the start of s: returns directory {scheme, rest} or
   .nil when s does not begin with a scheme. */
::method splitScheme class unguarded
  use strict arg s
  if \.JSPlatform~isAlpha(.JSPlatform~charAt(s, 1)) then return .nil
  i = 2
  do while i <= length(s)
    c = substr(s, i, 1)
    if c == ":" then do
      out = .directory~new
      out["scheme"] = lower(left(s, i - 1))
      out["rest"] = substr(s, i + 1)
      return out
    end
    if .JSPlatform~isAlnum(c) then i = i + 1
    else if pos(c, "+-.") > 0 then i = i + 1
    else return .nil
  end
  return .nil

/* Split path?query#fragment. query/fragment are .nil when absent. */
::method splitQueryFragment class unguarded
  use strict arg s
  out = .directory~new
  out["query"] = .nil
  out["fragment"] = .nil
  hashPos = pos("#", s)
  if hashPos > 0 then do
    out["fragment"] = substr(s, hashPos + 1)
    s = left(s, hashPos - 1)
  end
  qPos = pos("?", s)
  if qPos > 0 then do
    out["query"] = substr(s, qPos + 1)
    s = left(s, qPos - 1)
  end
  out["path"] = s
  return out

::method encodePath class unguarded
  use strict arg s
  safe = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" || ,
    "abcdefghijklmnopqrstuvwxyz0123456789" || ,
    "-._~!$&'()*+,;=:@/%"
  return .JSPlatform~pctEncode(s, safe)

::method encodeQuery class unguarded
  use strict arg s
  safe = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" || ,
    "abcdefghijklmnopqrstuvwxyz0123456789" || ,
    "-._~!$&'()*+,;=:@/?%"
  return .JSPlatform~pctEncode(s, safe)

::method encodeUserinfo class unguarded
  use strict arg s
  safe = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" || ,
    "abcdefghijklmnopqrstuvwxyz0123456789" || ,
    "-._~!$&'()*+,;=:%"
  return .JSPlatform~pctEncode(s, safe)

/* Dot-segment removal. path is the raw (unencoded) path; the
   result is encoded. leadingSlash records the shape. */
::method normalizePath class unguarded
  use strict arg path
  leadingSlash = left(path, 1) == "/"
  trailingSlash = 0
  if path == "" then trailingSlash = 0
  else if right(path, 1) == "/" then trailingSlash = 1
  segments = .array~new
  rest = path
  do while rest \== ""
    slashPos = pos("/", rest)
    if slashPos = 0 then do
      segments~append(rest)
      rest = ""
    end
    else do
      segments~append(left(rest, slashPos - 1))
      rest = substr(rest, slashPos + 1)
      if rest == "" then segments~append("")
    end
  end
  outSegs = .array~new
  idx = 0
  do seg over segments
    idx = idx + 1
    low = lower(seg)
    isDot = 0
    isDotDot = 0
    if low == "." then isDot = 1
    if low == "%2e" then isDot = 1
    if low == ".." then isDotDot = 1
    if low == ".%2e" then isDotDot = 1
    if low == "%2e." then isDotDot = 1
    if low == "%2e%2e" then isDotDot = 1
    if isDotDot then do
      if outSegs~items > 0 then do
        lastSeg = outSegs[outSegs~items]
        if lastSeg \== "" then outSegs~delete(outSegs~items)
      end
      if idx = segments~items then trailingSlash = 1
    end
    else if isDot then do
      if idx = segments~items then trailingSlash = 1
    end
    else if seg == "" then do
      if idx > 1 then do
        if idx < segments~items then outSegs~append("")
      end
    end
    else outSegs~append(.JSPlatform~encodePath(seg))
  end
  out = outSegs~toString("L", "/")
  if leadingSlash then out = "/" || out
  if trailingSlash then do
    if right(out, 1) \== "/" then out = out || "/"
  end
  if out == "" then do
    if leadingSlash then out = "/"
  end
  return out

/* Parse an authority string into data fields; .nil when invalid.
   scheme decides empty-host and default-port rules. */
::method parseAuthority class unguarded
  use strict arg data, authority
  numeric digits 17
  scheme = data["scheme"]
  userinfo = ""
  hostport = authority
  atPos = lastpos("@", authority)
  if atPos > 0 then do
    userinfo = left(authority, atPos - 1)
    hostport = substr(authority, atPos + 1)
  end
  colonPos = pos(":", userinfo)
  if colonPos > 0 then do
    data["username"] = .JSPlatform~encodeUserinfo( ,
      left(userinfo, colonPos - 1))
    data["password"] = .JSPlatform~encodeUserinfo( ,
      substr(userinfo, colonPos + 1))
  end
  else do
    data["username"] = .JSPlatform~encodeUserinfo(userinfo)
    data["password"] = ""
  end
  host = ""
  port = ""
  if left(hostport, 1) == "[" then do
    closePos = pos("]", hostport)
    if closePos = 0 then return .nil
    host = left(hostport, closePos)
    rest = substr(hostport, closePos + 1)
    if rest \== "" then do
      if left(rest, 1) \== ":" then return .nil
      port = substr(rest, 2)
    end
    /* inside brackets: hex, colon, dot only (loose IPv6 check) */
    inner = substr(host, 2, length(host) - 2)
    if inner == "" then return .nil
    do i = 1 to length(inner)
      c = substr(inner, i, 1)
      if pos(c, "0123456789abcdefABCDEF:.") = 0 then return .nil
    end
    host = "[" || lower(inner) || "]"
  end
  else do
    colonCount = 0
    do i = 1 to length(hostport)
      if substr(hostport, i, 1) == ":" then colonCount = colonCount + 1
    end
    if colonCount > 1 then return .nil
    if colonCount = 1 then do
      colonPos = pos(":", hostport)
      host = left(hostport, colonPos - 1)
      port = substr(hostport, colonPos + 1)
    end
    else host = hostport
    do i = 1 to length(host)
      c = substr(host, i, 1)
      if c2d(c) <= 32 then return .nil
      if pos(c, "#/:<>?@[\]^|") > 0 then return .nil
    end
    host = lower(host)
    /* percent-encode non-ASCII host bytes (no IDNA) */
    safe = "abcdefghijklmnopqrstuvwxyz0123456789-._~!$&'()*+,;=%"
    host = .JSPlatform~pctEncode(host, safe)
  end
  if port \== "" then do
    do i = 1 to length(port)
      if \.JSPlatform~isDigit(substr(port, i, 1)) then return .nil
    end
    portNum = port + 0
    if portNum > 65535 then return .nil
    port = portNum
    if port == .JSPlatform~defaultPort(scheme) then port = ""
  end
  if host == "" then do
    if .JSPlatform~isSpecialScheme(scheme) then do
      if scheme \== "file" then return .nil
    end
  end
  data["host"] = host
  data["port"] = port
  data["hasAuthority"] = 1
  return data

::method newUrlData class unguarded
  use strict arg scheme
  data = .directory~new
  data["scheme"] = scheme
  data["hasAuthority"] = 0
  data["username"] = ""
  data["password"] = ""
  data["host"] = ""
  data["port"] = ""
  data["path"] = ""
  data["query"] = .nil
  data["fragment"] = .nil
  data["opaque"] = 0
  return data

::method copyUrlData class unguarded
  use strict arg src
  data = .JSPlatform~newUrlData(src["scheme"])
  do k over .array~of("hasAuthority", "username", "password", ,
      "host", "port", "path", "query", "fragment", "opaque")
    data[k] = src[k]
  end
  return data

/* Parse rest (after scheme:) as authority-form: //authority/path
   with query/fragment already still attached. */
::method parseAuthorityForm class unguarded
  use strict arg data, rest
  /* rest starts with // */
  after = substr(rest, 3)
  endPos = length(after) + 1
  do i = 1 to length(after)
    c = substr(after, i, 1)
    if c == "/" then do
      endPos = i
      leave
    end
    if c == "?" then do
      endPos = i
      leave
    end
    if c == "#" then do
      endPos = i
      leave
    end
    if c == "\" then do
      if .JSPlatform~isSpecialScheme(data["scheme"]) then do
        endPos = i
        leave
      end
    end
  end
  authority = left(after, endPos - 1)
  tail = substr(after, endPos)
  if .JSPlatform~parseAuthority(data, authority) ,
      ~identityHash == .nil~identityHash then return .nil
  if .JSPlatform~isSpecialScheme(data["scheme"]) then do
    tail = translate(tail, "/", "\")
  end
  parts = .JSPlatform~splitQueryFragment(tail)
  path = parts["path"]
  if path == "" then path = "/"
  data["path"] = .JSPlatform~normalizePath(path)
  if data["path"] == "" then data["path"] = "/"
  data["query"] = .JSPlatform~encodeQueryOrNil(parts["query"])
  data["fragment"] = .JSPlatform~encodeQueryOrNil(parts["fragment"])
  return data

::method encodeQueryOrNil class unguarded
  use strict arg s
  if s~identityHash == .nil~identityHash then return .nil
  return .JSPlatform~encodeQuery(s)

/* Absolute parse. Returns data or .nil. */
::method parseAbsoluteUrl class unguarded
  use strict arg s
  split = .JSPlatform~splitScheme(s)
  if split~identityHash == .nil~identityHash then return .nil
  scheme = split["scheme"]
  rest = split["rest"]
  data = .JSPlatform~newUrlData(scheme)
  special = .JSPlatform~isSpecialScheme(scheme)
  if scheme == "file" then do
    if left(rest, 2) == "//" then do
      return .JSPlatform~parseAuthorityForm(data, rest)
    end
    rest2 = translate(rest, "/", "\")
    parts = .JSPlatform~splitQueryFragment(rest2)
    path = parts["path"]
    if left(path, 1) \== "/" then path = "/" || path
    data["hasAuthority"] = 1
    data["host"] = ""
    data["path"] = .JSPlatform~normalizePath(path)
    data["query"] = .JSPlatform~encodeQueryOrNil(parts["query"])
    data["fragment"] = .JSPlatform~encodeQueryOrNil(parts["fragment"])
    return data
  end
  if special then do
    /* http:example.com, http:/example.com, http:\\example.com
       all mean http://example.com/ (special authority slashes) */
    rest2 = translate(rest, "/", "\")
    do while left(rest2, 1) == "/"
      rest2 = substr(rest2, 2)
    end
    return .JSPlatform~parseAuthorityForm(data, "//" || rest2)
  end
  if left(rest, 2) == "//" then do
    return .JSPlatform~parseAuthorityForm(data, rest)
  end
  parts = .JSPlatform~splitQueryFragment(rest)
  if left(parts["path"], 1) == "/" then do
    data["path"] = .JSPlatform~normalizePath(parts["path"])
  end
  else do
    data["opaque"] = 1
    data["path"] = .JSPlatform~encodePath(parts["path"])
  end
  data["query"] = .JSPlatform~encodeQueryOrNil(parts["query"])
  data["fragment"] = .JSPlatform~encodeQueryOrNil(parts["fragment"])
  return data

/* Parse s, resolving against baseData (may be .nil). */
::method parseUrl class unguarded
  use strict arg s, baseData
  s = .JSPlatform~cleanUrlInput(s)
  if .JSPlatform~splitScheme(s)~identityHash \== .nil~identityHash then do
    return .JSPlatform~parseAbsoluteUrl(s)
  end
  if baseData~identityHash == .nil~identityHash then return .nil
  special = .JSPlatform~isSpecialScheme(baseData["scheme"])
  work = s
  if special then work = translate(work, "/", "\")
  if left(work, 2) == "//" then do
    data = .JSPlatform~newUrlData(baseData["scheme"])
    return .JSPlatform~parseAuthorityForm(data, work)
  end
  if work == "" then do
    data = .JSPlatform~copyUrlData(baseData)
    data["fragment"] = .nil
    return data
  end
  if left(work, 1) == "#" then do
    data = .JSPlatform~copyUrlData(baseData)
    data["fragment"] = .JSPlatform~encodeQuery(substr(work, 2))
    return data
  end
  if baseData["opaque"] then return .nil
  parts = .JSPlatform~splitQueryFragment(work)
  data = .JSPlatform~copyUrlData(baseData)
  data["fragment"] = .JSPlatform~encodeQueryOrNil(parts["fragment"])
  if left(work, 1) == "?" then do
    data["query"] = .JSPlatform~encodeQueryOrNil(parts["query"])
    return data
  end
  data["query"] = .JSPlatform~encodeQueryOrNil(parts["query"])
  if left(parts["path"], 1) == "/" then do
    data["path"] = .JSPlatform~normalizePath(parts["path"])
    return data
  end
  /* merge with base path directory */
  basePath = baseData["path"]
  slashPos = lastpos("/", basePath)
  if slashPos > 0 then merged = left(basePath, slashPos) || parts["path"]
  else if baseData["hasAuthority"] then merged = "/" || parts["path"]
  else merged = parts["path"]
  data["path"] = .JSPlatform~normalizePath(merged)
  return data

::method serializeUrl class unguarded
  use strict arg data
  out = data["scheme"] || ":"
  if data["hasAuthority"] then do
    out = out || "//"
    if data["username"] \== "" then do
      out = out || data["username"]
      if data["password"] \== "" then do
        out = out || ":" || data["password"]
      end
      out = out || "@"
    end
    else if data["password"] \== "" then do
      out = out || ":" || data["password"] || "@"
    end
    out = out || data["host"]
    if data["port"] \== "" then out = out || ":" || data["port"]
  end
  out = out || data["path"]
  if data["query"]~identityHash \== .nil~identityHash then do
    out = out || "?" || data["query"]
  end
  if data["fragment"]~identityHash \== .nil~identityHash then do
    out = out || "#" || data["fragment"]
  end
  return out

::method urlOrigin class unguarded
  use strict arg data
  if wordpos(data["scheme"], "http https ws wss ftp") = 0 then do
    return "null"
  end
  out = data["scheme"] || "://" || data["host"]
  if data["port"] \== "" then out = out || ":" || data["port"]
  return out

/* ---- URLSearchParams serialisation ---- */

::method uspParseInto class unguarded
  use strict arg entries, query
  if query~identityHash == .nil~identityHash then return entries
  if query == "" then return entries
  rest = query
  do while rest \== ""
    ampPos = pos("&", rest)
    if ampPos = 0 then do
      piece = rest
      rest = ""
    end
    else do
      piece = left(rest, ampPos - 1)
      rest = substr(rest, ampPos + 1)
      if rest == "" then rest = ""
    end
    if piece == "" then iterate
    eqPos = pos("=", piece)
    if eqPos = 0 then do
      nm = .JSPlatform~pctDecode(piece, 1)
      val = ""
    end
    else do
      nm = .JSPlatform~pctDecode(left(piece, eqPos - 1), 1)
      val = .JSPlatform~pctDecode(substr(piece, eqPos + 1), 1)
    end
    dummy = .JSPlatform~pairAppend(entries, nm, val)
    if ampPos = 0 then leave
  end
  return entries

::method uspSerialize class unguarded
  use strict arg entries
  safe = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" || ,
    "abcdefghijklmnopqrstuvwxyz0123456789*-._"
  parts = .array~new
  do entry over .JSPlatform~pairLive(entries)
    nm = .JSPlatform~pctEncode(entry["name"], safe || " ")
    val = .JSPlatform~pctEncode(entry["value"], safe || " ")
    nm = translate(nm, "+", " ")
    val = translate(val, "+", " ")
    parts~append(nm || "=" || val)
  end
  return parts~toString("L", "&")

/* Keep a URL and its searchParams in step. */
::method urlSyncSearchParams class unguarded
  use strict arg urlData
  spObj = urlData["searchParams"]
  if spObj~identityHash == .nil~identityHash then return urlData
  spData = .JSPlatform~dataOf(spObj)
  spData["entries"] = .array~new
  dummy = .JSPlatform~uspParseInto(spData["entries"], urlData["query"])
  return urlData

::method uspSyncToUrl class unguarded
  use strict arg spData
  urlObj = spData["url"]
  if urlObj~identityHash == .nil~identityHash then return spData
  urlData = .JSPlatform~dataOf(urlObj)
  urlData["query"] = .JSPlatform~uspSerialize(spData["entries"])
  return spData

::method makeUrlObject class unguarded
  use arg interp, data, existing = .nil
  obj = .JSPlatform~makeInstance(interp, "URL", data, existing)
  spData = .directory~new
  spData["entries"] = .array~new
  spData["url"] = obj
  spObj = .JSPlatform~makeInstance(interp, "URLSearchParams", spData)
  data["searchParams"] = spObj
  dummy = .JSPlatform~urlSyncSearchParams(data)
  return obj

/* Replace a URL object's parsed fields in place (href setter),
   preserving the searchParams object identity. */
::method urlReplaceData class unguarded
  use strict arg urlData, newData
  spObj = urlData["searchParams"]
  do k over .array~of("scheme", "hasAuthority", "username", ,
      "password", "host", "port", "path", "query", "fragment", ,
      "opaque")
    urlData[k] = newData[k]
  end
  urlData["searchParams"] = spObj
  dummy = .JSPlatform~urlSyncSearchParams(urlData)
  return urlData

/* ---- Event / EventTarget / Abort ---- */

::method newEventData class unguarded
  use strict arg interp, type, init
  data = .directory~new
  data["type"] = type
  data["bubbles"] = .JSPlatform~optBool(interp, init, "bubbles", 0)
  data["cancelable"] = .JSPlatform~optBool(interp, init, "cancelable", 0)
  data["composed"] = .JSPlatform~optBool(interp, init, "composed", 0)
  data["defaultPrevented"] = 0
  data["stopPropagation"] = 0
  data["stopImmediate"] = 0
  data["target"] = .JSNull~instance
  data["currentTarget"] = .JSNull~instance
  data["eventPhase"] = 0
  data["timeStamp"] = .JSPlatform~epochMs(interp)
  data["dispatching"] = 0
  data["detail"] = .JSNull~instance
  return data

::method makeEvent class unguarded
  use strict arg interp, type
  data = .JSPlatform~newEventData(interp, type, .JSUndefined~instance)
  return .JSPlatform~makeInstance(interp, "Event", data)

::method newListenerData class unguarded
  data = .directory~new
  data["listeners"] = .array~new
  return data

/* Listener options: boolean capture, or {capture, once, passive}. */
::method listenerOptions class unguarded
  use strict arg interp, opt
  out = .directory~new
  out["capture"] = 0
  out["once"] = 0
  out["passive"] = 0
  if opt~isObject then do
    out["capture"] = .JSPlatform~optBool(interp, opt, "capture", 0)
    out["once"] = .JSPlatform~optBool(interp, opt, "once", 0)
    out["passive"] = .JSPlatform~optBool(interp, opt, "passive", 0)
  end
  else out["capture"] = .JSConvert~truthy(opt)
  return out

::method addListener class unguarded
  use strict arg interp, data, type, cb, opt
  if cb~isA(.JSNull) then return data
  if cb~isA(.JSUndefined) then return data
  if \cb~isObject then do
    interp~throwTypeError("The listener must be a function or " ,
      "an object with a handleEvent method")
  end
  opts = .JSPlatform~listenerOptions(interp, opt)
  do entry over data["listeners"]
    if \entry["removed"] then do
      if entry["type"] == type then do
        if entry["cb"]~identityHash == cb~identityHash then do
          if entry["capture"] = opts["capture"] then return data
        end
      end
    end
  end
  entry = .directory~new
  entry["type"] = type
  entry["cb"] = cb
  entry["capture"] = opts["capture"]
  entry["once"] = opts["once"]
  entry["passive"] = opts["passive"]
  entry["removed"] = 0
  entry["onabort"] = 0
  data["listeners"]~append(entry)
  return data

::method removeListener class unguarded
  use strict arg interp, data, type, cb, opt
  opts = .JSPlatform~listenerOptions(interp, opt)
  do entry over data["listeners"]
    if \entry["removed"] then do
      if entry["type"] == type then do
        if entry["cb"]~isObject then do
          if cb~isObject then do
            if entry["cb"]~identityHash == cb~identityHash then do
              if entry["capture"] = opts["capture"] then do
                entry["removed"] = 1
              end
            end
          end
        end
      end
    end
  end
  return data

/* Single-target dispatch. Returns 1 when not default-prevented. */
::method dispatchTo class unguarded
  use strict arg interp, target, eventObj
  targetData = .JSPlatform~requireData(interp, target, ,
    "EventTarget AbortSignal", "dispatchEvent")
  eventData = .JSPlatform~requireData(interp, eventObj, ,
    "Event CustomEvent", "dispatchEvent")
  if eventData["dispatching"] then do
    .JSPlatform~throwNamed(interp, "InvalidStateError", ,
      "The event is already being dispatched")
  end
  eventData["target"] = target
  eventData["currentTarget"] = target
  eventData["eventPhase"] = 2
  eventData["dispatching"] = 1
  snapshot = .array~new
  do entry over targetData["listeners"]
    snapshot~append(entry)
  end
  signal on syntax name dispatchThrew
  do entry over snapshot
    if eventData["stopImmediate"] then leave
    if entry["removed"] then iterate
    if entry["type"] \== eventData["type"] then iterate
    if entry["once"] then entry["removed"] = 1
    cb = entry["cb"]
    if cb~isA(.JSFunction) then do
      dummy = interp~callFunction(cb, target, .array~of(eventObj))
    end
    else do
      handleFn = interp~memberGet(cb, "handleEvent")
      if handleFn~isA(.JSFunction) then do
        dummy = interp~callFunction(handleFn, cb, .array~of(eventObj))
      end
    end
  end
  signal off syntax
  eventData["currentTarget"] = .JSNull~instance
  eventData["eventPhase"] = 0
  eventData["dispatching"] = 0
  return \eventData["defaultPrevented"]
  dispatchThrew:
  cond = condition('O')
  eventData["currentTarget"] = .JSNull~instance
  eventData["eventPhase"] = 0
  eventData["dispatching"] = 0
  raise syntax 93.900 additional (cond["ADDITIONAL"])

::method makeAbortSignal class unguarded
  use strict arg interp
  data = .JSPlatform~newListenerData
  data["aborted"] = 0
  data["reason"] = .JSUndefined~instance
  return .JSPlatform~makeInstance(interp, "AbortSignal", data)

::method abortSignalNow class unguarded
  use arg interp, signalObj, hasReason, reason
  data = .JSPlatform~dataOf(signalObj)
  if data["aborted"] then return signalObj
  data["aborted"] = 1
  if hasReason then data["reason"] = reason
  else do
    data["reason"] = .JSPlatform~namedError(interp, "AbortError", ,
      "The user aborted a request.")
  end
  eventObj = .JSPlatform~makeEvent(interp, "abort")
  dummy = .JSPlatform~dispatchTo(interp, signalObj, eventObj)
  return signalObj

::method signalAborted class unguarded
  use strict arg signalObj
  if \.JSPlatform~hasBrand(signalObj, "AbortSignal") then return 0
  return .JSPlatform~dataOf(signalObj)["aborted"]

::method signalReason class unguarded
  use strict arg signalObj
  return .JSPlatform~dataOf(signalObj)["reason"]

/* ---- ArrayBuffer / typed arrays / DataView ----
   Storage: an ArrayBuffer's data holds "bytes", a Rexx array of
   integers 0..255, fully populated. Every view (typed array or
   DataView) holds the SAME Rexx array object plus "offset" (byte
   offset), "length" (elements for a typed array, bytes for a
   DataView), "byteLength", "buffer" (the ArrayBuffer JS object)
   and "brand", so views alias each other and the buffer exactly.
   Multi-byte elements are little-endian in the buffer (the
   platform byte order on every host this engine targets).
   Indices are NOT accessor properties (that made creating a
   10,000-element array take seconds): JSObject's exotic index
   hook routes integer keys to JSTypedIndexHook, which reads and
   writes elements directly. Descriptors/keys/delete/defineProperty
   for indices are synthesised by the hook. */

::method typedBrands class unguarded
  return "Int8Array Uint8Array Uint8ClampedArray Int16Array " ,
    "Uint16Array Int32Array Uint32Array Float32Array " ,
    "Float64Array BigInt64Array BigUint64Array"

::method isTypedBrand class unguarded
  use strict arg brand
  if brand == "" then return 0
  return wordpos(brand, .JSPlatform~typedBrands) > 0

::method isViewBrand class unguarded
  use strict arg brand
  if brand == "DataView" then return 1
  return .JSPlatform~isTypedBrand(brand)

::method isBigBrand class unguarded
  use strict arg brand
  if brand == "BigInt64Array" then return 1
  return brand == "BigUint64Array"

::method isFloatBrand class unguarded
  use strict arg brand
  if brand == "Float32Array" then return 1
  return brand == "Float64Array"

::method elemSize class unguarded
  use strict arg brand
  select
    when brand == "Int8Array" then return 1
    when brand == "Uint8Array" then return 1
    when brand == "Uint8ClampedArray" then return 1
    when brand == "Int16Array" then return 2
    when brand == "Uint16Array" then return 2
    when brand == "Int32Array" then return 4
    when brand == "Uint32Array" then return 4
    when brand == "Float32Array" then return 4
    when brand == "Float64Array" then return 8
    when brand == "BigInt64Array" then return 8
    when brand == "BigUint64Array" then return 8
    otherwise return 1
  end

/* Signed integer element kinds (BigInt64 included). */
::method isSignedBrand class unguarded
  use strict arg brand
  return wordpos(brand, "Int8Array Int16Array Int32Array " ,
    "BigInt64Array") > 0

::method makeArrayBuffer class unguarded
  use strict arg interp, bytes
  data = .directory~new
  data["bytes"] = bytes
  return .JSPlatform~makeInstance(interp, "ArrayBuffer", data)

::method zeroBytes class unguarded
  use strict arg count
  bytes = .array~new(count)
  if count > 0 then bytes~fill(0)
  return bytes

/* Byte-length ceiling: past this, allocation is a RangeError
   rather than an attempt that would exhaust the VM. */
::method checkByteCap class unguarded
  use strict arg interp, byteLen, what
  numeric digits 20
  if byteLen > 2147483647 then do
    interp~throwError("RangeError", "Invalid " || what" length")
  end
  return byteLen

::method makeTyped class unguarded
  use arg interp, brand, bytes, offset, len, bufferObj, existing = .nil
  data = .directory~new
  data["bytes"] = bytes
  data["offset"] = offset
  data["length"] = len
  data["byteLength"] = len * .JSPlatform~elemSize(brand)
  data["buffer"] = bufferObj
  data["brand"] = brand
  if existing~identityHash == .nil~identityHash then do
    obj = .JSPlatform~makeInstance(interp, brand, data)
  end
  else obj = .JSPlatform~makeInstance(interp, brand, data, existing)
  obj~setIndexHook(.JSTypedIndexHook~instance)
  return obj

::method makeDataView class unguarded
  use arg interp, bytes, offset, byteLen, bufferObj, existing = .nil
  data = .directory~new
  data["bytes"] = bytes
  data["offset"] = offset
  data["length"] = byteLen
  data["byteLength"] = byteLen
  data["buffer"] = bufferObj
  data["brand"] = "DataView"
  if existing~identityHash == .nil~identityHash then do
    return .JSPlatform~makeInstance(interp, "DataView", data)
  end
  return .JSPlatform~makeInstance(interp, "DataView", data, existing)

/* Back-compatible Uint8Array entry points. */
::method makeUint8 class unguarded
  use strict arg interp, bytes, offset, len, bufferObj
  return .JSPlatform~makeTyped(interp, "Uint8Array", bytes, ,
    offset, len, bufferObj)

::method defineTypedIndices class unguarded
  use strict arg interp, obj, len
  /* Indices are served by the exotic index hook (see makeTyped);
     kept as a no-op for callers that still invoke it. */
  obj~setIndexHook(.JSTypedIndexHook~instance)
  return obj

::method defineUint8Indices class unguarded
  use strict arg interp, obj, len
  return .JSPlatform~defineTypedIndices(interp, obj, len)

::method uint8FromBytes class unguarded
  use strict arg interp, bytes
  bufferObj = .JSPlatform~makeArrayBuffer(interp, bytes)
  return .JSPlatform~makeUint8(interp, bytes, 0, bytes~items, bufferObj)

/* Fresh typed array of brand over a copy of byteArray (whose
   length must be a whole number of elements). */
::method typedFromByteCopy class unguarded
  use strict arg interp, brand, byteArray
  size = .JSPlatform~elemSize(brand)
  bufferObj = .JSPlatform~makeArrayBuffer(interp, byteArray)
  return .JSPlatform~makeTyped(interp, brand, byteArray, 0, ,
    byteArray~items % size, bufferObj)

/* Fresh typed array of brand from a Rexx array of JS values,
   converting each element (throws on BigInt/number mismatch). */
::method typedFromValues class unguarded
  use strict arg interp, brand, values
  size = .JSPlatform~elemSize(brand)
  byteLen = values~items * size
  dummy = .JSPlatform~checkByteCap(interp, byteLen, "typed array")
  bytes = .JSPlatform~zeroBytes(byteLen)
  bufferObj = .JSPlatform~makeArrayBuffer(interp, bytes)
  obj = .JSPlatform~makeTyped(interp, brand, bytes, 0, ,
    values~items, bufferObj)
  data = .JSPlatform~dataOf(obj)
  do i = 1 to values~items
    dummy = .JSPlatform~writeElement(data, i - 1, values[i])
  end
  return obj

/* Copy of the view's bytes (typed array or DataView). */
::method viewBytesCopy class unguarded
  use strict arg data
  if data["byteLength"] = 0 then return .array~new
  return data["bytes"]~section(data["offset"] + 1, data["byteLength"])

::method uint8BytesCopy class unguarded
  use strict arg data
  return .JSPlatform~viewBytesCopy(data)

/* Snapshot of element values as a Rexx array of JS values. */
::method elementValues class unguarded
  use strict arg data
  out = .array~new
  do i = 0 to data["length"] - 1
    out~append(.JSPlatform~readElement(data, i))
  end
  return out

/* ---- raw unsigned integer <-> bytes ---- */

/* Assemble size bytes at 0-based bytePos. */
::method readUnsigned class unguarded
  use arg bytes, bytePos, size, littleEndian = 1
  numeric digits 40
  acc = 0
  if littleEndian then do
    do i = size to 1 by -1
      acc = acc * 256 + bytes[bytePos + i]
    end
  end
  else do
    do i = 1 to size
      acc = acc * 256 + bytes[bytePos + i]
    end
  end
  return acc

::method storeUnsigned class unguarded
  use arg bytes, bytePos, size, value, littleEndian = 1
  numeric digits 40
  v = value
  do i = 1 to size
    b = v // 256
    if littleEndian then bytes[bytePos + i] = b
    else bytes[bytePos + size - i + 1] = b
    v = trunc(v / 256)
  end
  return bytes

/* ---- element conversion, read and write ---- */

/* ToUint8Clamp of a JS value. */
::method toClampedByte class unguarded
  use strict arg v
  n = .JSConvert~toNumber(v)
  if n == "NaN" then return 0
  if n == "-Infinity" then return 0
  if n == "Infinity" then return 255
  numeric digits 17
  if n <= 0 then return 0
  if n >= 255 then return 255
  fl = trunc(n)
  diff = n - fl
  if diff > 0.5 then return fl + 1
  if diff < 0.5 then return fl
  /* exact half: round to even */
  if fl // 2 = 1 then return fl + 1
  return fl

::method toByte class unguarded
  use strict arg v
  n = .JSConvert~toNumber(v)
  if n == "NaN" then return 0
  if n == "Infinity" then return 0
  if n == "-Infinity" then return 0
  numeric digits 17
  n = trunc(n)
  m = n // 256
  if m < 0 then m = m + 256
  return m

/* Read element idx (0-based) of a typed array as a JS value. */
::method readElement class unguarded
  use strict arg data, idx
  brand = data["brand"]
  size = .JSPlatform~elemSize(brand)
  bytePos = data["offset"] + idx * size
  bytes = data["bytes"]
  if .JSPlatform~isFloatBrand(brand) then do
    bits = 32
    if size = 8 then bits = 64
    raw = .JSPlatform~readUnsigned(bytes, bytePos, size, 1)
    return .JSNumber~new(.JSPlatform~floatBitsToString(raw, bits))
  end
  numeric digits 40
  raw = .JSPlatform~readUnsigned(bytes, bytePos, size, 1)
  if .JSPlatform~isSignedBrand(brand) then do
    if raw >= 2 ** (size * 8 - 1) then raw = raw - 2 ** (size * 8)
  end
  if .JSPlatform~isBigBrand(brand) then return .JSBigInt~new(raw)
  return .JSNumber~new(raw)

/* Convert v to brand's element type and store at idx. Throws
   TypeError on BigInt/number mismatch, as spec requires. */
::method writeElement class unguarded
  use strict arg data, idx, v
  brand = data["brand"]
  size = .JSPlatform~elemSize(brand)
  bytePos = data["offset"] + idx * size
  bytes = data["bytes"]
  if .JSPlatform~isBigBrand(brand) then do
    big = .JSConvert~toBigInt(v)
    numeric digits max(50, length(big~value) + 10)
    m = big~value // (2 ** 64)
    if m < 0 then m = m + 2 ** 64
    dummy = .JSPlatform~storeUnsigned(bytes, bytePos, 8, m, 1)
    return v
  end
  if brand == "Uint8ClampedArray" then do
    bytes[bytePos + 1] = .JSPlatform~toClampedByte(v)
    return v
  end
  if .JSPlatform~isFloatBrand(brand) then do
    n = .JSConvert~toNumber(v)
    bits = 32
    if size = 8 then bits = 64
    raw = .JSPlatform~encodeFloatString(n, bits)
    dummy = .JSPlatform~storeUnsigned(bytes, bytePos, size, raw, 1)
    return v
  end
  n = .JSConvert~toNumber(v)
  if n == "NaN" then n = 0
  if n == "Infinity" then n = 0
  if n == "-Infinity" then n = 0
  numeric digits 50
  t = trunc(n)
  modulus = 2 ** (size * 8)
  m = t // modulus
  if m < 0 then m = m + modulus
  dummy = .JSPlatform~storeUnsigned(bytes, bytePos, size, m, 1)
  return v

/* Validate a value for brand without storing (fill/with/set
   conversion order): returns a JS value that writeElement can
   store with no further observable conversion. For numbers the
   converted number; for BigInt arrays the BigInt. */
::method convertElement class unguarded
  use strict arg brand, v
  if .JSPlatform~isBigBrand(brand) then do
    return .JSConvert~toBigInt(v)
  end
  return .JSNumber~new(.JSConvert~toNumber(v))

/* Relative index (slice/subarray/fill): negative counts back. */
::method relIndex class unguarded
  use strict arg v, len, defaultVal
  if v~isA(.JSUndefined) then return defaultVal
  n = .JSConvert~toNumber(v)
  if n == "NaN" then n = 0
  if n == "Infinity" then return len
  if n == "-Infinity" then return 0
  numeric digits 17
  n = trunc(n)
  if n < 0 then n = len + n
  if n < 0 then n = 0
  if n > len then n = len
  return n

/* ToIndex: integer >= 0, RangeError on negative or Infinity. */
::method toIndex class unguarded
  use strict arg interp, v, what
  n = .JSConvert~toNumber(v)
  if n == "NaN" then return 0
  if n == "Infinity" then do
    interp~throwError("RangeError", "Invalid " || what)
  end
  if n == "-Infinity" then do
    interp~throwError("RangeError", "Invalid " || what)
  end
  numeric digits 20
  t = trunc(n)
  if t < 0 then do
    interp~throwError("RangeError", "Invalid " || what)
  end
  return t

/* ToIntegerOrInfinity, keeping the infinities as strings. */
::method toIntegerOrInf class unguarded
  use strict arg v
  n = .JSConvert~toNumber(v)
  if n == "NaN" then return 0
  if n == "Infinity" then return "Infinity"
  if n == "-Infinity" then return "-Infinity"
  numeric digits 20
  return trunc(n)

/* Collect an iterable or array-like source into a Rexx array of
   JS values. Caller has established src is an object. */
::method collectValues class unguarded
  use strict arg interp, src
  if .JSPlatform~isIterable(interp, src) then do
    return interp~iterableItems(src)
  end
  count = .JSConvert~toNumber(interp~memberGet(src, "length"))
  if count == "NaN" then count = 0
  if count == "Infinity" then do
    interp~throwError("RangeError", "Invalid typed array length")
  end
  if count == "-Infinity" then count = 0
  numeric digits 20
  count = trunc(count)
  if count < 0 then count = 0
  dummy = .JSPlatform~checkByteCap(interp, count, "typed array")
  out = .array~new
  do i = 0 to count - 1
    out~append(interp~memberGet(src, i))
  end
  return out

/* Live iterator over a typed array: values are read at next()
   time, so mutations between steps are visible, as in spec. */
::method makeTypedIterator class unguarded
  use strict arg interp, data, kind
  state = .directory~new
  state["data"] = data
  state["kind"] = kind
  state["index"] = 0
  iter = interp~makeObject
  iter~defineHidden("[[IterState]]", state)
  nextFn = .JSPlatform~makeNative(interp, "next", ,
    "platform.internal.taIterNext", 0)
  nextFn~defineHidden("[[IterState]]", state)
  dummy = iter~defineData("next", nextFn, 1, 0, 1)
  selfFn = .JSPlatform~makeNative(interp, "[Symbol.iterator]", ,
    "platform.internal.iterSelf", 0)
  selfFn~defineHidden("[[Iterator]]", iter)
  dummy = iter~defineData(.JSSymbol~wellKnown("iterator"), ,
    selfFn, 1, 0, 1)
  return iter

/* Default element ordering: numeric ascending, NaN last,
   -0 before +0, BigInt by value. Returns -1/0/1. */
::method compareElements class unguarded
  use strict arg a, b
  if a~isA(.JSBigInt) then do
    return .JSConvert~bigIntCompare(a~value, b~value)
  end
  av = .JSConvert~toNumberPrimitive(a)
  bv = .JSConvert~toNumberPrimitive(b)
  if av == "NaN" then do
    if bv == "NaN" then return 0
    return 1
  end
  if bv == "NaN" then return -1
  if av == "-Infinity" then do
    if bv == "-Infinity" then return 0
    return -1
  end
  if bv == "-Infinity" then return 1
  if av == "Infinity" then do
    if bv == "Infinity" then return 0
    return 1
  end
  if bv == "Infinity" then return -1
  numeric digits 20
  if av < bv then return -1
  if av > bv then return 1
  /* equal: -0 sorts before +0 */
  if a~isNegZero then do
    if \b~isNegZero then return -1
  end
  if b~isNegZero then do
    if \a~isNegZero then return 1
  end
  return 0

/* Stable merge sort of a Rexx array of JS element values.
   cmpFn is .nil for the default ordering. */
::method sortValues class unguarded
  use strict arg interp, values, cmpFn
  if values~items <= 1 then return values
  half = values~items % 2
  leftPart = .array~new
  rightPart = .array~new
  do i = 1 to half
    leftPart~append(values[i])
  end
  do i = half + 1 to values~items
    rightPart~append(values[i])
  end
  leftPart = .JSPlatform~sortValues(interp, leftPart, cmpFn)
  rightPart = .JSPlatform~sortValues(interp, rightPart, cmpFn)
  out = .array~new
  li = 1
  ri = 1
  do while li <= leftPart~items
    if ri > rightPart~items then leave
    a = leftPart[li]
    b = rightPart[ri]
    if cmpFn~identityHash == .nil~identityHash then do
      cmp = .JSPlatform~compareElements(a, b)
    end
    else do
      cmpOut = .JSConvert~toNumber(interp~callFunction(cmpFn, ,
        .JSUndefined~instance, .array~of(a, b)))
      if cmpOut == "NaN" then cmp = 0
      else if cmpOut == "Infinity" then cmp = 1
      else if cmpOut == "-Infinity" then cmp = -1
      else if cmpOut < 0 then cmp = -1
      else if cmpOut > 0 then cmp = 1
      else cmp = 0
    end
    if cmp <= 0 then do
      out~append(a)
      li = li + 1
    end
    else do
      out~append(b)
      ri = ri + 1
    end
  end
  do i = li to leftPart~items
    out~append(leftPart[i])
  end
  do i = ri to rightPart~items
    out~append(rightPart[i])
  end
  return out

/* Sort data in place: sort an index permutation by element
   value, then permute the raw bytes. Avoids re-encoding every
   element (Float64 encode/decode is the expensive part) and
   preserves exact bit patterns, including NaN payloads. */
::method sortData class unguarded
  use strict arg interp, data, cmpFn
  values = .JSPlatform~elementValues(data)
  len = data["length"]
  if len <= 1 then return data
  indices = .array~new
  do i = 1 to len
    indices~append(i)
  end
  indices = .JSPlatform~sortIndices(interp, values, indices, cmpFn)
  size = .JSPlatform~elemSize(data["brand"])
  bytes = data["bytes"]
  offset = data["offset"]
  old = bytes~section(offset + 1, data["byteLength"])
  do pos = 1 to len
    srcPos = indices[pos]
    do b = 1 to size
      bytes[offset + (pos - 1) * size + b] = old[(srcPos - 1) * size + b]
    end
  end
  return data

/* Stable merge sort of 1-based indices into values. */
::method sortIndices class unguarded
  use strict arg interp, values, indices, cmpFn
  if indices~items <= 1 then return indices
  half = indices~items % 2
  leftPart = indices~section(1, half)
  rightPart = indices~section(half + 1, indices~items - half)
  leftPart = .JSPlatform~sortIndices(interp, values, leftPart, cmpFn)
  rightPart = .JSPlatform~sortIndices(interp, values, rightPart, cmpFn)
  out = .array~new
  li = 1
  ri = 1
  do while li <= leftPart~items
    if ri > rightPart~items then leave
    a = values[leftPart[li]]
    b = values[rightPart[ri]]
    if cmpFn~identityHash == .nil~identityHash then do
      cmp = .JSPlatform~compareElements(a, b)
    end
    else do
      cmpOut = .JSConvert~toNumber(interp~callFunction(cmpFn, ,
        .JSUndefined~instance, .array~of(a, b)))
      if cmpOut == "NaN" then cmp = 0
      else if cmpOut == "Infinity" then cmp = 1
      else if cmpOut == "-Infinity" then cmp = -1
      else if cmpOut < 0 then cmp = -1
      else if cmpOut > 0 then cmp = 1
      else cmp = 0
    end
    if cmp <= 0 then do
      out~append(leftPart[li])
      li = li + 1
    end
    else do
      out~append(rightPart[ri])
      ri = ri + 1
    end
  end
  do i = li to leftPart~items
    out~append(leftPart[i])
  end
  do i = ri to rightPart~items
    out~append(rightPart[i])
  end
  return out

::method elementEquals class unguarded
  use strict arg search, elem, sameValueZero
  if elem~isA(.JSBigInt) then do
    if \search~isA(.JSBigInt) then return 0
    return search~value == elem~value
  end
  if \search~isA(.JSNumber) then return 0
  sv = .JSConvert~toNumberPrimitive(search)
  ev = .JSConvert~toNumberPrimitive(elem)
  if sv == "NaN" then do
    if \sameValueZero then return 0
    return ev == "NaN"
  end
  if ev == "NaN" then return 0
  if sv == "Infinity" then return ev == "Infinity"
  if sv == "-Infinity" then return ev == "-Infinity"
  if ev == "Infinity" then return 0
  if ev == "-Infinity" then return 0
  numeric digits 20
  return sv = ev

/* ---- IEEE 754 binary32/binary64 <-> decimal string ----
   The engine's numbers are decimal strings, so float elements
   need exact conversion both ways. Encoding rounds the decimal
   value to the nearest binary float, ties to even, with
   subnormals. Decoding produces the exact binary value, then
   the shortest decimal string that encodes back to the same
   binary64 -- so a Float64Array holding 0.1 reads back as the
   number 0.1, and a Float32Array holding 0.1 reads back as
   0.10000000149011612, exactly as in a binary engine. All
   arithmetic is ooRexx arbitrary-precision decimal on integer
   mantissas; results are cached by bit pattern / input string. */

::method floatCacheGet class unguarded
  expose floatCache
  use strict arg key
  if \var("floatCache") then floatCache = .table~new
  if floatCache~hasIndex(key) then return floatCache[key]
  return .nil

::method floatCachePut class unguarded
  expose floatCache
  use strict arg key, value
  if \var("floatCache") then floatCache = .table~new
  floatCache[key] = value
  return value

/* Split a decimal string into sign / digits / exp10 with
   value = digits * 10^exp10, digits stripped of leading and
   trailing zeros ("" for zero). Handles exponent notation. */
::method decimalParts class unguarded
  use strict arg s
  out = .directory~new
  sign = 0
  t = strip(s)
  if left(t, 1) == "-" then do
    sign = 1
    t = substr(t, 2)
  end
  else if left(t, 1) == "+" then t = substr(t, 2)
  expPart = 0
  ePos = pos("E", upper(t))
  if ePos > 0 then do
    expPart = substr(t, ePos + 1) + 0
    t = left(t, ePos - 1)
  end
  dotPos = pos(".", t)
  if dotPos > 0 then do
    intPart = left(t, dotPos - 1)
    fracPart = substr(t, dotPos + 1)
  end
  else do
    intPart = t
    fracPart = ""
  end
  digits = intPart || fracPart
  exp10 = expPart - length(fracPart)
  do while length(digits) > 0
    if left(digits, 1) \== "0" then leave
    digits = substr(digits, 2)
  end
  do while length(digits) > 0
    if right(digits, 1) \== "0" then leave
    digits = left(digits, length(digits) - 1)
    exp10 = exp10 + 1
  end
  out["sign"] = sign
  out["digits"] = digits
  out["exp10"] = exp10
  return out

/* Plain (non-exponent) decimal string for sign/digits/exp10. */
::method digitsToPlain class unguarded
  use strict arg sign, digits, exp10
  if digits == "" then do
    if sign then return "-0"
    return "0"
  end
  if exp10 >= 0 then do
    body = digits || copies("0", exp10)
  end
  else do
    pointPos = length(digits) + exp10
    if pointPos > 0 then do
      body = left(digits, pointPos) || "." || substr(digits, pointPos + 1)
    end
    else body = "0." || copies("0", -pointPos) || digits
    do while right(body, 1) == "0"
      body = left(body, length(body) - 1)
    end
    if right(body, 1) == "." then body = left(body, length(body) - 1)
  end
  if sign then return "-"body
  return body

/* Compare digits*10^exp10 against 2^e: -1, 0 or 1. */
::method compareDecimalPow2 class unguarded
  use strict arg digits, exp10, e
  numeric digits max(80, length(digits) + abs(exp10) + abs(e) + 20)
  leftSide = digits + 0
  rightSide = 1
  if exp10 >= 0 then leftSide = leftSide * (10 ** exp10)
  else rightSide = rightSide * (10 ** (-exp10))
  if e >= 0 then rightSide = rightSide * (2 ** e)
  else leftSide = leftSide * (2 ** (-e))
  if leftSide < rightSide then return -1
  if leftSide > rightSide then return 1
  return 0

/* Encode a JS number string ("NaN", "Infinity", "-0", decimal)
   as an unsigned IEEE 754 bit pattern integer, bits 32 or 64. */
::method encodeFloatString class unguarded
  use strict arg s, bits
  cacheKey = "e"bits":"s
  cached = .JSPlatform~floatCacheGet(cacheKey)
  if cached~identityHash \== .nil~identityHash then return cached
  if bits = 32 then do
    p = 24
    emin = -126
    emax = 127
    expBits = 8
  end
  else do
    p = 53
    emin = -1022
    emax = 1023
    expBits = 11
  end
  numeric digits 40
  signBit = 2 ** (bits - 1)
  infBits = (2 ** expBits - 1) * (2 ** (p - 1))
  if s == "NaN" then do
    raw = infBits + 2 ** (p - 2)
    return .JSPlatform~floatCachePut(cacheKey, raw)
  end
  if s == "Infinity" then do
    return .JSPlatform~floatCachePut(cacheKey, infBits)
  end
  if s == "-Infinity" then do
    return .JSPlatform~floatCachePut(cacheKey, signBit + infBits)
  end
  parts = .JSPlatform~decimalParts(s)
  sign = parts["sign"]
  digits = parts["digits"]
  exp10 = parts["exp10"]
  if digits == "" then do
    return .JSPlatform~floatCachePut(cacheKey, sign * signBit)
  end
  /* value lies in [10^(decExp-1), 10^decExp) */
  decExp = length(digits) + exp10
  if bits = 64 then do
    if decExp > 309 then do
      return .JSPlatform~floatCachePut(cacheKey, ,
        sign * signBit + infBits)
    end
    if decExp < -323 then do
      return .JSPlatform~floatCachePut(cacheKey, sign * signBit)
    end
  end
  else do
    if decExp > 39 then do
      return .JSPlatform~floatCachePut(cacheKey, ,
        sign * signBit + infBits)
    end
    if decExp < -45 then do
      return .JSPlatform~floatCachePut(cacheKey, sign * signBit)
    end
  end
  /* binary exponent e with 2^e <= value < 2^(e+1) */
  e = trunc((decExp - 1) * 3321928 / 1000000)
  do while .JSPlatform~compareDecimalPow2(digits, exp10, e) < 0
    e = e - 1
  end
  do while .JSPlatform~compareDecimalPow2(digits, exp10, e + 1) >= 0
    e = e + 1
  end
  if e >= emin then q = e - (p - 1)
  else q = emin - (p - 1)
  /* mantissa = round(value / 2^q), ties to even */
  numeric digits max(80, length(digits) + abs(exp10) + abs(q) + 20)
  num = digits + 0
  den = 1
  if exp10 >= 0 then num = num * (10 ** exp10)
  else den = den * (10 ** (-exp10))
  if q >= 0 then den = den * (2 ** q)
  else num = num * (2 ** (-q))
  mant = trunc(num / den)
  rem = num - mant * den
  twice = rem * 2
  if twice > den then mant = mant + 1
  else if twice = den then do
    if mant // 2 = 1 then mant = mant + 1
  end
  numeric digits 40
  if mant = 2 ** p then do
    mant = mant % 2
    e = e + 1
  end
  if e > emax then do
    return .JSPlatform~floatCachePut(cacheKey, ,
      sign * signBit + infBits)
  end
  if e >= emin then do
    expField = e + emax
    frac = mant - 2 ** (p - 1)
  end
  else if mant >= 2 ** (p - 1) then do
    /* rounded up out of the subnormals to the smallest normal */
    expField = 1
    frac = mant - 2 ** (p - 1)
  end
  else do
    expField = 0
    frac = mant
  end
  raw = sign * signBit + expField * (2 ** (p - 1)) + frac
  return .JSPlatform~floatCachePut(cacheKey, raw)

/* Exact plain decimal string for mant * 2^q (mant >= 0). */
::method exactDecimal class unguarded
  use strict arg mant, q
  numeric digits max(80, length(mant) + abs(q) + 20)
  if q >= 0 then return mant * (2 ** q)
  scaled = mant * (5 ** (-q))
  digits = scaled
  return .JSPlatform~digitsToPlain(0, digits, q)

/* Round a decimal string to sig significant digits (nearest,
   ties to even), returned as a plain decimal string. */
::method roundSigDecimal class unguarded
  use strict arg s, sig
  parts = .JSPlatform~decimalParts(s)
  digits = parts["digits"]
  exp10 = parts["exp10"]
  if length(digits) <= sig then do
    return .JSPlatform~digitsToPlain(parts["sign"], digits, exp10)
  end
  keep = left(digits, sig)
  rest = substr(digits, sig + 1)
  exp10 = exp10 + length(rest)
  half = "5" || copies("0", length(rest) - 1)
  roundUp = 0
  if .JSConvert~stringCompare(rest, half) > 0 then roundUp = 1
  else if rest == half then do
    if right(keep, 1) // 2 = 1 then roundUp = 1
  end
  if roundUp then do
    numeric digits sig + 5
    keep = keep + 1
    if length(keep) > sig then do
      keep = left(keep, sig)
      exp10 = exp10 + 1
    end
  end
  return .JSPlatform~digitsToPlain(parts["sign"], keep, exp10)

/* Decode an unsigned IEEE 754 bit pattern to the JS number
   string a binary engine would hold: shortest decimal that
   round-trips through binary64. */
::method floatBitsToString class unguarded
  use strict arg raw, bits
  cacheKey = "d"bits":"raw
  cached = .JSPlatform~floatCacheGet(cacheKey)
  if cached~identityHash \== .nil~identityHash then return cached
  if bits = 32 then do
    p = 24
    emin = -126
    expBits = 8
  end
  else do
    p = 53
    emin = -1022
    expBits = 11
  end
  numeric digits 40
  sign = 0
  rest = raw
  if rest >= 2 ** (bits - 1) then do
    sign = 1
    rest = rest - 2 ** (bits - 1)
  end
  expField = trunc(rest / (2 ** (p - 1)))
  frac = rest - expField * (2 ** (p - 1))
  if expField = 2 ** expBits - 1 then do
    if frac \= 0 then do
      return .JSPlatform~floatCachePut(cacheKey, "NaN")
    end
    if sign then do
      return .JSPlatform~floatCachePut(cacheKey, "-Infinity")
    end
    return .JSPlatform~floatCachePut(cacheKey, "Infinity")
  end
  if expField = 0 then do
    if frac = 0 then do
      if sign then return .JSPlatform~floatCachePut(cacheKey, "-0")
      return .JSPlatform~floatCachePut(cacheKey, "0")
    end
    mant = frac
    q = emin - (p - 1)
  end
  else do
    mant = frac + 2 ** (p - 1)
    bias = 127
    if bits = 64 then bias = 1023
    q = expField - bias - (p - 1)
  end
  exact = .JSPlatform~exactDecimal(mant, q)
  if sign then exact = "-"exact
  if bits = 64 then target = raw
  else target = .JSPlatform~encodeFloatString(exact, 64)
  do sig = 1 to 17
    cand = .JSPlatform~roundSigDecimal(exact, sig)
    if .JSPlatform~encodeFloatString(cand, 64) = target then do
      return .JSPlatform~floatCachePut(cacheKey, ,
        .JSPlatform~jsNumberString(cand))
    end
  end
  return .JSPlatform~floatCachePut(cacheKey, ,
    .JSPlatform~jsNumberString(exact))

/* Plain decimal string -> the string form JSNumber should hold:
   exponent notation outside [1e-6, 1e21), as JS prints it, so
   the engine's formatNumber renders large/small float element
   values correctly instead of with trailing-zero mantissas. */
::method jsNumberString class unguarded
  use strict arg plain
  parts = .JSPlatform~decimalParts(plain)
  digits = parts["digits"]
  if digits == "" then return plain
  decExp = length(digits) + parts["exp10"]
  if decExp < 22 then do
    if decExp > -6 then return plain
  end
  mant = left(digits, 1)
  if length(digits) > 1 then do
    mant = mant || "." || substr(digits, 2)
  end
  expo = decExp - 1
  if expo >= 0 then expoText = "E+"expo
  else expoText = "E"expo
  if parts["sign"] then return "-"mant || expoText
  return mant || expoText

/* ---- Request / Response bodies ---- */

/* Body init -> directory {body (string or .nil), contentType}.
   Accepts string, URLSearchParams, FormData, Uint8Array,
   ArrayBuffer, null/undefined; anything else stringifies. */
::method bodyFromInit class unguarded
  use strict arg interp, v
  out = .directory~new
  out["body"] = .nil
  out["contentType"] = ""
  if v~isA(.JSUndefined) then return out
  if v~isA(.JSNull) then return out
  if v~isA(.JSString) then do
    out["body"] = v~value
    out["contentType"] = "text/plain;charset=UTF-8"
    return out
  end
  brand = .JSPlatform~brandOf(v)
  select
    when brand == "URLSearchParams" then do
      out["body"] = .JSPlatform~uspSerialize( ,
        .JSPlatform~dataOf(v)["entries"])
      out["contentType"] = "application/x-www-form-urlencoded;charset=UTF-8"
    end
    when brand == "FormData" then do
      fdEntries = .array~new
      do entry over .JSPlatform~pairLive(.JSPlatform~dataOf(v)["entries"])
        dummy = .JSPlatform~pairAppend(fdEntries, entry["name"], ,
          .JSPlatform~pairValueString(entry["value"]))
      end
      out["body"] = .JSPlatform~uspSerialize(fdEntries)
      out["contentType"] = "application/x-www-form-urlencoded;charset=UTF-8"
    end
    when .JSPlatform~isViewBrand(brand) then do
      out["body"] = .JSPlatform~bytesToString( ,
        .JSPlatform~viewBytesCopy(.JSPlatform~dataOf(v)))
    end
    when brand == "ArrayBuffer" then do
      out["body"] = .JSPlatform~bytesToString( ,
        .JSPlatform~dataOf(v)["bytes"])
    end
    otherwise do
      out["body"] = .JSConvert~toStringJS(v)
      out["contentType"] = "text/plain;charset=UTF-8"
    end
  end
  return out

::method makeHeadersObject class unguarded
  use strict arg interp, init
  data = .directory~new
  data["entries"] = .array~new
  obj = .JSPlatform~makeInstance(interp, "Headers", data)
  if init~identityHash \== .nil~identityHash then do
    dummy = .JSPlatform~fillPairs(interp, data["entries"], init, "headers")
  end
  return obj

::method cloneHeaders class unguarded
  use strict arg interp, headersObj
  return .JSPlatform~makeHeadersObject(interp, headersObj)

::method headersSetDefault class unguarded
  use strict arg headersObj, name, value
  if value == "" then return headersObj
  data = .JSPlatform~dataOf(headersObj)
  if \.JSPlatform~pairHas(data["entries"], name, 1) then do
    dummy = .JSPlatform~pairAppend(data["entries"], name, value)
  end
  return headersObj

::method statusTextFor class unguarded
  use strict arg status
  select
    when status = 100 then return "Continue"
    when status = 101 then return "Switching Protocols"
    when status = 200 then return "OK"
    when status = 201 then return "Created"
    when status = 202 then return "Accepted"
    when status = 203 then return "Non-Authoritative Information"
    when status = 204 then return "No Content"
    when status = 205 then return "Reset Content"
    when status = 206 then return "Partial Content"
    when status = 301 then return "Moved Permanently"
    when status = 302 then return "Found"
    when status = 303 then return "See Other"
    when status = 304 then return "Not Modified"
    when status = 307 then return "Temporary Redirect"
    when status = 308 then return "Permanent Redirect"
    when status = 400 then return "Bad Request"
    when status = 401 then return "Unauthorized"
    when status = 403 then return "Forbidden"
    when status = 404 then return "Not Found"
    when status = 405 then return "Method Not Allowed"
    when status = 408 then return "Request Timeout"
    when status = 409 then return "Conflict"
    when status = 410 then return "Gone"
    when status = 418 then return "I'm a teapot"
    when status = 422 then return "Unprocessable Entity"
    when status = 429 then return "Too Many Requests"
    when status = 500 then return "Internal Server Error"
    when status = 501 then return "Not Implemented"
    when status = 502 then return "Bad Gateway"
    when status = 503 then return "Service Unavailable"
    when status = 504 then return "Gateway Timeout"
    otherwise return ""
  end

::method normalizeMethod class unguarded
  use strict arg interp, method
  upper = upper(method)
  if wordpos(upper, "DELETE GET HEAD OPTIONS POST PUT") > 0 then do
    return upper
  end
  if method == "" then do
    interp~throwTypeError("Invalid request method: "method)
  end
  do i = 1 to length(method)
    c = substr(method, i, 1)
    if c2d(c) <= 32 then do
      interp~throwTypeError("Invalid request method: "method)
    end
  end
  return method

/* Build Request data from (input, init). Throws TypeError on a
   bad URL / GET-with-body, as the constructor does. */
::method buildRequestData class unguarded
  use strict arg interp, input, init
  data = .directory~new
  data["url"] = ""
  data["method"] = "GET"
  data["headers"] = .JSPlatform~makeHeadersObject(interp, .nil)
  data["body"] = .nil
  data["bodyUsed"] = 0
  data["signal"] = .JSPlatform~makeAbortSignal(interp)
  data["mode"] = "cors"
  data["credentials"] = "same-origin"
  data["cache"] = "default"
  data["redirect"] = "follow"
  data["referrer"] = ""
  data["referrerPolicy"] = ""
  data["integrity"] = ""
  data["keepalive"] = 0
  data["destination"] = ""
  bodyInit = .JSUndefined~instance
  hasBodyInit = 0
  if .JSPlatform~hasBrand(input, "Request") then do
    src = .JSPlatform~dataOf(input)
    if src["bodyUsed"] then do
      interp~throwTypeError("Cannot construct a Request with a " ,
        "Request object that has already been used")
    end
    data["url"] = src["url"]
    data["method"] = src["method"]
    data["headers"] = .JSPlatform~cloneHeaders(interp, src["headers"])
    data["body"] = src["body"]
    data["signal"] = src["signal"]
    data["mode"] = src["mode"]
    data["credentials"] = src["credentials"]
    data["cache"] = src["cache"]
    data["redirect"] = src["redirect"]
    data["referrer"] = src["referrer"]
    data["integrity"] = src["integrity"]
    data["keepalive"] = src["keepalive"]
  end
  else do
    urlStr = .JSConvert~toStringJS(input)
    parsed = .JSPlatform~parseUrl(urlStr, .nil)
    if parsed~identityHash == .nil~identityHash then do
      interp~throwTypeError("Invalid URL: "urlStr)
    end
    data["url"] = .JSPlatform~serializeUrl(parsed)
  end
  if init~isObject then do
    methodVal = .JSPlatform~optGet(interp, init, "method")
    if \methodVal~isA(.JSUndefined) then do
      data["method"] = .JSPlatform~normalizeMethod(interp, ,
        .JSConvert~toStringJS(methodVal))
    end
    headersVal = .JSPlatform~optGet(interp, init, "headers")
    if \headersVal~isA(.JSUndefined) then do
      data["headers"] = .JSPlatform~makeHeadersObject(interp, headersVal)
    end
    signalVal = .JSPlatform~optGet(interp, init, "signal")
    if \signalVal~isA(.JSUndefined) then do
      if \.JSPlatform~hasBrand(signalVal, "AbortSignal") then do
        if \signalVal~isA(.JSNull) then do
          interp~throwTypeError("The provided value is not of " ,
            "type 'AbortSignal'")
        end
      end
      if .JSPlatform~hasBrand(signalVal, "AbortSignal") then do
        data["signal"] = signalVal
      end
    end
    do field over .array~of("mode", "credentials", "cache", ,
        "redirect", "referrer", "referrerPolicy", "integrity")
      fv = .JSPlatform~optGet(interp, init, field)
      if \fv~isA(.JSUndefined) then do
        data[field] = .JSConvert~toStringJS(fv)
      end
    end
    keepVal = .JSPlatform~optGet(interp, init, "keepalive")
    if \keepVal~isA(.JSUndefined) then do
      data["keepalive"] = .JSConvert~truthy(keepVal)
    end
    bodyInit = .JSPlatform~optGet(interp, init, "body")
    if \bodyInit~isA(.JSUndefined) then hasBodyInit = 1
  end
  if hasBodyInit then do
    bodyInfo = .JSPlatform~bodyFromInit(interp, bodyInit)
    data["body"] = bodyInfo["body"]
    dummy = .JSPlatform~headersSetDefault(data["headers"], ,
      "content-type", bodyInfo["contentType"])
  end
  if data["body"]~identityHash \== .nil~identityHash then do
    if data["method"] == "GET" then do
      interp~throwTypeError("Request with GET/HEAD method cannot " ,
        "have body")
    end
    if data["method"] == "HEAD" then do
      interp~throwTypeError("Request with GET/HEAD method cannot " ,
        "have body")
    end
  end
  return data

::method buildResponseData class unguarded
  use strict arg interp, bodyVal, init
  data = .directory~new
  data["status"] = 200
  data["statusText"] = ""
  data["headers"] = .JSPlatform~makeHeadersObject(interp, .nil)
  data["url"] = ""
  data["redirected"] = 0
  data["type"] = "default"
  data["body"] = .nil
  data["bodyUsed"] = 0
  if init~isObject then do
    statusVal = .JSPlatform~optGet(interp, init, "status")
    if \statusVal~isA(.JSUndefined) then do
      statusNum = .JSConvert~toNumber(statusVal)
      if statusNum = "NaN" then statusNum = 0
      numeric digits 17
      statusNum = trunc(statusNum)
      if statusNum < 200 then do
        interp~throwError("RangeError", "The status provided (" ,
          statusNum") is outside the range [200, 599]")
      end
      if statusNum > 599 then do
        interp~throwError("RangeError", "The status provided (" ,
          statusNum") is outside the range [200, 599]")
      end
      data["status"] = statusNum
    end
    textVal = .JSPlatform~optGet(interp, init, "statusText")
    if \textVal~isA(.JSUndefined) then do
      data["statusText"] = .JSConvert~toStringJS(textVal)
    end
    headersVal = .JSPlatform~optGet(interp, init, "headers")
    if \headersVal~isA(.JSUndefined) then do
      data["headers"] = .JSPlatform~makeHeadersObject(interp, headersVal)
    end
  end
  bodyInfo = .JSPlatform~bodyFromInit(interp, bodyVal)
  if bodyInfo["body"]~identityHash \== .nil~identityHash then do
    if wordpos(data["status"], "204 205 304") > 0 then do
      interp~throwTypeError("Response with null body status " ,
        "cannot have body")
    end
  end
  data["body"] = bodyInfo["body"]
  dummy = .JSPlatform~headersSetDefault(data["headers"], ,
    "content-type", bodyInfo["contentType"])
  return data

/* text/json/arrayBuffer shared body reader. Returns a Promise. */
::method bodyRead class unguarded
  use strict arg interp, data, what
  if data["bodyUsed"] then do
    return .JSPlatform~rejectedPromise(interp, ,
      interp~makeError("TypeError", "Body is unusable"))
  end
  data["bodyUsed"] = 1
  body = data["body"]
  if body~identityHash == .nil~identityHash then body = ""
  if what == "text" then do
    decoded = .JSPlatform~utf8Decode(body, 0)
    return .JSPlatform~resolvedPromise(interp, ,
      .JSString~new(decoded))
  end
  if what == "arrayBuffer" then do
    bufferObj = .JSPlatform~makeArrayBuffer(interp, ,
      .JSPlatform~stringToBytes(body))
    return .JSPlatform~resolvedPromise(interp, bufferObj)
  end
  signal on syntax name jsonFailed
  parsed = .JSPlatform~jsonParse(interp, body)
  signal off syntax
  return .JSPlatform~resolvedPromise(interp, parsed)
  jsonFailed:
  cond = condition('O')
  return .JSPlatform~rejectedPromise(interp, ,
    interp~extractThrown(cond))

::method cloneBodyData class unguarded
  use strict arg interp, data, brand
  if data["bodyUsed"] then do
    interp~throwTypeError("Cannot clone a "brand" with a body " ,
      "that has already been used")
  end
  copy = .directory~new
  do k over data~allIndexes
    copy[k] = data[k]
  end
  copy["headers"] = .JSPlatform~cloneHeaders(interp, data["headers"])
  copy["bodyUsed"] = 0
  return copy

/* ---- fetch ---- */

::method fetchImpl class unguarded
  use strict arg interp, args
  signal on syntax name fetchBuildFailed
  reqData = .JSPlatform~buildRequestData(interp, ,
    .JSPlatform~arg(args, 1), .JSPlatform~arg(args, 2))
  signal off syntax
  requestObj = .JSPlatform~makeInstance(interp, "Request", reqData)
  signalObj = reqData["signal"]
  if .JSPlatform~signalAborted(signalObj) then do
    return .JSPlatform~rejectedPromise(interp, ,
      .JSPlatform~signalReason(signalObj))
  end
  fetcher = .JSPlatform~fetcherFor(interp)
  if fetcher~identityHash == .nil~identityHash then do
    return .JSPlatform~rejectedPromise(interp, ,
      interp~makeError("TypeError", ,
        "fetch failed: no fetcher registered"))
  end
  if fetcher~isA(.JSFunction) then do
    return .JSPlatform~fetchViaJsFunction(interp, fetcher, ,
      requestObj, reqData)
  end
  if fetcher~isA(.JSValue) then do
    /* a JS object with a fetch method */
    fetchFn = interp~memberGet(fetcher, "fetch")
    if fetchFn~isA(.JSFunction) then do
      return .JSPlatform~fetchViaJsFunction(interp, fetchFn, ,
        requestObj, reqData)
    end
    return .JSPlatform~rejectedPromise(interp, ,
      interp~makeError("TypeError", ,
        "fetch failed: registered fetcher is not callable"))
  end
  return .JSPlatform~fetchViaHost(interp, fetcher, requestObj, reqData)
  fetchBuildFailed:
  cond = condition('O')
  return .JSPlatform~rejectedPromise(interp, ,
    interp~extractThrown(cond))

::method fetchInitObject class unguarded
  use strict arg interp, reqData
  init = interp~makeObject
  init~jsSet("method", .JSString~new(reqData["method"]))
  headersObj = interp~makeObject
  headerEntries = .JSPlatform~dataOf(reqData["headers"])["entries"]
  do entry over .JSPlatform~pairCombined(headerEntries)
    headersObj~jsSet(entry["name"], .JSString~new(entry["value"]))
  end
  init~jsSet("headers", headersObj)
  if reqData["body"]~identityHash == .nil~identityHash then do
    init~jsSet("body", .JSNull~instance)
  end
  else init~jsSet("body", .JSString~new(reqData["body"]))
  init~jsSet("signal", reqData["signal"])
  return init

::method fetchViaJsFunction class unguarded
  use strict arg interp, fetchFn, requestObj, reqData
  init = .JSPlatform~fetchInitObject(interp, reqData)
  signal on syntax name jsFetchFailed
  out = interp~callFunction(fetchFn, .JSUndefined~instance, ,
    .array~of(.JSString~new(reqData["url"]), init))
  signal off syntax
  if .JSPlatform~signalAborted(reqData["signal"]) then do
    return .JSPlatform~rejectedPromise(interp, ,
      .JSPlatform~signalReason(reqData["signal"]))
  end
  if .JSPlatform~hasBrand(out, "Response") then do
    respData = .JSPlatform~dataOf(out)
    if respData["url"] == "" then respData["url"] = reqData["url"]
    return .JSPlatform~resolvedPromise(interp, out)
  end
  /* Promise/thenable: adopt it */
  p = interp~makePromise
  interp~resolvePromise(p, out)
  return p
  jsFetchFailed:
  cond = condition('O')
  return .JSPlatform~rejectedPromise(interp, ,
    interp~extractThrown(cond))

::method fetchViaHost class unguarded
  use strict arg interp, fetcher, requestObj, reqData
  reqDir = .directory~new
  reqDir["url"] = reqData["url"]
  reqDir["method"] = reqData["method"]
  headerDir = .directory~new
  headerEntries = .JSPlatform~dataOf(reqData["headers"])["entries"]
  do entry over .JSPlatform~pairCombined(headerEntries)
    headerDir[entry["name"]] = entry["value"]
  end
  reqDir["headers"] = headerDir
  reqDir["body"] = reqData["body"]
  reqDir["signal"] = reqData["signal"]
  reqDir["request"] = requestObj
  signal on syntax name hostFetchFailed
  respDir = fetcher~fetch(reqDir)
  signal off syntax
  if .JSPlatform~signalAborted(reqData["signal"]) then do
    return .JSPlatform~rejectedPromise(interp, ,
      .JSPlatform~signalReason(reqData["signal"]))
  end
  if \respDir~isA(.Directory) then do
    return .JSPlatform~rejectedPromise(interp, ,
      interp~makeError("TypeError", ,
        "fetch failed: host fetcher did not return a directory"))
  end
  data = .directory~new
  data["status"] = 200
  if respDir~hasIndex("status") then data["status"] = respDir["status"]
  if respDir~hasIndex("statusText") then do
    data["statusText"] = respDir["statusText"]
  end
  else data["statusText"] = .JSPlatform~statusTextFor(data["status"])
  data["headers"] = .JSPlatform~headersFromHost(interp, respDir)
  data["url"] = reqData["url"]
  if respDir~hasIndex("url") then data["url"] = respDir["url"]
  data["redirected"] = 0
  if respDir~hasIndex("redirected") then do
    data["redirected"] = respDir["redirected"]
  end
  else if data["url"] \== reqData["url"] then data["redirected"] = 1
  data["type"] = "default"
  data["body"] = .nil
  if respDir~hasIndex("body") then data["body"] = respDir["body"]
  data["bodyUsed"] = 0
  responseObj = .JSPlatform~makeInstance(interp, "Response", data)
  return .JSPlatform~resolvedPromise(interp, responseObj)
  hostFetchFailed:
  cond = condition('O')
  additional = cond["ADDITIONAL"]
  hostMessage = cond["MESSAGE"]
  if additional~isA(.Array) then do
    if additional~items = 1 then do
      if additional[1]~isA(.JSValue) then do
        return .JSPlatform~rejectedPromise(interp, additional[1])
      end
      if additional[1]~isA(.String) then hostMessage = additional[1]
    end
  end
  else if additional~isA(.String) then hostMessage = additional
  return .JSPlatform~rejectedPromise(interp, ,
    interp~makeError("TypeError", "fetch failed: "hostMessage))

::method headersFromHost class unguarded
  use strict arg interp, respDir
  headersObj = .JSPlatform~makeHeadersObject(interp, .nil)
  if \respDir~hasIndex("headers") then return headersObj
  hostHeaders = respDir["headers"]
  if hostHeaders~identityHash == .nil~identityHash then return headersObj
  entries = .JSPlatform~dataOf(headersObj)["entries"]
  if .JSPlatform~hasBrand(hostHeaders, "Headers") then do
    return .JSPlatform~cloneHeaders(interp, hostHeaders)
  end
  if hostHeaders~isA(.Directory) then do
    do nm over hostHeaders~allIndexes
      dummy = .JSPlatform~appendPair(interp, entries, "headers", ,
        lower(nm), hostHeaders[nm])
    end
    return headersObj
  end
  if hostHeaders~isA(.Array) then do
    do pair over hostHeaders
      dummy = .JSPlatform~appendPair(interp, entries, "headers", ,
        pair[1], pair[2])
    end
    return headersObj
  end
  return headersObj

/* ---- structuredClone ---- */

::method cloneValue class unguarded
  use strict arg interp, v, memo
  if \v~isObject then do
    if v~isA(.JSSymbol) then do
      .JSPlatform~throwNamed(interp, "DataCloneError", ,
        "Symbol could not be cloned")
    end
    return v
  end
  if v~isA(.JSFunction) then do
    .JSPlatform~throwNamed(interp, "DataCloneError", ,
      "Function could not be cloned")
  end
  key = v~identityHash
  if memo~hasIndex(key) then return memo[key]
  brand = .JSPlatform~brandOf(v)
  select
    when brand == "Map" then do
      copy = .JSObject~new(interp~proto("Map"), "Map")
      copy~defineHidden("[[Brand]]", .JSString~new("Map"))
      newEntries = .array~new
      copy~defineHidden("[[MapEntries]]", newEntries)
      memo[key] = copy
      do entry over v~jsGetOwn("[[MapEntries]]")
        newEntry = .directory~new
        newEntry["deleted"] = entry["deleted"]
        if entry["deleted"] then do
          newEntry["key"] = .JSUndefined~instance
          newEntry["value"] = .JSUndefined~instance
        end
        else do
          newEntry["key"] = .JSPlatform~cloneValue(interp, ,
            entry["key"], memo)
          newEntry["value"] = .JSPlatform~cloneValue(interp, ,
            entry["value"], memo)
        end
        newEntries~append(newEntry)
      end
      return copy
    end
    when brand == "Set" then do
      copy = .JSObject~new(interp~proto("Set"), "Set")
      copy~defineHidden("[[Brand]]", .JSString~new("Set"))
      newEntries = .array~new
      copy~defineHidden("[[SetEntries]]", newEntries)
      memo[key] = copy
      do entry over v~jsGetOwn("[[SetEntries]]")
        newEntry = .directory~new
        newEntry["deleted"] = entry["deleted"]
        if entry["deleted"] then do
          newEntry["key"] = .JSUndefined~instance
          newEntry["value"] = .JSUndefined~instance
        end
        else do
          cloned = .JSPlatform~cloneValue(interp, entry["value"], memo)
          newEntry["key"] = cloned
          newEntry["value"] = cloned
        end
        newEntries~append(newEntry)
      end
      return copy
    end
    when brand == "Date" then do
      copy = .JSObject~new(interp~proto("Date"), "Date")
      copy~defineHidden("[[Brand]]", .JSString~new("Date"))
      copy~defineHidden("[[DateValue]]", v~jsGetOwn("[[DateValue]]"))
      memo[key] = copy
      return copy
    end
    when brand == "ArrayBuffer" then do
      bytesCopy = .array~new
      do b over .JSPlatform~dataOf(v)["bytes"]
        bytesCopy~append(b)
      end
      copy = .JSPlatform~makeArrayBuffer(interp, bytesCopy)
      memo[key] = copy
      return copy
    end
    when .JSPlatform~isViewBrand(brand) then do
      srcData = .JSPlatform~dataOf(v)
      bufferCopy = .JSPlatform~cloneValue(interp, ,
        srcData["buffer"], memo)
      bufferBytes = .JSPlatform~dataOf(bufferCopy)["bytes"]
      if brand == "DataView" then do
        copy = .JSPlatform~makeDataView(interp, bufferBytes, ,
          srcData["offset"], srcData["byteLength"], bufferCopy)
      end
      else do
        copy = .JSPlatform~makeTyped(interp, brand, bufferBytes, ,
          srcData["offset"], srcData["length"], bufferCopy)
      end
      memo[key] = copy
      return copy
    end
    when brand == "URL" then do
      srcData = .JSPlatform~dataOf(v)
      copy = .JSPlatform~makeUrlObject(interp, ,
        .JSPlatform~copyUrlData(srcData))
      memo[key] = copy
      return copy
    end
    when brand == "URLSearchParams" then do
      spData = .directory~new
      spData["entries"] = .array~new
      spData["url"] = .nil
      do entry over .JSPlatform~pairLive(.JSPlatform~dataOf(v)["entries"])
        dummy = .JSPlatform~pairAppend(spData["entries"], ,
          entry["name"], entry["value"])
      end
      copy = .JSPlatform~makeInstance(interp, "URLSearchParams", spData)
      memo[key] = copy
      return copy
    end
    when brand == "DOMException" then do
      srcData = .JSPlatform~dataOf(v)
      copy = .JSPlatform~namedError(interp, srcData["name"], ,
        srcData["message"])
      memo[key] = copy
      return copy
    end
    when brand \== "" then do
      .JSPlatform~throwNamed(interp, "DataCloneError", ,
        brand" could not be cloned")
    end
    otherwise nop
  end
  if interp~isPromise(v) then do
    .JSPlatform~throwNamed(interp, "DataCloneError", ,
      "Promise could not be cloned")
  end
  if v~jsGetOwn("[[RegExp]]")~identityHash \== .nil~identityHash then do
    copy = interp~makeRegExp(.JSConvert~toStringJS(v~jsGet("source")), ,
      .JSConvert~toStringJS(v~jsGet("flags")))
    copy~jsSet("lastIndex", v~jsGet("lastIndex"))
    memo[key] = copy
    return copy
  end
  prim = v~jsGetOwn("[[PrimitiveValue]]")
  if prim~identityHash \== .nil~identityHash then do
    copy = .JSObject~new(v~getProto, v~jsClassName)
    copy~defineHidden("[[PrimitiveValue]]", prim)
    memo[key] = copy
    return copy
  end
  if v~jsClassName == "Error" then do
    errName = .JSConvert~toStringJS(v~jsGet("name"))
    errMsg = .JSConvert~toStringJS(v~jsGet("message"))
    copy = interp~makeError(errName, errMsg)
    memo[key] = copy
    return copy
  end
  if v~isA(.JSArray) then do
    copy = interp~makeArray
    memo[key] = copy
    elems = v~getElems
    do i = 1 to elems~items
      if elems[i]~isA(.JSHole) then copy~jsPushRaw(.JSHole~instance)
      else copy~jsPushRaw(.JSPlatform~cloneValue(interp, elems[i], memo))
    end
    do k over v~jsKeys
      if .JSConvert~isIntegerKey(k) then iterate
      if k == "length" then iterate
      copy~jsSet(k, .JSPlatform~cloneValue(interp, v~jsGet(k), memo))
    end
    do k over v~jsSymbolKeys(1)
      dummy = copy~defineData(k, ,
        .JSPlatform~cloneValue(interp, v~jsGet(k), memo), 1, 1, 1)
    end
    return copy
  end
  copy = interp~makeObject
  memo[key] = copy
  do k over v~jsKeys
    copy~jsSet(k, .JSPlatform~cloneValue(interp, v~jsGet(k), memo))
  end
  do k over v~jsSymbolKeys(1)
    dummy = copy~defineData(k, ,
      .JSPlatform~cloneValue(interp, v~jsGet(k), memo), 1, 1, 1)
  end
  return copy

/* ---- crypto ---- */

/* n random bytes as a Rexx array. /dev/urandom when readable,
   else ooRexx RANDOM seeded once from the clock. */
::method randomBytes class unguarded
  expose randomSeeded
  use strict arg n
  signal on syntax name urandomFailed
  stream = .stream~new("/dev/urandom")
  raw = stream~charin(, n)
  dummy = stream~close
  signal off syntax
  if length(raw) = n then return .JSPlatform~stringToBytes(raw)
  urandomFailed:
  if \var("randomSeeded") then do
    seed = trunc(time("E") * 1000000) + date("B")
    dummy = random(0, 999999999, seed)
    randomSeeded = 1
  end
  bytes = .array~new
  do i = 1 to n
    bytes~append(random(0, 255))
  end
  return bytes

::method randomUuid class unguarded
  bytes = .JSPlatform~randomBytes(16)
  bytes[7] = (bytes[7] // 16) + 64
  bytes[9] = (bytes[9] // 64) + 128
  hex = ""
  do b over bytes
    hex = hex || right(d2x(b), 2, "0")
  end
  hex = lower(hex)
  return left(hex, 8) || "-" || substr(hex, 9, 4) || "-" || ,
    substr(hex, 13, 4) || "-" || substr(hex, 17, 4) || "-" || ,
    substr(hex, 21, 12)

/* ---- Intl ---- */

::method intlLocale class unguarded
  use strict arg interp, localeArg
  locale = "en-GB"
  requested = ""
  if localeArg~isA(.JSString) then requested = localeArg~value
  else if localeArg~isObject then do
    items = interp~iterableItems(localeArg)
    if items~items > 0 then do
      requested = .JSConvert~toStringJS(items[1])
    end
  end
  else if \localeArg~isA(.JSUndefined) then do
    requested = .JSConvert~toStringJS(localeArg)
  end
  if requested \== "" then do
    /* structural check only; unsupported locales fall back */
    do i = 1 to length(requested)
      c = substr(requested, i, 1)
      if .JSPlatform~isAlnum(c) then iterate
      if c == "-" then iterate
      if c == "_" then iterate
      interp~throwError("RangeError", "Incorrect locale " ,
        "information provided")
    end
    low = lower(requested)
    if left(low, 5) == "en-us" then locale = "en-US"
    else if left(low, 2) == "en" then locale = "en-GB"
    else locale = "en-GB"
  end
  return locale

::method groupDigits class unguarded
  use strict arg digits, useGrouping, min2
  if \useGrouping then return digits
  if min2 then do
    if length(digits) <= 4 then return digits
  end
  out = ""
  rest = digits
  do while length(rest) > 3
    out = "," || right(rest, 3) || out
    rest = left(rest, length(rest) - 3)
  end
  return rest || out

/* Format a Rexx number per NumberFormat data. Returns a
   directory {text, parts} where parts is a Rexx array of
   directories {type, value}. */
::method formatNumberIntl class unguarded
  use strict arg data, value
  numeric digits 17
  parts = .array~new
  out = .directory~new
  if value = "NaN" then do
    dummy = .JSPlatform~addPart(parts, "nan", "NaN")
    out["text"] = "NaN"
    out["parts"] = parts
    return out
  end
  negative = 0
  if value = "-Infinity" then negative = 1
  else if value \= "Infinity" then do
    if value < 0 then negative = 1
    if value == "-0" then negative = 1
  end
  signText = ""
  if negative then signText = "-"
  else if data["signDisplay"] == "always" then signText = "+"
  else if data["signDisplay"] == "exceptZero" then do
    if value \= 0 then signText = "+"
  end
  if data["signDisplay"] == "never" then signText = ""
  prefix = ""
  suffix = ""
  if data["style"] == "currency" then do
    symbol = .JSPlatform~currencySymbol(data["currency"])
    if symbol == "" then prefix = data["currency"] || " "
    else prefix = symbol
  end
  if value = "Infinity" then core = "∞"
  else if value = "-Infinity" then core = "∞"
  else do
    scaled = value
    if scaled < 0 then scaled = -scaled
    if data["style"] == "percent" then scaled = scaled * 100
    compactSuffix = ""
    if data["notation"] == "compact" then do
      if scaled >= 1000000000 then do
        scaled = scaled / 1000000000
        compactSuffix = "B"
      end
      else if scaled >= 1000000 then do
        scaled = scaled / 1000000
        compactSuffix = "M"
      end
      else if scaled >= 1000 then do
        scaled = scaled / 1000
        compactSuffix = "K"
      end
      suffix = compactSuffix || suffix
    end
    minFrac = data["minimumFractionDigits"]
    maxFrac = data["maximumFractionDigits"]
    factor = 10 ** maxFrac
    rounded = trunc(scaled * factor + 0.5)
    intPart = trunc(rounded / factor)
    fracPart = rounded - intPart * factor
    intDigits = intPart
    do while length(intDigits) < data["minimumIntegerDigits"]
      intDigits = "0" || intDigits
    end
    grouped = .JSPlatform~groupDigits(intDigits, ,
      data["useGrouping"], data["groupingMin2"])
    fracDigits = ""
    if maxFrac > 0 then do
      fracDigits = right(fracPart, maxFrac, "0")
      do while length(fracDigits) > minFrac
        if right(fracDigits, 1) \== "0" then leave
        fracDigits = left(fracDigits, length(fracDigits) - 1)
      end
    end
    if length(fracDigits) < minFrac then do
      fracDigits = fracDigits || copies("0", minFrac - length(fracDigits))
    end
    core = grouped
    if fracDigits \== "" then core = core || "." || fracDigits
    /* parts for the numeric core */
    if signText == "-" then do
      dummy = .JSPlatform~addPart(parts, "minusSign", "-")
    end
    else if signText == "+" then do
      dummy = .JSPlatform~addPart(parts, "plusSign", "+")
    end
    if prefix \== "" then do
      dummy = .JSPlatform~addPart(parts, "currency", ,
        strip(prefix))
      if right(prefix, 1) == " " then do
        dummy = .JSPlatform~addPart(parts, "literal", " ")
      end
    end
    intPieces = grouped~makeArray(",")
    pieceIdx = 0
    do piece over intPieces
      pieceIdx = pieceIdx + 1
      if pieceIdx > 1 then do
        dummy = .JSPlatform~addPart(parts, "group", ",")
      end
      dummy = .JSPlatform~addPart(parts, "integer", piece)
    end
    if fracDigits \== "" then do
      dummy = .JSPlatform~addPart(parts, "decimal", ".")
      dummy = .JSPlatform~addPart(parts, "fraction", fracDigits)
    end
    if compactSuffix \== "" then do
      dummy = .JSPlatform~addPart(parts, "compact", compactSuffix)
    end
  end
  if data["style"] == "percent" then suffix = suffix || "%"
  if data["style"] == "unit" then suffix = suffix || " " || data["unit"]
  if value = "Infinity" then do
    dummy = .JSPlatform~addPart(parts, "infinity", "∞")
  end
  if value = "-Infinity" then do
    dummy = .JSPlatform~addPart(parts, "minusSign", "-")
    dummy = .JSPlatform~addPart(parts, "infinity", "∞")
  end
  if data["style"] == "percent" then do
    dummy = .JSPlatform~addPart(parts, "percentSign", "%")
  end
  if data["style"] == "unit" then do
    dummy = .JSPlatform~addPart(parts, "literal", " ")
    dummy = .JSPlatform~addPart(parts, "unit", data["unit"])
  end
  out["text"] = signText || prefix || core || suffix
  out["parts"] = parts
  return out

::method addPart class unguarded
  use strict arg parts, type, value
  part = .directory~new
  part["type"] = type
  part["value"] = value
  parts~append(part)
  return parts

::method currencySymbol class unguarded
  use strict arg code
  select
    when code == "GBP" then return "£"
    when code == "USD" then return "$"
    when code == "EUR" then return "€"
    when code == "JPY" then return "¥"
    when code == "CNY" then return "¥"
    when code == "INR" then return "₹"
    when code == "AUD" then return "A$"
    when code == "CAD" then return "C$"
    when code == "CHF" then return "CHF "
    otherwise return ""
  end

::method partsToJs class unguarded
  use strict arg interp, parts
  items = .array~new
  do part over parts
    obj = interp~makeObject
    obj~jsSet("type", .JSString~new(part["type"]))
    obj~jsSet("value", .JSString~new(part["value"]))
    items~append(obj)
  end
  return interp~makeArray(items)

::method buildNumberFormatData class unguarded
  use strict arg interp, localeArg, options
  data = .directory~new
  data["locale"] = .JSPlatform~intlLocale(interp, localeArg)
  data["style"] = .JSPlatform~optString(interp, options, "style", "decimal")
  if wordpos(data["style"], "decimal currency percent unit") = 0 then do
    interp~throwError("RangeError", "Value "data["style"] ,
      " out of range for Intl.NumberFormat options property style")
  end
  data["currency"] = ""
  if data["style"] == "currency" then do
    currencyVal = .JSPlatform~optGet(interp, options, "currency")
    if currencyVal~isA(.JSUndefined) then do
      interp~throwTypeError("Currency code is required with " ,
        "currency style")
    end
    data["currency"] = upper(.JSConvert~toStringJS(currencyVal))
    if length(data["currency"]) \= 3 then do
      interp~throwError("RangeError", "Invalid currency code: " ,
        data["currency"])
    end
  end
  data["unit"] = .JSPlatform~optString(interp, options, "unit", "")
  if data["style"] == "unit" then do
    if data["unit"] == "" then do
      interp~throwTypeError("Unit is required with unit style")
    end
  end
  data["notation"] = .JSPlatform~optString(interp, options, ,
    "notation", "standard")
  data["signDisplay"] = .JSPlatform~optString(interp, options, ,
    "signDisplay", "auto")
  defaultMin = 0
  defaultMax = 3
  if data["style"] == "currency" then do
    defaultMin = 2
    defaultMax = 2
    if data["currency"] == "JPY" then do
      defaultMin = 0
      defaultMax = 0
    end
  end
  if data["style"] == "percent" then do
    defaultMin = 0
    defaultMax = 0
  end
  minFrac = .JSPlatform~optNumber(interp, options, ,
    "minimumFractionDigits", -1)
  maxFrac = .JSPlatform~optNumber(interp, options, ,
    "maximumFractionDigits", -1)
  if minFrac = -1 then minFrac = defaultMin
  if maxFrac = -1 then maxFrac = max(defaultMax, minFrac)
  if minFrac < 0 then minFrac = 0
  if minFrac > 100 then minFrac = 100
  if maxFrac < minFrac then maxFrac = minFrac
  if maxFrac > 100 then maxFrac = 100
  data["minimumFractionDigits"] = trunc(minFrac)
  data["maximumFractionDigits"] = trunc(maxFrac)
  minInt = .JSPlatform~optNumber(interp, options, ,
    "minimumIntegerDigits", 1)
  if minInt < 1 then minInt = 1
  if minInt > 21 then minInt = 21
  data["minimumIntegerDigits"] = trunc(minInt)
  groupingVal = .JSPlatform~optGet(interp, options, "useGrouping")
  data["useGrouping"] = 1
  data["groupingMin2"] = 0
  if groupingVal~isA(.JSBoolean) then do
    data["useGrouping"] = groupingVal~value
  end
  else if groupingVal~isA(.JSString) then do
    if groupingVal~value == "min2" then data["groupingMin2"] = 1
    if groupingVal~value == "false" then data["useGrouping"] = 0
  end
  return data

::method buildDateTimeFormatData class unguarded
  use strict arg interp, localeArg, options
  data = .directory~new
  data["locale"] = .JSPlatform~intlLocale(interp, localeArg)
  do field over .array~of("dateStyle", "timeStyle", "weekday", ,
      "era", "year", "month", "day", "dayPeriod", "hour", "minute", ,
      "second", "fractionalSecondDigits", "timeZoneName")
    data[field] = .JSPlatform~optString(interp, options, field, "")
  end
  hour12Val = .JSPlatform~optGet(interp, options, "hour12")
  data["hour12"] = 0
  if \hour12Val~isA(.JSUndefined) then do
    data["hour12"] = .JSConvert~truthy(hour12Val)
  end
  data["timeZone"] = .JSPlatform~optString(interp, options, ,
    "timeZone", "UTC")
  return data

/* Format epoch ms per DateTimeFormat data; directory {text,parts}. */
::method formatDateIntl class unguarded
  use strict arg interp, data, ms
  numeric digits 17
  parts = .array~new
  out = .directory~new
  if ms = "NaN" then do
    interp~throwError("RangeError", "Invalid time value")
  end
  fields = .JSCollections~breakDown(ms)
  dayNames = .array~of("Sunday", "Monday", "Tuesday", "Wednesday", ,
    "Thursday", "Friday", "Saturday")
  dayShort = .array~of("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat")
  monthNames = .array~of("January", "February", "March", "April", ,
    "May", "June", "July", "August", "September", "October", ,
    "November", "December")
  monthShort = .array~of("Jan", "Feb", "Mar", "Apr", "May", "Jun", ,
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
  weekday = fields["weekday"]
  year = fields["year"]
  month = fields["month"]
  day = fields["day"]
  dateText = ""
  timeText = ""
  hasFieldOptions = 0
  do field over .array~of("weekday", "year", "month", "day", ,
      "hour", "minute", "second")
    if data[field] \== "" then hasFieldOptions = 1
  end
  if data["dateStyle"] \== "" then do
    select
      when data["dateStyle"] == "full" then do
        dateText = dayNames[weekday + 1] || ", " || day || " " || ,
          monthNames[month] || " " || year
      end
      when data["dateStyle"] == "long" then do
        dateText = day || " " || monthNames[month] || " " || year
      end
      when data["dateStyle"] == "medium" then do
        dateText = day || " " || monthShort[month] || " " || year
      end
      otherwise do
        if data["locale"] == "en-US" then do
          dateText = right(month, 2, "0") || "/" || ,
            right(day, 2, "0") || "/" || right(year, 2, "0")
          if length(year) > 2 then do
            dateText = right(month, 2, "0") || "/" || ,
              right(day, 2, "0") || "/" || year
          end
        end
        else do
          dateText = right(day, 2, "0") || "/" || ,
            right(month, 2, "0") || "/" || year
        end
      end
    end
  end
  if data["timeStyle"] \== "" then do
    hh = fields["hours"]
    mm = right(fields["minutes"], 2, "0")
    ss = right(fields["seconds"], 2, "0")
    if data["timeStyle"] == "short" then do
      timeText = right(hh, 2, "0") || ":" || mm
    end
    else timeText = right(hh, 2, "0") || ":" || mm || ":" || ss
  end
  if hasFieldOptions then do
    datePieces = .array~new
    if data["weekday"] \== "" then do
      if data["weekday"] == "long" then do
        datePieces~append(dayNames[weekday + 1])
      end
      else if data["weekday"] == "narrow" then do
        datePieces~append(left(dayNames[weekday + 1], 1))
      end
      else datePieces~append(dayShort[weekday + 1])
    end
    dayText = ""
    if data["day"] \== "" then do
      if data["day"] == "2-digit" then dayText = right(day, 2, "0")
      else dayText = day
    end
    monthText = ""
    if data["month"] \== "" then do
      select
        when data["month"] == "long" then monthText = monthNames[month]
        when data["month"] == "short" then monthText = monthShort[month]
        when data["month"] == "narrow" then do
          monthText = left(monthNames[month], 1)
        end
        when data["month"] == "2-digit" then do
          monthText = right(month, 2, "0")
        end
        otherwise monthText = month
      end
    end
    yearText = ""
    if data["year"] \== "" then do
      if data["year"] == "2-digit" then yearText = right(year, 2, "0")
      else yearText = year
    end
    numericDate = 0
    if data["month"] == "numeric" then numericDate = 1
    if data["month"] == "2-digit" then numericDate = 1
    if numericDate then do
      if dayText \== "" then do
        if monthText \== "" then do
          if data["locale"] == "en-US" then do
            datePieces~append(monthText || "/" || dayText)
          end
          else datePieces~append(dayText || "/" || monthText)
          dayText = ""
          monthText = ""
        end
      end
    end
    if dayText \== "" then do
      if monthText \== "" then do
        if data["locale"] == "en-US" then do
          datePieces~append(monthText || " " || dayText)
        end
        else datePieces~append(dayText || " " || monthText)
      end
      else datePieces~append(dayText)
    end
    else if monthText \== "" then datePieces~append(monthText)
    if yearText \== "" then datePieces~append(yearText)
    if datePieces~items > 0 then do
      if data["dateStyle"] == "" then do
        dateText = datePieces~toString("L", " ")
        if data["weekday"] \== "" then do
          dateText = datePieces[1] || ", " || ,
            .JSPlatform~joinFrom(datePieces, 2, " ")
          if datePieces~items = 1 then dateText = datePieces[1]
        end
      end
    end
    timePieces = .array~new
    hourText = ""
    dayPeriod = ""
    if data["hour"] \== "" then do
      hh = fields["hours"]
      if data["hour12"] then do
        if hh >= 12 then dayPeriod = "pm"
        else dayPeriod = "am"
        hh12 = hh // 12
        if hh12 = 0 then hh12 = 12
        hourText = hh12
      end
      else if data["hour"] == "2-digit" then do
        hourText = right(hh, 2, "0")
      end
      else hourText = hh
    end
    if hourText \== "" then timePieces~append(hourText)
    if data["minute"] \== "" then do
      if data["minute"] == "2-digit" then do
        timePieces~append(right(fields["minutes"], 2, "0"))
      end
      else timePieces~append(fields["minutes"])
    end
    if data["second"] \== "" then do
      if data["second"] == "2-digit" then do
        timePieces~append(right(fields["seconds"], 2, "0"))
      end
      else timePieces~append(fields["seconds"])
    end
    if timePieces~items > 0 then do
      if data["timeStyle"] == "" then do
        timeText = timePieces~toString("L", ":")
        if dayPeriod \== "" then timeText = timeText || " " || dayPeriod
      end
    end
  end
  if dateText == "" then do
    if timeText == "" then do
      /* default: en-GB numeric date, en-US numeric date */
      if data["locale"] == "en-US" then do
        dateText = right(month, 2, "0") || "/" || ,
          right(day, 2, "0") || "/" || year
      end
      else do
        dateText = right(day, 2, "0") || "/" || ,
          right(month, 2, "0") || "/" || year
      end
    end
  end
  text = dateText
  if timeText \== "" then do
    if text \== "" then text = text || ", " || timeText
    else text = timeText
  end
  /* basic parts: weekday/day/month/year/hour/minute/second where
     the corresponding text is present in the simple shapes */
  dummy = .JSPlatform~addPart(parts, "day", right(day, 2, "0"))
  dummy = .JSPlatform~addPart(parts, "literal", "/")
  dummy = .JSPlatform~addPart(parts, "month", right(month, 2, "0"))
  dummy = .JSPlatform~addPart(parts, "literal", "/")
  dummy = .JSPlatform~addPart(parts, "year", year)
  if timeText \== "" then do
    dummy = .JSPlatform~addPart(parts, "literal", ", ")
    dummy = .JSPlatform~addPart(parts, "hour", ,
      right(fields["hours"], 2, "0"))
    dummy = .JSPlatform~addPart(parts, "literal", ":")
    dummy = .JSPlatform~addPart(parts, "minute", ,
      right(fields["minutes"], 2, "0"))
    if data["second"] \== "" then do
      dummy = .JSPlatform~addPart(parts, "literal", ":")
      dummy = .JSPlatform~addPart(parts, "second", ,
        right(fields["seconds"], 2, "0"))
    end
    else if data["timeStyle"] \== "" then do
      if data["timeStyle"] \== "short" then do
        dummy = .JSPlatform~addPart(parts, "literal", ":")
        dummy = .JSPlatform~addPart(parts, "second", ,
          right(fields["seconds"], 2, "0"))
      end
    end
  end
  out["text"] = text
  out["parts"] = parts
  return out

::method joinFrom class unguarded
  use strict arg items, startIdx, sep
  out = ""
  do i = startIdx to items~items
    if out \== "" then out = out || sep
    out = out || items[i]
  end
  return out

/* ---- constructors ---- */

::method constructPlatform class unguarded
  use strict arg interp, thisVal, args, isNew, func, name
  numeric digits 17
  select
    when name == "AbortSignal" then do
      interp~throwTypeError("Failed to construct 'AbortSignal': " ,
        "Illegal constructor")
    end
    when name == "URL" then do
      urlStr = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      baseData = .nil
      baseArg = .JSPlatform~arg(args, 2)
      if \baseArg~isA(.JSUndefined) then do
        baseStr = .JSConvert~toStringJS(baseArg)
        baseData = .JSPlatform~parseUrl(baseStr, .nil)
        if baseData~identityHash == .nil~identityHash then do
          interp~throwTypeError("Invalid base URL: "baseStr)
        end
      end
      data = .JSPlatform~parseUrl(urlStr, baseData)
      if data~identityHash == .nil~identityHash then do
        interp~throwTypeError("Invalid URL: "urlStr)
      end
      if isNew then return .JSPlatform~makeUrlObject(interp, data)
      if .JSPlatform~isSubclassInstance(interp, thisVal, "URL") then do
        return .JSPlatform~makeUrlObject(interp, data, thisVal)
      end
      interp~throwTypeError("Failed to construct 'URL': " ,
        "Please use the 'new' operator")
    end
    when name == "URLSearchParams" then do
      data = .directory~new
      data["entries"] = .array~new
      data["url"] = .nil
      init = .JSPlatform~arg(args, 1)
      if init~isA(.JSString) then do
        query = init~value
        if left(query, 1) == "?" then query = substr(query, 2)
        dummy = .JSPlatform~uspParseInto(data["entries"], query)
      end
      else if \init~isA(.JSUndefined) then do
        dummy = .JSPlatform~fillPairs(interp, data["entries"], init, "usp")
      end
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "Headers" then do
      data = .directory~new
      data["entries"] = .array~new
      init = .JSPlatform~arg(args, 1)
      if \init~isA(.JSUndefined) then do
        dummy = .JSPlatform~fillPairs(interp, data["entries"], init, ,
          "headers")
      end
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "FormData" then do
      data = .directory~new
      data["entries"] = .array~new
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "EventTarget" then do
      data = .JSPlatform~newListenerData
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "Event" then do
      type = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      data = .JSPlatform~newEventData(interp, type, ,
        .JSPlatform~arg(args, 2))
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "CustomEvent" then do
      type = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      init = .JSPlatform~arg(args, 2)
      data = .JSPlatform~newEventData(interp, type, init)
      detail = .JSPlatform~optGet(interp, init, "detail")
      if \detail~isA(.JSUndefined) then data["detail"] = detail
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "AbortController" then do
      data = .directory~new
      data["signal"] = .JSPlatform~makeAbortSignal(interp)
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "ArrayBuffer" then do
      len = .JSPlatform~toIndex(interp, .JSPlatform~arg(args, 1), ,
        "array buffer length")
      dummy = .JSPlatform~checkByteCap(interp, len, "array buffer")
      data = .directory~new
      data["bytes"] = .JSPlatform~zeroBytes(len)
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when .JSPlatform~isTypedBrand(name) then do
      return .JSPlatform~constructTyped(interp, thisVal, args, ,
        isNew, name)
    end
    when name == "DataView" then do
      return .JSPlatform~constructDataView(interp, thisVal, args, isNew)
    end
    when name == "Request" then do
      data = .JSPlatform~buildRequestData(interp, ,
        .JSPlatform~arg(args, 1), .JSPlatform~arg(args, 2))
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "Response" then do
      data = .JSPlatform~buildResponseData(interp, ,
        .JSPlatform~arg(args, 1), .JSPlatform~arg(args, 2))
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "TextEncoder" then do
      data = .directory~new
      data["encoding"] = "utf-8"
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "TextDecoder" then do
      label = "utf-8"
      labelArg = .JSPlatform~arg(args, 1)
      if \labelArg~isA(.JSUndefined) then do
        label = lower(strip(.JSConvert~toStringJS(labelArg)))
      end
      if wordpos(label, "utf-8 utf8 unicode-1-1-utf-8") = 0 then do
        interp~throwError("RangeError", "The encoding label " ,
          "provided ('"label"') is not supported")
      end
      options = .JSPlatform~arg(args, 2)
      data = .directory~new
      data["encoding"] = "utf-8"
      data["fatal"] = .JSPlatform~optBool(interp, options, "fatal", 0)
      data["ignoreBOM"] = .JSPlatform~optBool(interp, options, ,
        "ignoreBOM", 0)
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "DOMException" then do
      data = .directory~new
      msgArg = .JSPlatform~arg(args, 1)
      if msgArg~isA(.JSUndefined) then data["message"] = ""
      else data["message"] = .JSConvert~toStringJS(msgArg)
      nameArg = .JSPlatform~arg(args, 2)
      if nameArg~isA(.JSUndefined) then data["name"] = "Error"
      else data["name"] = .JSConvert~toStringJS(nameArg)
      return .JSPlatform~construct(interp, thisVal, isNew, name, data)
    end
    when name == "NumberFormat" then do
      data = .JSPlatform~buildNumberFormatData(interp, ,
        .JSPlatform~arg(args, 1), .JSPlatform~arg(args, 2))
      if .JSPlatform~isSubclassInstance(interp, thisVal, name) then do
        return .JSPlatform~makeInstance(interp, name, data, thisVal)
      end
      return .JSPlatform~makeInstance(interp, name, data)
    end
    when name == "DateTimeFormat" then do
      data = .JSPlatform~buildDateTimeFormatData(interp, ,
        .JSPlatform~arg(args, 1), .JSPlatform~arg(args, 2))
      if .JSPlatform~isSubclassInstance(interp, thisVal, name) then do
        return .JSPlatform~makeInstance(interp, name, data, thisVal)
      end
      return .JSPlatform~makeInstance(interp, name, data)
    end
    otherwise do
      interp~throwTypeError("unknown platform constructor "name)
    end
  end

/* Typed array constructor, all eleven brands. Argument shapes:
   undefined / length, ArrayBuffer (+ byteOffset + length),
   another typed array (element conversion; BigInt<->number is
   a TypeError), iterable, or array-like. */
::method constructTyped class unguarded
  use strict arg interp, thisVal, args, isNew, brand
  numeric digits 20
  existing = .nil
  if \isNew then do
    if .JSPlatform~isSubclassInstance(interp, thisVal, brand) then do
      existing = thisVal
    end
    else do
      interp~throwTypeError("Failed to construct '"brand"': " ,
        "Please use the 'new' operator")
    end
  end
  size = .JSPlatform~elemSize(brand)
  arg1 = .JSPlatform~arg(args, 1)
  if arg1~isObject then do
    if .JSPlatform~hasBrand(arg1, "ArrayBuffer") then do
      bufferObj = arg1
      bytes = .JSPlatform~dataOf(arg1)["bytes"]
      offset = .JSPlatform~toIndex(interp, ,
        .JSPlatform~arg(args, 2), "start offset")
      if offset > bytes~items then do
        interp~throwError("RangeError", "Start offset is outside " ,
          "the bounds of the buffer")
      end
      if offset // size \= 0 then do
        interp~throwError("RangeError", "Start offset of " || brand ,
          " should be a multiple of "size)
      end
      lenArg = .JSPlatform~arg(args, 3)
      if lenArg~isA(.JSUndefined) then do
        remaining = bytes~items - offset
        if remaining // size \= 0 then do
          interp~throwError("RangeError", "Byte length of " || brand ,
            " should be a multiple of "size)
        end
        len = remaining % size
      end
      else do
        len = .JSPlatform~toIndex(interp, lenArg, "typed array length")
        if offset + len * size > bytes~items then do
          interp~throwError("RangeError", "Invalid typed array length")
        end
      end
      return .JSPlatform~makeTyped(interp, brand, bytes, offset, ,
        len, bufferObj, existing)
    end
    srcBrand = .JSPlatform~brandOf(arg1)
    if .JSPlatform~isTypedBrand(srcBrand) then do
      if .JSPlatform~isBigBrand(brand) then do
        if \.JSPlatform~isBigBrand(srcBrand) then do
          interp~throwTypeError("Cannot convert a " || srcBrand ,
            " to a " || brand)
        end
      end
      else if .JSPlatform~isBigBrand(srcBrand) then do
        interp~throwTypeError("Cannot convert a " || srcBrand ,
          " to a " || brand)
      end
      values = .JSPlatform~elementValues(.JSPlatform~dataOf(arg1))
      obj = .JSPlatform~typedFromValues(interp, brand, values)
      if existing~identityHash == .nil~identityHash then return obj
      srcData = .JSPlatform~dataOf(obj)
      return .JSPlatform~makeTyped(interp, brand, srcData["bytes"], ,
        0, srcData["length"], srcData["buffer"], existing)
    end
    values = .JSPlatform~collectValues(interp, arg1)
    obj = .JSPlatform~typedFromValues(interp, brand, values)
    if existing~identityHash == .nil~identityHash then return obj
    srcData = .JSPlatform~dataOf(obj)
    return .JSPlatform~makeTyped(interp, brand, srcData["bytes"], ,
      0, srcData["length"], srcData["buffer"], existing)
  end
  len = .JSPlatform~toIndex(interp, arg1, "typed array length")
  byteLen = len * size
  dummy = .JSPlatform~checkByteCap(interp, byteLen, "typed array")
  bytes = .JSPlatform~zeroBytes(byteLen)
  bufferObj = .JSPlatform~makeArrayBuffer(interp, bytes)
  return .JSPlatform~makeTyped(interp, brand, bytes, 0, len, ,
    bufferObj, existing)

/* Back-compatible name. */
::method constructUint8 class unguarded
  use strict arg interp, thisVal, args, isNew
  return .JSPlatform~constructTyped(interp, thisVal, args, isNew, ,
    "Uint8Array")

::method constructDataView class unguarded
  use strict arg interp, thisVal, args, isNew
  numeric digits 20
  existing = .nil
  if \isNew then do
    if .JSPlatform~isSubclassInstance(interp, thisVal, "DataView") then do
      existing = thisVal
    end
    else do
      interp~throwTypeError("Failed to construct 'DataView': " ,
        "Please use the 'new' operator")
    end
  end
  bufferObj = .JSPlatform~arg(args, 1)
  if \.JSPlatform~hasBrand(bufferObj, "ArrayBuffer") then do
    interp~throwTypeError("First argument to DataView constructor " ,
      "must be an ArrayBuffer")
  end
  bytes = .JSPlatform~dataOf(bufferObj)["bytes"]
  offset = .JSPlatform~toIndex(interp, .JSPlatform~arg(args, 2), ,
    "start offset")
  if offset > bytes~items then do
    interp~throwError("RangeError", "Start offset is outside " ,
      "the bounds of the buffer")
  end
  lenArg = .JSPlatform~arg(args, 3)
  if lenArg~isA(.JSUndefined) then byteLen = bytes~items - offset
  else do
    byteLen = .JSPlatform~toIndex(interp, lenArg, "DataView length")
    if offset + byteLen > bytes~items then do
      interp~throwError("RangeError", "Invalid DataView length")
    end
  end
  return .JSPlatform~makeDataView(interp, bytes, offset, byteLen, ,
    bufferObj, existing)

/* ---- URL handler ---- */

::method urlMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "URL", ,
    "URL.prototype."member)
  if left(member, 4) == "get." then do
    prop = substr(member, 5)
    select
      when prop == "href" then do
        return .JSString~new(.JSPlatform~serializeUrl(data))
      end
      when prop == "protocol" then do
        return .JSString~new(data["scheme"] || ":")
      end
      when prop == "username" then return .JSString~new(data["username"])
      when prop == "password" then return .JSString~new(data["password"])
      when prop == "host" then do
        hostText = data["host"]
        if data["port"] \== "" then do
          hostText = hostText || ":" || data["port"]
        end
        return .JSString~new(hostText)
      end
      when prop == "hostname" then return .JSString~new(data["host"])
      when prop == "port" then return .JSString~new(data["port"])
      when prop == "pathname" then return .JSString~new(data["path"])
      when prop == "search" then do
        if data["query"]~identityHash == .nil~identityHash then do
          return .JSString~new("")
        end
        if data["query"] == "" then return .JSString~new("")
        return .JSString~new("?" || data["query"])
      end
      when prop == "searchParams" then return data["searchParams"]
      when prop == "hash" then do
        if data["fragment"]~identityHash == .nil~identityHash then do
          return .JSString~new("")
        end
        if data["fragment"] == "" then return .JSString~new("")
        return .JSString~new("#" || data["fragment"])
      end
      when prop == "origin" then do
        return .JSString~new(.JSPlatform~urlOrigin(data))
      end
      otherwise return .JSUndefined~instance
    end
  end
  if left(member, 4) == "set." then do
    prop = substr(member, 5)
    value = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
    dummy = .JSPlatform~urlSet(interp, data, prop, value)
    return .JSUndefined~instance
  end
  select
    when member == "toString" then do
      return .JSString~new(.JSPlatform~serializeUrl(data))
    end
    when member == "toJSON" then do
      return .JSString~new(.JSPlatform~serializeUrl(data))
    end
    otherwise do
      interp~throwTypeError("unknown platform native URL."member)
    end
  end

::method urlSet class unguarded
  use strict arg interp, data, prop, value
  numeric digits 17
  select
    when prop == "href" then do
      parsed = .JSPlatform~parseUrl(value, .nil)
      if parsed~identityHash \== .nil~identityHash then do
        dummy = .JSPlatform~urlReplaceData(data, parsed)
      end
    end
    when prop == "protocol" then do
      candidate = value
      if right(candidate, 1) == ":" then do
        candidate = left(candidate, length(candidate) - 1)
      end
      split = .JSPlatform~splitScheme(candidate || ":x")
      if split~identityHash \== .nil~identityHash then do
        newScheme = split["scheme"]
        /* cannot switch between special and non-special, or to
           file with credentials/port; simplified guard */
        oldSpecial = .JSPlatform~isSpecialScheme(data["scheme"])
        newSpecial = .JSPlatform~isSpecialScheme(newScheme)
        if oldSpecial = newSpecial then do
          if data["hasAuthority"] then do
            if newScheme \== "file" then do
              data["scheme"] = newScheme
              if data["port"] == .JSPlatform~defaultPort(newScheme) then do
                data["port"] = ""
              end
            end
          end
          else if \data["opaque"] then data["scheme"] = newScheme
          else if \newSpecial then data["scheme"] = newScheme
        end
      end
    end
    when prop == "username" then do
      if data["hasAuthority"] then do
        if data["scheme"] \== "file" then do
          data["username"] = .JSPlatform~encodeUserinfo(value)
        end
      end
    end
    when prop == "password" then do
      if data["hasAuthority"] then do
        if data["scheme"] \== "file" then do
          data["password"] = .JSPlatform~encodeUserinfo(value)
        end
      end
    end
    when prop == "hostname" then do
      if data["hasAuthority"] then do
        dummy = .JSPlatform~urlSetHost(data, value, 0)
      end
    end
    when prop == "host" then do
      if data["hasAuthority"] then do
        dummy = .JSPlatform~urlSetHost(data, value, 1)
      end
    end
    when prop == "port" then do
      if data["hasAuthority"] then do
        if data["scheme"] \== "file" then do
          if value == "" then data["port"] = ""
          else do
            digitsOnly = 1
            do i = 1 to length(value)
              if \.JSPlatform~isDigit(substr(value, i, 1)) then do
                digitsOnly = 0
              end
            end
            if digitsOnly then do
              portNum = value + 0
              if portNum <= 65535 then do
                data["port"] = portNum
                if data["port"] == ,
                    .JSPlatform~defaultPort(data["scheme"]) then do
                  data["port"] = ""
                end
              end
            end
          end
        end
      end
    end
    when prop == "pathname" then do
      if \data["opaque"] then do
        path = value
        if data["hasAuthority"] then do
          if .JSPlatform~isSpecialScheme(data["scheme"]) then do
            path = translate(path, "/", "\")
          end
          if left(path, 1) \== "/" then path = "/" || path
        end
        data["path"] = .JSPlatform~normalizePath(path)
        if data["hasAuthority"] then do
          if data["path"] == "" then data["path"] = "/"
        end
      end
    end
    when prop == "search" then do
      if value == "" then data["query"] = .nil
      else do
        query = value
        if left(query, 1) == "?" then query = substr(query, 2)
        data["query"] = .JSPlatform~encodeQuery(query)
      end
      dummy = .JSPlatform~urlSyncSearchParams(data)
    end
    when prop == "hash" then do
      if value == "" then data["fragment"] = .nil
      else do
        frag = value
        if left(frag, 1) == "#" then frag = substr(frag, 2)
        data["fragment"] = .JSPlatform~encodeQuery(frag)
      end
    end
    otherwise nop
  end
  return data

::method urlSetHost class unguarded
  use strict arg data, value, allowPort
  if value == "" then do
    if data["scheme"] == "file" then data["host"] = ""
    return data
  end
  probe = .JSPlatform~copyUrlData(data)
  authority = value
  if \allowPort then do
    /* hostname setter: a colon makes it invalid, ignore */
    if left(value, 1) \== "[" then do
      if pos(":", value) > 0 then return data
    end
  end
  if .JSPlatform~parseAuthority(probe, authority) ,
      ~identityHash == .nil~identityHash then return data
  if probe["host"] == "" then do
    if .JSPlatform~isSpecialScheme(data["scheme"]) then do
      if data["scheme"] \== "file" then return data
    end
  end
  data["host"] = probe["host"]
  if allowPort then do
    if probe["port"] \== "" then data["port"] = probe["port"]
    else if pos(":", value) > 0 then data["port"] = ""
  end
  return data

/* ---- pair-list class handlers ---- */

::method pairListMethod class unguarded
  use strict arg interp, thisVal, args, member, brand, kind
  data = .JSPlatform~requireData(interp, thisVal, brand, ,
    brand".prototype."member)
  entries = data["entries"]
  caseInsensitive = kind == "headers"
  if member == "get.size" then do
    return .JSNumber~new(.JSPlatform~pairCount(entries))
  end
  select
    when member == "get" then do
      name = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      if kind == "headers" then do
        name = .JSPlatform~normalizeHeaderName(interp, name)
        combined = .JSPlatform~pairCombined(entries)
        val = .JSPlatform~pairGet(combined, name, 1)
      end
      else val = .JSPlatform~pairGet(entries, name, caseInsensitive)
      if val~identityHash == .nil~identityHash then do
        return .JSNull~instance
      end
      if val~isA(.JSValue) then return val
      return .JSString~new(val)
    end
    when member == "getAll" then do
      name = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      values = .JSPlatform~pairGetAll(entries, name, caseInsensitive)
      items = .array~new
      do v over values
        if v~isA(.JSValue) then items~append(v)
        else items~append(.JSString~new(v))
      end
      return interp~makeArray(items)
    end
    when member == "has" then do
      name = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      if kind == "headers" then do
        name = .JSPlatform~normalizeHeaderName(interp, name)
      end
      found = .JSPlatform~pairHas(entries, name, caseInsensitive)
      if found then do
        valueArg = .JSPlatform~arg(args, 2)
        if \valueArg~isA(.JSUndefined) then do
          if kind \== "headers" then do
            wanted = .JSConvert~toStringJS(valueArg)
            found = 0
            do v over .JSPlatform~pairGetAll(entries, name, ,
                caseInsensitive)
              if .JSPlatform~pairValueString(v) == wanted then found = 1
            end
          end
        end
      end
      return .JSConvert~bool(found)
    end
    when member == "set" then do
      name = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      value = .JSPlatform~arg(args, 2)
      if kind == "headers" then do
        name = .JSPlatform~normalizeHeaderName(interp, name)
        value = .JSPlatform~normalizeHeaderValue(interp, ,
          .JSConvert~toStringJS(value))
      end
      else if kind == "formdata" then do
        if \value~isA(.JSString) then do
          value = .JSString~new(.JSConvert~toStringJS(value))
        end
      end
      else value = .JSConvert~toStringJS(value)
      dummy = .JSPlatform~pairSet(entries, name, value, caseInsensitive)
      dummy = .JSPlatform~pairMutated(data, kind)
      return .JSUndefined~instance
    end
    when member == "append" then do
      name = .JSPlatform~arg(args, 1)
      value = .JSPlatform~arg(args, 2)
      if kind == "headers" then do
        nameStr = .JSPlatform~normalizeHeaderName(interp, ,
          .JSConvert~toStringJS(name))
        existing = .JSPlatform~pairGet(entries, nameStr, 1)
        newVal = .JSPlatform~normalizeHeaderValue(interp, ,
          .JSConvert~toStringJS(value))
        if existing~identityHash == .nil~identityHash then do
          dummy = .JSPlatform~pairAppend(entries, nameStr, newVal)
        end
        else do
          dummy = .JSPlatform~pairSet(entries, nameStr, ,
            existing || ", " || newVal, 1)
        end
      end
      else dummy = .JSPlatform~appendPair(interp, entries, kind, ,
        name, value)
      dummy = .JSPlatform~pairMutated(data, kind)
      return .JSUndefined~instance
    end
    when member == "delete" then do
      name = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      if kind == "headers" then do
        name = .JSPlatform~normalizeHeaderName(interp, name)
      end
      valueFilter = .nil
      valueArg = .JSPlatform~arg(args, 2)
      if \valueArg~isA(.JSUndefined) then do
        if kind \== "headers" then do
          valueFilter = .JSConvert~toStringJS(valueArg)
        end
      end
      dummy = .JSPlatform~pairDelete(interp, entries, name, ,
        caseInsensitive, valueFilter)
      dummy = .JSPlatform~pairMutated(data, kind)
      return .JSUndefined~instance
    end
    when member == "entries" then do
      return .JSPlatform~makeIterator(interp, ,
        .JSPlatform~pairItems(interp, ,
          .JSPlatform~liveForKind(entries, kind), "entries"))
    end
    when member == "keys" then do
      return .JSPlatform~makeIterator(interp, ,
        .JSPlatform~pairItems(interp, ,
          .JSPlatform~liveForKind(entries, kind), "keys"))
    end
    when member == "values" then do
      return .JSPlatform~makeIterator(interp, ,
        .JSPlatform~pairItems(interp, ,
          .JSPlatform~liveForKind(entries, kind), "values"))
    end
    when member == "forEach" then do
      return .JSPlatform~pairForEach(interp, thisVal, ,
        .JSPlatform~liveForKind(entries, kind), args, ,
        brand".prototype.forEach")
    end
    when member == "toString" then do
      if kind == "usp" then do
        return .JSString~new(.JSPlatform~uspSerialize(entries))
      end
      return .JSString~new("[object "brand"]")
    end
    when member == "sort" then do
      live = .JSPlatform~pairLive(entries)
      /* stable insertion sort by name */
      do i = 2 to live~items
        j = i
        do while j > 1
          if live[j - 1]["name"] <<= live[j]["name"] then leave
          tmp = live[j - 1]
          live[j - 1] = live[j]
          live[j] = tmp
          j = j - 1
        end
      end
      data["entries"] = live
      dummy = .JSPlatform~pairMutated(data, kind)
      return .JSUndefined~instance
    end
    when member == "getSetCookie" then do
      return interp~makeArray(.array~new)
    end
    otherwise do
      interp~throwTypeError("unknown platform native " ,
        brand"."member)
    end
  end

::method liveForKind class unguarded
  use strict arg entries, kind
  if kind == "headers" then return .JSPlatform~pairCombined(entries)
  return .JSPlatform~pairLive(entries)

::method pairMutated class unguarded
  use strict arg data, kind
  if kind == "usp" then dummy = .JSPlatform~uspSyncToUrl(data)
  return data

/* ---- Event / Abort handlers ---- */

::method eventMethod class unguarded
  use strict arg interp, thisVal, args, member, brand
  data = .JSPlatform~requireData(interp, thisVal, "Event CustomEvent", ,
    brand".prototype."member)
  if left(member, 4) == "get." then do
    prop = substr(member, 5)
    select
      when prop == "type" then return .JSString~new(data["type"])
      when prop == "bubbles" then return .JSConvert~bool(data["bubbles"])
      when prop == "cancelable" then do
        return .JSConvert~bool(data["cancelable"])
      end
      when prop == "composed" then return .JSConvert~bool(data["composed"])
      when prop == "defaultPrevented" then do
        return .JSConvert~bool(data["defaultPrevented"])
      end
      when prop == "target" then return data["target"]
      when prop == "srcElement" then return data["target"]
      when prop == "currentTarget" then return data["currentTarget"]
      when prop == "eventPhase" then do
        return .JSNumber~new(data["eventPhase"])
      end
      when prop == "timeStamp" then do
        return .JSNumber~new(data["timeStamp"])
      end
      when prop == "isTrusted" then return .JSBoolean~false
      when prop == "returnValue" then do
        return .JSConvert~bool(\data["defaultPrevented"])
      end
      when prop == "cancelBubble" then do
        return .JSConvert~bool(data["stopPropagation"])
      end
      when prop == "detail" then return data["detail"]
      otherwise return .JSUndefined~instance
    end
  end
  select
    when member == "preventDefault" then do
      if data["cancelable"] then data["defaultPrevented"] = 1
      return .JSUndefined~instance
    end
    when member == "stopPropagation" then do
      data["stopPropagation"] = 1
      return .JSUndefined~instance
    end
    when member == "stopImmediatePropagation" then do
      data["stopPropagation"] = 1
      data["stopImmediate"] = 1
      return .JSUndefined~instance
    end
    when member == "composedPath" then do
      items = .array~new
      if data["currentTarget"]~isObject then do
        items~append(data["currentTarget"])
      end
      return interp~makeArray(items)
    end
    otherwise do
      interp~throwTypeError("unknown platform native "brand"."member)
    end
  end

::method eventTargetMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, ,
    "EventTarget AbortSignal", "EventTarget.prototype."member)
  select
    when member == "addEventListener" then do
      type = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      dummy = .JSPlatform~addListener(interp, data, type, ,
        .JSPlatform~arg(args, 2), .JSPlatform~arg(args, 3))
      return .JSUndefined~instance
    end
    when member == "removeEventListener" then do
      type = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      dummy = .JSPlatform~removeListener(interp, data, type, ,
        .JSPlatform~arg(args, 2), .JSPlatform~arg(args, 3))
      return .JSUndefined~instance
    end
    when member == "dispatchEvent" then do
      eventObj = .JSPlatform~arg(args, 1)
      if \.JSPlatform~hasBrand(eventObj, "Event") then do
        if \.JSPlatform~hasBrand(eventObj, "CustomEvent") then do
          interp~throwTypeError("The provided value is not of " ,
            "type 'Event'")
        end
      end
      notPrevented = .JSPlatform~dispatchTo(interp, thisVal, eventObj)
      return .JSConvert~bool(notPrevented)
    end
    otherwise do
      interp~throwTypeError("unknown platform native " ,
        "EventTarget."member)
    end
  end

::method abortSignalMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "AbortSignal", ,
    "AbortSignal.prototype."member)
  if member == "get.aborted" then do
    return .JSConvert~bool(data["aborted"])
  end
  if member == "get.reason" then return data["reason"]
  if member == "get.onabort" then do
    do entry over data["listeners"]
      if entry["onabort"] then do
        if \entry["removed"] then return entry["cb"]
      end
    end
    return .JSNull~instance
  end
  if member == "set.onabort" then do
    do entry over data["listeners"]
      if entry["onabort"] then entry["removed"] = 1
    end
    cb = .JSPlatform~arg(args, 1)
    if cb~isObject then do
      dummy = .JSPlatform~addListener(interp, data, "abort", cb, ,
        .JSUndefined~instance)
      lastEntry = data["listeners"][data["listeners"]~items]
      lastEntry["onabort"] = 1
    end
    return .JSUndefined~instance
  end
  if member == "throwIfAborted" then do
    if data["aborted"] then .JSPlatform~throwValue(data["reason"])
    return .JSUndefined~instance
  end
  /* inherited EventTarget methods */
  return .JSPlatform~eventTargetMethod(interp, thisVal, args, member)

::method abortControllerMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "AbortController", ,
    "AbortController.prototype."member)
  if member == "get.signal" then return data["signal"]
  if member == "abort" then do
    hasReason = args~items >= 1
    dummy = .JSPlatform~abortSignalNow(interp, data["signal"], ,
      hasReason, .JSPlatform~arg(args, 1))
    return .JSUndefined~instance
  end
  interp~throwTypeError("unknown platform native " ,
    "AbortController."member)

/* ---- ArrayBuffer / typed array / DataView handlers ---- */

::method arrayBufferMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "ArrayBuffer", ,
    "ArrayBuffer.prototype."member)
  if left(member, 4) == "get." then do
    prop = substr(member, 5)
    select
      when prop == "byteLength" then do
        return .JSNumber~new(data["bytes"]~items)
      end
      when prop == "maxByteLength" then do
        return .JSNumber~new(data["bytes"]~items)
      end
      when prop == "detached" then return .JSBoolean~false
      when prop == "resizable" then return .JSBoolean~false
      otherwise return .JSUndefined~instance
    end
  end
  if member == "slice" then do
    len = data["bytes"]~items
    startIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 1), len, 0)
    endIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 2), len, len)
    if endIdx < startIdx then endIdx = startIdx
    bytes = .array~new
    do i = startIdx + 1 to endIdx
      bytes~append(data["bytes"][i])
    end
    return .JSPlatform~makeArrayBuffer(interp, bytes)
  end
  if member == "resize" then do
    interp~throwTypeError("ArrayBuffer.prototype.resize: " ,
      "this ArrayBuffer is not resizable")
  end
  interp~throwTypeError("unknown platform native ArrayBuffer."member)

/* One handler for all eleven typed array brands; the brand is
   taken from the receiver, so a method extracted from one
   brand's prototype works on another brand, as in spec. */
::method typedMethod class unguarded
  use strict arg interp, thisVal, args, member
  numeric digits 20
  data = .JSPlatform~requireData(interp, thisVal, ,
    .JSPlatform~typedBrands, "TypedArray.prototype."member)
  brand = data["brand"]
  size = .JSPlatform~elemSize(brand)
  len = data["length"]
  offset = data["offset"]
  bytes = data["bytes"]
  if left(member, 4) == "get." then do
    prop = substr(member, 5)
    select
      when prop == "length" then return .JSNumber~new(len)
      when prop == "byteLength" then do
        return .JSNumber~new(data["byteLength"])
      end
      when prop == "byteOffset" then return .JSNumber~new(offset)
      when prop == "buffer" then return data["buffer"]
      otherwise return .JSUndefined~instance
    end
  end
  select
    when member == "set" then do
      src = .JSPlatform~arg(args, 1)
      startIdx = .JSPlatform~toIntegerOrInf(.JSPlatform~arg(args, 2))
      if startIdx == "-Infinity" then do
        interp~throwError("RangeError", "Offset is outside the " ,
          "bounds of the array")
      end
      if startIdx == "Infinity" then do
        interp~throwError("RangeError", "Offset is outside the " ,
          "bounds of the array")
      end
      if startIdx < 0 then do
        interp~throwError("RangeError", "Offset is outside the " ,
          "bounds of the array")
      end
      if \src~isObject then do
        interp~throwTypeError(brand".prototype.set: argument is " ,
          "not an object")
      end
      srcBrand = .JSPlatform~brandOf(src)
      if .JSPlatform~isTypedBrand(srcBrand) then do
        if .JSPlatform~isBigBrand(brand) then do
          if \.JSPlatform~isBigBrand(srcBrand) then do
            interp~throwTypeError("Cannot convert a " || srcBrand ,
              " to a " || brand)
          end
        end
        else if .JSPlatform~isBigBrand(srcBrand) then do
          interp~throwTypeError("Cannot convert a " || srcBrand ,
            " to a " || brand)
        end
        srcData = .JSPlatform~dataOf(src)
        if startIdx + srcData["length"] > len then do
          interp~throwError("RangeError", "Offset is outside the " ,
            "bounds of the array")
        end
        if srcBrand == brand then do
          /* byte copy from a snapshot: preserves NaN payloads
             and is safe when the views overlap */
          snap = .JSPlatform~viewBytesCopy(srcData)
          do i = 1 to snap~items
            bytes[offset + startIdx * size + i] = snap[i]
          end
        end
        else do
          values = .JSPlatform~elementValues(srcData)
          do i = 1 to values~items
            dummy = .JSPlatform~writeElement(data, ,
              startIdx + i - 1, values[i])
          end
        end
        return .JSUndefined~instance
      end
      values = .JSPlatform~collectValues(interp, src)
      if startIdx + values~items > len then do
        interp~throwError("RangeError", "Offset is outside the " ,
          "bounds of the array")
      end
      do i = 1 to values~items
        dummy = .JSPlatform~writeElement(data, startIdx + i - 1, ,
          values[i])
      end
      return .JSUndefined~instance
    end
    when member == "subarray" then do
      startIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 1), len, 0)
      endIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 2), len, len)
      if endIdx < startIdx then endIdx = startIdx
      return .JSPlatform~makeTyped(interp, brand, bytes, ,
        offset + startIdx * size, endIdx - startIdx, data["buffer"])
    end
    when member == "slice" then do
      startIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 1), len, 0)
      endIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 2), len, len)
      if endIdx < startIdx then endIdx = startIdx
      copyBytes = .array~new
      do i = startIdx * size + 1 to endIdx * size
        copyBytes~append(bytes[offset + i])
      end
      return .JSPlatform~typedFromByteCopy(interp, brand, copyBytes)
    end
    when member == "fill" then do
      fillVal = .JSPlatform~convertElement(brand, ,
        .JSPlatform~arg(args, 1))
      startIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 2), len, 0)
      endIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 3), len, len)
      do i = startIdx to endIdx - 1
        dummy = .JSPlatform~writeElement(data, i, fillVal)
      end
      return thisVal
    end
    when member == "copyWithin" then do
      target = .JSPlatform~relIndex(.JSPlatform~arg(args, 1), len, 0)
      startIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 2), len, 0)
      endIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 3), len, len)
      count = min(endIdx - startIdx, len - target)
      if count > 0 then do
        snap = .array~new
        do i = 1 to count * size
          snap~append(bytes[offset + startIdx * size + i])
        end
        do i = 1 to snap~items
          bytes[offset + target * size + i] = snap[i]
        end
      end
      return thisVal
    end
    when member == "reverse" then do
      snap = .JSPlatform~viewBytesCopy(data)
      do e = 0 to len - 1
        srcPos = (len - 1 - e) * size
        do b = 1 to size
          bytes[offset + e * size + b] = snap[srcPos + b]
        end
      end
      return thisVal
    end
    when member == "toReversed" then do
      snap = .JSPlatform~viewBytesCopy(data)
      copyBytes = .JSPlatform~zeroBytes(data["byteLength"])
      do e = 0 to len - 1
        srcPos = (len - 1 - e) * size
        do b = 1 to size
          copyBytes[e * size + b] = snap[srcPos + b]
        end
      end
      return .JSPlatform~typedFromByteCopy(interp, brand, copyBytes)
    end
    when member == "sort" then do
      cmpFn = .JSPlatform~sortComparator(interp, brand, args)
      dummy = .JSPlatform~sortData(interp, data, cmpFn)
      return thisVal
    end
    when member == "toSorted" then do
      cmpFn = .JSPlatform~sortComparator(interp, brand, args)
      copy = .JSPlatform~typedFromByteCopy(interp, brand, ,
        .JSPlatform~viewBytesCopy(data))
      dummy = .JSPlatform~sortData(interp, ,
        .JSPlatform~dataOf(copy), cmpFn)
      return copy
    end
    when member == "with" then do
      idx = .JSPlatform~toIntegerOrInf(.JSPlatform~arg(args, 1))
      if idx == "Infinity" then do
        interp~throwError("RangeError", "Invalid or out-of-bounds index")
      end
      if idx == "-Infinity" then do
        interp~throwError("RangeError", "Invalid or out-of-bounds index")
      end
      if idx < 0 then idx = len + idx
      if idx < 0 then do
        interp~throwError("RangeError", "Invalid or out-of-bounds index")
      end
      if idx >= len then do
        interp~throwError("RangeError", "Invalid or out-of-bounds index")
      end
      copy = .JSPlatform~typedFromByteCopy(interp, brand, ,
        .JSPlatform~viewBytesCopy(data))
      dummy = .JSPlatform~writeElement(.JSPlatform~dataOf(copy), ,
        idx, .JSPlatform~arg(args, 2))
      return copy
    end
    when member == "indexOf" then do
      search = .JSPlatform~arg(args, 1)
      fromIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 2), len, 0)
      do i = fromIdx to len - 1
        if .JSPlatform~elementEquals(search, ,
            .JSPlatform~readElement(data, i), 0) then do
          return .JSNumber~new(i)
        end
      end
      return .JSNumber~new(-1)
    end
    when member == "includes" then do
      search = .JSPlatform~arg(args, 1)
      fromIdx = .JSPlatform~relIndex(.JSPlatform~arg(args, 2), len, 0)
      do i = fromIdx to len - 1
        if .JSPlatform~elementEquals(search, ,
            .JSPlatform~readElement(data, i), 1) then do
          return .JSBoolean~true
        end
      end
      return .JSBoolean~false
    end
    when member == "lastIndexOf" then do
      search = .JSPlatform~arg(args, 1)
      fromArg = .JSPlatform~arg(args, 2)
      if fromArg~isA(.JSUndefined) then fromIdx = len - 1
      else do
        n = .JSPlatform~toIntegerOrInf(fromArg)
        if n == "-Infinity" then return .JSNumber~new(-1)
        if n == "Infinity" then fromIdx = len - 1
        else if n >= 0 then fromIdx = min(n, len - 1)
        else fromIdx = len + n
      end
      do i = fromIdx to 0 by -1
        if .JSPlatform~elementEquals(search, ,
            .JSPlatform~readElement(data, i), 0) then do
          return .JSNumber~new(i)
        end
      end
      return .JSNumber~new(-1)
    end
    when member == "join" then do
      sep = ","
      sepArg = .JSPlatform~arg(args, 1)
      if \sepArg~isA(.JSUndefined) then do
        sep = .JSConvert~toStringJS(sepArg)
      end
      pieces = .array~new
      do i = 0 to len - 1
        pieces~append(.JSConvert~toStringJS( ,
          .JSPlatform~readElement(data, i)))
      end
      return .JSString~new(pieces~toString("L", sep))
    end
    when member == "toString" then do
      pieces = .array~new
      do i = 0 to len - 1
        pieces~append(.JSConvert~toStringJS( ,
          .JSPlatform~readElement(data, i)))
      end
      return .JSString~new(pieces~toString("L", ","))
    end
    when member == "toLocaleString" then do
      fmtData = .JSPlatform~buildNumberFormatData(interp, ,
        .JSPlatform~arg(args, 1), .JSPlatform~arg(args, 2))
      pieces = .array~new
      do i = 0 to len - 1
        elem = .JSPlatform~readElement(data, i)
        if elem~isA(.JSBigInt) then do
          pieces~append(.JSPlatform~groupBigInt(elem~value))
        end
        else do
          formatted = .JSPlatform~formatNumberIntl(fmtData, ,
            .JSConvert~toNumberPrimitive(elem))
          pieces~append(formatted["text"])
        end
      end
      return .JSString~new(pieces~toString("L", ","))
    end
    when member == "at" then do
      idx = .JSPlatform~toIntegerOrInf(.JSPlatform~arg(args, 1))
      if idx == "Infinity" then return .JSUndefined~instance
      if idx == "-Infinity" then return .JSUndefined~instance
      if idx < 0 then idx = len + idx
      if idx < 0 then return .JSUndefined~instance
      if idx >= len then return .JSUndefined~instance
      return .JSPlatform~readElement(data, idx)
    end
    when member == "forEach" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      do i = 0 to len - 1
        dummy = interp~callFunction(cb, cbThis, .array~of( ,
          .JSPlatform~readElement(data, i), .JSNumber~new(i), thisVal))
      end
      return .JSUndefined~instance
    end
    when member == "map" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      out = .JSPlatform~typedFromByteCopy(interp, brand, ,
        .JSPlatform~zeroBytes(data["byteLength"]))
      outData = .JSPlatform~dataOf(out)
      do i = 0 to len - 1
        mapped = interp~callFunction(cb, cbThis, .array~of( ,
          .JSPlatform~readElement(data, i), .JSNumber~new(i), thisVal))
        dummy = .JSPlatform~writeElement(outData, i, mapped)
      end
      return out
    end
    when member == "filter" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      kept = .array~new
      do i = 0 to len - 1
        elem = .JSPlatform~readElement(data, i)
        keep = interp~callFunction(cb, cbThis, .array~of(elem, ,
          .JSNumber~new(i), thisVal))
        if .JSConvert~truthy(keep) then kept~append(elem)
      end
      return .JSPlatform~typedFromValues(interp, brand, kept)
    end
    when member == "find" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      do i = 0 to len - 1
        elem = .JSPlatform~readElement(data, i)
        hit = interp~callFunction(cb, cbThis, .array~of(elem, ,
          .JSNumber~new(i), thisVal))
        if .JSConvert~truthy(hit) then return elem
      end
      return .JSUndefined~instance
    end
    when member == "findIndex" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      do i = 0 to len - 1
        elem = .JSPlatform~readElement(data, i)
        hit = interp~callFunction(cb, cbThis, .array~of(elem, ,
          .JSNumber~new(i), thisVal))
        if .JSConvert~truthy(hit) then return .JSNumber~new(i)
      end
      return .JSNumber~new(-1)
    end
    when member == "findLast" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      do i = len - 1 to 0 by -1
        elem = .JSPlatform~readElement(data, i)
        hit = interp~callFunction(cb, cbThis, .array~of(elem, ,
          .JSNumber~new(i), thisVal))
        if .JSConvert~truthy(hit) then return elem
      end
      return .JSUndefined~instance
    end
    when member == "findLastIndex" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      do i = len - 1 to 0 by -1
        elem = .JSPlatform~readElement(data, i)
        hit = interp~callFunction(cb, cbThis, .array~of(elem, ,
          .JSNumber~new(i), thisVal))
        if .JSConvert~truthy(hit) then return .JSNumber~new(i)
      end
      return .JSNumber~new(-1)
    end
    when member == "every" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      do i = 0 to len - 1
        hit = interp~callFunction(cb, cbThis, .array~of( ,
          .JSPlatform~readElement(data, i), .JSNumber~new(i), thisVal))
        if \.JSConvert~truthy(hit) then return .JSBoolean~false
      end
      return .JSBoolean~true
    end
    when member == "some" then do
      cb = .JSPlatform~requireCallback(interp, brand, member, args)
      cbThis = .JSPlatform~arg(args, 2)
      do i = 0 to len - 1
        hit = interp~callFunction(cb, cbThis, .array~of( ,
          .JSPlatform~readElement(data, i), .JSNumber~new(i), thisVal))
        if .JSConvert~truthy(hit) then return .JSBoolean~true
      end
      return .JSBoolean~false
    end
    when member == "reduce" then do
      return .JSPlatform~reduceTyped(interp, thisVal, data, args, 0)
    end
    when member == "reduceRight" then do
      return .JSPlatform~reduceTyped(interp, thisVal, data, args, 1)
    end
    when member == "keys" then do
      return .JSPlatform~makeTypedIterator(interp, data, "keys")
    end
    when member == "values" then do
      return .JSPlatform~makeTypedIterator(interp, data, "values")
    end
    when member == "entries" then do
      return .JSPlatform~makeTypedIterator(interp, data, "entries")
    end
    otherwise do
      interp~throwTypeError("unknown platform native "brand"."member)
    end
  end

/* Back-compatible name. */
::method uint8Method class unguarded
  use strict arg interp, thisVal, args, member
  return .JSPlatform~typedMethod(interp, thisVal, args, member)

::method requireCallback class unguarded
  use strict arg interp, brand, member, args
  cb = .JSPlatform~arg(args, 1)
  if \cb~isA(.JSFunction) then do
    interp~throwTypeError(brand".prototype."member": " ,
      "callback is not a function")
  end
  return cb

/* Comparator argument: .nil for default ordering. */
::method sortComparator class unguarded
  use strict arg interp, brand, args
  cmpFn = .JSPlatform~arg(args, 1)
  if cmpFn~isA(.JSUndefined) then return .nil
  if \cmpFn~isA(.JSFunction) then do
    interp~throwTypeError(brand".prototype.sort: " ,
      "comparator is not a function")
  end
  return cmpFn

::method reduceTyped class unguarded
  use strict arg interp, thisVal, data, args, fromRight
  brand = data["brand"]
  cb = .JSPlatform~requireCallback(interp, brand, "reduce", args)
  len = data["length"]
  if args~items >= 2 then do
    acc = args[2]
    if fromRight then startIdx = len - 1
    else startIdx = 0
  end
  else do
    if len = 0 then do
      interp~throwTypeError("Reduce of empty array with no " ,
        "initial value")
    end
    if fromRight then do
      acc = .JSPlatform~readElement(data, len - 1)
      startIdx = len - 2
    end
    else do
      acc = .JSPlatform~readElement(data, 0)
      startIdx = 1
    end
  end
  if fromRight then do
    do i = startIdx to 0 by -1
      acc = interp~callFunction(cb, .JSUndefined~instance, ,
        .array~of(acc, .JSPlatform~readElement(data, i), ,
        .JSNumber~new(i), thisVal))
    end
  end
  else do
    do i = startIdx to len - 1
      acc = interp~callFunction(cb, .JSUndefined~instance, ,
        .array~of(acc, .JSPlatform~readElement(data, i), ,
        .JSNumber~new(i), thisVal))
    end
  end
  return acc

/* Group a BigInt decimal string in threes (en-GB/en-US shape). */
::method groupBigInt class unguarded
  use strict arg s
  sign = ""
  digits = s
  if left(digits, 1) == "-" then do
    sign = "-"
    digits = substr(digits, 2)
  end
  out = ""
  do while length(digits) > 3
    out = "," || right(digits, 3) || out
    digits = left(digits, length(digits) - 3)
  end
  return sign || digits || out

::method dataViewMethod class unguarded
  use strict arg interp, thisVal, args, member
  numeric digits 40
  data = .JSPlatform~requireData(interp, thisVal, "DataView", ,
    "DataView.prototype."member)
  if left(member, 4) == "get." then do
    prop = substr(member, 5)
    select
      when prop == "buffer" then return data["buffer"]
      when prop == "byteLength" then do
        return .JSNumber~new(data["byteLength"])
      end
      when prop == "byteOffset" then do
        return .JSNumber~new(data["offset"])
      end
      otherwise return .JSUndefined~instance
    end
  end
  isGet = 0
  if left(member, 3) == "get" then do
    isGet = 1
    kind = substr(member, 4)
  end
  else if left(member, 3) == "set" then kind = substr(member, 4)
  else do
    interp~throwTypeError("unknown platform native DataView."member)
  end
  select
    when kind == "Int8" then do
      size = 1
      signed = 1
      isFloat = 0
      isBig = 0
    end
    when kind == "Uint8" then do
      size = 1
      signed = 0
      isFloat = 0
      isBig = 0
    end
    when kind == "Int16" then do
      size = 2
      signed = 1
      isFloat = 0
      isBig = 0
    end
    when kind == "Uint16" then do
      size = 2
      signed = 0
      isFloat = 0
      isBig = 0
    end
    when kind == "Int32" then do
      size = 4
      signed = 1
      isFloat = 0
      isBig = 0
    end
    when kind == "Uint32" then do
      size = 4
      signed = 0
      isFloat = 0
      isBig = 0
    end
    when kind == "Float32" then do
      size = 4
      signed = 0
      isFloat = 1
      isBig = 0
    end
    when kind == "Float64" then do
      size = 8
      signed = 0
      isFloat = 1
      isBig = 0
    end
    when kind == "BigInt64" then do
      size = 8
      signed = 1
      isFloat = 0
      isBig = 1
    end
    when kind == "BigUint64" then do
      size = 8
      signed = 0
      isFloat = 0
      isBig = 1
    end
    otherwise do
      interp~throwTypeError("unknown platform native " ,
        "DataView."member)
    end
  end
  viewOffset = .JSPlatform~toIndex(interp, .JSPlatform~arg(args, 1), ,
    "offset")
  if isGet then do
    littleEndian = .JSConvert~truthy(.JSPlatform~arg(args, 2))
    if viewOffset + size > data["byteLength"] then do
      interp~throwError("RangeError", "Offset is outside the " ,
        "bounds of the DataView")
    end
    raw = .JSPlatform~readUnsigned(data["bytes"], ,
      data["offset"] + viewOffset, size, littleEndian)
    if isFloat then do
      bits = 32
      if size = 8 then bits = 64
      return .JSNumber~new(.JSPlatform~floatBitsToString(raw, bits))
    end
    if signed then do
      if raw >= 2 ** (size * 8 - 1) then raw = raw - 2 ** (size * 8)
    end
    if isBig then return .JSBigInt~new(raw)
    return .JSNumber~new(raw)
  end
  /* set: convert the value, then check bounds, then store */
  value = .JSPlatform~arg(args, 2)
  littleEndian = .JSConvert~truthy(.JSPlatform~arg(args, 3))
  if isBig then do
    big = .JSConvert~toBigInt(value)
    numeric digits max(50, length(big~value) + 10)
    raw = big~value // (2 ** 64)
    if raw < 0 then raw = raw + 2 ** 64
  end
  else if isFloat then do
    n = .JSConvert~toNumber(value)
    bits = 32
    if size = 8 then bits = 64
    raw = .JSPlatform~encodeFloatString(n, bits)
  end
  else do
    n = .JSConvert~toNumber(value)
    if n == "NaN" then n = 0
    if n == "Infinity" then n = 0
    if n == "-Infinity" then n = 0
    numeric digits 50
    modulus = 2 ** (size * 8)
    raw = trunc(n) // modulus
    if raw < 0 then raw = raw + modulus
  end
  if viewOffset + size > data["byteLength"] then do
    interp~throwError("RangeError", "Offset is outside the " ,
      "bounds of the DataView")
  end
  dummy = .JSPlatform~storeUnsigned(data["bytes"], ,
    data["offset"] + viewOffset, size, raw, littleEndian)
  return .JSUndefined~instance

/* ---- Request / Response handlers ---- */

::method requestMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "Request", ,
    "Request.prototype."member)
  if left(member, 4) == "get." then do
    prop = substr(member, 5)
    select
      when prop == "url" then return .JSString~new(data["url"])
      when prop == "method" then return .JSString~new(data["method"])
      when prop == "headers" then return data["headers"]
      when prop == "signal" then return data["signal"]
      when prop == "bodyUsed" then return .JSConvert~bool(data["bodyUsed"])
      when prop == "keepalive" then do
        return .JSConvert~bool(data["keepalive"])
      end
      otherwise return .JSString~new(data[prop])
    end
  end
  select
    when member == "text" then do
      return .JSPlatform~bodyRead(interp, data, "text")
    end
    when member == "json" then do
      return .JSPlatform~bodyRead(interp, data, "json")
    end
    when member == "arrayBuffer" then do
      return .JSPlatform~bodyRead(interp, data, "arrayBuffer")
    end
    when member == "clone" then do
      copy = .JSPlatform~cloneBodyData(interp, data, "Request")
      return .JSPlatform~makeInstance(interp, "Request", copy)
    end
    otherwise do
      interp~throwTypeError("unknown platform native Request."member)
    end
  end

::method responseMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "Response", ,
    "Response.prototype."member)
  if left(member, 4) == "get." then do
    prop = substr(member, 5)
    select
      when prop == "status" then return .JSNumber~new(data["status"])
      when prop == "statusText" then do
        return .JSString~new(data["statusText"])
      end
      when prop == "ok" then do
        ok = 0
        if data["status"] >= 200 then do
          if data["status"] <= 299 then ok = 1
        end
        return .JSConvert~bool(ok)
      end
      when prop == "headers" then return data["headers"]
      when prop == "url" then return .JSString~new(data["url"])
      when prop == "bodyUsed" then return .JSConvert~bool(data["bodyUsed"])
      when prop == "redirected" then do
        return .JSConvert~bool(data["redirected"])
      end
      when prop == "type" then return .JSString~new(data["type"])
      otherwise return .JSUndefined~instance
    end
  end
  select
    when member == "text" then do
      return .JSPlatform~bodyRead(interp, data, "text")
    end
    when member == "json" then do
      return .JSPlatform~bodyRead(interp, data, "json")
    end
    when member == "arrayBuffer" then do
      return .JSPlatform~bodyRead(interp, data, "arrayBuffer")
    end
    when member == "clone" then do
      copy = .JSPlatform~cloneBodyData(interp, data, "Response")
      return .JSPlatform~makeInstance(interp, "Response", copy)
    end
    otherwise do
      interp~throwTypeError("unknown platform native Response."member)
    end
  end

/* ---- TextEncoder / TextDecoder / DOMException ---- */

::method textEncoderMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "TextEncoder", ,
    "TextEncoder.prototype."member)
  if member == "get.encoding" then return .JSString~new("utf-8")
  if member == "encode" then do
    input = .JSPlatform~arg(args, 1)
    if input~isA(.JSUndefined) then s = ""
    else s = .JSConvert~toStringJS(input)
    return .JSPlatform~uint8FromBytes(interp, ,
      .JSPlatform~utf8Encode(s))
  end
  if member == "encodeInto" then do
    s = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
    dest = .JSPlatform~arg(args, 2)
    if \.JSPlatform~hasBrand(dest, "Uint8Array") then do
      interp~throwTypeError("The provided value is not of type " ,
        "'Uint8Array'")
    end
    destData = .JSPlatform~dataOf(dest)
    encoded = .JSPlatform~utf8Encode(s)
    written = min(encoded~items, destData["length"])
    do i = 1 to written
      destData["bytes"][destData["offset"] + i] = encoded[i]
    end
    out = interp~makeObject
    /* read is in code units; byte-string engine, so bytes written
       is the closest honest count when truncated mid-string */
    if written = encoded~items then out~jsSet("read", ,
      .JSNumber~new(length(s)))
    else out~jsSet("read", .JSNumber~new(written))
    out~jsSet("written", .JSNumber~new(written))
    return out
  end
  interp~throwTypeError("unknown platform native TextEncoder."member)

::method textDecoderMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "TextDecoder", ,
    "TextDecoder.prototype."member)
  if member == "get.encoding" then return .JSString~new("utf-8")
  if member == "get.fatal" then return .JSConvert~bool(data["fatal"])
  if member == "get.ignoreBOM" then do
    return .JSConvert~bool(data["ignoreBOM"])
  end
  if member == "decode" then do
    input = .JSPlatform~arg(args, 1)
    raw = ""
    if input~isA(.JSUndefined) then raw = ""
    else if .JSPlatform~isViewBrand(.JSPlatform~brandOf(input)) then do
      raw = .JSPlatform~bytesToString( ,
        .JSPlatform~viewBytesCopy(.JSPlatform~dataOf(input)))
    end
    else if .JSPlatform~hasBrand(input, "ArrayBuffer") then do
      raw = .JSPlatform~bytesToString(.JSPlatform~dataOf(input)["bytes"])
    end
    else do
      interp~throwTypeError("The provided value is not of type " ,
        "'ArrayBuffer or ArrayBufferView'")
    end
    if \data["ignoreBOM"] then do
      if left(raw, 3) == "EFBBBF"x then raw = substr(raw, 4)
    end
    decoded = .JSPlatform~utf8Decode(raw, data["fatal"])
    if decoded~identityHash == .nil~identityHash then do
      interp~throwTypeError("The encoded data was not valid " ,
        "for encoding utf-8")
    end
    return .JSString~new(decoded)
  end
  interp~throwTypeError("unknown platform native TextDecoder."member)

::method domExceptionMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "DOMException", ,
    "DOMException.prototype."member)
  if member == "get.name" then return .JSString~new(data["name"])
  if member == "get.message" then return .JSString~new(data["message"])
  if member == "toString" then do
    if data["message"] == "" then return .JSString~new(data["name"])
    return .JSString~new(data["name"]": "data["message"])
  end
  if member == "get.code" then do
    codes = .directory~new
    codes["IndexSizeError"] = 1
    codes["HierarchyRequestError"] = 3
    codes["WrongDocumentError"] = 4
    codes["InvalidCharacterError"] = 5
    codes["NoModificationAllowedError"] = 7
    codes["NotFoundError"] = 8
    codes["NotSupportedError"] = 9
    codes["InvalidStateError"] = 11
    codes["SyntaxError"] = 12
    codes["InvalidModificationError"] = 13
    codes["NamespaceError"] = 14
    codes["TypeMismatchError"] = 17
    codes["SecurityError"] = 18
    codes["NetworkError"] = 19
    codes["AbortError"] = 20
    codes["URLMismatchError"] = 21
    codes["QuotaExceededError"] = 22
    codes["TimeoutError"] = 23
    codes["InvalidNodeTypeError"] = 24
    codes["DataCloneError"] = 25
    if codes~hasIndex(data["name"]) then do
      return .JSNumber~new(codes[data["name"]])
    end
    return .JSNumber~new(0)
  end
  interp~throwTypeError("unknown platform native DOMException."member)

/* ---- crypto / performance / Intl handlers ---- */

::method cryptoMethod class unguarded
  use strict arg interp, thisVal, args, member
  dummy = .JSPlatform~requireData(interp, thisVal, "Crypto", ,
    "Crypto.prototype."member)
  if member == "getRandomValues" then do
    arr = .JSPlatform~arg(args, 1)
    arrBrand = .JSPlatform~brandOf(arr)
    if \.JSPlatform~isTypedBrand(arrBrand) then do
      interp~throwTypeError("The provided value is not of type " ,
        "'Integer TypedArray'")
    end
    if .JSPlatform~isFloatBrand(arrBrand) then do
      interp~throwTypeError("The provided value is not of type " ,
        "'Integer TypedArray'")
    end
    arrData = .JSPlatform~dataOf(arr)
    if arrData["byteLength"] > 65536 then do
      .JSPlatform~throwNamed(interp, "QuotaExceededError", ,
        "The requested length exceeds 65,536 bytes")
    end
    fresh = .JSPlatform~randomBytes(arrData["byteLength"])
    do i = 1 to arrData["byteLength"]
      arrData["bytes"][arrData["offset"] + i] = fresh[i]
    end
    return arr
  end
  if member == "randomUUID" then do
    return .JSString~new(.JSPlatform~randomUuid)
  end
  interp~throwTypeError("unknown platform native Crypto."member)

::method performanceMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "Performance", ,
    "Performance.prototype."member)
  numeric digits 17
  if member == "get.timeOrigin" then do
    return .JSNumber~new(data["epochOrigin"])
  end
  if member == "now" then do
    /* time("E") resets on read in ooRexx; epoch diff instead */
    nowVal = .JSPlatform~epochMs(interp) - data["epochOrigin"]
    /* the host may let work take less of the page's time; what timers waited counts in full */
    if interp~pageClockRate \= 1 then nowVal = format(interp~virtualNow + nowVal / interp~pageClockRate, , 3)
    if nowVal < data["lastNow"] then nowVal = data["lastNow"]
    data["lastNow"] = nowVal
    return .JSNumber~new(nowVal)
  end
  /* nothing is recorded, so nothing is found */
  if wordpos(member, "getEntries getEntriesByType getEntriesByName") > 0 then return interp~makeArray(.array~new)
  if wordpos(member, "mark measure clearMarks clearMeasures") > 0 then return .JSUndefined~instance
  if member == "toJSON" then do
    out = interp~makeObject
    out~jsSet("timeOrigin", .JSNumber~new(data["epochOrigin"]))
    return out
  end
  interp~throwTypeError("unknown platform native Performance."member)

::method numberFormatMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "NumberFormat", ,
    "Intl.NumberFormat.prototype."member)
  if member == "get.format" then do
    cached = data["formatFn"]
    if cached~identityHash \== .nil~identityHash then return cached
    fn = .JSPlatform~makeNative(interp, "format", "platform.internal.nfFormat", 1)
    fn~defineHidden("[[IntlObject]]", thisVal)
    data["formatFn"] = fn
    return fn
  end
  if member == "formatToParts" then do
    value = .JSConvert~toNumber(.JSPlatform~arg(args, 1))
    formatted = .JSPlatform~formatNumberIntl(data, value)
    return .JSPlatform~partsToJs(interp, formatted["parts"])
  end
  if member == "resolvedOptions" then do
    out = interp~makeObject
    out~jsSet("locale", .JSString~new(data["locale"]))
    out~jsSet("numberingSystem", .JSString~new("latn"))
    out~jsSet("style", .JSString~new(data["style"]))
    if data["style"] == "currency" then do
      out~jsSet("currency", .JSString~new(data["currency"]))
      out~jsSet("currencyDisplay", .JSString~new("symbol"))
    end
    if data["style"] == "unit" then do
      out~jsSet("unit", .JSString~new(data["unit"]))
      out~jsSet("unitDisplay", .JSString~new("short"))
    end
    out~jsSet("minimumIntegerDigits", ,
      .JSNumber~new(data["minimumIntegerDigits"]))
    out~jsSet("minimumFractionDigits", ,
      .JSNumber~new(data["minimumFractionDigits"]))
    out~jsSet("maximumFractionDigits", ,
      .JSNumber~new(data["maximumFractionDigits"]))
    out~jsSet("useGrouping", .JSConvert~bool(data["useGrouping"]))
    out~jsSet("notation", .JSString~new(data["notation"]))
    out~jsSet("signDisplay", .JSString~new(data["signDisplay"]))
    return out
  end
  interp~throwTypeError("unknown platform native NumberFormat."member)

::method dateTimeFormatMethod class unguarded
  use strict arg interp, thisVal, args, member
  data = .JSPlatform~requireData(interp, thisVal, "DateTimeFormat", ,
    "Intl.DateTimeFormat.prototype."member)
  if member == "get.format" then do
    cached = data["formatFn"]
    if cached~identityHash \== .nil~identityHash then return cached
    fn = .JSPlatform~makeNative(interp, "format", "platform.internal.dtfFormat", 1)
    fn~defineHidden("[[IntlObject]]", thisVal)
    data["formatFn"] = fn
    return fn
  end
  if member == "formatToParts" then do
    ms = .JSPlatform~dateArgMs(interp, .JSPlatform~arg(args, 1))
    formatted = .JSPlatform~formatDateIntl(interp, data, ms)
    return .JSPlatform~partsToJs(interp, formatted["parts"])
  end
  if member == "resolvedOptions" then do
    out = interp~makeObject
    out~jsSet("locale", .JSString~new(data["locale"]))
    out~jsSet("calendar", .JSString~new("gregory"))
    out~jsSet("numberingSystem", .JSString~new("latn"))
    out~jsSet("timeZone", .JSString~new(data["timeZone"]))
    do field over .array~of("dateStyle", "timeStyle", "weekday", ,
        "year", "month", "day", "hour", "minute", "second")
      if data[field] \== "" then do
        out~jsSet(field, .JSString~new(data[field]))
      end
    end
    if data["hour"] \== "" then do
      if data["hour12"] then out~jsSet("hourCycle", .JSString~new("h12"))
      else out~jsSet("hourCycle", .JSString~new("h23"))
    end
    return out
  end
  interp~throwTypeError("unknown platform native " ,
    "DateTimeFormat."member)

::method dateArgMs class unguarded
  use strict arg interp, v
  numeric digits 17
  if v~isA(.JSUndefined) then return .JSPlatform~epochMs(interp)
  if .JSCollections~hasBrand(v, "Date") then do
    return .JSCollections~dateValue(interp, v, "Intl.DateTimeFormat")
  end
  return .JSConvert~toNumber(v)

::method intlMethod class unguarded
  use strict arg interp, thisVal, args, member
  if member == "getCanonicalLocales" then do
    localeArg = .JSPlatform~arg(args, 1)
    if localeArg~isA(.JSUndefined) then do
      return interp~makeArray(.array~new)
    end
    locale = .JSPlatform~intlLocale(interp, localeArg)
    return interp~makeArray(.array~of(.JSString~new(locale)))
  end
  if member == "supportedValuesOf" then do
    key = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
    select
      when key == "calendar" then do
        return interp~makeArray(.array~of(.JSString~new("gregory")))
      end
      when key == "currency" then do
        items = .array~new
        do code over "GBP USD EUR JPY CNY INR AUD CAD CHF"~makeArray(" ")
          items~append(.JSString~new(code))
        end
        return interp~makeArray(items)
      end
      when key == "numberingSystem" then do
        return interp~makeArray(.array~of(.JSString~new("latn")))
      end
      when key == "timeZone" then do
        return interp~makeArray(.array~of(.JSString~new("UTC")))
      end
      when key == "unit" then do
        return interp~makeArray(.array~new)
      end
      when key == "collation" then do
        return interp~makeArray(.array~new)
      end
      otherwise do
        interp~throwError("RangeError", "Invalid key: "key)
      end
    end
  end
  interp~throwTypeError("unknown platform native Intl."member)

/* ---- statics ---- */

::method staticMethod class unguarded
  use strict arg interp, thisVal, args, className, member
  numeric digits 17
  select
    when className == "URL" then do
      urlStr = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      baseData = .nil
      baseArg = .JSPlatform~arg(args, 2)
      if \baseArg~isA(.JSUndefined) then do
        baseData = .JSPlatform~parseUrl( ,
          .JSConvert~toStringJS(baseArg), .nil)
        if baseData~identityHash == .nil~identityHash then do
          if member == "canParse" then return .JSBoolean~false
          return .JSNull~instance
        end
      end
      data = .JSPlatform~parseUrl(urlStr, baseData)
      if member == "canParse" then do
        return .JSConvert~bool( ,
          data~identityHash \== .nil~identityHash)
      end
      if data~identityHash == .nil~identityHash then do
        return .JSNull~instance
      end
      return .JSPlatform~makeUrlObject(interp, data)
    end
    when className == "AbortSignal" then do
      select
        when member == "abort" then do
          signalObj = .JSPlatform~makeAbortSignal(interp)
          dummy = .JSPlatform~abortSignalNow(interp, signalObj, ,
            args~items >= 1, .JSPlatform~arg(args, 1))
          return signalObj
        end
        when member == "timeout" then do
          delay = .JSConvert~toNumber(.JSPlatform~arg(args, 1))
          if delay = "NaN" then delay = 0
          if delay < 0 then delay = 0
          if delay = "Infinity" then delay = 2147483647
          signalObj = .JSPlatform~makeAbortSignal(interp)
          cb = .JSPlatform~makeNative(interp, "abortTimeout", ,
            "platform.internal.abortTimeout", 0)
          cb~defineHidden("[[Signal]]", signalObj)
          dummy = interp~scheduleTimer(cb, trunc(delay), .array~new, 0)
          return signalObj
        end
        when member == "any" then do
          signalObj = .JSPlatform~makeAbortSignal(interp)
          sources = interp~iterableItems(.JSPlatform~arg(args, 1))
          do src over sources
            if \.JSPlatform~hasBrand(src, "AbortSignal") then do
              interp~throwTypeError("The provided value is not " ,
                "of type 'AbortSignal'")
            end
            if .JSPlatform~signalAborted(src) then do
              dummy = .JSPlatform~abortSignalNow(interp, signalObj, ,
                1, .JSPlatform~signalReason(src))
              return signalObj
            end
          end
          do src over sources
            cb = .JSPlatform~makeNative(interp, "abortAny", ,
              "platform.internal.abortAny", 1)
            cb~defineHidden("[[Signal]]", signalObj)
            cb~defineHidden("[[Source]]", src)
            dummy = .JSPlatform~addListener(interp, ,
              .JSPlatform~dataOf(src), "abort", cb, ,
              .JSUndefined~instance)
          end
          return signalObj
        end
        otherwise do
          interp~throwTypeError("unknown platform static " ,
            "AbortSignal."member)
        end
      end
    end
    when className == "ArrayBuffer" then do
      if member == "isView" then do
        v = .JSPlatform~arg(args, 1)
        return .JSConvert~bool( ,
          .JSPlatform~isViewBrand(.JSPlatform~brandOf(v)))
      end
    end
    when .JSPlatform~isTypedBrand(className) then do
      if member == "from" then do
        src = .JSPlatform~arg(args, 1)
        mapFn = .JSPlatform~arg(args, 2)
        mapThis = .JSPlatform~arg(args, 3)
        if \mapFn~isA(.JSUndefined) then do
          if \mapFn~isA(.JSFunction) then do
            interp~throwTypeError(className".from: " ,
              "mapFn is not a function")
          end
        end
        if src~isA(.JSUndefined) then do
          interp~throwTypeError(className".from: " ,
            "source is not an object")
        end
        if src~isA(.JSNull) then do
          interp~throwTypeError(className".from: " ,
            "source is not an object")
        end
        if src~isA(.JSString) then do
          items = .array~new
          do i = 1 to length(src~value)
            items~append(.JSString~new(substr(src~value, i, 1)))
          end
        end
        else if src~isObject then do
          items = .JSPlatform~collectValues(interp, src)
        end
        else items = .array~new
        if mapFn~isA(.JSFunction) then do
          mapped = .array~new
          do i = 1 to items~items
            mapped~append(interp~callFunction(mapFn, mapThis, ,
              .array~of(items[i], .JSNumber~new(i - 1))))
          end
          items = mapped
        end
        return .JSPlatform~typedFromValues(interp, className, items)
      end
      if member == "of" then do
        return .JSPlatform~typedFromValues(interp, className, args)
      end
    end
    when className == "Response" then do
      select
        when member == "json" then do
          jsonText = .JSPlatform~jsonStringify(interp, ,
            .JSPlatform~arg(args, 1), .array~new)
          if jsonText~identityHash == .nil~identityHash then do
            interp~throwTypeError("The data provided is not " ,
              "JSON serializable")
          end
          data = .JSPlatform~buildResponseData(interp, ,
            .JSString~new(jsonText), .JSPlatform~arg(args, 2))
          dummy = .JSPlatform~headersSetDefault(data["headers"], ,
            "content-type", "application/json")
          /* buildResponseData set text/plain for a string body;
             replace it when it is the only content-type */
          headerEntries = .JSPlatform~dataOf(data["headers"])["entries"]
          current = .JSPlatform~pairGet(headerEntries, "content-type", 1)
          if current == "text/plain;charset=UTF-8" then do
            dummy = .JSPlatform~pairSet(headerEntries, "content-type", ,
              "application/json", 1)
          end
          return .JSPlatform~makeInstance(interp, "Response", data)
        end
        when member == "error" then do
          data = .directory~new
          data["status"] = 0
          data["statusText"] = ""
          data["headers"] = .JSPlatform~makeHeadersObject(interp, .nil)
          data["url"] = ""
          data["redirected"] = 0
          data["type"] = "error"
          data["body"] = .nil
          data["bodyUsed"] = 0
          return .JSPlatform~makeInstance(interp, "Response", data)
        end
        when member == "redirect" then do
          urlStr = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
          parsed = .JSPlatform~parseUrl(urlStr, .nil)
          if parsed~identityHash == .nil~identityHash then do
            interp~throwTypeError("Invalid URL: "urlStr)
          end
          status = 302
          statusArg = .JSPlatform~arg(args, 2)
          if \statusArg~isA(.JSUndefined) then do
            status = trunc(.JSConvert~toNumber(statusArg))
          end
          if wordpos(status, "301 302 303 307 308") = 0 then do
            interp~throwError("RangeError", "Invalid status code " ,
              status)
          end
          data = .directory~new
          data["status"] = status
          data["statusText"] = ""
          data["headers"] = .JSPlatform~makeHeadersObject(interp, .nil)
          headerEntries = .JSPlatform~dataOf(data["headers"])["entries"]
          dummy = .JSPlatform~pairAppend(headerEntries, "location", ,
            .JSPlatform~serializeUrl(parsed))
          data["url"] = ""
          data["redirected"] = 0
          data["type"] = "default"
          data["body"] = .nil
          data["bodyUsed"] = 0
          return .JSPlatform~makeInstance(interp, "Response", data)
        end
        otherwise do
          interp~throwTypeError("unknown platform static " ,
            "Response."member)
        end
      end
    end
    otherwise do
      interp~throwTypeError("unknown platform static " ,
        className"."member)
    end
  end
  interp~throwTypeError("unknown platform static "className"."member)

/* ---- globals / internal callbacks ---- */

::method globalMethod class unguarded
  use strict arg interp, thisVal, args, member
  select
    when member == "fetch" then do
      return .JSPlatform~fetchImpl(interp, args)
    end
    when member == "atob" then do
      s = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      decoded = .JSPlatform~base64Decode(s)
      if decoded~identityHash == .nil~identityHash then do
        .JSPlatform~throwNamed(interp, "InvalidCharacterError", ,
          "The string to be decoded is not correctly encoded")
      end
      return .JSString~new(decoded)
    end
    when member == "btoa" then do
      s = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      do i = 1 to length(s)
        if c2d(substr(s, i, 1)) > 255 then do
          .JSPlatform~throwNamed(interp, "InvalidCharacterError", ,
            "The string to be encoded contains characters " ,
            "outside of the Latin1 range")
        end
      end
      /* byte string: a UTF-8 sequence is bytes > 127, each a
         Latin-1 code point here, matching the engine model */
      return .JSString~new(.JSPlatform~base64Encode(s))
    end
    when member == "structuredClone" then do
      memo = .table~new
      return .JSPlatform~cloneValue(interp, ,
        .JSPlatform~arg(args, 1), memo)
    end
    otherwise do
      interp~throwTypeError("unknown platform global "member)
    end
  end

::method internalMethod class unguarded
  use strict arg interp, thisVal, args, func, member
  select
    when member == "digestNative" then do
      /* crypto.subtle.digest acceleration: (name, Uint8Array)
         -> Uint8Array, or null when Foreign Runtime/OpenSSL is
         unavailable and the JS fallback should run. */
      name = .JSConvert~toStringJS(.JSPlatform~arg(args, 1))
      view = .JSPlatform~arg(args, 2)
      data = .JSPlatform~dataOf(view)
      if data~identityHash == .nil~identityHash then return .JSNull~instance
      raw = .JSPlatform~bytesToString(.JSPlatform~viewBytesCopy(data))
      digest = .JSForeign~digestBytes(name, raw)
      if digest~identityHash == .nil~identityHash then return .JSNull~instance
      return .JSPlatform~uint8FromBytes(interp, ,
        .JSPlatform~stringToBytes(digest))
    end
    when left(member, 6) == "taget." then do
      idx = substr(member, 7)
      arrData = .JSPlatform~dataOf(thisVal)
      if arrData~identityHash == .nil~identityHash then do
        interp~throwTypeError("Typed array index getter called " ,
          "on incompatible receiver")
      end
      if \.JSPlatform~isTypedBrand(arrData["brand"]) then do
        interp~throwTypeError("Typed array index getter called " ,
          "on incompatible receiver")
      end
      if idx >= arrData["length"] then return .JSUndefined~instance
      return .JSPlatform~readElement(arrData, idx)
    end
    when left(member, 6) == "taset." then do
      idx = substr(member, 7)
      arrData = .JSPlatform~dataOf(thisVal)
      if arrData~identityHash == .nil~identityHash then do
        interp~throwTypeError("Typed array index setter called " ,
          "on incompatible receiver")
      end
      if \.JSPlatform~isTypedBrand(arrData["brand"]) then do
        interp~throwTypeError("Typed array index setter called " ,
          "on incompatible receiver")
      end
      if idx < arrData["length"] then do
        dummy = .JSPlatform~writeElement(arrData, idx, ,
          .JSPlatform~arg(args, 1))
      end
      return .JSUndefined~instance
    end
    when left(member, 6) == "u8get." then do
      idx = substr(member, 7)
      arrData = .JSPlatform~dataOf(thisVal)
      return .JSNumber~new(arrData["bytes"][arrData["offset"] + idx + 1])
    end
    when left(member, 6) == "u8set." then do
      idx = substr(member, 7)
      arrData = .JSPlatform~dataOf(thisVal)
      arrData["bytes"][arrData["offset"] + idx + 1] = ,
        .JSPlatform~toByte(.JSPlatform~arg(args, 1))
      return .JSUndefined~instance
    end
    when member == "taIterNext" then do
      state = func~jsGetOwn("[[IterState]]")
      iterData = state["data"]
      idx = state["index"]
      out = interp~makeObject
      if idx >= iterData["length"] then do
        out~jsSet("value", .JSUndefined~instance)
        out~jsSet("done", .JSBoolean~true)
      end
      else do
        state["index"] = idx + 1
        if state["kind"] == "keys" then do
          out~jsSet("value", .JSNumber~new(idx))
        end
        else if state["kind"] == "entries" then do
          out~jsSet("value", interp~makeArray(.array~of( ,
            .JSNumber~new(idx), ,
            .JSPlatform~readElement(iterData, idx))))
        end
        else do
          out~jsSet("value", .JSPlatform~readElement(iterData, idx))
        end
        out~jsSet("done", .JSBoolean~false)
      end
      return out
    end
    when member == "abortTimeout" then do
      signalObj = func~jsGetOwn("[[Signal]]")
      reason = .JSPlatform~namedError(interp, "TimeoutError", ,
        "The operation timed out")
      dummy = .JSPlatform~abortSignalNow(interp, signalObj, 1, reason)
      return .JSUndefined~instance
    end
    when member == "abortAny" then do
      signalObj = func~jsGetOwn("[[Signal]]")
      src = func~jsGetOwn("[[Source]]")
      dummy = .JSPlatform~abortSignalNow(interp, signalObj, 1, ,
        .JSPlatform~signalReason(src))
      return .JSUndefined~instance
    end
    when member == "iterNext" then do
      iter = func~jsGetOwn("[[Iterator]]")
      items = iter~jsGetOwn("[[IterItems]]")~getElems
      idx = iter~jsGetOwn("[[IterIndex]]")~value
      out = interp~makeObject
      if idx >= items~items then do
        out~jsSet("value", .JSUndefined~instance)
        out~jsSet("done", .JSBoolean~true)
      end
      else do
        iter~defineHidden("[[IterIndex]]", .JSNumber~new(idx + 1))
        out~jsSet("value", items[idx + 1])
        out~jsSet("done", .JSBoolean~false)
      end
      return out
    end
    when member == "iterSelf" then do
      return func~jsGetOwn("[[Iterator]]")
    end
    when member == "nfFormat" then do
      owner = func~jsGetOwn("[[IntlObject]]")
      data = .JSPlatform~dataOf(owner)
      value = .JSConvert~toNumber(.JSPlatform~arg(args, 1))
      formatted = .JSPlatform~formatNumberIntl(data, value)
      return .JSString~new(formatted["text"])
    end
    when member == "dtfFormat" then do
      owner = func~jsGetOwn("[[IntlObject]]")
      data = .JSPlatform~dataOf(owner)
      ms = .JSPlatform~dateArgMs(interp, .JSPlatform~arg(args, 1))
      formatted = .JSPlatform~formatDateIntl(interp, data, ms)
      return .JSString~new(formatted["text"])
    end
    otherwise do
      interp~throwTypeError("unknown platform internal "member)
    end
  end

/* Local equivalents of the JSBuiltins helpers this file needs.
   JSBuiltins.cls ::requires this file, so requiring JSBuiltins
   back would be a circular ::requires (ooRexx rejects it);
   .JSCollections resolves through .environment instead. */
::method defNativeMethod class unguarded
  use strict arg interp, target, name, nativeId, arity
  target~defineHidden(name, .JSPlatform~makeNative(interp, name, nativeId, arity))
  return target

::method makeIterator class unguarded
  use strict arg interp, items
  iter = interp~makeObject
  iter~defineHidden("[[IterItems]]", interp~makeArray(items))
  iter~defineHidden("[[IterIndex]]", .JSNumber~new(0))
  nextFn = .JSPlatform~makeNative(interp, "next", "platform.internal.iterNext", 0)
  nextFn~defineHidden("[[Iterator]]", iter)
  dummy = iter~defineData("next", nextFn, 1, 0, 1)
  selfFn = .JSPlatform~makeNative(interp, "[Symbol.iterator]", ,
    "platform.internal.iterSelf", 0)
  selfFn~defineHidden("[[Iterator]]", iter)
  dummy = iter~defineData(.JSSymbol~wellKnown("iterator"), selfFn, 1, 0, 1)
  return iter

::method jsonParse class unguarded
  use strict arg interp, s
  signal on syntax name platformJsonFailed
  node = .JSParser~new(s)~parseExpressionOnly
  return interp~evalExpr(node, interp~globalEnv)
  platformJsonFailed:
  interp~throwError("SyntaxError", "JSON.parse: invalid JSON")

/* JSON.stringify via the installed global; .nil for undefined. */
::method jsonStringify class unguarded
  use strict arg interp, v, seen
  jsonObj = interp~globalObject~jsGet("JSON")
  stringifyFn = jsonObj~jsGet("stringify")
  out = interp~callFunction(stringifyFn, jsonObj, .array~of(v))
  if out~isA(.JSUndefined) then return .nil
  return .JSConvert~toStringJS(out)

/* ---- native dispatch ---- */

::method callNative class unguarded
  use strict arg id, interp, thisVal, args, isNew, func
  numeric digits 17
  interp = .JSPlatform~resolveInterp(interp, thisVal, func)
  if left(id, 9) \== "platform." then do
    interp~throwTypeError("unknown native function "id)
  end
  rest = substr(id, 10)
  if left(rest, 5) == "ctor." then do
    return .JSPlatform~constructPlatform(interp, thisVal, args, ,
      isNew, func, substr(rest, 6))
  end
  if left(rest, 7) == "global." then do
    return .JSPlatform~globalMethod(interp, thisVal, args, ,
      substr(rest, 8))
  end
  if left(rest, 9) == "internal." then do
    return .JSPlatform~internalMethod(interp, thisVal, args, func, ,
      substr(rest, 10))
  end
  if left(rest, 7) == "static." then do
    tail = substr(rest, 8)
    dotPos = pos(".", tail)
    return .JSPlatform~staticMethod(interp, thisVal, args, ,
      left(tail, dotPos - 1), substr(tail, dotPos + 1))
  end
  dotPos = pos(".", rest)
  if dotPos = 0 then do
    interp~throwTypeError("unknown native function "id)
  end
  className = left(rest, dotPos - 1)
  member = substr(rest, dotPos + 1)
  select
    when className == "URL" then do
      return .JSPlatform~urlMethod(interp, thisVal, args, member)
    end
    when className == "URLSearchParams" then do
      return .JSPlatform~pairListMethod(interp, thisVal, args, ,
        member, "URLSearchParams", "usp")
    end
    when className == "Headers" then do
      return .JSPlatform~pairListMethod(interp, thisVal, args, ,
        member, "Headers", "headers")
    end
    when className == "FormData" then do
      return .JSPlatform~pairListMethod(interp, thisVal, args, ,
        member, "FormData", "formdata")
    end
    when className == "Event" then do
      return .JSPlatform~eventMethod(interp, thisVal, args, member, ,
        "Event")
    end
    when className == "CustomEvent" then do
      return .JSPlatform~eventMethod(interp, thisVal, args, member, ,
        "CustomEvent")
    end
    when className == "EventTarget" then do
      return .JSPlatform~eventTargetMethod(interp, thisVal, args, member)
    end
    when className == "AbortSignal" then do
      return .JSPlatform~abortSignalMethod(interp, thisVal, args, member)
    end
    when className == "AbortController" then do
      return .JSPlatform~abortControllerMethod(interp, thisVal, args, ,
        member)
    end
    when className == "ArrayBuffer" then do
      return .JSPlatform~arrayBufferMethod(interp, thisVal, args, member)
    end
    when .JSPlatform~isTypedBrand(className) then do
      return .JSPlatform~typedMethod(interp, thisVal, args, member)
    end
    when className == "DataView" then do
      return .JSPlatform~dataViewMethod(interp, thisVal, args, member)
    end
    when className == "Request" then do
      return .JSPlatform~requestMethod(interp, thisVal, args, member)
    end
    when className == "Response" then do
      return .JSPlatform~responseMethod(interp, thisVal, args, member)
    end
    when className == "TextEncoder" then do
      return .JSPlatform~textEncoderMethod(interp, thisVal, args, member)
    end
    when className == "TextDecoder" then do
      return .JSPlatform~textDecoderMethod(interp, thisVal, args, member)
    end
    when className == "DOMException" then do
      return .JSPlatform~domExceptionMethod(interp, thisVal, args, member)
    end
    when className == "Crypto" then do
      return .JSPlatform~cryptoMethod(interp, thisVal, args, member)
    end
    when className == "Performance" then do
      return .JSPlatform~performanceMethod(interp, thisVal, args, member)
    end
    when className == "NumberFormat" then do
      return .JSPlatform~numberFormatMethod(interp, thisVal, args, member)
    end
    when className == "DateTimeFormat" then do
      return .JSPlatform~dateTimeFormatMethod(interp, thisVal, args, ,
        member)
    end
    when className == "Intl" then do
      return .JSPlatform~intlMethod(interp, thisVal, args, member)
    end
    otherwise do
      interp~throwTypeError("unknown native function "id)
    end
  end

/* Exotic integer-index hook for typed arrays (see JSObject
   setIndexHook). One shared instance; all state is in the
   receiver's [[PlatformData]]. */
::class JSTypedIndexHook public
::constant module_version "0.9-dev1"
::constant module_lastChanged "2026-12-24"
::method instance class unguarded
  expose singleton
  if \var("singleton") then singleton = .JSTypedIndexHook~new
  return singleton

::method indexGet unguarded
  use strict arg obj, key
  data = .JSPlatform~dataOf(obj)
  if data~identityHash == .nil~identityHash then return .nil
  idx = key + 0
  if idx >= data["length"] then return .nil
  return .JSPlatform~readElement(data, idx)

::method indexSet unguarded
  use strict arg obj, key, value
  data = .JSPlatform~dataOf(obj)
  if data~identityHash == .nil~identityHash then return 0
  idx = key + 0
  /* Out-of-range integer index assignment on a typed array is
     ignored in JS (no ordinary property is created). Conversion
     still happens first for in-range writes via writeElement. */
  if idx >= data["length"] then do
    dummy = .JSPlatform~convertElement(data["brand"], value)
    return 1
  end
  dummy = .JSPlatform~writeElement(data, idx, value)
  return 1

::method indexHas unguarded
  use strict arg obj, key
  data = .JSPlatform~dataOf(obj)
  if data~identityHash == .nil~identityHash then return 0
  return (key + 0) < data["length"]

::method indexDescriptor unguarded
  use strict arg obj, key
  data = .JSPlatform~dataOf(obj)
  if data~identityHash == .nil~identityHash then return .nil
  idx = key + 0
  if idx >= data["length"] then return .nil
  d = .directory~new
  d["kind"] = "data"
  d["writable"] = 1
  d["enumerable"] = 1
  d["configurable"] = 0
  d["get"] = .nil
  d["set"] = .nil
  d["value"] = .JSPlatform~readElement(data, idx)
  return d

::method indexKeys unguarded
  use strict arg obj
  data = .JSPlatform~dataOf(obj)
  out = .array~new
  if data~identityHash == .nil~identityHash then return out
  do i = 0 to data["length"] - 1
    out~append(i)
  end
  return out

::method defineIndex unguarded
  use strict arg obj, key, partial
  data = .JSPlatform~dataOf(obj)
  if data~identityHash == .nil~identityHash then return 0
  idx = key + 0
  if idx >= data["length"] then return 0
  if partial["kind"]~identityHash \== .nil~identityHash then do
    if partial["kind"] \= "data" then return 0
  end
  if partial["configurable"]~identityHash \== .nil~identityHash then do
    if partial["configurable"] then return 0
  end
  if partial["enumerable"]~identityHash \== .nil~identityHash then do
    if \partial["enumerable"] then return 0
  end
  if partial["writable"]~identityHash \== .nil~identityHash then do
    if \partial["writable"] then return 0
  end
  if partial["value"]~identityHash \== .nil~identityHash then do
    dummy = .JSPlatform~writeElement(data, idx, partial["value"])
  end
  return 1

::requires "JSForeign.cls"
::requires "JSValues.cls"
::requires "JSObject.cls"
::requires "JSParser.cls"

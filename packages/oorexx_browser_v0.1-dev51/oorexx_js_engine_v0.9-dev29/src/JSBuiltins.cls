/* Rexxmas - JavaScript builtins, entirely in ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).
   Native functions are JSFunction objects whose nativeName is
   dispatched here. Signature: callNative(id, interp, thisVal, args, isNew, func) returning a JS value. */

::class JSBuiltins public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"

::method install class unguarded
  use strict arg interp
  .JSBuiltins~installObjectProto(interp)
  .JSBuiltins~installFunctionProto(interp)
  .JSBuiltins~installArray(interp)
  .JSBuiltins~installString(interp)
  .JSBuiltins~installNumber(interp)
  .JSBuiltins~installBoolean(interp)
  .JSBuiltins~installError(interp)
  .JSBuiltins~installMath(interp)
  .JSBuiltins~installJSON(interp)
  .JSBuiltins~installRegExp(interp)
  .JSBuiltins~installConsole(interp)
  .JSBuiltins~installSymbol(interp)
  .JSBuiltins~installProxyReflect(interp)
  .JSBuiltins~installRound5(interp)
  if .JSCollections~hasMethod("INSTALL") then .JSCollections~install(interp)
  .JSPlatform~install(interp)
  .JSBuiltins~installBigInt(interp)
  .JSBuiltins~installGlobals(interp)
  if .JSExtra~hasMethod("INSTALL") then .JSExtra~install(interp)
  .JSStandard~install(interp)
  if .environment~hasIndex("JSROUND7") then .environment["JSROUND7"]~install(interp)
  return interp

::method defMethod class unguarded
  use strict arg interp, target, name, nativeId, arity = 0
  target~defineHidden(name, interp~makeNative(name, nativeId, arity))
  return target

::method installObjectProto class unguarded
  use strict arg interp
  proto = interp~proto("Object")
  .JSBuiltins~defMethod(interp, proto, "toString", "Object.prototype.toString")
  .JSBuiltins~defMethod(interp, proto, "valueOf", "Object.prototype.valueOf")
  .JSBuiltins~defMethod(interp, proto, "hasOwnProperty", "Object.prototype.hasOwnProperty", 1)
  .JSBuiltins~defMethod(interp, proto, "isPrototypeOf", "Object.prototype.isPrototypeOf", 1)
  .JSBuiltins~defMethod(interp, proto, "propertyIsEnumerable", "Object.prototype.propertyIsEnumerable", 1)
  ctor = interp~makeNative("Object", "Object", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  .JSBuiltins~defMethod(interp, ctor, "keys", "Object.keys", 1)
  .JSBuiltins~defMethod(interp, ctor, "values", "Object.values", 1)
  .JSBuiltins~defMethod(interp, ctor, "entries", "Object.entries", 1)
  .JSBuiltins~defMethod(interp, ctor, "assign", "Object.assign", 2)
  .JSBuiltins~defMethod(interp, ctor, "create", "Object.create", 1)
  .JSBuiltins~defMethod(interp, ctor, "getPrototypeOf", "Object.getPrototypeOf", 1)
  .JSBuiltins~defMethod(interp, ctor, "setPrototypeOf", "Object.setPrototypeOf", 2)
  .JSBuiltins~defMethod(interp, ctor, "freeze", "Object.freeze", 1)
  .JSBuiltins~defMethod(interp, ctor, "seal", "Object.seal", 1)
  .JSBuiltins~defMethod(interp, ctor, "preventExtensions", "Object.preventExtensions", 1)
  .JSBuiltins~defMethod(interp, ctor, "isFrozen", "Object.isFrozen", 1)
  .JSBuiltins~defMethod(interp, ctor, "isSealed", "Object.isSealed", 1)
  .JSBuiltins~defMethod(interp, ctor, "isExtensible", "Object.isExtensible", 1)
  .JSBuiltins~defMethod(interp, ctor, "defineProperty", "Object.defineProperty", 3)
  .JSBuiltins~defMethod(interp, ctor, "defineProperties", "Object.defineProperties", 2)
  .JSBuiltins~defMethod(interp, ctor, "getOwnPropertyDescriptor", "Object.getOwnPropertyDescriptor", 2)
  .JSBuiltins~defMethod(interp, ctor, "getOwnPropertyDescriptors", "Object.getOwnPropertyDescriptors", 1)
  .JSBuiltins~defMethod(interp, ctor, "getOwnPropertyNames", "Object.getOwnPropertyNames", 1)
  .JSBuiltins~defMethod(interp, ctor, "getOwnPropertySymbols", "Object.getOwnPropertySymbols", 1)
  .JSBuiltins~defMethod(interp, ctor, "is", "Object.is", 2)
  interp~declareGlobal("Object", ctor)
  return interp

::method installFunctionProto class unguarded
  use strict arg interp
  proto = interp~proto("Function")
  .JSBuiltins~defMethod(interp, proto, "call", "Function.prototype.call", 1)
  .JSBuiltins~defMethod(interp, proto, "apply", "Function.prototype.apply", 2)
  .JSBuiltins~defMethod(interp, proto, "bind", "Function.prototype.bind", 1)
  .JSBuiltins~defMethod(interp, proto, "toString", "Function.prototype.toString")
  hasInstance = interp~makeNative("[Symbol.hasInstance]", "Function.prototype.hasInstance", 1)
  dummy = proto~defineData(.JSSymbol~wellKnown("hasInstance"), hasInstance, 0, 0, 0)
  ctor = interp~makeNative("Function", "Function", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  interp~declareGlobal("Function", ctor)
  /* their constructors have no global name: (async function () {}).constructor */
  do kind over .array~of("AsyncFunction", "GeneratorFunction", "AsyncGeneratorFunction")
    own = interp~proto(kind)
    made = interp~makeNative(kind, kind, 1, 1)
    made~jsSet("prototype", own)
    dummy = own~defineData("constructor", made, 0, 0, 1)
    dummy = own~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new(kind), 0, 0, 1)
  end
  return interp

::method installArray class unguarded
  use strict arg interp
  proto = interp~proto("Array")
  .JSBuiltins~defMethod(interp, proto, "splice", "Array.prototype.splice", 2)
  names = "push pop shift unshift join indexOf lastIndexOf includes slice " ,
    "concat map filter reduce forEach find findIndex some every reverse " ,
    "sort fill flat at toString values keys entries"
  do name over names~makeArray(" ")
    .JSBuiltins~defMethod(interp, proto, name, "Array.prototype."name, 1)
  end
  iterFn = interp~makeNative("values", "Array.prototype.values")
  dummy = proto~defineData(.JSSymbol~wellKnown("iterator"), iterFn, 1, 0, 1)
  ctor = interp~makeNative("Array", "Array", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  .JSBuiltins~defMethod(interp, ctor, "isArray", "Array.isArray", 1)
  .JSBuiltins~defMethod(interp, ctor, "from", "Array.from", 1)
  .JSBuiltins~defMethod(interp, ctor, "of", "Array.of")
  interp~declareGlobal("Array", ctor)
  return interp

::method installString class unguarded
  use strict arg interp
  proto = interp~proto("String")
  names = "charAt charCodeAt indexOf lastIndexOf includes startsWith " ,
    "endsWith slice substr substring split toUpperCase toLowerCase toLocaleUpperCase toLocaleLowerCase normalize trim matchAll " ,
    "trimStart trimEnd repeat replace replaceAll match search " ,
    "padStart padEnd concat at " ,
    "toString valueOf"
  do name over names~makeArray(" ")
    .JSBuiltins~defMethod(interp, proto, name, "String.prototype."name, 1)
  end
  iterFn = interp~makeNative("[Symbol.iterator]", "String.prototype.iterator")
  dummy = proto~defineData(.JSSymbol~wellKnown("iterator"), iterFn, 1, 0, 1)
  ctor = interp~makeNative("String", "String", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  .JSBuiltins~defMethod(interp, ctor, "fromCharCode", "String.fromCharCode", 1)
  interp~declareGlobal("String", ctor)
  return interp

::method installNumber class unguarded
  use strict arg interp
  proto = interp~proto("Number")
  .JSBuiltins~defMethod(interp, proto, "toString", "Number.prototype.toString", 1)
  .JSBuiltins~defMethod(interp, proto, "toFixed", "Number.prototype.toFixed", 1)
  .JSBuiltins~defMethod(interp, proto, "valueOf", "Number.prototype.valueOf")
  ctor = interp~makeNative("Number", "Number", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  .JSBuiltins~defMethod(interp, ctor, "isNaN", "Number.isNaN", 1)
  .JSBuiltins~defMethod(interp, ctor, "isInteger", "Number.isInteger", 1)
  .JSBuiltins~defMethod(interp, ctor, "isFinite", "Number.isFinite", 1)
  .JSBuiltins~defMethod(interp, ctor, "parseInt", "parseInt", 2)
  .JSBuiltins~defMethod(interp, ctor, "parseFloat", "parseFloat", 1)
  ctor~defineHidden("MAX_SAFE_INTEGER", .JSNumber~new(9007199254740991))
  ctor~defineHidden("MIN_SAFE_INTEGER", .JSNumber~new(-9007199254740991))
  ctor~defineHidden("POSITIVE_INFINITY", .JSNumber~new("Infinity"))
  ctor~defineHidden("NEGATIVE_INFINITY", .JSNumber~new("-Infinity"))
  ctor~defineHidden("NaN", .JSNumber~new("NaN"))
  ctor~defineHidden("EPSILON", .JSNumber~new(0.0000000000000002220446049250313))
  interp~declareGlobal("Number", ctor)
  return interp

::method installBoolean class unguarded
  use strict arg interp
  proto = interp~proto("Boolean")
  .JSBuiltins~defMethod(interp, proto, "toString", "Boolean.prototype.toString")
  .JSBuiltins~defMethod(interp, proto, "valueOf", "Boolean.prototype.valueOf")
  ctor = interp~makeNative("Boolean", "Boolean", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  interp~declareGlobal("Boolean", ctor)
  return interp

::method installError class unguarded
  use strict arg interp
  do typeName over .array~of("Error", "TypeError", "ReferenceError", "SyntaxError", "RangeError", "EvalError", "URIError", "SuppressedError", "AggregateError")
    proto = interp~proto(typeName)
    proto~defineHidden("name", .JSString~new(typeName))
    proto~defineHidden("message", .JSString~new(""))
    .JSBuiltins~defMethod(interp, proto, "toString", "Error.prototype.toString")
    ctor = interp~makeNative(typeName, "Error.ctor", 1, 1)
    ctor~defineHidden("[[ErrorType]]", .JSString~new(typeName))
    ctor~jsSet("prototype", proto)
    proto~defineHidden("constructor", ctor)
    interp~declareGlobal(typeName, ctor)
  end
  return interp

::method installMath class unguarded
  use strict arg interp
  math = .JSObject~new(interp~proto("Object"), "Math")
  math~defineHidden("PI", .JSNumber~new(3.141592653589793))
  math~defineHidden("E", .JSNumber~new(2.718281828459045))
  math~defineHidden("LN2", .JSNumber~new(0.6931471805599453))
  math~defineHidden("LN10", .JSNumber~new(2.302585092994046))
  math~defineHidden("SQRT2", .JSNumber~new(1.4142135623730951))
  dummy = math~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("Math"), 0, 0, 1)
  names = "floor ceil round trunc abs max min pow sqrt cbrt exp log " ,
    "log2 log10 sin cos tan asin acos atan atan2 hypot sign random log1p expm1 sinh cosh tanh asinh acosh atanh"
  do name over names~makeArray(" ")
    .JSBuiltins~defMethod(interp, math, name, "Math."name, 1)
  end
  interp~declareGlobal("Math", math)
  return interp

::method installJSON class unguarded
  use strict arg interp
  json = .JSObject~new(interp~proto("Object"), "JSON")
  dummy = json~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("JSON"), 0, 0, 1)
  .JSBuiltins~defMethod(interp, json, "stringify", "JSON.stringify", 1)
  .JSBuiltins~defMethod(interp, json, "parse", "JSON.parse", 1)
  interp~declareGlobal("JSON", json)
  return interp

::method installRegExp class unguarded
  use strict arg interp
  proto = interp~proto("RegExp")
  .JSBuiltins~defMethod(interp, proto, "test", "RegExp.prototype.test", 1)
  .JSBuiltins~defMethod(interp, proto, "exec", "RegExp.prototype.exec", 1)
  .JSBuiltins~defMethod(interp, proto, "toString", "RegExp.prototype.toString")
  ctor = interp~makeNative("RegExp", "RegExp", 2, 1)
  .JSBuiltins~defMethod(interp, ctor, "escape", "RegExp.escape", 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  interp~declareGlobal("RegExp", ctor)
  do pair over .array~of("$1 1", "$2 2", "$3 3", "$4 4", "$5 5", "$6 6", "$7 7", "$8 8", "$9 9", "lastMatch &", "$& &", ,
      "lastParen +", "$+ +", "leftContext `", "$` `", "rightContext '", "$' '", "input _", "$_ _")
    parse var pair name what
    dummy = ctor~defineAccessor(name, interp~makeNative("get "name, "RegExp.last."what, 0), .nil, 0, 1)
  end
  return interp

::method installConsole class unguarded
  use strict arg interp
  console = .JSObject~new(interp~proto("Object"), "console")
  do name over .array~of("log", "error", "warn", "info", "debug", "dir")
    .JSBuiltins~defMethod(interp, console, name, "console.log")
  end
  .JSBuiltins~defMethod(interp, console, "table", "console.table", 1)
  .JSBuiltins~defMethod(interp, console, "assert", "console.assert", 1)
  .JSBuiltins~defMethod(interp, console, "count", "console.count", 1)
  interp~declareGlobal("console", console)
  return interp

::method installGlobals class unguarded
  use strict arg interp
  interp~declareGlobal("undefined", .JSUndefined~instance)
  interp~declareGlobal("NaN", .JSNumber~new("NaN"))
  interp~declareGlobal("Infinity", .JSNumber~new("Infinity"))
  do nm over .array~of("undefined", "NaN", "Infinity")
    interp~globalObject~markNonConfigurable(nm)
  end
  interp~declareGlobal("globalThis", interp~globalObject)
  interp~declareGlobal("parseInt", interp~makeNative("parseInt", "parseInt", 2))
  interp~declareGlobal("parseFloat", interp~makeNative("parseFloat", "parseFloat", 1))
  interp~declareGlobal("isNaN", interp~makeNative("isNaN", "isNaN", 1))
  interp~declareGlobal("isFinite", interp~makeNative("isFinite", "isFinite", 1))
  interp~declareGlobal("encodeURIComponent", interp~makeNative("encodeURIComponent", "encodeURIComponent", 1))
  interp~declareGlobal("decodeURIComponent", interp~makeNative("decodeURIComponent", "decodeURIComponent", 1))
  interp~declareGlobal("print", interp~makeNative("print", "console.log"))
  rexxmas = .JSObject~new(interp~proto("Object"), "Rexxmas")
  rexxmas~jsSet("version", .JSString~new("0.7"))
  rexxmas~jsSet("engine", .JSString~new("Rexxmas (ooRexx)"))
  interp~declareGlobal("Rexxmas", rexxmas)
  return interp

::method installSymbol class unguarded
  use strict arg interp
  proto = interp~proto("Symbol")
  .JSBuiltins~defMethod(interp, proto, "toString", "Symbol.prototype.toString")
  .JSBuiltins~defMethod(interp, proto, "valueOf", "Symbol.prototype.valueOf")
  descGetter = interp~makeNative("get description", "Symbol.prototype.description")
  dummy = proto~defineAccessor("description", descGetter, .nil, 0, 1)
  toPrim = interp~makeNative("[Symbol.toPrimitive]", "Symbol.prototype.toPrimitive", 1)
  dummy = proto~defineData(.JSSymbol~wellKnown("toPrimitive"), toPrim, 0, 0, 0)
  dummy = proto~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("Symbol"), 0, 0, 1)
  ctor = interp~makeNative("Symbol", "Symbol", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  do nm over .array~of("iterator", "asyncIterator", "toPrimitive", "toStringTag", "hasInstance", "match", "matchAll", "replace", "search", "split", "species", "unscopables", "isConcatSpreadable", "dispose", "asyncDispose")
    dummy = ctor~defineData(nm, .JSSymbol~wellKnown(nm), 0, 0, 0)
  end
  .JSBuiltins~defMethod(interp, ctor, "for", "Symbol.for", 1)
  .JSBuiltins~defMethod(interp, ctor, "keyFor", "Symbol.keyFor", 1)
  interp~declareGlobal("Symbol", ctor)
  return interp

::method installBigInt class unguarded
  use strict arg interp
  proto = interp~proto("BigInt")
  if proto~identityHash == .nil~identityHash then do
    proto = .JSObject~new(interp~proto("Object"), "BigInt")
    interp~addProto("BigInt", proto)
  end
  .JSBuiltins~defMethod(interp, proto, "toString", "BigInt.prototype.toString", 1)
  .JSBuiltins~defMethod(interp, proto, "valueOf", "BigInt.prototype.valueOf")
  .JSBuiltins~defMethod(interp, proto, "toLocaleString", "BigInt.prototype.toLocaleString")
  dummy = proto~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("BigInt"), 0, 0, 1)
  ctor = interp~makeNative("BigInt", "BigInt", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  .JSBuiltins~defMethod(interp, ctor, "asIntN", "BigInt.asIntN", 2)
  .JSBuiltins~defMethod(interp, ctor, "asUintN", "BigInt.asUintN", 2)
  interp~declareGlobal("BigInt", ctor)
  return interp

::method bigIntMethod class unguarded
  use strict arg id, interp, thisVal, args, isNew, func
  select
    when id = "BigInt" then do
      if isNew then interp~throwTypeError("BigInt is not a constructor")
      return .JSConvert~bigIntFromValue(.JSBuiltins~argAt(args, 1))
    end
    when id = "BigInt.prototype.toString" then do
      prim = .JSBuiltins~thisBigInt(interp, thisVal)
      radixArg = .JSBuiltins~argAt(args, 1)
      if radixArg~isA(.JSUndefined) then return .JSString~new(prim~value)
      radix = .JSConvert~toNumber(radixArg)
      if radix = "NaN" then radix = 0
      numeric digits 17
      radix = trunc(radix)
      if radix < 2 then interp~throwError("RangeError", "toString() radix argument must be between 2 and 36")
      if radix > 36 then interp~throwError("RangeError", "toString() radix argument must be between 2 and 36")
      return .JSString~new(.JSConvert~bigIntToRadix(prim~value, radix))
    end
    when id = "BigInt.prototype.valueOf" then return .JSBuiltins~thisBigInt(interp, thisVal)
    when id = "BigInt.prototype.toLocaleString" then do
      prim = .JSBuiltins~thisBigInt(interp, thisVal)
      return .JSString~new(.JSBuiltins~groupDigits(prim~value))
    end
    when id = "BigInt.asIntN" then do
      bits = .JSConvert~toNumber(.JSBuiltins~argAt(args, 1))
      if bits = "NaN" then bits = 0
      numeric digits 17
      bits = trunc(bits)
      if bits < 0 then interp~throwError("RangeError", "bits must be non-negative")
      v = .JSConvert~toBigInt(.JSBuiltins~argAt(args, 2))
      return .JSBigInt~new(.JSConvert~bigIntAsIntN(bits, v~value))
    end
    when id = "BigInt.asUintN" then do
      bits = .JSConvert~toNumber(.JSBuiltins~argAt(args, 1))
      if bits = "NaN" then bits = 0
      numeric digits 17
      bits = trunc(bits)
      if bits < 0 then interp~throwError("RangeError", "bits must be non-negative")
      v = .JSConvert~toBigInt(.JSBuiltins~argAt(args, 2))
      return .JSBigInt~new(.JSConvert~bigIntAsUintN(bits, v~value))
    end
    otherwise interp~throwTypeError("unknown BigInt native "id)
  end

::method thisBigInt class unguarded
  use strict arg interp, thisVal
  if thisVal~isA(.JSBigInt) then return thisVal
  if thisVal~isObject then do
    prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
    if prim~identityHash \== .nil~identityHash then do
      if prim~isA(.JSBigInt) then return prim
    end
  end
  interp~throwTypeError("BigInt method called on incompatible receiver")

::method groupDigits class unguarded
  use strict arg s
  sign = ""
  body = s
  if left(body, 1) = "-" then do
    sign = "-"
    body = substr(body, 2)
  end
  out = ""
  do while length(body) > 3
    out = ","right(body, 3) || out
    body = left(body, length(body) - 3)
  end
  return sign || body || out

::method installProxyReflect class unguarded
  use strict arg interp
  ctor = interp~makeNative("Proxy", "Proxy", 2, 1)
  .JSBuiltins~defMethod(interp, ctor, "revocable", "Proxy.revocable", 2)
  interp~declareGlobal("Proxy", ctor)
  reflect = .JSObject~new(interp~proto("Object"), "Reflect")
  dummy = reflect~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("Reflect"), 0, 0, 1)
  do nm over .array~of("get", "set", "has", "deleteProperty", "ownKeys", "apply", "construct", "getOwnPropertyDescriptor", "defineProperty", "getPrototypeOf", "setPrototypeOf", "isExtensible", "preventExtensions")
    .JSBuiltins~defMethod(interp, reflect, nm, "Reflect."nm, 2)
  end
  interp~declareGlobal("Reflect", reflect)
  return interp

/* ---- helpers ---- */

::method argAt class unguarded
  use strict arg args, idx
  if idx <= args~items then return args[idx]
  return .JSUndefined~instance

::method numArg class unguarded
  use strict arg args, idx
  return .JSConvert~toNumber(.JSBuiltins~argAt(args, idx))

::method strArg class unguarded
  use strict arg args, idx
  return .JSConvert~toStringJS(.JSBuiltins~argAt(args, idx))

::method thisString class unguarded
  use strict arg interp, thisVal
  if thisVal~isA(.JSString) then return thisVal~value
  if thisVal~isObject then do
    prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
    if prim~identityHash \== .nil~identityHash then do
      if prim~isA(.JSString) then return prim~value
    end
  end
  if thisVal~isA(.JSUndefined) | thisVal~isA(.JSNull) | thisVal~isA(.JSSymbol) then interp~throwTypeError("String method called on incompatible receiver")
  return .JSConvert~toStringJS(thisVal)          /* a number or an object is taken as its text */

::method thisNumber class unguarded
  use strict arg interp, thisVal
  if thisVal~isA(.JSNumber) then return .JSConvert~toNumberPrimitive(thisVal)
  if thisVal~isObject then do
    prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
    if prim~identityHash \== .nil~identityHash then do
      if prim~isA(.JSNumber) then return .JSConvert~toNumberPrimitive(prim)
    end
  end
  interp~throwTypeError("Number method called on incompatible receiver")

::method isArrayBehind class unguarded         /* an array, or a Proxy before one */
  use strict arg v
  do while v~isA(.JSProxy)
    v = v~proxyTarget
  end
  return v~isA(.JSArray)
::method arrayElems class unguarded
  use strict arg interp, thisVal
  if thisVal~isA(.JSArray) then return thisVal
  if thisVal~isObject then do
    lenVal = thisVal~jsGet("length")
    if \lenVal~isA(.JSNumber) & \lenVal~isA(.JSUndefined) then lenVal = .JSNumber~new(.JSBuiltins~lengthOf(.JSConvert~toPrimitive(lenVal, "number")))
    if lenVal~isA(.JSNumber) then do
      elems = .array~new
      last = .JSBuiltins~lengthOf(lenVal) - 1
      if last >= 10000000 then interp~throwRangeError("Array-like object is too long")
      do i = 0 to last
        interp~securityLoopTick("arrayLike") /* the time budget counts here too */
        item = thisVal~jsGet(i)
        if item~isA(.JSUndefined) then if \thisVal~jsHas(i) then item = .JSHole~instance        /* not there: no callback for it */
        elems~append(item)
      end
      return interp~makeArray(elems)
    end
    if lenVal~isA(.JSUndefined) then return interp~makeArray(.array~new)
  end
  if thisVal~isA(.JSString) then do
    elems = .array~new
    do i = 0 to thisVal~units - 1
      elems~append(.JSString~new(.JSText~part(thisVal~value, i, i + 1)))
    end
    return interp~makeArray(elems)
  end
  if \thisVal~isA(.JSUndefined) & \thisVal~isA(.JSNull) then return interp~makeArray(.array~new)     /* a number has no elements */
  interp~throwTypeError("Array method called on incompatible receiver")

::method wholeNumber class unguarded
  /* a position or a count: NaN is 0, and Infinity is a large number */
  use strict arg v
  numeric digits 17
  n = .JSConvert~toNumberPrimitive(v)
  if \n~datatype("N") then do
    if n~caselessPos("infinity") = 0 then return 0
    if n~left(1) == "-" then return -9007199254740991
    return 9007199254740991
  end
  return trunc(n)
::method lengthOf class unguarded
  /* a length as an array function reads it: 0 to 2**53 - 1 */
  use strict arg v
  numeric digits 17
  n = .JSConvert~toNumberPrimitive(v)
  if \n~datatype("N") then return 0
  return max(0, min(trunc(n), 9007199254740991))

::method endOfArrayLike class unguarded
  /* push and pop on an object that is no array work at its end only: the
     object can say that it is 2**32 long, and libraries test just that */
  use strict arg name, interp, thisVal, args
  numeric digits 17
  n = .JSBuiltins~lengthOf(thisVal~jsGet("length"))
  if name == "push" then do
    do v over args
      thisVal~jsSet(n, v)
      n = n + 1
    end
    out = .JSNumber~new(n)
  end
  else do
    out = .JSUndefined~instance
    if n > 0 then do
      n = n - 1
      out = thisVal~jsGet(n)
      thisVal~jsDelete(n)
    end
  end
  thisVal~jsSet("length", .JSNumber~new(n))
  return out

::method callCallback class unguarded
  use strict arg interp, cb, thisArg, cbArgs
  if \cb~isA(.JSFunction) then interp~throwTypeError("callback is not a function")
  return interp~callFunction(cb, thisArg, cbArgs)

/* ---- native dispatch ---- */

::method callNative class unguarded
  use strict arg id, interp, thisVal, args, isNew, func
  numeric digits 17
  select
    when id = "console.log" then do
      parts = .array~new
      do a over args
        parts~append(.JSConvert~inspect(a))
      end
      interp~printLine(parts~toString("L", " "))
      return .JSUndefined~instance
    end
    when id = "console.table" then do
      v = .JSBuiltins~argAt(args, 1)
      if v~isA(.JSArray) then do
        idx = 0
        do e over v~getElems
          interp~printLine(idx": ".JSConvert~inspect(e, 1))
          idx = idx + 1
        end
      end
      else if v~isObject then do
        do k over v~jsKeys
          interp~printLine(k": ".JSConvert~inspect(v~jsGet(k), 1))
        end
      end
      else interp~printLine(.JSConvert~inspect(v))
      return .JSUndefined~instance
    end
    when id = "console.assert" then do
      if \.JSConvert~truthy(.JSBuiltins~argAt(args, 1)) then do
        msg = "Assertion failed"
        if args~items > 1 then msg = msg": ".JSConvert~inspect(args[2])
        interp~printLine(msg)
      end
      return .JSUndefined~instance
    end
    when id = "console.count" then do
      label = "default"
      if args~items >= 1 then label = .JSConvert~toStringJS(args[1])
      counts = func~jsGetOwn("[[Counts]]")
      if counts~identityHash == .nil~identityHash then do
        counts = interp~makeObject
        func~defineHidden("[[Counts]]", counts)
      end
      cur = counts~jsGet(label)
      n = 1
      if cur~isA(.JSNumber) then n = cur~value + 1
      counts~jsSet(label, .JSNumber~new(n))
      interp~printLine(label": "n)
      return .JSUndefined~instance
    end
    when id = "Object" then do
      v = .JSBuiltins~argAt(args, 1)
      if v~isObject then return v
      if v~isA(.JSNull) then return interp~makeObject
      if v~isA(.JSUndefined) then return interp~makeObject
      return .JSBuiltins~wrapPrimitive(interp, v)
    end
    when id = "Object.prototype.toString" then do
      if thisVal~isA(.JSUndefined) then return .JSString~new("[object Undefined]")
      if thisVal~isA(.JSNull) then return .JSString~new("[object Null]")
      if thisVal~isObject then do
        tag = thisVal~jsGet(.JSSymbol~wellKnown("toStringTag"))
        if tag~isA(.JSString) then return .JSString~new("[object "tag~value"]")
      end
      if thisVal~isA(.JSProxy) then do
        /* a proxy is an Array or a Function if what it stands for is one, else an Object */
        inner = thisVal
        do while inner~isA(.JSProxy)
          inner = inner~proxyTarget
          if inner~identityHash == .nil~identityHash then interp~throwTypeError("Cannot perform 'IsArray' on a proxy that has been revoked")
        end
        if inner~isA(.JSArray) then return .JSString~new("[object Array]")
        if inner~isA(.JSFunction) then return .JSString~new("[object Function]")
        return .JSString~new("[object Object]")
      end
      if thisVal~isA(.JSArray) then return .JSString~new("[object Array]")
      if thisVal~isA(.JSFunction) then return .JSString~new("[object Function]")
      if thisVal~isObject then return .JSString~new("[object "thisVal~jsClassName"]")
      typeName = .JSConvert~typeOf(thisVal)
      if typeName = "bigint" then return .JSString~new("[object BigInt]")
      return .JSString~new("[object "upper(left(typeName, 1))substr(typeName, 2)"]")
    end
    when id = "Object.prototype.propertyIsEnumerable" then do
      key = interp~propertyKey(.JSBuiltins~argAt(args, 1))
      if thisVal~isObject then return .JSConvert~bool(thisVal~isEnumerable(key))
      return .JSBoolean~false
    end
    when id = "Function.prototype.hasInstance" then do
      return .JSConvert~bool(interp~ordinaryInstanceOf(.JSBuiltins~argAt(args, 1), thisVal))
    end
    when id = "Object.prototype.valueOf" then return thisVal
    when id = "Object.prototype.hasOwnProperty" then do
      key = interp~propertyKey(.JSBuiltins~argAt(args, 1))
      if thisVal~isObject then return .JSConvert~bool(thisVal~jsHasOwn(key))
      return .JSBoolean~false
    end
    when id = "Object.prototype.isPrototypeOf" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then return .JSBoolean~false
      cur = v~getProto
      do while cur~isObject
        if cur~identityHash == thisVal~identityHash then return .JSBoolean~true
        cur = cur~getProto
      end
      return .JSBoolean~false
    end
    when id = "Object.keys" then do
      v = .JSBuiltins~argAt(args, 1)
      v = .JSBuiltins~asObject(interp, v)
      elems = .array~new
      do k over v~jsKeys
        elems~append(.JSString~new(k))
      end
      return interp~makeArray(elems)
    end
    when id = "Object.values" then do
      v = .JSBuiltins~argAt(args, 1)
      v = .JSBuiltins~asObject(interp, v)
      elems = .array~new
      do k over v~jsKeys
        elems~append(v~jsGet(k))
      end
      return interp~makeArray(elems)
    end
    when id = "Object.entries" then do
      v = .JSBuiltins~argAt(args, 1)
      v = .JSBuiltins~asObject(interp, v)
      elems = .array~new
      do k over v~jsKeys
        elems~append(interp~makeArray(.array~of(.JSString~new(k), v~jsGet(k))))
      end
      return interp~makeArray(elems)
    end
    when id = "Object.assign" then do
      target = .JSBuiltins~argAt(args, 1)
      if \target~isObject then interp~throwTypeError("Object.assign target is not an object")
      do i = 2 to args~items
        src = args[i]
        if src~isA(.JSString) then src = .JSBuiltins~asObject(interp, src)
        if src~isObject then do
          do k over src~jsKeys
            target~jsSet(k, src~jsGet(k))
          end
          do k over src~jsSymbolKeys(1)
            target~jsSet(k, src~jsGet(k))
          end
        end
      end
      return target
    end
    when id = "Object.create" then do
      protoArg = .JSBuiltins~argAt(args, 1)
      if protoArg~isA(.JSNull) then created = .JSObject~new(.JSNull~instance, "Object")
      else if protoArg~isObject then created = .JSObject~new(protoArg, "Object")
      else interp~throwTypeError("Object prototype may only be an Object or null")
      descArg = .JSBuiltins~argAt(args, 2)
      if descArg~isObject then do
        dummy = .JSBuiltins~definePropertiesImpl(interp, created, descArg)
      end
      return created
    end
    when id = "Object.getPrototypeOf" then do
      v = .JSBuiltins~argAt(args, 1)
      if v~isObject then return v~getProto
      if v~isA(.JSString) then return interp~proto("String")
      if v~isA(.JSNumber) then return interp~proto("Number")
      if v~isA(.JSBoolean) then return interp~proto("Boolean")
      interp~throwTypeError("Object.getPrototypeOf called on non-object")
    end
    when id = "Object.setPrototypeOf" then do
      v = .JSBuiltins~argAt(args, 1)
      p = .JSBuiltins~argAt(args, 2)
      if v~isObject then dummy = v~setProto(p)
      return v
    end
    when id = "Object.freeze" then do
      v = .JSBuiltins~argAt(args, 1)
      if v~isObject then dummy = v~freezeObject
      return v
    end
    when id = "Object.seal" then do
      v = .JSBuiltins~argAt(args, 1)
      if v~isObject then dummy = v~sealObject
      return v
    end
    when id = "Object.preventExtensions" then do
      v = .JSBuiltins~argAt(args, 1)
      if v~isObject then dummy = v~preventExtensions
      return v
    end
    when id = "Object.isFrozen" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then return .JSBoolean~true
      return .JSConvert~bool(v~isFrozenObject)
    end
    when id = "Object.isSealed" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then return .JSBoolean~true
      return .JSConvert~bool(v~isSealedObject)
    end
    when id = "Object.isExtensible" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then return .JSBoolean~false
      return .JSConvert~bool(v~isExtensible)
    end
    when id = "Object.defineProperty" then do
      v = .JSBuiltins~argAt(args, 1)
      key = interp~propertyKey(.JSBuiltins~argAt(args, 2))
      desc = .JSBuiltins~argAt(args, 3)
      if \v~isObject then interp~throwTypeError("Object.defineProperty called on non-object")
      if \desc~isObject then interp~throwTypeError("Property description must be an object")
      partial = .JSDescriptorConvert~fromObject(desc)
      if \v~jsDefineOwn(key, partial) then do
        interp~throwTypeError("Cannot redefine property: "key~string)
      end
      return v
    end
    when id = "Object.defineProperties" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then interp~throwTypeError("Object.defineProperties called on non-object")
      return .JSBuiltins~definePropertiesImpl(interp, v, .JSBuiltins~argAt(args, 2))
    end
    when id = "Object.getOwnPropertyDescriptor" then do
      v = .JSBuiltins~argAt(args, 1)
      key = interp~propertyKey(.JSBuiltins~argAt(args, 2))
      v = .JSBuiltins~asObject(interp, v)
      d = v~ownDescriptor(key)
      if d~identityHash == .nil~identityHash then return .JSUndefined~instance
      return .JSDescriptorConvert~fullToObject(d)
    end
    when id = "Object.getOwnPropertyDescriptors" then do
      v = .JSBuiltins~argAt(args, 1)
      v = .JSBuiltins~asObject(interp, v)
      out = interp~makeObject
      do k over v~jsOwnKeysReflect
        d = v~ownDescriptor(k)
        if d~identityHash \== .nil~identityHash then do
          dummy = out~defineData(k, .JSDescriptorConvert~fullToObject(d), 1, 1, 1)
        end
      end
      return out
    end
    when id = "Object.getOwnPropertyNames" then do
      v = .JSBuiltins~argAt(args, 1)
      v = .JSBuiltins~asObject(interp, v)
      elems = .array~new
      do k over v~jsOwnKeysAll
        elems~append(.JSString~new(k))
      end
      return interp~makeArray(elems)
    end
    when id = "Object.getOwnPropertySymbols" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isObject then interp~throwTypeError("Object.getOwnPropertySymbols called on non-object")
      return interp~makeArray(v~jsSymbolKeys)
    end
    when id = "Object.is" then do
      return .JSConvert~bool(.JSConvert~sameValue(.JSBuiltins~argAt(args, 1), .JSBuiltins~argAt(args, 2)))
    end
    when id = "eval" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isA(.JSString) then return v
      return interp~evalText(v~string)
    end
    when id = "Function" then do
      return interp~functionFromText(args)
    end
    when id = "AsyncFunction" then return interp~functionFromText(args, "async function")
    when id = "GeneratorFunction" then return interp~functionFromText(args, "function*")
    when id = "AsyncGeneratorFunction" then return interp~functionFromText(args, "async function*")
    when id = "Function.prototype.call" then do
      if \thisVal~isA(.JSFunction) then interp~throwTypeError("call called on non-function")
      callThis = .JSBuiltins~argAt(args, 1)
      callArgs = .array~new
      do i = 2 to args~items
        callArgs~append(args[i])
      end
      return interp~callFunction(thisVal, callThis, callArgs)
    end
    when id = "Function.prototype.apply" then do
      if \thisVal~isA(.JSFunction) then interp~throwTypeError("apply called on non-function")
      callThis = .JSBuiltins~argAt(args, 1)
      argArray = .JSBuiltins~argAt(args, 2)
      callArgs = .array~new
      if argArray~isA(.JSArray) then do
        do e over argArray~getElems
          if e~isA(.JSHole) then callArgs~append(.JSUndefined~instance)
          else callArgs~append(e)
        end
      end
      else if argArray~isObject then do
        lenVal = argArray~jsGet("length")
        if lenVal~isA(.JSNumber) then do
          do i = 0 to lenVal~value - 1
            callArgs~append(argArray~jsGet(i))
          end
        end
      end
      return interp~callFunction(thisVal, callThis, callArgs)
    end
    when id = "Function.prototype.bind" then do
      if \thisVal~isA(.JSFunction) then interp~throwTypeError("bind called on non-function")
      boundThis = .JSBuiltins~argAt(args, 1)
      preset = .array~new
      do i = 2 to args~items
        preset~append(args[i])
      end
      cfg = .directory~new
      cfg["name"] = "bound "thisVal~fname
      cfg["native"] = "bound.call"
      cfg["proto"] = interp~proto("Function")
      cfg["objectProto"] = interp~proto("Object")
      cfg["constructable"] = thisVal~constructable
      bound = .JSFunction~new(cfg)
      bound~defineHidden("[[BoundTarget]]", thisVal)
      bound~defineHidden("[[BoundThis]]", boundThis)
      bound~defineHidden("[[BoundArgs]]", interp~makeArray(preset))
      return bound
    end
    when id = "bound.call" then do
      target = func~jsGetOwn("[[BoundTarget]]")
      boundThis = func~jsGetOwn("[[BoundThis]]")
      preset = func~jsGetOwn("[[BoundArgs]]")~getElems
      allArgs = .array~new
      do a over preset
        allArgs~append(a)
      end
      do a over args
        allArgs~append(a)
      end
      if isNew then return interp~construct(target, allArgs)
      return interp~callFunction(target, boundThis, allArgs)
    end
    when id = "Function.prototype.toString" then do
      if thisVal~isA(.JSFunction) then do
        if thisVal~nativeName~identityHash \== .nil~identityHash then do
          if thisVal~nativeName == "class.ctor" then return .JSString~new(thisVal~asText)
          return .JSString~new("function "thisVal~fname"() { [native code] }")
        end
        return .JSString~new(thisVal~asText)
      end
      interp~throwTypeError("Function.prototype.toString called on non-function")
    end
    when id = "Error.ctor" then do
      typeName = func~jsGetOwn("[[ErrorType]]")~value
      if typeName = "SuppressedError" then do
        msg = ""
        if args~items >= 3 then do
          if \args[3]~isA(.JSUndefined) then msg = .JSConvert~toStringJS(args[3])
        end
        err = interp~makeError(typeName, msg)
        if args~items >= 1 then err~defineHidden("error", args[1])
        if args~items >= 2 then err~defineHidden("suppressed", args[2])
        return err
      end
      if typeName = "AggregateError" then do
        msg = ""
        if args~items >= 2 then do
          if \args[2]~isA(.JSUndefined) then msg = .JSConvert~toStringJS(args[2])
        end
        err = interp~makeError(typeName, msg)
        errors = .JSArray~new(interp~proto("Array"))
        if args~items >= 1 then do
          iterFn = interp~memberGet(args[1], .JSSymbol~wellKnown("iterator"))
          if iterFn~isA(.JSFunction) then do
            iter = interp~callFunction(iterFn, args[1], .array~new)
            do forever
              step = interp~callFunction(interp~memberGet(iter, "next"), iter, .array~new)
              if .JSConvert~truthy(interp~memberGet(step, "done")) then leave
              errors~jsSet(errors~jsGet("length")~value, interp~memberGet(step, "value"))
            end
          end
        end
        err~defineHidden("errors", errors)
        return err
      end
      msg = ""
      if args~items >= 1 then do
        if \args[1]~isA(.JSUndefined) then msg = .JSConvert~toStringJS(args[1])
      end
      err = interp~makeError(typeName, msg)
      if args~items >= 2 then if args[2]~isObject then if args[2]~jsHas("cause") then err~defineHidden("cause", interp~memberGet(args[2], "cause"))
      return err
    end
    when id = "Error.prototype.toString" then do
      nm = .JSConvert~toStringJS(interp~memberGet(thisVal, "name"))
      msg = .JSConvert~toStringJS(interp~memberGet(thisVal, "message"))
      if msg == "" then return .JSString~new(nm)
      if nm == "" then return .JSString~new(msg)
      return .JSString~new(nm": "msg)
    end
    otherwise do
      if left(id, 16) = "Array.prototype." then do
        made = .JSBuiltins~arrayMethod(id, interp, thisVal, args)
        if thisVal~isA(.JSArray) then if wordpos(substr(id, 17), "map filter slice splice concat flat flatMap") > 0 then ,
          if thisVal~getProto~identityHash \== interp~proto("Array")~identityHash then return .JSBuiltins~ofSameKind(interp, thisVal, made)
        return made
      end
      if left(id, 17) = "String.prototype." then do
        return .JSBuiltins~stringMethod(id, interp, thisVal, args)
      end
      if left(id, 5) = "Math." then do
        return .JSBuiltins~mathMethod(id, interp, args)
      end
      if wordpos(left(id, pos(".", id || ".") - 1), "Promise promise Generator queueMicrotask setTimeout setInterval clearTimeout clearInterval poison async") > 0 then do
        return .JSBuiltins~round5Method(id, interp, thisVal, args, isNew, func)
      end
      if wordpos(left(id, pos(".", id || ".") - 1), "Map Set WeakMap WeakSet Date") > 0 then do
        return .JSCollections~callNative(id, interp, thisVal, args, isNew, func)
      end
      if left(id, 9) = "platform." then do
        return .JSPlatform~callNative(id, interp, thisVal, args, isNew, func)
      end
      if left(id, 6) = "BigInt" then do
        return .JSBuiltins~bigIntMethod(id, interp, thisVal, args, isNew, func)
      end
      return .JSBuiltins~globalMethod(id, interp, thisVal, args, isNew, func)
    end
  end

::method definePropertiesImpl class unguarded
  use strict arg interp, target, descs
  if \descs~isObject then interp~throwTypeError("Property descriptions must be an object")
  do k over descs~jsKeys
    desc = descs~jsGet(k)
    if \desc~isObject then interp~throwTypeError("Property description must be an object")
    partial = .JSDescriptorConvert~fromObject(desc)
    if \target~jsDefineOwn(k, partial) then interp~throwTypeError("Cannot redefine property: "k)
  end
  do k over descs~jsSymbolKeys(1)
    desc = descs~jsGet(k)
    if \desc~isObject then interp~throwTypeError("Property description must be an object")
    partial = .JSDescriptorConvert~fromObject(desc)
    if \target~jsDefineOwn(k, partial) then interp~throwTypeError("Cannot redefine property: "k~string)
  end
  return target

::method makeIterator class unguarded
  use strict arg interp, items
  iter = interp~makeObject
  iter~defineHidden("[[IterItems]]", interp~makeArray(items))
  iter~defineHidden("[[IterIndex]]", .JSNumber~new(0))
  nextFn = interp~makeNative("next", "iterator.next")
  nextFn~defineHidden("[[Iterator]]", iter)
  dummy = iter~defineData("next", nextFn, 1, 0, 1)
  selfFn = interp~makeNative("[Symbol.iterator]", "iterator.self")
  selfFn~defineHidden("[[Iterator]]", iter)
  dummy = iter~defineData(.JSSymbol~wellKnown("iterator"), selfFn, 1, 0, 1)
  return iter

/* ToObject for the functions of Object: of a text each character is a property */
::method asObject class unguarded
  use strict arg interp, v
  if v~isObject then return v
  if v~isA(.JSUndefined) | v~isA(.JSNull) then interp~throwTypeError("Cannot convert undefined or null to object")
  obj = .JSBuiltins~wrapPrimitive(interp, v)
  if v~isA(.JSString) then do i = 0 to v~units - 1
    dummy = obj~defineData(i, .JSString~new(.JSText~part(v~value, i, i + 1)), 0, 1, 0)
  end
  return obj
::method wrapPrimitive class unguarded
  use strict arg interp, v
  if v~isA(.JSString) then protoName = "String"
  else if v~isA(.JSNumber) then protoName = "Number"
  else if v~isA(.JSSymbol) then protoName = "Symbol"
  else if v~isA(.JSBigInt) then protoName = "BigInt"
  else protoName = "Boolean"
  obj = .JSObject~new(interp~proto(protoName), protoName)
  obj~defineHidden("[[PrimitiveValue]]", v)
  if v~isA(.JSString) then obj~defineHidden("length", .JSNumber~new(v~units))
  return obj

/* class A extends Array: A.from, A.of, and what map, filter and slice give */
::method filledBy class unguarded
  use strict arg interp, ctor, arr
  if \ctor~isA(.JSFunction) then return arr
  if ctor~nativeName == "Array" then return arr
  if \interp~isConstructor(ctor) then return arr
  made = interp~construct(ctor, .array~new)
  if made~isA(.JSArray) then do
    made~setElems(arr~getElems)
    return made
  end
  n = 0
  do v over arr~getElems
    interp~memberSet(made, n, v, 1)
    n = n + 1
  end
  interp~memberSet(made, "length", .JSNumber~of(n), 1)
  return made
::method ofSameKind class unguarded
  use strict arg interp, source, arr
  if \arr~isA(.JSArray) then return arr
  ctor = interp~memberGet(source, "constructor")
  if ctor~isObject then do
    kind = interp~memberGet(ctor, .JSSymbol~wellKnown("species"))
    if kind~isA(.JSFunction) then ctor = kind
  end
  /* a NodeList and its like are no kind of Array */
  above = ctor
  do while above~isA(.JSFunction)
    if above~nativeName == "Array" then return .JSBuiltins~filledBy(interp, ctor, arr)
    above = above~getProto
  end
  return arr
::method globalMethod class unguarded
  use strict arg id, interp, thisVal, args, isNew, func
  numeric digits 17
  select
    when id = "Array" then do
      if args~items = 1 then do
        v = args[1]
        if v~isA(.JSNumber) then do
          n = .JSConvert~toNumber(v)
          if \datatype(n, "W") then interp~throwError("RangeError", "Invalid array length")
          if n < 0 | n > 4294967295 then interp~throwError("RangeError", "Invalid array length")
          arr = interp~makeArray
          arr~jsSet("length", .JSNumber~new(trunc(n)))
          return arr
        end
      end
      return interp~makeArray(args)
    end
    when id = "Array.isArray" then do
      v = .JSBuiltins~argAt(args, 1)
      do while v~isA(.JSProxy)
        v = v~proxyTarget
        if v~identityHash == .nil~identityHash then return .JSBoolean~false
      end
      return .JSConvert~bool(v~isA(.JSArray))
    end
    when id = "Array.from" then do
      v = .JSBuiltins~argAt(args, 1)
      items = interp~iterableItems(v)
      mapFn = .JSBuiltins~argAt(args, 2)
      if mapFn~isA(.JSFunction) then do
        out = .array~new
        idx = 0
        do item over items
          out~append(interp~callFunction(mapFn, .JSUndefined~instance, .array~of(item, .JSNumber~new(idx))))
          idx = idx + 1
        end
        return .JSBuiltins~filledBy(interp, thisVal, interp~makeArray(out))
      end
      return .JSBuiltins~filledBy(interp, thisVal, interp~makeArray(items))
    end
    when id = "Array.of" then return .JSBuiltins~filledBy(interp, thisVal, interp~makeArray(args))
    when id = "String" then do
      v = .JSBuiltins~argAt(args, 1)
      if v~isA(.JSSymbol) then do
        if isNew then interp~throwTypeError("Cannot convert a Symbol value to a string")
        return .JSString~new(v~string)
      end
      if args~items = 0 then s = ""
      else s = .JSConvert~toStringJS(v)
      if isNew then return .JSBuiltins~wrapPrimitive(interp, .JSString~new(s))
      return .JSString~new(s)
    end
    when id = "String.fromCharCode" then do
      out = ""
      do a over args
        n = .JSConvert~toNumber(a)
        if \datatype(n, "N") then n = 0
        n = trunc(n) // 65536
        if n < 0 then n = n + 65536
        if n < 128 then out = out || d2c(n)
        else out = .JSText~join(out, .JSText~encode(n))
      end
      return .JSString~new(out)
    end
    when id = "Number" then do
      v = .JSBuiltins~argAt(args, 1)
      if args~items = 0 then n = 0
      else if v~isA(.JSBigInt) then do
        numeric digits max(40, length(v~value))
        n = v~value / 1
      end
      else n = .JSConvert~toNumber(v)
      if isNew then return .JSBuiltins~wrapPrimitive(interp, .JSNumber~new(n))
      return .JSNumber~new(n)
    end
    when id = "Number.isNaN" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isA(.JSNumber) then return .JSBoolean~false
      return .JSConvert~bool(v~value = "NaN")
    end
    when id = "Number.isInteger" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isA(.JSNumber) then return .JSBoolean~false
      if v~value = "NaN" then return .JSBoolean~false
      if v~value = "Infinity" then return .JSBoolean~false
      if v~value = "-Infinity" then return .JSBoolean~false
      return .JSConvert~bool(datatype(v~value, "W"))
    end
    when id = "Number.isFinite" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isA(.JSNumber) then return .JSBoolean~false
      if v~value = "NaN" then return .JSBoolean~false
      if v~value = "Infinity" then return .JSBoolean~false
      if v~value = "-Infinity" then return .JSBoolean~false
      return .JSBoolean~true
    end
    when id = "Number.prototype.toString" then do
      n = .JSBuiltins~thisNumber(interp, thisVal)
      radix = 10
      if args~items >= 1 then do
        if \args[1]~isA(.JSUndefined) then radix = .JSBuiltins~wholeNumber((args[1]))
      end
      if radix = 10 then return .JSString~new(.JSConvert~formatNumber(n))
      if radix < 2 | radix > 36 then interp~throwError("RangeError", "toString() radix argument must be between 2 and 36")
      return .JSString~new(.JSBuiltins~numberToRadix(n, radix))
    end
    when id = "Number.prototype.toFixed" then do
      n = .JSBuiltins~thisNumber(interp, thisVal)
      digits = 0
      if args~items >= 1 then do
        if \args[1]~isA(.JSUndefined) then digits = .JSBuiltins~wholeNumber((args[1]))
      end
      if n = "NaN" then return .JSString~new("NaN")
      if n = "Infinity" then return .JSString~new("Infinity")
      if n = "-Infinity" then return .JSString~new("-Infinity")
      if n == "-0" then n = 0
      if digits < 0 | digits > 100 then interp~throwError("RangeError", "toFixed() digits argument must be between 0 and 100")
      if abs(n) >= 1E+21 then return .JSString~new(.JSConvert~formatNumber(n))
      return .JSString~new(.JSConvert~fixed(n, digits))
    end
    when id = "Number.prototype.valueOf" then do
      return .JSNumber~new(.JSBuiltins~thisNumber(interp, thisVal))
    end
    when id = "Boolean" then do
      v = .JSBuiltins~argAt(args, 1)
      b = .JSConvert~bool(.JSConvert~truthy(v))
      if isNew then return .JSBuiltins~wrapPrimitive(interp, b)
      return b
    end
    when id = "Boolean.prototype.toString" then do
      prim = thisVal
      if thisVal~isObject then prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
      if prim~identityHash == .nil~identityHash then interp~throwTypeError("Boolean.prototype.toString called on incompatible receiver")
      if .JSConvert~truthy(prim) then return .JSString~new("true")
      return .JSString~new("false")
    end
    when id = "Boolean.prototype.valueOf" then do
      prim = thisVal
      if thisVal~isObject then prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
      if prim~identityHash == .nil~identityHash then interp~throwTypeError("Boolean.prototype.valueOf called on incompatible receiver")
      return prim
    end
    when id = "parseInt" then do
      s = strip(.JSBuiltins~strArg(args, 1))
      radix = 0
      if args~items >= 2 then do
        if \args[2]~isA(.JSUndefined) then radix = .JSBuiltins~wholeNumber((args[2]))
      end
      return .JSNumber~new(.JSBuiltins~parseIntImpl(s, radix))
    end
    when id = "parseFloat" then do
      s = strip(.JSBuiltins~strArg(args, 1))
      return .JSNumber~new(.JSBuiltins~parseFloatImpl(s))
    end
    when id = "isNaN" then do
      return .JSConvert~bool(.JSConvert~toNumber(.JSBuiltins~argAt(args, 1)) = "NaN")
    end
    when id = "isFinite" then do
      n = .JSConvert~toNumber(.JSBuiltins~argAt(args, 1))
      if n = "NaN" then return .JSBoolean~false
      if n = "Infinity" then return .JSBoolean~false
      if n = "-Infinity" then return .JSBoolean~false
      return .JSBoolean~true
    end
    when id = "encodeURIComponent" then do
      return .JSString~new(.JSBuiltins~encodeURI(.JSBuiltins~strArg(args, 1), interp))
    end
    when id = "decodeURIComponent" then do
      return .JSString~new(.JSBuiltins~decodeURI(.JSBuiltins~strArg(args, 1), interp))
    end
    when id = "JSON.stringify" then do
      v = .JSBuiltins~argAt(args, 1)
      if args~items > 1 then how = .JSBuiltins~jsonHow(interp, args[2], .JSBuiltins~argAt(args, 3))
      else how = .nil
      if how~identityHash \== .nil~identityHash then if how["function"]~identityHash == .nil~identityHash then ,
        if how["names"]~identityHash == .nil~identityHash then if how["gap"] == "" then how = .nil
      if how~identityHash == .nil~identityHash then out = .JSBuiltins~jsonStringify(interp, v, .table~new)
      else do
        holder = interp~makeObject
        holder~jsSet("", v)
        out = .JSBuiltins~jsonFull(interp, holder, "", v, how, "")
      end
      if out~identityHash == .nil~identityHash then return .JSUndefined~instance
      return .JSString~new(out)
    end
    when id = "RegExp" then do
      return .JSBuiltins~regExpCtor(interp, args)
    end
    when left(id, 12) == "RegExp.last." then return .JSBuiltins~lastFound(interp, substr(id, 13))
    when id = "RegExp.escape" then do
      return .JSBuiltins~regExpEscape(interp, args)
    end
    when id = "RegExp.prototype.test" then do
      return .JSConvert~bool(.JSBuiltins~regExpExec(interp, thisVal, .JSBuiltins~strArg(args, 1), 1)~identityHash \== .nil~identityHash)
    end
    when id = "RegExp.prototype.exec" then do
      out = .JSBuiltins~regExpExec(interp, thisVal, .JSBuiltins~strArg(args, 1))
      if out~identityHash == .nil~identityHash then return .JSNull~instance
      return out
    end
    when id = "RegExp.prototype.toString" then do
      if \.JSBuiltins~isRegExp(thisVal) then interp~throwTypeError("RegExp.prototype.toString called on incompatible receiver")
      return .JSString~new("/".JSConvert~toStringJS(thisVal~jsGet("source"))"/".JSConvert~toStringJS(thisVal~jsGet("flags")))
    end
    when id = "JSON.parse" then do
      v = .JSBuiltins~jsonParse(interp, .JSBuiltins~strArg(args, 1))
      fn = .JSBuiltins~argAt(args, 2)
      if \fn~isA(.JSFunction) then return v
      holder = interp~makeObject
      holder~jsSet("", v)
      return .JSJsonReader~revive(interp, holder, "", fn)
    end
    when id = "Symbol" then do
      if isNew then interp~throwTypeError("Symbol is not a constructor")
      descArg = .JSBuiltins~argAt(args, 1)
      if descArg~isA(.JSUndefined) then return .JSSymbol~new
      return .JSSymbol~new(.JSConvert~toStringJS(descArg))
    end
    when id = "Symbol.for" then do
      return .JSSymbol~forKey(.JSConvert~toStringJS(.JSBuiltins~argAt(args, 1)))
    end
    when id = "Symbol.keyFor" then do
      v = .JSBuiltins~argAt(args, 1)
      if \v~isA(.JSSymbol) then interp~throwTypeError("Symbol.keyFor called on non-symbol")
      key = .JSSymbol~registeredKey(v)
      if key~identityHash == .nil~identityHash then return .JSUndefined~instance
      return .JSString~new(key)
    end
    when id = "Symbol.prototype.toString" then do
      prim = thisVal
      if thisVal~isObject then prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
      if \prim~isA(.JSSymbol) then interp~throwTypeError("Symbol.prototype.toString called on incompatible receiver")
      return .JSString~new(prim~string)
    end
    when id = "Symbol.prototype.valueOf" then do
      prim = thisVal
      if thisVal~isObject then prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
      if \prim~isA(.JSSymbol) then interp~throwTypeError("Symbol.prototype.valueOf called on incompatible receiver")
      return prim
    end
    when id = "Symbol.prototype.description" then do
      prim = thisVal
      if thisVal~isObject then prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
      if \prim~isA(.JSSymbol) then interp~throwTypeError("Symbol.prototype.description called on incompatible receiver")
      desc = prim~description
      if desc~identityHash == .nil~identityHash then return .JSUndefined~instance
      return .JSString~new(desc)
    end
    when id = "Symbol.prototype.toPrimitive" then do
      prim = thisVal
      if thisVal~isObject then prim = thisVal~jsGetOwn("[[PrimitiveValue]]")
      if \prim~isA(.JSSymbol) then interp~throwTypeError("Symbol.prototype[Symbol.toPrimitive] called on incompatible receiver")
      return prim
    end
    when id = "Proxy" then do
      if \isNew then interp~throwTypeError("Constructor Proxy requires 'new'")
      target = .JSBuiltins~argAt(args, 1)
      handler = .JSBuiltins~argAt(args, 2)
      if \target~isObject then interp~throwTypeError("Cannot create proxy with a non-object as target")
      if \handler~isObject then interp~throwTypeError("Cannot create proxy with a non-object as handler")
      return .JSProxy~new(target, handler)
    end
    when id = "Proxy.revocable" then do
      target = .JSBuiltins~argAt(args, 1)
      handler = .JSBuiltins~argAt(args, 2)
      if \target~isObject then interp~throwTypeError("Cannot create proxy with a non-object as target")
      if \handler~isObject then interp~throwTypeError("Cannot create proxy with a non-object as handler")
      proxy = .JSProxy~new(target, handler)
      revokeFn = interp~makeNative("revoke", "proxy.revoke")
      revokeFn~defineHidden("[[Proxy]]", proxy)
      out = interp~makeObject
      out~jsSet("proxy", proxy)
      out~jsSet("revoke", revokeFn)
      return out
    end
    when id = "proxy.revoke" then do
      proxy = func~jsGetOwn("[[Proxy]]")
      if proxy~identityHash \== .nil~identityHash then dummy = proxy~revoke
      return .JSUndefined~instance
    end
    when left(id, 8) = "Reflect." then do
      return .JSBuiltins~reflectMethod(id, interp, args)
    end
    when id = "iterator.next" then do
      iter = func~jsGetOwn("[[Iterator]]")
      if iter~jsGetOwn("[[IterEntries]]")~identityHash \== .nil~identityHash then do
        value = .JSCollections~liveNext(interp, iter)
        out = interp~makeObject
        done = value~identityHash == .nil~identityHash
        if done then value = .JSUndefined~instance
        out~jsSet("value", value)
        out~jsSet("done", .JSConvert~bool(done))
        return out
      end
      items = iter~jsGetOwn("[[IterItems]]")~getElems
      idx = iter~jsGetOwn("[[IterIndex]]")~value
      out = interp~makeObject
      if idx >= items~items then do
        out~jsSet("value", .JSUndefined~instance)
        out~jsSet("done", .JSBoolean~true)
        return out
      end
      iter~defineHidden("[[IterIndex]]", .JSNumber~new(idx + 1))
      out~jsSet("value", items[idx + 1])
      out~jsSet("done", .JSBoolean~false)
      return out
    end
    when id = "iterator.self" then do
      return func~jsGetOwn("[[Iterator]]")
    end
    otherwise do
      raised = .array~of("Rexxmas: unknown native function "id)
      raise syntax 93.900 additional (raised)
    end
  end

::method reflectMethod class unguarded
  use strict arg id, interp, args
  name = substr(id, 9)
  target = .JSBuiltins~argAt(args, 1)
  select
    when name = "get" then do
      if \target~isObject then interp~throwTypeError("Reflect.get called on non-object")
      key = interp~propertyKey(.JSBuiltins~argAt(args, 2))
      receiver = .JSBuiltins~argAt(args, 3)
      if receiver~isA(.JSUndefined) then receiver = target
      return target~jsGet(key, receiver)
    end
    when name = "set" then do
      if \target~isObject then interp~throwTypeError("Reflect.set called on non-object")
      key = interp~propertyKey(.JSBuiltins~argAt(args, 2))
      value = .JSBuiltins~argAt(args, 3)
      receiver = .JSBuiltins~argAt(args, 4)
      if receiver~isA(.JSUndefined) then receiver = target
      if target~isA(.JSProxy) then do
        fn = target~trapFn("set")
        if fn~identityHash \== .nil~identityHash then do
          out = interp~callFunction(fn, target~proxyHandler, .array~of(target~proxyTarget, target~keyValue(key), value, receiver))
          return .JSConvert~bool(.JSConvert~truthy(out))
        end
      end
      found = target~findDescriptor(key)
      if found~identityHash \== .nil~identityHash then do
        d = found["desc"]
        if d["kind"] = "accessor" then do
          if \d["set"]~isA(.JSFunction) then return .JSBoolean~false
        end
        else if \d["writable"] then return .JSBoolean~false
      end
      else if \target~isExtensible then return .JSBoolean~false
      dummy = target~jsSet(key, value, receiver)
      return .JSBoolean~true
    end
    when name = "has" then do
      if \target~isObject then interp~throwTypeError("Reflect.has called on non-object")
      return .JSConvert~bool(target~jsHas(interp~propertyKey(.JSBuiltins~argAt(args, 2))))
    end
    when name = "deleteProperty" then do
      if \target~isObject then interp~throwTypeError("Reflect.deleteProperty called on non-object")
      return .JSConvert~bool(target~jsDelete(interp~propertyKey(.JSBuiltins~argAt(args, 2))))
    end
    when name = "ownKeys" then do
      if \target~isObject then interp~throwTypeError("Reflect.ownKeys called on non-object")
      elems = .array~new
      do k over target~jsOwnKeysReflect
        if k~isA(.JSSymbol) then elems~append(k)
        else elems~append(.JSString~new(k))
      end
      return interp~makeArray(elems)
    end
    when name = "apply" then do
      if \target~isA(.JSFunction) then interp~throwTypeError("Reflect.apply called on non-function")
      thisArg = .JSBuiltins~argAt(args, 2)
      argList = .JSBuiltins~argAt(args, 3)
      callArgs = .array~new
      if argList~isObject then do
        do item over interp~iterableItems(argList)
          callArgs~append(item)
        end
      end
      return interp~callFunction(target, thisArg, callArgs)
    end
    when name = "construct" then do
      if \target~isA(.JSFunction) then interp~throwTypeError("Reflect.construct called on non-function")
      argList = .JSBuiltins~argAt(args, 2)
      callArgs = .array~new
      if argList~isObject then do
        do item over interp~iterableItems(argList)
          callArgs~append(item)
        end
      end
      if args~items < 3 then return interp~construct(target, callArgs)
      if \args[3]~isA(.JSFunction) then interp~throwTypeError("Reflect.construct: the new target is not a constructor")
      if \args[3]~constructable then interp~throwTypeError("Reflect.construct: the new target is not a constructor")
      return interp~construct(target, callArgs, args[3])
    end
    when name = "getOwnPropertyDescriptor" then do
      if \target~isObject then interp~throwTypeError("Reflect.getOwnPropertyDescriptor called on non-object")
      d = target~ownDescriptor(interp~propertyKey(.JSBuiltins~argAt(args, 2)))
      if d~identityHash == .nil~identityHash then return .JSUndefined~instance
      return .JSDescriptorConvert~fullToObject(d)
    end
    when name = "defineProperty" then do
      if \target~isObject then interp~throwTypeError("Reflect.defineProperty called on non-object")
      key = interp~propertyKey(.JSBuiltins~argAt(args, 2))
      desc = .JSBuiltins~argAt(args, 3)
      if \desc~isObject then interp~throwTypeError("Property description must be an object")
      partial = .JSDescriptorConvert~fromObject(desc)
      return .JSConvert~bool(target~jsDefineOwn(key, partial))
    end
    when name = "getPrototypeOf" then do
      if \target~isObject then interp~throwTypeError("Reflect.getPrototypeOf called on non-object")
      return target~getProto
    end
    when name = "setPrototypeOf" then do
      if \target~isObject then interp~throwTypeError("Reflect.setPrototypeOf called on non-object")
      return .JSConvert~bool(target~setProto(.JSBuiltins~argAt(args, 2)))
    end
    when name = "isExtensible" then do
      if \target~isObject then interp~throwTypeError("Reflect.isExtensible called on non-object")
      return .JSConvert~bool(target~isExtensible)
    end
    when name = "preventExtensions" then do
      if \target~isObject then interp~throwTypeError("Reflect.preventExtensions called on non-object")
      dummy = target~preventExtensions
      return .JSBoolean~true
    end
    otherwise interp~throwTypeError("unknown Reflect method "name)
  end

::method jsonParse class unguarded
  use strict arg interp, s
  return .JSJsonReader~read(interp, s)

::method utf8OfCodePoint class unguarded
  use strict arg cp
  if cp < 128 then return d2c(cp)
  if cp < 2048 then do
    return d2c(192 + trunc(cp / 64)) || d2c(128 + (cp // 64))
  end
  if cp < 65536 then do
    return d2c(224 + trunc(cp / 4096)) || ,
      d2c(128 + (trunc(cp / 64) // 64)) || d2c(128 + (cp // 64))
  end
  return d2c(240 + trunc(cp / 262144)) || ,
    d2c(128 + (trunc(cp / 4096) // 64)) || ,
    d2c(128 + (trunc(cp / 64) // 64)) || d2c(128 + (cp // 64))

::method parseIntImpl class unguarded
  use strict arg s, radix
  numeric digits 17
  sign = 1
  if left(s, 1) = "-" then do
    sign = -1
    s = substr(s, 2)
  end
  else if left(s, 1) = "+" then s = substr(s, 2)
  if radix = 0 then do
    if left(s, 2) = "0x" then radix = 16
    else if left(s, 2) = "0X" then radix = 16
    else radix = 10
  end
  if radix = 16 then do
    if left(s, 2) = "0x" then s = substr(s, 3)
    if left(s, 2) = "0X" then s = substr(s, 3)
  end
  digits = "0123456789abcdefghijklmnopqrstuvwxyz"
  value = 0
  found = 0
  do i = 1 to length(s)
    d = pos(lower(substr(s, i, 1)), digits) - 1
    if d < 0 then leave
    if d >= radix then leave
    value = value * radix + d
    found = 1
  end
  if \found then return "NaN"
  if value = 0 then do
    if sign < 0 then return "-0"
    return 0
  end
  return sign * value

::method parseFloatImpl class unguarded
  use strict arg s
  numeric digits 17
  if left(s, 8) = "Infinity" then return "Infinity"
  if left(s, 9) = "-Infinity" then return "-Infinity"
  if left(s, 9) = "+Infinity" then return "Infinity"
  i = 1
  if i <= length(s) then do
    if substr(s, i, 1) = "-" then i = i + 1
    else if substr(s, i, 1) = "+" then i = i + 1
  end
  startDigits = i
  do while i <= length(s)
    if \datatype(substr(s, i, 1), "W") then leave
    i = i + 1
  end
  intDigits = i - startDigits
  fracDigits = 0
  if i <= length(s) then do
    if substr(s, i, 1) = "." then do
      i = i + 1
      fracStart = i
      do while i <= length(s)
        if \datatype(substr(s, i, 1), "W") then leave
        i = i + 1
      end
      fracDigits = i - fracStart
    end
  end
  if intDigits + fracDigits = 0 then return "NaN"
  endPos = i - 1
  if i <= length(s) then do
    c = substr(s, i, 1)
    if c = "e" then do
      j = i + 1
      if j <= length(s) then do
        if substr(s, j, 1) = "-" then j = j + 1
        else if substr(s, j, 1) = "+" then j = j + 1
      end
      expStart = j
      do while j <= length(s)
        if \datatype(substr(s, j, 1), "W") then leave
        j = j + 1
      end
      if j > expStart then endPos = j - 1
    end
    if c = "E" then do
      j = i + 1
      if j <= length(s) then do
        if substr(s, j, 1) = "-" then j = j + 1
        else if substr(s, j, 1) = "+" then j = j + 1
      end
      expStart = j
      do while j <= length(s)
        if \datatype(substr(s, j, 1), "W") then leave
        j = j + 1
      end
      if j > expStart then endPos = j - 1
    end
  end
  n = left(s, endPos) / 1
  if n = 0 then do
    if left(s, 1) = "-" then return "-0"
  end
  return n

/* As V8 does it: as many digits after the point as tell this number of 53 bits from its neighbours. */
::method numberToRadix class unguarded
  use strict arg n, radix
  if n = "NaN" then return "NaN"
  if n = "Infinity" then return "Infinity"
  if n = "-Infinity" then return "-Infinity"
  if n = 0 then return "0"
  numeric digits 60
  sign = ""
  if n < 0 then sign = "-"
  letters = "0123456789abcdefghijklmnopqrstuvwxyz"
  if abs(n) <= 9007199254740992 then if datatype(n, "W") then return sign || .JSBuiltins~wholeToRadix(abs(n), radix, letters)
  if abs(n) > 1e30 then numeric digits 340
  parse value .JSConvert~binary(abs(n)) with m e
  v = m * (2 ** e)
  whole = trunc(v)
  part = v - whole
  delta = (2 ** e) / 2
  zeros = ""
  do while whole / radix >= 9007199254740992
    whole = .JSConvert~settle(whole / radix)
    zeros = zeros"0"
  end
  if whole > 9007199254740992 then do 2                /* each step is rounded to 53 bits */
    d = trunc(whole - trunc(whole / radix) * radix)
    zeros = substr(letters, d + 1, 1)zeros
    whole = .JSConvert~settle(trunc(whole / radix))
  end
  if part < delta then return sign || .JSBuiltins~wholeToRadix(whole, radix, letters) || zeros
  found = .array~new
  do until part < delta
    part = part * radix
    delta = delta * radix
    d = trunc(part)
    part = part - d
    found~append(d)
    if part > 0.5 | (part = 0.5 & d // 2 = 1) then if part + delta > 1 then do
      do while found~items > 0                       /* one up, and carry */
        d = found~remove(found~items) + 1
        if d < radix then do
          found[found~items + 1] = d
          leave
        end
      end
      if found~items = 0 then whole = whole + 1
      leave
    end
  end
  out = ""
  do d over found
    out = out || substr(letters, d + 1, 1)
  end
  if out == "" then return sign || .JSBuiltins~wholeToRadix(whole, radix, letters)
  return sign || .JSBuiltins~wholeToRadix(whole, radix, letters)"."out
::method wholeToRadix class private unguarded
  use strict arg n, radix, letters
  numeric digits 20
  out = ""
  do until n = 0
    out = substr(letters, n // radix + 1, 1) || out
    n = n % radix
  end
  return out

::method encodeURI class unguarded
  use strict arg s, interp = .nil
  /* half of a character is none */
  p = pos("ED"x, s)
  do while p > 0
    if substr(s, p + 1, 1) >>= "A0"x then if interp~identityHash \== .nil~identityHash then interp~throwError("URIError", "URI malformed")
    p = pos("ED"x, s, p + 1)
  end
  out = ""
  safe = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()"
  do i = 1 to length(s)
    c = substr(s, i, 1)
    if pos(c, safe) > 0 then out = out || c
    else out = out || "%" || c2x(c)
  end
  return out

::method decodeURI class unguarded
  use strict arg s, interp = .nil
  if pos("%", s) = 0 then return s
  if interp~identityHash \== .nil~identityHash then return .JSBuiltins~decodeStrictly(s, interp)
  out = ""
  i = 1
  do while i <= length(s)
    c = substr(s, i, 1)
    if c = "%" then do
      h = substr(s, i + 1, 2)
      if datatype(h, "X") then do
        out = out || x2c(h)
        i = i + 3
        iterate
      end
    end
    out = out || c
    i = i + 1
  end
  return out

/* %xx with two figures each, and together whole characters of UTF-8; a URIError otherwise */
::method decodeStrictly class unguarded
  use strict arg s, interp
  out = .MutableBuffer~new
  at = 1
  do forever
    p = pos("%", s, at)
    if p = 0 then leave
    out~append(substr(s, at, p - at))
    lead = .JSBuiltins~percentByte(s, p, interp)
    select
      when lead << "80"x then more = 0
      when lead << "C2"x then more = -1
      when lead << "E0"x then more = 1
      when lead << "F0"x then more = 2
      when lead << "F5"x then more = 3
      otherwise more = -1
    end
    if more < 0 then interp~throwError("URIError", "URI malformed")
    char = lead
    p = p + 3
    do more
      next = .JSBuiltins~percentByte(s, p, interp)
      if next << "80"x | next >> "BF"x then interp~throwError("URIError", "URI malformed")
      char = char || next
      p = p + 3
    end
    two = left(char, 2)
    bad = 0
    if lead == "E0"x then bad = two << "E0A0"x
    if lead == "ED"x then bad = two >>= "EDA0"x
    if lead == "F0"x then bad = two << "F090"x
    if lead == "F4"x then bad = two >>= "F490"x
    if bad then interp~throwError("URIError", "URI malformed")
    out~append(char)
    at = p
  end
  return out~append(substr(s, at))~string
::method percentByte class private unguarded
  use strict arg s, p, interp
  h = substr(s, p + 1, 2)
  good = substr(s, p, 1) == "%"
  if good then good = verify(h, "0123456789abcdefABCDEF") = 0
  if \good then interp~throwError("URIError", "URI malformed")
  return x2c(h)

::method jsonStringify class unguarded
  use strict arg interp, v, seen, key = ""
  if v~isA(.JSHole) then return .nil
  if v~isA(.JSUndefined) then return .nil
  proxied = .nil
  if v~isA(.JSProxy) then do
    /* a proxy is written as what it stands for, read through the proxy */
    proxied = v
    do while proxied~isA(.JSProxy)
      proxied = proxied~proxyTarget
      if proxied~identityHash == .nil~identityHash then interp~throwTypeError("Cannot perform 'IsArray' on a proxy that has been revoked")
    end
    if proxied~isA(.JSFunction) then return .nil
  end
  else if v~isA(.JSFunction) then return .nil
  if v~isA(.JSSymbol) then return .nil
  if v~isA(.JSBigInt) then interp~throwTypeError("Do not know how to serialize a BigInt")
  if v~isA(.JSNull) then return "null"
  if v~isA(.JSBoolean) then do
    if v~value then return "true"
    return "false"
  end
  if v~isA(.JSNumber) then do
    if v~value = "NaN" then return "null"
    if v~value = "Infinity" then return "null"
    if v~value = "-Infinity" then return "null"
    return .JSConvert~formatNumber(v~value)
  end
  if v~isA(.JSString) then return .JSBuiltins~jsonQuote(v~value)
  if v~isObject then do
    toJSON = v~jsGet("toJSON")
    if toJSON~isA(.JSFunction) then do
      replaced = interp~callFunction(toJSON, v, .array~of(.JSString~new(key)))
      /* what toJSON gives is not asked for its own toJSON */
      if \replaced~isObject then return .JSBuiltins~jsonStringify(interp, replaced, seen)
      v = replaced
      if v~isA(.JSFunction) then return .nil
    end
    prim = .JSBuiltins~unboxed(interp, v)
    if prim~identityHash \== .nil~identityHash then return .JSBuiltins~jsonStringify(interp, prim, seen)
    if seen~hasIndex(v~identityHash) then do
      interp~throwTypeError("Converting circular structure to JSON")
    end
    seen[v~identityHash] = 1
    if proxied~identityHash \== .nil~identityHash then if proxied~isA(.JSArray) then do
      parts = .array~new
      count = .JSConvert~toNumber(v~jsGet("length"))
      do i = 0 to count - 1
        s = .JSBuiltins~jsonStringify(interp, v~jsGet(i), seen, i)
        if s~identityHash == .nil~identityHash then parts~append("null")
        else parts~append(s)
      end
      seen~remove(v~identityHash)
      return "["parts~toString("L", ",")"]"
    end
    if v~isA(.JSArray) then do
      parts = .array~new
      do e over v~getElems
        s = .JSBuiltins~jsonStringify(interp, e, seen)
        if s~identityHash == .nil~identityHash then parts~append("null")
        else parts~append(s)
      end
      seen~remove(v~identityHash)
      return "["parts~toString("L", ",")"]"
    end
    parts = .array~new
    if v~isA(.JSArray) | v~isA(.JSFunction) | v~isA(.JSProxy) | v~isA(.JSHostObject) then do
      do k over v~jsKeys
        s = .JSBuiltins~jsonStringify(interp, v~jsGet(k), seen, k)
        if s~identityHash \== .nil~identityHash then parts~append(.JSBuiltins~jsonQuote(k)":"s)
      end
    end
    else do
      /* Plain object: walk raw storage directly. Integer keys
         would need spec reordering, so fall back if any appear. */
      hasInt = 0
      do skey over v~rawKeyOrder
        if .JSConvert~isSymbolStorageKey(skey) then iterate
        if .JSConvert~isIntegerKey(.JSConvert~decodeKey(skey)) then hasInt = 1
      end
      if hasInt then do
        do k over v~jsKeys
          s = .JSBuiltins~jsonStringify(interp, v~jsGet(k), seen, k)
          if s~identityHash \== .nil~identityHash then parts~append(.JSBuiltins~jsonQuote(k)":"s)
        end
      end
      else do
        do skey over v~rawKeyOrder
          if .JSConvert~isSymbolStorageKey(skey) then iterate
          entry = v~descEntry(skey)
          if entry~identityHash \== .nil~identityHash then do
            if \entry["enumerable"] then iterate
          end
          k = .JSConvert~decodeKey(skey)
          if entry~identityHash \== .nil~identityHash then do
            if entry["kind"] = "accessor" then do
              s = .JSBuiltins~jsonStringify(interp, v~jsGet(k), seen, k)
              if s~identityHash \== .nil~identityHash then parts~append(.JSBuiltins~jsonQuote(k)":"s)
              iterate
            end
          end
          s = .JSBuiltins~jsonStringify(interp, v~rawProps[skey], seen, k)
          if s~identityHash \== .nil~identityHash then parts~append(.JSBuiltins~jsonQuote(k)":"s)
        end
        /* exotic index keys (typed arrays) are enumerable own */
        hook = v~indexHookValue
        if hook~identityHash \== .nil~identityHash then do
          do k over hook~indexKeys(v)
            s = .JSBuiltins~jsonStringify(interp, hook~indexGet(v, k), seen, k)
            if s~identityHash \== .nil~identityHash then parts~append(.JSBuiltins~jsonQuote(k)":"s)
          end
        end
      end
    end
    seen~remove(v~identityHash)
    return "{"parts~toString("L", ",")"}"
  end
  return .nil

::method jsonQuote class unguarded
  use strict arg s
  bad = xrange("00"x, "1f"x) || '"\'
  p = verify(s, bad, "M")
  if p = 0 then if pos("ed"x, s) = 0 then return '"'s'"'
  out = .MutableBuffer~new('"', length(s) + 64)
  at = 1
  do while p > 0
    out~append(substr(s, at, p - at))
    c = substr(s, p, 1)
    select
      when c == '"' then out~append('\"')
      when c == "\" then out~append("\\")
      when c == "0a"x then out~append("\n")
      when c == "09"x then out~append("\t")
      when c == "0d"x then out~append("\r")
      when c == "08"x then out~append("\b")
      when c == "0c"x then out~append("\f")
      otherwise out~append("\u00"lower(c2x(c)))
    end
    at = p + 1
    p = verify(s, bad, "M", at)
  end
  out~append(substr(s, at), '"')
  out = out~string
  /* half of a character is written as an escape */
  p = pos("ed"x, out)
  do while p > 0
    if substr(out, p + 1, 1) >>= "a0"x then out = left(out, p - 1)"\u"lower(d2x(.JSText~code(out, p - 1)))substr(out, p + 3)
    p = pos("ed"x, out, p + 1)
  end
  return out

/* JSON.stringify(value, replacer, space): the whole of it. gap is what one step to the right is. */
::method jsonFull class unguarded
  use strict arg interp, holder, key, v, how, indent
  if v~isObject then do
    toJSON = v~jsGet("toJSON")
    if toJSON~isA(.JSFunction) then v = interp~callFunction(toJSON, v, .array~of(.JSString~new(key)))
  end
  if how["function"]~identityHash \== .nil~identityHash then ,
    v = interp~callFunction(how["function"], holder, .array~of(.JSString~new(key), v))
  if \v~isObject then return .JSBuiltins~jsonStringify(interp, v, how["seen"])
  if \v~isA(.JSProxy) then do
    if v~isA(.JSFunction) then return .nil
    prim = .JSBuiltins~unboxed(interp, v)
    if prim~identityHash \== .nil~identityHash then return .JSBuiltins~jsonStringify(interp, prim, how["seen"])
  end
  bare = v
  do while bare~isA(.JSProxy)
    bare = bare~proxyTarget
    if bare~identityHash == .nil~identityHash then interp~throwTypeError("Cannot perform 'IsArray' on a proxy that has been revoked")
  end
  if bare~isA(.JSFunction) then return .nil
  seen = how["seen"]
  if seen~hasIndex(v~identityHash) then interp~throwTypeError("Converting circular structure to JSON")
  seen[v~identityHash] = 1
  inner = indent || how["gap"]
  parts = .array~new
  if bare~isA(.JSArray) then do
    do i = 0 to .JSConvert~toNumber(v~jsGet("length")) - 1
      s = .JSBuiltins~jsonFull(interp, v, i, v~jsGet(i), how, inner)
      if s~identityHash == .nil~identityHash then s = "null"
      parts~append(s)
    end
    open = "["
    close = "]"
  end
  else do
    keys = how["names"]
    if keys~identityHash == .nil~identityHash then keys = v~jsKeys
    between = ":"
    if how["gap"] \== "" then between = ": "
    do k over keys
      s = .JSBuiltins~jsonFull(interp, v, k, v~jsGet(k), how, inner)
      if s~identityHash \== .nil~identityHash then parts~append(.JSBuiltins~jsonQuote(k)between || s)
    end
    open = "{"
    close = "}"
  end
  seen~remove(v~identityHash)
  if parts~items = 0 then return open || close
  if how["gap"] == "" then return open || parts~toString("L", ",") || close
  return open || "0a"x || inner || parts~toString("L", "," || "0a"x || inner) || "0a"x || indent || close
/* new String("a") and the like: the text, number or truth in it, or .nil */
::method unboxed class unguarded
  use strict arg interp, v
  prim = v~jsGetOwn("[[PrimitiveValue]]")
  if prim~identityHash == .nil~identityHash then return .nil
  if prim~isA(.JSString) then return .JSString~new(.JSConvert~toStringJS(v))
  if prim~isA(.JSNumber) then return .JSNumber~new(.JSConvert~toNumber(v))
  if prim~isA(.JSBoolean) then return prim
  if prim~isA(.JSBigInt) then return prim
  return .nil
::method jsonHow class unguarded
  use strict arg interp, replacer, space
  how = .directory~new
  how["seen"] = .table~new
  how["function"] = .nil
  how["names"] = .nil
  how["gap"] = ""
  if replacer~isA(.JSFunction) then how["function"] = replacer
  else if replacer~isA(.JSArray) then do
    names = .array~new
    do i = 0 to .JSConvert~toNumber(replacer~jsGet("length")) - 1
      one = replacer~jsGet(i)
      if one~isObject then do
        box = .JSBuiltins~unboxed(interp, one)
        if box~identityHash \== .nil~identityHash then one = box
      end
      if \one~isA(.JSString) then if \one~isA(.JSNumber) then iterate
      name = .JSConvert~toStringJS(one)
      if \names~hasItem(name) then names~append(name)
    end
    how["names"] = names
  end
  if space~isObject then do
    box = .JSBuiltins~unboxed(interp, space)
    if box~identityHash \== .nil~identityHash then space = box
  end
  if space~isA(.JSNumber) then do
    n = space~value
    if datatype(n, "N") then how["gap"] = copies(" ", max(0, min(10, trunc(n))))
    else if n == "Infinity" then how["gap"] = copies(" ", 10)
  end
  if space~isA(.JSString) then how["gap"] = .JSText~part(space~value, 0, min(10, space~units))
  return how

/* ---- RegExp helpers ---- */

::method isRegExp class unguarded
  use strict arg v
  if \v~isObject then return 0
  return v~jsGetOwn("[[RegExp]]")~identityHash \== .nil~identityHash

::method regExpEngine class unguarded
  use strict arg interp, v
  if \.JSBuiltins~isRegExp(v) then do
    interp~throwTypeError("RegExp method called on incompatible receiver")
  end
  return v~jsGetOwn("[[RegExp]]")

::method regExpCtor class unguarded
  use strict arg interp, args
  patternArg = .JSBuiltins~argAt(args, 1)
  flagsArg = .JSBuiltins~argAt(args, 2)
  if .JSBuiltins~isRegExp(patternArg) then do
    pattern = .JSConvert~toStringJS(patternArg~jsGet("source"))
    if flagsArg~isA(.JSUndefined) then flags = .JSConvert~toStringJS(patternArg~jsGet("flags"))
    else flags = .JSConvert~toStringJS(flagsArg)
  end
  else do
    if patternArg~isA(.JSUndefined) then pattern = ""
    else pattern = .JSConvert~toStringJS(patternArg)
    if flagsArg~isA(.JSUndefined) then flags = ""
    else flags = .JSConvert~toStringJS(flagsArg)
  end
  return .JSBuiltins~makeRegExpChecked(interp, pattern, flags)

::method makeRegExpChecked class unguarded
  use strict arg interp, pattern, flags
  signal on syntax name badRegex
  return interp~makeRegExp(pattern, flags)
  badRegex:
  cond = condition('O')
  interp~throwError("SyntaxError", cond["ADDITIONAL"][1])

::method toRegExp class unguarded
  use strict arg interp, v
  if .JSBuiltins~isRegExp(v) then return v
  if v~isA(.JSUndefined) then return interp~makeRegExp("", "")
  return .JSBuiltins~makeRegExpChecked(interp, .JSConvert~toStringJS(v), "")

::method makeMatchResult class unguarded
  use strict arg interp, str, match
  elems = .array~new
  elems~append(.JSString~new(.JSText~mend(substr(str, match["start"] + 1, match["end"] - match["start"]))))
  do cap over match["captures"]
    if cap~identityHash == .nil~identityHash then elems~append(.JSUndefined~instance)
    else elems~append(.JSString~new(.JSText~mend(substr(str, cap["start"] + 1, cap["end"] - cap["start"]))))
  end
  matchArray = interp~makeArray(elems)
  matchArray~defineHidden("index", .JSNumber~new(.JSText~toUnit(str, match["start"])))
  matchArray~defineHidden("input", .JSString~new(match["whole"]))
  if match["hasNamed"] then do
    matchArray~defineHidden("groups", .JSBuiltins~makeGroupsObject(interp, str, match))
  end
  else matchArray~defineHidden("groups", .JSUndefined~instance)
  if match["hasIndices"] then do
    matchArray~defineHidden("indices", .JSBuiltins~makeIndices(interp, match, str))
  end
  return matchArray

/* The null-prototype groups object of a match result, or
   undefined when the pattern has no named groups. */
::method makeGroupsObject class unguarded
  use strict arg interp, str, match
  if \match["hasNamed"] then return .JSUndefined~instance
  groups = interp~makeObject(.JSNull~instance)
  names = match["groupNames"]
  do i = 1 to match["captures"]~items
    gname = names[i]
    if gname~identityHash \== .nil~identityHash then do
      cap = match["captures"][i]
      if cap~identityHash == .nil~identityHash then do
        dummy = groups~defineData(gname, .JSUndefined~instance, 1, 1, 1)
      end
      else do
        capText = .JSText~mend(substr(str, cap["start"] + 1, cap["end"] - cap["start"]))
        dummy = groups~defineData(gname, .JSString~new(capText), 1, 1, 1)
      end
    end
  end
  return groups

/* d flag: [start, end] pairs for the whole match and each
   capture (undefined when a capture did not participate), with
   a groups object of pairs when the pattern has named groups.
   Offsets are byte offsets, like match index. */
::method makeIndices class unguarded
  use strict arg interp, match, str
  elems = .array~new
  elems~append(interp~makeArray(.array~of(.JSNumber~new(.JSText~toUnit(str, match["start"])), .JSNumber~new(.JSText~toUnit(str, match["end"])))))
  do cap over match["captures"]
    if cap~identityHash == .nil~identityHash then elems~append(.JSUndefined~instance)
    else elems~append(interp~makeArray(.array~of(.JSNumber~new(.JSText~toUnit(str, cap["start"])), .JSNumber~new(.JSText~toUnit(str, cap["end"])))))
  end
  indices = interp~makeArray(elems)
  if match["hasNamed"] then do
    groups = interp~makeObject(.JSNull~instance)
    names = match["groupNames"]
    do i = 1 to match["captures"]~items
      gname = names[i]
      if gname~identityHash \== .nil~identityHash then do
        cap = match["captures"][i]
        if cap~identityHash == .nil~identityHash then do
          dummy = groups~defineData(gname, .JSUndefined~instance, 1, 1, 1)
        end
        else do
          pair = interp~makeArray(.array~of(.JSNumber~new(.JSText~toUnit(str, cap["start"])), .JSNumber~new(.JSText~toUnit(str, cap["end"]))))
          dummy = groups~defineData(gname, pair, 1, 1, 1)
        end
      end
    end
    indices~defineHidden("groups", groups)
  end
  else indices~defineHidden("groups", .JSUndefined~instance)
  return indices

/* RegExp.escape: syntax characters and / get a backslash, a
   leading ASCII letter or digit and every other ASCII
   punctuation/space/control character get a hex escape, the
   named control escapes keep their names, and non-ASCII text
   (UTF-8 bytes in Rexxmas strings) passes through. */
::method regExpEscape class unguarded
  use strict arg interp, args
  v = .JSBuiltins~argAt(args, 1)
  if \v~isA(.JSString) then interp~throwTypeError("RegExp.escape argument must be a string")
  s = v~value
  out = ""
  do i = 1 to length(s)
    c = substr(s, i, 1)
    cp = c2d(c)
    select
      when cp >= 128 then out = out || c
      when datatype(c, "A") then do
        if i = 1 then out = out || "\x" || lower(right(d2x(cp), 2, "0"))
        else out = out || c
      end
      when datatype(c, "W") then do
        if i = 1 then out = out || "\x" || lower(right(d2x(cp), 2, "0"))
        else out = out || c
      end
      when pos(c, "^$\.*+?()[]{}|/") > 0 then out = out || "\" || c
      when cp = 9 then out = out || "\t"
      when cp = 10 then out = out || "\n"
      when cp = 11 then out = out || "\v"
      when cp = 12 then out = out || "\f"
      when cp = 13 then out = out || "\r"
      otherwise out = out || "\x" || lower(right(d2x(cp), 2, "0"))
    end
  end
  return .JSString~new(out)

/* exec semantics: global or sticky regexes start at lastIndex
   and update it (resetting to 0 on failure); others start at 0
   and leave lastIndex alone. Returns a match array or .nil. */
/* RegExp.$1 to $9, $&, $+, $` and $': of the last match */
::method lastFound class unguarded
  use strict arg interp, what
  empty = .JSString~new("")
  last = interp~lastMatch
  if \last~isA(.array) then return empty
  str = last[1]
  match = last[2]
  caps = match["captures"]
  select case what
    when "&" then part = substr(str, match["start"] + 1, match["end"] - match["start"])
    when "`" then part = left(str, match["start"])
    when "'" then part = substr(str, match["end"] + 1)
    when "_" then part = str
    otherwise do
      if what == "+" then what = caps~items
      if what < 1 | what > caps~items then return empty
      cap = caps[what]
      if cap~identityHash == .nil~identityHash then return empty
      part = substr(str, cap["start"] + 1, cap["end"] - cap["start"])
    end
  end
  return .JSString~new(.JSText~mend(part))
::method regExpExec class unguarded
  use strict arg interp, regexObj, str, onlyAsked = 0
  engine = .JSBuiltins~regExpEngine(interp, regexObj)
  whole = str
  str = engine~subject(str)
  useLastIndex = 0
  if engine~isGlobal then useLastIndex = 1
  if engine~isSticky then useLastIndex = 1
  start = 0
  if useLastIndex then do
    start = .JSBuiltins~wholeNumber((regexObj~jsGet("lastIndex")))
    if start < 0 then start = 0
    if start > .JSText~units(str) then do
      regexObj~jsSet("lastIndex", .JSNumber~new(0))
      return .nil
    end
    start = .JSText~toByte(str, start)
  end
  match = engine~searchFrom(str, start)
  if match~identityHash == .nil~identityHash then do
    if useLastIndex then regexObj~jsSet("lastIndex", .JSNumber~new(0))
    return .nil
  end
  if useLastIndex then regexObj~jsSet("lastIndex", .JSNumber~new(.JSText~toUnit(str, match["end"])))
  interp~lastMatch = .array~of(str, match)
  if onlyAsked then return match
  match["whole"] = whole
  return .JSBuiltins~makeMatchResult(interp, str, match)

/* Raw match directory from a start position, for String methods. */
::method regExpSearch class unguarded
  use strict arg interp, regexObj, str, start
  engine = .JSBuiltins~regExpEngine(interp, regexObj)
  str = engine~subject(str)
  match = engine~searchFrom(str, start)
  if match~identityHash \== .nil~identityHash then interp~lastMatch = .array~of(str, match)
  return match

::method expandReplacementFull class unguarded
  use arg interp, rep, matchText, captures, offset, str, named = .nil
  out = ""
  i = 1
  do while i <= length(rep)
    c = substr(rep, i, 1)
    if c = "$" then do
      n = substr(rep, i + 1, 1)
      select
        when n = "$" then do
          out = out || "$"
          i = i + 2
          iterate
        end
        when n = "&" then do
          out = out || matchText
          i = i + 2
          iterate
        end
        when n = "`" then do
          out = out || left(str, offset)
          i = i + 2
          iterate
        end
        when n = "'" then do
          out = out || substr(str, offset + length(matchText) + 1)
          i = i + 2
          iterate
        end
        when n = "<" then do
          if named~identityHash \== .nil~identityHash then do
            closeAt = pos(">", rep, i + 2)
            if closeAt > 0 then do
              gname = substr(rep, i + 2, closeAt - i - 2)
              if \named~hasIndex(gname) then do
                interp~throwError("SyntaxError", "Invalid capture group name in replacement: "gname)
              end
              capText = named[gname]
              if capText~identityHash \== .nil~identityHash then out = out || capText
              i = closeAt + 1
              iterate
            end
          end
        end
        when datatype(n, "W") then do
          if n \= "0" then do
            idx = n / 1
            used = 2
            n2 = substr(rep, i + 2, 1)
            if datatype(n2, "W") then do
              twoIdx = idx * 10 + n2
              if twoIdx <= captures~items then do
                idx = twoIdx
                used = 3
              end
            end
            if idx <= captures~items then do
              cap = captures[idx]
              if cap~identityHash \== .nil~identityHash then out = out || cap
              i = i + used
              iterate
            end
          end
        end
        otherwise nop
      end
    end
    out = out || c
    i = i + 1
  end
  return out

::method captureStrings class unguarded
  use strict arg str, match
  out = .array~new
  do cap over match["captures"]
    if cap~identityHash == .nil~identityHash then out~append(.nil)
    else out~append(.JSText~mend(substr(str, cap["start"] + 1, cap["end"] - cap["start"])))
  end
  return out

::method replacementText class unguarded
  use arg interp, replacement, matchText, captures, offset, str, match = .nil
  named = .nil
  if match~identityHash \== .nil~identityHash then do
    if match["hasNamed"] then do
      named = .directory~new
      names = match["groupNames"]
      do ci = 1 to captures~items
        gname = names[ci]
        if gname~identityHash \== .nil~identityHash then named[gname] = captures[ci]
      end
    end
  end
  if replacement~isA(.JSFunction) then do
    cbArgs = .array~of(.JSString~new(.JSText~mend(matchText)))
    do cap over captures
      if cap~identityHash == .nil~identityHash then cbArgs~append(.JSUndefined~instance)
      else cbArgs~append(.JSString~new(cap))
    end
    cbArgs~append(.JSNumber~new(.JSText~toUnit(str, offset)))
    if match~identityHash == .nil~identityHash then cbArgs~append(.JSString~new(str))
    else cbArgs~append(.JSString~new(match["whole"]))
    if named~identityHash \== .nil~identityHash then do
      cbArgs~append(.JSBuiltins~makeGroupsObject(interp, str, match))
    end
    return .JSConvert~toStringJS(interp~callFunction(replacement, .JSUndefined~instance, cbArgs))
  end
  return .JSBuiltins~expandReplacementFull(interp, .JSConvert~toStringJS(replacement), matchText, captures, offset, str, named)

/* These change what they are called on, also when that is a Proxy before an array (Vue, Alpine, MobX) or only
   looks like one: element by element, in the order of the standard, since the traps of a page see each step. */
::method changeArrayLike class private unguarded
  use strict arg name, interp, o, args
  numeric digits 17
  len = .JSBuiltins~lengthOf(o~jsGet("length"))
  if len >= 10000000 then interp~throwRangeError("Array-like object is too long")
  select case name
    when "splice" then do
      parse value .JSBuiltins~spliceEnds(len, args) with from gone
      n = max(0, args~items - 2)
      out = .array~new
      do k = from to from + gone - 1
        if .JSConvert~truthy(o~jsHas(k)) then out~append(o~jsGet(k))
        else out~append(.JSHole~instance)
      end
      if n < gone then do
        do k = from to len - gone - 1
          interp~securityLoopTick("arrayLike")
          .JSBuiltins~moveElement(o, k + gone, k + n)
        end
        do k = len - 1 to len - gone + n by -1
          o~jsDelete(k)
        end
      end
      else if n > gone then do k = len - gone - 1 to from by -1
        interp~securityLoopTick("arrayLike")
        .JSBuiltins~moveElement(o, k + gone, k + n)
      end
      do k = 1 to n
        o~jsSet(from + k - 1, .JSConvert~ensureValue(args[k + 2]))
      end
      o~jsSet("length", .JSNumber~new(len - gone + n))
      return interp~makeArray(out)
    end
    when "shift" then do
      if len = 0 then do
        o~jsSet("length", .JSNumber~new(0))
        return .JSUndefined~instance
      end
      first = o~jsGet("0")
      do k = 1 to len - 1
        interp~securityLoopTick("arrayLike")
        .JSBuiltins~moveElement(o, k, k - 1)
      end
      o~jsDelete(len - 1)
      o~jsSet("length", .JSNumber~new(len - 1))
      return first
    end
    when "unshift" then do
      n = args~items
      if n > 0 then do
        do k = len - 1 to 0 by -1
          interp~securityLoopTick("arrayLike")
          .JSBuiltins~moveElement(o, k, k + n)
        end
        do k = 1 to n
          o~jsSet(k - 1, .JSConvert~ensureValue(args[k]))
        end
      end
      o~jsSet("length", .JSNumber~new(len + n))
      return .JSNumber~new(len + n)
    end
    when "reverse" then do low = 0 to len % 2 - 1
      interp~securityLoopTick("arrayLike")
      high = len - 1 - low
      hasLow = .JSConvert~truthy(o~jsHas(low))
      if hasLow then a = o~jsGet(low)
      hasHigh = .JSConvert~truthy(o~jsHas(high))
      if hasHigh then b = o~jsGet(high)
      if hasHigh then o~jsSet(low, b)
      else if hasLow then o~jsDelete(low)
      if hasLow then o~jsSet(high, a)
      else if hasHigh then o~jsDelete(high)
    end
    when "sort" then do
      found = .array~new
      do k = 0 to len - 1
        interp~securityLoopTick("arrayLike")
        if .JSConvert~truthy(o~jsHas(k)) then found~append(o~jsGet(k))
      end
      sorted = .JSBuiltins~arrayMethod("Array.prototype.sort", interp, interp~makeArray(found), args)~getElems
      do k = 1 to sorted~items
        o~jsSet(k - 1, sorted[k])
      end
      do k = sorted~items to len - 1
        o~jsDelete(k)
      end
    end
    otherwise do                                   /* fill */
      from = 0
      to = len
      if args~items > 1 then from = .JSBuiltins~wholeNumber((args[2]))
      if args~items > 2 then if \args[3]~isA(.JSUndefined) then to = .JSBuiltins~wholeNumber((args[3]))
      if from < 0 then from = max(0, len + from)
      if to < 0 then to = len + to
      do k = from to min(len, to) - 1
        interp~securityLoopTick("arrayLike")
        o~jsSet(k, .JSBuiltins~argAt(args, 1))
      end
    end
  end
  return o
/* where splice begins, counted from 0, and how many it takes out */
::method spliceEnds class private unguarded
  use strict arg len, args
  if args~items = 0 then return 0 0
  from = .JSBuiltins~wholeNumber((args[1]))
  if from < 0 then from = max(0, len + from)
  from = min(from, len)
  if args~items = 1 then return from (len - from)
  return from max(0, min(len - from, .JSBuiltins~wholeNumber((args[2]))))
::method moveElement class private unguarded
  use strict arg o, from, to
  if .JSConvert~truthy(o~jsHas(from)) then o~jsSet(to, o~jsGet(from))
  else o~jsDelete(to)
::method arrayMethod class unguarded
  use strict arg id, interp, thisVal, args
  numeric digits 17
  name = substr(id, 17)
  if wordpos(name, "push pop") > 0 then if \thisVal~isA(.JSArray) then if thisVal~isObject then ,
    return .JSBuiltins~endOfArrayLike(name, interp, thisVal, args)
  if wordpos(name, "shift unshift reverse sort fill splice") > 0 then if \thisVal~isA(.JSArray) then if thisVal~isObject then ,
    return .JSBuiltins~changeArrayLike(name, interp, thisVal, args)
  if name == "concat" & \thisVal~isA(.JSArray) then do          /* an object that is no array is an element itself */
    if .JSBuiltins~isArrayBehind(thisVal) then arr = .JSBuiltins~arrayElems(interp, thisVal)
    else if thisVal~identityHash == interp~proto("Array")~identityHash then arr = interp~makeArray(.array~new)
    else arr = interp~makeArray(.array~of(.JSBuiltins~asObject(interp, thisVal)))
  end
  else arr = .JSBuiltins~arrayElems(interp, thisVal)
  elems = arr~getElems
  if wordpos(name, "push pop shift unshift reverse sort fill") > 0 then do
    if arr~isA(.JSArray) then do
      if arr~isFrozenObject then interp~throwTypeError("Cannot modify frozen array")
      if wordpos(name, "push unshift") > 0 then do
        if \arr~isExtensible then interp~throwTypeError("Cannot add property to non-extensible array")
      end
    end
  end
  select
    when name = "splice" then do
      if arr~isFrozenObject then interp~throwTypeError("Cannot modify frozen array")
      parse value .JSBuiltins~spliceEnds(elems~items, args) with from gone
      new = .array~new
      if from > 0 then new = elems~section(1, from)
      do k = 3 to args~items
        new~append(.JSConvert~ensureValue(args[k]))
      end
      if from + gone < elems~items then new~appendAll(elems~section(from + gone + 1))
      out = .array~new
      if gone > 0 then out = elems~section(from + 1, gone)
      arr~setElems(new)
      return interp~makeArray(out)
    end
    when name = "push" then do
      do a over args
        arr~jsPushRaw(a)
      end
      return .JSNumber~new(elems~items)
    end
    when name = "pop" then do
      if elems~items = 0 then return .JSUndefined~instance
      v = elems[elems~items]
      elems~delete(elems~items)
      if v~isA(.JSHole) then return .JSUndefined~instance
      return v
    end
    when name = "shift" then do
      if elems~items = 0 then return .JSUndefined~instance
      v = elems[1]
      elems~delete(1)
      if v~isA(.JSHole) then return .JSUndefined~instance
      return v
    end
    when name = "unshift" then do
      newElems = .array~new
      do a over args
        newElems~append(a)
      end
      do e over elems
        newElems~append(e)
      end
      arr~setElems(newElems)
      return .JSNumber~new(newElems~items)
    end
    when name = "values" then do
      items = .array~new
      do e over elems
        if e~isA(.JSHole) then items~append(.JSUndefined~instance)
        else items~append(e)
      end
      return .JSBuiltins~makeIterator(interp, items)
    end
    when name = "keys" then do
      items = .array~new
      do i = 0 to elems~items - 1
        items~append(.JSNumber~new(i))
      end
      return .JSBuiltins~makeIterator(interp, items)
    end
    when name = "entries" then do
      items = .array~new
      do i = 1 to elems~items
        e = elems[i]
        if e~isA(.JSHole) then e = .JSUndefined~instance
        items~append(interp~makeArray(.array~of(.JSNumber~new(i - 1), e)))
      end
      return .JSBuiltins~makeIterator(interp, items)
    end
    when name = "join" then do
      sep = ","
      if args~items >= 1 then do
        if \args[1]~isA(.JSUndefined) then sep = .JSConvert~toStringJS(args[1])
      end
      return .JSString~new(.JSConvert~arrayJoin(arr, sep))
    end
    when name = "toString" then do
      return .JSString~new(.JSConvert~arrayJoin(arr, ","))
    end
    when name = "indexOf" then do
      target = .JSBuiltins~argAt(args, 1)
      start = 0
      if args~items >= 2 then start = .JSBuiltins~wholeNumber((args[2]))
      if start < 0 then start = max(0, elems~items + start)
      do i = start + 1 to elems~items
        if elems[i]~isA(.JSHole) then iterate
        if .JSConvert~strictEqual(elems[i], target) then return .JSNumber~new(i - 1)
      end
      return .JSNumber~new(-1)
    end
    when name = "lastIndexOf" then do
      target = .JSBuiltins~argAt(args, 1)
      last = elems~items
      if args~items > 1 then do
        from = .JSBuiltins~wholeNumber((args[2]))
        if from < 0 then last = last + from + 1
        else last = min(last, from + 1)
      end
      do i = last to 1 by -1
        if elems[i]~isA(.JSHole) then iterate
        if .JSConvert~strictEqual(elems[i], target) then return .JSNumber~new(i - 1)
      end
      return .JSNumber~new(-1)
    end
    when name = "includes" then do
      target = .JSBuiltins~argAt(args, 1)
      do e over elems
        if e~isA(.JSHole) then e = .JSUndefined~instance
        if .JSConvert~strictEqual(e, target) then return .JSBoolean~true
        if e~isA(.JSNumber) then do
          if target~isA(.JSNumber) then do
            if e~value = "NaN" then do
              if target~value = "NaN" then return .JSBoolean~true
            end
          end
        end
      end
      return .JSBoolean~false
    end
    when name = "slice" then do
      len = elems~items
      start = 0
      finish = len
      if args~items >= 1 then do
        if \args[1]~isA(.JSUndefined) then start = .JSBuiltins~wholeNumber((args[1]))
      end
      if args~items >= 2 then do
        if \args[2]~isA(.JSUndefined) then finish = .JSBuiltins~wholeNumber((args[2]))
      end
      if start < 0 then start = max(0, len + start)
      if finish < 0 then finish = max(0, len + finish)
      if finish > len then finish = len
      out = .array~new
      do i = start + 1 to finish
        out~append(elems[i])
      end
      return interp~makeArray(out)
    end
    when name = "concat" then do
      out = .array~new
      total = elems~items
      do a over args
        if a~isA(.JSArray) then total = total + a~getElems~items
      end
      dummy = .JSArray~checkLength(total)
      long = total > 10000               /* then the time budget looks on */
      do e over elems
        if long then interp~securityLoopTick("concat")
        out~append(e)
      end
      do a over args
        if a~isA(.JSArray) then do
          do e over a~getElems
            if long then interp~securityLoopTick("concat")
            out~append(e)
          end
        end
        else do
          spread = 0
          if a~isObject then do
            asked = interp~memberGet(a, .JSSymbol~wellKnown("isConcatSpreadable"))
            if asked~isA(.JSUndefined) then spread = .JSBuiltins~isArrayBehind(a)
            else spread = .JSConvert~truthy(asked)
          end
          if spread then do e over .JSBuiltins~arrayElems(interp, a)~getElems
            if long then interp~securityLoopTick("concat")
            out~append(e)
          end
          else out~append(a)
        end
      end
      return interp~makeArray(out)
    end
    when name = "map" then do
      cb = .JSBuiltins~argAt(args, 1)
      thisArg = .JSBuiltins~argAt(args, 2)
      out = .array~new
      idx = 0
      do e over elems
        if e~isA(.JSHole) then out~append(.JSHole~instance)
        else out~append(.JSBuiltins~callCallback(interp, cb, thisArg, .array~of(e, .JSNumber~new(idx), arr)))
        idx = idx + 1
      end
      return interp~makeArray(out)
    end
    when name = "filter" then do
      cb = .JSBuiltins~argAt(args, 1)
      thisArg = .JSBuiltins~argAt(args, 2)
      out = .array~new
      idx = 0
      do e over elems
        if \e~isA(.JSHole) then do
          keep = .JSBuiltins~callCallback(interp, cb, thisArg, .array~of(e, .JSNumber~new(idx), arr))
          if .JSConvert~truthy(keep) then out~append(e)
        end
        idx = idx + 1
      end
      return interp~makeArray(out)
    end
    when name = "forEach" then do
      cb = .JSBuiltins~argAt(args, 1)
      thisArg = .JSBuiltins~argAt(args, 2)
      idx = 0
      do e over elems
        if \e~isA(.JSHole) then do
          .JSBuiltins~callCallback(interp, cb, thisArg, .array~of(e, .JSNumber~new(idx), arr))
        end
        idx = idx + 1
      end
      return .JSUndefined~instance
    end
    when name = "reduce" then do
      cb = .JSBuiltins~argAt(args, 1)
      idx = 0
      if args~items >= 2 then acc = args[2]
      else do
        acc = .nil
        do i = 1 to elems~items
          if \elems[i]~isA(.JSHole) then do
            acc = elems[i]
            idx = i
            leave
          end
        end
        if acc~identityHash == .nil~identityHash then do
          interp~throwTypeError("Reduce of empty array with no initial value")
        end
      end
      do i = idx + 1 to elems~items
        if elems[i]~isA(.JSHole) then iterate
        acc = .JSBuiltins~callCallback(interp, cb, .JSUndefined~instance, .array~of(acc, elems[i], .JSNumber~new(i - 1), arr))
      end
      return acc
    end
    when name = "find" then do
      cb = .JSBuiltins~argAt(args, 1)
      thisArg = .JSBuiltins~argAt(args, 2)
      idx = 0
      do e over elems
        if e~isA(.JSHole) then e = .JSUndefined~instance
        hit = .JSBuiltins~callCallback(interp, cb, thisArg, .array~of(e, .JSNumber~new(idx), arr))
        if .JSConvert~truthy(hit) then return e
        idx = idx + 1
      end
      return .JSUndefined~instance
    end
    when name = "findIndex" then do
      cb = .JSBuiltins~argAt(args, 1)
      thisArg = .JSBuiltins~argAt(args, 2)
      idx = 0
      do e over elems
        if e~isA(.JSHole) then e = .JSUndefined~instance
        hit = .JSBuiltins~callCallback(interp, cb, thisArg, .array~of(e, .JSNumber~new(idx), arr))
        if .JSConvert~truthy(hit) then return .JSNumber~new(idx)
        idx = idx + 1
      end
      return .JSNumber~new(-1)
    end
    when name = "some" then do
      cb = .JSBuiltins~argAt(args, 1)
      thisArg = .JSBuiltins~argAt(args, 2)
      idx = 0
      do e over elems
        if \e~isA(.JSHole) then do
          hit = .JSBuiltins~callCallback(interp, cb, thisArg, .array~of(e, .JSNumber~new(idx), arr))
          if .JSConvert~truthy(hit) then return .JSBoolean~true
        end
        idx = idx + 1
      end
      return .JSBoolean~false
    end
    when name = "every" then do
      cb = .JSBuiltins~argAt(args, 1)
      thisArg = .JSBuiltins~argAt(args, 2)
      idx = 0
      do e over elems
        if \e~isA(.JSHole) then do
          hit = .JSBuiltins~callCallback(interp, cb, thisArg, .array~of(e, .JSNumber~new(idx), arr))
          if \.JSConvert~truthy(hit) then return .JSBoolean~false
        end
        idx = idx + 1
      end
      return .JSBoolean~true
    end
    when name = "reverse" then do
      out = .array~new
      do i = elems~items to 1 by -1
        out~append(elems[i])
      end
      arr~setElems(out)
      return arr
    end
    when name = "sort" then do
      cmp = .JSBuiltins~argAt(args, 1)
      sorted = .JSBuiltins~sortElems(interp, elems, cmp)
      arr~setElems(sorted)
      return arr
    end
    when name = "fill" then do
      v = .JSBuiltins~argAt(args, 1)
      len = elems~items
      start = 0
      finish = len
      if args~items >= 2 then start = .JSBuiltins~wholeNumber((args[2]))
      if args~items >= 3 then finish = .JSBuiltins~wholeNumber((args[3]))
      if start < 0 then start = max(0, len + start)
      if finish < 0 then finish = max(0, len + finish)
      if finish > len then finish = len
      do i = start + 1 to finish
        elems[i] = v
      end
      return arr
    end
    when name = "flat" then do
      depth = 1
      if args~items >= 1 then do
        if \args[1]~isA(.JSUndefined) then depth = .JSBuiltins~wholeNumber((args[1]))
      end
      out = .array~new
      .JSBuiltins~flattenInto(elems, depth, out)
      return interp~makeArray(out)
    end
    when name = "at" then do
      idx = .JSBuiltins~wholeNumber((.JSBuiltins~argAt(args, 1)))
      if idx < 0 then idx = elems~items + idx
      if idx < 0 then return .JSUndefined~instance
      if idx >= elems~items then return .JSUndefined~instance
      if elems[idx + 1]~isA(.JSHole) then return .JSUndefined~instance
      return elems[idx + 1]
    end
    otherwise do
      raised = .array~of("Rexxmas: unknown Array method "name)
      raise syntax 93.900 additional (raised)
    end
  end

::method flattenInto class unguarded
  use strict arg elems, depth, out
  do e over elems
    if e~isA(.JSHole) then iterate
    if depth > 0 then do
      if e~isA(.JSArray) then do
        .JSBuiltins~flattenInto(e~getElems, depth - 1, out)
        iterate
      end
    end
    out~append(e)
  end
  return out

::method sortElems class unguarded
  use strict arg interp, elems, cmp
  numeric digits 17
  out = .array~new
  undefCount = 0
  holeCount = 0
  do e over elems
    if e~isA(.JSHole) then holeCount = holeCount + 1
    else if e~isA(.JSUndefined) then undefCount = undefCount + 1
    else out~append(e)
  end
  /* Stable merge sort over an index permutation. Default
     ordering precomputes each element's string key once instead
     of reconverting on every comparison. */
  indices = .array~new
  do i = 1 to out~items
    indices~append(i)
  end
  keys = .nil
  if \cmp~isA(.JSFunction) then do
    keys = .array~new
    do e over out
      keys~append(.JSConvert~toStringJS(e))
    end
  end
  indices = .JSBuiltins~sortIndicesMerge(interp, out, keys, indices, cmp)
  sorted = .array~new
  do i over indices
    sorted~append(out[i])
  end
  do undefCount
    sorted~append(.JSUndefined~instance)
  end
  do holeCount
    sorted~append(.JSHole~instance)
  end
  return sorted

::method sortIndicesMerge class unguarded
  use strict arg interp, values, keys, indices, cmp
  if indices~items <= 1 then return indices
  half = indices~items % 2
  leftPart = indices~section(1, half)
  rightPart = indices~section(half + 1, indices~items - half)
  leftPart = .JSBuiltins~sortIndicesMerge(interp, values, keys, leftPart, cmp)
  rightPart = .JSBuiltins~sortIndicesMerge(interp, values, keys, rightPart, cmp)
  out = .array~new
  li = 1
  ri = 1
  do while li <= leftPart~items
    if ri > rightPart~items then leave
    if keys~identityHash \== .nil~identityHash then do
      c = .JSConvert~stringCompare(keys[leftPart[li]], keys[rightPart[ri]])
    end
    else do
      c = .JSBuiltins~compareForSort(interp, values[leftPart[li]], values[rightPart[ri]], cmp)
    end
    if c <= 0 then do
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

::method compareForSort class unguarded
  use strict arg interp, a, b, cmp
  numeric digits 17
  if cmp~isA(.JSFunction) then do
    out = interp~callFunction(cmp, .JSUndefined~instance, .array~of(a, b))
    n = .JSConvert~toNumber(out)
    if n = "NaN" then return 0
    if n < 0 then return -1
    if n > 0 then return 1
    return 0
  end
  if a~isA(.JSUndefined) then do
    if b~isA(.JSUndefined) then return 0
    return 1
  end
  if b~isA(.JSUndefined) then return -1
  return .JSConvert~stringCompare(.JSConvert~toStringJS(a), .JSConvert~toStringJS(b))

/* the methods that count, for text that is not all ASCII; .nil: the plain way is right */
::method textByUnits class private unguarded
  use strict arg name, interp, s, map, args
  len = map~units
  select
    when wordpos(name, "charAt at charCodeAt") > 0 then do
      idx = .JSBuiltins~wholeNumber(.JSBuiltins~argAt(args, 1))
      if name == "at" & idx < 0 then idx = len + idx
      if idx < 0 | idx >= len then do
        if name == "charAt" then return .JSString~new("")
        if name == "at" then return .JSUndefined~instance
        return .JSNumber~new("NaN")
      end
      if name == "charCodeAt" then return .JSNumber~new(map~codeAt(idx))
      return .JSString~new(map~part(idx, idx + 1))
    end
    when wordpos(name, "slice substr substring") > 0 then do
      a = 0
      b = len
      if args~items >= 1 then if \args[1]~isA(.JSUndefined) then a = .JSBuiltins~wholeNumber(args[1])
      if args~items >= 2 then if \args[2]~isA(.JSUndefined) then b = .JSBuiltins~wholeNumber(args[2])
      select
        when name == "substring" then do
          a = min(max(a, 0), len)
          b = min(max(b, 0), len)
          if a > b then parse value a b with b a
        end
        when name == "slice" then do
          if a < 0 then a = max(0, len + a)
          if b < 0 then b = max(0, len + b)
        end
        otherwise do
          if a < 0 then a = max(0, len + a)
          if args~items >= 2 then if \args[2]~isA(.JSUndefined) then b = min(len, a + b)
        end
      end
      return .JSString~new(map~part(a, b))
    end
    when wordpos(name, "indexOf includes startsWith") > 0 then do
      needle = .JSBuiltins~strArg(args, 1)
      from = 0
      if args~items >= 2 then from = min(max(.JSBuiltins~wholeNumber(args[2]), 0), len)
      if needle == "" then if name == "indexOf" then return .JSNumber~new(from); else return .JSBoolean~true
      at = map~byteAt(from)
      if name == "startsWith" then return .JSConvert~bool(substr(s, at + 1, length(needle)) == needle)
      p = pos(needle, s, at + 1)
      if name == "includes" then return .JSConvert~bool(p > 0)
      if p = 0 then return .JSNumber~new(-1)
      return .JSNumber~new(map~unitAt(p - 1))
    end
    when name == "lastIndexOf" then do
      needle = .JSBuiltins~strArg(args, 1)
      from = .JSBuiltins~lastFrom(args, len)
      if needle == "" then return .JSNumber~new(from)
      p = lastpos(needle, s, min(length(s), map~byteAt(from) + length(needle)))
      if p = 0 then return .JSNumber~new(-1)
      return .JSNumber~new(map~unitAt(p - 1))
    end
    when name == "endsWith" then do
      needle = .JSBuiltins~strArg(args, 1)
      to = len
      if args~items >= 2 then if \args[2]~isA(.JSUndefined) then to = min(max(.JSBuiltins~wholeNumber(args[2]), 0), len)
      whole = left(s, map~byteAt(to))
      return .JSConvert~bool(length(whole) >= length(needle) & right(whole, length(needle)) == needle)
    end
    when name == "split" then do
      sep = .JSBuiltins~argAt(args, 1)
      if \sep~isA(.JSString) then return .nil
      if sep~value \== "" then return .nil
      most = len
      if args~items >= 2 then if \args[2]~isA(.JSUndefined) then most = min(len, .JSBuiltins~wholeNumber(args[2]))
      out = .array~new
      do i = 0 to most - 1
        out~append(.JSString~new(map~part(i, i + 1)))
      end
      return interp~makeArray(out)
    end
    otherwise do                               /* padStart, padEnd */
      target = .JSBuiltins~wholeNumber(.JSBuiltins~argAt(args, 1))
      pad = " "
      if args~items >= 2 then if \args[2]~isA(.JSUndefined) then pad = .JSConvert~toStringJS(args[2])
      if len >= target | pad == "" then return .JSString~new(s)
      need = target - len
      fill = .JSText~part(copies(pad, need % .JSText~units(pad) + 1), 0, need)
      if name == "padStart" then return .JSString~new(.JSText~join(fill, s))
      return .JSString~new(s || fill)
    end
  end
/* where lastIndexOf begins to look: its second argument, or the end */
::method lastFrom class private unguarded
  use strict arg args, len
  if args~items < 2 then return len
  n = .JSConvert~toNumber(args[2])
  if n == "NaN" | n == "Infinity" then return len
  if n == "-Infinity" then return 0
  return min(max(trunc(n), 0), len)
::method stringMethod class unguarded
  use strict arg id, interp, thisVal, args
  numeric digits 17
  name = substr(id, 18)
  s = .JSBuiltins~thisString(interp, thisVal)
  if thisVal~isA(.JSString) then map = thisVal~map
  else map = .JSText~mapOf(s)
  if map~identityHash \== .nil~identityHash then do       /* not all ASCII: units are not bytes */
    if wordpos(name, "charAt at charCodeAt indexOf lastIndexOf includes startsWith endsWith slice substr substring split padStart padEnd") > 0 then do
      out = .JSBuiltins~textByUnits(name, interp, s, map, args)
      if out~identityHash \== .nil~identityHash then return out
    end
  end
  select
    when name = "iterator" then do
      items = .array~new
      do i = 1 to length(s)
        items~append(.JSString~new(substr(s, i, 1)))
      end
      return .JSBuiltins~makeIterator(interp, items)
    end
    when name = "toString" then return .JSString~new(s)
    when name = "valueOf" then return .JSString~new(s)
    when name = "charAt" then do
      idx = .JSBuiltins~wholeNumber((.JSBuiltins~argAt(args, 1)))
      if idx < 0 then return .JSString~new("")
      if idx >= length(s) then return .JSString~new("")
      return .JSString~new(substr(s, idx + 1, 1))
    end
    when name = "at" then do
      idx = .JSBuiltins~wholeNumber((.JSBuiltins~argAt(args, 1)))
      if idx < 0 then idx = length(s) + idx
      if idx < 0 then return .JSUndefined~instance
      if idx >= length(s) then return .JSUndefined~instance
      return .JSString~new(substr(s, idx + 1, 1))
    end
    when name = "charCodeAt" then do
      idx = .JSBuiltins~wholeNumber((.JSBuiltins~argAt(args, 1)))
      if idx < 0 then return .JSNumber~new("NaN")
      if idx >= length(s) then return .JSNumber~new("NaN")
      return .JSNumber~new(c2d(substr(s, idx + 1, 1)))
    end
    when name = "indexOf" then do
      needle = .JSBuiltins~strArg(args, 1)
      start = 0
      if args~items >= 2 then start = max(0, .JSBuiltins~wholeNumber((args[2])))
      if needle == "" then return .JSNumber~new(min(max(start, 0), length(s)))
      p = pos(needle, s, start + 1)
      return .JSNumber~new(p - 1)
    end
    when name = "lastIndexOf" then do
      needle = .JSBuiltins~strArg(args, 1)
      from = .JSBuiltins~lastFrom(args, length(s))
      if needle == "" then return .JSNumber~new(from)
      p = lastpos(needle, s, min(length(s), from + length(needle)))
      return .JSNumber~new(p - 1)
    end
    when name = "includes" then do
      needle = .JSBuiltins~strArg(args, 1)
      start = 0
      if args~items >= 2 then start = max(0, .JSBuiltins~wholeNumber((args[2])))
      if needle == "" then return .JSBoolean~true
      return .JSConvert~bool(pos(needle, s, start + 1) > 0)
    end
    when name = "startsWith" then do
      needle = .JSBuiltins~strArg(args, 1)
      start = 0
      if args~items >= 2 then start = max(0, .JSBuiltins~wholeNumber((args[2])))
      return .JSConvert~bool(substr(s, start + 1, length(needle)) == needle)
    end
    when name = "endsWith" then do
      needle = .JSBuiltins~strArg(args, 1)
      finish = length(s)
      if args~items >= 2 then do
        if \args[2]~isA(.JSUndefined) then finish = .JSBuiltins~wholeNumber((args[2]))
      end
      start = finish - length(needle) + 1
      if start < 1 then return .JSBoolean~false
      return .JSConvert~bool(substr(s, start, length(needle)) == needle)
    end
    when name = "slice" then do
      len = length(s)
      start = 0
      finish = len
      if args~items >= 1 then do
        if \args[1]~isA(.JSUndefined) then start = .JSBuiltins~wholeNumber((args[1]))
      end
      if args~items >= 2 then do
        if \args[2]~isA(.JSUndefined) then finish = .JSBuiltins~wholeNumber((args[2]))
      end
      if start < 0 then start = max(0, len + start)
      if finish < 0 then finish = max(0, len + finish)
      if finish > len then finish = len
      if finish <= start then return .JSString~new("")
      return .JSString~new(substr(s, start + 1, finish - start))
    end
    when name = "substr" then do
      len = length(s)
      start = 0
      if args~items >= 1 then if \args[1]~isA(.JSUndefined) then start = .JSBuiltins~wholeNumber(args[1])
      if start < 0 then start = max(0, len + start)
      many = len - start
      if args~items >= 2 then if \args[2]~isA(.JSUndefined) then many = min(many, .JSBuiltins~wholeNumber(args[2]))
      if many <= 0 then return .JSString~new("")
      return .JSString~new(substr(s, start + 1, many))
    end
    when name = "substring" then do
      len = length(s)
      start = 0
      finish = len
      if args~items >= 1 then do
        if \args[1]~isA(.JSUndefined) then start = .JSBuiltins~wholeNumber((args[1]))
      end
      if args~items >= 2 then do
        if \args[2]~isA(.JSUndefined) then finish = .JSBuiltins~wholeNumber((args[2]))
      end
      start = min(max(start, 0), len)
      finish = min(max(finish, 0), len)
      if start > finish then do
        tmp = start
        start = finish
        finish = tmp
      end
      return .JSString~new(substr(s, start + 1, finish - start))
    end
    when name = "split" then do
      sep = .JSBuiltins~argAt(args, 1)
      if .JSBuiltins~isRegExp(sep) then do
        limit = -1
        if args~items >= 2 then do
          if \args[2]~isA(.JSUndefined) then limit = .JSBuiltins~wholeNumber((args[2]))
        end
        return .JSBuiltins~splitByRegExp(interp, s, sep, limit)
      end
      limit = -1
      if args~items >= 2 then do
        if \args[2]~isA(.JSUndefined) then limit = .JSBuiltins~wholeNumber((args[2]))
      end
      out = .array~new
      if sep~isA(.JSUndefined) then do
        out~append(.JSString~new(s))
        return interp~makeArray(out)
      end
      sepStr = .JSConvert~toStringJS(sep)
      if sepStr == "" then do
        do i = 1 to length(s)
          if limit >= 0 then do
            if out~items >= limit then leave
          end
          out~append(.JSString~new(substr(s, i, 1)))
        end
        return interp~makeArray(out)
      end
      rest = s
      do forever
        if limit >= 0 then do
          if out~items >= limit then leave
        end
        p = pos(sepStr, rest)
        if p = 0 then do
          out~append(.JSString~new(rest))
          leave
        end
        out~append(.JSString~new(left(rest, p - 1)))
        rest = substr(rest, p + length(sepStr))
      end
      return interp~makeArray(out)
    end
    when name = "toUpperCase" then return .JSString~new(.JSLetters~upper(s))
    when name = "toLowerCase" then return .JSString~new(.JSLetters~lower(s))
    when name = "toLocaleUpperCase" | name = "toLocaleLowerCase" then do
      place = .JSBuiltins~argAt(args, 1)
      if place~isA(.JSArray) then place = place~jsGet(0)
      if place~isA(.JSUndefined) then place = ""
      else place = .JSConvert~toStringJS(place)
      if name = "toLocaleUpperCase" then return .JSString~new(.JSLetters~upper(s, place))
      return .JSString~new(.JSLetters~lower(s, place))
    end
    when name = "normalize" then do
      form = "NFC"
      if \.JSBuiltins~argAt(args, 1)~isA(.JSUndefined) then form = .JSConvert~toStringJS(args[1])
      if wordpos(form, "NFC NFD NFKC NFKD") = 0 then interp~throwRangeError("The normalization form should be one of NFC, NFD, NFKC, NFKD.")
      return .JSString~new(.JSLetters~normalize(s, form))
    end
    when name = "trim" then return .JSString~new(.JSText~trim(s, "B"))
    when name = "trimStart" then return .JSString~new(.JSText~trim(s, "L"))
    when name = "trimEnd" then return .JSString~new(.JSText~trim(s, "T"))
    when name = "repeat" then do
      n = .JSBuiltins~wholeNumber((.JSBuiltins~argAt(args, 1)))
      if n < 0 then interp~throwError("RangeError", "Invalid count value")
      if n * length(s) > 268435456 then interp~throwError("RangeError", "Invalid string length")
      return .JSString~new(copies(s, n))
    end
    when name = "replace" then do
      replacement = .JSBuiltins~argAt(args, 2)
      if .JSBuiltins~isRegExp(.JSBuiltins~argAt(args, 1)) then do
        return .JSString~new(.JSBuiltins~replaceByRegExp(interp, s, .JSBuiltins~argAt(args, 1), replacement))
      end
      needle = .JSBuiltins~strArg(args, 1)
      p = pos(needle, s)
      if p = 0 then return .JSString~new(s)
      rep = .JSBuiltins~replacementText(interp, replacement, needle, .array~new, p - 1, s)
      return .JSString~new(.JSText~mend(left(s, p - 1) || rep || substr(s, p + length(needle))))
    end
    when name = "replaceAll" then do
      replacement = .JSBuiltins~argAt(args, 2)
      if .JSBuiltins~isRegExp(.JSBuiltins~argAt(args, 1)) then do
        rx = .JSBuiltins~argAt(args, 1)
        if \.JSBuiltins~regExpEngine(interp, rx)~isGlobal then do
          interp~throwTypeError("String.prototype.replaceAll called with a non-global RegExp argument")
        end
        return .JSString~new(.JSBuiltins~replaceByRegExp(interp, s, rx, replacement))
      end
      needle = .JSBuiltins~strArg(args, 1)
      if needle == "" then do
        out = ""
        do i = 0 to length(s)
          rep = .JSBuiltins~replacementText(interp, replacement, "", .array~new, i, s)
          out = out || rep
          if i < length(s) then out = out || substr(s, i + 1, 1)
        end
        return .JSString~new(.JSText~mend(out))
      end
      out = ""
      rest = s
      base = 0
      do forever
        p = pos(needle, rest)
        if p = 0 then do
          out = out || rest
          leave
        end
        rep = .JSBuiltins~replacementText(interp, replacement, needle, .array~new, base + p - 1, s)
        out = out || left(rest, p - 1) || rep
        base = base + p - 1 + length(needle)
        rest = substr(rest, p + length(needle))
      end
      return .JSString~new(.JSText~mend(out))
    end
    when name = "match" then do
      rx = .JSBuiltins~toRegExp(interp, .JSBuiltins~argAt(args, 1))
      engine = .JSBuiltins~regExpEngine(interp, rx)
      if \engine~isGlobal then do
        out = .JSBuiltins~regExpExec(interp, rx, s)
        if out~identityHash == .nil~identityHash then return .JSNull~instance
        return out
      end
      rx~jsSet("lastIndex", .JSNumber~new(0))
      s = engine~subject(s)
      elems = .array~new
      posn = 0
      do while posn <= length(s)
        match = engine~searchFrom(s, posn)
        if match~identityHash == .nil~identityHash then leave
        interp~lastMatch = .array~of(s, match)
        elems~append(.JSString~new(.JSText~mend(substr(s, match["start"] + 1, match["end"] - match["start"]))))
        if match["end"] = match["start"] then posn = engine~advanceIndex(s, match["end"])
        else posn = match["end"]
      end
      rx~jsSet("lastIndex", .JSNumber~new(0))
      if elems~items = 0 then return .JSNull~instance
      return interp~makeArray(elems)
    end
    when name = "matchAll" then do
      arg = .JSBuiltins~argAt(args, 1)
      start = 0
      if .JSBuiltins~isRegExp(arg) then do
        rx = arg
        engine = .JSBuiltins~regExpEngine(interp, rx)
        if \engine~isGlobal then do
          interp~throwTypeError("String.prototype.matchAll called with a non-global RegExp argument")
        end
        start = .JSText~toByte(s, max(0, .JSBuiltins~wholeNumber((rx~jsGet("lastIndex")))))
      end
      else do
        if arg~isA(.JSUndefined) then rx = interp~makeRegExp("", "g")
        else rx = .JSBuiltins~makeRegExpChecked(interp, .JSConvert~toStringJS(arg), "g")
        engine = .JSBuiltins~regExpEngine(interp, rx)
      end
      /* The spec clones the regex and iterates lazily; Rexxmas
         collects the matches eagerly from the original
         lastIndex and leaves the original regex untouched. */
      elems = .array~new
      start = .JSText~toUnit(s, start)
      whole = s
      s = engine~subject(s)
      start = .JSText~toByte(s, start)
      posn = start
      do while posn <= length(s)
        match = engine~searchFrom(s, posn)
        if match~identityHash == .nil~identityHash then leave
        interp~lastMatch = .array~of(s, match)
        match["whole"] = whole
        elems~append(.JSBuiltins~makeMatchResult(interp, s, match))
        if match["end"] = match["start"] then posn = engine~advanceIndex(s, match["end"])
        else posn = match["end"]
      end
      return .JSBuiltins~makeIterator(interp, elems)
    end
    when name = "search" then do
      rx = .JSBuiltins~toRegExp(interp, .JSBuiltins~argAt(args, 1))
      s = .JSBuiltins~regExpEngine(interp, rx)~subject(s)
      match = .JSBuiltins~regExpSearch(interp, rx, s, 0)
      if match~identityHash == .nil~identityHash then return .JSNumber~new(-1)
      return .JSNumber~new(.JSText~toUnit(s, match["start"]))
    end
    when name = "padStart" then do
      target = .JSBuiltins~wholeNumber((.JSBuiltins~argAt(args, 1)))
      pad = " "
      if args~items >= 2 then do
        if \args[2]~isA(.JSUndefined) then pad = .JSConvert~toStringJS(args[2])
      end
      if length(s) >= target then return .JSString~new(s)
      if pad == "" then return .JSString~new(s)
      needed = target - length(s)
      filler = copies(pad, needed % length(pad) + 1)
      return .JSString~new(left(filler, needed) || s)
    end
    when name = "padEnd" then do
      target = .JSBuiltins~wholeNumber((.JSBuiltins~argAt(args, 1)))
      pad = " "
      if args~items >= 2 then do
        if \args[2]~isA(.JSUndefined) then pad = .JSConvert~toStringJS(args[2])
      end
      if length(s) >= target then return .JSString~new(s)
      if pad == "" then return .JSString~new(s)
      needed = target - length(s)
      filler = copies(pad, needed % length(pad) + 1)
      return .JSString~new(s || left(filler, needed))
    end
    when name = "concat" then do
      out = s
      do a over args
        out = .JSText~join(out, .JSConvert~toStringJS(a))
      end
      return .JSString~new(out)
    end
    otherwise do
      raised = .array~of("Rexxmas: unknown String method "name)
      raise syntax 93.900 additional (raised)
    end
  end

::method replaceByRegExp class unguarded
  use strict arg interp, s, rx, replacement
  engine = .JSBuiltins~regExpEngine(interp, rx)
  whole = s
  s = engine~subject(s)
  if engine~isGlobal then rx~jsSet("lastIndex", .JSNumber~new(0))
  out = ""
  lastEnd = 0
  posn = 0
  if \engine~isGlobal then do
    if engine~isSticky then do
      posn = .JSText~toByte(s, max(0, .JSBuiltins~wholeNumber((rx~jsGet("lastIndex")))))
      lastEnd = posn
      out = left(s, lastEnd)
    end
  end
  found = 0
  do while posn <= length(s)
    match = engine~searchFrom(s, posn)
    if match~identityHash == .nil~identityHash then leave
    interp~lastMatch = .array~of(s, match)
    found = 1
    matchText = substr(s, match["start"] + 1, match["end"] - match["start"])
    captures = .JSBuiltins~captureStrings(s, match)
    match["whole"] = whole
    rep = .JSBuiltins~replacementText(interp, replacement, matchText, captures, match["start"], s, match)
    out = out || substr(s, lastEnd + 1, match["start"] - lastEnd) || rep
    lastEnd = match["end"]
    if \engine~isGlobal then leave
    if match["end"] = match["start"] then posn = engine~advanceIndex(s, match["end"])
    else posn = match["end"]
  end
  out = out || substr(s, lastEnd + 1)
  if engine~isGlobal then rx~jsSet("lastIndex", .JSNumber~new(0))
  else if engine~isSticky then do
    if found then rx~jsSet("lastIndex", .JSNumber~new(.JSText~toUnit(s, lastEnd)))
    else rx~jsSet("lastIndex", .JSNumber~new(0))
  end
  if pos("ed"x, out) > 0 then out = .JSText~mend(out)
  return out

::method splitByRegExp class unguarded
  use strict arg interp, s, rx, limit
  engine = .JSBuiltins~regExpEngine(interp, rx)
  elems = .array~new
  if limit = 0 then return interp~makeArray(elems)
  s = engine~subject(s)
  len = length(s)
  if len = 0 then do
    match = engine~searchFrom(s, 0, 1)
    if match~identityHash \== .nil~identityHash then return interp~makeArray(elems)
    elems~append(.JSString~new(""))
    return interp~makeArray(elems)
  end
  p = 0
  q = 0
  do while q < len
    match = engine~searchFrom(s, q, 1)
    if match~identityHash == .nil~identityHash then leave
    if match["start"] \= q then do
      q = match["start"]
      iterate
    end
    if match["end"] = p then do
      q = engine~advanceIndex(s, q)
      iterate
    end
    elems~append(.JSString~new(.JSText~mend(substr(s, p + 1, q - p))))
    if limit > 0 then do
      if elems~items >= limit then return interp~makeArray(elems)
    end
    do cap over .JSBuiltins~captureStrings(s, match)
      if cap~identityHash == .nil~identityHash then elems~append(.JSUndefined~instance)
      else elems~append(.JSString~new(cap))
      if limit > 0 then do
        if elems~items >= limit then return interp~makeArray(elems)
      end
    end
    p = match["end"]
    q = p
  end
  elems~append(.JSString~new(.JSText~mend(substr(s, p + 1))))
  return interp~makeArray(elems)

::method expandReplacement class unguarded
  use strict arg rep, needle
  out = ""
  i = 1
  do while i <= length(rep)
    c = substr(rep, i, 1)
    if c = "$" then do
      n = substr(rep, i + 1, 1)
      if n = "$" then do
        out = out || "$"
        i = i + 2
        iterate
      end
      if n = "&" then do
        out = out || needle
        i = i + 2
        iterate
      end
    end
    out = out || c
    i = i + 1
  end
  return out

::method mathMethod class unguarded
  use strict arg id, interp, args
  numeric digits 17
  name = substr(id, 6)
  select
    when name = "random" then do
      return .JSNumber~new(random(0, 999999999) / 1000000000)
    end
    when name = "max" then do
      best = "-Infinity"
      do a over args
        n = .JSConvert~toNumber(a)
        if n = "NaN" then return .JSNumber~new("NaN")
        if best = "-Infinity" then best = n
        else if n = "Infinity" then best = n
        else if best \= "Infinity" then do
          if n > best then best = n
          else if n = 0 then do
            if best = 0 then do
              if n \== "-0" then best = n
            end
          end
        end
      end
      return .JSNumber~new(best)
    end
    when name = "min" then do
      best = "Infinity"
      do a over args
        n = .JSConvert~toNumber(a)
        if n = "NaN" then return .JSNumber~new("NaN")
        if best = "Infinity" then best = n
        else if n = "-Infinity" then best = n
        else if best \= "-Infinity" then do
          if n < best then best = n
          else if n == "-0" then do
            if best = 0 then best = n
          end
        end
      end
      return .JSNumber~new(best)
    end
    when name = "pow" then do
      x = .JSBuiltins~numArg(args, 1)
      y = .JSBuiltins~numArg(args, 2)
      if x = "NaN" then return .JSNumber~new("NaN")
      if y = "NaN" then return .JSNumber~new("NaN")
      return .JSNumber~new(.JSConvert~pow(x, y))
    end
    when name = "hypot" then do
      sum = 0
      do a over args
        n = .JSConvert~toNumber(a)
        if n = "NaN" then return .JSNumber~new("NaN")
        if n = "Infinity" then return .JSNumber~new("Infinity")
        if n = "-Infinity" then return .JSNumber~new("Infinity")
        sum = sum + n * n
      end
      return .JSNumber~new(.JSConvert~sqrt(sum))
    end
    when name = "atan2" then do
      y = .JSBuiltins~numArg(args, 1)
      x = .JSBuiltins~numArg(args, 2)
      if y = "NaN" then return .JSNumber~new("NaN")
      if x = "NaN" then return .JSNumber~new("NaN")
      pi = 3.141592653589793
      if x > 0 then return .JSNumber~new(.JSBuiltins~fineAngle(y, x, 0))
      if x < 0 then do
        if y >= 0 then return .JSNumber~new(.JSBuiltins~fineAngle(y, x, 1))
        return .JSNumber~new(.JSBuiltins~fineAngle(y, x, -1))
      end
      if y > 0 then return .JSNumber~new(pi / 2)
      if y < 0 then return .JSNumber~new(-pi / 2)
      return .JSNumber~new(0)
    end
    otherwise do
      x = .JSBuiltins~numArg(args, 1)
      if x = "NaN" then return .JSNumber~new("NaN")
      select
        when name = "floor" then do
          if x = "Infinity" then return .JSNumber~new(x)
          if x = "-Infinity" then return .JSNumber~new(x)
          f = trunc(x)
          if x < 0 then do
            if f \= x then f = f - 1
          end
          return .JSNumber~new(f)
        end
        when name = "ceil" then do
          if x = "Infinity" then return .JSNumber~new(x)
          if x = "-Infinity" then return .JSNumber~new(x)
          f = trunc(x)
          if x > 0 then do
            if f \= x then f = f + 1
          end
          if f = 0 then do
            if .JSConvert~signForZero(x) < 0 then return .JSNumber~new("-0")
          end
          return .JSNumber~new(f)
        end
        when name = "round" then do
          if x = "Infinity" then return .JSNumber~new(x)
          if x = "-Infinity" then return .JSNumber~new(x)
          f = trunc(x + 0.5)                       /* the nearest whole number; of two the greater one */
          if x < -0.5 then if f \= x + 0.5 then f = f - 1
          if f = 0 then do
            if .JSConvert~signForZero(x) < 0 then return .JSNumber~new("-0")
          end
          return .JSNumber~new(f)
        end
        when name = "trunc" then do
          if x = "Infinity" then return .JSNumber~new(x)
          if x = "-Infinity" then return .JSNumber~new(x)
          f = trunc(x)
          if f = 0 then do
            if .JSConvert~signForZero(x) < 0 then return .JSNumber~new("-0")
          end
          return .JSNumber~new(f)
        end
        when name = "abs" then do
          if x = "-Infinity" then return .JSNumber~new("Infinity")
          if x = "Infinity" then return .JSNumber~new(x)
          return .JSNumber~new(abs(x))
        end
        when name = "sign" then do
          if x = 0 then return .JSNumber~new(x)
          if x = "Infinity" then return .JSNumber~new(1)
          if x = "-Infinity" then return .JSNumber~new(-1)
          if x > 0 then return .JSNumber~new(1)
          return .JSNumber~new(-1)
        end
        when name = "sqrt" then return .JSNumber~new(.JSConvert~sqrt(x))
        when name = "cbrt" then do
          if x = "Infinity" then return .JSNumber~new(x)
          if x = "-Infinity" then return .JSNumber~new(x)
          if x = 0 then return .JSNumber~new(x)
          if x > 0 then return .JSNumber~new(.JSBuiltins~fineMath("cbrt", x))
          return .JSNumber~new(-.JSBuiltins~fineMath("cbrt", -x))
        end
        when name = "exp" then do
          if x = "Infinity" then return .JSNumber~new("Infinity")
          if x = "-Infinity" then return .JSNumber~new(0)
          return .JSNumber~new(.JSConvert~exp(x))
        end
        when wordpos(name, "log1p expm1 sinh cosh tanh asinh acosh atanh") > 0 then do
          if x = "Infinity" then do
            if name == "tanh" then return .JSNumber~new(1)
            if name == "atanh" then return .JSNumber~new("NaN")
            return .JSNumber~new("Infinity")
          end
          if x = "-Infinity" then select case name
            when "expm1", "tanh" then return .JSNumber~new(-1)
            when "sinh", "asinh" then return .JSNumber~new(x)
            when "cosh" then return .JSNumber~new("Infinity")
            otherwise return .JSNumber~new("NaN")
          end
          if x = 0 then if wordpos(name, "cosh acosh") = 0 then return .JSNumber~new(x)
          select case name
            when "log1p", "atanh" then do
              if x = -1 then return .JSNumber~new("-Infinity")
              if x < -1 then return .JSNumber~new("NaN")
              if name == "atanh" then do
                if x = 1 then return .JSNumber~new("Infinity")
                if x > 1 then return .JSNumber~new("NaN")
              end
            end
            when "acosh" then if x < 1 then return .JSNumber~new("NaN")
            when "tanh" then if abs(x) > 20 then return .JSNumber~new(sign(x))
            when "expm1" then if x > 709 then return .JSNumber~new("Infinity")
            when "sinh", "cosh" then if abs(x) > 709 then return .JSNumber~new(.JSBuiltins~bigHyperbolic(name, x))
            otherwise nop
          end
          return .JSNumber~new(.JSBuiltins~fineMath(name, x))
        end
        when name = "log" then do
          if x = "Infinity" then return .JSNumber~new("Infinity")
          if x < 0 then return .JSNumber~new("NaN")
          if x = 0 then return .JSNumber~new("-Infinity")
          return .JSNumber~new(.JSConvert~ln(x))
        end
        when name = "log2" then do
          if x = "Infinity" then return .JSNumber~new("Infinity")
          if x < 0 then return .JSNumber~new("NaN")
          if x = 0 then return .JSNumber~new("-Infinity")
          return .JSNumber~new(.JSBuiltins~fineMath("log2", x))
        end
        when name = "log10" then do
          if x = "Infinity" then return .JSNumber~new("Infinity")
          if x < 0 then return .JSNumber~new("NaN")
          if x = 0 then return .JSNumber~new("-Infinity")
          return .JSNumber~new(.JSBuiltins~fineMath("log10", x))
        end
        when name = "sin" then do
          if x = "Infinity" then return .JSNumber~new("NaN")
          if x = "-Infinity" then return .JSNumber~new("NaN")
          return .JSNumber~new(.JSConvert~sin(x))
        end
        when name = "cos" then do
          if x = "Infinity" then return .JSNumber~new("NaN")
          if x = "-Infinity" then return .JSNumber~new("NaN")
          return .JSNumber~new(.JSConvert~cos(x))
        end
        when name = "tan" then do
          if x = "Infinity" then return .JSNumber~new("NaN")
          if x = "-Infinity" then return .JSNumber~new("NaN")
          c = .JSConvert~cos(x)
          if c = 0 then return .JSNumber~new("NaN")
          return .JSNumber~new(.JSBuiltins~fineMath("tan", x))
        end
        when name = "asin" then do
          if x > 1 then return .JSNumber~new("NaN")
          if x < -1 then return .JSNumber~new("NaN")
          if x = 1 then return .JSNumber~new(1.5707963267948966)
          if x = -1 then return .JSNumber~new(-1.5707963267948966)
          return .JSNumber~new(.JSBuiltins~fineMath("asin", x))
        end
        when name = "acos" then do
          if x > 1 then return .JSNumber~new("NaN")
          if x < -1 then return .JSNumber~new("NaN")
          if x = 1 then return .JSNumber~new(0)
          if x = -1 then return .JSNumber~new(3.141592653589793)
          return .JSNumber~new(.JSBuiltins~fineMath("acos", x))
        end
        when name = "atan" then return .JSNumber~new(.JSConvert~atan(x))
        otherwise do
          raised = .array~of("Rexxmas: unknown Math method "name)
          raise syntax 93.900 additional (raised)
        end
      end
    end
  end


::method fineAngle class private unguarded
  use strict arg y, x, half
  numeric digits 24
  if datatype(y, "N") then if datatype(x, "N") then return .JSConvert~to17(.JSConvert~atanFine(y / x) + half * 3.14159265358979323846264338328)
  if x = "Infinity" | x = "-Infinity" then do
    if datatype(y, "N") then do
      if half = 0 then if y < 0 then return "-0"
      return half * 3.141592653589793
    end
    if half = 0 then angle = 0.7853981633974483
    else angle = 2.356194490192345
    if y = "-Infinity" then return -angle
    return angle
  end
  if y = "Infinity" then return 1.5707963267948966
  return -1.5707963267948966
/* above e ** 709 the half of it is still a number for a while */
::method bigHyperbolic class private unguarded
  use strict arg name, x
  if abs(x) > 710.4758600739439 then r = "Infinity"
  else do
    numeric digits 24
    half = .JSConvert~expFine(abs(x) / 2)
    r = .JSConvert~to17(half * half / 2)
  end
  if x < 0 then if name == "sinh" then return "-"r
  return r
::method fineMath class unguarded
  use strict arg name, x
  numeric digits 24
  if abs(x) < 0.0001 then select case name
    when "log1p" then return .JSConvert~to17(x - x ** 2 / 2 + x ** 3 / 3 - x ** 4 / 4 + x ** 5 / 5 - x ** 6 / 6)
    when "expm1" then return .JSConvert~to17(x + x ** 2 / 2 + x ** 3 / 6 + x ** 4 / 24 + x ** 5 / 120 + x ** 6 / 720)
    when "sinh" then return .JSConvert~to17(x + x ** 3 / 6 + x ** 5 / 120)
    when "tanh" then return .JSConvert~to17(x - x ** 3 / 3 + 2 * x ** 5 / 15)
    when "asinh" then return .JSConvert~to17(x - x ** 3 / 6 + 3 * x ** 5 / 40)
    when "atanh" then return .JSConvert~to17(x + x ** 3 / 3 + x ** 5 / 5)
    otherwise nop
  end
  select case name
    when "log2" then r = .JSConvert~lnFine(x) / 0.693147180559945309417232121458
    when "log10" then r = .JSConvert~lnFine(x) / 2.30258509299404568401799145468
    when "cbrt" then r = .JSConvert~expFine(.JSConvert~lnFine(x) / 3)
    when "tan" then r = .JSConvert~sinFine(x) / .JSConvert~cosFine(x)
    when "log1p" then r = .JSConvert~lnFine(1 + x)
    when "expm1" then r = .JSConvert~expFine(x) - 1
    when "sinh" then r = (.JSConvert~expFine(x) - .JSConvert~expFine(-x)) / 2
    when "cosh" then r = (.JSConvert~expFine(x) + .JSConvert~expFine(-x)) / 2
    when "tanh" then do
      a = .JSConvert~expFine(x)
      b = .JSConvert~expFine(-x)
      r = (a - b) / (a + b)
    end
    when "asinh" then do
      r = .JSConvert~lnFine(abs(x) + .JSConvert~sqrtFine(x * x + 1))
      if x < 0 then r = -r
    end
    when "acosh" then r = .JSConvert~lnFine(x + .JSConvert~sqrtFine(x * x - 1))
    when "atanh" then r = .JSConvert~lnFine((1 + x) / (1 - x)) / 2
    when "asin" then r = .JSConvert~atanFine(x / .JSConvert~sqrtFine(1 - x * x))
    otherwise r = 1.57079632679489661923132169164 - .JSConvert~atanFine(x / .JSConvert~sqrtFine(1 - x * x))
  end
  return .JSConvert~to17(r)

/* ---- Round 5: Promise, timers, generator protocol ---- */

::method installRound5 class unguarded
  use strict arg interp
  proto = interp~proto("Promise")
  .JSBuiltins~defMethod(interp, proto, "then", "Promise.prototype.then", 2)
  .JSBuiltins~defMethod(interp, proto, "catch", "Promise.prototype.catch", 1)
  .JSBuiltins~defMethod(interp, proto, "finally", "Promise.prototype.finally", 1)
  dummy = proto~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("Promise"), 0, 0, 1)
  ctor = interp~makeNative("Promise", "Promise", 1, 1)
  ctor~jsSet("prototype", proto)
  proto~defineHidden("constructor", ctor)
  do nm over .array~of("resolve", "reject", "all", "race", "allSettled", "any")
    .JSBuiltins~defMethod(interp, ctor, nm, "Promise."nm, 1)
  end
  interp~declareGlobal("Promise", ctor)
  genProto = interp~proto("Generator")
  .JSBuiltins~defMethod(interp, genProto, "next", "Generator.prototype.next", 1)
  .JSBuiltins~defMethod(interp, genProto, "throw", "Generator.prototype.throw", 1)
  .JSBuiltins~defMethod(interp, genProto, "return", "Generator.prototype.return", 1)
  iterFn = interp~makeNative("[Symbol.iterator]", "Generator.prototype.iterator")
  dummy = genProto~defineData(.JSSymbol~wellKnown("iterator"), iterFn, 1, 0, 1)
  dummy = genProto~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("Generator"), 0, 0, 1)
  interp~declareGlobal("queueMicrotask", interp~makeNative("queueMicrotask", "queueMicrotask", 1))
  interp~declareGlobal("setTimeout", interp~makeNative("setTimeout", "setTimeout", 2))
  interp~declareGlobal("setInterval", interp~makeNative("setInterval", "setInterval", 2))
  interp~declareGlobal("clearTimeout", interp~makeNative("clearTimeout", "clearTimeout", 1))
  interp~declareGlobal("clearInterval", interp~makeNative("clearInterval", "clearInterval", 1))
  return interp

::method combinatorCallback class unguarded
  use strict arg interp, id, state, idx
  fn = interp~makeNative(id, id, 1)
  fn~defineHidden("[[Combinator]]", state)
  fn~defineHidden("[[Index]]", .JSNumber~new(idx))
  return fn


::method runExecutor class unguarded
  use strict arg interp, executor, resolveFn, rejectFn, p
  signal on syntax name executorThrew
  interp~callFunction(executor, .JSUndefined~instance, .array~of(resolveFn, rejectFn))
  return p
  executorThrew:
  cond = condition('O')
  interp~rejectPromise(p, interp~extractThrown(cond))
  return p

/* setTimeout("go()", 10): the old way, a text that is run as a script then */
::method textTask class private unguarded
  use strict arg interp, text
  maker = interp~evalExpression("(function (t) { return function () { (0, eval)(t); }; })")
  return interp~callFunction(maker, .JSUndefined~instance, .array~of(.JSString~new(text)))
::method round5Method class unguarded
  use strict arg id, interp, thisVal, args, isNew, func
  select
    when id = "poison" then do
      interp~throwTypeError("'arguments', 'callee' and 'caller' may not be accessed in strict mode")
    end
    when id = "Promise" then do
      if \isNew then interp~throwTypeError("Promise constructor cannot be invoked without 'new'")
      executor = .JSBuiltins~argAt(args, 1)
      if \executor~isA(.JSFunction) then interp~throwTypeError("Promise executor is not a function")
      p = interp~makePromise
      resolveFn = interp~makePromiseSettler(p, "resolve")
      rejectFn = interp~makePromiseSettler(p, "reject")
      dummy = .JSBuiltins~runExecutor(interp, executor, resolveFn, rejectFn, p)
      return p
    end
    when id = "promise.resolve" then do
      p = func~jsGetOwn("[[Promise]]")
      if func~jsGetOwn("[[AlreadyResolved]]")~value then return .JSUndefined~instance
      func~defineHidden("[[AlreadyResolved]]", .JSBoolean~true)
      interp~resolvePromise(p, .JSBuiltins~argAt(args, 1))
      return .JSUndefined~instance
    end
    when id = "promise.reject" then do
      p = func~jsGetOwn("[[Promise]]")
      if func~jsGetOwn("[[AlreadyResolved]]")~value then return .JSUndefined~instance
      func~defineHidden("[[AlreadyResolved]]", .JSBoolean~true)
      interp~rejectPromise(p, .JSBuiltins~argAt(args, 1))
      return .JSUndefined~instance
    end
    when id = "Promise.prototype.then" then do
      if \interp~isPromise(thisVal) then interp~throwTypeError("Promise.prototype.then called on incompatible receiver")
      return interp~promiseThen(thisVal, .JSBuiltins~argAt(args, 1), .JSBuiltins~argAt(args, 2))
    end
    when id = "Promise.prototype.catch" then do
      if \interp~isPromise(thisVal) then interp~throwTypeError("Promise.prototype.catch called on incompatible receiver")
      return interp~promiseThen(thisVal, .JSUndefined~instance, .JSBuiltins~argAt(args, 1))
    end
    when id = "Promise.prototype.finally" then do
      if \interp~isPromise(thisVal) then interp~throwTypeError("Promise.prototype.finally called on incompatible receiver")
      onFinally = .JSBuiltins~argAt(args, 1)
      if \onFinally~isA(.JSFunction) then return interp~promiseThen(thisVal, onFinally, onFinally)
      fFn = interp~makeNative("finallyFulfilled", "promise.finallyFulfilled", 1)
      fFn~defineHidden("[[OnFinally]]", onFinally)
      rFn = interp~makeNative("finallyRejected", "promise.finallyRejected", 1)
      rFn~defineHidden("[[OnFinally]]", onFinally)
      return interp~promiseThen(thisVal, fFn, rFn)
    end
    when id = "promise.finallyFulfilled" then do
      onFinally = func~jsGetOwn("[[OnFinally]]")
      original = .JSBuiltins~argAt(args, 1)
      out = interp~callFunction(onFinally, .JSUndefined~instance, .array~new)
      waitP = interp~promiseResolveValue(out)
      retFn = interp~makeNative("finallyReturn", "promise.finallyReturn", 1)
      retFn~defineHidden("[[Original]]", original)
      return interp~promiseThen(waitP, retFn, .JSUndefined~instance)
    end
    when id = "promise.finallyRejected" then do
      onFinally = func~jsGetOwn("[[OnFinally]]")
      original = .JSBuiltins~argAt(args, 1)
      out = interp~callFunction(onFinally, .JSUndefined~instance, .array~new)
      waitP = interp~promiseResolveValue(out)
      throwFn = interp~makeNative("finallyThrow", "promise.finallyThrow", 1)
      throwFn~defineHidden("[[Original]]", original)
      return interp~promiseThen(waitP, throwFn, .JSUndefined~instance)
    end
    when id = "promise.finallyReturn" then do
      return func~jsGetOwn("[[Original]]")
    end
    when id = "promise.finallyThrow" then do
      raised = .array~of(func~jsGetOwn("[[Original]]"))
      raise syntax 93.900 additional (raised)
    end
    when id = "Promise.resolve" then do
      return interp~promiseResolveValue(.JSBuiltins~argAt(args, 1))
    end
    when id = "Promise.reject" then do
      p = interp~makePromise
      interp~rejectPromise(p, .JSBuiltins~argAt(args, 1))
      return p
    end
    when wordpos(id, "Promise.all Promise.race Promise.allSettled Promise.any") > 0 then do
      kind = substr(id, 9)
      iterable = .JSBuiltins~argAt(args, 1)
      items = interp~iterableItems(iterable)
      derived = interp~makePromise
      if kind = "race" then do
        do item over items
          p = interp~promiseResolveValue(item)
          dummy = interp~promiseThen(p, interp~makePromiseSettler(derived, "resolve"), interp~makePromiseSettler(derived, "reject"))
        end
        return derived
      end
      state = .directory~new
      state["kind"] = kind
      state["remaining"] = items~items
      state["results"] = interp~makeArray
      state["errors"] = interp~makeArray
      state["derived"] = derived
      if items~items = 0 then do
        if kind = "any" then do
          err = interp~makeError("Error", "All promises were rejected")
          err~defineHidden("name", .JSString~new("AggregateError"))
          err~jsSet("errors", state["errors"])
          interp~rejectPromise(derived, err)
        end
        else interp~resolvePromise(derived, state["results"])
        return derived
      end
      idx = 0
      do item over items
        idx = idx + 1
        p = interp~promiseResolveValue(item)
        fFn = .JSBuiltins~combinatorCallback(interp, "promise.combinatorFulfilled", state, idx)
        rFn = .JSBuiltins~combinatorCallback(interp, "promise.combinatorRejected", state, idx)
        dummy = interp~promiseThen(p, fFn, rFn)
      end
      return derived
    end
    when id = "promise.combinatorFulfilled" then do
      state = func~jsGetOwn("[[Combinator]]")
      idx = func~jsGetOwn("[[Index]]")~value
      value = .JSBuiltins~argAt(args, 1)
      kind = state["kind"]
      if kind = "any" then do
        interp~resolvePromise(state["derived"], value)
        return .JSUndefined~instance
      end
      if kind = "allSettled" then do
        rec = interp~makeObject
        rec~jsSet("status", .JSString~new("fulfilled"))
        rec~jsSet("value", value)
        state["results"]~jsSet(idx - 1, rec)
      end
      else state["results"]~jsSet(idx - 1, value)
      state["remaining"] = state["remaining"] - 1
      if state["remaining"] = 0 then interp~resolvePromise(state["derived"], state["results"])
      return .JSUndefined~instance
    end
    when id = "promise.combinatorRejected" then do
      state = func~jsGetOwn("[[Combinator]]")
      idx = func~jsGetOwn("[[Index]]")~value
      reason = .JSBuiltins~argAt(args, 1)
      kind = state["kind"]
      if kind = "all" then do
        interp~rejectPromise(state["derived"], reason)
        return .JSUndefined~instance
      end
      if kind = "allSettled" then do
        rec = interp~makeObject
        rec~jsSet("status", .JSString~new("rejected"))
        rec~jsSet("reason", reason)
        state["results"]~jsSet(idx - 1, rec)
      end
      if kind = "any" then state["errors"]~jsSet(idx - 1, reason)
      state["remaining"] = state["remaining"] - 1
      if state["remaining"] = 0 then do
        if kind = "any" then do
          err = interp~makeError("Error", "All promises were rejected")
          err~defineHidden("name", .JSString~new("AggregateError"))
          err~jsSet("errors", state["errors"])
          interp~rejectPromise(state["derived"], err)
        end
        else interp~resolvePromise(state["derived"], state["results"])
      end
      return .JSUndefined~instance
    end
    when id = "async.resume" then do
      state = func~jsGetOwn("[[AsyncState]]")
      mode = func~jsGetOwn("[[ResumeMode]]")~value
      interp~resumeAsync(state, mode, .JSBuiltins~argAt(args, 1))
      return .JSUndefined~instance
    end
    when id = "queueMicrotask" then do
      cb = .JSBuiltins~argAt(args, 1)
      if \cb~isA(.JSFunction) then interp~throwTypeError("queueMicrotask callback is not a function")
      interp~queueCallback(cb, .JSUndefined~instance, .array~new)
      return .JSUndefined~instance
    end
    when id = "setTimeout" then do
      cb = .JSBuiltins~argAt(args, 1)
      if \cb~isA(.JSFunction) then cb = .JSBuiltins~textTask(interp, .JSConvert~toStringJS(cb))
      delay = .JSConvert~toNumber(.JSBuiltins~argAt(args, 2))
      if delay = "NaN" then delay = 0
      if delay < 0 then delay = 0
      extra = .array~new
      do i = 3 to args~items
        extra~append(args[i])
      end
      return .JSNumber~new(interp~scheduleTimer(cb, delay, extra, 0))
    end
    when id = "setInterval" then do
      cb = .JSBuiltins~argAt(args, 1)
      if \cb~isA(.JSFunction) then cb = .JSBuiltins~textTask(interp, .JSConvert~toStringJS(cb))
      delay = .JSConvert~toNumber(.JSBuiltins~argAt(args, 2))
      if delay = "NaN" then delay = 0
      if delay < 0 then delay = 0
      extra = .array~new
      do i = 3 to args~items
        extra~append(args[i])
      end
      return .JSNumber~new(interp~scheduleTimer(cb, delay, extra, 1))
    end
    when id = "clearTimeout" then do
      interp~clearTimer(.JSConvert~toNumber(.JSBuiltins~argAt(args, 1)))
      return .JSUndefined~instance
    end
    when id = "clearInterval" then do
      interp~clearTimer(.JSConvert~toNumber(.JSBuiltins~argAt(args, 1)))
      return .JSUndefined~instance
    end
    when id = "Generator.prototype.next" then do
      return interp~generatorResume(thisVal, "next", .JSBuiltins~argAt(args, 1))
    end
    when id = "Generator.prototype.throw" then do
      return interp~generatorResume(thisVal, "throw", .JSBuiltins~argAt(args, 1))
    end
    when id = "Generator.prototype.return" then do
      return interp~generatorResume(thisVal, "return", .JSBuiltins~argAt(args, 1))
    end
    when id = "Generator.prototype.iterator" then do
      return thisVal
    end
    otherwise do
      raised = .array~of("Rexxmas: unknown native function "id)
      raise syntax 93.900 additional (raised)
    end
  end

::requires "JSValues.cls"
::requires "JSUnicode.cls"
::requires "JSObject.cls"
::requires "JSParser.cls"
::requires "JSPlatform.cls"

::requires "JSExtra.cls"
::requires "JSStandard.cls"
::requires "JSJson.cls"

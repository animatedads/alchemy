/* OcMirror.cls -- a program looking at itself: signatures, invocations,
 *  proxies, the lists the runtime gives, enumeration by the author's own
 *  classes, and a few methods of Foundation that go with them.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 */
::requires "OcEveryNS.cls"
::options digits 60

/* one byte of an NSMutableData, reached through mutableBytes */
::class OcByte subclass OcCell
::constant module_version "0.37"
::constant module_lastChanged "2026-12-29"
::method init unguarded
  expose buffer at
  use strict arg buffer, at
  self~init:super("uchar", "the bytes of an NSMutableData")
  self~set = .true
::method v unguarded
  expose buffer at
  return buffer~subchar(at)~c2d
::method "V=" unguarded
  expose buffer at
  use strict arg x
  if var("buffer") then if x \== .nil then buffer~overlay(x~d2c(1), at)

::class OcMirror public subclass OcEveryNS
::constant module_version "0.37"
::constant module_lastChanged "2026-12-31"

::constant QI_NSObject "methodForSelector: methodSignatureForSelector: forwardInvocation: isProxy valueForUndefinedKey: setValue:forUndefinedKey: setValuesForKeysWithDictionary:"
::constant QC_NSObject "instanceMethodForSelector: instanceMethodSignatureForSelector: methodForSelector: methodSignatureForSelector: resolveInstanceMethod:"
::constant QI_NSProxy "class superclass self retain release autorelease retainCount dealloc description debugDescription hash isEqual: isProxy methodSignatureForSelector: forwardInvocation: performSelector: performSelector:withObject: performSelector:withObject:withObject:"
::constant QC_NSProxy "alloc allocWithZone: class superclass self initialize load respondsToSelector: description hash isEqual: conformsToProtocol: isSubclassOfClass: instancesRespondToSelector:"
::constant QI_NSMethodSignature "numberOfArguments methodReturnType methodReturnLength getArgumentTypeAtIndex:"
::constant QC_NSMethodSignature "signatureWithObjCTypes:"
::constant QI_NSInvocation "selector setSelector: target setTarget: setArgument:atIndex: getArgument:atIndex: setReturnValue: getReturnValue: invoke invokeWithTarget: methodSignature retainArguments argumentsRetained"
::constant QC_NSInvocation "invocationWithMethodSignature:"
::constant QI_NSArray "initWithArray:copyItems: sortedArrayUsingFunction:context: countByEnumeratingWithState:objects:count:"
::constant QI_NSMutableArray "sortUsingFunction:context:"
::constant QI_NSSet "countByEnumeratingWithState:objects:count:"
::constant QI_NSDictionary "countByEnumeratingWithState:objects:count:"
::constant QI_NSEnumerator "countByEnumeratingWithState:objects:count:"
::constant QI_NSCoder ""
::constant QI_NSKeyedArchiver "encodeObject:forKey: encodeConditionalObject:forKey: encodeInt:forKey: encodeInteger:forKey: encodeInt32:forKey: encodeInt64:forKey: encodeDouble:forKey: encodeFloat:forKey: encodeBool:forKey: allowsKeyedCoding"
::constant QC_NSKeyedArchiver "archivedDataWithRootObject: archivedDataWithRootObject:requiringSecureCoding:error:"
::constant QI_NSKeyedUnarchiver "decodeObjectForKey: decodeObjectOfClass:forKey: decodeObjectOfClasses:forKey: decodeIntForKey: decodeIntegerForKey: decodeInt32ForKey: decodeInt64ForKey: decodeDoubleForKey: decodeFloatForKey: decodeBoolForKey: containsValueForKey: allowsKeyedCoding"
::constant QC_NSKeyedUnarchiver "unarchiveObjectWithData: unarchivedObjectOfClass:fromData:error: unarchivedObjectOfClasses:fromData:error:"
::constant QI_NSNumber "unsignedCharValue unsignedShortValue initWithChar: initWithUnsignedChar: initWithShort: initWithUnsignedShort: initWithUnsignedInt: initWithUnsignedInteger: initWithUnsignedLong: initWithLongLong: initWithUnsignedLongLong:"
::constant QC_NSNumber "numberWithUnsignedChar: numberWithUnsignedShort:"
::constant QI_NSData "base64EncodedStringWithOptions: base64EncodedDataWithOptions: initWithBase64EncodedString:options: initWithBase64EncodedData:options:"
::constant QI_NSMutableData "mutableBytes"

::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass)
  k = "QI_"; if ofClass then k = "QC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::method nativeAnswer unguarded
  use strict arg sel
  w = "isProxy=bool methodForSelector:=!@ instanceMethodForSelector:=!@ numberOfArguments=ulong methodReturnType=cstr methodReturnLength=ulong getArgumentTypeAtIndex:=cstr selector=: argumentsRetained=bool countByEnumeratingWithState:objects:count:=ulong unsignedCharValue=uchar unsignedShortValue=ushort mutableBytes=^void allowsKeyedCoding=bool containsValueForKey:=bool decodeIntForKey:=int decodeIntegerForKey:=long decodeInt32ForKey:=int decodeInt64ForKey:=long decodeDoubleForKey:=double decodeFloatForKey:=float decodeBoolForKey:=bool forwardInvocation:=void invoke=void invokeWithTarget:=void"
  p = (" "w" ")~pos(" "sel"="); if p > 0 then return w~substr(p + sel~length + 1)~word(1)
  return self~nativeAnswer:super(sel)

/* ---- types as the runtime spells them ---- */
::method encodedAs unguarded                      /* r|^int : letters, and the type behind them */
  use strict arg s, named = .false
  k = s~pos("|"); if k = 0 then return self~encoded(s, named)
  return s~left(k - 1) || self~encoded(s~substr(k + 1), named)
::method saidOf unguarded                         /* a type, or as it was written */
  use strict arg type, set
  do w over set; if w~left(1) == "=" then return w~substr(2); end
  return type
/* named: 1 classes by name (a property), 2 fields too (an ivar). open: a struct
   behind a pointer is opened once, and not inside another; full: a struct */
::method encoded unguarded
  use strict arg t, named = .false, open = .true, full = .true
  k = t~left(1)
  if t~left(2) == "C:" then do                              /* @encode(Name): its ivars, those above first */
    c = self~classNamed(t~substr(3)); l = .array~new; do while c \== .nil; l~insert(c, .nil); c = c~up; end
    r = ""; do c over l; if c~builtin & c~name == "NSObject" then r = r || "#"; do v over c~ivars; if c \== l~lastItem & \v[3]~hasIndex("#i") then iterate; w = 0; if v~items > 5 then w = v[6]; if w > 0 then do; r = r || "b" || w; if v[3]~hasIndex("#last") then r = r || "b0"; end; else do; x = self~saidOf(v[2], v[3]); r = r || self~encoded(x~substr(x~pos("|") + 1), .false, .false); end; end; end
    return "{" || t~substr(3) || "=" || r || "}"
  end
  i = wordpos(t, "void bool char uchar short ushort int uint long ulong float double cstr # : int128 uint128 longdouble ^uchar ubyte sbyte")
  if i > 0 then return word("v B c C s S i I q Q f d * # : t T D * C c", i)
  select
    when t == "@NSZone" then return "^{_NSZone=}"
    when k == "@" then do; if named \= 0 & t~length > 1 then return '@"' || t~substr(2) || '"'; return "@"; end
    when k == "P" then do; if named \= 0 then return '@"Protocol"'; return "@"; end
    when k == "?" then return "@?"
    when k == "!" then return "^?"
    when k == "~" then return "?"
    when k == "^" then return "^" || self~encoded(t~substr(2), .false, .false, open)
    when k == "[" then do; parse var t "[" n "]" of; if n == "*" then return self~encoded(word("^" || of "cstr", (of == "char") + 1), .false, .false, full); return "[" || n || self~encoded(of, named, .false, full) || "]"; end
    when k == "{" then do
      n = t~substr(2, t~length - 2); w = n; if n~left(9) == "anonymous" then w = "?"; if w~pos("'") > 0 then w = w~left(w~pos("'") - 1)
      if n == "NSRange" then w = "_NSRange"
      if \self~isLaidOut(n) then do; if full then return "{" || w || "=}"; return "{" || w || "}"; end
      f = self~fieldsOf(n); u = .false; if f~items > 0 then if f[1][3] \== .nil then u = f[1][3] = 1
      if \full then return word("{ (", u + 1) || w || word("} )", u + 1)
      r = ""
      do x over f
        if named = 2 & x[2]~left(1) \== "#" then r = r || '"' || x[2] || '"'
        if named = 2 & x[2]~left(1) == "#" then r = r || '""'
        if x~items > 3 then do; r = r || "b" || x[4]; iterate; end
        y = x[1]; if f~isA(.OcFields) then if f~consts~hasIndex(x[2]) then do; y = f~consts[x[2]]; y = y~substr(y~pos("|") + 1); end
        if y~left(3) == "[*]" then y = "[0]" || y~substr(4)
        r = r || self~encoded(y, named, .false)
      end
      if u then return "(" || w || "=" || r || ")"
      return "{" || w || "=" || r || "}"
    end
    otherwise self~refuse("UNSUPPORTED", "the encoding of" self~words(t))
  end
::method decoded private unguarded                /* v24@0:8q16  as a list of our types */
  use strict arg s
  l = .array~new; i = 1
  do while i <= s~length
    c = s~subchar(i); i = i + 1
    if "0123456789+-"~pos(c) > 0 | "rnNoORV"~pos(c) > 0 then iterate
    if c == "^" then do; d = s~subchar(i); i = i + 1; if d == "?" then do; l~append("!@"); iterate; end; if d == "v" then do; l~append("^void"); iterate; end; j = "cCsSiIqQfd@"~pos(d); if j > 0 then do; l~append("^" || word("char uchar short ushort int uint long ulong float double @", j)); iterate; end; end
    j = "vBcCsSiIqQlLfd*@#:"~pos(c)
    if j = 0 then self~refuse("UNSUPPORTED", "the type encoding" s "from its character" i - 1 "on")
    if c == "@" & s~subchar(i) == "?" then i = i + 1
    if c == "@" & s~subchar(i) == '"' then i = s~pos('"', i + 1) + 1
    l~append(word("void bool char uchar short ushort int uint long ulong int uint float double cstr @ # :", j))
  end
  return l

/* ---- a method made when it is first asked for; the runtime asks once ---- */
::method resolved unguarded
  expose asked
  use strict arg c, sel
  if c~builtin | sel == "resolveInstanceMethod:" then return .false
  m = self~lookup(c, "resolveInstanceMethod:", .true)
  if m == .nil then return .false
  if m[1]~builtin then return .false
  if \var("asked") then asked = .set~new
  k = c~name sel; if asked~hasIndex(k) then return .false
  asked~put(k); self~send(.OcV~new("#", c), "resolveInstanceMethod:", .array~of(.OcV~new(":", sel)))
  return self~lookup(c, sel, .false) \== .nil
::method resolvedClass private unguarded
  expose askedClass
  use strict arg c, sel
  if c~builtin | sel == "resolveClassMethod:" then return .false
  if \self~lookupOwn(c, "resolveClassMethod:") then return .false
  if \var("askedClass") then askedClass = .set~new
  k = c~name sel; if askedClass~hasIndex(k) then return .false
  askedClass~put(k); self~send(.OcV~new("#", c), "resolveClassMethod:", .array~of(.OcV~new(":", sel)))
  return self~lookup(c, sel, .true) \== .nil
::method xc_nsobject_resolveInstanceMethod_ unguarded
  use strict arg c, args
  return self~bool(.false)
::method unknownKey private unguarded
  use strict arg o, what, k
  self~throwNew("NSUnknownKeyException", "[<" || o~cls~name self~address(o) || ">" what || "]: this class is not key value coding-compliant for the key" k || ".")
::method xi_nsobject_valueForUndefinedKey_ unguarded
  use strict arg o, args
  self~unknownKey(o, "valueForUndefinedKey:", self~text(args[1]~v))
::method xi_nsobject_setValue_forUndefinedKey_ unguarded
  use strict arg o, args
  self~unknownKey(o, "setValue:forUndefinedKey:", self~text(args[2]~v))
::method xi_nsobject_setValuesForKeysWithDictionary_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~void
  d = args[1]~v~data
  do i = 1 to d~keys~items; self~send(.OcV~new("@", o), "setValue:forKey:", .array~of(.OcV~new("@", d~values[i]), .OcV~new("@", d~keys[i]))); end
  return self~void
/* ---- signatures: the types, the answer's first; "" where nobody here knows ---- */
::method typesOf private unguarded
  use strict arg m                      /* an OcDef */
  l = .array~of(m~ret, "@", ":")
  if m~name == ".cxx_destruct" then do; l[1] = "void"; return l; end
  if m~kind == "native" | m~kind == "imp" then do
    if m~kind == "imp" then if m~told \== .nil then return m~told~copy
    if m~kind == "native" then if self~nativeAnswer(m~name) == "@" then l[1] = ""
    do m~name~countStr(":"); l~append(""); end
    return l
  end
  do p over m~params; l~append(p[1]); end
  return l
::method signature private unguarded
  use strict arg l
  o = self~create("NSMethodSignature"); o~data = .directory~new; o~data["types"] = l; self~fresh(o)
  return .OcV~new("@NSMethodSignature", o)
::method signatureOf private unguarded
  use strict arg c, sel, ofClass
  if sel == .nil then self~throwNew("NSInvalidArgumentException", "a signature is asked for a null selector")
  m = self~lookup(c, sel, ofClass)
  if m == .nil then return .OcV~new("@NSMethodSignature", .nil)
  return self~signature(self~typesOf(self~implOf(m)))
::method xi_nsobject_methodSignatureForSelector_ unguarded
  use strict arg o, args
  return self~signatureOf(o~cls, args[1]~v, .false)
::method xc_nsobject_methodSignatureForSelector_ unguarded
  use strict arg c, args
  return self~signatureOf(c, args[1]~v, .true)
::method xc_nsobject_instanceMethodSignatureForSelector_ unguarded
  use strict arg c, args
  return self~signatureOf(c, args[1]~v, .false)
::method pointerTo private unguarded
  use strict arg c, sel, ofClass, o
  m = self~lookup(c, sel, ofClass)
  if m == .nil then self~notRecognized("-", o, sel)
  return .OcV~new("!@", self~impOf(m))
::method xi_nsobject_methodForSelector_ unguarded
  use strict arg o, args
  return self~pointerTo(o~cls, args[1]~v, .false, o)
::method xc_nsobject_methodForSelector_ unguarded
  use strict arg c, args
  return self~pointerTo(c, args[1]~v, .true, c)
::method xc_nsobject_instanceMethodForSelector_ unguarded
  use strict arg c, args
  return self~pointerTo(c, args[1]~v, .false, c)
::method xi_nsobject_isProxy unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsobject_forwardInvocation_ unguarded
  use strict arg o, args
  self~notRecognized("-", o, args[1]~v~data["sel"])

::method sigTypes private unguarded
  use strict arg o
  return o~data["types"]
::method spelt2 private unguarded
  use strict arg t
  if t == "" then self~refuse("NOT_HERE", "the types of this method of Foundation are not known to this interpreter")
  return self~encodedAs(t)
::method f_class_addMethod unguarded                     /* the types it is told are those that key-value coding goes by */
  use strict arg a
  r = self~f_class_addMethod:super(a); if self~truth(r) & a~items > 3 then if a[4]~v \== .nil then self~toldTypes(a[1], a[2]~v, a[4]); return r
::method f_class_replaceMethod unguarded
  use strict arg a
  r = self~f_class_replaceMethod:super(a); if a~items > 3 then if a[4]~v \== .nil then self~toldTypes(a[1], a[2]~v, a[4]); return r
::method toldTypes private unguarded
  use strict arg c, s, w
  c = self~classArg(c); if \c~imeth~hasIndex(s) then return; d = c~imeth[s]; if d~kind \== "imp" then return
  w = self~cText(w~v); if w~verify("vBcCsSiIlLqQfd*#:@") > 0 then return; l = self~decoded(w); if l~items = s~countStr(":") + 3 then d~told = l
::method xc_nsmethodsignature_signatureWithObjCTypes_ unguarded
  use strict arg c, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "+[NSMethodSignature signatureWithObjCTypes:]: type signature is NULL")
  l = self~decoded(self~cText(args[1]~v))
  if l~items = 0 then self~throwNew("NSInvalidArgumentException", "+[NSMethodSignature signatureWithObjCTypes:]: type signature is empty")
  return self~signature(l)
::method xi_nsmethodsignature_numberOfArguments unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~sigTypes(o)~items - 1)
::method xi_nsmethodsignature_methodReturnType unguarded
  use strict arg o, args
  return .OcV~new("cstr", self~spelt2(self~sigTypes(o)[1]))
::method xi_nsmethodsignature_methodReturnLength unguarded
  use strict arg o, args
  t = self~sigTypes(o)[1]; self~spelt2(t); if t == "void" then return .OcV~new("ulong", 0)
  return .OcV~new("ulong", self~evSize(t))
::method indexIn private unguarded
  use strict arg l, i, who
  if i + 2 > l~items then self~throwNew("NSInvalidArgumentException", who || ": index (" || i || ") out of bounds [0," l~items - 2 || "]")
  return i + 2
::method xi_nsmethodsignature_getArgumentTypeAtIndex_ unguarded
  use strict arg o, args
  l = self~sigTypes(o)
  return .OcV~new("cstr", self~spelt2(l[self~indexIn(l, args[1]~v, "-[NSMethodSignature getArgumentTypeAtIndex:]")]))

/* ---- NSInvocation ---- */
::method invocation private unguarded
  use strict arg sig
  o = self~create("NSInvocation"); o~data = .directory~new; self~fresh(o)
  d = o~data; self~keep(sig); d["sig"] = sig; d["sel"] = .nil; d["target"] = .OcV~new("@", .nil); d["args"] = .array~new; d["ret"] = .nil; d["kept"] = .false
  return o
::method xc_nsinvocation_invocationWithMethodSignature_ unguarded
  use strict arg c, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "+[NSInvocation invocationWithMethodSignature:]: method signature argument cannot be nil")
  return .OcV~new("@NSInvocation", self~invocation(args[1]~v))
::method xi_nsinvocation_methodSignature unguarded
  use strict arg o, args
  return .OcV~new("@NSMethodSignature", o~data["sig"])
::method xi_nsinvocation_selector unguarded
  use strict arg o, args
  return .OcV~new(":", o~data["sel"])
::method xi_nsinvocation_setSelector_ unguarded
  use strict arg o, args
  o~data["sel"] = args[1]~v; return self~void
::method xi_nsinvocation_target unguarded
  use strict arg o, args
  self~living(o~data["target"]~v); return o~data["target"]
::method xi_nsinvocation_setTarget_ unguarded
  use strict arg o, args
  if o~data["kept"] then do; self~keep(args[1]~v); self~drop(o~data["target"]~v); end
  o~data["target"] = .OcV~new("@", args[1]~v); return self~void
/* what is written through a plain pointer is not counted by ARC */
::method uncounted private unguarded
  use strict arg p, x, who
  c = self~pointed(p)
  if c~owned & x~v~isA(.OcObject) then self~refuse("OVER_RELEASE", who "writes an object into" c~name || ", a strong variable, without keeping it, and ARC lets it go at the end: one release too many. Declare it __unsafe_unretained, or take it through a void *")
  self~store(c, x)
::method xi_nsinvocation_setArgument_atIndex_ unguarded
  use strict arg o, args
  l = self~sigTypes(o~data["sig"]); i = self~indexIn(l, args[2]~v, "-[NSInvocation setArgument:atIndex:]")
  if args[1]~v == .nil then self~refuse("NULL_POINTER", "setArgument: is given NULL")
  x = self~load(self~pointed(self~typedAgain(args[1])))
  if i = 2 then return self~xi_nsinvocation_setTarget_(o, .array~of(x))
  if i = 3 then return self~xi_nsinvocation_setSelector_(o, .array~of(x))
  if l[i] \== "" & l[i] \== x~t then x = .OcV~new(l[i], self~convert(x, l[i]))
  if o~data["kept"] then do; self~keep(x~v); if o~data["args"]~hasIndex(i - 3) then self~drop(o~data["args"][i - 3]~v); end
  o~data["args"][i - 3] = x; return self~void
::method typedAgain private unguarded                   /* a pointer to something, though passed as void * */
  use strict arg p
  if p~v~isA(.OcPtr) then if p~t == "^void" then if \p~v~isA(.OcRaw) then if p~v~cells~items > 0 then return .OcV~new("^" || p~v~cells[1]~t, p~v)
  return p
::method xi_nsinvocation_getArgument_atIndex_ unguarded
  use strict arg o, args
  l = self~sigTypes(o~data["sig"]); i = self~indexIn(l, args[2]~v, "-[NSInvocation getArgument:atIndex:]")
  select
    when i = 2 then x = o~data["target"]
    when i = 3 then x = .OcV~new(":", o~data["sel"])
    otherwise do
      if \o~data["args"]~hasIndex(i - 3) then self~refuse("UNINITIALIZED", "argument" i - 2 "of an NSInvocation is read before it is given a value")
      x = o~data["args"][i - 3]
    end
  end
  self~uncounted(self~typedAgain(args[1]), x, "getArgument:atIndex:"); return self~void
::method xi_nsinvocation_setReturnValue_ unguarded
  use strict arg o, args
  self~answered(o, self~load(self~pointed(self~typedAgain(args[1])))); return self~void
::method answered private unguarded
  use strict arg o, x
  d = o~data; old = d["answer"]; d~remove("answer")
  if x~v~isA(.OcObject) then do; self~keep(x~v); d["answer"] = x~v; end
  if old~isA(.OcObject) then self~drop(old)
  d["ret"] = x
::method xi_nsinvocation_getReturnValue_ unguarded
  use strict arg o, args
  if o~data["ret"] == .nil then self~refuse("UNINITIALIZED", "getReturnValue: before the invocation was carried out")
  if o~data["ret"]~t == "void" then return self~void
  self~uncounted(self~typedAgain(args[1]), o~data["ret"], "getReturnValue:"); return self~void
::method xi_nsinvocation_retainArguments unguarded
  use strict arg o, args
  d = o~data; if d["kept"] then return self~void
  d["kept"] = .true; self~keep(d["target"]~v)
  do x over d["args"]; if x~isA(.OcV) then self~keep(x~v); end
  return self~void
::method xi_nsinvocation_argumentsRetained unguarded
  use strict arg o, args
  return self~bool(o~data["kept"])
::method xi_nsinvocation_invoke unguarded
  use strict arg o, args
  return self~carryOut(o, o~data["target"])
::method xi_nsinvocation_invokeWithTarget_ unguarded
  use strict arg o, args
  self~xi_nsinvocation_setTarget_(o, args)
  return self~carryOut(o, o~data["target"])
::method carryOut private unguarded
  use strict arg o, target
  d = o~data
  if d["sel"] == .nil then self~throwNew("NSInvalidArgumentException", "-[NSInvocation invoke]: the selector is not set")
  n = self~sigTypes(d["sig"])~items - 3; a = .array~new
  do i = 1 to n
    if \d["args"]~hasIndex(i) then self~refuse("UNINITIALIZED", "argument" i + 1 "of an NSInvocation was never set")
    a~append(d["args"][i])
  end
  if target~v == .nil then do; self~answered(o, .OcV~new("long", 0)); return self~void; end
  self~answered(o, self~send(target, d["sel"], a))
  return self~void
/* nobody has the method: the object may hand the message on. .nil: it does not */
::method forwarded unguarded
  use strict arg r, sel, args
  o = r~v
  if \self~finds(o~cls, "methodSignatureForSelector:", .false) then return .nil
  m = self~lookup(o~cls, "methodSignatureForSelector:", .false)
  if m[1]~builtin then return .nil
  s = self~send(r, "methodSignatureForSelector:", .array~of(.OcV~new(":", sel)))
  if s~v == .nil then return .nil
  i = self~invocation(s~v); d = i~data; d["sel"] = sel; d["target"] = .OcV~new("@", o); d["args"] = args~copy
  self~send(r, "forwardInvocation:", .array~of(.OcV~new("@NSInvocation", i)))
  t = self~sigTypes(s~v)[1]
  if t == "void" then return self~void
  x = d["ret"]
  if x == .nil then do; if t == "" then t = "@"; if t~left(1) == "{" then return .OcV~new(t, self~newStruct(t, .true)); return .OcV~new(t, self~zeroOf(t)); end
  if t == "" | t == x~t then return x
  return .OcV~new(t, self~convert(x, t))

/* ---- NSProxy: a root of its own ---- */
::method xc_nsproxy_alloc unguarded
  use strict arg c, args
  return self~xc_nsobject_alloc(c, args)
::method xc_nsproxy_allocWithZone_ unguarded
  use strict arg c, args
  return self~xc_nsobject_alloc(c, .array~new)
::method xc_nsproxy_class unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsproxy_self unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsproxy_superclass unguarded
  use strict arg c, args
  return .OcV~new("#", c~up)
::method xc_nsproxy_initialize unguarded
  use strict arg c, args
  return self~void
::method xc_nsproxy_load unguarded
  use strict arg c, args
  return self~void
::method xc_nsproxy_respondsToSelector_ unguarded
  use strict arg c, args
  return self~xc_nsobject_respondsToSelector_(c, args)
::method xc_nsproxy_instancesRespondToSelector_ unguarded
  use strict arg c, args
  return self~xc_nsobject_instancesRespondToSelector_(c, args)
::method xc_nsproxy_description unguarded
  use strict arg c, args
  return self~xc_nsobject_description(c, args)
::method xc_nsproxy_hash unguarded
  use strict arg c, args
  return self~xc_nsobject_hash(c, args)
::method xc_nsproxy_isEqual_ unguarded
  use strict arg c, args
  return self~xc_nsobject_isEqual_(c, args)
::method xc_nsproxy_conformsToProtocol_ unguarded
  use strict arg c, args
  return self~xc_nsobject_conformsToProtocol_(c, args)
::method xc_nsproxy_isSubclassOfClass_ unguarded
  use strict arg c, args
  return self~xc_nsobject_isSubclassOfClass_(c, args)
::method xi_nsproxy_class unguarded
  use strict arg o, args
  return .OcV~new("#", o~cls)
::method xi_nsproxy_superclass unguarded
  use strict arg o, args
  return .OcV~new("#", o~cls~up)
::method xi_nsproxy_self unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsproxy_retain unguarded
  use strict arg o, args
  return self~xi_nsobject_retain(o, args)
::method xi_nsproxy_release unguarded
  use strict arg o, args
  return self~xi_nsobject_release(o, args)
::method xi_nsproxy_autorelease unguarded
  use strict arg o, args
  return self~xi_nsobject_autorelease(o, args)
::method xi_nsproxy_retainCount unguarded
  use strict arg o, args
  return self~xi_nsobject_retainCount(o, args)
::method xi_nsproxy_dealloc unguarded
  use strict arg o, args
  return self~xi_nsobject_dealloc(o, args)
::method xi_nsproxy_description unguarded
  use strict arg o, args
  return self~xi_nsobject_description(o, args)
::method xi_nsproxy_debugDescription unguarded
  use strict arg o, args
  return self~xi_nsobject_debugDescription(o, args)
::method xi_nsproxy_hash unguarded
  use strict arg o, args
  return self~xi_nsobject_hash(o, args)
::method xi_nsproxy_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsobject_isEqual_(o, args)
::method xi_nsproxy_isProxy unguarded
  use strict arg o, args
  return self~bool(.true)
::method xi_nsproxy_methodSignatureForSelector_ unguarded
  use strict arg o, args
  self~throwNew("NSInvalidArgumentException", "*** -[NSProxy methodSignatureForSelector:] called!")
::method xi_nsproxy_forwardInvocation_ unguarded
  use strict arg o, args
  self~throwNew("NSInvalidArgumentException", "*** -[NSProxy forwardInvocation:] called!")
::method xi_nsproxy_performSelector_ unguarded
  use strict arg o, args
  return self~xi_nsobject_performSelector_(o, args)
::method xi_nsproxy_performSelector_withObject_ unguarded
  use strict arg o, args
  return self~xi_nsobject_performSelector_withObject_(o, args)
::method xi_nsproxy_performSelector_withObject_withObject_ unguarded
  use strict arg o, args
  return self~xi_nsobject_performSelector_withObject_withObject_(o, args)

/* ---- for .. in over a class of the author's: one helping at a time ---- */
::method helpings unguarded
  use strict arg o
  s = .OcCell~new("{NSFastEnumerationState}", "the state of the loop"); self~zero(s)
  h = .directory~new; h["o"] = o; h["state"] = s; h["buf"] = self~newArray("[16]@", "the buffer of the loop", .true)
  do c over h["buf"]; c~owned = .false; end
  h["mark"] = .nil; h["one"] = self~kindOf(o, "NSEnumerator")
  return h
::method helping unguarded                        /* the next objects, or .nil when there are no more */
  use strict arg h
  if h["one"] then do
    x = self~send(.OcV~new("@", h["o"]), "nextObject", .array~new); h["mark"] = 0
    if x~v == .nil then return .nil
    return .array~of(x~v)
  end
  n = self~send(.OcV~new("@", h["o"]), "countByEnumeratingWithState:objects:count:", .array~of(.OcV~new("^{NSFastEnumerationState}", .OcPtr~new(.array~of(h["state"]), 1)), .OcV~new("^@", .OcPtr~new(h["buf"], 1)), .OcV~new("ulong", 16)))
  if n~v = 0 then return .nil
  f = h["state"]~v~cells
  if f["itemsPtr"]~v == .nil then self~refuse("NULL_POINTER", "countByEnumeratingWithState: answers" n~v "and left itemsPtr NULL: the loop would read there")
  if f["mutationsPtr"]~v == .nil then self~refuse("NULL_POINTER", "countByEnumeratingWithState: left mutationsPtr NULL, and the loop reads it at every step")
  if h["mark"] == .nil then h["mark"] = self~mutations(h)
  l = .array~new; p = f["itemsPtr"]
  do i = 0 to n~v - 1; x = self~load(self~pointed(self~shift(.OcV~new(p~t, p~v), .OcV~new("long", i)))); l~append(x~v); end
  return l
::method mutations unguarded
  use strict arg h
  if h["one"] then return 0
  p = h["state"]~v~cells["mutationsPtr"]~v
  if \p~isA(.OcPtr) then return 0
  if p~isA(.OcRaw) then return 0
  c = p~cells[p~at]; if \c~set then self~refuse("UNINITIALIZED", "mutationsPtr points to" c~name || ", which has no value")
  return c~v
::method counted2 private unguarded
  use strict arg o, args
  s = self~pointed(args[1])~v~cells
  if s["state"]~v \= 0 then return .OcV~new("ulong", 0)
  l = self~walk(o); if l~items = 0 then return .OcV~new("ulong", 0)
  a = .array~new; do x over l; c = .OcCell~new("@", "an item"); c~v = x; c~set = .true; a~append(c); end
  m = .OcCell~new("ulong", "the mutations"); m~v = o~mut; m~set = .true
  self~store(s["state"], .OcV~new("ulong", 1)); self~store(s["itemsPtr"], .OcV~new("^@", .OcPtr~new(a, 1))); self~store(s["mutationsPtr"], .OcV~new("^ulong", .OcPtr~new(.array~of(m), 1)))
  return .OcV~new("ulong", l~items)
::method xi_nsarray_countByEnumeratingWithState_objects_count_ unguarded
  use strict arg o, args
  return self~counted2(o, args)
::method xi_nsset_countByEnumeratingWithState_objects_count_ unguarded
  use strict arg o, args
  return self~counted2(o, args)
::method xi_nsdictionary_countByEnumeratingWithState_objects_count_ unguarded
  use strict arg o, args
  return self~counted2(o, args)
::method xi_nsenumerator_countByEnumeratingWithState_objects_count_ unguarded
  use strict arg o, args
  return self~counted2(o, args)

/* ---- the rest of Foundation that belongs here ---- */
::method xi_nsarray_initWithArray_copyItems_ unguarded
  use strict arg o, args
  l = self~itemsOf(args[1]); if \self~truth(args[2]) then return self~fill(o, l)
  a = .array~new; do x over l; a~append(self~copyOf(x)); end
  v = self~fill(o, a); if \self~arc then do x over a; self~drop(x); end; return v
::method byFunction private unguarded
  use strict arg args
  if args[1]~v == .nil then self~refuse("NULL_CALL", "sorted by a function that is NULL")
  return .array~of(args[1]~v, args[2])
::method xi_nsarray_sortedArrayUsingFunction_context_ unguarded
  use strict arg o, args
  return self~arr(self~ordered(o~data, self~byFunction(args)))
::method xi_nsmutablearray_sortUsingFunction_context_ unguarded
  use strict arg o, args
  o~data = self~ordered(o~data, self~byFunction(args)); return self~void
::method xi_nsnumber_unsignedCharValue unguarded
  use strict arg o, args
  return .OcV~new("uchar", self~convert(o~data, "uchar"))
::method xi_nsnumber_unsignedShortValue unguarded
  use strict arg o, args
  return .OcV~new("ushort", self~convert(o~data, "ushort"))
::method xc_nsnumber_numberWithUnsignedChar_ unguarded
  use strict arg c, args
  return self~numberOf("uchar", self~convert(args[1], "uchar"))
::method xc_nsnumber_numberWithUnsignedShort_ unguarded
  use strict arg c, args
  return self~numberOf("ushort", self~convert(args[1], "ushort"))
::method xi_nsnumber_initWithChar_ unguarded
  use strict arg o, args
  return self~numbered(o, "char", args[1])
::method xi_nsnumber_initWithUnsignedChar_ unguarded
  use strict arg o, args
  return self~numbered(o, "uchar", args[1])
::method xi_nsnumber_initWithShort_ unguarded
  use strict arg o, args
  return self~numbered(o, "short", args[1])
::method xi_nsnumber_initWithUnsignedShort_ unguarded
  use strict arg o, args
  return self~numbered(o, "ushort", args[1])
::method xi_nsnumber_initWithUnsignedInt_ unguarded
  use strict arg o, args
  return self~numbered(o, "uint", args[1])
::method xi_nsnumber_initWithUnsignedInteger_ unguarded
  use strict arg o, args
  return self~numbered(o, "ulong", args[1])
::method xi_nsnumber_initWithUnsignedLong_ unguarded
  use strict arg o, args
  return self~numbered(o, "ulong", args[1])
::method xi_nsnumber_initWithLongLong_ unguarded
  use strict arg o, args
  return self~numbered(o, "long", args[1])
::method xi_nsnumber_initWithUnsignedLongLong_ unguarded
  use strict arg o, args
  return self~numbered(o, "ulong", args[1])

::method base64 private unguarded
  use strict arg o, options
  self~looksInto(o); s = o~data~string~encodeBase64; n = 0; k = options~v
  if k // 2 = 1 then n = 64; else if k // 4 >= 2 then n = 76
  if n = 0 then return s
  e = ""; if k // 32 >= 16 then e = "0d"x; if k // 64 >= 32 then e = e || "0a"x; if e == "" then e = "0d0a"x      /* no kind of line end named: both */
  r = .mutableBuffer~new; do i = 1 to s~length by n; if i > 1 then r~append(e); r~append(s~substr(i, min(n, s~length - i + 1))); end
  return r~string
::method xi_nsdata_base64EncodedStringWithOptions_ unguarded
  use strict arg o, args
  return self~ns(self~base64(o, args[1]))
::method xi_nsdata_base64EncodedDataWithOptions_ unguarded
  use strict arg o, args
  return self~dataOf(self~base64(o, args[1]))
::method unbase64 private unguarded               /* .nil answered for what is not base 64 */
  use strict arg o, s, options
  abc = xrange("A", "Z") || xrange("a", "z") || xrange("0", "9") || "+/"
  if options~v // 2 = 1 then do; t = .mutableBuffer~new; do i = 1 to s~length; if (abc"=")~pos(s~subchar(i)) > 0 then t~append(s~subchar(i)); end; s = t~string; end
  b = s~strip("T", "="); if s~length - b~length > 2 | s~length // 4 \= 0 | (b \== "" & b~verify(abc) > 0) then return .OcV~new("@NSData", .nil)
  o~data = .mutableBuffer~new; if s \== "" then o~data~append(s~decodeBase64)
  return .OcV~new("@NSData", o)
::method xi_nsdata_initWithBase64EncodedString_options_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSData initWithBase64EncodedString:options:]: nil string argument")
  return self~unbase64(o, self~text(args[1]~v), args[2])
::method xi_nsdata_initWithBase64EncodedData_options_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSData initWithBase64EncodedData:options:]: nil data argument")
  return self~unbase64(o, args[1]~v~data~string, args[2])
::method liveByte unguarded
  use strict arg buffer, i, const
  c = .OcByte~new(buffer, i); c~const = const; return c
::method xi_nsmutabledata_mutableBytes unguarded
  use strict arg o, args
  return self~bytesLent(o, "w")

/* ---- NSCoding: what an archive holds is kept here, the bytes only name it ---- */
::method coder private unguarded
  use strict arg cls
  o = self~create(cls); o~data = .directory~new; self~fresh(o)
  return o
::method packed private unguarded                  /* an object as something that lives apart from it */
  use strict arg o, seen
  if o == .nil then return .nil
  self~living(o)
  if o~isA(.OcClass) then return .array~of("CLASS", o)
  if seen~hasIndex(o) then return seen[o]
  p = .array~new; seen[o] = p; n = o~cls~name
  select
    when self~isText(o) then do; p[1] = "TEXT"; p[2] = o~data~string; p[3] = n; end
    when self~boxed(o) then do; p[1] = "NUMBER"; p[2] = o~data; end
    when n == "NSNull" then p[1] = "NULL"
    when n == "NSData" | n == "NSMutableData" then do; p[1] = "DATA"; p[2] = o~data~string; p[3] = n; end
    when n == "NSDate" then do; p[1] = "DATE"; p[2] = o~data; end
    when self~kindOf(o, "NSArray") then do; p[1] = "LIST"; p[3] = n; l = .array~new; do x over o~data; l~append(self~packed(x, seen)); end; p[2] = l; end
    when n == "NSDictionary" | n == "NSMutableDictionary" | n == "NSSet" | n == "NSMutableSet" then do
      p[1] = "TABLE"; p[3] = n; l = .array~new
      do i = 1 to o~data~keys~items; v = .nil; if n~right(3) \== "Set" then v = self~packed(o~data~values[i], seen); l~append(.array~of(self~packed(o~data~keys[i], seen), v)); end
      p[2] = l
    end
    when o~cls~builtin then self~refuse("NOT_HERE", "an archive with" self~article(n) "in it")
    otherwise do
      c = self~coder("NSKeyedArchiver"); c~data["fields"] = .directory~new; c~data["seen"] = seen
      if self~finds2(o~cls, "replacementObjectForCoder:") then do; x = self~send(.OcV~new("@", o), "replacementObjectForCoder:", .array~of(.OcV~new("@NSCoder", c)))~v; if x \== o then do; seen~remove(o); p = self~packed(x, seen); seen[o] = p; return p; end; end
      p[1] = "OBJECT"; p[2] = o~cls; p[3] = .directory~new; p[4] = self~archivedAs(o~cls)
      c = self~coder("NSKeyedArchiver"); c~data["fields"] = p[3]; c~data["seen"] = seen
      self~send(.OcV~new("@", o), "encodeWithCoder:", .array~of(.OcV~new("@NSCoder", c)))
    end
  end
  return p
::method unpacked private unguarded
  use strict arg p, made
  if p == .nil then return .nil
  if made~hasIndex(p) then return made[p]
  select case p[1]
    when "CLASS" then return p[2]
    when "TEXT" then o = self~newString(p[2], p[3])
    when "NUMBER" then o = self~newNumber(p[2])
    when "NULL" then return self~xc_nsnull_null(.nil, .nil)~v
    when "DATA" then o = self~dataOf(p[2], p[3])~v
    when "DATE" then do; o = self~create("NSDate"); o~data = p[2]; end
    when "LIST" then do; a = .array~new; do x over p[2]; a~append(self~unpacked(x, made)); end; o = self~newArrayObject(a, p[3]); end
    when "TABLE" then do
      o = self~create(p[3]); o~data = .OcTable~new(self)
      do x over p[2]; k = self~unpacked(x[1], made); if p[3]~right(3) == "Set" then self~setAdd(o, k); else self~tablePut(o, k, self~unpacked(x[2], made)); end
    end
    otherwise do
      a = self~send(.OcV~new("#", self~archivedFrom(p)), "alloc", .array~new); if a~v == .nil then return .nil
      made[p] = a~v; made[.OcMirror]~append(p); self~keep(a~v)                         /* two that name each other */
      c = self~coder("NSKeyedUnarchiver"); c~data["fields"] = p[3]; c~data["made"] = made
      b = self~send(a, "initWithCoder:", .array~of(.OcV~new("@NSCoder", c)))
      if \self~arc then do                                 /* what init and awakeAfterUsingCoder: answer is theirs to give: one count, let go with the pool */
        if b~v \== .nil then if self~finds2(b~v~cls, "awakeAfterUsingCoder:") then b = self~send(b, "awakeAfterUsingCoder:", .array~of(.OcV~new("@NSCoder", c)))
        if b~v \== a~v then do; if b~v \== .nil then self~keep(b~v); self~drop(a~v); end; made[p] = b~v; if b~v \== .nil then self~drop(b~v); return b~v      /* the count of the table goes over to it */
      end
      if b~v \== a~v then do; self~keep(b~v); self~drop(a~v); made[p] = b~v; end
      if b~v \== .nil then if self~finds2(b~v~cls, "awakeAfterUsingCoder:") then do; x = self~send(b, "awakeAfterUsingCoder:", .array~of(.OcV~new("@NSCoder", c))); if x~v \== b~v then do; self~keep(x~v); self~drop(b~v); made[p] = x~v; b = x; end; end
      return b~v
    end
  end
  if wordpos(p[1], "DATA NUMBER") = 0 then self~fresh(o)               /* those two are given away already */
  made[p] = o; made[.OcMirror]~append(p); self~keep(o); return o
::method archive private unguarded
  expose archives
  use strict arg o
  return self~archiveOf(self~packed(o, .identityTable~new))
::method archiveOf unguarded
  expose archives
  use strict arg p
  if \var("archives") then archives = .array~new; archives~append(p)
  return self~dataOf("bplist00" || archives~items~d2c(8), "NSData")
::method xc_nskeyedarchiver_archivedDataWithRootObject_ unguarded
  use strict arg c, args
  self~archiving(.false); return self~archive(args[1]~v)
::method xc_nskeyedarchiver_archivedDataWithRootObject_requiringSecureCoding_error_ unguarded
  use strict arg c, args
  self~archiving(self~truth(args[2])); d = self~archive(args[1]~v); w = self~archiveFault; if w == "" then return d
  self~failed(args[3], "NSCocoaErrorDomain", 4866, w); return .OcV~new("@NSData", .nil)
::method looksInto unguarded                               /* the program reads the bytes of some data: are they those of an archive? */
  use strict arg o
  if o~data~length = 16 then if o~data~string~left(8) == "bplist00" then self~note("ARCHIVE_BYTES", "the bytes of an archive are made up here: they can be stored and read back, but their number and what stands in them say nothing, and two archives of one thing differ")
::method fromArchive private unguarded              /* the pack, or .nil */
  expose archives
  use strict arg d
  if d == .nil then return .nil
  s = d~data~string; if s~left(8) \== "bplist00" | s~length \= 16 | \var("archives") then return .nil
  n = s~substr(9)~c2d; if n < 1 | n > archives~items then return .nil
  return .array~of(archives[n])
::method fromPack private unguarded
  use strict arg p
  made = .identityTable~new; made[.OcMirror] = .array~new          /* in their order: a run is the same every time */
  o = self~unpacked(p, made)
  self~keep(o); do k over made[.OcMirror]; self~drop(made[k]); end
  self~later(o); return .OcV~new("@", o)
::method xc_nskeyedunarchiver_unarchiveObjectWithData_ unguarded
  use strict arg c, args
  if args[1]~v == .nil then return self~nilObject
  p = self~fromArchive(args[1]~v)
  if p == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSKeyedUnarchiver initForReadingWithData:]: incomprehensible archive")
  p = p[1]; if p \== .nil then if p[1] == "FIELDS" then do; f = p[2]; p = .nil; if f~hasIndex("root") then p = f["root"]; end
  self~reading(.false, .false); return self~fromPack(p)
::method checkedOut private unguarded
  use strict arg classes, d, e
  p = self~fromArchive(d)
  if p == .nil then do; self~failed(e, "NSCocoaErrorDomain", 4864, "The data couldn’t be read because it isn’t in the correct format."); return self~nilObject; end
  p = p[1]; if p \== .nil then if p[1] == "FIELDS" then do; f = p[2]; p = .nil; if f~hasIndex("root") then p = f["root"]; end
  self~reading(.true, .true); w = self~strangers(p, classes, "root"); if w \== "" then do; self~failed(e, "NSCocoaErrorDomain", 4864, w); return self~nilObject; end
  x = self~fromPack(p); w = self~archiveFault; if w \== "" then do; self~failed(e, "NSCocoaErrorDomain", 4864, w); return self~nilObject; end; if x~v == .nil then return x
  return x
::method xc_nskeyedunarchiver_unarchivedObjectOfClass_fromData_error_ unguarded
  use strict arg c, args
  return self~checkedOut(.array~of(args[1]~v), args[2]~v, args[3])
::method xc_nskeyedunarchiver_unarchivedObjectOfClasses_fromData_error_ unguarded
  use strict arg c, args
  return self~checkedOut(args[1]~v~data~keys~copy, args[2]~v, args[3])
::method putField private unguarded
  use strict arg o, x, key, t
  o~data["fields"][self~text(key~v)] = .array~of("V", .OcV~new(t, self~convert(x, t))); return self~void
::method xi_nskeyedarchiver_encodeObject_forKey_ unguarded
  use strict arg o, args
  o~data["fields"][self~text(args[2]~v)] = self~packed(args[1]~v, o~data["seen"]); return self~void
::method xi_nskeyedarchiver_encodeConditionalObject_forKey_ unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "encodeConditionalObject:, which keeps an object only if somebody else does")
::method xi_nskeyedarchiver_encodeInt_forKey_ unguarded
  use strict arg o, args
  return self~putField(o, args[1], args[2], "int")
::method xi_nskeyedarchiver_encodeInt32_forKey_ unguarded
  use strict arg o, args
  return self~putField(o, args[1], args[2], "int")
::method xi_nskeyedarchiver_encodeInteger_forKey_ unguarded
  use strict arg o, args
  return self~putField(o, args[1], args[2], "long")
::method xi_nskeyedarchiver_encodeInt64_forKey_ unguarded
  use strict arg o, args
  return self~putField(o, args[1], args[2], "long")
::method xi_nskeyedarchiver_encodeDouble_forKey_ unguarded
  use strict arg o, args
  return self~putField(o, args[1], args[2], "double")
::method xi_nskeyedarchiver_encodeFloat_forKey_ unguarded
  use strict arg o, args
  return self~putField(o, args[1], args[2], "float")
::method xi_nskeyedarchiver_encodeBool_forKey_ unguarded
  use strict arg o, args
  return self~putField(o, args[1], args[2], "bool")
::method xi_nskeyedarchiver_allowsKeyedCoding unguarded
  use strict arg o, args
  return self~bool(.true)
::method takeField private unguarded
  use strict arg o, key, t
  k = self~text(key~v); f = o~data["fields"]
  if \f~hasIndex(k) then return .OcV~new(t, 0)
  p = f[k]; if p == .nil then return .OcV~new(t, 0)
  if p[1] == "V" then x = p[2]; else if p[1] == "NUMBER" then x = p[2]; else self~throwNew("NSInvalidUnarchiveOperationException", "*** -[NSKeyedUnarchiver decode" || t || "ForKey:]: value for key (" || k || ") is not a number")
  return .OcV~new(t, self~convert(x, t))
::method xi_nskeyedunarchiver_decodeObjectForKey_ unguarded
  use strict arg o, args
  k = self~text(args[1]~v); f = o~data["fields"]
  if \f~hasIndex(k) then return self~nilObject
  p = f[k]; if p == .nil then return self~nilObject
  if p[1] == "V" then return self~numberOf(p[2]~t, p[2]~v)
  return .OcV~new("@", self~unpacked(p, o~data["made"]))
::method xi_nskeyedunarchiver_decodeObjectOfClass_forKey_ unguarded
  use strict arg o, args
  return self~decodeAs(o, .array~of(args[1]~v), args[2])
::method xi_nskeyedunarchiver_decodeObjectOfClasses_forKey_ unguarded
  use strict arg o, args
  return self~decodeAs(o, args[1]~v~data~keys~copy, args[2])
::method decodeAs private unguarded
  use strict arg o, classes, key
  if \self~readingSafely(o) then return self~xi_nskeyedunarchiver_decodeObjectForKey_(o, .array~of(key))      /* without secure coding the classes are not looked at */
  k = self~text(key~v); f = o~data["fields"]; if f~hasIndex(k) then do; w = self~strangers(f[k], classes, k); if w \== "" then return self~decodeFails(o, w); end
  x = self~xi_nskeyedunarchiver_decodeObjectForKey_(o, .array~of(key)); if x~v == .nil then return x
  return x
::method xi_nskeyedunarchiver_decodeIntForKey_ unguarded
  use strict arg o, args
  return self~takeField(o, args[1], "int")
::method xi_nskeyedunarchiver_decodeInt32ForKey_ unguarded
  use strict arg o, args
  return self~takeField(o, args[1], "int")
::method xi_nskeyedunarchiver_decodeIntegerForKey_ unguarded
  use strict arg o, args
  return self~takeField(o, args[1], "long")
::method xi_nskeyedunarchiver_decodeInt64ForKey_ unguarded
  use strict arg o, args
  return self~takeField(o, args[1], "long")
::method xi_nskeyedunarchiver_decodeDoubleForKey_ unguarded
  use strict arg o, args
  return self~takeField(o, args[1], "double")
::method xi_nskeyedunarchiver_decodeFloatForKey_ unguarded
  use strict arg o, args
  return self~takeField(o, args[1], "float")
::method xi_nskeyedunarchiver_decodeBoolForKey_ unguarded
  use strict arg o, args
  return self~takeField(o, args[1], "bool")
::method xi_nskeyedunarchiver_containsValueForKey_ unguarded
  use strict arg o, args
  return self~bool(o~data["fields"]~hasIndex(self~text(args[1]~v)))
::method xi_nskeyedunarchiver_allowsKeyedCoding unguarded
  use strict arg o, args
  return self~bool(.true)

/* ---- numbers as the bytes they are, the lowest first ---- */
::method bytesOf private unguarded
  use strict arg x                        /* a value of a number type */
  z = self~evSize(x~t); v = x~v
  if x~t == "double" | x~t == "float" then v = self~ieee(v, x~t)
  else if v < 0 then v = v + 256 ** z
  return v~d2c(z)~reverse
::method ofBytes private unguarded
  use strict arg s, t
  if t == "double" | t == "float" then return self~unieee(s~reverse~c2d, t)
  if t == "bool" then return s~c2d \= 0
  if t~left(1) == "u" then return s~reverse~c2d
  return s~reverse~c2d(s~length)
::method ieee private unguarded
  use strict arg x, t
  numeric digits 420
  many = 52; top = 1023; if t == "float" then do; many = 23; top = 127; end
  k = wordpos(x, "INF -INF NAN -0")                          /* all ones and nothing; all ones and a bit; the sign alone */
  if k > 0 then return word(((2 * top + 1) * 2 ** many)~format(, 0) ((4 * top + 3) * 2 ** many)~format(, 0) ((2 * top + 1) * 2 ** many + 2 ** (many - 1))~format(, 0) ((2 * top + 2) * 2 ** many)~format(, 0), k)
  if x = 0 then return 0
  s = 0; if x < 0 then do; s = 1; x = -x; end
  e = 0
  do while x >= 2; x = x / 2; e = e + 1; end
  do while x < 1; x = x * 2; e = e - 1; end
  if e < 1 - top then do; numeric digits 1100; do e = e to -top; x = x / 2; end; return s * (2 * top + 2) * 2 ** many + (x * 2 ** many)~format(, 0); end
  numeric digits 60
  return (s * (2 * top + 2) + e + top) * 2 ** many + format((x - 1) * 2 ** many, , 0) % 1
::method unieee private unguarded
  use strict arg b, t
  many = 52; top = 1023; if t == "float" then do; many = 23; top = 127; end
  m = b // 2 ** many; r = b % 2 ** many; e = r // (2 * top + 2); s = r % (2 * top + 2)
  if e = 2 * top + 1 then do; if m > 0 then return "NAN"; if s then return "-INF"; return "INF"; end
  if e = 0 & m = 0 then do; if s then return "-0"; return 0; end
  numeric digits 1100
  if e = 0 then do; x = m / 2 ** many / 2 ** (top - 1); if s then x = -x; return .OcFloat~round(x, many + 1); end
  x = (1 + m / 2 ** many) * 2 ** (e - top); if s then x = -x
  return .OcFloat~round(x, many + 1)
/* n bytes read from, or written to, a run of numbers */
::method plainRun private unguarded
  use strict arg q, n
  if \q~isA(.OcPtr) then return .false
  if q~isA(.OcRaw) | q~at > q~cells~items then return .false
  return self~number(q~cells[q~at]~t)
::method takeBytes private unguarded
  use strict arg q, n
  r = .mutableBuffer~new; i = q~at
  do while r~length < n
    if i > q~cells~items then self~refuse("OUT_OF_BOUNDS", n "bytes from" q~cells[q~at]~name || ", which has" r~length)
    r~append(self~bytesOf(.OcV~new(q~cells[i]~t, self~load(q~cells[i])~v))); i = i + 1
  end
  return r~string~left(n)
::method putBytes private unguarded
  use strict arg q, s
  i = q~at; p = 1
  do while p <= s~length
    if i > q~cells~items then self~refuse("OUT_OF_BOUNDS", s~length "bytes written to" q~cells[q~at]~name || ", which has room for" p - 1)
    c = q~cells[i]; z = self~evSize(c~t); w = s~substr(p, min(z, s~length - p + 1))
    if w~length < z then w = w || self~bytesOf(.OcV~new(c~t, self~load(c)~v))~substr(w~length + 1)
    self~store(c, .OcV~new(c~t, self~ofBytes(w, c~t))); i = i + 1; p = p + z
  end
::method bytesAt unguarded
  use strict arg p, n
  q = p~v
  if n > 0 then if self~plainRun(q, n) then if self~evSize(q~cells[q~at]~t) > 1 then return self~takeBytes(q, n)
  return self~bytesAt:super(p, n)
::method xi_nsdata_getBytes_length_ unguarded
  use strict arg o, args
  q = args[1]~v
  if self~plainRun(q, 1) then if self~evSize(q~cells[q~at]~t) > 1 then do; self~putBytes(q, o~data~string~left(min(o~data~length, self~convert(args[2], "ulong")))); return self~void; end
  return self~xi_nsdata_getBytes_length_:super(o, args)
::method e_memcpy unguarded
  use strict arg a, who = "memcpy"
  x = a[1]~v; y = a[2]~v; n = self~convert(a[3], "ulong")
  if n > 0 & self~plainRun(x, n) & self~plainRun(y, n) then if x~cells[x~at]~t \== y~cells[y~at]~t then do; self~putBytes(x, self~takeBytes(y, n)); return .OcV~new("^void", x); end
  return self~e_memcpy:super(a, who)

/* ---- the runtime's lists ---- */
::constant mirrorNames "class_copyIvarList class_copyMethodList class_copyPropertyList class_getProperty class_getInstanceVariable class_conformsToProtocol class_addIvar ivar_getName ivar_getTypeEncoding property_getName property_getAttributes object_getIvar object_setIvar object_setClass method_getTypeEncoding method_getNumberOfArguments objc_allocateClassPair objc_registerClassPair objc_lookUpClass sel_getUid class_isMetaClass class_createInstance"
::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~mirrorNames) > 0 then return .true
  return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if wordpos(w, self~mirrorNames) = 0 then return self~callC:super(w, nodes)
  a = .array~new; do x over nodes; a~append(self~eval(x)); end
  if a~items < word("2 2 2 2 2 2 5 1 1 1 1 2 3 2 1 1 3 1 1 1 1", wordpos(w, self~mirrorNames)) then self~refuse("ARGUMENTS", w "is given" a~items "argument(s)")
  j = self~keepJournal
  if j then do x over a; self~markTouched(x~v); end
  v = self~sendWith("m_" || w, .array~of(a))
  if j then do x over a; self~markTouched(x~v); end
  return v
::method copyList private unguarded               /* memory the caller frees, a zero at its end */
  use strict arg l, type, count, who
  if count~v \== .nil then self~store(self~pointed(count), .OcV~new("uint", l~items))
  if l~items = 0 then return .OcV~new("^" || type, .nil)
  r = self~grant(8 * (l~items + 1), .true, who); p = self~shaped(r~v, "^" || type)
  do i = 1 to l~items; p~cells[i]~v = l[i]; p~cells[i]~set = .true; end
  return .OcV~new("^" || type, p)
::method ivarRef private unguarded
  use strict arg c, v
  if v~items > 5 then if v[6] > 0 then return .OcMethodRef~new(c, v[1], v[2], "b" || v[6])
  return .OcMethodRef~new(c, v[1], v[2], self~encodedAs(self~saidOf(v[2], v[3]), 2))
::method m_class_copyIvarList private unguarded
  use strict arg a
  l = .array~new; c = self~classArg(a[1]); do v over c~ivars; l~append(self~ivarRef(c, v)); end
  return self~copyList(l, "V", a[2], "class_copyIvarList")
::method m_class_copyMethodList private unguarded
  use strict arg a
  l = .array~new; c = self~classArg(a[1])
  if c~builtin then self~refuse("NOT_HERE", "the list of methods of" c~name)
  do x over c~islots; if x[1]~hasIndex(x[2]) then l~append(.OcMethodRef~new(c, x[1], x[2])); end
  do v over c~ivars                                     /* what ARC writes to let the ivars go is a method too */
    if v[4] | v[5] | (v[2] == "#" & self~arc & \v[3]~hasIndex("__unsafe_unretained")) then do; m = .OcDef~new(".cxx_destruct", "native", "void", .array~new, .nil, 0); m~cls = c~name; l~append(.OcMethodRef~new(c, c~imeth, ".cxx_destruct", m)); leave; end
  end
  if c~islots~items > 1 then self~note("METHOD_ORDER", "class_copyMethodList gives the methods in no promised order: here what was added last, the categories from the last one, then the class as it was written")
  return self~copyList(l, "M", a[2], "class_copyMethodList")
::method propsOf private unguarded
  use strict arg c
  l = .array~new; do p over c~props~allItems; l~append(p); end
  if c~rootAt > 0 then do i = 1 to 4                        /* the protocol NSObject has four of its own */
    n = word("hash superclass description debugDescription", i); if c~props~hasIndex(n) then iterate
    p = .directory~new; p["name"] = n; p["at"] = c~rootAt + i / 9; p["type"] = word("ulong # @NSString @NSString", i); p["getter"] = n; p["setter"] = ""; p["readonly"] = .true; p["atomic"] = .true; p["dynamic"] = .false
    p["rule"] = word("assign assign copy copy", i); a = .directory~new; a["readonly"] = 1; if i > 2 then a["copy"] = 1; s = .directory~new; s["attrs"] = a; p["said"] = s; l~append(p)
  end
  return l~sortWith(.OcByAt~new)
::method m_class_copyPropertyList private unguarded
  use strict arg a
  return self~copyList(self~propsOf(self~classArg(a[1])), "Y", a[2], "class_copyPropertyList")
::method m_class_getProperty private unguarded
  use strict arg a
  if self~isNull(a[1]) | a[2]~v == .nil then return .OcV~new("Y", .nil)
  c = self~classArg(a[1]); n = self~cText(a[2]~v)
  do while c \== .nil; if c~props~hasIndex(n) then return .OcV~new("Y", c~props[n]); c = c~up; end
  return .OcV~new("Y", .nil)
::method m_class_getInstanceVariable private unguarded
  use strict arg a
  if self~isNull(a[1]) | a[2]~v == .nil then return .OcV~new("V", .nil)
  c = self~classArg(a[1]); n = self~cText(a[2]~v)
  do while c \== .nil; do v over c~ivars; if v[1] == n then return .OcV~new("V", self~ivarRef(c, v)); end; c = c~up; end
  return .OcV~new("V", .nil)
::method m_class_conformsToProtocol private unguarded
  use strict arg a
  if self~isNull(a[1]) | a[2]~v == .nil then return self~bool(.false)
  return self~bool(self~classArg(a[1])~protocols~hasIndex(a[2]~v))
::method notNull private unguarded
  use strict arg x, who
  if x~v == .nil then self~refuse("NULL_POINTER", who "is given NULL")
  return x~v
::method m_ivar_getName private unguarded
  use strict arg a
  return .OcV~new("cstr", self~notNull(a[1], "ivar_getName")[2])
::method m_ivar_getTypeEncoding private unguarded
  use strict arg a
  v = self~notNull(a[1], "ivar_getTypeEncoding"); if v~items > 3 then return .OcV~new("cstr", v[4]); return .OcV~new("cstr", self~encoded(v[3], 2))
::method m_property_getName private unguarded
  use strict arg a
  return .OcV~new("cstr", self~notNull(a[1], "property_getName")["name"])
::method m_property_getAttributes private unguarded
  use strict arg a
  p = self~notNull(a[1], "property_getAttributes"); x = p["type"]; if p["said"]["attrs"]~hasIndex("=said") then x = p["said"]["attrs"]["=said"]; s = "T" || self~encodedAs(x, .true)
  if p["said"]["attrs"]~hasIndex("=may") then s = s || ",?"
  if p["readonly"] then s = s || ",R"
  if p["rule"] == "copy" then s = s || ",C"
  if p["rule"] == "strong" | p["type"]~left(1) == "#" & self~arc & p["rule"] == "assign" then if \p["readonly"] | p["said"]["attrs"]~hasIndex("retain") then s = s || ",&"
  if p["rule"] == "weak" then s = s || ",W"
  if p["dynamic"] then s = s || ",D"
  if \p["atomic"] then s = s || ",N"
  if p["getter"] \== p["name"] then s = s || ",G" || p["getter"]
  u = "set" || p["name"]~left(1)~upper || p["name"]~substr(2) || ":"
  if p["setter"] \== u & p["setter"] \== "" then s = s || ",S" || p["setter"]
  if p["ivar"] \== .nil then s = s || ",V" || p["ivar"]
  return .OcV~new("cstr", s)
::method ivarOf private unguarded
  use strict arg o, i, who
  if o == .nil | i == .nil then return .nil
  self~living(o); if \o~isA(.OcObject) then self~refuse("TYPE", who "wants an object")
  if \o~ivars~hasIndex(i[2]) then self~refuse("TYPE", self~article(o~cls~name) "has no ivar" i[2])
  return o~ivars[i[2]]
::method m_object_getIvar private unguarded
  use strict arg a
  c = self~ivarOf(a[1]~v, a[2]~v, "object_getIvar"); if c == .nil then return self~nilObject
  if \self~objectType(c~t) then self~refuse("UNSUPPORTED", "object_getIvar on" c~name || ", which is no object:" self~words(c~t))
  return self~load(c)
::method m_object_setIvar private unguarded
  use strict arg a
  c = self~ivarOf(a[1]~v, a[2]~v, "object_setIvar"); if c == .nil then return self~void
  if \self~objectType(c~t) then self~refuse("UNSUPPORTED", "object_setIvar on" c~name || ", which is no object:" self~words(c~t))
  self~store(c, a[3]); return self~void
::method m_object_setClass private unguarded
  use strict arg a
  o = a[1]~v; if o == .nil then return .OcV~new("#", .nil)
  self~living(o); c = self~classArg(a[2]); old = o~cls
  if old~builtin | c~builtin & c~name \== "NSObject" then self~refuse("UNSUPPORTED", "object_setClass with a class of Foundation")
  d = c; do while d \== .nil; do v over d~ivars; if \o~ivars~hasIndex(v[1]) then self~refuse("OUT_OF_BOUNDS", c~name "has an ivar" v[1] "for which" self~article(old~name) "has no room"); end; d = d~up; end
  o~cls = c; return .OcV~new("#", old)
::method m_method_getTypeEncoding private unguarded
  use strict arg a
  return .OcV~new("cstr", self~typeText(self~implOf(self~notNull(a[1], "method_getTypeEncoding"))))
::method typeText unguarded
  use strict arg m
  l = self~typesOf(m); n = 0; s = ""; as = l~copy
  if m~kind \== "native" & m~kind \== "imp" then do; if m~as \== "" then as[1] = m~as; do i = 1 to m~params~items; as[i + 3] = self~saidOf(l[i + 3], m~params[i][3]); end; end
  do i = 2 to l~items; s = s || self~spelt2(as[i]) || n; w = self~evSize(l[i]); if self~whole(l[i]) then w = max(4, w); n = n + w; end
  return self~spelt2(as[1]) || n || s
::method m_method_getNumberOfArguments private unguarded
  use strict arg a
  return .OcV~new("uint", self~typesOf(self~implOf(self~notNull(a[1], "method_getNumberOfArguments")))~items - 1)
::method m_objc_allocateClassPair private unguarded
  use strict arg a
  n = self~cText(a[2]~v); if self~classKnown(n) \== .nil then return .OcV~new("#", .nil)
  up = self~classArg(a[1]); if up~builtin & wordpos(up~name, "NSObject NSOperation NSThread") = 0 then self~refuse("UNSUPPORTED", "a class of one's own under" up~name)
  return .OcV~new("#", .OcClass~new(n, up, .false))
::method m_objc_registerClassPair private unguarded
  use strict arg a
  c = self~classArg(a[1]); if self~classKnown(c~name) \== .nil then self~refuse("TYPE", "the class" c~name "is registered already")
  self~addClass(c); return self~void
::method m_class_addIvar private unguarded
  use strict arg a
  c = self~classArg(a[1]); if self~classKnown(c~name) \== .nil then return self~bool(.false)
  n = self~cText(a[2]~v); do v over c~ivars; if v[1] == n then return self~bool(.false); end
  t = self~decoded(self~cText(a[5]~v)); if t~items = 0 then self~refuse("UNSUPPORTED", "an ivar without a type")
  c~ivars~append(.array~of(n, t[1], .set~new, self~objectType(t[1]) & self~arc, .false))
  return self~bool(.true)
::method m_objc_lookUpClass private unguarded
  use strict arg a
  return .OcV~new("#", self~classKnown(self~cText(a[1]~v)))
::method m_sel_getUid private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new(":", .nil)
  return .OcV~new(":", self~cText(a[1]~v))
::method m_class_isMetaClass private unguarded
  use strict arg a
  if self~isNull(a[1]) then return self~bool(.false)
  return self~bool(a[1]~v~isA(.OcMeta))

::class OcByAt
::constant module_version "0.37"
::constant module_lastChanged "2026-12-29"
::method compare unguarded
  use strict arg a, b
  return (a["at"] - b["at"])~sign

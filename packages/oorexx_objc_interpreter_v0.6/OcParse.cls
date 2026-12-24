/* OcParse.cls -- Objective-C tokens to a tree.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Types are strings: int uint short ushort char uchar long ulong bool float
 *  double void; @ (id), @Name, # (Class), : (SEL), cstr (char *), ^T
 *  (pointer), ?R (block answering R), {Name} (struct), [n]T (array).
 */
::requires "OcLex.cls"

::class OcN public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute k
::attribute line
::attribute a
::attribute b
::attribute c
::attribute d
::method init
  expose k line a b c d
  use strict arg k, line, a = "", b = "", c = "", d = ""

/* what a function takes; more: it ends with ... */
::class OcParams public subclass Array
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute more
::method init
  expose more
  more = .false; self~init:super

/* a method or a function */
::class OcDef public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute name
::attribute kind          /* code getter setter */
::attribute ret
::attribute params        /* arrays of type, name */
::attribute body
::attribute cls
::attribute line
::attribute prop
::method init
  expose name kind ret params body cls line prop
  use strict arg name, kind, ret, params, body, line
  cls = .nil; prop = .nil
::method more                        /* takes any number after the named ones */
  expose params
  if params~isA(.OcParams) then return params~more
  return .false

::class OcClassDecl public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute name
::attribute superName
::attribute declared
::attribute implemented
::attribute ivars
::attribute props
::attribute protocols
::attribute imeth
::attribute cmeth
::attribute synth
::attribute dynamic
::attribute promised
::attribute line
::method init
  expose name superName declared implemented ivars props protocols imeth cmeth synth dynamic promised line
  use strict arg name, line
  superName = ""; declared = .false; implemented = .false
  ivars = .array~new; props = .array~new; protocols = .set~new
  imeth = .directory~new; cmeth = .directory~new; synth = .directory~new; dynamic = .set~new; promised = .directory~new

::class OcParse public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute classes get
::attribute functions get
::attribute globals get
::attribute enums get
::attribute structs get
::attribute protocols get
::attribute arc get

::constant foundation "NSObject NSString NSMutableString NSNumber NSArray NSMutableArray NSDictionary NSMutableDictionary NSSet NSMutableSet NSException NSError NSNull NSAutoreleasePool NSCharacterSet NSEnumerator NSZone NSProxy NSValue NSData NSMutableData NSDate NSSortDescriptor NSPredicate NSNotification NSNotificationCenter NSLock NSRecursiveLock NSRunLoop NSThread NSOperationQueue NSIndexSet NSMutableIndexSet NSCountedSet NSOrderedSet NSMutableOrderedSet NSUserDefaults NSUUID NSProcessInfo NSNumberFormatter NSDecimalNumber NSJSONSerialization NSFileHandle NSFileManager NSScanner NSRegularExpression NSTextCheckingResult NSTimeZone NSLocale NSDateFormatter NSCalendar NSDateComponents NSOperation NSBlockOperation OS_dispatch_queue OS_dispatch_group OS_dispatch_semaphore"

::method init
  expose T p types classes functions globals enums structs protocols arc uses names gotos labels
  use strict arg tokens
  T = tokens; p = 1; uses = .nil; gotos = .nil; labels = .nil
  classes = .directory~new; functions = .directory~new; globals = .array~new; enums = .directory~new
  structs = .directory~new; protocols = .directory~new; names = .array~new
  types = .directory~new
  do w over "void=void int=int BOOL=bool bool=bool _Bool=bool char=char short=short long=long float=float double=double signed=int unsigned=uint id=@ instancetype=@ Class=# SEL=: NSInteger=long NSUInteger=ulong CGFloat=double NSTimeInterval=double unichar=ushort size_t=ulong int8_t=char uint8_t=uchar int16_t=short uint16_t=ushort int32_t=int uint32_t=uint int64_t=long uint64_t=ulong NSComparisonResult=long NSComparator=?long NSRange={NSRange} CGPoint={CGPoint} NSPoint={CGPoint} CGSize={CGSize} NSSize={CGSize} CGRect={CGRect} NSRect={CGRect}"~makeArray(" ")
    parse var w a "=" b; types[a] = b
  end
  do c over self~foundation~makeArray(" "); types[c] = "C:" || c; end
  types["dispatch_once_t"] = "long"
  do w over "dispatch_queue_t=@ dispatch_group_t=@ dispatch_semaphore_t=@ dispatch_time_t=ulong dispatch_block_t=?void dispatch_queue_attr_t=long Method=M IMP=!@ objc_AssociationPolicy=ulong NSKeyValueObservingOptions=ulong NSKeyValueChange=ulong NSKeyValueChangeKey=@NSString NSNotificationName=@NSString NSStringEncoding=ulong NSErrorDomain=@NSString CFTypeRef=^void CFStringRef=@NSString NSErrorUserInfoKey=@NSString va_list=^va fpos_t=long FILE=FILE time_t=long ssize_t=long clock_t=ulong intptr_t=long uintptr_t=ulong NSStringCompareOptions=ulong NSEnumerationOptions=ulong NSStringEnumerationOptions=ulong NSJSONWritingOptions=ulong NSJSONReadingOptions=ulong NSNumberFormatterStyle=ulong NSSortOptions=ulong NSRegularExpressionOptions=ulong NSMatchingOptions=ulong NSMatchingFlags=ulong NSCalendarUnit=ulong NSCalendarIdentifier=@NSString NSSearchPathDirectory=ulong NSQualityOfService=long NSDecimal=@ NSRangePointer=^{NSRange} NSZonePointer=^void"~makeArray(" ")
    parse var w n "=" v; types[n] = v
  end
  structs["NSRange"] = .array~of(.array~of("ulong", "location"), .array~of("ulong", "length"))
  structs["CGPoint"] = .array~of(.array~of("double", "x"), .array~of("double", "y"))
  structs["CGSize"] = .array~of(.array~of("double", "width"), .array~of("double", "height"))
  structs["CGRect"] = .array~of(.array~of("{CGPoint}", "origin"), .array~of("{CGSize}", "size"))
  do w over "NO=0 YES=1 false=0 true=1 NSOrderedAscending=-1 NSOrderedSame=0 NSOrderedDescending=1"~makeArray(" ")
    parse var w a "=" b; enums[a] = b
  end
  protocols["NSCopying"] = .array~of(.set~new, .set~of("copyWithZone:")); protocols["NSObject"] = .array~of(.set~new, .set~new)
  protocols["NSMutableCopying"] = .array~of(.set~new, .set~new); protocols["NSFastEnumeration"] = .array~of(.set~new, .set~new); protocols["NSCoding"] = .array~of(.set~new, .set~new)
  /* retain, release or autorelease sent anywhere: the retain counts are the author's */
  arc = .true
  do i = 2 to T~items - 1
    if T[i]~k == "id" & T[i + 1]~v == "]" & T[i + 1]~k == "op" then if wordpos(T[i]~v, "retain release autorelease retainCount drain") > 0 then arc = .false
    if T[i]~v == "dealloc" & T[i + 1]~v == "]" then if T[i - 1]~v == "super" then arc = .false
  end
  self~program

::method fail private
  expose T p
  use strict arg what, code = "PARSE"
  .OcRefusal~at(code, T[min(p, T~items)]~line, what)

::method is private
  expose T p
  use strict arg v
  return T[p]~v == v & wordpos(T[p]~k, "op at id") > 0

::method ahead private
  expose T p
  use strict arg n, v
  if p + n > T~items then return .false
  return T[p + n]~v == v & wordpos(T[p + n]~k, "op at id") > 0

::method take private
  expose T p
  t1 = T[p]
  if t1~k \== "end" then p = p + 1
  return t1

::method accept private
  expose p
  use strict arg v
  if \self~is(v) then return .false
  p = p + 1
  return .true

::method need private
  expose T p
  use strict arg v
  if \self~accept(v) then do
    f = T[p]~v; if T[p]~k == "end" then f = "the end of the text"
    self~fail("expected" v "and found" f)
  end

::method ident private
  expose T p
  if T[p]~k \== "id" then self~fail("expected a name and found" T[p]~v)
  p = p + 1
  return T[p - 1]~v

/* ---- types ---- */
::method isType private
  expose T p types
  use strict arg at = (p)
  if at > T~items then return .false
  if T[at]~k \== "id" then return .false
  v = T[at]~v
  if types~hasIndex(v) then do
    if types[v]~left(2) == "C:" then if at < T~items then if T[at + 1]~v == "." & T[at + 1]~k == "op" then return .false
    return .true
  end
  return wordpos(v, "struct union enum const static extern volatile register inline __weak __strong __block __unsafe_unretained __autoreleasing nullable nonnull _Nullable _Nonnull __nullable __nonnull __kindof typeof __typeof __typeof__ __auto_type") > 0

/* the words before a declarator: (type, attributes) */
::method specifiers private
  expose T p types structs enums
  attrs = .set~new; base = ""; uns = .false; longs = 0
  do forever
    if T[p]~k \== "id" then leave
    v = T[p]~v
    select
      when wordpos(v, "const static extern volatile register inline __weak __strong __block __unsafe_unretained __autoreleasing nullable nonnull _Nullable _Nonnull __nullable __nonnull __kindof") > 0 then do; attrs~put(v); p = p + 1; iterate; end
      when (v == "struct" | v == "union") & base == "" then do; p = p + 1; base = self~structType; end
      when wordpos(v, "typeof __typeof __typeof__ __auto_type") > 0 & base == "" then do
        p = p + 1; base = "auto"                          /* the type of what it is given first */
        if v \== "__auto_type" then do; self~need("("); n = self~ident; self~need(")"); if n == "self" then base = "@"; end
      end
      when v == "enum" & base == "" then do; p = p + 1; self~enumBody; base = "int"; end
      when v == "unsigned" then do; uns = .true; p = p + 1; if base == "" then base = "int"; iterate; end
      when v == "signed" then do; p = p + 1; if base == "" then base = "int"; iterate; end
      when v == "long" then do; longs = longs + 1; p = p + 1; if base == "" | base == "int" then base = "long"; iterate; end
      when v == "int" & wordpos(base, "int long short") > 0 & (uns | longs > 0 | base == "short") then p = p + 1
      when wordpos(v, "char short") > 0 & base == "int" & uns then do; base = v; p = p + 1; end
      when types~hasIndex(v) & base == "" then do
        base = types[v]; p = p + 1
        if self~is("<") & (base~left(1) == "@" | base~left(2) == "C:" | base == "#") then self~angle
      end
      otherwise leave
    end
  end
  if base == "" then do
    if T[p]~k == "id" then self~fail("the type" T[p]~v "is not known here", "UNKNOWN_TYPE")
    self~fail("expected a type and found" T[p]~v)
  end
  if uns then base = "u" || base
  return .array~of(base, attrs)

/* <NSCopying, B>  or  <NSString *> : read past, protocols and generics */
::method angle private
  expose T p
  depth = 0
  do forever
    v = self~take
    if v~k == "end" then self~fail("a < in a type is not closed")
    if v~v == "<" then depth = depth + 1
    if v~v == ">" then depth = depth - 1
    if v~v == ">>" then depth = depth - 2
    if depth <= 0 then leave
  end

::method structType private
  expose T p structs types
  name = ""
  union = T[p - 1]~v == "union"
  if T[p]~k == "id" then name = self~ident
  if self~accept("{") then do
    if name == "" then name = "anonymous" || T[p]~line || "_" || p
    f = .array~new; structs[name] = f; groups = 0          /* it may point to itself */
    do while \self~accept("}")
      s = self~specifiers
      if self~accept(";") & s[1]~left(1) == "{" then do     /* without a name: its fields are ours */
        groups = groups + 10; if union & structs[s[1]~substr(2, s[1]~length - 2)]~items > 1 then if structs[s[1]~substr(2, s[1]~length - 2)][1][3] = 0 then self~fail("a struct without a name in a union", "UNSUPPORTED")
        do x over structs[s[1]~substr(2, s[1]~length - 2)]; g = 0; if x[3] > 0 then g = groups + x[3]; if union then g = 1; f~append(.array~of(x[1], x[2], g)); end
        iterate
      end
      do until \self~accept(",")
        d = self~declarator(s)
        f~append(.array~of(d[1], d[2], union + 0))
      end
      self~need(";")
    end
    structs[name] = f
  end
  if \structs~hasIndex(name) then self~fail("the struct" name "is not known", "UNKNOWN_TYPE")
  return "{" || name || "}"

::method enumBody private
  expose T p enums types
  if T[p]~k == "id" & \self~is("{") then do; types[T[p]~v] = "int"; p = p + 1; end
  if self~accept(":") then self~specifiers
  if \self~accept("{") then return
  next = 0
  do while \self~accept("}")
    n = self~ident
    if self~accept("=") then next = self~constant(self~ternary)
    enums[n] = next; next = next + 1
    if \self~accept(",") then do; self~need("}"); leave; end
  end

/* a whole-number constant known while reading */
::method constant private
  expose enums
  use strict arg x
  select case x~k
    when "num" then return x~b
    when "id" then if enums~hasIndex(x~a) then return enums[x~a]
    when "un" then if x~a == "-" then return -self~constant(x~b)
    when "bin" then do
      a = self~constant(x~b); b = self~constant(x~c)
      select case x~a
        when "<<" then return a * 2 ** b
        when "+" then return a + b
        when "-" then return a - b
        when "*" then return a * b
        when "|" then return a~d2x(16)~x2c~bitOr(b~d2x(16)~x2c)~c2d
        otherwise nop
      end
    end
    otherwise nop
  end
  self~fail("a constant is needed here")

/* stars, name and what follows it: (type, name). name "" where none stands */
::method declarator private
  expose T p
  use strict arg s
  type = s[1]
  type = self~stars(type, s[2])
  if self~is("(") & (self~ahead(1, "^") | self~ahead(1, "*")) then do
    fp = self~ahead(1, "*"); dims = ""
    p = p + 2
    do while T[p]~k == "id" & wordpos(T[p]~v, "const _Nullable _Nonnull __weak __strong nullable nonnull __block") > 0
      s[2]~put(T[p]~v); p = p + 1
    end
    name = ""; if T[p]~k == "id" then name = self~ident
    do while self~accept("[")
      if self~accept("]") then dims = dims || "[*]"
      else do; dims = dims || "[" || self~constant(self~ternary) || "]"; self~need("]"); end
    end
    self~need(")")
    if fp & \self~is("(") then self~fail("a pointer to an array", "UNSUPPORTED")
    self~params
    if fp then return .array~of(dims || "!" || type, name)
    return .array~of("?" || type, name)
  end
  name = ""
  if T[p]~k == "id" then name = self~ident
  dims = ""
  do while self~accept("[")
    if self~accept("]") then dims = dims || "[*]"
    else do; dims = dims || "[" || self~constant(self~ternary) || "]"; self~need("]"); end
  end
  if type~left(2) == "C:" then self~fail("an object is held by a pointer:" type~substr(3) "*" || name, "STATIC_OBJECT")
  return .array~of(dims || type, name)

::method stars private
  expose T p
  use strict arg type, attrs
  do forever
    if self~accept("*") then do
      select
        when type~left(2) == "C:" then type = "@" || type~substr(3)
        when type == "char" then type = "cstr"
        otherwise type = "^" || type
      end
    end
    else if T[p]~k == "id" & wordpos(T[p]~v, "const __weak __strong __block __autoreleasing __unsafe_unretained nullable nonnull _Nullable _Nonnull __nullable __nonnull") > 0 then do; attrs~put(T[p]~v); p = p + 1; end
    else leave
  end
  return type

/* a type in brackets, without a name */
::method typeName private
  s = self~specifiers
  d = self~declarator(s)
  return d[1]

/* ( int a, NSString *b ) */
::method params private
  expose T p
  self~need("(")
  out = .OcParams~new
  if self~accept(")") then return out
  if self~is("void") & self~ahead(1, ")") then do; p = p + 2; return out; end
  do until \self~accept(",")
    if self~accept("...") then do; out~more = .true; leave; end
    s = self~specifiers; d = self~declarator(s)
    type = d[1]
    if type~left(1) == "[" then type = "^" || type~substr(type~pos("]") + 1)
    out~append(.array~of(type, d[2], s[2]))
  end
  self~need(")")
  return out

/* ---- the file ---- */
::method program private
  expose T p types functions globals classes
  do while T[p]~k \== "end"
    if self~accept(";") then iterate
    if T[p]~k == "at" then do; self~directive; iterate; end
    if self~accept("typedef") then do; self~typedef; iterate; end
    if self~is("NS_ASSUME_NONNULL_BEGIN") | self~is("NS_ASSUME_NONNULL_END") then do; p = p + 1; iterate; end
    if self~is("NS_ENUM") | self~is("NS_OPTIONS") then self~fail("NS_ENUM without typedef")
    line = T[p]~line
    s = self~specifiers
    if self~accept(";") then iterate
    d = self~declarator(s)
    if d[2] == "" then self~fail("a declaration without a name")
    if self~is("(") then do
      ps = self~params
      if self~accept(";") then iterate
      f = .OcDef~new(d[2], "code", d[1], ps, .nil, line)
      functions[d[2]] = f
      f~body = self~body
      iterate
    end
    list = .array~new
    do forever
      x = .nil; if self~accept("=") then x = self~initializer
      list~append(.array~of(d[2], d[1], x, s[2]))
      if \self~accept(",") then leave
      d = self~declarator(s)
    end
    self~need(";")
    globals~append(.OcN~new("decl", line, list))
  end

::method typedef private
  expose T p types
  if self~is("NS_ENUM") | self~is("NS_OPTIONS") then do
    p = p + 1; self~need("(")
    s = self~specifiers; self~need(","); n = self~ident; self~need(")")
    types[n] = s[1]
    self~enumBody; self~need(";")
    return
  end
  s = self~specifiers
  do until \self~accept(",")
    save = s[1]
    if save~left(2) == "C:" & \self~is("*") then do; types[self~ident] = save; iterate; end
    d = self~declarator(s)
    types[d[2]] = d[1]
  end
  self~need(";")

::method directive private
  expose T p types classes protocols
  w = self~take~v
  select case w
    when "@class" then do
      do until \self~accept(","); n = self~ident; types[n] = "C:" || n; end
      self~need(";")
    end
    when "@import" then do until self~accept(";"); p = p + 1; end
    when "@interface" then self~interface
    when "@implementation" then self~implementation
    when "@protocol" then do
      n = self~ident
      if self~accept(";") | self~accept(",") then do
        do while \self~is(";") & T[p]~k == "id"; p = p + 1; self~accept(","); end
        self~accept(";")
        return
      end
      if self~is("<") then self~angle
      must = .set~new; may = .set~new; now = must
      do while \self~accept("@end")
        select
          when self~accept("@optional") then now = may
          when self~accept("@required") then now = must
          when self~is("-") | self~is("+") then do; m = self~methodHead; now~put(m[1]~name); self~need(";"); end
          when self~accept("@property") then self~property(.nil)
          otherwise self~fail("in a protocol:" T[p]~v)
        end
      end
      protocols[n] = .array~of(must, may)
    end
    otherwise self~fail(w "does not belong here")
  end

::method classOf private
  expose classes types T p
  use strict arg n
  if \classes~hasIndex(n) then classes[n] = .OcClassDecl~new(n, T[p]~line)
  types[n] = "C:" || n
  return classes[n]

::method protocolList private
  use strict arg c
  if \self~accept("<") then return
  do until \self~accept(","); c~protocols~put(self~ident); end
  self~need(">")

::method interface private
  expose T p types
  c = self~classOf(self~ident)
  if self~accept("(") then do
    if \self~accept(")") then do; self~ident; self~need(")"); end
  end
  else do
    c~declared = .true; c~line = T[p]~line
    if self~is("<") then do                                /* Stack<T> : its own types stand for any object */
      q = p; do while T[q]~v \== ">"; q = q + 1; end
      if T[q + 1]~v == ":" then do; do i = p + 1 to q - 1; if T[i]~k == "id" & \types~hasIndex(T[i]~v) then types[T[i]~v] = "@"; end; p = q + 1; end
    end
    if self~accept(":") then c~superName = self~ident
    else self~fail("a root class of one's own: only classes under NSObject are carried out", "UNSUPPORTED")
  end
  self~protocolList(c)
  if self~is("{") then self~ivarBlock(c)
  do while \self~accept("@end")
    select
      when self~accept("@property") then self~property(c)
      when self~is("-") | self~is("+") then do
        m = self~methodHead; self~need(";")
        c~promised[m[2] || m[1]~name] = m[1]
      end
      when self~accept("@optional") | self~accept("@required") then nop
      when self~accept(";") then nop
      otherwise self~fail("in @interface" c~name || ":" T[p]~v)
    end
  end

::method ivarBlock private
  expose T p
  use strict arg c
  self~need("{")
  do while \self~accept("}")
    if T[p]~k == "at" then do; p = p + 1; iterate; end          /* @private and its like */
    s = self~specifiers
    do until \self~accept(",")
      d = self~declarator(s); c~ivars~append(.array~of(d[2], d[1], s[2]))
    end
    self~need(";")
  end

::method property private
  expose T p
  use strict arg c
  attrs = .directory~new
  if self~accept("(") then do
    do until \self~accept(",")
      n = self~ident; v = 1
      if self~accept("=") then do; v = self~ident; if self~accept(":") then v = v || ":"; end
      attrs[n] = v
    end
    self~need(")")
  end
  s = self~specifiers
  do until \self~accept(",")
    d = self~declarator(s); a = attrs~copy
    if s[2]~hasIndex("__weak") then a["weak"] = 1
    if c \== .nil then do
      found = .false
      do q over c~props
        if q["name"] \== d[2] then iterate
        found = .true; q["attrs"] = a                  /* readwrite again in a class extension */
      end
      if \found then do
        q = .directory~new; q["name"] = d[2]; q["type"] = d[1]; q["attrs"] = a; q["line"] = T[p]~line
        c~props~append(q)
      end
    end
  end
  self~need(";")

/* - (int)add:(int)a to:(int)b   ->   (OcDef without body, - or +) */
::method methodHead private
  expose T p
  sign = self~take~v; line = T[p]~line
  ret = "@"
  if self~accept("(") then do; ret = self~typeName; self~need(")"); end
  sel = ""; ps = .OcParams~new
  if T[p]~k == "id" & \self~ahead(1, ":") then return .array~of(.OcDef~new(self~ident, "code", ret, ps, .nil, line), sign)
  do while (T[p]~k == "id" & self~ahead(1, ":")) | self~is(":")
    if T[p]~k == "id" then sel = sel || self~ident
    self~need(":"); sel = sel || ":"
    type = "@"; at = .set~new
    if self~accept("(") then do; s = self~specifiers; d = self~declarator(s); type = d[1]; at = s[2]; self~need(")"); end
    ps~append(.array~of(type, self~ident, at))
  end
  if self~accept(",") then do; self~need("..."); ps~more = .true; end
  return .array~of(.OcDef~new(sel, "code", ret, ps, .nil, line), sign)

::method implementation private
  expose T p functions globals
  c = self~classOf(self~ident)
  if self~accept("(") then do; self~ident; self~need(")"); end
  else do
    c~implemented = .true
    if self~accept(":") then c~superName = self~ident
  end
  if self~is("{") then self~ivarBlock(c)
  do while \self~accept("@end")
    select
      when self~accept(";") then nop
      when self~accept("@synthesize") then do
        do until \self~accept(",")
          n = self~ident; v = n
          if self~accept("=") then v = self~ident
          c~synth[n] = v
        end
        self~need(";")
      end
      when self~accept("@dynamic") then do
        do until \self~accept(","); c~dynamic~put(self~ident); end
        self~need(";")
      end
      when self~is("-") | self~is("+") then do
        m = self~methodHead; self~accept(";")
        m[1]~body = self~body
        if m[2] == "-" then c~imeth[m[1]~name] = m[1]
        else c~cmeth[m[1]~name] = m[1]
      end
      when self~isType then do                       /* a static or a C function among the methods */
        line = T[p]~line; s = self~specifiers; d = self~declarator(s)
        if self~is("(") then do
          f = .OcDef~new(d[2], "code", d[1], self~params, .nil, line); functions[d[2]] = f; f~body = self~body
        end
        else do
          x = .nil; if self~accept("=") then x = self~initializer
          self~need(";")
          globals~append(.OcN~new("decl", line, .array~of(.array~of(d[2], d[1], x, s[2]))))
        end
      end
      otherwise self~fail("in @implementation" c~name || ":" T[p]~v)
    end
  end

/* ---- statements ---- */
::method block private
  expose T
  line = self~take
  if line~v \== "{" then self~fail("expected { and found" line~v)
  list = .array~new
  do while \self~accept("}")
    list~append(self~statement)
  end
  return .OcN~new("block", line~line, list)

::method body private                 /* a goto must have its label in the same body */
  expose gotos labels p
  g = gotos; l = labels; gotos = .array~new; labels = .set~new
  b = self~block
  do x over gotos; if \labels~hasIndex(x[1]) then do; p = x[2]; self~fail("goto" x[1] || ": there is no label" x[1] "in this function"); end; end
  gotos = g; labels = l; return b
::method statement private
  expose T p types gotos labels
  t1 = T[p]; line = t1~line
  if t1~k == "end" then self~fail("the text ends inside a block")
  if t1~k == "op" then do
    if t1~v == "{" then return self~block
    if t1~v == ";" then do; p = p + 1; return .OcN~new("empty", line); end
  end
  if t1~k == "at" then select case t1~v
    when "@autoreleasepool" then do; p = p + 1; return .OcN~new("pool", line, self~block); end
    when "@synchronized" then do; p = p + 1; self~need("("); x = self~expression; self~need(")"); return .OcN~new("sync", line, x, self~block); end
    when "@throw" then do; p = p + 1; x = ""; if \self~is(";") then x = self~expression; self~need(";"); return .OcN~new("throw", line, x); end
    when "@try" then do
      p = p + 1; b = self~block; cs = .array~new; f = ""
      do while self~accept("@catch")
        self~need("("); type = "..."; n = ""
        if \self~accept("...") then do; s = self~specifiers; d = self~declarator(s); type = d[1]; n = d[2]; end
        self~need(")")
        cs~append(.array~of(type, n, self~block))
      end
      if self~accept("@finally") then f = self~block
      return .OcN~new("try", line, b, cs, f)
    end
    otherwise nop
  end
  if t1~k == "id" then select case t1~v
    when "if" then do
      p = p + 1; self~need("("); x = self~expression; self~need(")"); a = self~statement; b = ""
      if self~accept("else") then b = self~statement
      return .OcN~new("if", line, x, a, b)
    end
    when "while" then do; p = p + 1; self~need("("); x = self~expression; self~need(")"); return .OcN~new("while", line, x, self~statement); end
    when "do" then do
      p = p + 1; b = self~statement; self~need("while"); self~need("("); x = self~expression; self~need(")"); self~need(";")
      return .OcN~new("do", line, x, b)
    end
    when "for" then return self~forStatement
    when "switch" then do
      p = p + 1; self~need("("); x = self~expression; self~need(")"); self~need("{")
      list = .array~new
      do while \self~accept("}")
        select
          when self~accept("case") then do; v = self~ternary; self~need(":"); list~append(.OcN~new("case", line, v)); end
          when self~is("default") & self~ahead(1, ":") then do; p = p + 2; list~append(.OcN~new("default", line)); end
          otherwise list~append(self~statement)
        end
      end
      return .OcN~new("switch", line, x, list)
    end
    when "break", "continue" then do; p = p + 1; self~need(";"); return .OcN~new(t1~v, line); end
    when "return" then do; p = p + 1; x = ""; if \self~is(";") then x = self~expression; self~need(";"); return .OcN~new("return", line, x); end
    when "goto" then do; p = p + 1; gotos~append(.array~of(T[p]~v, p)); w = self~ident; self~need(";"); return .OcN~new("goto", line, w); end
    when "typedef" then do; p = p + 1; self~typedef; return .OcN~new("empty", line); end
    otherwise nop
  end
  if self~ahead(1, ":") & T[p + 1]~k == "op" & \types~hasIndex(t1~v) & t1~v \== "default" then do; p = p + 2; labels~put(t1~v); return .OcN~new("label", line, t1~v); end
  if self~isType then do; d = self~declaration; self~need(";"); return d; end
  /* Name *x : a class nobody has declared */
  if t1~k == "id" & T[p + 1]~k == "id" then self~fail("the type" t1~v "is not known here", "UNKNOWN_TYPE")
  if t1~k == "id" & self~ahead(1, "*") & T[p + 2]~k == "id" & (self~ahead(3, "=") | self~ahead(3, ";")) & t1~v~left(1)~datatype("U") then self~fail("the type" t1~v "is not known here", "UNKNOWN_TYPE")
  x = self~expression
  self~need(";")
  return .OcN~new("expr", line, x)

::method declaration private
  expose T p
  line = T[p]~line
  s = self~specifiers
  list = .array~new
  if self~is(";") then return .OcN~new("empty", line)
  do until \self~accept(",")
    d = self~declarator(s)
    if d[2] == "" then self~fail("a declaration without a name")
    x = .nil; if self~accept("=") then x = self~initializer
    list~append(.array~of(d[2], d[1], x, s[2]~copy))
  end
  return .OcN~new("decl", line, list)

::method initializer private
  expose T p
  if \self~is("{") then return self~assignment
  line = T[p]~line; p = p + 1; list = .array~new
  do while \self~accept("}")
    if self~is(".") then do
      p = p + 1; n = self~ident; self~need("="); list~append(.OcN~new("field", line, n, self~initializer))
    end
    else list~append(self~initializer)
    if \self~accept(",") then do; self~need("}"); leave; end
  end
  return .OcN~new("ilist", line, list)

::method forStatement private
  expose T p
  line = self~take~line
  self~need("(")
  init = ""
  if self~isType then do
    q = p; s = self~specifiers; d = self~declarator(s)
    if self~accept("in") then do
      x = self~expression; self~need(")")
      return .OcN~new("forin", line, .array~of(d[2], d[1], s[2]), x, self~statement)
    end
    p = q
    init = self~declaration
  end
  else if \self~is(";") then do
    x = self~expression
    if self~accept("in") then do; y = self~expression; self~need(")"); return .OcN~new("forin", line, x, y, self~statement); end
    init = .OcN~new("expr", line, x)
  end
  self~need(";")
  test = ""; if \self~is(";") then test = self~expression
  self~need(";")
  step = ""; if \self~is(")") then step = self~expression
  self~need(")")
  return .OcN~new("for", line, init, test, "", .array~of(step, self~statement))

/* ---- expressions ---- */
::method expression private
  expose T p
  x = self~assignment
  do while self~is(",")
    line = self~take~line; x = .OcN~new("comma", line, x, self~assignment)
  end
  return x

::method assignment private
  expose T p
  x = self~ternary
  if T[p]~k == "op" then if wordpos(T[p]~v, "= += -= *= /= %= &= |= ^= <<= >>=") > 0 then do
    t1 = self~take
    if wordpos(x~k, "id index deref dot arrow") = 0 then self~fail("only a place can be assigned to")
    return .OcN~new("asgn", t1~line, t1~v~left(t1~v~length - 1), x, self~assignment)
  end
  return x

::method ternary private
  expose T p
  x = self~binary(1)
  if \self~is("?") then return x
  line = self~take~line
  if self~accept(":") then return .OcN~new("elvis", line, x, self~ternary)
  a = self~expression; self~need(":")
  return .OcN~new("cond", line, x, a, self~ternary)

::method level class
  use strict arg op
  select case op
    when "||" then return 1
    when "&&" then return 2
    when "|" then return 3
    when "^" then return 4
    when "&" then return 5
    when "==", "!=" then return 6
    when "<", ">", "<=", ">=" then return 7
    when "<<", ">>" then return 8
    when "+", "-" then return 9
    when "*", "/", "%" then return 10
    otherwise return 0
  end

::method binary private
  expose T p
  use strict arg least
  x = self~unary
  do forever
    if T[p]~k \== "op" then leave
    l = .OcParse~level(T[p]~v)
    if l < least | l = 0 then leave
    t1 = self~take
    y = self~binary(l + 1)
    if l <= 2 then x = .OcN~new("logic", t1~line, t1~v, x, y)
    else x = .OcN~new("bin", t1~line, t1~v, x, y)
  end
  return x

::method unary private
  expose T p
  t1 = T[p]; line = t1~line
  if t1~k == "op" then do
    if wordpos(t1~v, "- + ! ~") > 0 then do; p = p + 1; return .OcN~new("un", line, t1~v, self~unary); end
    if wordpos(t1~v, "++ --") > 0 then do; p = p + 1; return .OcN~new("pre", line, t1~v, self~unary); end
    if t1~v == "*" then do; p = p + 1; return .OcN~new("deref", line, self~unary); end
    if t1~v == "&" then do; p = p + 1; return .OcN~new("addr", line, self~unary); end
    if t1~v == "(" then if self~isType(p + 1) then do
      p = p + 1; type = self~typeName; self~need(")")
      if self~is("{") then return .OcN~new("cast", line, type, self~initializer)
      return .OcN~new("cast", line, type, self~unary)
    end
    if t1~v == "(" & (self~ahead(1, "__bridge") | self~ahead(1, "__bridge_transfer") | self~ahead(1, "__bridge_retained")) then do
      if \self~ahead(1, "__bridge") then self~fail("a cast that moves ownership between Foundation and Core Foundation", "UNSUPPORTED")
      p = p + 2; type = self~typeName; self~need(")")
      return .OcN~new("cast", line, type, self~unary)
    end
  end
  if t1~v == "va_arg" & t1~k == "id" then do
    p = p + 1; self~need("("); x = self~assignment; self~need(","); type = self~typeName; self~need(")")
    return self~postfix(.OcN~new("vaarg", line, x, type))
  end
  if t1~v == "sizeof" & t1~k == "id" then do
    p = p + 1
    if \self~is("(") then return .OcN~new("sizeof", line, self~unary)
    self~need("(")
    if self~isType then x = self~typeName
    else x = self~expression
    self~need(")")
    return .OcN~new("sizeof", line, x)
  end
  return self~postfix(self~primary)

::method postfix private
  expose T p
  use strict arg x
  do forever
    t1 = T[p]; if t1~k \== "op" then leave
    select case t1~v
      when "(" then do
        p = p + 1; args = .array~new
        if \self~accept(")") then do
          do until \self~accept(","); args~append(self~assignment); end
          self~need(")")
        end
        x = .OcN~new("call", t1~line, x, args)
      end
      when "[" then do; p = p + 1; i = self~expression; self~need("]"); x = .OcN~new("index", t1~line, x, i); end
      when "." then do; p = p + 1; x = .OcN~new("dot", t1~line, x, self~ident); end
      when "->" then do; p = p + 1; x = .OcN~new("arrow", t1~line, x, self~ident); end
      when "++", "--" then do; p = p + 1; x = .OcN~new("post", t1~line, t1~v, x); end
      otherwise leave
    end
  end
  return x

::method primary private
  expose T p uses enums
  t1 = self~take; line = t1~line; v = t1~v
  select case t1~k
    when "num" then do
      parse var v n s
      real = n~pos(".") > 0 | (n~upper~pos("E") > 0)
      if real then do
        if s == "f" then return .OcN~new("num", line, "float", n)
        return .OcN~new("num", line, "double", n)
      end
      type = "int"
      if s~pos("u") > 0 then type = "uint"
      if s~pos("l") > 0 | n > 2147483647 then type = type~changeStr("int", "long")
      if n > 9223372036854775807 then type = "ulong"
      return .OcN~new("num", line, type, n)
    end
    when "chr" then return .OcN~new("num", line, "int", v)
    when "str", "ostr" then do
      do while T[p]~k == "str" | (T[p]~k == "ostr" & t1~k == "ostr"); v = v || self~take~v; end
      return .OcN~new(t1~k, line, v)
    end
    when "id" then do
      if uses \== .nil then uses~put(v)
      return .OcN~new("id", line, v)
    end
    when "at" then select case v
      when "@selector" then do
        self~need("("); s = ""
        do until self~accept(")"); s = s || self~take~v; end
        return .OcN~new("sel", line, s)
      end
      when "@protocol" then do; self~need("("); n = self~ident; self~need(")"); return .OcN~new("proto", line, n); end
      otherwise self~fail(v, "UNSUPPORTED")
    end
    when "op" then select case v
      when "(" then do; x = self~expression; self~need(")"); if x~k == "asgn" then x~d = "meant"; return x; end
      when "[" then return self~message(line)
      when "@[" then do
        list = .array~new
        do while \self~accept("]"); list~append(self~assignment); if \self~accept(",") then do; self~need("]"); leave; end; end
        return .OcN~new("oarr", line, list)
      end
      when "@{" then do
        list = .array~new
        do while \self~accept("}")
          k = self~assignment; self~need(":"); list~append(.array~of(k, self~assignment))
          if \self~accept(",") then do; self~need("}"); leave; end
        end
        return .OcN~new("odict", line, list)
      end
      when "@(" then do; x = self~expression; self~need(")"); return .OcN~new("box", line, x); end
      when "@" then do
        if self~is("YES") | self~is("NO") | self~is("true") | self~is("false") then return .OcN~new("box", line, .OcN~new("cast", line, "bool", self~primary))
        if T[p]~k == "chr" then return .OcN~new("box", line, .OcN~new("cast", line, "char", self~primary))
        if self~accept("-") then return .OcN~new("box", line, .OcN~new("un", line, "-", self~primary))
        return .OcN~new("box", line, self~primary)
      end
      when "^" then return self~blockLiteral(line)
      otherwise nop
    end
    otherwise nop
  end
  p = p - (t1~k \== "end")
  if t1~k == "end" then v = "the end of the text"
  self~fail("an expression cannot begin with" v)

::method message private
  expose T p uses
  use strict arg line
  if uses \== .nil & self~is("super") then uses~put("self")
  if self~accept("super") then r = .OcN~new("super", line)
  else r = self~expression
  sel = ""; args = .array~new
  if T[p]~k == "id" & \self~ahead(1, ":") then do; sel = self~ident; self~need("]"); return .OcN~new("msg", line, r, sel, args); end
  do while T[p]~k == "id" | self~is(":")
    if T[p]~k == "id" then sel = sel || self~ident
    self~need(":"); sel = sel || ":"
    args~append(self~assignment)
    do while self~accept(","); args~append(self~assignment); end
  end
  if sel == "" then self~fail("a message without a name")
  self~need("]")
  return .OcN~new("msg", line, r, sel, args)

/* ^int (int a) { ... } */
::method blockLiteral private
  expose T p uses
  use strict arg line
  ret = ""; ps = .array~new
  if \self~is("(") & \self~is("{") then do; s = self~specifiers; ret = self~stars(s[1], s[2]); end
  if self~is("(") then ps = self~params
  outer = uses; uses = .set~new
  b = self~body
  mine = uses; uses = outer
  if outer \== .nil then do u over mine; outer~put(u); end
  return .OcN~new("blk", line, ret, ps, b, mine)

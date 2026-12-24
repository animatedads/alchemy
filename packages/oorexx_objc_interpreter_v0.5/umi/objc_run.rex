/* objc_run.rex -- made by tools/one_text.rex: change the classes, not this.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
return ocRun(arg(1))
::options digits 60
/* OcLex.cls -- Objective-C source to tokens.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Tokens: k (id num str ostr chr at op end), v, line. at: @interface,
 *  @"..." is ostr, @[ @{ @( and a lone @ are op. #define, with
 *  or without arguments, is carried out, and so are #ifdef, #ifndef, #else,
 *  #endif and the plainer kinds of #if; #import, #include and #pragma are
 *  passed over; anything else is refused.
 */
::class OcTok public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute k get
::attribute v get
::attribute line get
::attribute m get          /* of a #define: its parameters or .nil, its tokens */
::method init
  expose k v line m
  use strict arg k, v, line, m = .nil

/* a refusal: code, line and words, through an ooRexx syntax condition */
::class OcRefusal public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method at class
  use strict arg code, line, what
  raise syntax 98.900 array("OCREFUSE" || "1f"x || code || "1f"x || line || "1f"x || what)

::class OcLex public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method scan class
  use strict arg src
  return self~expand(self~raw(src), .directory~new, .set~new)

/* macros carried out: busy holds those being carried out already */
::method expand class private
  use strict arg list, macros, busy
  out = .array~new; i = 0
  do while i < list~items
    i = i + 1; t = list[i]
    if t~k == "define" then do; macros[t~v] = t~m; iterate; end
    if t~k == "undef" then do; macros~remove(t~v); iterate; end
    if t~k \== "id" then do; out~append(t); iterate; end
    if \macros~hasIndex(t~v) | busy~hasIndex(t~v) then do; out~append(t); iterate; end
    m = macros[t~v]; inner = busy~union(.set~of(t~v)); body = m[2]
    if m[1] \== .nil then do
      if i = list~items then do; out~append(t); iterate; end
      if list[i + 1]~k \== "op" | list[i + 1]~v \== "(" then do; out~append(t); iterate; end
      args = .array~new; one = .array~new; depth = 1; i = i + 2
      do while i <= list~items
        x = list[i]
        if x~k == "end" then .OcRefusal~at("PARSE", t~line, "the macro" t~v "is not closed")
        if x~k == "op" then do
          if x~v == "(" | x~v == "[" | x~v == "{" | x~v == "@[" | x~v == "@{" | x~v == "@(" then depth = depth + 1
          if x~v == ")" | x~v == "]" | x~v == "}" then depth = depth - 1
          if depth = 0 then leave
          if x~v == "," & depth = 1 then do; args~append(one); one = .array~new; i = i + 1; iterate; end
        end
        one~append(x); i = i + 1
      end
      args~append(one)
      names = m[1]; rest = .false
      if names~items > 0 then if names~lastItem == "..." then rest = .true
      fixed = names~items - rest
      if fixed = 0 & \rest & args~items = 1 & one~items = 0 then args = .array~new
      if args~items < fixed | (args~items > fixed & \rest) then .OcRefusal~at("PARSE", t~line, "the macro" t~v "takes" fixed "argument(s) and is given" args~items)
      by = .directory~new
      do j = 1 to fixed; by[names[j]] = self~expand(args[j], macros, busy); end
      if rest then do
        more = .array~new
        do j = fixed + 1 to args~items
          if j > fixed + 1 then more~append(.OcTok~new("op", ",", t~line))
          more~appendAll(self~expand(args[j], macros, busy))
        end
        by["__VA_ARGS__"] = more; comma = more~copy
        if more~items > 0 then comma~insert(.OcTok~new("op", ",", t~line), .nil)
        by["__VA_COMMA_ARGS__"] = comma
      end
      body = .array~new
      do x over m[2]
        if x~k == "id" & by~hasIndex(x~v) then body~appendAll(by[x~v])
        else body~append(x)
      end
    end
    do x over self~expand(body, macros, inner); out~append(.OcTok~new(x~k, x~v, t~line)); end
  end
  return out

/* is the text after this #if to be read? */
::method holds class private
  use strict arg d, macros, line
  parse var d w x
  x = x~strip
  if w == "ifdef" then return macros~hasIndex(x~word(1))
  if w == "ifndef" then return \macros~hasIndex(x~word(1))
  toks = self~raw(x); toks~delete(toks~items)
  if toks~items = 0 then .OcRefusal~at("PARSE", line, "#if without a condition")
  c = .OcCondition~new(toks, macros, line); v = c~value
  return v \= 0

::method tokens class
  use strict arg src
  return self~raw(src)

::method raw class private
  use strict arg src
  src = src~changeStr("0d"x, "") || "0a"x
  n = src~length; p = 1; line = 1; out = .array~new; macros = .directory~new; ifs = .array~new
  nl = "0a"x
  idc = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789$"
  fresh = .true
  do while p <= n
    c = src~subchar(p); c2 = src~substr(p, 2)
    select
      when c == nl then do; line = line + 1; p = p + 1; fresh = .true; iterate; end
      when c == " " | c == "09"x then do; p = p + 1; iterate; end
      when c2 == "\" || nl then do; line = line + 1; p = p + 2; iterate; end
      when c2 == "//" then do; p = src~pos(nl, p); iterate; end
      when c2 == "/*" then do
        q = src~pos("*/", p + 2)
        if q = 0 then .OcRefusal~at("PARSE", line, "a comment is not closed")
        line = line + src~substr(p, q - p)~countStr(nl); p = q + 2; iterate
      end
      when c == "#" & fresh then do
        q = src~pos(nl, p)
        do while src~substr(q - 1, 1) == "\"
          q = src~pos(nl, q + 1)
        end
        d = src~substr(p + 1, q - p - 1)~changeStr("\" || nl, " ")~strip
        w = d~word(1)
        live = .true; do x over ifs; if \x[1] then live = .false; end
        select
          when wordpos(w, "if ifdef ifndef") > 0 then do
            if live then do; v = self~holds(d, macros, line); ifs~append(.array~of(v, v)); end
            else ifs~append(.array~of(.false, .true))
          end
          when w == "else" | w == "endif" | w == "elif" then do
            if ifs~items = 0 then .OcRefusal~at("PARSE", line, "#" || w "without #if")
            if w == "endif" then ifs~delete(ifs~items)
            else if w == "elif" then do
              if ifs~lastItem[2] then ifs~lastItem[1] = .false
              else do; v = self~holds("if" d~subWord(2), macros, line); ifs~lastItem[1] = v; ifs~lastItem[2] = v; end
            end
            else ifs~lastItem[1] = \ifs~lastItem[2]
          end
          when \live then nop
          when wordpos(w, "import include pragma") > 0 | w == "" then nop
          when w == "define" then do
            x = d~substr(7)~strip; q2 = x~verify(idc); if q2 = 0 then q2 = x~length + 1
            name = x~left(q2 - 1); body = x~substr(q2); names = .nil
            if body~left(1) == "(" then do
              parse var body "(" n2 ")" body
              names = .array~new; do y over n2~makeArray(","); if y~strip \== "" then names~append(y~strip); end
            end
            cut = body~pos("//"); if cut > 0 then body = body~left(cut - 1)
            body = body~changeStr(", ##__VA_ARGS__", " __VA_COMMA_ARGS__")~changeStr(",##__VA_ARGS__", " __VA_COMMA_ARGS__")
            if body~pos("#") > 0 then .OcRefusal~at("UNSUPPORTED", line, "# or ## in the macro" name)
            m = self~raw(body); m~delete(m~items)
            macros[name] = body~strip
            out~append(.OcTok~new("define", name, line, .array~of(names, m)))
          end
          when w == "undef" then do; macros~remove(d~word(2)); out~append(.OcTok~new("undef", d~word(2), line)); end
          otherwise .OcRefusal~at("UNSUPPORTED", line, "the directive #" || w)
        end
        line = line + src~substr(p, q - p)~countStr(nl)
        p = q; iterate
      end
      otherwise nop
    end
    if ifs~items > 0 then do
      live = .true; do x over ifs; if \x[1] then live = .false; end
      if \live then do; p = src~pos(nl, p); iterate; end
    end
    fresh = .false
    select
      when c == '"' | c2 == '@"' then do
        k = "str"
        if c == "@" then do; k = "ostr"; p = p + 1; end
        v = ""; p = p + 1
        do forever
          ch = src~subchar(p)
          if ch == nl | p > n then .OcRefusal~at("PARSE", line, "a string is not closed")
          if ch == '"' then leave
          if ch == "\" then do
            parse value self~escape(src, p, line) with ch "ff"x len
            v = v || ch; p = p + len; iterate
          end
          v = v || ch; p = p + 1
        end
        p = p + 1
        out~append(.OcTok~new(k, v, line))
      end
      when c == "'" then do
        ch = src~subchar(p + 1); len = 1
        if ch == "\" then parse value self~escape(src, p + 1, line) with ch "ff"x len
        if src~substr(p + 1 + len, 1) \== "'" then .OcRefusal~at("PARSE", line, "a character constant holds one character")
        out~append(.OcTok~new("chr", ch~c2d, line)); p = p + len + 2
      end
      when c~datatype("W") | (c == "." & src~substr(p + 1, 1)~datatype("W")) then do
        if c2~lower == "0x" then do
          q = src~verify("0123456789abcdefABCDEF", "N", p + 2)
          v = src~substr(p + 2, q - p - 2)~x2d
        end
        else do
          q = src~verify("0123456789.", "N", p)
          if "eE"~pos(src~subchar(q)) > 0 then do
            q = q + 1
            if "+-"~pos(src~subchar(q)) > 0 then q = q + 1
            q = src~verify("0123456789", "N", q)
          end
          v = src~substr(p, q - p)
          if v~length > 1 & v~left(1) == "0" & v~verify("0123456789") = 0 then do
            if v~verify("01234567") > 0 then .OcRefusal~at("PARSE", line, v "begins with 0, so it is octal, and has a digit that octal does not have")
            o = 0; do i = 1 to v~length; o = o * 8 + v~subchar(i); end; v = o
          end
        end
        s = ""
        do while "uUlLfF"~pos(src~subchar(q)) > 0
          s = s || src~subchar(q)~lower; q = q + 1
        end
        out~append(.OcTok~new("num", v s, line)); p = q
      end
      when idc~pos(c) > 0 then do
        q = src~verify(idc, "N", p); v = src~substr(p, q - p); p = q
        if wordpos(v, "NS_DESIGNATED_INITIALIZER NS_REQUIRES_SUPER NS_UNAVAILABLE NS_RETURNS_RETAINED") > 0 then iterate
        out~append(.OcTok~new("id", v, line))
      end
      when c == "@" then do
        ch = src~subchar(p + 1)
        if ch~datatype("L") then do
          q = src~verify(idc, "N", p + 1); out~append(.OcTok~new("at", src~substr(p, q - p), line)); p = q
        end
        else if "[{("~pos(ch) > 0 then do; out~append(.OcTok~new("op", "@" || ch, line)); p = p + 2; end
        else do; out~append(.OcTok~new("op", "@", line)); p = p + 1; end
      end
      otherwise do
        op = c; c3 = src~substr(p, 3)
        if wordpos(c3, "<<= >>= ...") > 0 then op = c3
        else if wordpos(c2, "== != <= >= && || ++ -- += -= *= /= %= &= |= ^= -> << >>") > 0 then op = c2
        else if "+-*/%=<>!~&|^?:;,.()[]{}"~pos(c) = 0 then .OcRefusal~at("PARSE", line, "a character C does not have: '" || c || "'")
        out~append(.OcTok~new("op", op, line)); p = p + op~length
      end
    end
  end
  out~append(.OcTok~new("end", "", line))
  return out

/* the character an escape stands for, "ff"x, and the length read */
::method escape class private
  use strict arg src, p, line
  e = src~subchar(p + 1)
  if "01234567"~pos(e) > 0 then do                      /* up to three octal digits */
    h = src~substr(p + 1, 3); q = h~verify("01234567"); if q > 0 then h = h~left(q - 1)
    o = 0; do i = 1 to h~length; o = o * 8 + h~subchar(i); end
    if o < 128 then return o~d2c || "ff"x || h~length + 1
    .OcRefusal~at("UNSUPPORTED", line, "the escape \" || h)
  end
  i = "ntr\'""abvf?"~pos(e)
  if i > 0 then return "0a090d5c272207080b0c3f"x~subchar(i) || "ff"x || 2
  if e == "x" then do
    q = src~verify("0123456789abcdefABCDEF", "N", p + 2); h = src~substr(p + 2, q - p - 2)
    if h \== "" & h~length < 3 & h~x2d < 128 then return h~x2d~d2c || "ff"x || h~length + 2
  end
  .OcRefusal~at("UNSUPPORTED", line, "the escape \" || e)

/* the arithmetic of #if */
::class OcCondition
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method init
  expose T p macros line
  use strict arg T, macros, line
  p = 1
::method value
  expose T p line
  v = self~level(1)
  if p <= T~items then .OcRefusal~at("UNSUPPORTED", line, "this #if, from" T[p]~v)
  return v
::method op private
  expose T p
  if p > T~items then return ""
  if T[p]~k \== "op" then return ""
  return T[p]~v
::method level private
  expose T p
  use strict arg n
  ops = .array~of("||", "&&", "== !=", "< > <= >=", "+ -")
  if n > ops~items then return self~single
  a = self~level(n + 1)
  do while wordpos(self~op, ops[n]) > 0
    o = self~op; p = p + 1; b = self~level(n + 1)
    select case o
      when "||" then a = a \= 0 | b \= 0
      when "&&" then a = a \= 0 & b \= 0
      when "==" then a = a = b
      when "!=" then a = a \= b
      when "<" then a = a < b
      when ">" then a = a > b
      when "<=" then a = a <= b
      when ">=" then a = a >= b
      when "+" then a = a + b
      otherwise a = a - b
    end
  end
  return a
::method single private
  expose T p macros line
  if p > T~items then .OcRefusal~at("PARSE", line, "#if ends too early")
  x = T[p]; p = p + 1
  select
    when x~k == "op" & x~v == "!" then do; v = self~single; return v = 0; end
    when x~k == "op" & x~v == "(" then do; v = self~level(1); p = p + 1; return v; end
    when x~k == "num" then return x~v~word(1)
    when x~k == "id" & x~v == "defined" then do
      open = self~op == "("; if open then p = p + 1
      v = macros~hasIndex(T[p]~v) | wordpos(T[p]~v, "__OBJC__ __APPLE__ TARGET_OS_MAC __LP64__ __BLOCKS__") > 0; p = p + 1 + open
      return v
    end
    when x~k == "id" & wordpos(x~v, "__has_feature __has_include __has_extension __has_attribute") > 0 then do
      n = ""; do while p <= T~items; n = n || T[p]~v; if T[p]~v == ")" then leave; p = p + 1; end; p = p + 1
      return wordpos(n, "(objc_arc) (blocks) (objc_arc_weak) (objc_arr) (objc_generics)") > 0
    end
    when x~k == "id" & wordpos(x~v, "TARGET_OS_MAC __APPLE__ __OBJC__ __LP64__") > 0 & \macros~hasIndex(x~v) then return 1
    when x~k == "id" then do
      if \macros~hasIndex(x~v) then return 0
      b = macros[x~v]; if b~datatype("W") then return b
      return .OcCondition~new(self~words(b), macros, line)~value
    end
    otherwise .OcRefusal~at("UNSUPPORTED", line, "this #if")
  end
::method words private
  use strict arg b
  a = .OcLex~tokens(b); a~delete(a~items)
  return a
/* OcParse.cls -- Objective-C tokens to a tree.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Types are strings: int uint short ushort char uchar long ulong bool float
 *  double void; @ (id), @Name, # (Class), : (SEL), cstr (char *), ^T
 *  (pointer), ?R (block answering R), {Name} (struct), [n]T (array).
 */

::class OcN public
::constant module_version "0.5"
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

/* a method or a function */
::class OcDef public
::constant module_version "0.5"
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

::class OcClassDecl public
::constant module_version "0.5"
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
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute classes get
::attribute functions get
::attribute globals get
::attribute enums get
::attribute structs get
::attribute protocols get
::attribute arc get

::constant foundation "NSObject NSString NSMutableString NSNumber NSArray NSMutableArray NSDictionary NSMutableDictionary NSSet NSMutableSet NSException NSError NSNull NSAutoreleasePool NSCharacterSet NSEnumerator NSZone NSProxy NSValue NSData NSMutableData NSDate NSSortDescriptor NSPredicate NSNotification NSNotificationCenter NSLock NSRecursiveLock NSRunLoop NSThread NSOperationQueue OS_dispatch_queue OS_dispatch_group OS_dispatch_semaphore"

::method init
  expose T p types classes functions globals enums structs protocols arc uses names
  use strict arg tokens
  T = tokens; p = 1; uses = .nil
  classes = .directory~new; functions = .directory~new; globals = .array~new; enums = .directory~new
  structs = .directory~new; protocols = .directory~new; names = .array~new
  types = .directory~new
  do w over "void=void int=int BOOL=bool bool=bool _Bool=bool char=char short=short long=long float=float double=double signed=int unsigned=uint id=@ instancetype=@ Class=# SEL=: NSInteger=long NSUInteger=ulong CGFloat=double NSTimeInterval=double unichar=ushort size_t=ulong int8_t=char uint8_t=uchar int16_t=short uint16_t=ushort int32_t=int uint32_t=uint int64_t=long uint64_t=ulong NSComparisonResult=long NSComparator=?long NSRange={NSRange} CGPoint={CGPoint} NSPoint={CGPoint} CGSize={CGSize} NSSize={CGSize} CGRect={CGRect} NSRect={CGRect}"~makeArray(" ")
    parse var w a "=" b; types[a] = b
  end
  do c over self~foundation~makeArray(" "); types[c] = "C:" || c; end
  types["dispatch_once_t"] = "long"
  do w over "dispatch_queue_t=@ dispatch_group_t=@ dispatch_semaphore_t=@ dispatch_time_t=ulong dispatch_block_t=?void dispatch_queue_attr_t=long Method=M IMP=!@ objc_AssociationPolicy=ulong NSKeyValueObservingOptions=ulong NSKeyValueChange=ulong NSKeyValueChangeKey=@NSString NSNotificationName=@NSString NSStringEncoding=ulong NSErrorDomain=@NSString CFTypeRef=^void CFStringRef=@NSString NSErrorUserInfoKey=@NSString"~makeArray(" ")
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
  return wordpos(v, "struct enum const static extern volatile register inline __weak __strong __block __unsafe_unretained __autoreleasing nullable nonnull _Nullable _Nonnull __nullable __nonnull __kindof typeof __typeof __typeof__ __auto_type") > 0

/* the words before a declarator: (type, attributes) */
::method specifiers private
  expose T p types structs enums
  attrs = .set~new; base = ""; uns = .false; longs = 0
  do forever
    if T[p]~k \== "id" then leave
    v = T[p]~v
    select
      when wordpos(v, "const static extern volatile register inline __weak __strong __block __unsafe_unretained __autoreleasing nullable nonnull _Nullable _Nonnull __nullable __nonnull __kindof") > 0 then do; attrs~put(v); p = p + 1; iterate; end
      when v == "struct" & base == "" then do; p = p + 1; base = self~structType; end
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
  if T[p]~k == "id" then name = self~ident
  if self~accept("{") then do
    if name == "" then name = "anonymous" || T[p]~line || "_" || p
    f = .array~new
    do while \self~accept("}")
      s = self~specifiers
      do until \self~accept(",")
        d = self~declarator(s)
        f~append(.array~of(d[1], d[2]))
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
  out = .array~new
  if self~accept(")") then return out
  if self~is("void") & self~ahead(1, ")") then do; p = p + 2; return out; end
  do until \self~accept(",")
    if self~accept("...") then self~fail("a function of one's own with ...", "UNSUPPORTED")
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
      f~body = self~block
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
  sel = ""; ps = .array~new
  if T[p]~k == "id" & \self~ahead(1, ":") then return .array~of(.OcDef~new(self~ident, "code", ret, ps, .nil, line), sign)
  do while (T[p]~k == "id" & self~ahead(1, ":")) | self~is(":")
    if T[p]~k == "id" then sel = sel || self~ident
    self~need(":"); sel = sel || ":"
    type = "@"; at = .set~new
    if self~accept("(") then do; s = self~specifiers; d = self~declarator(s); type = d[1]; at = s[2]; self~need(")"); end
    ps~append(.array~of(type, self~ident, at))
  end
  if self~is(",") then self~fail("a method of one's own with ...", "UNSUPPORTED")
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
        m[1]~body = self~block
        if m[2] == "-" then c~imeth[m[1]~name] = m[1]
        else c~cmeth[m[1]~name] = m[1]
      end
      when self~isType then do                       /* a static or a C function among the methods */
        line = T[p]~line; s = self~specifiers; d = self~declarator(s)
        if self~is("(") then do
          f = .OcDef~new(d[2], "code", d[1], self~params, .nil, line); functions[d[2]] = f; f~body = self~block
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

::method statement private
  expose T p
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
    when "goto" then self~fail("goto", "UNSUPPORTED")
    otherwise nop
  end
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
  b = self~block
  mine = uses; uses = outer
  if outer \== .nil then do u over mine; outer~put(u); end
  return .OcN~new("blk", line, ret, ps, b, mine)
/* OcRuntime.cls -- values, cells, objects and classes of a running program.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 */

/* a value: its C type and what it is. Numbers are ooRexx numbers; objects
   are OcObject, OcClass or .nil; pointers OcPtr or .nil; structs OcStruct */
::class OcV public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute t
::attribute v
::method init
  expose t v
  use strict arg t, v

/* a place a value lives in */
::class OcCell public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute t
::attribute v
::attribute set          /* has it ever been given a value? */
::attribute alive
::attribute weak
::attribute owned        /* does this cell keep its object? */
::attribute shared       /* __block */
::attribute const
::attribute holds        /* scopes and blocks that keep the cell */
::attribute name
::attribute home         /* the object it is an ivar of */
::attribute lastW        /* last write: task, its clock, line */
::attribute reads        /* reads since then, by task: clock, line */
::method init
  expose t v set alive weak owned shared const holds name home lastW reads
  use strict arg t, name
  v = .nil; set = .false; alive = .true; weak = .false; owned = .false; shared = .false; const = .false; holds = 1; home = .nil; lastW = .nil; reads = .nil

/* a pointer into a run of cells */
::class OcPtr public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute cells get
::attribute at get
::method init
  expose cells at
  use strict arg cells, at

::class OcStruct public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute name get
::attribute order get
::attribute cells get
::method init
  expose name order cells
  use strict arg name
  order = .array~new; cells = .directory~new
::method add
  expose order cells
  use strict arg cell
  order~append(cell~name); cells[cell~name] = cell

::class OcObject public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute cls
::attribute rc           /* -1: never freed (a literal, NSNull) */
::attribute dead
::attribute dying
::attribute ivars
::attribute data
::attribute mut          /* changes made, for a loop to notice */
::attribute weakCells
::attribute line
::attribute id
::attribute tied         /* associated objects: key -> object, kept? */
::attribute watchers     /* key-value observers */
::attribute guard        /* stands for the contents, when tasks share them */
::attribute counts       /* its retains and releases: step, line, what, count */
::method init
  expose cls rc dead dying ivars data mut weakCells line id tied watchers guard counts
  use strict arg cls, line, id
  rc = 1; dead = .false; dying = .false; ivars = .directory~new; data = .nil; mut = 0; weakCells = .array~new; tied = .nil; watchers = .nil; guard = .nil; counts = .nil

::class OcClass public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute name
::attribute up
::attribute builtin
::attribute imeth
::attribute cmeth
::attribute ivars        /* arrays of name, type, attributes, owned, weak */
::attribute props
::attribute protocols
::attribute started
::method init
  expose name up builtin imeth cmeth ivars props protocols started
  use strict arg name, up, builtin
  imeth = .directory~new; cmeth = .directory~new; ivars = .array~new; props = .directory~new; protocols = .set~new; started = .false
::method under
  use strict arg other
  c = self
  do while c \== .nil
    if c == other then return .true
    c = c~up
  end
  return .false

/* what a block took with it */
::class OcBlock public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute node
::attribute cells
::attribute defCls
::method init
  expose node cells defCls
  use strict arg node, defCls
  cells = .directory~new

/* IEEE 754 doubles in exact decimal: every result is rounded to 53 bits, so
   0.1 + 0.2 is not 0.3 here either */
::class OcFloat public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method init class
  expose two
  two = .directory~new
  forward class (super)

::method power class private
  expose two
  use strict arg n
  numeric digits 420
  if \two~hasIndex(n) then do
    if n >= 0 then two[n] = 2 ** n
    else two[n] = 1 / (2 ** (-n))
  end
  return two[n]

::method round class
  use strict arg x, bits = 53
  numeric digits 420
  if x = 0 then return 0
  s = ""; if x < 0 then do; s = "-"; x = -x; end
  numeric form scientific
  parse value format(x, 1, 17, , 0) with m "E" e
  if e == "" then e = 0
  n = trunc(e * 3.321928094887362 + 0.0000001) - (e < 0)
  if abs(n) > 340 then raise syntax 98.900 array("OCRANGE")
  do while self~power(n + 1) <= x; n = n + 1; end
  do while self~power(n) > x; n = n - 1; end
  top = 1023; if bits = 24 then top = 127
  if n > top | n < 1 - top then raise syntax 98.900 array("OCRANGE")
  u = n - bits + 1
  q = x / self~power(u); w = q % 1; r = q - w
  if r > 0.5 | (r = 0.5 & w // 2 = 1) then w = w + 1
  y = w * self~power(u)
  if y~pos("E") > 0 then y = format(y, , , 0)
  if y~pos(".") > 0 then y = y~strip("T", "0")~strip("T", ".")
  return s || y

/* %.nf of an exact decimal, halves to even as C libraries do */
::method fixed class
  use strict arg x, places
  numeric digits 420
  s = ""; if x < 0 then do; s = "-"; x = -x; end
  k = 10 ** places; q = x * k; w = q % 1; r = q - w
  if r > 0.5 | (r = 0.5 & w // 2 = 1) then w = w + 1
  if places = 0 then return s || w
  w = w~right(max(places + 1, w~length), "0")
  return s || w~left(w~length - places) || "." || w~right(places)

/* %e with p places: digits, exponent */
::method scientific class
  use strict arg x, places
  numeric digits 420
  if x = 0 then return self~fixed(0, places) || "e+00"
  s = ""; if x < 0 then do; s = "-"; x = -x; end
  e = self~exponent(x)
  m = self~fixed(x * 10 ** (-e), places)
  if m >= 10 then do; e = e + 1; m = self~fixed(x * 10 ** (-e), places); end
  sign = "+"; if e < 0 then sign = "-"
  return s || m || "e" || sign || abs(e)~right(max(2, abs(e)~length), "0")

::method exponent class private
  use strict arg x
  numeric digits 420
  if x >= 1 then return (x % 1)~length - 1
  f = x~string
  if f~pos("E") > 0 then f = format(x, , , 0)
  parse var f "." d
  return -d~verify("0")

/* %g */
::method general class
  use strict arg x, p = 6, keep = .false
  numeric digits 420
  if x = 0 then return "0"
  if p = 0 then p = 1
  t = self~scientific(x, p - 1)
  parse var t m "e" e
  if e < -4 | e >= p then do
    if m~pos(".") > 0 & \keep then m = m~strip("T", "0")~strip("T", ".")
    return m || "e" || e
  end
  f = self~fixed(x, p - 1 - e)
  if f~pos(".") > 0 & \keep then f = f~strip("T", "0")~strip("T", ".")
  return f

/* the shortest text that reads back as the same number */
::method shortest class
  use strict arg x, bits = 53
  numeric digits 420
  do p = 1 to 17
    t = self~general(x, p)
    if self~round(t~upper, bits) = x then return t
  end
  return t

/* what the whole-number types hold */
::class OcInt public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::constant ranges "bool=0:1 char=-128:127 uchar=0:255 short=-32768:32767 ushort=0:65535 int=-2147483648:2147483647 uint=0:4294967295 long=-9223372036854775808:9223372036854775807 ulong=0:18446744073709551615"

::method range class
  expose table
  use strict arg t
  if \var("table") then do
    table = .directory~new
    do w over self~ranges~makeArray(" "); parse var w n "=" lo ":" hi; table[n] = .array~of(lo, hi); end
  end
  return table[t]

/* a function, or a method as an IMP, held in a variable */
::class OcFn public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute kind get     /* FUNCTION METHOD BLOCK SEND */
::attribute def get      /* OcDef, or the block object */
::attribute cls get
::method init
  expose kind def cls
  use strict arg kind, def, cls = .nil

/* one line of execution under GCD: main, or a block handed to a queue */
::class OcTask public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute id get
::attribute clock
::attribute block
::attribute queue
::attribute group
::attribute line
::attribute at           /* for dispatch_after */
::method init
  expose id clock block queue group line at
  use strict arg id, clock, line
  block = .nil; queue = .nil; group = .nil; at = 0

/* a queue, a group, a semaphore or a lock */
::class OcQueue public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute label
::attribute serial
::attribute busy
::attribute clock
::attribute count        /* group: entered; semaphore: its value; lock: depth */
::attribute after        /* group: what dispatch_group_notify left */
::attribute owner
::method init
  expose label serial busy clock count after owner
  use strict arg label, serial, count = 0
  busy = .false; clock = .directory~new; after = .array~new; owner = .nil
/* OcFoundation.cls -- the part of Foundation this interpreter has.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Each class lists its selectors; a selector's method is named after class,
 *  I (instance) or C (class) and selector, with _ for :. What is not listed
 *  is an unrecognized selector, as it would be for a misspelled one: the
 *  README says what is here.
 */

/* a dictionary's or a set's keys, by isEqual: */
::class OcTable public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute keys get
::attribute values get
::method init
  expose engine keys values index
  use strict arg engine
  keys = .array~new; values = .array~new; index = .directory~new
::method tag private
  expose engine
  use strict arg k
  d = k~data
  if engine~isText(k) then return "s" || d~string
  if engine~boxed(k) then return "n" || d~v
  return ""
::method at
  expose engine keys index
  use strict arg k
  g = self~tag(k)
  if g \== "" then do; if index~hasIndex(g) then return index[g]; return 0; end
  do i = 1 to keys~items; if engine~same(keys[i], k) then return i; end
  return 0
::method add
  expose keys values index
  use strict arg k, v
  keys~append(k); values~append(v)
  g = self~tag(k); if g \== "" then index[g] = keys~items
::method delete
  expose keys values index
  use strict arg i
  keys~delete(i); values~delete(i)
  index = .directory~new
  do j = 1 to keys~items; g = self~tag(keys[j]); if g \== "" then index[g] = j; end
::method copy
  expose engine keys values
  t = .OcTable~new(engine)
  do i = 1 to keys~items; t~add(keys[i], values[i]); end
  return t

::class OcFoundation public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"

::constant I_NSObject "addObserver:forKeyPath:options:context: removeObserver:forKeyPath: removeObserver:forKeyPath:context: willChangeValueForKey: didChangeValueForKey: observeValueForKeyPath:ofObject:change:context: init class superclass isKindOfClass: isMemberOfClass: respondsToSelector: conformsToProtocol: isEqual: hash description debugDescription self performSelector: performSelector:withObject: performSelector:withObject:withObject: retain release autorelease retainCount copy mutableCopy dealloc doesNotRecognizeSelector: valueForKey: setValue:forKey:"
::constant C_NSObject "isKindOfClass: isMemberOfClass: isEqual: hash performSelector: performSelector:withObject: copy retain release autorelease debugDescription alloc new class superclass description respondsToSelector: instancesRespondToSelector: conformsToProtocol: isSubclassOfClass: self initialize load"
::constant I_NSString "dataUsingEncoding: initWithData:encoding: longLongValue length characterAtIndex: isEqualToString: isEqual: hash description uppercaseString lowercaseString capitalizedString stringByAppendingString: stringByAppendingFormat: initWithFormat: initWithString: initWithUTF8String: UTF8String substringFromIndex: substringToIndex: substringWithRange: rangeOfString: hasPrefix: hasSuffix: containsString: componentsSeparatedByString: stringByReplacingOccurrencesOfString:withString: stringByTrimmingCharactersInSet: intValue integerValue doubleValue floatValue boolValue compare: caseInsensitiveCompare: copy mutableCopy init"
::constant C_NSString "string stringWithFormat: stringWithString: stringWithUTF8String:"
::constant I_NSMutableString "appendString: appendFormat: setString: insertString:atIndex: deleteCharactersInRange: initWithCapacity:"
::constant C_NSMutableString "stringWithCapacity:"
::constant I_NSNumber "intValue integerValue longValue unsignedIntegerValue unsignedIntValue doubleValue floatValue boolValue charValue isEqualToNumber: isEqual: hash compare: stringValue description initWithInt: initWithDouble: copy"
::constant C_NSNumber "numberWithInt: numberWithInteger: numberWithLong: numberWithUnsignedInteger: numberWithUnsignedInt: numberWithDouble: numberWithFloat: numberWithBool: numberWithChar:"
::constant I_NSArray "sortedArrayUsingDescriptors: filteredArrayUsingPredicate: valueForKey: arrayByAddingObjectsFromArray: init count objectAtIndex: objectAtIndexedSubscript: firstObject lastObject containsObject: indexOfObject: arrayByAddingObject: componentsJoinedByString: sortedArrayUsingSelector: sortedArrayUsingComparator: enumerateObjectsUsingBlock: subarrayWithRange: reverseObjectEnumerator objectEnumerator isEqualToArray: isEqual: hash makeObjectsPerformSelector: initWithObjects: initWithArray: copy mutableCopy description"
::constant C_NSArray "array arrayWithObjects: arrayWithObject: arrayWithArray:"
::constant I_NSMutableArray "sortUsingDescriptors: filterUsingPredicate: removeObjectsInArray: addObject: insertObject:atIndex: removeObjectAtIndex: removeObject: removeLastObject removeAllObjects replaceObjectAtIndex:withObject: setObject:atIndexedSubscript: addObjectsFromArray: sortUsingSelector: sortUsingComparator: exchangeObjectAtIndex:withObjectAtIndex: initWithCapacity:"
::constant C_NSMutableArray "arrayWithCapacity:"
::constant I_NSDictionary "objectEnumerator keysSortedByValueUsingSelector: keysSortedByValueUsingComparator: init count objectForKey: objectForKeyedSubscript: valueForKey: allKeys allValues enumerateKeysAndObjectsUsingBlock: keyEnumerator isEqualToDictionary: isEqual: hash initWithObjectsAndKeys: initWithDictionary: copy mutableCopy description"
::constant C_NSDictionary "dictionary dictionaryWithObjectsAndKeys: dictionaryWithObject:forKey: dictionaryWithDictionary: dictionaryWithObjects:forKeys:"
::constant I_NSMutableDictionary "setObject:forKey: setObject:forKeyedSubscript: setValue:forKey: removeObjectForKey: removeAllObjects addEntriesFromDictionary: initWithCapacity:"
::constant C_NSMutableDictionary "dictionaryWithCapacity:"
::constant I_NSSet "valueForKey: objectEnumerator enumerateObjectsUsingBlock: makeObjectsPerformSelector: isSubsetOfSet: intersectsSet: setByAddingObject: init count containsObject: member: allObjects anyObject isEqualToSet: isEqual: hash initWithObjects: initWithArray: copy mutableCopy description"
::constant C_NSSet "set setWithObjects: setWithArray: setWithObject:"
::constant I_NSMutableSet "unionSet: minusSet: intersectSet: addObject: removeObject: removeAllObjects addObjectsFromArray: initWithCapacity:"
::constant C_NSMutableSet "setWithCapacity:"
::constant I_NSException "name reason userInfo raise initWithName:reason:userInfo: description"
::constant C_NSException "exceptionWithName:reason:userInfo: raise:format:"
::constant I_NSError "domain code userInfo localizedDescription initWithDomain:code:userInfo: description"
::constant C_NSError "errorWithDomain:code:userInfo:"
::constant I_NSNull "description"
::constant C_NSNull "null"
::constant I_NSAutoreleasePool "init drain release"
::constant C_NSAutoreleasePool ""
::constant I_NSCharacterSet ""
::constant C_NSCharacterSet "whitespaceCharacterSet whitespaceAndNewlineCharacterSet newlineCharacterSet characterSetWithCharactersInString:"
::constant I_NSEnumerator "nextObject allObjects"
::constant C_NSEnumerator ""
::constant I_NSZone ""
::constant C_NSZone ""
::constant I_NSProxy ""
::constant C_NSProxy ""

/* what a message to nil answers, where only Foundation knows the message */
::constant answerTypes "length=ulong count=ulong hash=ulong retainCount=ulong intValue=int integerValue=long longValue=long unsignedIntegerValue=ulong doubleValue=double floatValue=float boolValue=bool isEqual:=bool isEqualToString:=bool isEqualToArray:=bool isEqualToNumber:=bool containsObject:=bool containsString:=bool hasPrefix:=bool hasSuffix:=bool isKindOfClass:=bool respondsToSelector:=bool code=long compare:=long indexOfObject:=ulong characterAtIndex:=ushort UTF8String=cstr rangeOfString:={NSRange} addObject:=void release=void"

::method native
  expose have
  use strict arg cls, sel, ofClass
  if \var("have") then have = .directory~new
  k = "I_"; if ofClass then k = "C_"
  k = k || cls
  if \have~hasIndex(k) then do
    s = .set~new; do w over self~nativeList(cls, ofClass); s~put(w); end
    have[k] = s
  end
  return have[k]~hasIndex(sel)

::method nativeList
  use strict arg cls, ofClass
  k = "I_"; if ofClass then k = "C_"
  if \self~hasMethod(k || cls) then return .array~new
  return self~sendWith(k || cls, .array~new)~makeArray(" ")

::method nativeAnswer
  expose answer
  use strict arg sel
  if \var("answer") then do
    answer = .directory~new
    do w over self~answerTypes~makeArray(" "); p = w~lastPos("="); answer[w~left(p - 1)] = w~substr(p + 1); end
  end
  if answer~hasIndex(sel) then return answer[sel]
  return "@"

::method callNative
  use strict arg cls, sel, r, args, ofClass
  k = "XI_"; if ofClass then k = "XC_"
  many = wordpos(sel, "stringByAppendingFormat: initWithFormat: stringWithFormat: appendFormat: initWithObjects: arrayWithObjects: setWithObjects: dictionaryWithObjectsAndKeys: initWithObjectsAndKeys: raise:format:") > 0
  if \many then if args~items \= sel~countStr(":") then self~refuse("ARGUMENTS", sel "is given" args~items "argument(s)")
  if \ofClass then if cls~pos("Array") + cls~pos("Dictionary") + cls~pos("Set") > 0 then self~touchObject(r~v, .false)
  if self~callsWatched then do
    sign = "-"; if ofClass then sign = "+"
    w = ""; if wordpos(sel, "objectForKey: objectForKeyedSubscript: firstObject lastObject anyObject member: valueForKey: nextObject dataUsingEncoding: stringWithUTF8String:") > 0 then w = "nil"; if sel == "tryLock" then w = "NO"
    x = self~watched(sign || "[" || cls sel || "]", "", args, w)
    if x \== .nil then return x
  end
  j = self~keepJournal; if j then if wordpos(sel, "count length objectAtIndex: objectAtIndexedSubscript: objectForKey: objectForKeyedSubscript: UTF8String characterAtIndex: intValue integerValue retain release autorelease isEqual: isEqualToString:") > 0 then j = .false
  if j then self~touchedBy(r~v, args)
  v = self~sendWith(k || cls || "_" || sel~changeStr(":", "_"), .array~of(r~v, args))
  if j then self~touchedBy(r~v, args)
  return v
/* whatever a method of the library was given may have changed */
::method touchedBy
  use strict arg o, args
  self~markTouched(o); do a over args; self~markTouched(a~v); end

/* ---- small helpers ---- */
::method isText
  use strict arg o
  if \o~isA(.OcObject) then return .false
  return o~cls~name == "NSString" | o~cls~name == "NSMutableString"
::method boxed
  use strict arg o
  if \o~isA(.OcObject) then return .false
  return o~cls~name == "NSNumber"
::method kindOf
  use strict arg o, name
  if \o~isA(.OcObject) then return .false
  return o~cls~under(self~classNamed(name))
::method newString
  use strict arg s, cls = "NSString"
  o = self~create(cls); o~data = .mutableBuffer~new(s)
  return o
::method newArrayObject
  use strict arg a, cls
  o = self~create(cls); o~data = a
  do x over a; self~keep(x); end
  return o
::method newNumber
  use strict arg x
  o = self~create("NSNumber"); o~data = .OcV~new(x~t, x~v)
  self~fresh(o)
  return o
::method newException
  use strict arg name, reason
  o = self~create("NSException"); d = .directory~new
  d["name"] = self~newString(name); d["reason"] = self~newString(reason)
  o~data = d; self~fresh(o)
  return o
::method blockClass
  expose blocks
  if \var("blocks") then blocks = .OcClass~new("NSBlock", self~classNamed("NSObject"), .true)
  return blocks

::method some private            /* an object answered to the program */
  use strict arg o, t = "@"
  return .OcV~new(t, o)
::method yes private
  use strict arg b
  return .OcV~new("bool", b)
::method obj private            /* argument i as an object */
  use strict arg args, i
  return self~convert(args[i], "@")
::method int private
  use strict arg args, i, t = "ulong"
  return self~convert(args[i], t)
::method text                   /* the text of an NSString, .nil for nil */
  use strict arg o
  if o == .nil then return .nil
  self~living(o)
  if \self~isText(o) then self~throwNew("NSInvalidArgumentException", "-[" || self~shownName(o) "length]: unrecognized selector sent to instance")
  return o~data~string
::method needText private
  use strict arg args, i, what
  o = self~obj(args, i)
  if o == .nil then self~throwNew("NSInvalidArgumentException", "***" what || ": nil argument")
  return self~text(o)

::method shownName
  use strict arg o
  if o~isA(.OcClass) then return o~name
  return o~cls~name

/* isEqual: , the author's own where there is one */
::method same
  use strict arg a, b
  if a == b then return .true
  if self~isText(a) & self~isText(b) then return a~data~string == b~data~string
  if self~boxed(a) & self~boxed(b) then return a~data~v = b~data~v
  return self~truth(self~send(.OcV~new("@", a), "isEqual:", .array~of(.OcV~new("@", b))))

/* characters, as NSString counts them: UTF-16 units */
::method units private
  use strict arg s
  if s~verify(xrange("00"x, "7f"x)) = 0 then return s~length
  n = 0
  do i = 1 to s~length
    b = s~subchar(i)~c2d
    if b < 128 | b >= 192 then n = n + 1
    if b >= 240 then n = n + 1
  end
  return n
::method plainText private
  use strict arg s
  if s~verify(xrange("00"x, "7f"x)) > 0 then self~refuse("UNSUPPORTED", "taking apart a string with characters beyond ASCII")
  return s

/* description, for %@ */
::method plain
  use strict arg o
  if o == .nil then return "(null)"
  if o~isA(.OcClass) then return o~name
  if self~isText(o) then do; self~living(o); return o~data~string; end
  v = self~send(.OcV~new("@", o), "description", .array~new)
  if v~v == .nil then return "(null)"
  return self~text(v~v)

::method quoted private
  use strict arg s
  if s \== "" & s~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then return s
  return '"' || s~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0a"x, "\n") || '"'

/* a collection's text, nested by four */
::method shown private
  use strict arg o, depth
  pad = " "~copies(4 * depth); nl = "0a"x
  if self~isText(o) then return self~quoted(o~data~string)
  if self~boxed(o) then return self~quoted(self~plain(o))
  if self~kindOf(o, "NSArray") then do
    s = "(" || nl; n = 0
    do x over o~data; n = n + 1; if n > 1 then s = s || "," || nl; s = s || pad || "    " || self~shown(x, depth + 1); end
    if n > 0 then s = s || nl
    return s || pad || ")"
  end
  if self~kindOf(o, "NSDictionary") then do
    s = "{" || nl; list = .array~new
    do i = 1 to o~data~keys~items; list~append(self~plain(o~data~keys[i]) || "00"x || i); end
    do k over list~sort
      parse var k "00"x i
      s = s || pad || "    " || self~shown(o~data~keys[i], depth + 1) "=" self~shown(o~data~values[i], depth + 1) || ";" || nl
    end
    return s || pad || "}"
  end
  return self~quoted(self~plain(o))

/* ---- printf and NSLog ---- */
::method format
  use strict arg f, args, from
  out = .mutableBuffer~new; i = 1; n = f~length; a = from
  do while i <= n
    p = f~pos("%", i)
    if p = 0 then do; out~append(f~substr(i)); leave; end
    out~append(f~substr(i, p - i))
    if f~substr(p + 1, 1) == "%" then do; out~append("%"); i = p + 2; iterate; end
    q = f~verify("-+ 0#", "N", p + 1); if q = 0 then self~refuse("FORMAT", "a % at the end of the format")
    flags = f~substr(p + 1, q - p - 1); width = ""; prec = ""
    if f~subchar(q) == "*" then do; width = self~nextArg(args, a, f)~v; a = a + 1; q = q + 1; end
    else do; e = f~verify("0123456789", "N", q); if e = 0 then self~refuse("FORMAT", "a % at the end of the format"); width = f~substr(q, e - q); q = e; end
    if f~subchar(q) == "." then do
      q = q + 1
      if f~subchar(q) == "*" then do; prec = self~nextArg(args, a, f)~v; a = a + 1; q = q + 1; end
      else do; e = f~verify("0123456789", "N", q); prec = f~substr(q, e - q); if prec == "" then prec = 0; q = e; end
    end
    l = ""
    do while "hlqzjt"~pos(f~subchar(q)) > 0 & q <= n; l = l || f~subchar(q); q = q + 1; end
    c = f~subchar(q); i = q + 1
    x = self~nextArg(args, a, f); a = a + 1
    spec = f~substr(p, q - p + 1)
    select
      when c == "@" then do
        if self~number(x~t) then do
          if x~v = 0 then s = "(null)"
          else self~refuse("FORMAT", "%@ is given" self~words(x~t) x~v || ": the program would crash. %d or %f prints a number")
        end
        else if x~t == "cstr" | x~v~isA(.OcPtr) then self~refuse("FORMAT", "%@ is given" self~words(x~t) || ": the program would crash. %s prints a C string")
        else do; if x~v~isA(.OcObject) then self~living(x~v); s = self~plain(x~v); end
      end
      when "diuxXocC"~pos(c) > 0 & c \== "" then do
        if \self~whole(x~t) then do
          if x~v == .nil & \self~number(x~t) then x = .OcV~new("long", 0)
          else self~refuse("FORMAT", spec "is given" self~words(x~t) || ": what it prints is garbage. %@ prints an object, %f a double")
        end
        t = "int"; if l~pos("l") > 0 | "qzjt"~pos(l~left(1)) > 0 & l \== "" then t = "long"
        if l == "h" then t = "short"
        if l == "hh" then t = "char"
        v = x~v
        if t == "int" & x~t~right(4) == "long" then self~note("FORMAT_WIDTH", spec "is given" self~words(x~t) || ", which has 64 bits: %ld or %lu, with a cast, prints all of it")
        if c \== "d" & c \== "i" then do; if c~upper \== "C" then t = "u" || t; end
        v = self~wrap(v, t)
        select case c
          when "x", "X" then do; s = v~d2x; if c == "x" then s = s~lower; if flags~pos("#") > 0 & v \= 0 then s = "0" || c || s; end
          when "o" then do; s = ""; do until v = 0; s = v // 8 || s; v = v % 8; end; end
          when "c" then s = self~wrap(v, "uchar")~d2c
          when "C" then do; if v > 127 then self~refuse("UNSUPPORTED", "%C beyond ASCII"); s = v~d2c; end
          otherwise s = v
        end
        if prec \== "" & c~upper \== "C" then do; m = ""; if s~left(1) == "-" then do; m = "-"; s = s~substr(2); end; s = m || s~right(max(s~length, prec), "0"); flags = flags~changeStr("0", ""); end
        if (c == "d" | c == "i") & v >= 0 then do; if flags~pos("+") > 0 then s = "+" || s; else if flags~pos(" ") > 0 then s = " " || s; end
      end
      when "fFeEgG"~pos(c) > 0 & c \== "" then do
        if x~t \== "double" & x~t \== "float" then self~refuse("FORMAT", spec "is given" self~words(x~t) || ": what it prints is garbage. %d prints a whole number")
        if prec == "" then prec = 6
        select case c~lower
          when "f" then s = .OcFloat~fixed(x~v, prec)
          when "e" then s = .OcFloat~scientific(x~v, prec)
          otherwise s = .OcFloat~general(x~v, prec, flags~pos("#") > 0)
        end
        if c~datatype("U") then s = s~upper
        if x~v >= 0 then do; if flags~pos("+") > 0 then s = "+" || s; else if flags~pos(" ") > 0 then s = " " || s; end
      end
      when c == "s" then do
        if x~t == "^char" | x~t == "^uchar" then x = .OcV~new("cstr", x~v)
        if x~t \== "cstr" then do
          if x~v~isA(.OcObject) then self~refuse("FORMAT", "%s is given an object: the program would crash or print garbage. %@ prints an object")
          if x~v == .nil then s = "(null)"
          else self~refuse("FORMAT", "%s is given" self~words(x~t))
        end
        else if x~v == .nil then s = "(null)"
        else s = self~cText(x~v)
        if prec \== "" then s = s~left(min(prec, s~length))
        flags = flags~changeStr("0", "")
      end
      when c == "p" then do
        if x~v == .nil then s = "0x0"
        else if x~v~isA(.OcObject) then s = self~address(x~v)
        else s = "0x7ffe0000"
        self~note("ADDRESS", "%p prints an address: it is made up here, and differs from run to run elsewhere")
      end
      otherwise self~refuse("FORMAT", spec "is not a format this interpreter has")
    end
    if width \== "" then if width > s~length then do
      if flags~pos("-") > 0 then s = s~left(width)
      else if flags~pos("0") > 0 then do; m = ""; if "+- "~pos(s~left(1)) > 0 then do; m = s~left(1); s = s~substr(2); end; s = m || s~right(width - m~length, "0"); end
      else s = s~right(width)
    end
    out~append(s)
  end
  if a <= args~items then self~note("FORMAT_EXTRA", "more arguments than the format uses")
  return out~string
::method nextArg private
  use strict arg args, a, f
  if a > args~items then self~refuse("FORMAT", "the format asks for more than it is given: what it would print, or whether it would crash, is anybody's guess")
  return args[a]
::method address private
  use strict arg o
  return "0x6000" || (o~id * 16)~d2x(8)~lower

::constant cNames "dispatch_once NSLog printf abs labs fabs sqrt pow floor ceil round fmod MIN MAX ABS NSStringFromClass NSStringFromSelector NSSelectorFromString NSClassFromString NSMakeRange NSMaxRange NSStringFromRange CGPointMake CGSizeMake CGRectMake NSMakePoint NSMakeSize strlen strcmp puts putchar fflush NSAssert assert exit"
::method cFunction
  use strict arg w
  return wordpos(w, self~cNames) > 0

::method callC
  use strict arg w, nodes
  args = .array~new
  if w == "NSAssert" then nodes = nodes~section(1, 2)
  do x over nodes; if x~k == "id" & x~a == "stdout" then args~append(.OcV~new("@", .nil)); else args~append(self~eval(x)); end
  n = args~items
  select case w
    when "NSLog" then do
      if n = 0 then self~refuse("ARGUMENTS", "NSLog needs a format")
      if args[1]~t == "cstr" then self~refuse("TYPE", 'NSLog is given a C string: NSLog(@"..") needs the @')
      f = self~text(self~obj(args, 1)); if f == .nil then f = "(null)"
      self~logLine(self~format(f, args, 2)); return .OcV~new("void", .nil)
    end
    when "dispatch_once" then do
      c = args[1]~v~cells[args[1]~v~at]
      if c~v = 0 then do; c~v = 1; self~callBlock(args[2]~v, .array~new); end
      return .OcV~new("void", .nil)
    end
    when "printf" then do
      if n = 0 then self~refuse("ARGUMENTS", "printf needs a format")
      if args[1]~t \== "cstr" then self~refuse("TYPE", "printf is given" self~words(args[1]~t) || ': its format is a C string, "..", without the @')
      s = self~format(self~cText(args[1]~v), args, 2); self~write(s); return .OcV~new("int", s~length)
    end
    when "puts" then do; self~write(self~cText(self~convert(args[1], "cstr")) || "0a"x); return .OcV~new("int", 0); end
    when "putchar" then do; self~write(self~wrap(args[1]~v, "uchar")~d2c); return args[1]; end
    when "fflush" then return .OcV~new("int", 0)
    when "exit" then self~refuse("UNSUPPORTED", "exit")
    when "abs", "labs" then do
      t = "int"; if w == "labs" then t = "long"
      v = self~convert(args[1], t)
      if v < 0 then return self~arith("-", .OcV~new(t, 0), .OcV~new(t, v))
      return .OcV~new(t, v)
    end
    when "MIN", "MAX" then do
      op = "<"; if w == "MAX" then op = ">"
      if \self~number(args[1]~t) | \self~number(args[2]~t) then self~refuse("TYPE", w "on something that is not a number")
      t = self~common(args[1]~t, args[2]~t)
      x = args[2]; if self~arith(op, args[1], args[2])~v then x = args[1]
      return .OcV~new(t, self~convert(x, t))
    end
    when "ABS" then do; if self~arith("<", args[1], .OcV~new("int", 0))~v then return self~arith("-", .OcV~new("int", 0), args[1]); return args[1]; end
    when "fabs" then do; v = self~convert(args[1], "double"); return .OcV~new("double", abs(v)); end
    when "floor", "ceil", "round" then do
      v = self~convert(args[1], "double"); numeric digits 420; i = v % 1; r = v - i
      select case w
        when "floor" then if r < 0 then i = i - 1
        when "ceil" then if r > 0 then i = i + 1
        otherwise do; if r >= 0.5 then i = i + 1; if r <= -0.5 then i = i - 1; end
      end
      return .OcV~new("double", i)
    end
    when "sqrt" then do
      v = self~convert(args[1], "double")
      if v < 0 then self~refuse("FLOAT_RANGE", "the square root of a negative number is not a number (NaN), which this interpreter does not have")
      return .OcV~new("double", .OcFloat~round(self~root(v)))
    end
    when "pow" then do
      a = self~convert(args[1], "double"); b = self~convert(args[2], "double")
      if b \= b % 1 then self~refuse("UNSUPPORTED", "pow with a fraction as its power")
      if a = 0 & b < 0 then self~refuse("FLOAT_RANGE", "0 to a negative power")
      numeric digits 420
      return .OcV~new("double", .OcFloat~round(a ** (b % 1)))
    end
    when "fmod" then do
      a = self~convert(args[1], "double"); b = self~convert(args[2], "double")
      if b = 0 then self~refuse("UB_DIVISION", "fmod by 0")
      numeric digits 420; return .OcV~new("double", .OcFloat~round(a // b))
    end
    when "strlen" then do; if args[1]~v == .nil then self~refuse("NULL_POINTER", "strlen of NULL"); s = self~cText(self~convert(args[1], "cstr")); return .OcV~new("ulong", s~length); end
    when "strcmp" then do
      if args[1]~v == .nil | args[2]~v == .nil then self~refuse("NULL_POINTER", "strcmp of NULL")
      v = self~cText(self~convert(args[1], "cstr"))~compareTo(self~cText(self~convert(args[2], "cstr"))); return .OcV~new("int", v)
    end
    when "NSStringFromClass" then return self~some(self~fresh(self~newString(self~shownName(self~obj(args, 1)))), "@NSString")
    when "NSStringFromSelector" then return self~some(self~fresh(self~newString(args[1]~v)), "@NSString")
    when "NSSelectorFromString" then return .OcV~new(":", self~text(self~obj(args, 1)))
    when "NSClassFromString" then return .OcV~new("#", self~classNamed(self~text(self~obj(args, 1))))
    when "NSMakeRange" then return self~range2(self~int(args, 1), self~int(args, 2))
    when "NSMaxRange" then return self~arith("+", .OcV~new("ulong", self~field(args[1]~v, "location")), .OcV~new("ulong", self~field(args[1]~v, "length")))
    when "NSStringFromRange" then return self~some(self~fresh(self~newString("{" || self~field(args[1]~v, "location") || "," self~field(args[1]~v, "length") || "}")), "@NSString")
    when "CGPointMake", "NSMakePoint" then return self~build2("{CGPoint}", "x y", args)
    when "CGSizeMake", "NSMakeSize" then return self~build2("{CGSize}", "width height", args)
    when "CGRectMake" then do
      r = self~newStruct("{CGRect}", .true)
      self~store(r~cells["origin"], self~build2("{CGPoint}", "x y", args~section(1, 2)))
      self~store(r~cells["size"], self~build2("{CGSize}", "width height", args~section(3, 2)))
      return .OcV~new("{CGRect}", r)
    end
    when "NSAssert", "assert" then do
      if self~truth(args[1]) then return .OcV~new("void", .nil)
      m = "Assertion failed"; if n > 1 then m = self~text(self~obj(args, 2))
      self~throwNew("NSInternalInconsistencyException", m)
    end
    otherwise self~refuse("UNSUPPORTED", w)
  end

::method root private
  use strict arg v
  if v = 0 then return 0
  numeric digits 60
  x = v; parse value format(v, 1, 5, , 0) with "E" e; if e == "" then e = 0
  x = 10 ** (e % 2)
  do 200
    y = (x + v / x) / 2
    if abs(y - x) <= abs(y) * 1e-45 then leave
    x = y
  end
  return y
::method field private
  use strict arg s, f
  return s~cells[f]~v
::method build2 private
  use strict arg t, names, args
  s = self~newStruct(t, .true); i = 0
  do f over names~makeArray(" "); i = i + 1; self~store(s~cells[f], args[i]); end
  return .OcV~new(t, s)
::method range2 private
  use strict arg a, b
  s = self~newStruct("{NSRange}", .true)
  s~cells["location"]~v = a; s~cells["length"]~v = b
  return .OcV~new("{NSRange}", s)
::method walk
  use strict arg o
  select
    when self~kindOf(o, "NSArray") then return o~data~copy
    when self~kindOf(o, "NSSet") then do; self~unordered(o, "an NSSet"); return o~data~keys~copy; end
    when self~kindOf(o, "NSDictionary") then do; self~unordered(o, "an NSDictionary"); return o~data~keys~copy; end
    when self~kindOf(o, "NSEnumerator") then do; r = o~data; o~data = .array~new; do x over r; self~later(x); end; return r; end
    otherwise self~notRecognized("-", o, "countByEnumeratingWithState:objects:count:")
  end
::method unordered private
  use strict arg o, what
  if o~data~keys~items > 1 then self~note("NO_ORDER", what "has no order: here its items come in the order they were put in, elsewhere they may not")

/* ---- NSObject ---- */
::method xc_nsobject_alloc
  use strict arg c, args
  if self~allocFails then return .OcV~new("@" || c~name, .nil)
  o = self~create(c)
  select
    when self~kindOf(o, "NSString") then o~data = .mutableBuffer~new
    when self~kindOf(o, "NSArray") then o~data = .array~new
    when self~kindOf(o, "NSDictionary") | self~kindOf(o, "NSSet") then o~data = .OcTable~new(self)
    when self~kindOf(o, "NSException") | self~kindOf(o, "NSError") then o~data = .directory~new
    otherwise nop
  end
  if self~arc then self~later(o)
  return .OcV~new("@" || c~name, o)
::method xc_nsobject_new
  use strict arg c, args
  return self~send(self~send(.OcV~new("#", c), "alloc", .array~new), "init", .array~new)
::method xc_nsobject_class
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_self
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_superclass
  use strict arg c, args
  return .OcV~new("#", c~up)
::method xc_nsobject_initialize
  use strict arg c, args
  return .OcV~new("void", .nil)
::method xc_nsobject_load
  use strict arg c, args
  return .OcV~new("void", .nil)
::method xc_nsobject_description
  use strict arg c, args
  return self~some(self~fresh(self~newString(c~name)), "@NSString")
::method xc_nsobject_respondsToSelector_
  use strict arg c, args
  return self~yes(self~responds(c, args[1]~v))
::method xc_nsobject_instancesRespondToSelector_
  use strict arg c, args
  return self~yes(self~finds2(c, args[1]~v))
::method finds2 private
  use strict arg c, sel
  do while c \== .nil
    if c~imeth~hasIndex(sel) then return .true
    if c~builtin then if self~native(c~name, sel, .false) then return .true
    c = c~up
  end
  return .false
::method follows private
  use strict arg c, p
  do while c \== .nil; if c~protocols~hasIndex(p) then return .true; c = c~up; end
  return .false
::method xc_nsobject_conformsToProtocol_
  use strict arg c, args
  return self~yes(self~follows(c, args[1]~v))
::method xc_nsobject_isSubclassOfClass_
  use strict arg c, args
  return self~yes(c~under(args[1]~v))

::method xi_nsobject_init
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsobject_self
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsobject_class
  use strict arg o, args
  return .OcV~new("#", o~cls)
::method xi_nsobject_superclass
  use strict arg o, args
  return .OcV~new("#", o~cls~up)
::method xi_nsobject_isKindOfClass_
  use strict arg o, args
  if args[1]~v == .nil then return self~yes(.false)
  return self~yes(o~cls~under(args[1]~v))
::method xi_nsobject_isMemberOfClass_
  use strict arg o, args
  return self~yes(o~cls == args[1]~v)
::method xi_nsobject_respondsToSelector_
  use strict arg o, args
  return self~yes(self~responds(o, args[1]~v))
::method xi_nsobject_conformsToProtocol_
  use strict arg o, args
  return self~yes(self~follows(o~cls, args[1]~v))
::method xi_nsobject_isEqual_
  use strict arg o, args
  return self~yes(o == args[1]~v)
::method xi_nsobject_hash
  use strict arg o, args
  return .OcV~new("ulong", 105553116266496 + o~id * 16)
::method xi_nsobject_description
  use strict arg o, args
  self~note("ADDRESS", "the description of" self~article(o~cls~name) "holds its address: it is made up here, and differs from run to run elsewhere")
  return self~some(self~fresh(self~newString("<" || o~cls~name || ":" self~address(o) || ">")), "@NSString")
::method xi_nsobject_debugDescription
  use strict arg o, args
  return self~send(.OcV~new("@", o), "description", .array~new)
::method performed private
  use strict arg o, s, args
  if s == .nil then self~throwNew("NSInvalidArgumentException", "-performSelector: with a null selector")
  return self~send(.OcV~new("@", o), s, args)
::method xi_nsobject_performSelector_
  use strict arg o, args
  return self~performed(o, args[1]~v, .array~new)
::method xi_nsobject_performSelector_withObject_
  use strict arg o, args
  a = .array~new; if args[1]~v \== .nil then if args[1]~v~countStr(":") > 0 then a = .array~of(args[2])
  return self~performed(o, args[1]~v, a)
::method xi_nsobject_performSelector_withObject_withObject_
  use strict arg o, args
  return self~performed(o, args[1]~v, .array~of(args[2], args[3]))
::method xi_nsobject_retain
  use strict arg o, args
  self~keep(o)
  return .OcV~new("@", o)
::method xi_nsobject_release
  use strict arg o, args
  self~drop(o)
  return .OcV~new("void", .nil)
::method xi_nsobject_autorelease
  use strict arg o, args
  self~later(o)
  return .OcV~new("@", o)
::method xi_nsobject_retainCount
  use strict arg o, args
  n = o~rc; if n < 0 then n = 18446744073709551615
  self~note("RETAIN_COUNT", "retainCount is not to be relied on: Foundation keeps objects for reasons of its own")
  return .OcV~new("ulong", n)
::method xi_nsobject_copy
  use strict arg o, args
  if o~data~isA(.OcBlock) then do; self~keep(o); if self~arc then self~later(o); return .OcV~new("@", o); end
  return self~send(.OcV~new("@", o), "copyWithZone:", .array~of(.OcV~new("@", .nil)))
::method xi_nsobject_mutableCopy
  use strict arg o, args
  return self~send(.OcV~new("@", o), "mutableCopyWithZone:", .array~of(.OcV~new("@", .nil)))
::method xi_nsobject_dealloc
  use strict arg o, args
  if \o~dying then self~refuse("DEALLOC", "dealloc is sent by the last release, never by the author")
  self~finish(o)
  return .OcV~new("void", .nil)
::method xi_nsobject_doesNotRecognizeSelector_
  use strict arg o, args
  self~notRecognized("-", o, args[1]~v)
::method xi_nsobject_valueForKey_
  use strict arg o, args
  if o~cls~builtin then self~refuse("NOT_HERE", "valueForKey: on" self~article(o~cls~name))
  k = self~text(self~obj(args, 1))
  up = k~left(1)~upper || k~substr(2); getter = ""
  do g over .array~of("get" || up, k, "is" || up); if self~finds2(o~cls, g) then do; getter = g; leave; end; end
  if getter \== "" then v = self~send(.OcV~new("@", o), getter, .array~new)
  else do
    c = .nil
    do n over .array~of("_" || k, "_is" || up, k, "is" || up); if o~ivars~hasIndex(n) then do; c = o~ivars[n]; leave; end; end
    if c == .nil then self~throwNew("NSUnknownKeyException", "[<" || o~cls~name self~address(o) || "> valueForUndefinedKey:]: this class is not key value coding-compliant for the key" k || ".")
    v = self~load(c)
  end
  if self~number(v~t) then return .OcV~new("@NSNumber", self~newNumber(v))
  return v
::method xi_nsobject_setValue_forKey_
  use strict arg o, args
  k = self~text(self~obj(args, 2)); s = "set" || k~left(1)~upper || k~substr(2) || ":"
  c = .nil
  do n over .array~of("_" || k, k); if o~ivars~hasIndex(n) then do; c = o~ivars[n]; leave; end; end
  x = args[1]; if c \== .nil then if self~number(c~t) & self~boxed(x~v) then x = x~v~data
  if self~finds2(o~cls, s) then self~send(.OcV~new("@", o), s, .array~of(x))
  else if c \== .nil then do; self~willChange(o, k); self~store(c, x); self~didChange(o, k); end
  else self~throwNew("NSUnknownKeyException", "[<" || o~cls~name self~address(o) || "> setValue:forUndefinedKey:]: this class is not key value coding-compliant for the key" k || ".")
  return .OcV~new("void", .nil)

/* ---- NSString ---- */
::method str private            /* a new string for the program */
  use strict arg s, cls = "NSString"
  return .OcV~new("@" || cls, self~fresh(self~newString(s, cls)))
::method made private           /* of the class the message was sent to */
  use strict arg c, s
  return self~str(s, c~name)
::method xc_nsstring_string
  use strict arg c, args
  return self~made(c, "")
::method xc_nsstring_stringWithFormat_
  use strict arg c, args
  return self~made(c, self~format(self~needText(args, 1, "stringWithFormat:"), args, 2))
::method xc_nsstring_stringWithString_
  use strict arg c, args
  return self~made(c, self~needText(args, 1, "stringWithString:"))
::method xc_nsstring_stringWithUTF8String_
  use strict arg c, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** +[NSString stringWithUTF8String:]: NULL cString")
  return self~made(c, self~cText(self~convert(args[1], "cstr")))
::method xi_nsstring_init
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsstring_initWithFormat_
  use strict arg o, args
  o~data = .mutableBuffer~new(self~format(self~needText(args, 1, "initWithFormat:"), args, 2))
  return .OcV~new("@NSString", o)
::method xi_nsstring_initWithString_
  use strict arg o, args
  o~data = .mutableBuffer~new(self~needText(args, 1, "initWithString:"))
  return .OcV~new("@NSString", o)
::method xi_nsstring_initWithUTF8String_
  use strict arg o, args
  o~data = .mutableBuffer~new(self~cText(self~convert(args[1], "cstr")))
  return .OcV~new("@NSString", o)
::method xi_nsstring_length
  use strict arg o, args
  return .OcV~new("ulong", self~units(o~data~string))
::method xi_nsstring_description
  use strict arg o, args
  return .OcV~new("@NSString", o)
::method xi_nsstring_hash
  use strict arg o, args
  h = 5381; do i = 1 to o~data~length; h = (h * 33 + o~data~subchar(i)~c2d) // 4294967296; end
  return .OcV~new("ulong", h)
::method xi_nsstring_UTF8String
  use strict arg o, args
  return .OcV~new("cstr", o~data~string)
::method xi_nsstring_characterAtIndex_
  use strict arg o, args
  s = self~plainText(o~data~string); i = self~int(args, 1)
  if i >= s~length then self~beyond("-[NSString characterAtIndex:]", i, s~length)
  return .OcV~new("ushort", s~subchar(i + 1)~c2d)
::method beyond private
  use strict arg who, i, n
  if n = 0 then b = "for empty array"
  else b = "[0 .." (n - 1) || "]"
  self~throwNew("NSRangeException", "***" who || ": index" i "beyond bounds" b)
::method xi_nsstring_isEqualToString_
  use strict arg o, args
  b = self~obj(args, 1)
  if \self~isText(b) then return self~yes(.false)
  self~living(b)
  return self~yes(o~data~string == b~data~string)
::method xi_nsstring_isEqual_
  use strict arg o, args
  return self~xi_nsstring_isEqualToString_(o, args)
::method xi_nsstring_uppercaseString
  use strict arg o, args
  return self~str(o~data~string~upper)
::method xi_nsstring_lowercaseString
  use strict arg o, args
  return self~str(o~data~string~lower)
::method xi_nsstring_capitalizedString
  use strict arg o, args
  s = o~data~string~lower; r = ""; start = .true
  do i = 1 to s~length
    c = s~subchar(i); if start then c = c~upper
    start = c~datatype("W") = 0 & \c~datatype("M") & c \== "'"
    r = r || c
  end
  return self~str(r)
::method xi_nsstring_stringByAppendingString_
  use strict arg o, args
  return self~str(o~data~string || self~needText(args, 1, "-[NSString stringByAppendingString:]"))
::method xi_nsstring_stringByAppendingFormat_
  use strict arg o, args
  return self~str(o~data~string || self~format(self~needText(args, 1, "stringByAppendingFormat:"), args, 2))
::method cut private
  use strict arg o, from, n, who
  s = self~plainText(o~data~string)
  if from + n > s~length then self~throwNew("NSRangeException", "***" who || ": Index" (from + n) "out of bounds; string length" s~length)
  return self~str(s~substr(from + 1, n))
::method xi_nsstring_substringFromIndex_
  use strict arg o, args
  i = self~int(args, 1); n = o~data~length
  if i > n then self~throwNew("NSRangeException", "*** -[NSString substringFromIndex:]: Index" i "out of bounds; string length" n)
  return self~cut(o, i, n - i, "")
::method xi_nsstring_substringToIndex_
  use strict arg o, args
  return self~cut(o, 0, self~int(args, 1), "-[NSString substringToIndex:]")
::method xi_nsstring_substringWithRange_
  use strict arg o, args
  r = args[1]~v
  return self~cut(o, self~field(r, "location"), self~field(r, "length"), "-[NSString substringWithRange:]")
::method xi_nsstring_rangeOfString_
  use strict arg o, args
  f = self~needText(args, 1, "-[NSString rangeOfString:]"); p = 0
  if f \== "" then p = self~plainText(o~data~string)~pos(f)
  if p = 0 then return self~range2(9223372036854775807, 0)
  return self~range2(p - 1, f~length)
::method xi_nsstring_hasPrefix_
  use strict arg o, args
  f = self~needText(args, 1, "-[NSString hasPrefix:]")
  return self~yes(o~data~string~startsWith(f) & f \== "")
::method xi_nsstring_hasSuffix_
  use strict arg o, args
  f = self~needText(args, 1, "-[NSString hasSuffix:]")
  return self~yes(o~data~string~endsWith(f) & f \== "")
::method xi_nsstring_containsString_
  use strict arg o, args
  f = self~needText(args, 1, "-[NSString containsString:]")
  return self~yes(o~data~string~pos(f) > 0)
::method xi_nsstring_componentsSeparatedByString_
  use strict arg o, args
  f = self~needText(args, 1, "componentsSeparatedByString:"); s = o~data~string; a = .array~new
  do while f \== "" & s~pos(f) > 0; p = s~pos(f); a~append(s~left(p - 1)); s = s~substr(p + f~length); end
  a~append(s); b = .array~new
  do x over a; n = self~newString(x); b~append(n); end
  r = self~newArrayObject(b, "NSArray"); do n over b; self~drop(n); end
  return .OcV~new("@NSArray", self~fresh(r))
::method xi_nsstring_stringByReplacingOccurrencesOfString_withString_
  use strict arg o, args
  f = self~needText(args, 1, "stringByReplacing.."); t = self~needText(args, 2, "stringByReplacing..")
  if f == "" then return self~str(o~data~string)
  return self~str(o~data~string~changeStr(f, t))
::method xi_nsstring_stringByTrimmingCharactersInSet_
  use strict arg o, args
  c = self~obj(args, 1)
  if c == .nil then self~throwNew("NSInvalidArgumentException", "*** stringByTrimmingCharactersInSet: nil argument")
  s = o~data~string; set = c~data; p = s~verify(set)
  if p = 0 then return self~str("")
  return self~str(s~reverse~substr(s~reverse~verify(set))~reverse~substr(p))
::method leading private         /* the number a string begins with */
  use strict arg s, real
  s = s~strip("L", " " || "090a0d"x); g = ""
  if "+-"~pos(s~left(1)) > 0 & s \== "" then do; g = s~left(1); s = s~substr(2); end
  p = s~verify("0123456789"); if p = 0 then p = s~length + 1
  d = s~left(p - 1); s = s~substr(p)
  if real then do
    if s~left(1) == "." then do
      q = s~verify("0123456789", "N", 2); if q = 0 then q = s~length + 1
      if q > 2 then d = d || s~left(q - 1); s = s~substr(q)
    end
    if d \== "" & s~left(1)~upper == "E" then do
      q = 2; if "+-"~pos(s~substr(2, 1)) > 0 then q = 3
      e = s~verify("0123456789", "N", q); if e = 0 then e = s~length + 1
      if e > q then d = d || s~left(e - 1)
    end
  end
  if d == "" | d == "." then return 0
  if real & d = 0 & g == "-" then self~minusZero
  return (g || d) + 0
::method clamp private
  use strict arg v, t
  r = .OcInt~range(t)
  return max(r[1], min(r[2], v))
::method xi_nsstring_intValue
  use strict arg o, args
  return .OcV~new("int", self~clamp(self~leading(o~data~string, .false), "int"))
::method xi_nsstring_integerValue
  use strict arg o, args
  return .OcV~new("long", self~clamp(self~leading(o~data~string, .false), "long"))
::method xi_nsstring_doubleValue
  use strict arg o, args
  return .OcV~new("double", .OcFloat~round(self~leading(o~data~string, .true)))
::method xi_nsstring_floatValue
  use strict arg o, args
  return .OcV~new("float", .OcFloat~round(self~leading(o~data~string, .true), 24))
::method xi_nsstring_boolValue
  use strict arg o, args
  s = o~data~string~strip("L")~strip("L", "+")~strip("L", "-")~strip("L", "0")
  return self~yes("YyTt123456789"~pos(s~left(1)) > 0 & s \== "")
::method order private
  use strict arg a, b
  if a == b then return .OcV~new("long", 0)
  if a << b then return .OcV~new("long", -1)
  return .OcV~new("long", 1)
::method xi_nsstring_compare_
  use strict arg o, args
  return self~order(o~data~string, self~needText(args, 1, "compare:"))
::method xi_nsstring_caseInsensitiveCompare_
  use strict arg o, args
  return self~order(o~data~string~lower, self~needText(args, 1, "caseInsensitiveCompare:")~lower)
::method owned private          /* copy and mutableCopy: the caller owns it */
  use strict arg o, t
  if self~arc then self~later(o)
  return .OcV~new(t, o)
::method xi_nsstring_copy
  use strict arg o, args
  if o~cls~name == "NSString" then do; self~keep(o); return self~owned(o, "@NSString"); end
  return self~owned(self~newString(o~data~string), "@NSString")
::method xi_nsstring_mutableCopy
  use strict arg o, args
  return self~owned(self~newString(o~data~string, "NSMutableString"), "@NSMutableString")
::method xc_nsmutablestring_stringWithCapacity_
  use strict arg c, args
  return self~str("", "NSMutableString")
::method xi_nsmutablestring_initWithCapacity_
  use strict arg o, args
  return .OcV~new("@NSMutableString", o)
::method xi_nsmutablestring_appendString_
  use strict arg o, args
  o~data~append(self~needText(args, 1, "-[NSMutableString appendString:]")); return .OcV~new("void", .nil)
::method xi_nsmutablestring_appendFormat_
  use strict arg o, args
  o~data~append(self~format(self~needText(args, 1, "appendFormat:"), args, 2)); return .OcV~new("void", .nil)
::method xi_nsmutablestring_setString_
  use strict arg o, args
  o~data = .mutableBuffer~new(self~needText(args, 1, "setString:")); return .OcV~new("void", .nil)
::method xi_nsmutablestring_insertString_atIndex_
  use strict arg o, args
  i = self~int(args, 2); if i > o~data~length then self~beyond("-[NSMutableString insertString:atIndex:]", i, o~data~length)
  s = o~data~string; o~data = .mutableBuffer~new(s~left(i) || self~needText(args, 1, "insertString:") || s~substr(i + 1)); return .OcV~new("void", .nil)
::method xi_nsmutablestring_deleteCharactersInRange_
  use strict arg o, args
  a = self~field(args[1]~v, "location"); n = self~field(args[1]~v, "length"); s = o~data~string
  if a + n > s~length then self~throwNew("NSRangeException", "*** -[NSMutableString deleteCharactersInRange:]: Range or index out of bounds")
  o~data = .mutableBuffer~new(s~left(a) || s~substr(a + n + 1)); return .OcV~new("void", .nil)
::method xc_nscharacterset_whitespaceCharacterSet
  use strict arg c, args
  o = self~create("NSCharacterSet"); o~data = " " || "09"x; return .OcV~new("@NSCharacterSet", self~fresh(o))
::method xc_nscharacterset_whitespaceAndNewlineCharacterSet
  use strict arg c, args
  o = self~create("NSCharacterSet"); o~data = " " || "090a0b0c0d"x; return .OcV~new("@NSCharacterSet", self~fresh(o))
::method xc_nscharacterset_newlineCharacterSet
  use strict arg c, args
  o = self~create("NSCharacterSet"); o~data = "0a0b0c0d"x; return .OcV~new("@NSCharacterSet", self~fresh(o))
::method xc_nscharacterset_characterSetWithCharactersInString_
  use strict arg c, args
  o = self~create("NSCharacterSet"); o~data = self~needText(args, 1, "characterSet.."); return .OcV~new("@NSCharacterSet", self~fresh(o))

/* ---- NSNumber ---- */
::method boxAs private
  use strict arg args, t
  return .OcV~new("@NSNumber", self~newNumber(.OcV~new(t, self~convert(args[1], t))))
::method xc_nsnumber_numberWithInt_
  use strict arg c, args
  return self~boxAs(args, "int")
::method xc_nsnumber_numberWithInteger_
  use strict arg c, args
  return self~boxAs(args, "long")
::method xc_nsnumber_numberWithLong_
  use strict arg c, args
  return self~boxAs(args, "long")
::method xc_nsnumber_numberWithUnsignedInteger_
  use strict arg c, args
  return self~boxAs(args, "ulong")
::method xc_nsnumber_numberWithUnsignedInt_
  use strict arg c, args
  return self~boxAs(args, "uint")
::method xc_nsnumber_numberWithDouble_
  use strict arg c, args
  return self~boxAs(args, "double")
::method xc_nsnumber_numberWithFloat_
  use strict arg c, args
  return self~boxAs(args, "float")
::method xc_nsnumber_numberWithBool_
  use strict arg c, args
  return self~boxAs(args, "bool")
::method xc_nsnumber_numberWithChar_
  use strict arg c, args
  return self~boxAs(args, "char")
::method xi_nsnumber_initWithInt_
  use strict arg o, args
  o~data = .OcV~new("int", self~convert(args[1], "int")); return .OcV~new("@NSNumber", o)
::method xi_nsnumber_initWithDouble_
  use strict arg o, args
  o~data = .OcV~new("double", self~convert(args[1], "double")); return .OcV~new("@NSNumber", o)
::method as private
  use strict arg o, t
  if t \== "double" & t \== "float" & self~whole(t) & \self~whole(o~data~t) then return .OcV~new(t, self~wrap(o~data~v % 1, t))
  return .OcV~new(t, self~convert(o~data, t))
::method xi_nsnumber_intValue
  use strict arg o, args
  return self~as(o, "int")
::method xi_nsnumber_charValue
  use strict arg o, args
  return self~as(o, "char")
::method xi_nsnumber_integerValue
  use strict arg o, args
  return self~as(o, "long")
::method xi_nsnumber_longValue
  use strict arg o, args
  return self~as(o, "long")
::method xi_nsnumber_unsignedIntegerValue
  use strict arg o, args
  return self~as(o, "ulong")
::method xi_nsnumber_unsignedIntValue
  use strict arg o, args
  return self~as(o, "uint")
::method xi_nsnumber_doubleValue
  use strict arg o, args
  return self~as(o, "double")
::method xi_nsnumber_floatValue
  use strict arg o, args
  return self~as(o, "float")
::method xi_nsnumber_boolValue
  use strict arg o, args
  return .OcV~new("bool", o~data~v \= 0)
::method xi_nsnumber_isEqualToNumber_
  use strict arg o, args
  b = self~obj(args, 1); if \self~boxed(b) then return self~yes(.false)
  numeric digits 420; return self~yes(o~data~v = b~data~v)
::method xi_nsnumber_isEqual_
  use strict arg o, args
  return self~xi_nsnumber_isEqualToNumber_(o, args)
::method xi_nsnumber_hash
  use strict arg o, args
  return .OcV~new("ulong", self~wrap(abs(o~data~v % 1), "ulong"))
::method xi_nsnumber_compare_
  use strict arg o, args
  b = self~obj(args, 1); if \self~boxed(b) then self~throwNew("NSInvalidArgumentException", "*** -[NSNumber compare:]: nil argument")
  numeric digits 420; return .OcV~new("long", (o~data~v - b~data~v)~sign)
::method xi_nsnumber_stringValue
  use strict arg o, args
  if self~whole(o~data~t) then return self~str(o~data~v)
  bits = 53; if o~data~t == "float" then bits = 24
  return self~str(.OcFloat~shortest(o~data~v, bits))
::method xi_nsnumber_description
  use strict arg o, args
  return self~xi_nsnumber_stringValue(o, args)
::method xi_nsnumber_copy
  use strict arg o, args
  self~keep(o); return self~owned(o, "@NSNumber")

/* ---- NSArray ---- */
::method listed private         /* a, b, nil */
  use strict arg args
  a = .array~new; ended = .false
  do x over args; v = self~convert(x, "@"); if v == .nil then do; ended = .true; leave; end; a~append(v); end
  if \ended then self~refuse("NO_NIL", "the list has no nil at its end: the program would read on into whatever comes next")
  if a~items < args~items - 1 then self~note("NIL_IN_LIST", "a nil in the middle ends the list there: what follows is lost")
  return a
::method arr private
  use strict arg a, cls = "NSArray"
  return .OcV~new("@" || cls, self~fresh(self~newArrayObject(a, cls)))
::method xc_nsarray_array
  use strict arg c, args
  return self~arr(.array~new, c~name)
::method xc_nsarray_arrayWithObjects_
  use strict arg c, args
  return self~arr(self~listed(args), c~name)
::method xc_nsarray_arrayWithObject_
  use strict arg c, args
  return self~arr(.array~of(self~notNil(args, 1, "arrayWithObject:")), c~name)
::method xc_nsarray_arrayWithArray_
  use strict arg c, args
  return self~arr(self~itemsOf(args[1]), c~name)
::method xc_nsmutablearray_arrayWithCapacity_
  use strict arg c, args
  return self~arr(.array~new, c~name)
::method itemsOf private
  use strict arg x
  if x~v == .nil then return .array~new
  if \self~kindOf(x~v, "NSArray") then self~throwNew("NSInvalidArgumentException", "*** array argument is not an NSArray")
  return x~v~data~copy
::method notNil private
  use strict arg args, i, who
  o = self~obj(args, i)
  if o == .nil then self~throwNew("NSInvalidArgumentException", "***" who || ": object cannot be nil")
  self~living(o)
  return o
::method fill private
  use strict arg o, a
  do x over a; self~keep(x); o~data~append(x); end
  return .OcV~new("@" || o~cls~name, o)
::method xi_nsarray_init
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsarray_initWithObjects_
  use strict arg o, args
  return self~fill(o, self~listed(args))
::method xi_nsarray_initWithArray_
  use strict arg o, args
  return self~fill(o, self~itemsOf(args[1]))
::method xi_nsmutablearray_initWithCapacity_
  use strict arg o, args
  return .OcV~new("@NSMutableArray", o)
::method xi_nsarray_count
  use strict arg o, args
  return .OcV~new("ulong", o~data~items)
::method xi_nsarray_objectAtIndex_
  use strict arg o, args
  i = self~int(args, 1); n = o~data~items
  if i >= n then self~beyond("-[__NSArray objectAtIndex:]", i, n)
  return self~lent(o~data[i + 1])
::method lent private           /* an item answered: kept until the statement ends */
  use strict arg x
  if x~isA(.OcObject) then if self~arc & x~rc >= 0 & \x~dying then do; self~keep(x); self~later(x); end
  return .OcV~new("@", x)
::method xi_nsarray_objectAtIndexedSubscript_
  use strict arg o, args
  return self~xi_nsarray_objectAtIndex_(o, args)
::method xi_nsarray_firstObject
  use strict arg o, args
  if o~data~items = 0 then return .OcV~new("@", .nil)
  return self~lent(o~data[1])
::method xi_nsarray_lastObject
  use strict arg o, args
  if o~data~items = 0 then return .OcV~new("@", .nil)
  return self~lent(o~data~lastItem)
::method where private
  use strict arg o, x
  if x == .nil then return 0
  do i = 1 to o~data~items; if self~same(x, o~data[i]) then return i; end
  return 0
::method xi_nsarray_containsObject_
  use strict arg o, args
  return self~yes(self~where(o, self~obj(args, 1)) > 0)
::method xi_nsarray_indexOfObject_
  use strict arg o, args
  i = self~where(o, self~obj(args, 1)); if i = 0 then return .OcV~new("ulong", 9223372036854775807)
  return .OcV~new("ulong", i - 1)
::method xi_nsarray_arrayByAddingObject_
  use strict arg o, args
  a = o~data~copy; a~append(self~notNil(args, 1, "arrayByAddingObject:")); return self~arr(a)
::method xi_nsarray_componentsJoinedByString_
  use strict arg o, args
  f = self~needText(args, 1, "componentsJoinedByString:"); s = ""; n = 0
  do x over o~data; n = n + 1; if n > 1 then s = s || f; s = s || self~plain(x); end
  return self~str(s)
::method ordered private        /* a stable merge sort: how is a selector or a block */
  use strict arg a, how
  if a~items < 2 then return a
  m = a~items % 2; l = self~ordered(a~section(1, m), how); r = self~ordered(a~section(m + 1), how)
  out = .array~new; i = 1; j = 1
  do while i <= l~items & j <= r~items
    x = .OcV~new("@", l[i]); y = .OcV~new("@", r[j])
    if how~isA(.OcObject) then c = self~callBlock(how, .array~of(x, y))
    else c = self~send(x, how, .array~of(y))
    if c~v > 0 then do; out~append(r[j]); j = j + 1; end
    else do; out~append(l[i]); i = i + 1; end
  end
  do i = i to l~items; out~append(l[i]); end
  do j = j to r~items; out~append(r[j]); end
  return out
::method xi_nsarray_sortedArrayUsingSelector_
  use strict arg o, args
  return self~arr(self~ordered(o~data, args[1]~v))
::method xi_nsarray_sortedArrayUsingComparator_
  use strict arg o, args
  return self~arr(self~ordered(o~data, args[1]~v))
::method xi_nsmutablearray_sortUsingSelector_
  use strict arg o, args
  o~data = self~ordered(o~data, args[1]~v); return .OcV~new("void", .nil)
::method xi_nsmutablearray_sortUsingComparator_
  use strict arg o, args
  o~data = self~ordered(o~data, args[1]~v); return .OcV~new("void", .nil)
::method flag private
  c = .OcCell~new("bool", "stop"); c~v = 0; c~set = .true
  return c
::method xi_nsarray_enumerateObjectsUsingBlock_
  use strict arg o, args
  stop = self~flag; i = 0; before = o~mut
  do x over o~data~copy
    b = args[1]~v
    self~callBlock(b, .array~of(.OcV~new("@", x), .OcV~new("ulong", i), .OcV~new("^bool", .OcPtr~new(.array~of(stop), 1))))
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || o~cls~name || "> was mutated while being enumerated.")
    if stop~v \= 0 then leave
    i = i + 1
  end
  return .OcV~new("void", .nil)
::method xi_nsarray_subarrayWithRange_
  use strict arg o, args
  a = self~field(args[1]~v, "location"); n = self~field(args[1]~v, "length")
  if a + n > o~data~items then self~throwNew("NSRangeException", "*** -[NSArray subarrayWithRange:]: range {" || a || "," n || "} extends beyond bounds")
  return self~arr(o~data~section(a + 1, n))
::method xi_nsarray_objectEnumerator
  use strict arg o, args
  e = self~newArrayObject(o~data~copy, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method xi_nsarray_reverseObjectEnumerator
  use strict arg o, args
  a = .array~new; do i = o~data~items to 1 by -1; a~append(o~data[i]); end
  e = self~newArrayObject(a, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method xi_nsenumerator_nextObject
  use strict arg o, args
  if o~data~items = 0 then return .OcV~new("@", .nil)
  x = o~data[1]; o~data~delete(1); self~living(x); self~later(x); return .OcV~new("@", x)
::method xi_nsenumerator_allObjects
  use strict arg o, args
  a = o~data; o~data = .array~new; do x over a; self~later(x); end; return self~arr(a)
::method xi_nsarray_isEqualToArray_
  use strict arg o, args
  b = self~obj(args, 1); if \self~kindOf(b, "NSArray") then return self~yes(.false)
  if b~data~items \= o~data~items then return self~yes(.false)
  do i = 1 to b~data~items; if \self~same(o~data[i], b~data[i]) then return self~yes(.false); end
  return self~yes(.true)
::method xi_nsarray_isEqual_
  use strict arg o, args
  return self~xi_nsarray_isEqualToArray_(o, args)
::method xi_nsarray_hash
  use strict arg o, args
  return .OcV~new("ulong", o~data~items)
::method xi_nsarray_makeObjectsPerformSelector_
  use strict arg o, args
  do x over o~data~copy; self~send(.OcV~new("@", x), args[1]~v, .array~new); end
  return .OcV~new("void", .nil)
::method xi_nsarray_copy
  use strict arg o, args
  if o~cls~name == "NSArray" then do; self~keep(o); return self~owned(o, "@NSArray"); end
  return self~owned(self~newArrayObject(o~data~copy, "NSArray"), "@NSArray")
::method xi_nsarray_mutableCopy
  use strict arg o, args
  return self~owned(self~newArrayObject(o~data~copy, "NSMutableArray"), "@NSMutableArray")
::method xi_nsarray_description
  use strict arg o, args
  return self~str(self~shown(o, 0))
::method changed private
  use strict arg o
  o~mut = o~mut + 1; self~touchObject(o, .true)
  return .OcV~new("void", .nil)
::method xi_nsmutablearray_addObject_
  use strict arg o, args
  x = self~notNil(args, 1, "-[__NSArrayM addObject:]"); self~keep(x); o~data~append(x); return self~changed(o)
::method xi_nsmutablearray_insertObject_atIndex_
  use strict arg o, args
  x = self~notNil(args, 1, "-[__NSArrayM insertObject:atIndex:]"); i = self~int(args, 2); n = o~data~items
  if i > n then self~beyond("-[__NSArrayM insertObject:atIndex:]", i, n)
  self~keep(x); if i = n then o~data~append(x)
  else do; if i = 0 then o~data~insert(x, .nil); else o~data~insert(x, i); end
  return self~changed(o)
::method xi_nsmutablearray_removeObjectAtIndex_
  use strict arg o, args
  i = self~int(args, 1); n = o~data~items
  if i >= n then self~beyond("-[__NSArrayM removeObjectAtIndex:]", i, n)
  x = o~data[i + 1]; o~data~delete(i + 1); self~drop(x); return self~changed(o)
::method xi_nsmutablearray_removeLastObject
  use strict arg o, args
  if o~data~items = 0 then self~throwNew("NSRangeException", "*** -[__NSArrayM removeLastObject]: index 18446744073709551615 beyond bounds for empty array")
  x = o~data~lastItem; o~data~delete(o~data~items); self~drop(x); return self~changed(o)
::method xi_nsmutablearray_removeObject_
  use strict arg o, args
  t = self~obj(args, 1); a = .array~new; gone = .array~new
  do x over o~data; if t \== .nil, self~same(t, x) then gone~append(x); else a~append(x); end
  o~data = a; do x over gone; self~drop(x); end
  if gone~items = 0 then return .OcV~new("void", .nil)
  return self~changed(o)
::method xi_nsmutablearray_removeAllObjects
  use strict arg o, args
  a = o~data; o~data = .array~new; do i = a~items to 1 by -1; self~drop(a[i]); end
  return self~changed(o)
::method xi_nsmutablearray_replaceObjectAtIndex_withObject_
  use strict arg o, args
  x = self~notNil(args, 2, "-[__NSArrayM replaceObjectAtIndex:withObject:]"); i = self~int(args, 1); n = o~data~items
  if i >= n then self~beyond("-[__NSArrayM replaceObjectAtIndex:withObject:]", i, n)
  self~keep(x); old = o~data[i + 1]; o~data[i + 1] = x; self~drop(old); return self~changed(o)
::method xi_nsmutablearray_setObject_atIndexedSubscript_
  use strict arg o, args
  x = self~notNil(args, 1, "-[__NSArrayM setObject:atIndexedSubscript:]"); i = self~int(args, 2); n = o~data~items
  if i > n then self~beyond("-[__NSArrayM setObject:atIndexedSubscript:]", i, n)
  self~keep(x)
  if i = n then o~data~append(x)
  else do; old = o~data[i + 1]; o~data[i + 1] = x; self~drop(old); end
  return self~changed(o)
::method xi_nsmutablearray_addObjectsFromArray_
  use strict arg o, args
  do x over self~itemsOf(args[1]); self~keep(x); o~data~append(x); end
  return self~changed(o)
::method xi_nsmutablearray_exchangeObjectAtIndex_withObjectAtIndex_
  use strict arg o, args
  i = self~int(args, 1); j = self~int(args, 2); n = o~data~items
  if max(i, j) >= n then self~beyond("-[__NSArrayM exchangeObjectAtIndex:withObjectAtIndex:]", max(i, j), n)
  x = o~data[i + 1]; o~data[i + 1] = o~data[j + 1]; o~data[j + 1] = x; return self~changed(o)

/* ---- NSDictionary ---- */
::method tablePut
  use strict arg o, k, x
  t = o~data; i = t~at(k)
  self~keep(x)
  if i > 0 then do; old = t~values[i]; t~values[i] = x; self~drop(old); return; end
  c = k
  if \self~isText(k) & \self~boxed(k) & k~isA(.OcObject) then if \self~finds2(k~cls, "copyWithZone:") & k~cls~builtin = .false then self~notRecognized("-", k, "copyWithZone:")
  if self~isText(k) | k~cls~builtin = .false then do; c = self~copyOf(k); if self~arc then self~keep(c); end
  else self~keep(c)
  if k~cls~builtin = .false then if self~own(k~cls, "isEqual:") \= self~own(k~cls, "hash") then self~note("EQUAL_WITHOUT_HASH", k~cls~name "has only one of isEqual: and hash: as a key it will not be found again reliably")
  t~add(c, x)
::method own private
  use strict arg c, sel
  do while c \== .nil; if c~imeth~hasIndex(sel) then return .true; c = c~up; end
  return .false
::method newTable private
  use strict arg cls
  o = self~create(cls); o~data = .OcTable~new(self)
  return o
::method pairs private          /* value, key, value, key, nil */
  use strict arg o, args
  a = self~listed(args)
  if a~items // 2 = 1 then self~throwNew("NSInvalidArgumentException", "*** dictionaryWithObjectsAndKeys: second object of each pair must be non-nil")
  do i = 1 to a~items by 2; self~tablePut(o, a[i + 1], a[i]); end
::method dic private
  use strict arg o
  return .OcV~new("@" || o~cls~name, self~fresh(o))
::method xc_nsdictionary_dictionary
  use strict arg c, args
  return self~dic(self~newTable(c~name))
::method xc_nsmutabledictionary_dictionaryWithCapacity_
  use strict arg c, args
  return self~dic(self~newTable(c~name))
::method xc_nsdictionary_dictionaryWithObjectsAndKeys_
  use strict arg c, args
  o = self~newTable(c~name); self~pairs(o, args); return self~dic(o)
::method xc_nsdictionary_dictionaryWithObject_forKey_
  use strict arg c, args
  o = self~newTable(c~name); self~tablePut(o, self~notNil(args, 2, "dictionaryWithObject:forKey:"), self~notNil(args, 1, "dictionaryWithObject:forKey:")); return self~dic(o)
::method xc_nsdictionary_dictionaryWithObjects_forKeys_
  use strict arg c, args
  a = self~itemsOf(args[1]); k = self~itemsOf(args[2])
  if a~items \= k~items then self~throwNew("NSInvalidArgumentException", "*** dictionaryWithObjects:forKeys:: count of objects (" || a~items || ") differs from count of keys (" || k~items || ")")
  o = self~newTable(c~name); do i = 1 to a~items; self~tablePut(o, k[i], a[i]); end
  return self~dic(o)
::method takeAll private
  use strict arg o, x
  if x~v == .nil then return
  if \self~kindOf(x~v, "NSDictionary") then self~throwNew("NSInvalidArgumentException", "*** dictionary argument is not an NSDictionary")
  t = x~v~data; do i = 1 to t~keys~items; self~tablePut(o, t~keys[i], t~values[i]); end
::method xc_nsdictionary_dictionaryWithDictionary_
  use strict arg c, args
  o = self~newTable(c~name); self~takeAll(o, args[1]); return self~dic(o)
::method xi_nsdictionary_init
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsdictionary_initWithObjectsAndKeys_
  use strict arg o, args
  self~pairs(o, args); return .OcV~new("@NSDictionary", o)
::method xi_nsdictionary_initWithDictionary_
  use strict arg o, args
  self~takeAll(o, args[1]); return .OcV~new("@NSDictionary", o)
::method xi_nsmutabledictionary_initWithCapacity_
  use strict arg o, args
  return .OcV~new("@NSMutableDictionary", o)
::method xi_nsdictionary_count
  use strict arg o, args
  return .OcV~new("ulong", o~data~keys~items)
::method xi_nsdictionary_objectForKey_
  use strict arg o, args
  k = self~obj(args, 1); if k == .nil then return .OcV~new("@", .nil)
  i = o~data~at(k); if i = 0 then return .OcV~new("@", .nil)
  return self~lent(o~data~values[i])
::method xi_nsdictionary_objectForKeyedSubscript_
  use strict arg o, args
  return self~xi_nsdictionary_objectForKey_(o, args)
::method xi_nsdictionary_valueForKey_
  use strict arg o, args
  return self~xi_nsdictionary_objectForKey_(o, args)
::method xi_nsdictionary_allKeys
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); return self~arr(o~data~keys~copy)
::method xi_nsdictionary_allValues
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); return self~arr(o~data~values~copy)
::method xi_nsdictionary_keyEnumerator
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); e = self~newArrayObject(o~data~keys~copy, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method xi_nsdictionary_enumerateKeysAndObjectsUsingBlock_
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); stop = self~flag; t = o~data~copy; before = o~mut
  do i = 1 to t~keys~items
    self~callBlock(args[1]~v, .array~of(.OcV~new("@", t~keys[i]), .OcV~new("@", t~values[i]), .OcV~new("^bool", .OcPtr~new(.array~of(stop), 1))))
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || o~cls~name || "> was mutated while being enumerated.")
    if stop~v \= 0 then leave
  end
  return .OcV~new("void", .nil)
::method xi_nsdictionary_isEqualToDictionary_
  use strict arg o, args
  b = self~obj(args, 1); if \self~kindOf(b, "NSDictionary") then return self~yes(.false)
  if b~data~keys~items \= o~data~keys~items then return self~yes(.false)
  do i = 1 to o~data~keys~items
    j = b~data~at(o~data~keys[i]); if j = 0 then return self~yes(.false)
    if \self~same(o~data~values[i], b~data~values[j]) then return self~yes(.false)
  end
  return self~yes(.true)
::method xi_nsdictionary_isEqual_
  use strict arg o, args
  return self~xi_nsdictionary_isEqualToDictionary_(o, args)
::method xi_nsdictionary_hash
  use strict arg o, args
  return .OcV~new("ulong", o~data~keys~items)
::method tableCopy private
  use strict arg o, cls
  n = self~create(cls); n~data = o~data~copy
  do x over n~data~keys; self~keep(x); end
  do x over n~data~values; self~keep(x); end
  return self~owned(n, "@" || cls)
::method xi_nsdictionary_copy
  use strict arg o, args
  if o~cls~name == "NSDictionary" then do; self~keep(o); return self~owned(o, "@NSDictionary"); end
  return self~tableCopy(o, "NSDictionary")
::method xi_nsdictionary_mutableCopy
  use strict arg o, args
  return self~tableCopy(o, "NSMutableDictionary")
::method xi_nsdictionary_description
  use strict arg o, args
  return self~str(self~shown(o, 0))
::method xi_nsmutabledictionary_setObject_forKey_
  use strict arg o, args
  k = self~obj(args, 2); x = self~obj(args, 1)
  if x == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSDictionaryM setObject:forKey:]: object cannot be nil (key:" self~plain(k) || ")")
  if k == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSDictionaryM setObject:forKey:]: key cannot be nil")
  self~tablePut(o, k, x)
  return self~changed(o)
::method xi_nsmutabledictionary_setObject_forKeyedSubscript_
  use strict arg o, args
  if self~obj(args, 1) == .nil & self~obj(args, 2) \== .nil then return self~xi_nsmutabledictionary_removeObjectForKey_(o, .array~of(args[2]))
  return self~xi_nsmutabledictionary_setObject_forKey_(o, args)
::method xi_nsmutabledictionary_setValue_forKey_
  use strict arg o, args
  return self~xi_nsmutabledictionary_setObject_forKeyedSubscript_(o, args)
::method xi_nsmutabledictionary_removeObjectForKey_
  use strict arg o, args
  k = self~obj(args, 1)
  if k == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSDictionaryM removeObjectForKey:]: key cannot be nil")
  i = o~data~at(k); if i = 0 then return .OcV~new("void", .nil)
  a = o~data~keys[i]; b = o~data~values[i]; o~data~delete(i); self~drop(a); self~drop(b)
  return self~changed(o)
::method emptied private
  use strict arg o
  t = o~data; o~data = .OcTable~new(self)
  do x over t~keys; self~drop(x); end
  do x over t~values; self~drop(x); end
  return self~changed(o)
::method xi_nsmutabledictionary_removeAllObjects
  use strict arg o, args
  return self~emptied(o)
::method xi_nsmutabledictionary_addEntriesFromDictionary_
  use strict arg o, args
  self~takeAll(o, args[1]); return self~changed(o)

::method xi_nsdictionary_objectEnumerator
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); e = self~newArrayObject(o~data~values~copy, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method byValue private
  use strict arg o, how
  v = self~ordered(o~data~values~copy, how); left = o~data~keys~copy; vals = o~data~values~copy; k = .array~new
  do x over v
    do i = 1 to vals~items; if vals[i] == x then do; k~append(left[i]); left~delete(i); vals~delete(i); leave; end; end
  end
  return self~arr(k)
::method xi_nsdictionary_keysSortedByValueUsingSelector_
  use strict arg o, args
  return self~byValue(o, args[1]~v)
::method xi_nsdictionary_keysSortedByValueUsingComparator_
  use strict arg o, args
  return self~byValue(o, args[1]~v)

/* ---- NSSet: a table whose values are its keys ---- */
::method setAdd private
  use strict arg o, x
  if o~data~at(x) > 0 then return
  self~keep(x); self~keep(x); o~data~add(x, x)
::method setOf private
  use strict arg o, a
  do x over a; self~setAdd(o, x); end
  return o
::method xc_nsset_set
  use strict arg c, args
  return self~dic(self~newTable(c~name))
::method xc_nsmutableset_setWithCapacity_
  use strict arg c, args
  return self~dic(self~newTable(c~name))
::method xc_nsset_setWithObject_
  use strict arg c, args
  return self~dic(self~setOf(self~newTable(c~name), .array~of(self~notNil(args, 1, "setWithObject:"))))
::method xc_nsset_setWithObjects_
  use strict arg c, args
  return self~dic(self~setOf(self~newTable(c~name), self~listed(args)))
::method xc_nsset_setWithArray_
  use strict arg c, args
  return self~dic(self~setOf(self~newTable(c~name), self~itemsOf(args[1])))
::method xi_nsset_init
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsset_initWithObjects_
  use strict arg o, args
  return .OcV~new("@NSSet", self~setOf(o, self~listed(args)))
::method xi_nsset_initWithArray_
  use strict arg o, args
  return .OcV~new("@NSSet", self~setOf(o, self~itemsOf(args[1])))
::method xi_nsmutableset_initWithCapacity_
  use strict arg o, args
  return .OcV~new("@NSMutableSet", o)
::method xi_nsset_count
  use strict arg o, args
  return .OcV~new("ulong", o~data~keys~items)
::method xi_nsset_containsObject_
  use strict arg o, args
  x = self~obj(args, 1); if x == .nil then return self~yes(.false)
  return self~yes(o~data~at(x) > 0)
::method xi_nsset_member_
  use strict arg o, args
  x = self~obj(args, 1); if x == .nil then return .OcV~new("@", .nil)
  i = o~data~at(x); if i = 0 then return .OcV~new("@", .nil)
  return self~lent(o~data~keys[i])
::method xi_nsset_allObjects
  use strict arg o, args
  self~unordered(o, "an NSSet"); return self~arr(o~data~keys~copy)
::method xi_nsset_anyObject
  use strict arg o, args
  if o~data~keys~items = 0 then return .OcV~new("@", .nil)
  self~unordered(o, "an NSSet"); return self~lent(o~data~keys[1])
::method xi_nsset_isEqualToSet_
  use strict arg o, args
  b = self~obj(args, 1); if \self~kindOf(b, "NSSet") then return self~yes(.false)
  if b~data~keys~items \= o~data~keys~items then return self~yes(.false)
  do x over o~data~keys; if b~data~at(x) = 0 then return self~yes(.false); end
  return self~yes(.true)
::method xi_nsset_isEqual_
  use strict arg o, args
  return self~xi_nsset_isEqualToSet_(o, args)
::method xi_nsset_hash
  use strict arg o, args
  return .OcV~new("ulong", o~data~keys~items)
::method xi_nsset_copy
  use strict arg o, args
  if o~cls~name == "NSSet" then do; self~keep(o); return self~owned(o, "@NSSet"); end
  return self~tableCopy(o, "NSSet")
::method xi_nsset_mutableCopy
  use strict arg o, args
  return self~tableCopy(o, "NSMutableSet")
::method xi_nsset_description
  use strict arg o, args
  self~unordered(o, "an NSSet"); s = "{(" || "0a"x; n = 0
  do x over o~data~keys; n = n + 1; if n > 1 then s = s || "," || "0a"x; s = s || "    " || self~shown(x, 1); end
  if n > 0 then s = s || "0a"x
  return self~str(s || ")}")
::method xi_nsmutableset_addObject_
  use strict arg o, args
  self~setAdd(o, self~notNil(args, 1, "-[__NSSetM addObject:]")); return self~changed(o)
::method xi_nsmutableset_addObjectsFromArray_
  use strict arg o, args
  self~setOf(o, self~itemsOf(args[1])); return self~changed(o)
::method xi_nsmutableset_removeObject_
  use strict arg o, args
  x = self~obj(args, 1); if x == .nil then return .OcV~new("void", .nil)
  i = o~data~at(x); if i = 0 then return .OcV~new("void", .nil)
  a = o~data~keys[i]; o~data~delete(i); self~drop(a); self~drop(a); return self~changed(o)
::method xi_nsmutableset_removeAllObjects
  use strict arg o, args
  return self~emptied(o)

/* ---- NSException, NSError, NSNull, NSAutoreleasePool ---- */
::method putIn private
  use strict arg o, k, x
  if x == .nil then return
  self~keep(x); o~data[k] = x
::method from private
  use strict arg o, k, t
  if o~data~hasIndex(k) then return .OcV~new(t, o~data[k])
  return .OcV~new(t, .nil)
::method xi_nsexception_initWithName_reason_userInfo_
  use strict arg o, args
  self~putIn(o, "name", self~obj(args, 1)); self~putIn(o, "reason", self~obj(args, 2)); self~putIn(o, "userInfo", self~obj(args, 3))
  return .OcV~new("@NSException", o)
::method xc_nsexception_exceptionWithName_reason_userInfo_
  use strict arg c, args
  o = self~create(c); o~data = .directory~new; self~fresh(o)
  return self~send(.OcV~new("@", o), "initWithName:reason:userInfo:", args)
::method xc_nsexception_raise_format_
  use strict arg c, args
  self~throwNew(self~needText(args, 1, "raise:format:"), self~format(self~needText(args, 2, "raise:format:"), args, 3))
::method xi_nsexception_raise
  use strict arg o, args
  self~throw(o)
::method xi_nsexception_name
  use strict arg o, args
  return self~from(o, "name", "@NSString")
::method xi_nsexception_reason
  use strict arg o, args
  return self~from(o, "reason", "@NSString")
::method xi_nsexception_userInfo
  use strict arg o, args
  return self~from(o, "userInfo", "@NSDictionary")
::method xi_nsexception_description
  use strict arg o, args
  if o~data~hasIndex("reason") then return self~from(o, "reason", "@NSString")
  return self~from(o, "name", "@NSString")
::method xi_nserror_initWithDomain_code_userInfo_
  use strict arg o, args
  self~putIn(o, "domain", self~obj(args, 1)); o~data["code"] = self~int(args, 2, "long"); self~putIn(o, "userInfo", self~obj(args, 3))
  return .OcV~new("@NSError", o)
::method xc_nserror_errorWithDomain_code_userInfo_
  use strict arg c, args
  o = self~create(c); o~data = .directory~new; self~fresh(o)
  return self~xi_nserror_initWithDomain_code_userInfo_(o, args)
::method xi_nserror_domain
  use strict arg o, args
  return self~from(o, "domain", "@NSString")
::method xi_nserror_code
  use strict arg o, args
  return .OcV~new("long", o~data["code"])
::method xi_nserror_userInfo
  use strict arg o, args
  return self~from(o, "userInfo", "@NSDictionary")
::method told private
  use strict arg o
  u = o~data["userInfo"]
  if u \== .nil then do i = 1 to u~data~keys~items; if self~plain(u~data~keys[i]) == "NSLocalizedDescription" then return self~plain(u~data~values[i]); end
  return "The operation couldn’t be completed. (" || self~plain(o~data["domain"]) "error" o~data["code"] || ".)"
::method xi_nserror_localizedDescription
  use strict arg o, args
  return self~str(self~told(o))
::method xi_nserror_description
  use strict arg o, args
  return self~str("Error Domain=" || self~plain(o~data["domain"]) "Code=" || o~data["code"] '"' || self~told(o) || '"')
::method xc_nsnull_null
  expose null
  use strict arg c, args
  if \var("null") then do; null = self~create("NSNull"); self~forGood(null); end
  return .OcV~new("@NSNull", null)
::method xi_nsnull_description
  use strict arg o, args
  return self~str("<null>")
::method xi_nsautoreleasepool_init
  use strict arg o, args
  o~data = self~poolOpen; self~forGood(o); return .OcV~new("@NSAutoreleasePool", o)
::method xi_nsautoreleasepool_drain
  use strict arg o, args
  self~drain(o~data); return .OcV~new("void", .nil)
::method xi_nsautoreleasepool_release
  use strict arg o, args
  self~drain(o~data); return .OcV~new("void", .nil)

/* ---- sets among each other ---- */
::method otherSet private
  use strict arg args
  b = self~obj(args, 1)
  if b == .nil then return .OcTable~new(self)
  if \self~kindOf(b, "NSSet") then self~throwNew("NSInvalidArgumentException", "*** set argument is not an NSSet")
  return b~data
::method xi_nsset_valueForKey_
  use strict arg o, args
  self~refuse("NOT_HERE", "valueForKey: on an NSSet")
::method xi_nsset_objectEnumerator
  use strict arg o, args
  self~unordered(o, "an NSSet"); e = self~newArrayObject(o~data~keys~copy, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method xi_nsset_enumerateObjectsUsingBlock_
  use strict arg o, args
  self~unordered(o, "an NSSet"); stop = self~flag; before = o~mut
  do x over o~data~keys~copy
    self~callBlock(args[1]~v, .array~of(.OcV~new("@", x), .OcV~new("^bool", .OcPtr~new(.array~of(stop), 1))))
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || o~cls~name || "> was mutated while being enumerated.")
    if stop~v \= 0 then leave
  end
  return .OcV~new("void", .nil)
::method xi_nsset_makeObjectsPerformSelector_
  use strict arg o, args
  self~unordered(o, "an NSSet")
  do x over o~data~keys~copy; self~send(.OcV~new("@", x), args[1]~v, .array~new); end
  return .OcV~new("void", .nil)
::method xi_nsset_isSubsetOfSet_
  use strict arg o, args
  b = self~otherSet(args); do x over o~data~keys; if b~at(x) = 0 then return self~yes(.false); end
  return self~yes(.true)
::method xi_nsset_intersectsSet_
  use strict arg o, args
  b = self~otherSet(args); do x over o~data~keys; if b~at(x) > 0 then return self~yes(.true); end
  return self~yes(.false)
::method xi_nsset_setByAddingObject_
  use strict arg o, args
  n = self~setOf(self~newTable("NSSet"), o~data~keys); self~setAdd(n, self~notNil(args, 1, "setByAddingObject:")); return self~dic(n)
::method xi_nsmutableset_unionSet_
  use strict arg o, args
  self~setOf(o, self~otherSet(args)~keys~copy); return self~changed(o)
::method without private
  use strict arg o, b, has
  do x over o~data~keys~copy
    if (b~at(x) > 0) = has then do; o~data~delete(o~data~at(x)); self~drop(x); self~drop(x); end
  end
  return self~changed(o)
::method xi_nsmutableset_minusSet_
  use strict arg o, args
  return self~without(o, self~otherSet(args)~copy, .true)
::method xi_nsmutableset_intersectSet_
  use strict arg o, args
  return self~without(o, self~otherSet(args)~copy, .false)
::method xi_nsstring_longLongValue
  use strict arg o, args
  return self~xi_nsstring_integerValue(o, args)
::method xi_nsarray_arrayByAddingObjectsFromArray_
  use strict arg o, args
  a = o~data~copy; a~appendAll(self~itemsOf(args[1])); return self~arr(a)
::method xi_nsarray_valueForKey_
  use strict arg o, args
  a = .array~new
  do x over o~data
    v = self~send(.OcV~new("@", x), "valueForKey:", args)
    if v~v == .nil then v = self~xc_nsnull_null(.nil, .nil)
    a~append(v~v)
  end
  return self~arr(a)
::method xi_nsmutablearray_removeObjectsInArray_
  use strict arg o, args
  do x over self~itemsOf(args[1]); self~xi_nsmutablearray_removeObject_(o, .array~of(.OcV~new("@", x))); end
  return .OcV~new("void", .nil)

/* a class is an object as well */
::method xc_nsobject_isKindOfClass_
  use strict arg c, args
  return self~yes(args[1]~v \== .nil & args[1]~v == self~classNamed("NSObject"))
::method xc_nsobject_isMemberOfClass_
  use strict arg c, args
  return self~yes(.false)
::method xc_nsobject_isEqual_
  use strict arg c, args
  return self~yes(c == args[1]~v)
::method xc_nsobject_hash
  use strict arg c, args
  self~refuse("NOT_HERE", "hash of a class")
::method xc_nsobject_performSelector_
  use strict arg c, args
  return self~send(.OcV~new("#", c), args[1]~v, .array~new)
::method xc_nsobject_performSelector_withObject_
  use strict arg c, args
  a = .array~new; if args[1]~v~countStr(":") > 0 then a = .array~of(args[2])
  return self~send(.OcV~new("#", c), args[1]~v, a)
::method xc_nsobject_copy
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_retain
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_release
  use strict arg c, args
  return .OcV~new("void", .nil)
::method xc_nsobject_autorelease
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_debugDescription
  use strict arg c, args
  return self~xc_nsobject_description(c, args)
/* OcMore.cls -- the runtime's own functions, key-value observing,
 *  notifications, GCD, locks, and the tools for testing a program.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  GCD here is one thread that says exactly what the many could do wrong. A
 *  block handed over with dispatch_async waits until somebody waits for it.
 *  Who has seen whose work is kept in clocks (one number for each task), and
 *  two uses of one variable that no clock puts in order are a data race,
 *  whether or not it would have shown itself today.
 */

/* a Method: its class, the table it stands in, its selector */
::class OcMethodRef
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method init
  expose p
  p = arg(1, "A")
::method "[]"
  expose p
  use strict arg i
  return p[i]

::class OcMore public subclass OcFoundation
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"

::constant I_NSValue "rangeValue pointValue sizeValue pointerValue nonretainedObjectValue isEqual: isEqualToValue: hash description copy"
::constant C_NSValue "valueWithRange: valueWithPoint: valueWithSize: valueWithPointer: valueWithNonretainedObject:"
::constant I_NSData "length bytes isEqual: isEqualToData: hash subdataWithRange: copy mutableCopy initWithBytes:length: initWithData: init"
::constant C_NSData "data dataWithBytes:length: dataWithData:"
::constant I_NSMutableData "appendData: appendBytes:length: setLength:"
::constant C_NSMutableData "dataWithLength: dataWithCapacity:"
::constant I_NSDate "timeIntervalSince1970 timeIntervalSinceDate: timeIntervalSinceNow timeIntervalSinceReferenceDate compare: isEqual: isEqualToDate: earlierDate: laterDate: dateByAddingTimeInterval: hash copy init"
::constant C_NSDate "date dateWithTimeIntervalSinceNow: dateWithTimeIntervalSince1970: distantFuture distantPast"
::constant I_NSSortDescriptor "key ascending initWithKey:ascending: initWithKey:ascending:selector:"
::constant C_NSSortDescriptor "sortDescriptorWithKey:ascending: sortDescriptorWithKey:ascending:selector:"
::constant I_NSPredicate "evaluateWithObject:"
::constant C_NSPredicate "predicateWithBlock:"
::constant I_NSNotification "name object userInfo"
::constant C_NSNotification "notificationWithName:object: notificationWithName:object:userInfo:"
::constant I_NSNotificationCenter "addObserver:selector:name:object: addObserverForName:object:queue:usingBlock: postNotification: postNotificationName:object: postNotificationName:object:userInfo: removeObserver: removeObserver:name:object:"
::constant C_NSNotificationCenter "defaultCenter"
::constant I_NSLock "init lock unlock tryLock"
::constant C_NSLock ""
::constant I_NSRecursiveLock "init lock unlock tryLock"
::constant C_NSRecursiveLock ""
::constant I_NSRunLoop "run runUntilDate:"
::constant C_NSRunLoop "mainRunLoop currentRunLoop"
::constant I_NSThread ""
::constant C_NSThread "isMainThread sleepForTimeInterval:"
::constant I_NSOperationQueue "init addOperationWithBlock: waitUntilAllOperationsAreFinished setMaxConcurrentOperationCount: maxConcurrentOperationCount"
::constant C_NSOperationQueue "mainQueue"
::constant I_OS_dispatch_queue ""
::constant C_OS_dispatch_queue ""
::constant I_OS_dispatch_group ""
::constant C_OS_dispatch_group ""
::constant I_OS_dispatch_semaphore ""
::constant C_OS_dispatch_semaphore ""

::constant moreNames "class_getInstanceMethod class_getClassMethod method_exchangeImplementations method_getImplementation method_setImplementation method_getName class_addMethod class_replaceMethod class_getMethodImplementation imp_implementationWithBlock class_getName class_getSuperclass class_respondsToSelector object_getClass object_getClassName objc_getClass sel_getName sel_registerName sel_isEqual objc_setAssociatedObject objc_getAssociatedObject objc_removeAssociatedObjects dispatch_queue_create dispatch_get_main_queue dispatch_get_global_queue dispatch_async dispatch_sync dispatch_barrier_async dispatch_barrier_sync dispatch_after dispatch_apply dispatch_time dispatch_main dispatch_group_create dispatch_group_async dispatch_group_enter dispatch_group_leave dispatch_group_wait dispatch_group_notify dispatch_semaphore_create dispatch_semaphore_wait dispatch_semaphore_signal dispatch_release dispatch_retain dispatch_queue_get_label strcpy strcat strncmp strchr atoi toupper tolower isdigit isalpha isspace snprintf sprintf memset sleep usleep"
::constant moreSizes "OBJC_ASSOCIATION_ASSIGN=0 OBJC_ASSOCIATION_RETAIN_NONATOMIC=1 OBJC_ASSOCIATION_COPY_NONATOMIC=3 OBJC_ASSOCIATION_RETAIN=769 OBJC_ASSOCIATION_COPY=771 NSKeyValueObservingOptionNew=1 NSKeyValueObservingOptionOld=2 NSKeyValueObservingOptionInitial=4 NSKeyValueObservingOptionPrior=8 NSKeyValueChangeSetting=1 DISPATCH_QUEUE_SERIAL=0 DISPATCH_QUEUE_CONCURRENT=1 DISPATCH_TIME_NOW=0 DISPATCH_TIME_FOREVER=18446744073709551615 NSEC_PER_SEC=1000000000 NSEC_PER_MSEC=1000000 NSEC_PER_USEC=1000 DISPATCH_QUEUE_PRIORITY_DEFAULT=0 DISPATCH_QUEUE_PRIORITY_HIGH=2 DISPATCH_QUEUE_PRIORITY_LOW=-2 DISPATCH_QUEUE_PRIORITY_BACKGROUND=-32768 QOS_CLASS_DEFAULT=21 QOS_CLASS_UTILITY=17 QOS_CLASS_BACKGROUND=9 QOS_CLASS_USER_INITIATED=25 QOS_CLASS_USER_INTERACTIVE=33 NSUTF8StringEncoding=4 NSASCIIStringEncoding=1 UINT_MAX=4294967295 CHAR_MAX=127 CHAR_MIN=-128 UCHAR_MAX=255 SHRT_MAX=32767 SHRT_MIN=-32768 ULONG_MAX=18446744073709551615"

/* ---- begin and end of a run ---- */
::method openMore
  expose threads cur pending nextTask mainQ mainOpen center centerList changes locks allocs hush globalQ clockNow plays impBlocks
  impBlocks = .array~new
  threads = .false; hush = .false; allocs = 0; nextTask = 1; pending = .array~new; changes = .array~new
  center = .nil; centerList = .array~new; locks = .identityTable~new; clockNow = 0; plays = .directory~new
  cur = .OcTask~new(1, .directory~new, 0); cur~clock[1] = 1
  mainQ = .OcQueue~new("com.apple.main-thread", .true); mainQ~busy = .true; mainQ~owner = "main"; mainOpen = .false
  globalQ = .nil
::method closeMore
  expose pending centerList
  n = pending~items
  if n > 0 then do t over pending
    what = "handed over here"; if t~at > 0 then what = "to run later"
    self~note("NEVER_RUN", "the block" what "had not run when main returned: here it never does, elsewhere it is a matter of luck", t~line)
  end
  do e over centerList
    if e[2]~isA(.OcObject) then self~note("OBSERVER_LEFT", "the block that observes" self~plain(e[3]) "is never removed: it and all it captured stay", e[5])
  end
::method roots
  expose centerList pending mainQ impBlocks
  r = impBlocks~copy
  do e over centerList; if e[2]~isA(.OcObject) then do; r~append(e[2]); r~append(e[1]); end; end
  do t over pending; if t~block~isA(.OcObject) then r~append(t~block); end
  return r

/* ---- tools for testing a program ---- */
::method dummy
  expose dummies
  use arg name
  if \var("dummies") then dummies = .directory~new
  dummies[name] = .array~of("ANSWER", arg(2, "A"))
::method dummyThrows
  expose dummies
  use strict arg name, exception, reason = "a dummy"
  if \var("dummies") then dummies = .directory~new
  dummies[name] = .array~of("THROW", .array~of(exception, reason))
::method anyDummy
  expose dummies
  return var("dummies")
::method hasDummy
  expose dummies
  use strict arg name
  if \var("dummies") then return .false
  return dummies~hasIndex(name)
::method playDummy
  expose dummies plays
  use strict arg name, ret
  d = dummies[name]; n = 1; if plays~hasIndex(name) then n = plays[name] + 1
  plays[name] = n
  if d[1] == "THROW" then self~throwNew(d[2][1], d[2][2])
  if d[2]~items = 0 then return .OcV~new("void", .nil)
  v = d[2][min(n, d[2]~items)]
  select
    when ret == "void" then return .OcV~new("void", .nil)
    when v == .nil then return .OcV~new("@", .nil)
    when v~isA(.OcV) then return v
    when self~objectType(ret) & ret \== "" then do
      if v~datatype("N") & ret \== "@NSString" then do; t = "int"; if \v~datatype("W") then t = "double"; return .OcV~new("@NSNumber", self~newNumber(.OcV~new(t, v))); end
      return .OcV~new("@NSString", self~fresh(self~newString(v)))
    end
    when ret == "cstr" | \v~datatype("N") then return .OcV~new("cstr", v)
    when ret == "" then do; t = "int"; if \v~datatype("W") then t = "double"; return .OcV~new(t, v); end
    otherwise return .OcV~new(ret, v)
  end
/* a fault as it is written down: ALLOC n; THROW step; DUMMY name value ..;
   DUMMYTHROW name exception reason; ANSWER name k value; RAISE name k
   exception reason. The last two are for the k-th call of that name alone */
::method fault
  expose faults
  use strict arg f
  if \var("faults") then faults = .array~new
  select case f[1]
    when "ALLOC" then self~failAlloc = f[2]
    when "THROW" then self~throwAt = f[2]
    when "DUMMY" then do
      a = .array~of(f[2]); do x over f~section(3); if x == "nil" then a~append(.nil); else a~append(x~substr(2)); end
      self~sendWith("dummy", a)
    end
    when "DUMMYTHROW" then self~dummyThrows(f[2], f[3], f[4])
    when "ANSWER", "RAISE" then do
      if \f[3]~datatype("W") | f~items \= 4 + (f[1] == "RAISE") then raise syntax 88.900 array("a fault like" f~toString("L", " "))
      faults~append(f)
    end
    otherwise raise syntax 88.900 array("no fault is called" f[1])
  end
::method failCall
  use strict arg name, k, value = "nil"
  self~fault(.array~of("ANSWER", name, k, value))
::method raiseCall
  use strict arg name, k, exception, reason = "put in"
  self~fault(.array~of("RAISE", name, k, exception, reason))
::method openFaults
  expose counts
  counts = .directory~new
::method callsWatched
  expose faults
  if self~keepCalls then return .true
  return var("faults")
/* call by call: .nil when it is to go on as it is. may: what it may answer
   when it fails, "" for a call that is not known to fail */
::method watched
  expose faults counts
  use strict arg name, ret, args, may
  k = 1; if counts~hasIndex(name) then k = counts[name] + 1
  counts[name] = k
  if self~keepCalls & may \== "" then self~event("CALL", name, k, may)
  if \var("faults") then return .nil
  do f over faults
    if f[2] \== name | f[3] \= k then iterate
    if f[1] == "RAISE" then self~throwNew(f[4], f[5])
    x = f[4]
    if name~right(7) == "error:]" & (x == "nil" | x == "NO") then do          /* it says why, as Cocoa does */
      p = args~lastItem
      if p~v \== .nil then do
        e = self~xc_nserror_errorWithDomain_code_userInfo_(self~builtin("NSError"), .array~of(.OcV~new("@NSString", self~fresh(self~newString("InjectedFault"))), .OcV~new("long", 1), .OcV~new("@", .nil)))
        self~store(self~pointed(p), e)
      end
    end
    select
      when ret == "void" then return .OcV~new("void", .nil)
      when ret \== "" then return self~handValue(.array~of(self~steps, "", "the answer of" name, x), ret, x)
      when x == "nil" | x == "NULL" then return .OcV~new("@", .nil)
      when x == "YES" | x == "NO" then return .OcV~new("bool", x == "YES")
      when x~datatype("W") then return .OcV~new("long", x + 0)
      when x~datatype("N") then return .OcV~new("double", .OcFloat~round(x, 53))
      when x~left(1) == "@" then return self~handValue(.array~of(self~steps, "", "the answer of" name, x), "@NSString", x)
      otherwise return self~handValue(.array~of(self~steps, "", "the answer of" name, x), "cstr", x)
    end
  end
  return .nil
/* all faults, written down */
::method faultsAsked
  expose faults dummies
  a = .array~new
  if self~failAlloc \= 0 then a~append(.array~of("ALLOC", self~failAlloc))
  if self~throwAt \= 0 then a~append(.array~of("THROW", self~throwAt))
  if var("dummies") then do n over dummies~allIndexes~sort
    d = dummies[n]
    if d[1] == "THROW" then do; a~append(.array~of("DUMMYTHROW", n, d[2][1], d[2][2])); iterate; end
    x = .array~of("DUMMY", n); do v over d[2]; if v == .nil then x~append("nil"); else x~append("=" || v~string); end
    a~append(x)
  end
  if var("faults") then a~appendAll(faults)
  return a
::method unwritable                    /* a dummy that answers something made in Rexx */
  expose dummies
  if \var("dummies") then return .false
  do d over dummies~allItems; if d[1] \== "THROW" then do v over d[2]; if v~isA(.OcV) then return .true; end; end
  return .false
::method allocFails
  expose allocs
  allocs = allocs + 1; if self~keepCalls then self~event("CALL", "alloc", allocs, "nil")
  return allocs = self~failAlloc

::method moreConstant
  use strict arg w
  if wordpos(w, "NSKeyValueChangeNewKey NSKeyValueChangeOldKey NSKeyValueChangeKindKey") > 0 then do
    s = "new"; if w == "NSKeyValueChangeOldKey" then s = "old"; if w == "NSKeyValueChangeKindKey" then s = "kind"
    o = self~newString(s); self~forGood(o); return .OcV~new("@NSString", o)
  end
  if w == "objc_msgSend" then return .OcV~new("!@", .OcFn~new("SEND", .nil))
  p = (" "self~moreSizes" ")~pos(" "w"=")
  if p = 0 then return .nil
  v = self~moreSizes~substr(p + w~length + 1)~word(1); t = "int"
  if v > 4294967295 then t = "ulong"
  else if v > 2147483647 then t = "uint"
  if w~startsWith("NSEC") then t = "ulong"
  return .OcV~new(t, v)

::method cFunction
  use strict arg w
  if wordpos(w, self~moreNames) > 0 then return .true
  return self~cFunction:super(w)
::method callC
  use strict arg w, nodes
  if self~callsWatched then do
    may = ""; if wordpos(w, "NSClassFromString objc_getClass objc_getAssociatedObject class_getInstanceMethod class_getClassMethod") > 0 then may = "nil"
    if wordpos(w, "dispatch_group_wait dispatch_semaphore_wait") > 0 then may = 1
    x = self~watched(w, "", .array~new, may)
    if x \== .nil then do; do y over nodes; self~eval(y); end; return x; end
  end
  if wordpos(w, self~moreNames) = 0 then return self~callC:super(w, nodes)
  a = .array~new
  do x over nodes; a~append(self~eval(x)); end
  signal on nomethod
  if \self~keepJournal then return self~sendWith("f_" || w, .array~of(a))
  do x over a; self~markTouched(x~v); end
  v = self~sendWith("f_" || w, .array~of(a))
  do x over a; self~markTouched(x~v); end
  return v
nomethod: self~refuse("UNSUPPORTED", w)

::method void private
  return .OcV~new("void", .nil)
::method truthOf private
  use strict arg b
  return .OcV~new("bool", b)
::method classArg private
  use strict arg a
  if a~v == .nil then self~refuse("NULL_POINTER", "a runtime function is given no class")
  if \a~v~isA(.OcClass) then self~refuse("TYPE", "a runtime function wants a class and is given" self~words(a~t))
  return a~v

/* ---- the Objective-C runtime ---- */
/* a Method: class, table, selector */
::method lookup private
  use strict arg c, sel, ofClass
  do while c \== .nil
    t = c~imeth; if ofClass then t = c~cmeth
    if t~hasIndex(sel) then return .OcMethodRef~new(c, t, sel)
    if c~builtin then if self~native(c~name, sel, ofClass) then do
      m = .OcDef~new(sel, "native", self~nativeAnswer(sel), .array~new, .nil, 0); m~cls = c~name; m~prop = ofClass
      return .OcMethodRef~new(c, t, sel, m)
    end
    c = c~up
  end
  return .nil
::method implOf private
  use strict arg m
  if m[2]~hasIndex(m[3]) then return m[2][m[3]]
  return m[4]
::method f_class_getInstanceMethod private
  use strict arg a
  if a[1]~v == .nil then return .OcV~new("M", .nil)
  return .OcV~new("M", self~lookup(self~classArg(a[1]), a[2]~v, .false))
::method f_class_getClassMethod private
  use strict arg a
  return .OcV~new("M", self~lookup(self~classArg(a[1]), a[2]~v, .true))
::method f_method_exchangeImplementations private
  use strict arg a
  if a[1]~v == .nil | a[2]~v == .nil then do; self~note("SWIZZLED_NOTHING", "method_exchangeImplementations is given a Method that is NULL: nothing is exchanged"); return self~void; end
  x = self~implOf(a[1]~v); y = self~implOf(a[2]~v)
  a[1]~v[2][a[1]~v[3]] = y; a[2]~v[2][a[2]~v[3]] = x
  do m over .array~of(a[1]~v, a[2]~v)
    if m[1]~builtin then self~note("SWIZZLED_FOUNDATION", m[1]~name m[3] "now means something else in the whole program")
  end
  return self~void
::method f_method_getName private
  use strict arg a
  return .OcV~new(":", a[1]~v[3])
::method impOf private
  use strict arg m
  if m == .nil then return .nil
  d = self~implOf(m)
  if d~kind == "imp" then return d~body
  return .OcFn~new("METHOD", d, m[1])
::method f_method_getImplementation private
  use strict arg a
  return .OcV~new("!@", self~impOf(a[1]~v))
::method f_class_getMethodImplementation private
  use strict arg a
  return .OcV~new("!@", self~impOf(self~lookup(self~classArg(a[1]), a[2]~v, .false)))
::method defFrom private                      /* an IMP as an entry of a class */
  use strict arg imp, sel, line
  if imp == .nil then self~refuse("NULL_POINTER", "a method is given no implementation")
  if imp~kind == "METHOD" then return imp~def
  ret = "@"; if imp~kind == "FUNCTION" then ret = imp~def~ret
  return .OcDef~new(sel, "imp", ret, .array~new, imp, line)
::method f_method_setImplementation private
  use strict arg a
  m = a[1]~v; old = self~impOf(m)
  m[2][m[3]] = self~defFrom(self~convert(a[2], "!@"), m[3], self~underLine)
  return .OcV~new("!@", old)
::method f_class_addMethod private
  use strict arg a
  c = self~classArg(a[1]); s = a[2]~v
  if c~imeth~hasIndex(s) then return self~truthOf(.false)
  c~imeth[s] = self~defFrom(self~convert(a[3], "!@"), s, self~underLine)
  return self~truthOf(.true)
::method f_class_replaceMethod private
  use strict arg a
  c = self~classArg(a[1]); s = a[2]~v; old = .nil
  if c~imeth~hasIndex(s) then old = self~impOf(.OcMethodRef~new(c, c~imeth, s))
  c~imeth[s] = self~defFrom(self~convert(a[3], "!@"), s, self~underLine)
  return .OcV~new("!@", old)
::method f_imp_implementationWithBlock private
  expose impBlocks
  use strict arg a
  self~keep(a[1]~v); impBlocks~append(a[1]~v)
  return .OcV~new("!@", .OcFn~new("BLOCK", a[1]~v))
::method f_class_getName private
  use strict arg a
  if a[1]~v == .nil then return .OcV~new("cstr", "nil")
  return .OcV~new("cstr", self~classArg(a[1])~name)
::method f_class_getSuperclass private
  use strict arg a
  return .OcV~new("#", self~classArg(a[1])~up)
::method f_class_respondsToSelector private
  use strict arg a
  return self~truthOf(self~lookup(self~classArg(a[1]), a[2]~v, .false) \== .nil)
::method f_object_getClass private
  use strict arg a
  if a[1]~v == .nil then return .OcV~new("#", .nil)
  if a[1]~v~isA(.OcClass) then self~refuse("UNSUPPORTED", "the class of a class")
  return .OcV~new("#", a[1]~v~cls)
::method f_object_getClassName private
  use strict arg a
  return .OcV~new("cstr", self~shownName(a[1]~v))
::method f_objc_getClass private
  use strict arg a
  return .OcV~new("#", self~classKnown(self~cText(a[1]~v)))
::method f_sel_getName private
  use strict arg a
  return .OcV~new("cstr", a[1]~v)
::method f_sel_registerName private
  use strict arg a
  return .OcV~new(":", self~cText(a[1]~v))
::method f_sel_isEqual private
  use strict arg a
  return self~truthOf(a[1]~v == a[2]~v)

::method tieKey private
  use strict arg k
  if k~isA(.OcPtr) then return k~cells[k~at]
  return k
::method f_objc_setAssociatedObject private
  use strict arg a
  o = a[1]~v; if o == .nil then return self~void
  if o~isA(.OcClass) then self~refuse("UNSUPPORTED", "an object associated with a class")
  if o~tied == .nil then o~tied = .table~new
  k = self~tieKey(a[2]~v); x = self~convert(a[3], "@"); how = a[4]~v; kept = how \= 0
  old = .nil; if o~tied~hasIndex(k) then old = o~tied[k]
  if x \== .nil then do
    if how // 256 = 3 then x = self~copyOf(x)
    if kept then do; if how // 256 \= 3 | self~arc then self~keep(x); end
    else self~note("ASSOCIATED_UNKEPT", "OBJC_ASSOCIATION_ASSIGN keeps nothing and is not cleared when the object goes")
    o~tied[k] = .array~of(x, kept)
  end
  else o~tied~remove(k)
  if old \== .nil then if old[2] then self~drop(old[1])
  return self~void
::method f_objc_getAssociatedObject private
  use strict arg a
  o = a[1]~v; if o == .nil then return .OcV~new("@", .nil)
  if o~tied == .nil then return .OcV~new("@", .nil)
  k = self~tieKey(a[2]~v); if \o~tied~hasIndex(k) then return .OcV~new("@", .nil)
  self~living(o~tied[k][1])
  return .OcV~new("@", o~tied[k][1])
::method f_objc_removeAssociatedObjects private
  use strict arg a
  o = a[1]~v; if o == .nil then return self~void
  t = o~tied; o~tied = .nil
  if t \== .nil then do x over t~allItems; if x[2] then self~drop(x[1]); end
  return self~void

/* ---- C text ---- */
::method putText private
  use strict arg p, s, room = 1000000000
  q = self~convert(p, "^char")
  if q == .nil then self~refuse("NULL_POINTER", "text is written to NULL")
  if q~cells[q~at]~const then self~refuse("CONST", "a string literal is written to")
  if s~length + 1 > room then s = s~left(max(room - 1, 0))
  if room < 1 then return
  if q~at + s~length > q~cells~items then self~refuse("OUT_OF_BOUNDS", s~length + 1 "characters, the zero among them, are written to" q~cells[1]~name || ", which has room for" q~cells~items - q~at + 1)
  do i = 1 to s~length; self~store(q~cells[q~at + i - 1], .OcV~new("int", s~subchar(i)~c2d)); end
  self~store(q~cells[q~at + s~length], .OcV~new("int", 0))
::method txt private
  use strict arg x
  v = self~cText(self~convert(x, "cstr"))
  if v == .nil then self~refuse("NULL_POINTER", "a NULL string is read")
  return v
::method f_strcpy private
  use strict arg a
  self~putText(a[1], self~txt(a[2])); return a[1]
::method f_strcat private
  use strict arg a
  self~putText(a[1], self~txt(a[1]) || self~txt(a[2])); return a[1]
::method f_strncmp private
  use strict arg a
  n = a[3]~v; return .OcV~new("int", self~txt(a[1])~left(n, "00"x)~compareTo(self~txt(a[2])~left(n, "00"x)))
::method f_strchr private
  use strict arg a
  p = self~txt(a[1])~pos((a[2]~v // 256)~d2c); if p = 0 then return .OcV~new("cstr", .nil)
  return self~arith("+", .OcV~new("cstr", self~convert(a[1], "cstr")), .OcV~new("long", p - 1))
::method f_atoi private
  use strict arg a
  o = self~newString(self~txt(a[1])); self~fresh(o)
  return self~send(.OcV~new("@", o), "intValue", .array~new)
::method f_toupper private
  use strict arg a
  v = a[1]~v; if v >= 97 & v <= 122 then v = v - 32
  return .OcV~new("int", v)
::method f_tolower private
  use strict arg a
  v = a[1]~v; if v >= 65 & v <= 90 then v = v + 32
  return .OcV~new("int", v)
::method f_isdigit private
  use strict arg a
  return .OcV~new("int", a[1]~v >= 48 & a[1]~v <= 57)
::method f_isalpha private
  use strict arg a
  v = a[1]~v; return .OcV~new("int", (v >= 65 & v <= 90) | (v >= 97 & v <= 122))
::method f_isspace private
  use strict arg a
  v = a[1]~v; return .OcV~new("int", v = 32 | (v >= 9 & v <= 13))
::method f_snprintf private
  use strict arg a
  s = self~format(self~txt(a[3]), a, 4); self~putText(a[1], s, a[2]~v); return .OcV~new("int", s~length)
::method f_sprintf private
  use strict arg a
  s = self~format(self~txt(a[2]), a, 3); self~putText(a[1], s); return .OcV~new("int", s~length)
::method f_memset private
  use strict arg a
  p = a[1]~v; if \p~isA(.OcPtr) then self~refuse("NULL_POINTER", "memset without memory")
  c = p~cells[p~at]; w = self~evSize(c~t)
  if a[3]~v // w \= 0 | (a[2]~v \= 0 & w > 1) then self~refuse("UNSUPPORTED", "memset of anything but whole elements to 0")
  if p~at + a[3]~v % w - 1 > p~cells~items then self~refuse("OUT_OF_BOUNDS", "memset past the end of" c~name)
  do i = 0 to a[3]~v % w - 1; self~store(p~cells[p~at + i], .OcV~new("int", self~wrap(a[2]~v, "char"))); end
  return a[1]
::method f_sleep private
  use strict arg a
  self~slept; return .OcV~new("int", 0)
::method f_usleep private
  use strict arg a
  self~slept; return .OcV~new("int", 0)

/* ---- key-value observing ---- */
::method keyOf private
  use strict arg sel
  if \sel~startsWith("set") | sel~length < 5 | sel~right(1) \== ":" | sel~countStr(":") \= 1 then return ""
  return sel~substr(4, 1)~lower || sel~substr(5, sel~length - 5)
::method watching private                      /* the watchers a change of key concerns */
  use strict arg o, key
  r = .array~new
  if o~watchers == .nil then return r
  do w over o~watchers
    if w[2] == key then do; r~append(w); iterate; end
    s = "keyPathsForValuesAffecting" || w[2]~left(1)~upper || w[2]~substr(2)
    m = self~lookupOwn(o~cls, s)
    if m then do
      a = self~send(.OcV~new("#", o~cls), s, .array~new)
      if a~v \== .nil then do x over a~v~data~keys; if self~plain(x) == key then do; r~append(w); leave; end; end
    end
  end
  return r
::method lookupOwn private
  use strict arg c, s
  do while c \== .nil; if c~cmeth~hasIndex(s) then return .true; c = c~up; end
  return .false
::method watchedSetter
  use strict arg o, sel
  k = self~keyOf(sel); if k == "" then return ""
  if self~watching(o, k)~items = 0 then return ""
  return k
::method toldSetter
  use strict arg r, c, m, args, sel
  k = self~keyOf(sel); o = r~v
  self~willChange(o, k)
  v = self~sendUser(r, c, m, args, sel, "-")
  self~didChange(o, k)
  return v
::method valueOf private
  use strict arg o, key
  v = self~send(.OcV~new("@", o), "valueForKey:", .array~of(.OcV~new("@NSString", self~fresh(self~newString(key)))))
  if v~v == .nil then return self~xc_nsnull_null(.nil, .nil)~v
  return v~v
::method willChange
  expose changes
  use strict arg o, key
  if o~watchers == .nil then return
  l = .array~new
  do w over self~watching(o, key)
    old = .nil; if w[3] % 2 // 2 = 1 then do; old = self~valueOf(o, w[2]); self~keep(old); end
    l~append(.array~of(w, old))
  end
  changes~append(.array~of(o, key, l))
::method didChange
  expose changes
  use strict arg o, key
  if o~watchers == .nil then return
  do i = changes~items to 1 by -1
    e = changes[i]; if e[1] \== o | e[2] \== key then iterate
    changes~delete(i)
    do x over e[3]
      if o~watchers~hasItem(x[1]) then self~tellWatcher(o, x[1], x[2])
      if x[2] \== .nil then self~drop(x[2])
    end
    return
  end
  self~note("DIDCHANGE_ALONE", "didChangeValueForKey: without willChangeValueForKey: before it")
::method tellWatcher private
  use strict arg o, w, old
  if w[1]~isA(.OcObject) then if w[1]~dead then self~refuse("USE_AFTER_FREE", "the observer of" w[2] || "," self~article(w[1]~cls~name) "made on line" w[1]~line || ", was freed without removeObserver:forKeyPath: and is told now")
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); self~fresh(d)
  self~tablePut(d, self~strObj("kind"), self~numberOf("ulong", 1)~v)
  if w[3] // 2 = 1 then self~tablePut(d, self~strObj("new"), self~valueOf(o, w[2]))
  if old \== .nil then self~tablePut(d, self~strObj("old"), old)
  self~send(.OcV~new("@", w[1]), "observeValueForKeyPath:ofObject:change:context:", .array~of(.OcV~new("@", w[5]), .OcV~new("@", o), .OcV~new("@", d), .OcV~new("^void", w[4])))
::method strObj private
  use strict arg s
  return self~fresh(self~newString(s))
::method xi_nsobject_addObserver_forKeyPath_options_context_
  use strict arg o, args
  k = self~text(args[2]~v); if k~pos(".") > 0 then self~refuse("NOT_HERE", "observing the key path" k "with a dot in it")
  if args[3]~v >= 8 then self~refuse("NOT_HERE", "NSKeyValueObservingOptionPrior")
  if o~watchers == .nil then o~watchers = .array~new
  if self~isText(o) | self~kindOf(o, "NSArray") then self~throwNew("NSInvalidArgumentException", "[" || self~shownName(o) "addObserver:forKeyPath:options:context:] is not supported. Key path:" k)
  s = "keyPathsForValuesAffecting" || k~left(1)~upper || k~substr(2)
  if self~lookupOwn(o~cls, s) then do
    a = self~send(.OcV~new("#", o~cls), s, .array~new)
    if a~v \== .nil then do x over a~v~data~keys; if self~plain(x)~pos(".") > 0 then self~refuse("NOT_HERE", "observing" k || ", which depends on the key path" self~plain(x) "with a dot in it"); end
  end
  p = self~newString(k); self~forGood(p)
  w = .array~of(args[1]~v, k, args[3]~v, args[4]~v, p); o~watchers~append(w)
  if args[3]~v % 4 // 2 = 1 then self~tellWatcher(o, w, .nil)
  return self~void
::method unwatch private
  use strict arg o, args, context
  k = self~text(args[2]~v)
  if o~watchers \== .nil then do i = o~watchers~items to 1 by -1
    w = o~watchers[i]
    if w[1] == args[1]~v & w[2] == k then do; o~watchers~delete(i); return self~void; end
  end
  self~throwNew("NSRangeException", "Cannot remove an observer <" || self~shownName(args[1]~v) || "> for the key path """ || k || """ from <" || o~cls~name || "> because it is not registered as an observer.")
::method xi_nsobject_removeObserver_forKeyPath_
  use strict arg o, args
  return self~unwatch(o, args, .nil)
::method xi_nsobject_removeObserver_forKeyPath_context_
  use strict arg o, args
  return self~unwatch(o, args, args[3]~v)
::method xi_nsobject_willChangeValueForKey_
  use strict arg o, args
  self~willChange(o, self~text(args[1]~v)); return self~void
::method xi_nsobject_didChangeValueForKey_
  use strict arg o, args
  self~didChange(o, self~text(args[1]~v)); return self~void
::method xi_nsobject_observeValueForKeyPath_ofObject_change_context_
  use strict arg o, args
  self~throwNew("NSInternalInconsistencyException", "<" || o~cls~name || ">: An -observeValueForKeyPath:ofObject:change:context: message was received but not handled. Key path:" self~plain(args[1]~v))

/* ---- notifications ---- */
::method xc_nsnotificationcenter_defaultCenter
  expose center
  use strict arg c, args
  if center == .nil then do; center = self~create("NSNotificationCenter"); self~forGood(center); end
  return .OcV~new("@NSNotificationCenter", center)
::method xi_nsnotificationcenter_addObserver_selector_name_object_
  expose centerList
  use strict arg o, args
  n = args[3]~v; if n \== .nil then self~keep(n)
  centerList~append(.array~of(args[1]~v, args[2]~v, n, args[4]~v, self~underLine)); return self~void
::method xi_nsnotificationcenter_addObserverForName_object_queue_usingBlock_
  expose centerList
  use strict arg o, args
  t = self~create("NSObject"); b = self~copyOf(args[4]~v); if self~arc then self~keep(b)
  n = args[1]~v; if n \== .nil then self~keep(n)
  centerList~append(.array~of(t, b, n, args[2]~v, self~underLine))
  self~keep(t); self~later(t)
  return .OcV~new("@", t)
::method note2 private
  use strict arg name, object, info
  o = self~create("NSNotification"); d = .directory~new; o~data = d; self~fresh(o)
  if name \== .nil then do; self~keep(name); d["name"] = name; end
  if object \== .nil then do; self~keep(object); d["object"] = object; end
  if info \== .nil then do; self~keep(info); d["userInfo"] = info; end
  return .OcV~new("@NSNotification", o)
::method xc_nsnotification_notificationWithName_object_
  use strict arg c, args
  return self~note2(args[1]~v, args[2]~v, .nil)
::method xc_nsnotification_notificationWithName_object_userInfo_
  use strict arg c, args
  return self~note2(args[1]~v, args[2]~v, args[3]~v)
::method part private
  use strict arg o, k, t
  if o~data~hasIndex(k) then return .OcV~new(t, o~data[k])
  return .OcV~new(t, .nil)
::method xi_nsnotification_name
  use strict arg o, args
  return self~part(o, "name", "@NSString")
::method xi_nsnotification_object
  use strict arg o, args
  return self~part(o, "object", "@")
::method xi_nsnotification_userInfo
  use strict arg o, args
  return self~part(o, "userInfo", "@NSDictionary")
::method xi_nsnotificationcenter_postNotification_
  expose centerList
  use strict arg o, args
  n = args[1]~v; name = self~plain(self~part(n, "name", "@")~v); from = self~part(n, "object", "@")~v
  do e over centerList~copy
    if \centerList~hasItem(e) then iterate
    if e[3] \== .nil then if self~plain(e[3]) \== name then iterate
    if e[4] \== .nil & e[4] \== from then iterate
    if e[2]~isA(.OcObject) then do; self~callBlock(e[2], .array~of(args[1])); iterate; end
    if e[1]~isA(.OcObject) then if e[1]~dead then do
      self~note("OBSERVER_GONE", "the observer added on line" e[5] "is freed and was never removed: here and on newer systems it is passed over, on older ones the program crashes"); iterate
    end
    a = .array~new; if e[2]~countStr(":") = 1 then a~append(args[1])
    self~send(.OcV~new("@", e[1]), e[2], a)
  end
  return self~void
::method xi_nsnotificationcenter_postNotificationName_object_
  use strict arg o, args
  return self~xi_nsnotificationcenter_postNotification_(o, .array~of(self~note2(args[1]~v, args[2]~v, .nil)))
::method xi_nsnotificationcenter_postNotificationName_object_userInfo_
  use strict arg o, args
  return self~xi_nsnotificationcenter_postNotification_(o, .array~of(self~note2(args[1]~v, args[2]~v, args[3]~v)))
::method unlisten private
  expose centerList
  use strict arg who, name = .nil, object = .nil
  do i = centerList~items to 1 by -1
    e = centerList[i]; if e[1] \== who then iterate
    if name \== .nil then do; if e[3] == .nil then iterate; if self~plain(e[3]) \== name then iterate; end
    if object \== .nil & e[4] \== object then iterate
    centerList~delete(i)
    if e[3] \== .nil then self~drop(e[3])
    if e[2]~isA(.OcObject) then do; self~drop(e[2]); self~drop(e[1]); end
  end
  return self~void
::method xi_nsnotificationcenter_removeObserver_
  use strict arg o, args
  return self~unlisten(args[1]~v)
::method xi_nsnotificationcenter_removeObserver_name_object_
  use strict arg o, args
  n = args[2]~v; if n \== .nil then n = self~plain(n)
  return self~unlisten(args[1]~v, n, args[3]~v)

/* ---- who has seen whose work ---- */
::method join private
  use strict arg into, other
  do i over other~allIndexes
    if \into~hasIndex(i) then into[i] = other[i]
    else if other[i] > into[i] then into[i] = other[i]
  end
::method tickOn private
  expose cur
  cur~clock[cur~id] = cur~clock[cur~id] + 1
::method quiet
  expose hush
  use strict arg b
  hush = b
::method touch
  expose threads cur hush
  use strict arg c, write
  if \threads | hush then return
  self~meet(c, write, c~name)
::method meet private
  expose cur
  use strict arg c, write, name, more = ""
  k = cur~clock; me = cur~id; ln = self~underLine
  w = c~lastW
  if w \== .nil then if w[1] \= me then if \self~seen(k, w[1], w[2]) then self~race(name, w[3], ln, "written", write, more)
  if write then do
    if c~reads \== .nil then do i over c~reads~allIndexes
      x = c~reads[i]; if i \= me then if \self~seen(k, i, x[1]) then self~race(name, x[2], ln, "read", .true, more)
    end
    c~lastW = .array~of(me, k[me], ln); c~reads = .nil
  end
  else do
    if c~reads == .nil then c~reads = .directory~new
    c~reads[me] = .array~of(k[me], ln)
  end
::method seen private
  use strict arg k, id, n
  if \k~hasIndex(id) then return .false
  return k[id] >= n
::method race private
  use strict arg name, l1, l2, did, write, more
  now = "read"; if write then now = "written"
  self~note("DATA_RACE", name "is" did "on line" l1 "and" now "here, and nothing puts the two in order" || more, l2)
::method touchObject
  expose threads
  use strict arg o, write
  if \threads then return
  if \o~isA(.OcObject) then return
  if o~cls~name~pos("Mutable") = 0 then return
  if o~guard == .nil then o~guard = .OcCell~new("int", "guard")
  self~meet(o~guard, write, "the contents of the" o~cls~name "made on line" o~line, ": Foundation's mutable collections are not safe to share")
/* a += 1 on an atomic property: two steps, each atomic, not one */
::method together
  expose threads
  use strict arg p
  if \threads then return
  if p~isA(.OcCell) then return
  if p[2] \== "property" then return
  o = p[1]~v; if \o~isA(.OcObject) then return
  c = o~cls
  do while c \== .nil
    if c~props~hasIndex(p[3]) then do
      q = c~props[p[3]]; if \q["atomic"] | \q~hasIndex("ivar") then return
      if \o~ivars~hasIndex(q["ivar"]) then return
      self~meet(o~ivars[q["ivar"]], .true, "the property" p[3], ": atomic covers the read and the write, not the step between them")
      return
    end
    c = c~up
  end

/* ---- GCD ---- */
::method dispatchObject private
  use strict arg cls, q
  o = self~create(cls); o~data = q
  if self~arc then self~later(o)
  return .OcV~new("@", o)
::method queueArg private
  use strict arg x, what = "a queue"
  if x~v == .nil then self~refuse("NULL_POINTER", "GCD is given NULL for" what || ": the program would crash here")
  if \x~v~isA(.OcObject) then self~refuse("TYPE", "GCD is given" self~words(x~t) "for" what)
  self~living(x~v)
  if \x~v~data~isA(.OcQueue) then self~refuse("TYPE", "GCD is given" self~article(x~v~cls~name) "for" what)
  return x~v~data
::method f_dispatch_queue_create private
  use strict arg a
  l = self~cText(self~convert(a[1], "cstr")); if l == .nil then l = "a queue without a name"
  return self~dispatchObject("OS_dispatch_queue", .OcQueue~new(l, \self~truth(a[2])))
::method f_dispatch_get_main_queue private
  expose mainQ mainObj
  use strict arg a
  new = \var("mainObj"); if \new then new = mainQ \== mainObj~data
  if new then do; mainObj = self~create("OS_dispatch_queue"); mainObj~data = mainQ; self~forGood(mainObj); end
  return .OcV~new("@", mainObj)
::method f_dispatch_get_global_queue private
  expose globalQ
  use strict arg a
  if globalQ == .nil then do; globalQ = self~create("OS_dispatch_queue"); globalQ~data = .OcQueue~new("the global queue", .false); self~forGood(globalQ); end
  return .OcV~new("@", globalQ)
::method f_dispatch_queue_get_label private
  use strict arg a
  return .OcV~new("cstr", self~queueArg(a[1])~label)
::method f_dispatch_retain private
  use strict arg a
  self~keep(a[1]~v); return self~void
::method f_dispatch_release private
  use strict arg a
  self~drop(a[1]~v); return self~void

::method submit private
  expose threads cur pending nextTask
  use strict arg q, b, group = .nil, at = 0, barrier = .false
  if b == .nil then self~refuse("NIL_BLOCK", "GCD is given a block that is nil: the program would crash here")
  threads = .true; nextTask = nextTask + 1
  t = .OcTask~new(nextTask, cur~clock~copy, self~underLine); t~clock[nextTask] = 1
  self~tickOn
  self~keep(b); t~block = b; t~queue = q; t~group = group; t~at = at
  if barrier then q~after~append(t)
  if group \== .nil then group~count = group~count + 1
  pending~append(t)
  return t
::method f_dispatch_async private
  use strict arg a
  self~submit(self~queueArg(a[1]), a[2]~v); return self~void
::method f_dispatch_barrier_async private
  use strict arg a
  self~submit(self~queueArg(a[1]), a[2]~v, .nil, 0, .true); return self~void
::method f_dispatch_group_async private
  use strict arg a
  self~submit(self~queueArg(a[2]), a[3]~v, self~queueArg(a[1], "a group")); return self~void
::method f_dispatch_after private
  use strict arg a
  self~submit(self~queueArg(a[2]), a[3]~v, .nil, max(a[1]~v, 1)); return self~void
::method f_dispatch_time private
  expose clockNow
  use strict arg a
  if a[1]~v > 9000000000000000000 then return a[1]
  return .OcV~new("ulong", self~wrap(a[1]~v + a[2]~v + clockNow + 1, "ulong"))

::method runnable private
  expose mainQ mainOpen pending
  use strict arg t
  q = t~queue
  if q == mainQ & \mainOpen then return .false
  if q~serial then return \q~busy
  /* a barrier waits for what came before it, and the rest waits for it */
  if q~after~items = 0 then return .true
  do u over pending
    if u == t then return .true
    if u~queue == q then if q~after~hasItem(t) | q~after~hasItem(u) then return .false
  end
  return .true
::method runOne private
  expose pending clockNow
  use strict arg until = (10 ** 30)
  best = .nil; at = 0
  do i = 1 to pending~items
    t = pending[i]; if \self~runnable(t) then iterate
    if t~at = 0 | t~at <= clockNow then do; best = t; at = i; leave; end
    if t~at > until then iterate
    if best == .nil then do; best = t; at = i; end
    else if t~at < best~at then do; best = t; at = i; end
  end
  if best == .nil then return .false
  pending~delete(at); if best~at > clockNow then clockNow = best~at
  self~runTask(best)
  return .true
::method runTask private
  expose cur
  use strict arg t
  q = t~queue; saved = cur; cur = t; barrier = q~after~hasItem(t)
  if q~serial then do; q~busy = .true; self~join(t~clock, q~clock); end
  else do
    if barrier then self~join(t~clock, q~clock)
    if q~owner \== .nil then self~join(t~clock, q~owner)
  end
  mark = self~tempMark
  signal on syntax name thrownOut
  self~callBlock(t~block, .array~new)
  self~settle(mark)
  signal off syntax
  self~join(q~clock, t~clock)
  if barrier then do; q~owner = t~clock~copy; do i = q~after~items to 1 by -1; if q~after[i] == t then q~after~delete(i); end; end
  if q~serial then q~busy = .false
  if t~group \== .nil then do; self~join(t~group~clock, t~clock); self~leave(t~group); end
  b = t~block; t~block = .nil; self~drop(b)
  cur = saved
  return
thrownOut:
  self~fatal
  raise propagate

/* the block is run here and now, in the name of whoever asked */
::method inline private
  expose cur
  use strict arg q, b, args = (.array~new)
  self~join(cur~clock, q~clock)
  if \q~serial & q~owner \== .nil then if q~owner~isA(.directory) then self~join(cur~clock, q~owner)
  was = q~busy; q~busy = .true
  self~callBlock(b, args)
  q~busy = was
  self~join(q~clock, cur~clock); self~tickOn
::method f_dispatch_sync private
  expose mainQ pending
  use strict arg a
  q = self~queueArg(a[1])
  if q~serial then do
    if q~busy then do
      if q == mainQ then self~refuse("DEADLOCK", "dispatch_sync to the main queue, and main itself is waiting or running: neither can go on")
      self~refuse("DEADLOCK", "dispatch_sync to" q~label "from work that this very queue is carrying out: the queue waits for the block and the block for the queue")
    end
    self~emptyQueue(q)
  end
  else if q~after~items > 0 then self~emptyQueue(q)
  self~inline(q, a[2]~v)
  return self~void
::method emptyQueue private
  expose pending
  use strict arg q
  do forever
    found = .false
    do i = 1 to pending~items
      t = pending[i]; if t~queue \== q | t~at > 0 then iterate
      if \self~runnable(t) then iterate
      pending~delete(i); self~runTask(t); found = .true; leave
    end
    if \found then return
  end
::method f_dispatch_barrier_sync private
  use strict arg a
  q = self~queueArg(a[1]); self~emptyQueue(q); self~inline(q, a[2]~v)
  if \q~serial then q~owner = q~clock~copy
  return self~void
::method f_dispatch_apply private
  expose cur nextTask threads
  use strict arg a
  if a[2]~v == .nil then return self~applyOn(.nil, a)
  return self~applyOn(self~queueArg(a[2]), a)
::method applyOn private
  expose cur nextTask threads
  use strict arg q, a
  threads = .true; me = cur; base = cur~clock~copy; self~tickOn; all = .directory~new
  do i = 0 to a[1]~v - 1
    nextTask = nextTask + 1; t = .OcTask~new(nextTask, base~copy, self~underLine); t~clock[nextTask] = 1
    cur = t; if q \== .nil then if q~serial then self~join(t~clock, q~clock)
    self~callBlock(a[3]~v, .array~of(.OcV~new("ulong", i)))
    self~join(all, t~clock); if q \== .nil then if q~serial then self~join(q~clock, t~clock)
  end
  cur = me; self~join(cur~clock, all)
  return self~void

::method stuck private
  expose cur
  use strict arg what
  if cur~id > 1 then self~refuse("DEADLOCK", what "that nobody left to run can end. Other work is waiting further down the stack: with real threads it might come to an end, here it cannot be told")
  self~refuse("DEADLOCK", what "that nobody left to run can end: the program would stand still for ever")
::method limitOf private
  expose clockNow
  use strict arg x
  if x~v >= 9000000000000000000 then return 10 ** 30
  return max(x~v, clockNow)
::method f_dispatch_group_create private
  use strict arg a
  return self~dispatchObject("OS_dispatch_group", .OcQueue~new("a group", .false))
::method f_dispatch_group_enter private
  use strict arg a
  g = self~queueArg(a[1], "a group"); g~count = g~count + 1; return self~void
::method f_dispatch_group_leave private
  expose cur
  use strict arg a
  g = self~queueArg(a[1], "a group"); self~join(g~clock, cur~clock); self~tickOn; self~leave(g); return self~void
::method leave private
  use strict arg g
  if g~count = 0 then self~refuse("GROUP_LEFT_TWICE", "dispatch_group_leave without a dispatch_group_enter: the program would crash here")
  g~count = g~count - 1
  if g~count = 0 then do
    l = g~after; g~after = .array~new
    do n over l; t = self~submit(n[1], n[2]); self~join(t~clock, g~clock); self~drop(n[2]); end
  end
::method f_dispatch_group_notify private
  use strict arg a
  g = self~queueArg(a[1], "a group"); q = self~queueArg(a[2])
  if g~count = 0 then do; t = self~submit(q, a[3]~v); self~join(t~clock, g~clock); end
  else do; self~keep(a[3]~v); g~after~append(.array~of(q, a[3]~v)); end
  return self~void
::method f_dispatch_group_wait private
  expose cur
  use strict arg a
  g = self~queueArg(a[1], "a group"); u = self~limitOf(a[2])
  do while g~count > 0
    if \self~runOne(u) then do
      if u < 10 ** 30 then return .OcV~new("long", 49)
      self~stuck("dispatch_group_wait waits for" g~count "more")
    end
  end
  self~join(cur~clock, g~clock)
  return .OcV~new("long", 0)
::method f_dispatch_semaphore_create private
  use strict arg a
  if a[1]~v < 0 then return .OcV~new("@", .nil)
  return self~dispatchObject("OS_dispatch_semaphore", .OcQueue~new("a semaphore", .false, a[1]~v))
::method f_dispatch_semaphore_signal private
  expose cur
  use strict arg a
  s = self~queueArg(a[1], "a semaphore"); s~count = s~count + 1; self~join(s~clock, cur~clock); self~tickOn
  return .OcV~new("long", 0)
::method f_dispatch_semaphore_wait private
  expose cur
  use strict arg a
  s = self~queueArg(a[1], "a semaphore"); u = self~limitOf(a[2])
  do while s~count = 0
    if \self~runOne(u) then do
      if u < 10 ** 30 then return .OcV~new("long", 49)
      self~stuck("dispatch_semaphore_wait waits for a signal")
    end
  end
  s~count = s~count - 1; self~join(cur~clock, s~clock)
  return .OcV~new("long", 0)
::method runLoop private
  expose mainOpen mainQ
  mainOpen = .true; mainQ~busy = .false
  do while self~runOne; end
  mainOpen = .false; mainQ~busy = .true
::method f_dispatch_main private
  use strict arg a
  self~runLoop
  self~refuse("NOTHING_LEFT", "dispatch_main never returns, and there is nothing left to run")
::method slept private
  expose pending
  do i = 1 to pending~items + 100; if \self~runOne then leave; end
  self~note("SLEEP_IS_NOT_WAITING", "sleeping until other work is surely done: here it is, elsewhere it is a guess")

/* ---- locks ---- */
::method lockOf
  expose locks
  use strict arg o
  if o == .nil then return .nil
  if \locks~hasIndex(o) then locks[o] = .OcQueue~new("a lock", .true)
  return locks[o]
::method lock
  expose cur
  use strict arg q, again
  if q == .nil then return
  if q~owner == cur then do
    if again then do; q~count = q~count + 1; return; end
    self~refuse("DEADLOCK", "an NSLock is locked a second time by whoever holds it: it waits for itself. NSRecursiveLock allows it")
  end
  do while q~owner \== .nil; if \self~runOne then self~stuck("a lock is waited for"); end
  q~owner = cur; q~count = 1; self~join(cur~clock, q~clock)
::method unlock
  expose cur
  use strict arg q
  if q == .nil then return
  if q~owner \== cur then do; self~note("UNLOCK_NOT_HELD", "a lock is opened by somebody who does not hold it"); if q~owner == .nil then return; end
  q~count = q~count - 1
  if q~count = 0 then do; q~owner = .nil; q~clock = cur~clock~copy; self~tickOn; end
::method newLock private
  use strict arg o
  o~data = .OcQueue~new("a lock", .true)
  return .OcV~new("@", o)
::method xi_nslock_init
  use strict arg o, args
  return self~newLock(o)
::method xi_nsrecursivelock_init
  use strict arg o, args
  return self~newLock(o)
::method xi_nslock_lock
  use strict arg o, args
  self~lock(o~data, .false); return self~void
::method xi_nsrecursivelock_lock
  use strict arg o, args
  self~lock(o~data, .true); return self~void
::method xi_nslock_unlock
  use strict arg o, args
  self~unlock(o~data); return self~void
::method xi_nsrecursivelock_unlock
  use strict arg o, args
  self~unlock(o~data); return self~void
::method xi_nslock_tryLock
  use strict arg o, args
  if o~data~owner \== .nil then return self~truthOf(.false)
  self~lock(o~data, .false); return self~truthOf(.true)
::method xi_nsrecursivelock_tryLock
  expose cur
  use strict arg o, args
  if o~data~owner \== .nil & o~data~owner \== cur then return self~truthOf(.false)
  self~lock(o~data, .true); return self~truthOf(.true)

::method xc_nsrunloop_mainRunLoop
  use strict arg c, args
  o = self~create("NSRunLoop"); return .OcV~new("@NSRunLoop", self~fresh(o))
::method xc_nsrunloop_currentRunLoop
  use strict arg c, args
  return self~xc_nsrunloop_mainRunLoop(c, args)
::method xi_nsrunloop_run
  use strict arg o, args
  self~runLoop; return self~void
::method xi_nsrunloop_runUntilDate_
  use strict arg o, args
  self~runLoop; return self~void
::method xc_nsthread_isMainThread
  expose cur mainQ
  use strict arg c, args
  if cur~id = 1 then return self~truthOf(.true)
  return self~truthOf(cur~queue == mainQ)
::method xc_nsthread_sleepForTimeInterval_
  use strict arg c, args
  self~slept; return self~void

::method xi_nsoperationqueue_init
  use strict arg o, args
  d = .directory~new; d["q"] = .OcQueue~new("an NSOperationQueue", .false); d["g"] = .OcQueue~new("its operations", .false); d["n"] = -1
  o~data = d; return .OcV~new("@", o)
::method xc_nsoperationqueue_mainQueue
  expose mainQ
  use strict arg c, args
  o = self~create("NSOperationQueue"); d = .directory~new; d["q"] = mainQ; d["g"] = .OcQueue~new("its operations", .false); d["n"] = 1
  o~data = d; return .OcV~new("@", self~fresh(o))
::method xi_nsoperationqueue_addOperationWithBlock_
  use strict arg o, args
  self~submit(o~data["q"], args[1]~v, o~data["g"]); return self~void
::method xi_nsoperationqueue_setMaxConcurrentOperationCount_
  use strict arg o, args
  o~data["n"] = args[1]~v; o~data["q"]~serial = args[1]~v = 1; return self~void
::method xi_nsoperationqueue_maxConcurrentOperationCount
  use strict arg o, args
  return .OcV~new("long", o~data["n"])
::method xi_nsoperationqueue_waitUntilAllOperationsAreFinished
  expose cur
  use strict arg o, args
  g = o~data["g"]
  do while g~count > 0; if \self~runOne then self~stuck("the NSOperationQueue waits for an operation"); end
  self~join(cur~clock, g~clock); return self~void

/* ---- more collections and values ---- */
::method valued private
  use strict arg k, v
  o = self~create("NSValue"); d = .directory~new; d["kind"] = k; d["v"] = .array~of(v); o~data = d
  return .OcV~new("@NSValue", self~fresh(o))
::method unvalued private
  use strict arg o, k, t
  if o~data["kind"] \== k then self~refuse("TYPE", "an NSValue made with" o~data["kind"] "is asked for" k)
  return .OcV~new(t, o~data["v"][1])
::method xc_nsvalue_valueWithRange_
  use strict arg c, args
  return self~valued("a range", args[1]~v)
::method xi_nsvalue_rangeValue
  use strict arg o, args
  return self~unvalued(o, "a range", "{NSRange}")
::method xc_nsvalue_valueWithPoint_
  use strict arg c, args
  return self~valued("a point", args[1]~v)
::method xi_nsvalue_pointValue
  use strict arg o, args
  return self~unvalued(o, "a point", "{CGPoint}")
::method xc_nsvalue_valueWithSize_
  use strict arg c, args
  return self~valued("a size", args[1]~v)
::method xi_nsvalue_sizeValue
  use strict arg o, args
  return self~unvalued(o, "a size", "{CGSize}")
::method xc_nsvalue_valueWithPointer_
  use strict arg c, args
  return self~valued("a pointer", args[1]~v)
::method xi_nsvalue_pointerValue
  use strict arg o, args
  return self~unvalued(o, "a pointer", "^void")
::method xc_nsvalue_valueWithNonretainedObject_
  use strict arg c, args
  return self~valued("an object", args[1]~v)
::method xi_nsvalue_nonretainedObjectValue
  use strict arg o, args
  return self~unvalued(o, "an object", "@")
::method xi_nsvalue_isEqual_
  use strict arg o, args
  b = args[1]~v; if \self~kindOf(b, "NSValue") then return self~truthOf(.false)
  if self~boxed(b) then return self~truthOf(.false)
  return self~truthOf(self~sayValue("", o~data["v"][1]) == self~sayValue("", b~data["v"][1]))
::method xi_nsvalue_isEqualToValue_
  use strict arg o, args
  return self~xi_nsvalue_isEqual_(o, args)
::method xi_nsvalue_hash
  use strict arg o, args
  return .OcV~new("ulong", 1)
::method xi_nsvalue_description
  use strict arg o, args
  x = o~data["v"][1]
  if o~data["kind"] \== "a range" then self~refuse("NOT_HERE", "the description of an NSValue with" o~data["kind"])
  return .OcV~new("@NSString", self~strObj("NSRange: {" || x~cells["location"]~v || "," x~cells["length"]~v || "}"))
::method xi_nsvalue_copy
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return .OcV~new("@NSValue", o)

::method xc_nsdate_date
  expose clockNow
  use strict arg c, args
  self~note("CLOCK", "the time here is made up and moves only with dispatch_after")
  return self~dated(1798113600 + clockNow / 1000000000)
::method dated private
  use strict arg n
  o = self~create("NSDate"); o~data = .OcV~new("double", .OcFloat~round(n)); return .OcV~new("@NSDate", self~fresh(o))
::method xc_nsdate_dateWithTimeIntervalSince1970_
  use strict arg c, args
  return self~dated(self~convert(args[1], "double"))
::method xc_nsdate_dateWithTimeIntervalSinceNow_
  expose clockNow
  use strict arg c, args
  return self~dated(1798113600 + clockNow / 1000000000 + self~convert(args[1], "double"))
::method xc_nsdate_distantFuture
  use strict arg c, args
  return self~dated(64092211200)
::method xc_nsdate_distantPast
  use strict arg c, args
  return self~dated(-62135769600)
::method dbl private
  use strict arg v
  return .OcV~new("double", .OcFloat~round(v))
::method xi_nsdate_timeIntervalSince1970
  use strict arg o, args
  return self~dbl(o~data~v)
::method xi_nsdate_timeIntervalSinceReferenceDate
  use strict arg o, args
  return self~dbl(o~data~v - 978307200)
::method xi_nsdate_timeIntervalSinceNow
  expose clockNow
  use strict arg o, args
  return self~dbl(o~data~v - 1798113600 - clockNow / 1000000000)
::method xi_nsdate_timeIntervalSinceDate_
  use strict arg o, args
  return self~dbl(o~data~v - args[1]~v~data~v)
::method xi_nsdate_dateByAddingTimeInterval_
  use strict arg o, args
  return self~dated(o~data~v + self~convert(args[1], "double"))
::method xi_nsdate_compare_
  use strict arg o, args
  return .OcV~new("long", (o~data~v - args[1]~v~data~v)~sign)
::method xi_nsdate_isEqual_
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSDate") then return self~truthOf(.false)
  return self~truthOf(o~data~v = args[1]~v~data~v)
::method xi_nsdate_isEqualToDate_
  use strict arg o, args
  return self~xi_nsdate_isEqual_(o, args)
::method xi_nsdate_earlierDate_
  use strict arg o, args
  if o~data~v <= args[1]~v~data~v then return .OcV~new("@NSDate", o)
  return args[1]
::method xi_nsdate_laterDate_
  use strict arg o, args
  if o~data~v >= args[1]~v~data~v then return .OcV~new("@NSDate", o)
  return args[1]
::method xi_nsdate_hash
  use strict arg o, args
  return .OcV~new("ulong", abs(o~data~v % 1))
::method xi_nsdate_init
  expose clockNow
  use strict arg o, args
  o~data = .OcV~new("double", .OcFloat~round(1798113600 + clockNow / 1000000000)); return .OcV~new("@NSDate", o)
::method xi_nsdate_copy
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return .OcV~new("@NSDate", o)

::method described private
  use strict arg o, key, up, sel
  if key == .nil then self~refuse("NOT_HERE", "a sort descriptor without a key")
  self~keep(key); d = .directory~new; d["key"] = key; d["up"] = up; d["sel"] = sel; o~data = d
  return .OcV~new("@NSSortDescriptor", o)
::method xi_nssortdescriptor_initWithKey_ascending_
  use strict arg o, args
  return self~described(o, args[1]~v, self~truth(args[2]), "compare:")
::method xi_nssortdescriptor_initWithKey_ascending_selector_
  use strict arg o, args
  return self~described(o, args[1]~v, self~truth(args[2]), args[3]~v)
::method xc_nssortdescriptor_sortDescriptorWithKey_ascending_
  use strict arg c, args
  o = self~create("NSSortDescriptor"); self~fresh(o); return self~described(o, args[1]~v, self~truth(args[2]), "compare:")
::method xc_nssortdescriptor_sortDescriptorWithKey_ascending_selector_
  use strict arg c, args
  o = self~create("NSSortDescriptor"); self~fresh(o); return self~described(o, args[1]~v, self~truth(args[2]), args[3]~v)
::method xi_nssortdescriptor_key
  use strict arg o, args
  return .OcV~new("@NSString", o~data["key"])
::method xi_nssortdescriptor_ascending
  use strict arg o, args
  return self~truthOf(o~data["up"])
::method byDescriptors private
  use strict arg a, ds
  if a~items < 2 then return a
  m = a~items % 2; l = self~byDescriptors(a~section(1, m), ds); r = self~byDescriptors(a~section(m + 1), ds); out = .array~new; i = 1; j = 1
  do while i <= l~items & j <= r~items
    c = 0
    do d over ds~data
      k = .array~of(.OcV~new("@NSString", d~data["key"]))
      x = self~send(.OcV~new("@", l[i]), "valueForKey:", k); y = self~send(.OcV~new("@", r[j]), "valueForKey:", k)
      if x~v == .nil | y~v == .nil then c = (y~v == .nil) - (x~v == .nil)
      else do; z = self~send(x, d~data["sel"], .array~of(y)); c = z~v; end
      if \d~data["up"] then c = -c
      if c \= 0 then leave
    end
    if c > 0 then do; out~append(r[j]); j = j + 1; end
    else do; out~append(l[i]); i = i + 1; end
  end
  do i = i to l~items; out~append(l[i]); end
  do j = j to r~items; out~append(r[j]); end
  return out
::method xi_nsarray_sortedArrayUsingDescriptors_
  use strict arg o, args
  return .OcV~new("@NSArray", self~fresh(self~newArrayObject(self~byDescriptors(o~data, args[1]~v), "NSArray")))
::method xi_nsmutablearray_sortUsingDescriptors_
  use strict arg o, args
  o~data = self~byDescriptors(o~data, args[1]~v); return self~void

::method xc_nspredicate_predicateWithBlock_
  use strict arg c, args
  o = self~create("NSPredicate"); b = self~copyOf(args[1]~v); if self~arc then self~keep(b)
  o~data = .array~of(b); return .OcV~new("@NSPredicate", self~fresh(o))
::method holds private
  use strict arg p, x
  return self~truth(self~callBlock(p~data[1], .array~of(.OcV~new("@", x), .OcV~new("@", .nil))))
::method xi_nspredicate_evaluateWithObject_
  use strict arg o, args
  return self~truthOf(self~holds(o, args[1]~v))
::method xi_nsarray_filteredArrayUsingPredicate_
  use strict arg o, args
  a = .array~new; do x over o~data~copy; if self~holds(args[1]~v, x) then a~append(x); end
  return .OcV~new("@NSArray", self~fresh(self~newArrayObject(a, "NSArray")))
::method xi_nsmutablearray_filterUsingPredicate_
  use strict arg o, args
  a = .array~new; gone = .array~new
  do x over o~data~copy; if self~holds(args[1]~v, x) then a~append(x); else gone~append(x); end
  o~data = a; do x over gone; self~drop(x); end
  self~touchObject(o, .true); o~mut = o~mut + 1; return self~void

/* ---- bytes ---- */
::method dataOf private
  use strict arg s, cls = "NSData"
  o = self~create(cls); o~data = .mutableBuffer~new(s); return .OcV~new("@" || cls, self~fresh(o))
::method bytesAt private
  use strict arg p, n
  if n = 0 then return ""
  q = p~v; if p~t == "cstr" & q~isA(.string) then do
    if n > q~length + 1 then self~refuse("OUT_OF_BOUNDS", n "bytes of a text of" q~length + 1)
    return (q || "00"x)~left(n)
  end
  if \q~isA(.OcPtr) then self~refuse("NULL_POINTER", "bytes from NULL")
  if wordpos(q~cells[q~at]~t, "char uchar") = 0 then self~refuse("UNSUPPORTED", "the bytes of" self~words(q~cells[q~at]~t))
  if q~at + n - 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", n "bytes from" q~cells[1]~name || ", which has" q~cells~items - q~at + 1)
  r = .mutableBuffer~new; do i = 0 to n - 1; c = self~load(q~cells[q~at + i]); r~append(self~wrap(c~v, "uchar")~d2c); end
  return r~string
::method xc_nsdata_data
  use strict arg c, args
  return self~dataOf("", c~name)
::method xc_nsdata_dataWithBytes_length_
  use strict arg c, args
  return self~dataOf(self~bytesAt(args[1], args[2]~v), c~name)
::method xc_nsdata_dataWithData_
  use strict arg c, args
  return self~dataOf(args[1]~v~data~string, c~name)
::method xc_nsmutabledata_dataWithLength_
  use strict arg c, args
  return self~dataOf(copies("00"x, args[1]~v), c~name)
::method xc_nsmutabledata_dataWithCapacity_
  use strict arg c, args
  return self~dataOf("", c~name)
::method xi_nsdata_init
  use strict arg o, args
  o~data = .mutableBuffer~new; return .OcV~new("@", o)
::method xi_nsdata_initWithBytes_length_
  use strict arg o, args
  o~data = .mutableBuffer~new(self~bytesAt(args[1], args[2]~v)); return .OcV~new("@", o)
::method xi_nsdata_initWithData_
  use strict arg o, args
  o~data = .mutableBuffer~new(args[1]~v~data~string); return .OcV~new("@", o)
::method xi_nsdata_length
  use strict arg o, args
  return .OcV~new("ulong", o~data~length)
::method xi_nsdata_bytes
  use strict arg o, args
  a = .array~new; s = o~data~string
  do i = 1 to s~length; c = .OcCell~new("uchar", "the bytes of an NSData"); c~v = s~subchar(i)~c2d; c~set = .true; c~const = .true; a~append(c); end
  return .OcV~new("^void", .OcPtr~new(a, 1))
::method xi_nsdata_isEqual_
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSData") then return self~truthOf(.false)
  return self~truthOf(o~data~string == args[1]~v~data~string)
::method xi_nsdata_isEqualToData_
  use strict arg o, args
  return self~xi_nsdata_isEqual_(o, args)
::method xi_nsdata_hash
  use strict arg o, args
  return .OcV~new("ulong", o~data~length)
::method xi_nsdata_subdataWithRange_
  use strict arg o, args
  a = args[1]~v~cells["location"]~v; n = args[1]~v~cells["length"]~v
  if a + n > o~data~length then self~throwNew("NSRangeException", "*** -[NSData subdataWithRange:]: range {" || a || "," n || "} exceeds data length" o~data~length)
  return self~dataOf(o~data~string~substr(a + 1, n))
::method xi_nsdata_copy
  use strict arg o, args
  n = self~create("NSData"); n~data = .mutableBuffer~new(o~data~string); if self~arc then self~later(n); return .OcV~new("@NSData", n)
::method xi_nsdata_mutableCopy
  use strict arg o, args
  n = self~create("NSMutableData"); n~data = .mutableBuffer~new(o~data~string); if self~arc then self~later(n); return .OcV~new("@NSMutableData", n)
::method xi_nsmutabledata_appendData_
  use strict arg o, args
  if args[1]~v \== .nil then o~data~append(args[1]~v~data~string)
  self~touchObject(o, .true); return self~void
::method xi_nsmutabledata_appendBytes_length_
  use strict arg o, args
  o~data~append(self~bytesAt(args[1], args[2]~v)); self~touchObject(o, .true); return self~void
::method xi_nsmutabledata_setLength_
  use strict arg o, args
  o~data = .mutableBuffer~new(o~data~string~left(args[1]~v, "00"x)); return self~void
::method xi_nsstring_dataUsingEncoding_
  use strict arg o, args
  s = o~data~string
  if args[1]~v = 1 & s~verify(xrange("00"x, "7f"x)) > 0 then return .OcV~new("@NSData", .nil)
  if wordpos(args[1]~v, "1 4") = 0 then self~refuse("NOT_HERE", "the string encoding" args[1]~v)
  return self~dataOf(s)
::method xi_nsstring_initWithData_encoding_
  use strict arg o, args
  o~data = .mutableBuffer~new(args[1]~v~data~string); return .OcV~new("@NSString", o)
/* OcRecord.cls -- a run written down as changes, so that any step of it can
 *  be looked at without running again, and kept in a file.
 *  Architecture: Tom Dyer, after the KL10 and MVS emulators: journal points to
 *  go back, a freeze to keep.  Code: Claude (Opus 5.6), 2026-12-24.
 *  The journal works as JournalPointedState of kl10_ipl_oorexx does, for one
 *  line of steps without branches; a step is one text, for the memory.
 *
 *  r = engine's result with keepJournal; r["recording"] is an OcRecording:
 *    ~steps       the last step written down
 *    ~at(n)       what .OcEngine~run answers when stopped before step n
 *    ~lineAt(n)   the line of step n
 *    ~events      every read, write, retain, ..: see OcEngine; ~event(i) one
 *    ~eventsBefore(n)  how many of them came before step n
 *    ~final       how the run ended
 *    ~freeze([directory of text])   all of it as text, with its SHA-256
 *  .OcRecording~load(text)  the same recording again, nothing is run. Text
 *    that is incomplete, changed or of another schema is refused.
 *  recording~text is that without the SHA-256, .OcRecording~read(text) reads it:
 *    for a place where another does the hashing, as the parent of a µMI does
 *  recording~confirm(.OcEngine~new)  runs the source again and compares, to the byte
 *
 *  Keys of the journal: "F d" a running function, 1 is the outermost;
 *  "V d k" its variables; "O id" an object alive; "I id k" its ivars;
 *  "H id k" what it keeps; "T id" what is said of it, alive or not. Fields
 *  are parted by "00"x. An object inside a text stands there as its id.
 */

/* a table of texts at every step. A step is its changes, each "lengths of
   key, old and new value, -1 for none", a blank, and the three */
::class OcJournal public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method init
  expose data steps now
  data = .directory~new; steps = .array~new; now = 0
::method items
  expose steps
  return steps~items
::method at
  expose data
  use strict arg k
  return data[k]
::method hasIndex
  expose data
  use strict arg k
  return data~hasIndex(k)
::method allIndexes
  expose data
  return data~allIndexes
/* the next step: arrays of key and new value, or key alone when it goes */
::method append
  expose data steps now
  use strict arg changes
  if now \= steps~items then self~moveTo(steps~items)
  b = .mutableBuffer~new
  do c over changes
    k = c[1]; old = data[k]; new = c[2]
    if old == .nil then do; o = -1; old = ""; end; else o = old~length
    if new == .nil then do; w = -1; new = ""; data~remove(k); end; else do; w = new~length; data[k] = new; end
    b~append(k~length o w "", k, old, new)
  end
  now = now + 1; steps[now] = b~string
/* undo or do again what lies between; from the start when that is nearer */
::method moveTo
  expose data steps now
  use strict arg n
  if n < now - n then do; data~empty; now = 0; end
  do while now > n; self~apply(steps[now], .false); now = now - 1; end
  do while now < n; now = now + 1; self~apply(steps[now], .true); end
::method apply private
  expose data
  use strict arg x, forward
  do c over self~taken(x)
    v = c[2]; if forward then v = c[3]
    if v == .nil then data~remove(c[1]); else data[c[1]] = v
  end
::method taken private
  use strict arg x
  r = .array~new
  do while x \== ""
    parse var x a o w x
    k = x~left(a); p = a + 1; old = .nil; new = .nil
    if o >= 0 then do; old = x~substr(p, o); p = p + o; end
    if w >= 0 then do; new = x~substr(p, w); p = p + w; end
    r~append(.array~of(k, old, new)); x = x~substr(p)
  end
  return r
::method changes                     /* of a step: arrays of key, old, new */
  expose steps
  use strict arg n
  return self~taken(steps[n])

::class OcRecorder public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method init
  expose journal frames objects marks
  journal = .OcJournal~new
  frames = .array~new; objects = .directory~new; marks = .array~new
::method journal
  expose journal
  return journal
::method marks
  expose marks
  return marks
/* the state before a step: shown is as "state" of a result, the innermost
   function first, with ids for objects; seen the objects that may differ */
::method step
  expose journal frames objects marks
  use strict arg n, line, shown, seen, counts
  e = .array~new
  m = shown~items; z = "00"x
  do d = 1 to max(m, frames~items)
    if d > m then do; self~away(e, d, frames[d], 1); iterate; end
    f = shown[m - d + 1]; now = .array~of(f[1] || z || f[3])
    do v over f[2]; now~append(v[1] || z || v[3] || z || v[4] || z || v[2]); end
    if frames~hasIndex(d) then was = frames[d]; else was = .array~new
    if \was~hasIndex(1) then e~append(.array~of("F" d, now[1])); else if was[1] \== now[1] then e~append(.array~of("F" d, now[1]))
    do k = 2 to now~items
      if was~hasIndex(k) then if was[k] == now[k] then iterate
      e~append(.array~of("V" d k - 1, now[k]))
    end
    if was~items > now~items then self~away(e, d, was, now~items + 1)
    frames[d] = now
  end
  do while frames~items > m; frames~delete(frames~items); end
  do o over seen                                       /* id, text, "O" or "", ivars, keeps */
    id = o[1]; now = .directory~new
    now["T" id] = o[2]
    if o[3] \== "" then do
      now["O" id] = o[3]
      do k = 1 to o[4]~items; v = o[4][k]; now["I" id k] = v[1] || z || v[3] || z || v[4] || z || v[2]; end
      do k = 1 to o[5]~items; now["H" id k] = o[5][k][1] || z || o[5][k][2]; end
    end
    if objects~hasIndex(id) then was = objects[id]; else was = .directory~new
    do k over now~allIndexes
      if was~hasIndex(k) then if was[k] == now[k] then iterate
      e~append(.array~of(k, now[k]))
    end
    do k over was~allIndexes; if \now~hasIndex(k) then e~append(.array~of(k, .nil)); end
    if o[3] == "" then objects~remove(id); else objects[id] = now   /* dead: only its text remains */
  end
  self~put(n, line, counts, e)
::method put private
  expose journal marks
  use strict arg n, line, counts, e
  journal~append(e); marks[n] = line counts~toString("L", " ")
::method away private
  use strict arg e, d, was, from
  do k = from to was~items; if k = 1 then e~append(.array~of("F" d, .nil)); else e~append(.array~of("V" d k - 1, .nil)); end

/* a step as lines: what goes, then what comes */
::method lines class
  use strict arg n, mark, changes
  b = .array~of("STEP" n mark); put = .array~new; gone = .array~new
  do d over changes
    if d[d~last] == .nil | \d~hasIndex(2) & d~items = 1 then gone~append("D" d[1]); else put~append("P" d[1] || "00"x || .OcRecording~coded(d[d~last]))
  end
  b~appendAll(gone~sort); b~appendAll(put~sort)
  return b
/* an event as a line: its step is the one above, "N" the one below */
::method eventLine class
  use strict arg next, line, kind, where, old, new, by
  z = "00"x; k = "E"; if next then k = "N"
  if by == "PROGRAM" then by = ""
  return k line || z || kind || z || where || z || old || z || new || z || by
::method event                        /* its texts are coded already */
  expose events
  use strict arg step, line, kind, where, old, new, by
  z = "00"x
  if \var("events") then events = .array~new
  events~append(events~items + 1 || z || step || z || line || z || kind || z || where || z || old || z || new || z || by)
::method events
  expose events
  if \var("events") then events = .array~new
  return events
::method count
  return self~events~items
::method full
  return .false

/* the same, written out as text while the program runs: nothing is kept but
   the text, for a place with little memory. ~text is what freeze gives, less
   the remarks and the SHA-256 */
::class OcWriter public subclass OcRecorder
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method init
  expose out most events now
  use strict arg most = 6000000
  out = .mutableBuffer~new; events = 0; now = 0
  self~init:super
::method begin
  expose out
  use strict arg lines
  do x over lines; out~append(x, "0a"x); end
::method put private
  expose out now
  use strict arg n, line, counts, e
  now = n
  do x over .OcRecorder~lines(n, line counts~toString("L", " "), e); out~append(x, "0a"x); end
::method event
  expose out events now
  use strict arg step, line, kind, where, old, new, by
  events = events + 1; out~append(.OcRecorder~eventLine(step \= now, line, kind, where, old, new, by), "0a"x)
::method count
  expose events
  return events
::method full
  expose out most
  return out~length > most
::method text
  expose out
  return out~string

::class OcRecording public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::constant schema "OBJC_RECORDING/2"
::attribute final get
::attribute meta get
::method init
  expose journal marks final about meta
  use strict arg recorder, final, about = (.directory~new), meta = (.directory~new)
  journal = recorder~journal; marks = recorder~marks
/* source, mode, changes: what it was made from */
::method madeFrom
  expose about
  return about
::method steps
  expose journal
  return journal~items
::method lineAt
  expose marks
  use strict arg n
  return marks[n]~word(1)
::method events
  expose final
  r = .array~new(final["events"]~items); do x over final["events"]; r~append(self~class~split(x)); end
  return r
::method event
  expose final
  use strict arg i
  return self~class~split(final["events"][i])
::method eventsBefore
  expose marks
  use strict arg n
  return marks[n]~word(3)
::method at
  expose journal marks final
  use strict arg n
  if \n~datatype("W") then raise syntax 88.900 array("a step is a whole number")
  if n < 1 | n > journal~items then raise syntax 88.900 array("step" n "is not in this recording of" journal~items)
  journal~moveTo(n); m = marks[n]~makeArray(" ")
  r = .directory~new
  r["outcome"] = "STOPPED"; r["line"] = m[1]; r["what"] = "stopped before step" n; r["value"] = ""
  r["steps"] = n; r["mode"] = final["mode"]
  r["ledger"] = final["ledger"]~section(1, m[2]); r["output"] = final["output"]~left(m[4])
  r["log"] = final["log"]~section(1, m[5]); r["notes"] = final["notes"]~section(1, m[6])
  r["events"] = .array~new; r["trace"] = .array~new
  s = .array~new; z = "00"x
  do d = 1 while journal~hasIndex("F" d)
    parse value journal~at("F" d) with name (z) line
    vars = .array~new
    do k = 1 while journal~hasIndex("V" d k); vars~append(self~shown(journal~at("V" d k))); end
    s~insert(.array~of(name, vars, line), .nil)
  end
  r["state"] = s
  ids = .array~new; do k over journal~allIndexes; if k~left(2) == "O " then ids~append(k~word(2)); end
  objects = .array~new
  do id over ids~sortWith(.OcByNumber~new)
    parse value journal~at("O" id) with cls (z) line (z) count
    iv = .array~new; h = .array~new
    do k = 1 while journal~hasIndex("I" id k); iv~append(self~shown(journal~at("I" id k))); end
    do k = 1 while journal~hasIndex("H" id k); parse value journal~at("H" id k) with a (z) b; h~append(.array~of(a, b)); end
    objects~append(.array~of(id, cls, line, count, iv, h, journal~at("T" id)))
  end
  r["objects"] = objects
  return r
::method shown private
  expose journal
  use strict arg x
  parse var x name "00"x has "00"x type "00"x text
  return .array~of(name, self~filled(text), has = 1, type)
/* the ids in a text become what is said of those objects at that step */
::method filled private
  expose journal
  use strict arg x
  if x~pos("01"x) = 0 then return x
  r = .mutableBuffer~new
  do while x~pos("01"x) > 0
    parse var x before "01"x id "02"x x
    r~append(before)
    if id == "=" then r~append("01"x); else r~append(journal~at("T" id))
  end
  return r~append(x)~string

/* ---- kept in a file ---- */
::method freeze
  expose meta
  use strict arg more = .nil
  if more == .nil then more = meta
  t = self~text
  do k over more~allIndexes~sort
    if k~words \= 1 | self~coded(k) \== k then raise syntax 88.900 array("the name of a remark is one word:" k)
    t = t || "META" k self~coded(more[k]) || "0a"x
  end
  return t || "SHA256" self~class~digest(t) || "0a"x
/* all of it but the remarks and the SHA-256: what .OcWriter writes */
::method text
  expose journal marks final about
  b = self~class~beginning(about); ev = final["events"]; i = 1; z = "00"x
  do n = 0 to journal~items
    if n > 0 then b~appendAll(.OcRecorder~lines(n, marks[n], journal~changes(n)))
    do i = i to ev~items
      parse value ev[i] with . (z) step (z) line (z) kind (z) where (z) old (z) new (z) by
      if step > n then if marks~hasIndex(n + 1) then if i > self~before(n + 1) then leave
      b~append(.OcRecorder~eventLine(step \= n, line, kind, where, old, new, by))
    end
  end
  self~class~ending(b, final)
  return b~toString("L", "0a"x) || "0a"x
::method before private
  expose marks
  use strict arg n
  return marks[n]~word(3)
::method beginning class
  use strict arg about
  b = .array~of(self~schema, "ENGINE" .OcRecorder~module_version, "ASKED" about["mode"] about["until"] about["setUp"] about["calls"], "SOURCE" self~coded(about["source"]))
  do c over about["changes"]; b~append("CHANGE" self~fields(c)); end
  do c over about["faults"]; b~append("FAULT" self~fields(c)); end
  return b
/* an engine asked for the same as this was made from */
::method prepare
  expose about
  use strict arg e
  if about["setUp"] == "hook" then raise syntax 88.900 array("it was made with a hook or a dummy that cannot be written down")
  if about["until"] > 0 then e~stopAt = about["until"]
  e~keepCalls = about["calls"] = 1
  do c over about["changes"]; e~change(c[1], c[2], c[3], c[4]); end
  do c over about["faults"]; e~fault(c); end
/* the source run again gives the same file, to the byte */
::method confirm
  expose about meta
  use strict arg e                                      /* a new .OcEngine */
  e~keepJournal = .true; self~prepare(e)
  m = about["mode"]; if m == "auto" then m = ""
  return e~run(about["source"], m)["recording"]~text == self~text
/* the state a fault or a refusal left, which no step has */
::method ending class
  use strict arg b, final
  do x over final["log"]; b~append("LOG" self~coded(x)); end
  do x over final["notes"]; b~append("NOTE" self~fields(x)); end
  self~lastLines(b, final)
  b~append("MODE" final["mode"])
  do k over .array~of("outcome", "value", "line", "steps", "code", "name", "reason", "what", "output")
    if final~hasIndex(k) then b~append("END" k self~coded(final[k]))
  end
::method lastLines class private
  use strict arg b, final
  if \final~hasIndex("state") then return
  do f over final["state"]; b~append("LAST F" self~fields(.array~of(f[1], f[3]))); do v over f[2]; b~append("LAST V" self~fields(v)); end; end
  do o over final["objects"]
    b~append("LAST O" self~fields(.array~of(o[1], o[2], o[3], o[4], o[7])))
    do v over o[5]; b~append("LAST I" self~fields(v)); end
    do h over o[6]; b~append("LAST H" self~fields(h)); end
  end
::method fields class
  use strict arg x
  r = .mutableBuffer~new; do i = 1 to x~items; if i > 1 then r~append("00"x); r~append(self~coded(x[i])); end
  return r~string
/* a line stays a line, and the field mark stays ours */
::method coded
  forward to (self~class)
::method coded class
  use strict arg x
  x = x~string
  if x~verify("\" || "000a0d"x, "M") = 0 then return x
  return x~changeStr("\", "\\")~changeStr("00"x, "\0")~changeStr("0a"x, "\n")~changeStr("0d"x, "\r")
::method plain class
  use strict arg x
  if x~pos("\") = 0 then return x
  r = .mutableBuffer~new
  do while x~pos("\") > 0
    parse var x before "\" +1 c +1 x
    r~append(before)
    select case c
      when "\" then r~append("\"); when "0" then r~append("00"x); when "n" then r~append("0a"x); when "r" then r~append("0d"x)
      otherwise self~bad("\" || c "in a text")
    end
  end
  return r~append(x)~string
::method bad class
  use strict arg what
  raise syntax 88.900 array("not a whole recording:" what)
::method digest class
  use strict arg t
  out = .array~new
  signal on any name none
  address system "sha256sum" with input using (t) output using (out)
  if out~items > 0 then if out[1]~word(1)~length = 64 then return out[1]~word(1)
none:
  signal off any
  raise syntax 88.900 array("a recording is kept with its SHA-256, and sha256sum does not answer here")
::method split class
  use strict arg x
  r = .array~new
  do forever
    p = x~pos("00"x); if p = 0 then leave
    r~append(self~plain(x~left(p - 1))); x = x~substr(p + 1)
  end
  r~append(self~plain(x)); return r

/* text from .OcWriter or ~text, whose hash its reader has seen to */
::method read class
  use strict arg text
  return self~load(text || "SHA256 -", .true)
::method load class
  use strict arg text, unhashed = .false
  p = text~lastPos("0a"x || "SHA256 ")
  if p = 0 then self~bad("it has no SHA-256")
  body = text~left(p); if \unhashed then if text~substr(p + 1) \== "SHA256" self~digest(body) || "0a"x then self~bad("its SHA-256 is not that of its text")
  lines = body~makeArray("0a"x)
  if lines[1] \== self~schema then self~bad("the schema is" lines[1])
  f = .directory~new; about = .directory~new; about["changes"] = .array~new; about["faults"] = .array~new; meta = .directory~new
  do k over .array~of("log", "notes", "ledger", "events", "trace"); f[k] = .array~new; end
  rec = .OcRecorder~new; j = rec~journal; edit = .nil; n = 0; id = 0; z = "00"x
  do i = 2 to lines~items
    parse value lines[i] with k rest
    if edit \== .nil & k \== "P" & k \== "D" then do; j~append(edit); edit = .nil; end
    select case k
      when "P" then do
        if edit == .nil then self~bad("line" i "belongs to no step")
        parse var rest key "00"x value; edit~append(.array~of(key, self~plain(value)))
      end
      when "D" then do; if edit == .nil then self~bad("line" i "belongs to no step"); edit~append(.array~of(rest, .nil)); end
      when "STEP" then do
        n = n + 1; if rest~word(1) \== n | rest~words \= 7 then self~bad("step" n "is not in its place")
        rec~marks[n] = rest~subWord(2); edit = .array~new
      end
      when "E", "N" then do
        parse var rest line (z) kind (z) where (z) old (z) new (z) by
        if by == "" then by = "PROGRAM"
        id = id + 1; step = n; if k == "N" then step = n + 1
        f["events"]~append(id || z || step || z || line || z || kind || z || where || z || old || z || new || z || by)
        if kind == "WRITE" then f["ledger"]~append(.array~of(f["ledger"]~items + 1, step, line, self~plain(where), self~plain(old), self~plain(new), by))
      end
      when "FAULT" then about["faults"]~append(self~split(rest))
      when "NOTE" then f["notes"]~append(self~split(rest))
      when "LOG" then f["log"]~append(self~plain(rest))
      when "END" then do; parse var rest key value; f[key] = self~plain(value); end
      when "MODE" then f["mode"] = rest
      when "ASKED" then do; parse var rest m u s calls; if calls == "" then self~bad(lines[i]); about["mode"] = m; about["until"] = u; about["setUp"] = s; about["calls"] = calls; end
      when "SOURCE" then about["source"] = self~plain(rest)
      when "CHANGE" then about["changes"]~append(self~split(rest))
      when "META" then do; parse var rest key value; meta[key] = self~plain(value); end
      when "ENGINE" then about["engine"] = rest
      when "LAST" then self~lastState(f, rest)
      otherwise self~bad("line" i "begins with" k)
    end
  end
  if edit \== .nil then j~append(edit)
  do k over .array~of("outcome", "steps", "output", "mode"); if \f~hasIndex(k) then self~bad("no" k); end
  do k over .array~of("source", "mode", "engine"); if \about~hasIndex(k) then self~bad("no" k); end
  r = self~new(rec, f, about, meta); f["recording"] = r
  return r
::method lastState class private
  use strict arg f, rest
  parse var rest k x; x = self~split(x)
  if k == "F" then do; if \f~hasIndex("state") then f["state"] = .array~new; f["state"]~append(.array~of(x[1], .array~new, x[2])); end
  if k == "O" then do; if \f~hasIndex("objects") then f["objects"] = .array~new; f["objects"]~append(.array~of(x[1], x[2], x[3], x[4], .array~new, .array~new, x[5])); end
  if k == "V" then f["state"]~lastItem[2]~append(.array~of(x[1], x[2], x[3] = 1, x[4]))
  if k == "I" then f["objects"]~lastItem[5]~append(.array~of(x[1], x[2], x[3] = 1, x[4]))
  if k == "H" then f["objects"]~lastItem[6]~append(x)

::class OcByNumber mixinclass Comparator
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method compare
  use strict arg a, b
  return (a - b)~sign
/* OcEngine.cls -- runs Objective-C, and says what it did behind your back.
 *  Architecture: Tom Dyer (Rexxmas: undefined behaviour is refused in words a
 *    person can read).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  .OcEngine~new~run(source [, "arc" | "mrc"]) -> Directory
 *    outcome  RETURN (value), REFUSE (code, line, what) or EXCEPTION (name,
 *             reason: thrown and never caught)
 *    output   what printf wrote;  log: what NSLog wrote, one item a line
 *    notes    arrays of code, line, what: legal, silent, and seldom meant
 *    steps    statements carried out; the same every time
 *
 *  Before run, for tests of a program:
 *    dummy(name, value, ..)  answers for a C function or "-[Class sel]",
 *                            in turn, the last one for ever
 *    dummyThrows(name, exception, reason)
 *    failAlloc = n           the n-th alloc answers nil
 *    throwAt = n             an exception out of nowhere at step n
 *    stopAt = n              outcome STOPPED before step n, with "state"
 *                            and "objects"
 *    change(n, function, variable, text)
 *                            before step n the variable gets the value: 5,
 *                            2.5, YES, nil, @"text" or "text"
 *    keepTrace = .true       "trace": the state before every step, in one
 *                            run; "events": every read, write, retain, ..
 *    keepJournal = .true     "recording": the same for any number of steps,
 *                            as changes; see OcRecord.cls
 *    keepLedger = .true      ledger: every write; and each object's counts
 *    hook = object           told before(kind, line, what) of each statement,
 *                            message and write; .false answered stops the run
 *
 *  Nothing is compiled and nothing outside the program is touched: no files,
 *  no clock, no network. ARC is assumed unless the source sends retain,
 *  release or autorelease itself.
 */

::class OcEngine public subclass OcMore
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute stepLimit
::attribute depthLimit
::attribute arc get
::attribute failAlloc
::attribute throwAt
::attribute stopAt
::attribute keepLedger
::attribute ledger get
::attribute hook
::attribute keepTrace
::attribute traceLimit
::attribute keepJournal
::attribute writer          /* an .OcWriter: the journal goes there as text */
::attribute keepCalls       /* events of kind CALL: what may answer nil or throw */
::attribute byId            /* objects in texts as ids, for the journal */
::attribute steps get
::attribute line get

::method init
  expose stepLimit depthLimit failAlloc throwAt stopAt keepLedger hook keepTrace traceLimit asked keepJournal byId touched fluid wordsOf
  self~writer = .nil; self~keepCalls = .false
  keepJournal = .false; byId = .false; touched = .identityTable~new; fluid = .identityTable~new; wordsOf = .directory~new
  keepTrace = .false; traceLimit = 20000; asked = .array~new
  stepLimit = 1000000; depthLimit = 2000
  failAlloc = 0; throwAt = 0; stopAt = 0; keepLedger = .false; hook = .nil

::method run
  expose hook writes asThrow keepJournal recorder touched fluid uncatchable ledger trace events keepLedger keepTrace passed out log notes noted steps depth line thrown parse classes functions enums structs globals frames temps pools arc live nextId statics numbers
  use strict arg source, mode = ""
  out = .mutableBuffer~new; log = .array~new; notes = .array~new; noted = .set~new
  if keepJournal | self~writer \== .nil then do; keepJournal = .true; keepTrace = .false; end; asThrow = self~throwAt; steps = 0; depth = 0; line = 0; thrown = .nil; nextId = 0; uncatchable = .false; writes = 0; ledger = .array~new; trace = .array~new; events = .array~new; if keepTrace | keepJournal then keepLedger = .true; self~openFaults; recorder = .OcRecorder~new; if self~writer \== .nil then do; keepJournal = .true; recorder = self~writer; end; touched~empty; fluid~empty; numbers = .directory~new
  classes = .directory~new; globals = .directory~new; frames = .array~new; temps = .array~new; pools = .array~new
  live = .identityTable~new; passed = .identityTable~new; statics = .identityTable~new
  r = .directory~new
  r["outcome"] = "RETURN"; r["value"] = 0
  about = .directory~new; about["source"] = source; about["mode"] = mode; about["until"] = self~stopAt; about["changes"] = self~changes; about["calls"] = self~keepCalls + 0
  if mode == "" then about["mode"] = "auto"
  about["faults"] = self~faultsAsked; about["setUp"] = "plain"; if about["faults"]~items > 0 then about["setUp"] = "faults"
  if hook \== .nil | self~unwritable then about["setUp"] = "hook"
  if self~writer \== .nil then recorder~begin(.OcRecording~beginning(about))
  signal on syntax name stopped
  parse = .OcParse~new(.OcLex~scan(source))
  functions = parse~functions; enums = parse~enums; structs = parse~structs
  arc = parse~arc
  if mode == "arc" then arc = .true
  if mode == "mrc" then arc = .false
  self~openMore
  self~build
  if \functions~hasIndex("main") then .OcRefusal~at("NO_MAIN", 1, "there is no main")
  f = .OcFrame~new("main", .nil, .nil); frames~append(f)
  do g over parse~globals; self~declare(g, globals); end
  do c over classes~allItems; if c~cmeth~hasIndex("load") then self~callMethod(.OcV~new("#", c), c, c~cmeth["load"], .array~new); end
  args = .array~new
  if functions["main"]~params~items > 0 then args = .array~of(.OcV~new("int", 0), .OcV~new("^cstr", .nil))
  v = self~callFunction(functions["main"], args)
  r["value"] = v~v
  self~closeMore
  self~leftBehind
finish:
  r["ledger"] = ledger; r["trace"] = trace; r["events"] = events; r["output"] = out~string; r["log"] = log; r["notes"] = notes; r["steps"] = steps
  r["mode"] = "mrc"; if arc == .true then r["mode"] = "arc"
  if self~writer \== .nil then do; b = .array~new; .OcRecording~ending(b, r); recorder~begin(b); end
  else if keepJournal then do; r["events"] = recorder~events; r["recording"] = .OcRecording~new(recorder, r, about); end
  return r
stopped:
  c = condition("O"); m = ""
  if c~additional~isA(.array) then if c~additional~items > 0 then if c~additional[1]~isA(.string) then m = c~additional[1]
  if thrown \== .nil then do
    r["outcome"] = "EXCEPTION"; r["line"] = thrown[2]
    r["name"] = self~plain(thrown[1]); r["reason"] = r["name"]
    if thrown[1]~isA(.OcObject) then if self~kindOf(thrown[1], "NSException") then do
      r["name"] = self~text(thrown[1]~data["name"]); r["reason"] = self~text(thrown[1]~data["reason"])
    end
    r["what"] = r["name"] || ":" r["reason"]
  end
  else if m == "OCSTOP" then do
    r["outcome"] = "STOPPED"; r["line"] = line; r["what"] = "stopped before step" steps
    if steps \= self~stopAt then do; r["code"] = "RECORDING_FULL"; r["what"] = r["what"] || ": the recording is as long as was asked for"; end
  end
  else if m~left(8) == "OCREFUSE" then do
    parse var m . "1f"x code "1f"x l "1f"x w
    r["outcome"] = "REFUSE"; r["code"] = code; r["line"] = l; r["what"] = w
  end
  else do
    r["outcome"] = "REFUSE"; r["line"] = line
    r["code"] = "INTERNAL"; r["what"] = c~message "(line" c~position "of" c~program~changeStr("\", "/")~makeArray("/")~lastItem || ")"
    if m == "OCRANGE" then do; r["code"] = "FLOAT_RANGE"; r["what"] = "a double too large or too small for this interpreter"; end
    if c~code~string~left(1) == "5" then do; r["code"] = "MEMORY"; r["what"] = "no memory is left for this interpreter"; end
    if c~code~left(2) == "11" | c~code = 5.1 then do; r["code"] = "STACK_DEPTH"; r["what"] = "calls too deep for this interpreter"; end
  end
  r["value"] = ""; r["state"] = self~state; r["objects"] = self~objectState
  signal finish

::method asThrow private
  expose asThrow
  return asThrow
::method changes private
  expose asked
  return asked
/* an object that may look different from here on */
::method markTouched private
  expose keepJournal touched
  use strict arg o
  if keepJournal then if o~isA(.OcObject) then touched[o] = 1
/* what the journal is told before a step */
::method journalled private
  expose recorder steps line touched fluid writes out log notes
  self~byId = .true
  shown = self~state; seen = .array~new
  do o over fluid~allIndexes; touched[o] = 1; end
  do o over touched~allIndexes~sortWith(.OcById~new); seen~append(self~forJournal(o)); end
  self~byId = .false; touched~empty
  recorder~step(steps, line, shown, seen, .array~of(writes, recorder~count, out~length, log~items, notes~items))
::method forJournal private
  expose live
  use strict arg o
  self~byId = .false; t = self~sayValue("@", o); self~byId = .true
  if \live~hasIndex(o) | o~cls~name == "NSAutoreleasePool" then return .array~of(o~id, t, "")
  h = .array~new; do e over self~edges(o); h~append(.array~of(e[1]~id, e[2])); end
  return .array~of(o~id, t, o~cls~name || "00"x || o~line || "00"x || o~rc, self~ivarsShown(o), h)
::method ivarsShown private
  use strict arg o
  iv = .array~new; c = o~cls
  do while c \== .nil
    do v over c~ivars; iv~append(self~shownCell(v[1], o~ivars[v[1]])); end
    c = c~up
  end
  return iv

::method refuse
  expose line
  use strict arg code, what, at = (line)
  .OcRefusal~at(code, at, what)

/* legal, silent, and seldom meant: told once for each place */
::method note
  expose notes noted line
  use strict arg code, what, at = (line)
  if noted~hasIndex(code at) then return
  noted~put(code at)
  notes~append(.array~of(code, at, what))

/* ---- classes ---- */
::method build private
  expose parse classes arc
  do n over .OcParse~foundation~makeArray(" "); self~builtin(n); end
  todo = parse~classes~allIndexes
  do n over todo; self~make(n); end

::method builtin private
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  top = .nil
  if n \== "NSObject" & n \== "NSProxy" then do
    up = "NSObject"
    if n~left(9) == "NSMutable" then up = "NS" || n~substr(10)
    top = self~builtin(up)
  end
  c = .OcClass~new(n, top, .true); classes[n] = c
  if n \== "NSObject" & wordpos(n, "NSString NSMutableString NSNumber NSArray NSMutableArray NSDictionary NSMutableDictionary NSSet NSMutableSet NSNull NSException NSError") > 0 then c~protocols~put("NSCopying")
  if n == "NSObject" then c~protocols~put("NSObject")
  return c

::method make private
  expose parse classes arc
  use strict arg n
  d = parse~classes[n]
  if d == .nil then self~refuse("UNKNOWN_TYPE", "the class" n "is not known here")
  if classes~hasIndex(n) then do
    c = classes[n]
    if \c~builtin then return c
    if d~declared then self~refuse("PARSE", "a class named" n "exists already", d~line)
  end
  else do
    if \d~declared & \d~implemented then return .nil
    if \d~implemented then do; self~note("NOT_IMPLEMENTED", "the class" n "has no @implementation", d~line); end
    top = self~make2(d~superName)
    if top~builtin then if wordpos(top~name, "NSObject NSException NSError") = 0 then self~refuse("UNSUPPORTED", "a class of one's own under" top~name, d~line)
    c = .OcClass~new(n, top, .false); classes[n] = c
  end
  do p over d~protocols; c~protocols~put(p); end
  do v over d~ivars
    c~ivars~append(.array~of(v[1], v[2], v[3], self~objectType(v[2]) & arc & \v[3]~hasIndex("__weak") & \v[3]~hasIndex("__unsafe_unretained"), v[3]~hasIndex("__weak")))
  end
  do s over d~imeth~allIndexes; c~imeth[s] = d~imeth[s]; d~imeth[s]~cls = c; end
  do s over d~cmeth~allIndexes; c~cmeth[s] = d~cmeth[s]; d~cmeth[s]~cls = c; end
  do q over d~props; self~property(c, d, q); end
  do s over d~promised~allIndexes
    m = d~promised[s]
    if d~implemented then if \self~finds(c, m~name, s~left(1) == "+") then self~note("NOT_IMPLEMENTED", s~left(1) || "[" || n m~name || "] is declared and not written", m~line)
  end
  if d~implemented then do pn over c~protocols
    if \parse~protocols~hasIndex(pn) then iterate
    do s over parse~protocols[pn][1]
      if \self~finds(c, s, .false) & \self~finds(c, s, .true) then self~note("PROTOCOL_GAP", n "says it follows" pn "and has no" s, d~line)
    end
  end
  return c

::method make2 private
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  c = self~make(n)
  if c == .nil then self~refuse("UNKNOWN_TYPE", "the class" n "is not known here")
  return c

::method finds private
  use strict arg c, sel, ofClass
  do while c \== .nil
    if ofClass then do; if c~cmeth~hasIndex(sel) then return .true; end
    else if c~imeth~hasIndex(sel) then return .true
    if c~builtin then if self~native(c~name, sel, ofClass) then return .true
    c = c~up
  end
  return .false

/* the accessors a property asks for, where the author wrote none */
::method property private
  expose arc
  use strict arg c, d, q
  n = q["name"]; a = q["attrs"]
  if a~hasIndex("class") then return                     /* its accessors are the author's */
  object = self~objectType(q["type"])
  g = n; if a~hasIndex("getter") then g = a["getter"]
  s = "set" || n~left(1)~upper || n~substr(2) || ":"; if a~hasIndex("setter") then s = a["setter"]
  rule = "assign"
  if object then do
    if arc then rule = "strong"
    do r over .array~of("strong", "retain", "copy", "weak", "assign", "unsafe_unretained"); if a~hasIndex(r) then rule = r; end
    if rule == "retain" then rule = "strong"
    if rule == "unsafe_unretained" then rule = "assign"
    if rule == "assign" & q["type"]~left(1) \== "#" & arc then self~note("UNSAFE_PROPERTY", "the property" n "keeps an object without owning it and is not cleared when the object goes: weak would be", q["line"])
    if rule == "strong" & q["type"] == "@NSString" & \a~hasIndex("readonly") then self~note("STRING_NOT_COPIED", "the property" n "is an NSString held strong: a mutable string put in it can change later; copy is the usual form", q["line"])
    if rule == "copy" & q["type"]~left(10) == "@NSMutable" then self~note("COPY_OF_MUTABLE", "the property" n "copies, and a copy is not mutable: changing it will fail", q["line"])
  end
  p = .directory~new
  p["name"] = n; p["type"] = q["type"]; p["getter"] = g; p["setter"] = s; p["rule"] = rule; p["readonly"] = a~hasIndex("readonly"); p["atomic"] = \a~hasIndex("nonatomic")
  c~props[n] = p
  if d~dynamic~hasIndex(n) | \d~implemented then return
  hasG = c~imeth~hasIndex(g); hasS = c~imeth~hasIndex(s)
  iv = "_" || n; if d~synth~hasIndex(n) then iv = d~synth[n]
  p["ivar"] = iv
  if hasG & (hasS | p["readonly"]) & \d~synth~hasIndex(n) then return
  there = .false
  do v over c~ivars; if v[1] == iv then there = .true; end
  if \there then c~ivars~append(.array~of(iv, q["type"], .set~new, object & (rule == "strong" | rule == "copy") & arc, rule == "weak"))
  if \hasG then do; m = .OcDef~new(g, "getter", q["type"], .array~new, .nil, q["line"]); m~cls = c; m~prop = p; c~imeth[g] = m; end
  if \hasS & \p["readonly"] then do; m = .OcDef~new(s, "setter", "void", .array~of(.array~of(q["type"], n, .set~new)), .nil, q["line"]); m~cls = c; m~prop = p; c~imeth[s] = m; end

::method classNamed
  expose classes
  use strict arg n
  return classes[n]

::method objectType
  use strict arg t
  return "@?"~pos(t~left(1)) > 0

/* ---- objects and who keeps them ---- */
::method create
  expose live nextId line
  use strict arg cls
  if cls~isA(.string) then cls = self~classNamed(cls)
  nextId = nextId + 1
  o = .OcObject~new(cls, line, nextId)
  live[o] = 1; self~markTouched(o); self~event("ALLOC", self~called(o), "", 1)
  c = cls
  do while c \== .nil
    do v over c~ivars
      x = .OcCell~new(v[2], v[1]); x~owned = v[4]; x~weak = v[5]; self~zero(x); x~home = o; if self~keepJournal then if "{^"~pos(v[2]~left(1)) > 0 then self~flows(o)
      o~ivars[v[1]] = x
    end
    c = c~up
  end
  return o

/* its text hangs on places that others write */
::method flows private
  expose fluid
  use strict arg o
  fluid[o] = 1

/* created here for someone else: gone with the statement or the pool,
   unless kept */
::method fresh
  use strict arg o
  self~later(o)
  return o

::method later
  expose arc temps pools
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if arc then temps~append(o)
  else do
    if pools~items = 0 then do; self~note("NO_POOL", "autoreleased with no @autoreleasepool round it: it is never freed"); return; end
    pools~lastItem~append(o)
  end

::method keep
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if o~dying & \o~dead then return
  if o~dead then self~refuse("USE_AFTER_FREE", "retain sent to" self~article(o~cls~name) "that is already gone")
  o~rc = o~rc + 1
  self~counted(o, "kept")

::method drop
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if o~dying & \o~dead then return
  if o~dead then self~refuse("OVER_RELEASE", "release sent to" self~article(o~cls~name) "made on line" o~line "that is already gone: one release too many")
  o~rc = o~rc - 1
  self~counted(o, "let go")
  if o~rc = 0 then self~destroy(o)

::method counted private
  expose keepLedger steps line
  use strict arg o, what
  self~markTouched(o)
  if self~keepTrace | self~keepJournal then do; k = "RETAIN"; was = o~rc - 1; if what == "let go" then do; k = "RELEASE"; was = o~rc + 1; end; self~event(k, self~called(o), was, o~rc); end
  if o~counts == .nil then o~counts = .array~new
  if keepLedger | o~counts~items < 40 then o~counts~append(.array~of(steps, line, what, o~rc))

::method destroy private
  expose live arc
  use strict arg o
  if arc then self~clearWeak(o)
  o~dying = .true
  if o~watchers \== .nil then if o~watchers~items > 0 then self~note("OBSERVED_TO_THE_END", self~article(o~cls~name) "made on line" o~line "is freed while" o~watchers~items "observer(s) still watch it: older systems throw here")
  if arc then do
    c = o~cls
    do while c \== .nil
      if c~imeth~hasIndex("dealloc") then self~callMethod(.OcV~new("@", o), c, c~imeth["dealloc"], .array~new)
      c = c~up
    end
    self~finish(o)
  end
  else do
    m = .nil; c = o~cls
    do while c \== .nil; if c~imeth~hasIndex("dealloc") then do; m = c~imeth["dealloc"]; leave; end; c = c~up; end
    if m == .nil then self~finish(o)
    else do
      self~callMethod(.OcV~new("@", o), c, m, .array~new)
      if \o~dead then do; self~note("NO_SUPER_DEALLOC", "-[" || c~name "dealloc] does not end with [super dealloc]: the memory is never given back", m~line); self~finish(o); end
    end
  end

::method clearWeak private
  use strict arg o
  do c over o~weakCells; if c~v == o then do; c~v = .nil; self~markTouched(c~home); end; end
  o~weakCells = .array~new

/* the object's own holdings let go */
::method finish
  expose live arc fluid
  use strict arg o
  if o~dead then return
  fluid~remove(o); self~markTouched(o)
  o~dead = .true; live~remove(o); self~event("FREE", self~called(o))
  if arc then do
    c = o~cls
    do while c \== .nil
      do v over c~ivars; self~letGo(o~ivars[v[1]]); end
      c = c~up
    end
  end
  do x over self~parts(o); self~drop(x); end
  if o~tied \== .nil then do x over o~tied~allItems; if x[2] then self~drop(x[1]); end

/* what the data of a Foundation object or a block keeps */
::method parts
  use strict arg o
  r = .array~new; d = o~data
  select
    when d~isA(.OcBlock) then do
      do c over d~cells~allItems
        if c~shared then do; c~holds = c~holds - 1; if c~holds = 0 then self~letGo(c); end
        else if c~owned then if c~v \== .nil then r~append(c~v)
      end
    end
    when d~isA(.array) & o~cls~name \== "NSAutoreleasePool" then do x over d; r~append(x); end
    when d~isA(.OcTable) then do; do x over d~keys; r~append(x); end; do x over d~values; r~append(x); end; end
    when d~isA(.directory) then do x over d~allItems; if x~isA(.OcObject) then r~append(x); end
    otherwise nop
  end
  return r

::method letGo private
  use strict arg c
  if \c~alive then return
  c~alive = .false
  if c~v~isA(.OcStruct) then do x over c~v~cells~allItems; self~letGo(x); end
  if c~owned & c~v~isA(.OcObject) then do; o = c~v; self~drop(o); end

/* ---- places ---- */
::method zero
  use strict arg c
  c~set = .true; k = c~t~left(1)
  select
    when k == "{" then c~v = self~newStruct(c~t, .true)
    when k == "[" then c~v = self~newArray(c~t, c~name, .true)
    when "@?#:^!MP"~pos(k) > 0 | c~t == "cstr" then c~v = .nil
    otherwise c~v = 0
  end

::method newStruct
  expose structs arc
  use strict arg t, zeroed = .false
  n = t~substr(2, t~length - 2); s = .OcStruct~new(n)
  do f over structs[n]
    c = .OcCell~new(f[1], f[2]); c~owned = arc & self~objectType(f[1])
    if zeroed | c~owned then self~zero(c)
    else if "{["~pos(f[1]~left(1)) > 0 then do; c~v = self~blank(f[1], f[2]); c~set = .true; end
    s~add(c)
  end
  return s

::method newArray private
  expose arc
  use strict arg t, name, zeroed = .false
  parse var t "[" n "]" of
  a = .array~new
  do i = 1 to n
    c = .OcCell~new(of, name || "[" || (i - 1) || "]"); c~owned = arc & self~objectType(of)
    if zeroed | c~owned then self~zero(c)
    else if "{["~pos(of~left(1)) > 0 then do; c~v = self~blank(of, name); c~set = .true; end
    a~append(c)
  end
  return a

::method blank private
  use strict arg t, name
  if t~left(1) == "{" then return self~newStruct(t)
  return self~newArray(t, name)

::method load
  use strict arg c
  if \c~alive then self~refuse("DANGLING", "a pointer to" c~name || ", which is gone: its block has ended")
  if \c~set then self~refuse("UNINITIALIZED", c~name "is read before it is given a value")
  self~touch(c, .false)
  if self~keepTrace | self~keepJournal then do
    w = c~name; if c~home \== .nil then w = c~home~cls~name || "(line" c~home~line || ")." || c~name
    x = self~say(c); self~event("READ", w, x, x)
  end
  if c~t~left(1) == "[" then return .OcV~new("^" || c~t~substr(c~t~pos("]") + 1), .OcPtr~new(c~v, 1))
  return .OcV~new(c~t, c~v)

::method store
  expose arc
  use strict arg c, x
  if \c~alive then self~refuse("DANGLING", "a pointer to" c~name || ", which is gone: its block has ended")
  v = self~convert(x, c~t)
  self~touch(c, .true); self~wrote(c, v); self~markTouched(c~home)
  if c~t~left(1) == "{" then do
    v = self~copyStruct(v); old = c~v; c~v = v; c~set = .true
    if old~isA(.OcStruct) then do e over old~cells~allItems; self~letGo(e); end
    return
  end
  if v~isA(.array) then do                              /* an array inside a struct */
    do i = 1 to v~items; if v[i]~set then self~store(c~v[i], .OcV~new(v[i]~t, v[i]~v)); end
    return
  end
  old = c~v
  if c~owned & v~isA(.OcObject) then self~keep(v)
  if c~weak & v~isA(.OcObject) then do
    if v~dying then v = .nil
    else do; self~living(v); v~weakCells~append(c); end
  end
  c~v = v; c~set = .true
  if c~owned & old~isA(.OcObject) then self~drop(old)

::method copyStruct private
  use strict arg s
  n = self~newStruct("{" || s~name || "}")
  do f over s~order
    c = s~cells[f]
    if c~set then self~store(n~cells[f], .OcV~new(c~t, c~v))
  end
  return n

::method living
  use strict arg o
  if o~isA(.OcObject) then if o~dead then self~refuse("USE_AFTER_FREE", self~article(o~cls~name) "made on line" o~line "is used after it was freed")

/* ---- types ---- */
::method whole
  use strict arg t
  return .OcInt~range(t) \== .nil

::method number
  use strict arg t
  return self~whole(t) | t == "double" | t == "float"

/* a whole number brought into a type: C keeps the low bits */
::method wrap
  use strict arg v, t
  r = .OcInt~range(t)
  if v >= r[1] & v <= r[2] then return v
  size = r[2] - r[1] + 1
  v = (v - r[1]) // size
  if v < 0 then v = v + size
  return v + r[1]

::method convert
  use strict arg x, t
  f = x~t; v = x~v
  if f == t then return v
  k = t~left(1)
  if self~number(t) then do
    if v == .nil then return 0
    if \self~number(f) then do
      if t == "bool" then return 1          /* a pointer that is not nil is true */
      self~refuse("TYPE", self~words(f) "is used as" self~words(t))
    end
    if t == "bool" then do
      if self~whole(f) & v \= 0 & v // 256 = 0 then self~note("BOOL_NARROWED", "BOOL is made from" v || ": where BOOL is a char, as on older Apple systems, only the low byte stays, and that is NO")
      return v \= 0
    end
    if t == "double" then do; if self~whole(f) & abs(v) > 9007199254740992 then return .OcFloat~round(v); return v; end
    if t == "float" then return .OcFloat~round(v, 24)
    if self~whole(f) then return self~wrap(v, t)
    v = v % 1; r = .OcInt~range(t)
    if v < r[1] | v > r[2] then self~refuse("UB_CONVERSION", "the double" .OcFloat~shortest(x~v) "does not fit" self~words(t) || ", and C does not say what happens")
    return v
  end
  if "@?#"~pos(k) > 0 then do
    if v == .nil then return .nil
    if v~isA(.OcObject) | v~isA(.OcClass) then return v
    if self~number(f) then if v = 0 then return .nil
    self~refuse("TYPE", self~words(f) "is used as an object" || ": @(..) would box it")
  end
  if k == "{" then self~refuse("TYPE", self~words(f) "is used as" self~words(t))
  if k == "!" then do
    if v == .nil then return .nil
    if v~isA(.OcFn) then return v
    if self~number(f) then if v = 0 then return .nil
    self~refuse("TYPE", self~words(f) "is used as a pointer to a function")
  end
  if t == ":" then do; if v == .nil | f == ":" then return v; self~refuse("TYPE", self~words(f) "is used as a selector"); end
  if t == "cstr" | k == "^" then do
    if v == .nil then return .nil
    if self~number(f) then if v = 0 then return .nil
    if t == "cstr" then if f == "^char" | f == "^uchar" | f == "^void" then return v
    if v~isA(.OcFn) then self~refuse("TYPE", "a pointer to a function is used as" self~words(t))
    if t == "^void" | f == "^void" then return v
    if f == "cstr" & t == "^char" then do; if v~isA(.string) then return self~asPointer(v); return v; end
    if f~left(1) == "^" then self~refuse("UNSUPPORTED", "memory of" self~words(f~substr(2)) "looked at as" self~words(t~substr(2)) || ": the bytes of a variable are not modelled")
    self~refuse("TYPE", self~words(f) "is used as" self~words(t))
  end
  if t == "void" then return .nil
  self~refuse("TYPE", self~words(f) "is used as" self~words(t))

::method words
  use strict arg t
  k = t~left(1)
  select
    when t == "@" then return "an object"
    when k == "@" then return self~article(t~substr(2))
    when k == "?" then return "a block"
    when k == "#" then return "a class"
    when t == ":" then return "a selector"
    when k == "!" then return "a pointer to a function"
    when t == "M" then return "a Method"
    when t == "cstr" then return "a C string"
    when k == "^" then return "a pointer"
    when k == "{" then return "a struct" t~substr(2, t~length - 2)
    when k == "[" then return "a C array"
    when t == "void" then return "nothing (void)"
    when t == "bool" then return "a BOOL"
    when k == "u" then return "an unsigned" t~substr(2)
    otherwise return self~article(t)
  end

::method article
  use strict arg w
  if "aeioAEIO"~pos(w~left(1)) > 0 | w~left(2) == "NS" then return "an" w
  return "a" w

::method truth
  use strict arg x
  if x~v == .nil then return .false
  if self~number(x~t) then return x~v \= 0
  if x~t == "void" then self~refuse("TYPE", "a condition with no value")
  return .true

/* ---- calls ---- */
::method callFunction
  expose frames depth depthLimit
  use strict arg f, args
  if self~hasDummy(f~name) then return self~playDummy(f~name, f~ret)
  if self~callsWatched then do; x = self~watched(f~name, f~ret, args, ""); if x \== .nil then return x; end
  if args~items \= f~params~items then self~refuse("ARGUMENTS", f~name "takes" f~params~items "argument(s) and is given" args~items)
  return self~enter(f, .nil, .nil, args)

::method callMethod
  expose frames line
  use strict arg r, c, m, args, sel = (m~name)
  if m~kind == "native" then return self~callNative(m~cls, m~name, r, args, m~prop)
  if m~kind == "imp" then do
    a = .array~of(r, .OcV~new(":", sel)); a~appendAll(args)
    return self~callFn(m~body, a)
  end
  if m~kind == "getter" then do
    x = r~v~ivars[m~prop["ivar"]]
    if x == .nil then self~refuse("INTERNAL", "no ivar" m~prop["ivar"])
    self~quiet(m~prop["atomic"]); v = self~load(x); self~quiet(.false)
    if v~v~isA(.OcObject) then self~heldBriefly(v~v)
    return v
  end
  if m~kind == "setter" then do; self~quiet(m~prop["atomic"]); self~setProperty(r~v, m~prop, args[1]); self~quiet(.false); return .OcV~new("void", .nil); end
  if m~body == .nil then self~refuse("NOT_IMPLEMENTED", m~name "has no body")
  if m~cls~isA(.OcClass) then c = m~cls
  return self~enter(m, r, c, args, sel)

/* ARC keeps what a strong property answers until the statement is done */
::method heldBriefly private
  expose arc temps
  use strict arg o
  if \arc then return
  if o~rc < 0 | o~dying | o~dead then return
  o~rc = o~rc + 1; temps~append(o); self~markTouched(o)

::method setProperty private
  expose arc
  use strict arg o, p, x
  c = o~ivars[p["ivar"]]
  v = self~convert(x, c~t)
  if v == .nil then nop
  else if p["rule"] == "copy" then do
    v = self~copyOf(v)
    if arc then self~store(c, .OcV~new(c~t, v))
    else do; old = c~v; c~v = v; self~markTouched(o); self~drop(old); end
    return
  end
  if arc | \self~objectType(c~t) | p["rule"] == "assign" | p["rule"] == "weak" then do; self~store(c, .OcV~new(c~t, v)); return; end
  self~keep(v); old = c~v; c~v = v; self~markTouched(o); self~drop(old)

/* a copy its receiver owns: ARC has it in the statement's keeping as well */
::method copyOf
  use strict arg o
  r = self~send(.OcV~new("@", o), "copy", .array~new)
  return r~v

::method enter private
  expose frames depth depthLimit arc line temps
  use strict arg f, r, c, args, sel = (f~name)
  depth = depth + 1
  if depth > depthLimit then self~refuse("STACK_DEPTH", "more than" depthLimit "calls deep, where this interpreter stops")
  fr = .OcFrame~new(f~name, r, c); fr~ret = f~ret; fr~sel = sel; from = line; fr~calledAt = line
  frames~append(fr)
  s = fr~open
  if r \== .nil then do
    x = .OcCell~new("@", "self"); x~owned = arc; s~add(x); self~store(x, r)
  end
  i = 0
  do p over f~params
    i = i + 1
    x = .OcCell~new(p[1], p[2]); x~owned = arc & self~objectType(p[1])
    s~add(x); self~store(x, args[i])
  end
  how = self~exec(f~body)
  v = .OcV~new("void", .nil)
  if how == "R" then v = fr~value
  else if f~ret \== "void" & f~name \== "main" then do; fr~missing = .true; end
  if f~name == "main" & how \== "R" then v = .OcV~new("int", 0)
  self~closeTo(fr, 0)
  frames~delete(frames~items); depth = depth - 1; line = from
  if fr~missing then self~refuse("NO_RETURN", "the end of" f~name "is reached without a return, and it owes" self~words(f~ret))
  if arc & v~v~isA(.OcObject) then if v~v~rc >= 0 & \v~v~dying then temps~append(v~v)
  return v

::method callBlock
  expose frames depth depthLimit arc line temps
  use strict arg b, args
  if b == .nil then self~refuse("NIL_BLOCK", "a block that is nil is called: the program would crash here. Sending a message to nil is harmless, calling a nil block is not")
  self~living(b)
  if \b~data~isA(.OcBlock) then self~refuse("TYPE", self~article(b~cls~name) "is called as a block")
  k = b~data; n = k~node
  if args~items \= n~b~items then self~refuse("ARGUMENTS", "a block that takes" n~b~items "argument(s) is given" args~items)
  depth = depth + 1
  if depth > depthLimit then self~refuse("STACK_DEPTH", "more than" depthLimit "calls deep, where this interpreter stops")
  from = line
  me = .nil; if k~cells~hasIndex("self") then me = .OcV~new("@", k~cells["self"]~v)
  fr = .OcFrame~new("a block", me, k~defCls); fr~ret = n~a; fr~block = .true; fr~calledAt = from
  frames~append(fr)
  s = fr~open; self~holdIn(s, b); s~names = k~cells~copy
  s = fr~open
  i = 0
  do p over n~b
    i = i + 1
    x = .OcCell~new(p[1], p[2]); x~owned = arc & self~objectType(p[1])
    s~add(x); self~store(x, args[i])
  end
  how = self~exec(n~c)
  v = .OcV~new("void", .nil); if how == "R" then v = fr~value
  self~closeTo(fr, 0)
  frames~delete(frames~items); depth = depth - 1; line = from
  if arc & v~v~isA(.OcObject) then if v~v~rc >= 0 & \v~v~dying then temps~append(v~v)
  return v

/* kept while a scope lasts, however it ends */
::method holdIn private
  use strict arg s, o
  x = .OcCell~new("@", "self"); x~owned = .true; s~order~append(x)
  self~keep(o); x~v = o; x~set = .true

/* scopes ended, the last first, their variables let go in reverse */
::method closeTo private
  use strict arg fr, n
  do while fr~scopes~items > n
    s = fr~scopes~lastItem
    do i = s~order~items to 1 by -1
      c = s~order[i]
      if c~shared then do; c~holds = c~holds - 1; if c~holds > 0 then iterate; end
      if c~v~isA(.array) then do x over c~v; self~letGo(x); end
      self~letGo(c)
    end
    fr~scopes~delete(fr~scopes~items)
  end

/* ---- messages ---- */
::method send
  expose classes parse arc
  use strict arg r, sel, args, from = .nil
  o = r~v
  self~notice("message", sel)
  if o == .nil then do
    self~note("NIL_MESSAGE", "[nil" sel || "]: nothing happens, and the answer is 0 or nil")
    ret = self~answers(sel)
    if ret~left(1) == "{" then return .OcV~new(ret, self~newStruct(ret, .true))
    return .OcV~new(ret, self~zeroOf(ret))
  end
  if o~isA(.OcClass) then do
    c = o; if from \== .nil then c = from
    if \o~started then self~begin(o)
    d = c
    do while d \== .nil
      if d~cmeth~hasIndex(sel) then return self~sendUser(r, d, d~cmeth[sel], self~arity(d~cmeth[sel], args), sel, "+")
      if d~builtin then if self~native(d~name, sel, .true) then return self~callNative(d~name, sel, r, args, .true)
      d = d~up
    end
    self~notRecognized("+", o, sel)
  end
  if \o~isA(.OcObject) then self~refuse("TYPE", "a message is sent to" self~words(r~t))
  if sel == "release" & o~dead then self~drop(o)
  self~living(o)
  c = o~cls; if from \== .nil then c = from
  do while c \== .nil
    if c~imeth~hasIndex(sel) then do
      if o~watchers \== .nil & from == .nil then if self~watchedSetter(o, sel) \== "" then return self~toldSetter(r, c, c~imeth[sel], self~arity(c~imeth[sel], args), sel)
      return self~sendUser(r, c, c~imeth[sel], self~arity(c~imeth[sel], args), sel, "-")
    end
    if c~builtin then if self~native(c~name, sel, .false) then return self~callNative(c~name, sel, r, args, .false)
    c = c~up
  end
  /* the runtime asks once for somebody else to take the message */
  if self~finds(o~cls, "forwardingTargetForSelector:", .false) & sel \== "forwardingTargetForSelector:" then do
    x = self~send(r, "forwardingTargetForSelector:", .array~of(.OcV~new(":", sel)))
    if x~v \== .nil & x~v \== o then return self~send(x, sel, args)
  end
  self~notRecognized("-", o, sel)

/* a method of the author's, unless a dummy stands for it */
::method sendUser
  use strict arg r, c, m, args, sel, sign
  if self~anyDummy then do
    n = sign || "[" || c~name sel || "]"
    if self~hasDummy(n) then return self~playDummy(n, m~ret)
  end
  if self~callsWatched then do
    w = ""; if sel~right(6) == "error:" & self~objectType(m~ret) then w = "nil"; if sel~right(6) == "error:" & m~ret == "bool" then w = "NO"
    x = self~watched(sign || "[" || c~name sel || "]", m~ret, args, w)
    if x \== .nil then return x
  end
  return self~callMethod(r, c, m, args, sel)

/* calls through a pointer */
::method callFn
  use strict arg f, args
  select case f~kind
    when "FUNCTION" then return self~callFunction(f~def, args)
    when "SEND" then do
      if args~items < 2 then self~refuse("ARGUMENTS", "objc_msgSend needs an object and a selector")
      return self~send(.OcV~new("@", args[1]~v), args[2]~v, args~section(3))
    end
    when "BLOCK" then do
      a = args~section(1, 1); a~appendAll(args~section(3))
      return self~callBlock(f~def, a)
    end
    otherwise do
      if args~items < 2 then self~refuse("ARGUMENTS", "an IMP is called with the object and the selector first")
      return self~callMethod(.OcV~new("@", args[1]~v), f~cls, f~def, self~arity(f~def, args~section(3)), args[2]~v)
    end
  end

::method arity private
  use strict arg m, args
  if m~kind == "native" | m~kind == "imp" then return args
  if m~params~items \= args~items then self~refuse("ARGUMENTS", m~name "is given" args~items "argument(s)")
  return args

::method notRecognized
  expose classes
  use strict arg sign, o, sel
  self~maybe(o, sel)
  if sign == "+" then n = o~name
  else n = self~shownName(o)
  near = ""
  do s over self~selectors(o)
    if s == sel then iterate
    if s~caselessEquals(sel) | s~changeStr(":", "")~caselessEquals(sel~changeStr(":", "")) then near = s
  end
  what = sign || "[" || n sel || "]: unrecognized selector sent to" self~word(sign == "+")
  if near \== "" then self~note("NEAR_SELECTOR", n "has no" sel || ", but it has" near)
  self~throwNew("NSInvalidArgumentException", what)

/* is it known that nobody answers this? Selectors of Foundation that are not
   here are refused, never blamed on the program */
::method maybe private
  expose classes
  use strict arg o, sel
  c = o; if o~isA(.OcObject) then c = o~cls
  if wordpos(sel, self~elsewhere) > 0 then self~refuse("NOT_HERE", sel "is part of Foundation and not of this interpreter")
  if \c~builtin then return
  do d over classes~allItems
    do s over d~imeth~allIndexes; if s~caselessEquals(sel) then return; end
    do s over d~cmeth~allIndexes; if s~caselessEquals(sel) then return; end
    if d~builtin then do ofClass over .array~of(.true, .false)
      do s over self~nativeList(d~name, ofClass); if s~caselessEquals(sel) then return; end
    end
  end
  self~refuse("NOT_HERE", self~shownName(o) "has no" sel "in this interpreter; the real one may")

::constant elsewhere "methodForSelector: methodSignatureForSelector: instanceMethodForSelector: isProxy zone valueForKeyPath: setValue:forKeyPath: dictionaryWithValuesForKeys: setValuesForKeysWithDictionary: performSelector:withObject:afterDelay: performSelectorOnMainThread:withObject:waitUntilDone: performSelectorInBackground:withObject: className allocWithZone: mutableArrayValueForKey:"

::method word private
  use strict arg ofClass
  if ofClass then return "class"
  return "instance"

/* +initialize runs once, before the first message, the superclass's first */
::method begin private
  use strict arg c
  c~started = .true
  if c~up \== .nil then if \c~up~started then self~begin(c~up)
  if c~cmeth~hasIndex("initialize") then self~callMethod(.OcV~new("#", c), c, c~cmeth["initialize"], .array~new)

/* what type a message answers, asked only when nobody is there to answer */
::method answers private
  expose classes
  use strict arg sel
  do c over classes~allItems
    if c~imeth~hasIndex(sel) then return c~imeth[sel]~ret
  end
  return self~nativeAnswer(sel)

::method zeroOf
  use strict arg t
  if self~number(t) then return 0
  return .nil

::method throwNew
  use strict arg name, reason
  self~throw(self~newException(name, reason))

::method throw
  expose thrown line
  use strict arg o
  thrown = .array~of(o, line)
  if o~isA(.OcObject) then self~keep(o)
  raise syntax 98.900 array("OCTHROW")

/* ---- statements ---- */
/* "" went on to the end; B break, C continue, R return */
::method exec
  expose steps stepLimit line temps frames arc
  use strict arg n
  k = n~k
  if k == "block" then do
    fr = frames~lastItem; mark = fr~scopes~items; fr~open
    do x over n~a
      how = self~exec(x)
      if how \== "" then leave
    end
    if n~a~items = 0 then how = ""
    self~closeTo(fr, mark)
    return how
  end
  steps = steps + 1
  if steps > stepLimit then self~refuse("STEP_LIMIT", "more than" stepLimit "statements: a loop that does not end?")
  line = n~line; mark = temps~items
  self~before(k)
  how = self~sendWith("do_" || k, .array~of(n))
  if temps~items > mark then self~settle(mark)
  return how

/* before a statement: the debugger, the faults and the hook */
::method before private
  expose recorder stopAt throwAt steps asked keepTrace trace traceLimit line events
  use strict arg k
  if asked~items > 0 then do c over asked; if c[1] = steps then self~changeNow(c); end
  if self~keepJournal then self~journalled
  if keepTrace then if trace~items < traceLimit then trace~append(.array~of(steps, line, self~state, events~items))
  if self~writer \== .nil then if recorder~full then raise syntax 98.900 array("OCSTOP")
  if steps = stopAt then raise syntax 98.900 array("OCSTOP")
  if steps = throwAt then do; throwAt = 0; self~throwNew("InjectedFault", "put in at step" steps); end
  self~notice("statement", k)
/* a variable changed by hand */
::method change
  expose asked
  use strict arg step, function, variable, text
  asked~append(.array~of(step, function, variable, text))
::method changeNow private
  expose frames
  use strict arg c
  cell = .nil; seen = .false
  do i = frames~items to 1 by -1
    f = frames[i]; if f~name \== c[2] | f~scopes~items = 0 then iterate
    seen = .true
    do j = f~scopes~items to 1 by -1
      if f~scopes[j]~names~hasIndex(c[3]) then do; cell = f~scopes[j]~names[c[3]]; leave; end
    end
    if cell == .nil & f~me \== .nil then if f~me~v~isA(.OcObject) then if f~me~v~ivars~hasIndex(c[3]) then cell = f~me~v~ivars[c[3]]
    leave
  end
  if \seen then self~refuse("CHANGE_NOT_LIVE", "a change by hand before step" c[1] || ":" c[2] "is not running then")
  if cell == .nil then self~refuse("CHANGE_NOT_LIVE", "a change by hand before step" c[1] || ":" c[2] "has no variable" c[3] "then")
  v = self~handValue(c, cell~t, c[4]~strip)
  self~outside(.true); self~quiet(.true); self~store(cell, v); self~quiet(.false); self~outside(.false)
::method outside private
  expose fromOutside
  use strict arg fromOutside
::method handValue private
  use strict arg c, t, x
  bad = "a change by hand before step" c[1] || ":" x "does not fit" c[3] || ", which is" self~words(t)
  select
    when self~whole(t) then do
      if t == "bool" then do; p = wordpos(x, "NO YES 0 1 false true"); if p = 0 then self~refuse("CHANGE_DOES_NOT_FIT", bad); return .OcV~new(t, p // 2 = 0); end
      if \x~datatype("W") then self~refuse("CHANGE_DOES_NOT_FIT", bad)
      r = .OcInt~range(t); if x < r[1] | x > r[2] then self~refuse("CHANGE_DOES_NOT_FIT", bad)
      return .OcV~new(t, x + 0)
    end
    when t == "double" | t == "float" then do
      if \x~datatype("N") then self~refuse("CHANGE_DOES_NOT_FIT", bad)
      bits = 53; if t == "float" then bits = 24
      return .OcV~new(t, .OcFloat~round(x, bits))
    end
    when x == "nil" | x == "NULL" then do
      if "@?#:^!"~pos(t~left(1)) = 0 & t \== "cstr" then self~refuse("CHANGE_DOES_NOT_FIT", bad)
      return .OcV~new(t, .nil)
    end
    when (t == "@" | t == "@NSString") & x~startsWith('@"') & x~endsWith('"') & x~length > 2 then do
      o = self~newString(x~substr(3, x~length - 3)); self~forGood(o); return .OcV~new(t, o)
    end
    when t == "cstr" & x~startsWith('"') & x~endsWith('"') & x~length > 1 then return .OcV~new(t, x~substr(2, x~length - 2))
    otherwise self~refuse("CHANGE_DOES_NOT_FIT", bad)
  end

::method notice
  expose hook line
  use strict arg kind, what
  if hook == .nil then return
  if hook~before(kind, line, what) == .false then self~refuse("STOPPED", "the hook said no before a" kind || ":" what)

/* the statement is done: what it made and nobody kept goes */
::method settle
  expose temps
  use strict arg mark
  do while temps~items > mark
    o = temps[mark + 1]; temps~delete(mark + 1)
    self~drop(o)
  end

::method do_empty
  return ""
::method do_expr
  use strict arg n
  v = self~eval(n~a)
  return ""
::method do_decl
  expose frames
  use strict arg n
  self~declare(n, .nil)
  return ""

::method declare private
  expose frames arc statics temps line
  use strict arg n, into
  if into == .nil then scope = frames~lastItem~scopes~lastItem
  mark = temps~items; line = n~line
  do d over n~a
    name = d[1]; t = d[2]; init = d[3]; attrs = d[4]
    if attrs~hasIndex("static") & into == .nil then do
      if statics~hasIndex(d) then do; scope~names[name] = statics[d]; iterate; end
    end
    if t~left(3) == "[*]" then do
      if init == .nil then self~refuse("PARSE", "the array" name "has no size")
      if init~k == "str" then t = "[" || init~a~length + 1 || "]" || t~substr(4)
      else t = "[" || init~a~items || "]" || t~substr(4)
    end
    given = .nil
    if t == "auto" then do
      if init == .nil then self~refuse("PARSE", name "takes its type from what it is given first, and is given nothing")
      given = self~eval(init); t = given~t
    end
    c = .OcCell~new(t, name)
    object = self~objectType(t)
    c~weak = attrs~hasIndex("__weak") & object
    c~owned = arc & object & \c~weak & \attrs~hasIndex("__unsafe_unretained")
    c~shared = attrs~hasIndex("__block") | attrs~hasIndex("static")
    c~const = attrs~hasIndex("const") & t \== "cstr" & \object
    if t~left(1) == "{" then do; c~v = self~newStruct(t); c~set = .true; end
    if t~left(1) == "[" then do; c~v = self~newArray(t, name); c~set = .true; end
    if attrs~hasIndex("static") | into \== .nil | (arc & object) then self~zero(c)
    if into \== .nil then into[name] = c
    else do
      if attrs~hasIndex("static") then do; statics[d] = c; scope~names[name] = c; end
      else scope~add(c)
    end
    if given \== .nil then self~store(c, given)
    else if init \== .nil then self~initial(c, init)
  end
  if into \== .nil then self~settle(mark)

::method initial private
  use strict arg c, init
  if init~k == "str" & c~t~left(1) == "[" & c~t~right(4) == "char" then do
    if init~a~length > c~v~items then self~refuse("OUT_OF_BOUNDS", "a text of" init~a~length "characters in" c~name || ", which holds" c~v~items)
    s = init~a~left(c~v~items, "00"x)
    do i = 1 to c~v~items; self~store(c~v[i], .OcV~new("int", s~subchar(i)~c2d)); end
    if init~a~length = c~v~items then self~note("NO_ROOM_FOR_ZERO", c~name "has no room for the zero that ends a C string")
    return
  end
  if init~k \== "ilist" then do
    x = self~eval(init)
    if c~t~left(1) == "[" then self~refuse("TYPE", "an array is filled with { }")
    if c~weak & x~v~isA(.OcObject) then if self~temporary(x~v) then self~note("WEAK_AT_ONCE", c~name "is weak and nobody else keeps the new object: it is gone again at once")
    self~store(c, x); return
  end
  select case c~t~left(1)
    when "[" then do
      if init~a~items > c~v~items then self~refuse("PARSE", "more values than" c~name "holds")
      do i = 1 to c~v~items
        if i <= init~a~items then self~initial(c~v[i], init~a[i])
        else self~zero(c~v[i])
      end
    end
    when "{" then do
      do f over c~v~order; self~zero(c~v~cells[f]); end
      i = 0
      do x over init~a
        i = i + 1; f = .nil
        if x~k == "field" then do; f = c~v~cells[x~a]; x = x~b; end
        else if i <= c~v~order~items then f = c~v~cells[c~v~order[i]]
        if f == .nil then self~refuse("PARSE", "a struct" c~v~name "has no such field")
        self~initial(f, x)
      end
    end
    otherwise do
      if init~a~items = 1 then self~initial(c, init~a[1])
      else self~refuse("TYPE", "{ } for" self~words(c~t))
    end
  end

::method temporary private
  expose temps
  use strict arg o
  if o~rc \= 1 then return .false
  do t over temps; if t == o then return .true; end
  return .false

::method test private
  use strict arg x
  if x~k == "asgn" & x~a == "" & x~d \== "meant" then self~note("ASSIGNED_IN_TEST", "= in a condition gives a value; == compares")
  return self~truth(self~eval(x))

::method do_if
  use strict arg n
  if self~testing(n~a) then return self~exec(n~b)
  if n~c \== "" then return self~exec(n~c)
  return ""

/* a condition's own temporaries go before its branch runs */
::method testing private
  expose temps
  use strict arg x
  mark = temps~items
  r = self~test(x)
  self~settle(mark)
  return r

::method do_while
  use strict arg n
  do while self~testing(n~a)
    self~tick(n)
    how = self~exec(n~b)
    if how == "B" then return ""
    if how == "R" then return how
  end
  return ""

::method tick private
  expose steps stepLimit line
  use strict arg n
  steps = steps + 1; line = n~line; self~before("round")
  if steps > stepLimit then self~refuse("STEP_LIMIT", "more than" stepLimit "statements: a loop that does not end?")

::method do_do
  use strict arg n
  do until \self~testing(n~a)
    self~tick(n)
    how = self~exec(n~b)
    if how == "B" then return ""
    if how == "R" then return how
  end
  return ""

::method do_for
  expose frames temps
  use strict arg n
  fr = frames~lastItem; mark = fr~scopes~items; fr~open
  if n~a \== "" then self~exec(n~a)
  r = ""
  do forever
    if n~b \== "" then if \self~testing(n~b) then leave
    self~tick(n)
    how = self~exec(n~d[2])
    if how == "B" then leave
    if how == "R" then do; r = how; leave; end
    if n~d[1] \== "" then do; t = temps~items; self~eval(n~d[1]); self~settle(t); end
  end
  self~closeTo(fr, mark)
  return r

::method do_forin
  expose frames temps arc
  use strict arg n
  coll = self~eval(n~b); o = coll~v
  if o == .nil then do; self~note("NIL_MESSAGE", "a loop over nil runs no times"); return ""; end
  self~living(o)
  items = self~walk(o); before = o~mut
  fr = frames~lastItem; outer = fr~scopes~items; self~holdIn(fr~open, o); mark = fr~scopes~items; r = ""
  do x over items
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || self~shownName(o) || "> was mutated while being enumerated.")
    self~tick(n)
    if n~a~isA(.array) then do
      s = fr~open; c = .OcCell~new(n~a[2], n~a[1]); s~add(c)
      c~owned = .false                                   /* borrowed from the collection */
      c~v = x; c~set = .true
    end
    else self~put(self~place(n~a), .OcV~new("@", x))
    how = self~exec(n~c)
    self~closeTo(fr, mark)
    if how == "B" then leave
    if how == "R" then do; r = how; leave; end
  end
  if r == "" & o~mut \= before & how \== "B" then self~throwNew("NSGenericException", "*** Collection <" || self~shownName(o) || "> was mutated while being enumerated.")
  self~closeTo(fr, outer)
  return r

::method do_switch
  expose frames
  use strict arg n
  v = self~eval(n~a)
  if \self~whole(v~t) then self~refuse("TYPE", "switch needs a whole number, not" self~words(v~t))
  at = 0; other = 0; i = 0
  do x over n~b
    i = i + 1
    if x~k == "default" then other = i
    if x~k == "case" & at = 0 then if self~eval(x~a)~v = v~v then at = i
  end
  if at = 0 then at = other
  if at = 0 then return ""
  fr = frames~lastItem; mark = fr~scopes~items; fr~open; r = ""
  do i = at to n~b~items
    x = n~b[i]
    if x~k == "case" | x~k == "default" then iterate
    how = self~exec(x)
    if how == "" then iterate
    if how \== "B" then r = how
    leave
  end
  self~closeTo(fr, mark)
  return r

::method do_break
  return "B"
::method do_continue
  return "C"

::method do_return
  expose frames arc
  use strict arg n
  fr = frames~lastItem
  v = .OcV~new("void", .nil)
  if n~a \== "" then do
    v = self~eval(n~a)
    if fr~ret == "" then fr~ret = v~t                    /* a block says its type by what it returns */
    if fr~ret == "void" then do
      if v~t \== "void" then self~refuse("TYPE", "a value is returned from" fr~name || ", which returns nothing")
    end
    else do
      c = self~convert(v, fr~ret)
      if c~isA(.OcStruct) then c = self~copyStruct(c)
      v = .OcV~new(fr~ret, c)
      if c~isA(.OcPtr) then if c~cells~isA(.array) then if c~at >= 1 & c~at <= c~cells~items then if self~local(fr, c~cells) then self~note("RETURNS_LOCAL", "a pointer to a variable of" fr~name "is returned, and the variable goes with it")
    end
    if arc then self~keep(v~v)
  end
  else if fr~ret \== "void" & fr~ret \== "" & fr~name \== "main" then self~refuse("NO_RETURN", fr~name "owes" self~words(fr~ret))
  fr~value = v
  return "R"

::method local private
  use strict arg fr, cells
  do s over fr~scopes; do c over s~order; if c~v == cells then return .true; if cells~items = 1 then if cells[1] == c then return .true; end; end
  return .false

::method do_pool
  expose pools temps arc
  use strict arg n
  p = .array~new; pools~append(p)
  how = self~exec(n~a)
  self~drain(p)
  return how

::method drain
  expose pools
  use strict arg p
  do while pools~items > 0
    q = pools~lastItem; pools~delete(pools~items)
    do i = q~items to 1 by -1; self~drop(q[i]); end        /* the last in, the first out */
    if q == p then leave
  end

::method do_sync
  use strict arg n
  o = self~eval(n~a)
  if o~v == .nil then self~note("NIL_LOCK", "@synchronized(nil) locks nothing")
  lock = self~lockOf(o~v); self~lock(lock, .true)
  signal on syntax name thrownOut
  how = self~exec(n~b)
  self~unlock(lock)
  return how
thrownOut:
  signal off syntax
  self~unlock(lock)
  raise propagate

::method do_throw
  expose frames
  use strict arg n
  if n~a \== "" then do
    o = self~eval(n~a)
    if \o~v~isA(.OcObject) then self~refuse("TYPE", "@throw needs an object")
    self~throw(o~v)
  end
  do i = frames~items to 1 by -1
    if frames[i]~caught \== .nil then self~throw(frames[i]~caught)
  end
  self~refuse("RETHROW", "@throw alone stands only inside @catch")

/* runs a block; "X" when something was thrown out of it */
::method attempt private
  expose thrown
  use strict arg b
  signal on syntax name thrownOut
  return self~exec(b)
thrownOut:
  if thrown == .nil then raise propagate
  return "X"

::method do_try
  expose frames thrown depth temps pools line uncatchable
  use strict arg n
  fr = frames~lastItem; mark = fr~scopes~items; deep = frames~items; d = depth; t = temps~items; pl = pools~items
  how = self~attempt(n~a)
  pending = .nil
  if how == "X" & uncatchable then raise syntax 98.900 array("OCTHROW")
  if how == "X" then do
    pending = thrown; thrown = .nil
    self~unwind(deep, fr, mark, d, t, pl)
    do c over n~b
      if \self~catches(c[1], pending[1]) then iterate
      e = pending[1]; pending = .nil
      s = fr~open
      if c[2] \== "" then do; x = .OcCell~new(c[1], c[2]); x~v = e; x~set = .true; s~add(x); end
      old = fr~caught; fr~caught = e
      how = self~attempt(c[3])
      fr~caught = old; self~drop(e)                      /* thrown, kept, and now done with */
      if how == "X" then do; pending = thrown; thrown = .nil; self~unwind(deep, fr, mark, d, t, pl); end
      else self~closeTo(fr, mark)
      leave
    end
  end
  if n~c \== "" then do
    h = self~exec(n~c)
    if h \== "" then return h
  end
  if pending \== .nil then do
    thrown = pending; raise syntax 98.900 array("OCTHROW")
  end
  return how

::method unwind private
  expose frames depth temps pools arc passed
  use strict arg deep, fr, mark, d, t, pl
  if arc then do                                         /* ARC does not clean up behind a throw */
    do i = deep to frames~items
      low = 1; if i = deep then low = mark + 1
      f = frames[i]
      do j = low to f~scopes~items
        do c over f~scopes[j]~order
          if c~owned & c~v~isA(.OcObject) & c~name \== "self" then do; passed[c~v] = 1; c~v = .nil; end
        end
      end
    end
  end
  do while frames~items > deep
    self~closeTo(frames~lastItem, 0); frames~delete(frames~items)
  end
  self~closeTo(fr, mark); depth = d
  self~settle(t)
  do while pools~items > pl; self~drain(pools~lastItem); end

::method catches private
  use strict arg t, o
  if t == "..." | t == "@" then return .true
  c = self~classNamed(t~substr(2))
  if c == .nil then self~refuse("UNKNOWN_TYPE", "@catch names" t~substr(2) || ", which is not known here")
  return o~cls~under(c)

/* ---- expressions ---- */
::method eval
  use strict arg n
  return self~sendWith("ev_" || n~k, .array~of(n))

::method ev_num
  use strict arg n
  if n~a == "double" then return .OcV~new("double", .OcFloat~round(n~b))
  if n~a == "float" then return .OcV~new("float", .OcFloat~round(n~b, 24))
  return .OcV~new(n~a, n~b)
::method ev_str
  use strict arg n
  return .OcV~new("cstr", n~a)
::method ev_ostr
  use strict arg n
  if n~b == "" then do; o = self~newString(n~a); self~forGood(o); n~b = o; end
  return .OcV~new("@NSString", n~b)
::method ev_sel
  use strict arg n
  return .OcV~new(":", n~a)
::method ev_proto
  use strict arg n
  return .OcV~new("P", n~a)
::method ev_comma
  use strict arg n
  self~eval(n~a)
  return self~eval(n~b)

/* a literal: never counted, never freed */
::method forGood
  expose live
  use strict arg o
  o~rc = -1; live~remove(o); self~markTouched(o)
  if self~keepJournal then if o~cls~name == "NSAutoreleasePool" then self~flows(o)
  self~event("FOREVER", self~called(o))

::method ev_id
  expose classes enums functions
  use strict arg n
  c = self~find(n~a)
  if c \== .nil then return self~load(c)
  return self~constantNamed(n)

::method constantNamed private
  expose classes enums functions line
  use strict arg n
  w = n~a
  if enums~hasIndex(w) then return .OcV~new(self~enumType(w), enums[w])
  if classes~hasIndex(w) then return .OcV~new("#", classes[w])
  select case w
    when "nil", "Nil", "NULL" then return .OcV~new("@", .nil)
    when "_cmd" then do; f = self~frame; return .OcV~new(":", f~sel); end
    when "NSNotFound", "NSIntegerMax", "LONG_MAX" then return .OcV~new("long", 9223372036854775807)
    when "NSIntegerMin", "LONG_MIN" then return .OcV~new("long", -9223372036854775808)
    when "NSUIntegerMax" then return .OcV~new("ulong", 18446744073709551615)
    when "INT_MAX" then return .OcV~new("int", 2147483647)
    when "INT_MIN" then return .OcV~new("int", -2147483648)
    when "M_PI" then return .OcV~new("double", .OcFloat~round(3.141592653589793238462643))
    when "NSLocalizedDescriptionKey", "NSInvalidArgumentException", "NSRangeException", "NSGenericException", "NSInternalInconsistencyException" then do
      if w == "NSLocalizedDescriptionKey" then w = "NSLocalizedDescription"
      o = self~newString(w)
      self~forGood(o); return .OcV~new("@NSString", o)
    end
    when "__func__", "__FUNCTION__", "__PRETTY_FUNCTION__" then do; f = self~frame; return .OcV~new("cstr", f~name); end
    when "__LINE__" then return .OcV~new("int", line)
    otherwise nop
  end
  if functions~hasIndex(w) then return .OcV~new("!" || functions[w]~ret, .OcFn~new("FUNCTION", functions[w]))
  x = self~moreConstant(w); if x \== .nil then return x
  self~refuse("UNDECLARED", w "is not declared here")

::method enumType private
  use strict arg w
  if wordpos(w, "YES NO true false") > 0 then return "bool"
  return "int"

::method frame
  expose frames
  return frames~lastItem

/* a variable: the scopes, then self's ivars, then the file's own */
::method find private
  expose frames globals
  use strict arg w
  if frames~items > 0 then do
    fr = frames~lastItem
    do i = fr~scopes~items to 1 by -1
      if fr~scopes[i]~names~hasIndex(w) then return fr~scopes[i]~names[w]
    end
    if fr~me \== .nil then if fr~me~v~isA(.OcObject) then do
      o = fr~me~v
      if o~ivars~hasIndex(w) then do; self~living(o); return o~ivars[w]; end
    end
  end
  return globals[w]

/* ---- places on the left of = ---- */
/* an OcCell, or an array: object, how (property or key), its name or key */
::method place private
  use strict arg n
  select case n~k
    when "id" then do
      c = self~find(n~a)
      if c == .nil then do; self~constantNamed(n); self~refuse("TYPE", n~a "cannot be assigned to"); end
      return c
    end
    when "deref" then return self~pointed(self~eval(n~a))
    when "index" then do
      b = self~eval(n~a); i = self~eval(n~b)
      if self~objectType(b~t) then return .array~of(b, "key", i)
      return self~pointed(self~shift(b, i))
    end
    when "arrow" then do
      b = self~eval(n~a)
      if b~v == .nil then self~refuse("NULL_POINTER", "->" || n~b "through nil: a message to nil is harmless, this is a crash")
      if b~v~isA(.OcObject) then do
        self~living(b~v)
        if \b~v~ivars~hasIndex(n~b) then self~refuse("UNDECLARED", self~article(b~v~cls~name) "has no ivar" n~b)
        return b~v~ivars[n~b]
      end
      c = self~pointed(b)
      if \c~v~isA(.OcStruct) then self~refuse("TYPE", "-> needs a pointer to a struct")
      return self~member(c~v, n~b)
    end
    when "dot" then do
      if n~a~k \== "super" then do
        b = .nil
        if wordpos(n~a~k, "id index deref dot arrow") > 0 then do
          if n~a~k == "id" then do; c = self~find(n~a~a); if c \== .nil then if c~v~isA(.OcStruct) then return self~member(c~v, n~b); end
          else do
            c = self~place(n~a)
            if c~isA(.OcCell) then do; if c~v~isA(.OcStruct) then return self~member(c~v, n~b); b = self~load(c); end
            else do
              b = self~got(c)
              if b~v~isA(.OcStruct) then self~refuse("STRUCT_COPY", "a field of the struct that a property answers is set: that is a copy, and C does not allow it")
            end
          end
        end
        if b == .nil then b = self~eval(n~a)
      end
      return .array~of(b, "property", n~b)
    end
    otherwise self~refuse("TYPE", "this cannot be assigned to")
  end

::method member private
  use strict arg s, f
  if \s~cells~hasIndex(f) then self~refuse("UNDECLARED", "a struct" s~name "has no field" f)
  return s~cells[f]

::method pointed private
  use strict arg p
  v = p~v
  if v == .nil then self~refuse("NULL_POINTER", "a NULL pointer is followed")
  if v~isA(.OcObject) then self~refuse("UNSUPPORTED", "* on an object")
  if p~t == "cstr" & v~isA(.string) then v = self~asPointer(v)
  if p~t == "^void" then self~refuse("TYPE", "a void * is followed")
  if \v~isA(.OcPtr) then self~refuse("TYPE", "* needs a pointer, not" self~words(p~t))
  if v~at < 1 | v~at > v~cells~items then self~refuse("OUT_OF_BOUNDS", "element" (v~at - 1) "of" v~cells~items || ": outside the array")
  return v~cells[v~at]

::method shift private
  use strict arg b, i
  if \self~whole(i~t) then self~refuse("TYPE", "a subscript must be a whole number")
  if b~v == .nil then self~refuse("NULL_POINTER", "a NULL pointer is used")
  if b~t == "cstr" & b~v~isA(.string) then b = .OcV~new("cstr", self~asPointer(b~v))
  if \b~v~isA(.OcPtr) then self~refuse("TYPE", "[ ] or arithmetic on" self~words(b~t))
  at = b~v~at + i~v
  if at < 1 | at > b~v~cells~items + 1 then self~refuse("OUT_OF_BOUNDS", "element" (at - 1) "of" b~v~cells~items || ": outside the array")
  return .OcV~new(b~t, .OcPtr~new(b~v~cells, at))

::method got private
  use strict arg p
  if p~isA(.OcCell) then return self~load(p)
  if p[2] == "key" then do
    if self~whole(p[3]~t) then return self~send(p[1], "objectAtIndexedSubscript:", .array~of(p[3]))
    return self~send(p[1], "objectForKeyedSubscript:", .array~of(p[3]))
  end
  return self~send(p[1], self~getterOf(p[1]~v, p[3]), .array~new)

::method getterOf private
  use strict arg o, name
  c = .nil
  if o~isA(.OcObject) then c = o~cls
  do while c \== .nil
    if c~props~hasIndex(name) then return c~props[name]["getter"]
    c = c~up
  end
  return name

::method put private
  use strict arg p, x
  if p~isA(.OcCell) then do
    if p~const then self~refuse("CONST", p~name "is const")
    if p~holds = -1 then self~refuse("CAPTURED", p~name "is a block's own copy and cannot be assigned: __block would share it")
    self~store(p, x); return
  end
  if p[2] == "key" then do
    if self~whole(p[3]~t) then self~send(p[1], "setObject:atIndexedSubscript:", .array~of(x, p[3]))
    else self~send(p[1], "setObject:forKeyedSubscript:", .array~of(x, p[3]))
    return
  end
  s = "set" || p[3]~left(1)~upper || p[3]~substr(2) || ":"
  o = p[1]~v; if o~isA(.OcObject) then do
    c = o~cls
    do while c \== .nil
      if c~props~hasIndex(p[3]) then do
        if c~props[p[3]]["readonly"] then if \self~finds(o~cls, s, .false) then self~refuse("READONLY", "the property" p[3] "is readonly")
        s = c~props[p[3]]["setter"]; leave
      end
      c = c~up
    end
  end
  self~send(p[1], s, .array~of(x))

::method ev_deref
  use strict arg n
  p = self~eval(n~a)
  if p~t == "cstr" then return .OcV~new("char", self~charAt(p, 0))
  if p~v~isA(.OcFn) then return p
  return self~load(self~pointed(p))
::method ev_index
  use strict arg n
  b = self~eval(n~a)
  if b~t == "cstr" then return .OcV~new("char", self~charAt(b, self~eval(n~b)~v))
  i = self~eval(n~b)
  if self~objectType(b~t) then return self~got(.array~of(b, "key", i))
  return self~load(self~pointed(self~shift(b, i)))
::method charAt private
  use strict arg s, i
  if s~v == .nil then self~refuse("NULL_POINTER", "a NULL string is read")
  if s~v~isA(.OcPtr) then do; c = self~load(self~pointed(self~shift(s, .OcV~new("long", i)))); return c~v; end
  if i < 0 | i > s~v~length then self~refuse("OUT_OF_BOUNDS", "character" i "of a string of" s~v~length)
  if i = s~v~length then return 0
  return self~wrap(s~v~subchar(i + 1)~c2d, "char")
::method ev_arrow
  use strict arg n
  return self~load(self~place(n))
::method ev_dot
  use strict arg n
  if n~a~k == "super" then self~refuse("UNSUPPORTED", "super.name")
  b = self~eval(n~a)
  if b~v~isA(.OcStruct) then return self~load(self~member(b~v, n~b))
  if \self~objectType(b~t) & b~t \== "#" then self~refuse("TYPE", "." || n~b "on" self~words(b~t))
  return self~got(.array~of(b, "property", n~b))
::method ev_addr
  expose functions
  use strict arg n
  if n~a~k == "id" then if functions~hasIndex(n~a~a) then if self~find(n~a~a) == .nil then return self~eval(n~a)
  if n~a~k == "index" then do
    b = self~eval(n~a~a)
    if b~v~isA(.OcPtr) then return self~shift(b, self~eval(n~a~b))
  end
  p = self~place(n~a)
  if \p~isA(.OcCell) then self~refuse("TYPE", "& of a property or a subscript: it has no address")
  if p~t~left(1) == "[" then self~refuse("UNSUPPORTED", "a pointer to an array")
  return .OcV~new("^" || p~t, .OcPtr~new(.array~of(p), 1))

::method ev_asgn
  use strict arg n
  if n~a == "" then do
    x = self~eval(n~c); p = self~place(n~b)
    if p~isA(.OcCell) then do
      self~selfAssign(n, p)
      if p~weak & x~v~isA(.OcObject) then if self~temporary(x~v) then self~note("WEAK_AT_ONCE", p~name "is weak and nobody else keeps the new object: it is gone again at once")
      self~put(p, x); return self~load(p)
    end
    self~put(p, x)
    return x
  end
  p = self~place(n~b)
  old = self~got(p)
  self~together(p)
  x = self~arith(n~a, old, self~eval(n~c))
  self~put(p, x)
  if p~isA(.OcCell) then return self~load(p)
  return x

::method selfAssign private
  use strict arg n, p
  if n~b~k == "id" & n~c~k == "id" then if n~b~a == n~c~a then do
    what = "it changes nothing"; f = self~frame
    if f~me \== .nil then if f~me~v~isA(.OcObject) then if f~me~v~ivars~hasIndex(n~b~a) then what = "it hides the ivar of the same name, which is probably meant"
    self~note("SELF_ASSIGNMENT", n~b~a "is assigned to itself:" what)
  end

::method ev_pre
  use strict arg n
  p = self~place(n~b)
  x = self~arith(n~a~left(1), self~got(p), .OcV~new("int", 1))
  self~put(p, x)
  return self~got(p)
::method ev_post
  use strict arg n
  p = self~place(n~b); old = self~got(p); self~together(p)
  self~put(p, self~arith(n~a~left(1), old, .OcV~new("int", 1)))
  return old

::method ev_cond
  use strict arg n
  if self~test(n~a) then x = self~eval(n~b)
  else x = self~eval(n~c)
  if \self~number(x~t) then return x
  /* the answer has the type both arms share, whichever is taken */
  a = self~typeOf(n~b); b = self~typeOf(n~c)
  if \self~number(a) | \self~number(b) then return x
  t = self~common(a, b)
  return .OcV~new(t, self~convert(x, t))

/* the type an expression will have, without carrying it out; "" not known */
::method typeOf private
  expose functions enums
  use strict arg n
  select case n~k
    when "num" then return n~a
    when "id" then do
      c = self~find(n~a); if c \== .nil then return c~t
      if enums~hasIndex(n~a) then return self~enumType(n~a)
      return ""
    end
    when "cast" then return n~a
    when "sizeof" then return "ulong"
    when "logic" then return "int"
    when "asgn", "pre", "post" then return self~typeOf(n~b)
    when "comma" then return self~typeOf(n~b)
    when "un" then do; if n~a == "!" then return "int"; return self~promote(self~typeOf(n~b)); end
    when "cond" then do
      a = self~typeOf(n~b); b = self~typeOf(n~c)
      if self~number(a) & self~number(b) then return self~common(a, b)
      return a
    end
    when "bin" then do
      if wordpos(n~a, "< > <= >= == !=") > 0 then return "int"
      a = self~typeOf(n~b); b = self~typeOf(n~c)
      if n~a == "<<" | n~a == ">>" then return self~promote(a)
      if self~number(a) & self~number(b) then return self~common(a, b)
      return ""
    end
    when "index", "deref" then do
      a = self~typeOf(n~a)
      if a == "cstr" then return "char"
      if a~left(1) == "^" then return a~substr(2)
      if a~left(1) == "[" then return a~substr(a~pos("]") + 1)
      return ""
    end
    when "call" then do; if n~a~k == "id" then if functions~hasIndex(n~a~a) then return functions[n~a~a]~ret; return ""; end
    when "msg" then return self~answers(n~b)
    when "dot" then return self~answers(n~b)
    otherwise return ""
  end
::method ev_elvis
  use strict arg n
  a = self~eval(n~a)
  if self~truth(a) then return a
  return self~eval(n~b)
::method ev_logic
  use strict arg n
  a = self~truth(self~eval(n~b))
  if n~a == "&&" then do
    if \a then return .OcV~new("int", 0)
  end
  else if a then return .OcV~new("int", 1)
  return .OcV~new("int", self~truth(self~eval(n~c)))
::method ev_un
  use strict arg n
  x = self~eval(n~b)
  if n~a == "!" then return .OcV~new("int", \self~truth(x))
  if \self~number(x~t) then self~refuse("TYPE", n~a "on" self~words(x~t))
  t = self~promote(x~t)
  select case n~a
    when "+" then return .OcV~new(t, x~v)
    when "-" then do; if x~v = 0 & \self~whole(t) then self~minusZero; return self~arith("-", .OcV~new(t, 0), .OcV~new(t, x~v)); end
    otherwise do
      if \self~whole(t) then self~refuse("TYPE", "~ on a double")
      return .OcV~new(t, self~wrap(-x~v - 1, t))
    end
  end

::method minusZero
  self~note("MINUS_ZERO", "C has a 0.0 below zero, and prints it as -0: here it is 0")

::method promote
  use strict arg t
  if wordpos(t, "bool char uchar short ushort") > 0 then return "int"
  return t

::method common
  use strict arg a, b
  a = self~promote(a); b = self~promote(b)
  do t over .array~of("double", "float", "ulong", "long", "uint"); if a == t | b == t then return t; end
  return "int"

::method ev_bin
  use strict arg n
  a = self~eval(n~b); b = self~eval(n~c)
  if self~whole(a~t) & self~whole(b~t) then if wordpos(n~a, "< > <= >= - ==") > 0 then self~signs(n~a, a, b)
  return self~arith(n~a, a, b)

/* -1 < [a count] : the -1 becomes a huge unsigned number */
::method signs private
  use strict arg op, a, b
  t = self~common(a~t, b~t)
  if t~left(1) \== "u" then return
  if op == "-" then do
    if a~v < b~v & a~v >= 0 then self~note("UNSIGNED_WRAP", a~v "-" b~v "in unsigned numbers is not" (a~v - b~v) || ": it is a huge number")
    return
  end
  if (a~v < 0 | b~v < 0) & op \== "==" then self~note("SIGN_MIXED", "a negative number is compared with an unsigned one, and becomes a huge number first")

::method arith
  use strict arg op, a, b
  if \self~number(a~t) | \self~number(b~t) then return self~pointers(op, a, b)
  if op == "<<" | op == ">>" then do
    if \self~whole(a~t) | \self~whole(b~t) then self~refuse("TYPE", op "on a double")
    t = self~promote(a~t); bits = 32; if t~right(4) == "long" then bits = 64
    if b~v < 0 | b~v >= bits then self~refuse("UB_SHIFT", "a shift by" b~v "in a number of" bits "bits")
    if op == "<<" then do
      if a~v < 0 then self~refuse("UB_SHIFT", "a negative number is shifted left")
      v = a~v * 2 ** b~v; r = .OcInt~range(t)
      if t~left(1) \== "u" & v > r[2] then self~refuse("UB_OVERFLOW", a~v "<<" b~v "does not fit" self~words(t))
      return .OcV~new(t, self~wrap(v, t))
    end
    q = 2 ** b~v; v = a~v % q
    if a~v < 0 & v * q \= a~v then v = v - 1
    return .OcV~new(t, v)
  end
  t = self~common(a~t, b~t)
  x = self~convert(a, t); y = self~convert(b, t)
  if wordpos(op, "== != < > <= >=") > 0 then do
    numeric digits 420
    select case op
      when "==" then r = x = y
      when "!=" then r = x \= y
      when "<" then r = x < y
      when ">" then r = x > y
      when "<=" then r = x <= y
      otherwise r = x >= y
    end
    return .OcV~new("int", r)
  end
  if t == "double" | t == "float" then do
    numeric digits 840
    select case op
      when "+" then v = x + y
      when "-" then v = x - y
      when "*" then v = x * y
      when "/" then do
        if y = 0 then self~refuse("UB_DIVISION", "a division by 0.0")
        v = x / y
      end
      otherwise self~refuse("TYPE", op "on a double")
    end
    if v = 0 then if (op == "*" | op == "/") & (x < 0) \= (y < 0) then self~minusZero
    bits = 53; if t == "float" then bits = 24
    return .OcV~new(t, .OcFloat~round(v, bits))
  end
  select case op
    when "+" then v = x + y
    when "-" then v = x - y
    when "*" then v = x * y
    when "/", "%" then do
      if y = 0 then self~refuse("UB_DIVISION", "a division by 0")
      if op == "/" then v = x % y
      else do; v = x // y; if x % y > .OcInt~range(t)[2] then self~refuse("UB_OVERFLOW", x "%" y "does not fit" self~words(t)); end
    end
    otherwise do
      n = 32; if t~right(4) == "long" then n = 64
      p = 2 ** n; if x < 0 then x = x + p; if y < 0 then y = y + p
      l = n / 4
      x = x~d2x(l)~x2c; y = y~d2x(l)~x2c
      select case op
        when "&" then v = x~bitAnd(y)
        when "|" then v = x~bitOr(y)
        otherwise v = x~bitXor(y)
      end
      return .OcV~new(t, self~wrap(v~c2x~x2d, t))
    end
  end
  r = .OcInt~range(t)
  if v < r[1] | v > r[2] then do
    if t~left(1) \== "u" then self~refuse("UB_OVERFLOW", x op y "does not fit" self~words(t))
    v = self~wrap(v, t)
  end
  return .OcV~new(t, v)

::method pointers private
  use strict arg op, a, b
  if wordpos(op, "== !=") > 0 then do
    if a~v~isA(.OcPtr) & b~v~isA(.OcPtr) then r = self~samePlace(a~v, b~v)
    else if a~v~isA(.OcFn) & b~v~isA(.OcFn) then r = a~v~def == b~v~def & a~v~kind == b~v~kind
    else if a~v == .nil | b~v == .nil then r = self~nothing(a) & self~nothing(b)
    else do
      r = a~v == b~v
      if self~isText(a~v) & self~isText(b~v) then self~note("STRING_IDENTITY", op "on two strings asks if they are one object, not the same text: isEqualToString: compares the text")
      else if self~boxed(a~v) & self~boxed(b~v) then self~note("NUMBER_IDENTITY", op "on two NSNumbers asks if they are one object, not the same number")
      else if self~number(a~t) \== self~number(b~t) then self~refuse("TYPE", self~words(a~t) "is compared with" self~words(b~t))
    end
    if op == "!=" then r = \r
    return .OcV~new("int", r)
  end
  if a~t == "cstr" & a~v~isA(.string) then a = .OcV~new("cstr", self~asPointer(a~v))
  if b~t == "cstr" & b~v~isA(.string) then b = .OcV~new("cstr", self~asPointer(b~v))
  if a~v~isA(.OcPtr) & self~whole(b~t) then do
    if op == "+" then return self~shift(a, b)
    if op == "-" then return self~shift(a, .OcV~new("long", -b~v))
  end
  if a~v~isA(.OcPtr) & b~v~isA(.OcPtr) then do
    if op == "-" then do
      if a~v~cells \== b~v~cells then self~refuse("UB_POINTERS", "two pointers into different arrays are subtracted")
      return .OcV~new("long", a~v~at - b~v~at)
    end
    if wordpos(op, "< > <= >=") > 0 & a~v~cells == b~v~cells then return self~arith(op, .OcV~new("long", a~v~at), .OcV~new("long", b~v~at))
  end
  if self~boxed(a~v) | self~boxed(b~v) then self~refuse("TYPE", op "on an NSNumber: it is an object, and its number is asked for with intValue or doubleValue")
  if a~v == .nil & self~number(b~t) then return self~arith(op, .OcV~new("long", 0), b)
  if b~v == .nil & self~number(a~t) then return self~arith(op, a, .OcV~new("long", 0))
  self~refuse("TYPE", op "on" self~words(a~t) "and" self~words(b~t))

::method samePlace private
  use strict arg a, b
  if a~cells == b~cells then return a~at = b~at
  if a~at > a~cells~items | b~at > b~cells~items then return .false
  return a~cells[a~at] == b~cells[b~at]
::method nothing private
  use strict arg x
  if x~v == .nil then return .true
  if self~number(x~t) then return x~v = 0
  return .false

::method ev_cast
  use strict arg n
  if n~b~k == "ilist" then do
    c = .OcCell~new(n~a, "a literal"); if n~a~left(1) == "{" then c~v = self~newStruct(n~a)
    self~initial(c, n~b); return .OcV~new(n~a, c~v)
  end
  x = self~eval(n~b)
  if n~a == "void" then return .OcV~new("void", .nil)
  if x~t == "cstr" & n~a~left(1) == "^" & n~a \== "^char" & n~a \== "^void" then self~refuse("UNSUPPORTED", "a C string cast to another pointer")
  if x~t~left(1) == "@" & self~number(n~a) & n~a \== "bool" & x~v \== .nil then self~refuse("TYPE", self~article(self~shownName(x~v)) "is cast to" self~words(n~a) || ": that is its address, not its value")
  return .OcV~new(n~a, self~convert(x, n~a))

::method ev_sizeof
  use strict arg n
  t = n~a; if \t~isA(.string) then do
    if t~k == "id" then do; c = self~find(t~a); if c \== .nil then t = c~t; end
    if \t~isA(.string) then t = self~eval(t)~t
  end
  return .OcV~new("ulong", self~size(t))
::method evSize
  use strict arg t
  return self~size(t)
::method size private
  expose structs
  use strict arg t
  select
    when wordpos(t, "bool char uchar") > 0 then return 1
    when wordpos(t, "short ushort") > 0 then return 2
    when wordpos(t, "int uint float") > 0 then return 4
    when t~left(1) == "[" then do; parse var t "[" n "]" of; return n * self~size(of); end
    when t~left(1) == "{" then do
      s = 0; big = 1
      do f over structs[t~substr(2, t~length - 2)]
        z = self~size(f[1]); a = self~align(f[1]); if a = 0 then a = 1; big = max(big, a)
        s = (s + a - 1) % a * a + z
      end
      return (s + big - 1) % big * big
    end
    otherwise return 8
  end

::method align private
  expose structs
  use strict arg t
  if t~left(1) == "[" then return self~align(t~substr(t~pos("]") + 1))
  if t~left(1) == "{" then do
    a = 1; do f over structs[t~substr(2, t~length - 2)]; a = max(a, self~align(f[1])); end
    return a
  end
  return min(self~size(t), 8)

::method ev_box
  use strict arg n
  x = self~eval(n~a)
  if x~t == "cstr" then do
    if x~v == .nil then self~throwNew("NSInvalidArgumentException", "*** @( ) on a NULL C string")
    return .OcV~new("@NSString", self~fresh(self~newString(self~cText(x~v))))
  end
  if \self~number(x~t) then self~refuse("TYPE", "@(..) on" self~words(x~t))
  return .OcV~new("@NSNumber", self~newNumber(x))

::method ev_oarr
  use strict arg n
  a = .array~new
  do e over n~a
    x = self~convert(self~eval(e), "@")
    if x == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSPlaceholderArray initWithObjects:count:]: attempt to insert nil object from objects[" || a~items || "]")
    a~append(x)
  end
  return .OcV~new("@NSArray", self~fresh(self~newArrayObject(a, "NSArray")))

::method ev_odict
  use strict arg n
  t = .OcTable~new(self)
  o = self~create("NSDictionary"); o~data = t
  do e over n~a
    k = self~convert(self~eval(e[1]), "@"); x = self~convert(self~eval(e[2]), "@")
    if x == .nil | k == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSPlaceholderDictionary initWithObjects:forKeys:count:]: attempt to insert nil object from objects[" || t~keys~items || "]")
    if t~at(k) = 0 then self~tablePut(o, k, x)
  end
  return .OcV~new("@NSDictionary", self~fresh(o))

::method ev_msg
  expose arc line
  use strict arg n
  line = n~line
  if arc then if wordpos(n~b, "retain release autorelease retainCount") > 0 then self~refuse("ARC_FORBIDS", n~b "cannot be sent under ARC")
  if n~a~k == "super" then do
    f = self~frame
    if f~cls == .nil then self~refuse("TYPE", "super outside a method")
    if arc & n~b == "dealloc" then self~refuse("ARC_FORBIDS", "[super dealloc] cannot be sent under ARC")
    args = self~values(n~c)
    c = self~find("self")
    return self~send(self~load(c), n~b, args, f~cls~up)
  end
  r = self~eval(n~a); line = n~line
  if \self~objectType(r~t) & r~t \== "#" then self~refuse("TYPE", "[" || self~words(r~t) n~b || "]: only objects take messages")
  args = self~values(n~c); line = n~line
  if arc & n~b == "dealloc" then self~refuse("ARC_FORBIDS", "dealloc cannot be sent under ARC")
  v = self~send(r, n~b, args)
  line = n~line
  return v

::method values private
  use strict arg list
  a = .array~new
  do x over list; a~append(self~eval(x)); end
  return a

::method ev_call
  expose functions line
  use strict arg n
  line = n~line
  if n~a~k == "id" then do
    w = n~a~a
    c = self~find(w)
    if c == .nil then do
      if functions~hasIndex(w) then return self~callFunction(functions[w], self~values(n~b))
      if self~hasDummy(w) then do; a = self~values(n~b); return self~playDummy(w, ""); end
      if self~cFunction(w) then return self~callC(w, n~b)
      self~refuse("UNDECLARED", "the function" w "is not declared here")
    end
  end
  b = self~eval(n~a)
  args = self~values(n~b); line = n~line
  if b~t~left(1) == "!" | b~v~isA(.OcFn) then do
    if b~v == .nil then self~refuse("NULL_CALL", "a function is called through a pointer that is nil")
    v = self~callFn(b~v, args); ret = b~t~substr(2)
    if ret == "" | ret == "void" | v~t == "void" then return v
    return .OcV~new(ret, self~convert(v, ret))
  end
  if b~v \== .nil then if \b~v~isA(.OcObject) then self~refuse("TYPE", self~words(b~t) "is called")
  v = self~callBlock(b~v, args)
  return v

/* a block takes copies of what it uses, shares __block variables, and keeps
   self when an ivar is used */
::method ev_blk
  expose arc
  use strict arg n
  f = self~frame
  k = .OcBlock~new(n, f~cls)
  k~cells = .directory~new
  o = self~create(self~classNamed("NSObject")); o~cls = self~blockClass; o~data = k
  me = .false
  do w over n~d
    c = .nil
    do i = f~scopes~items to 1 by -1
      if f~scopes[i]~names~hasIndex(w) then do; c = f~scopes[i]~names[w]; leave; end
    end
    if c == .nil then do
      if f~me \== .nil then if f~me~v~isA(.OcObject) then if f~me~v~ivars~hasIndex(w) then me = .true
      iterate
    end
    self~capture(k, w, c)
  end
  if me & \k~cells~hasIndex("self") then self~capture(k, "self", self~find("self"))
  self~fresh(o)
  /* clang keeps what the literal took until the braces round it close */
  if self~keepJournal then do c over k~cells~allItems; if c~shared then self~flows(o); end
  if arc & k~cells~items > 0 then do; x = .OcCell~new("?", ""); x~owned = .true; f~scopes~lastItem~order~append(x); self~store(x, .OcV~new("?", o)); end
  return .OcV~new("?" || n~a, o)

::method capture private
  expose arc
  use strict arg k, w, c
  if c~shared then do; c~holds = c~holds + 1; k~cells[w] = c; return; end
  if c~t~left(1) == "[" then self~refuse("CAPTURED", "a block cannot take the C array" w)
  x = .OcCell~new(c~t, c~name); x~weak = c~weak; x~holds = -1
  x~owned = self~objectType(c~t) & \c~weak
  if c~set then self~store(x, .OcV~new(c~t, c~v))
  k~cells[w] = x

/* ---- what is left when the program has ended ---- */
::method leftBehind private
  expose live globals statics arc notes passed
  rest = .array~new; marked = .identityTable~new
  do c over globals~allItems; self~mark(c~v, marked); end
  do c over statics~allItems; self~mark(c~v, marked); end
  do o over self~roots; self~mark(o, marked); end
  do o over live~allIndexes
    if o~rc < 0 | marked~hasIndex(o) then iterate
    rest~append(o)
  end
  if rest~items = 0 then return
  told = .identityTable~new
  do o over rest~sortWith(.OcById~new)
    if told~hasIndex(o) then iterate
    path = self~cycle(o)
    if path \== .nil then do
      w = ""
      do step over path; told[step[1]] = 1; w = w || self~shownName(step[1]) "(line" step[1]~line || ") -" || step[2] || "-> "; end
      self~note("RETAIN_CYCLE", "these keep each other and are never freed:" w || self~shownName(path[1][1]), path[1][1]~line)
      do step over path; self~mark(step[1], told); end
    end
  end
  last = .array~new                                          /* those a throw left first: they may keep others */
  do o over rest~sortWith(.OcById~new)
    if passed~hasIndex(o) then last~append(o)
  end
  do o over rest~sortWith(.OcById~new)
    if \passed~hasIndex(o) then last~append(o)
  end
  do o over last
    if told~hasIndex(o) then iterate
    self~mark(o, told)
    if passed~hasIndex(o) then self~note("LEFT_BY_THROW", self~article(self~shownName(o)) "made here is never freed: an exception went past the variable that kept it, and ARC does not clean up behind an exception", o~line)
    else self~note("LEAK", self~article(self~shownName(o)) "made here is never freed (retain count" o~rc || ")" || self~howKept(o), o~line)
  end

/* where a leaked object was kept and let go: only when the author counts */
::method howKept private
  expose arc
  use strict arg o
  if arc | o~counts == .nil then return ""
  k = ""; l = ""
  do e over o~counts; if e[3] == "kept" then k = k e[2]; else l = l e[2]; end
  r = ""
  if k \== "" then r = "; kept on line(s)" || k~changeStr(" ", ", ")~substr(2)
  if l \== "" then r = r"; let go on line(s)" || l~changeStr(" ", ", ")~substr(2)
  return r
::method objects                     /* everything alive, for the debugger */
  expose live
  if \var("live") then return .array~new
  return live~allIndexes~sortWith(.OcById~new)

::method mark private
  use strict arg o, seen
  if \o~isA(.OcObject) then return
  if seen~hasIndex(o) then return
  seen[o] = 1
  do e over self~edges(o); self~mark(e[1], seen); end

/* what an object keeps: arrays of object, by what name */
::method edges private
  use strict arg o
  r = .array~new
  c = o~cls
  do while c \== .nil
    do v over c~ivars
      x = o~ivars[v[1]]
      if x \== .nil then if x~owned & x~v~isA(.OcObject) then r~append(.array~of(x~v, v[1]))
    end
    c = c~up
  end
  if o~tied \== .nil then do x over o~tied~allItems; if x[2] & x[1]~isA(.OcObject) then r~append(.array~of(x[1], "associated")); end
  d = o~data
  select
    when d~isA(.OcBlock) then do w over d~cells~allIndexes
      x = d~cells[w]
      if x~owned & x~v~isA(.OcObject) then r~append(.array~of(x~v, "captured" w))
    end
    when d~isA(.array) then do x over d; if x~isA(.OcObject) then r~append(.array~of(x, "item")); end
    when d~isA(.OcTable) then do x over d~values; r~append(.array~of(x, "value")); end
    otherwise nop
  end
  return r

::method cycle private
  use strict arg start
  seen = .identityTable~new
  return self~search(start, start, seen, .array~new)

::method search private
  use strict arg o, goal, seen, path
  seen[o] = 1
  do e over self~edges(o)
    p = path~copy; p~append(.array~of(o, e[2]))
    if e[1] == goal then return p
    if seen~hasIndex(e[1]) then iterate
    r = self~search(e[1], goal, seen, p)
    if r \== .nil then return r
  end
  return .nil

/* ---- small services for Foundation ---- */
::method tempMark
  expose temps
  return temps~items
::method fatal                       /* thrown in a task: no @catch of somebody else's */
  expose uncatchable
  uncatchable = .true
::method classKnown
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  return .nil
::method numberOf
  use strict arg t, v
  return .OcV~new("@NSNumber", self~newNumber(.OcV~new(t, v)))
::method write
  expose out
  use strict arg s
  out~append(s)
::method logLine
  expose log
  use strict arg s
  log~append(s)
::method protocolNamed
  expose parse
  use strict arg n
  return parse~protocols[n]
::method underLine
  expose line
  return line
::method poolOpen
  expose pools
  p = .array~new; pools~append(p)
  return p
::method selectors private
  use strict arg o
  r = .array~new
  if o~isA(.OcClass) then do
    c = o
    do while c \== .nil; r~appendAll(c~cmeth~allIndexes); r~appendAll(self~nativeList(c~name, .true)); c = c~up; end
    return r
  end
  c = o~cls
  do while c \== .nil; r~appendAll(c~imeth~allIndexes); r~appendAll(self~nativeList(c~name, .false)); c = c~up; end
  return r
::method responds
  use strict arg o, sel
  if o~isA(.OcClass) then yes = self~finds(o, sel, .true)
  else yes = self~finds(o~cls, sel, .false)
  if \yes then self~maybe(o, sel)
  if o~isA(.OcClass) then return self~finds(o, sel, .true)
  return self~finds(o~cls, sel, .false)

/* ---- a state somebody can read ---- */
::method state private
  expose frames line
  r = .array~new
  if \var("frames") then return r
  at = line
  do i = frames~items to 1 by -1
    f = frames[i]; if f~scopes~items = 0 then iterate
    vars = .array~new
    do s over f~scopes
      do c over s~order
        if c~name == "" | (c~name == "self" & c~t \== "@") then iterate
        vars~append(self~shownCell(c~name, c))
      end
    end
    if f~block then do                                  /* what the block took with it */
      took = f~scopes[1]~names
      do n over took~allIndexes~sort; vars~append(self~shownCell(n, took[n])); end
    end
    r~append(.array~of(f~name, vars, at)); at = f~calledAt
  end
  return r

::method shownCell private
  expose wordsOf
  use strict arg n, c
  if \wordsOf~hasIndex(c~t) then wordsOf[c~t] = self~words(c~t)
  return .array~of(n, self~say(c), c~set, wordsOf[c~t])
/* everything alive: id, class, line made, count, ivars, what it holds */
::method objectState private
  expose live
  r = .array~new
  do o over self~objects
    if o~cls~name == "NSAutoreleasePool" then iterate
    iv = self~ivarsShown(o); h = .array~new
    do e over self~edges(o); h~append(.array~of(e[1]~id, e[2])); end
    r~append(.array~of(o~id, o~cls~name, o~line, o~rc, iv, h, self~sayValue("@", o)))
  end
  return r

::method say
  use strict arg c
  if \c~set then return "never given a value"
  return self~sayValue(c~t, c~v)
::method sayValue
  use strict arg t, v
  select
    when v == .nil then return "nil"
    when v~isA(.OcObject) then do
      if self~byId then return "01"x || v~id || "02"x
      if v~dead then return self~article(v~cls~name) "that is gone"
      if self~isText(v) then return '@"' || v~data~string~left(min(60, v~data~length)) || '"'
      if self~boxed(v) then return "@" || self~sayValue(v~data~t, v~data~v)
      w = v~cls~name "(line" v~line || ")"
      if v~rc > 0 then w = w "count" v~rc
      if v~data~isA(.array) then w = w || "," v~data~items "item(s)"
      if v~data~isA(.OcTable) then w = w || "," v~data~keys~items "item(s)"
      return w
    end
    when v~isA(.OcClass) then return "class" v~name
    when v~isA(.OcPtr) then do
      if v~at < 1 | v~at > v~cells~items then return "a pointer past the end"
      c = v~cells[v~at]
      return "->" c~name "=" self~say(c)
    end
    when v~isA(.OcStruct) then do
      w = "{"; do f over v~order; w = w || f"=" || self~say(v~cells[f]) || " "; end
      return w~strip || "}"
    end
    when v~isA(.array) then return v~items "elements"
    when v~isA(.OcFn) then return "a function"
    when t == "double" | t == "float" then return .OcFloat~shortest(v)
    when t == "cstr" then do; if self~byId then v = v~changeStr("01"x, "01"x || "=" || "02"x); return '"' || v || '"'; end
    otherwise return v
  end

::method wrote private
  expose keepLedger ledger steps line hook fromOutside
  use strict arg c, v
  if \keepLedger & hook == .nil then return
  w = c~name
  if c~home \== .nil then w = c~home~cls~name || "(line" c~home~line || ")." || c~name
  self~notice("write", w)
  if \keepLedger then return
  old = "nothing"; if c~set then old = self~say(c)
  by = "PROGRAM"; if var("fromOutside") then if fromOutside then by = "OUTSIDE"
  new = self~sayValue(c~t, v)
  if self~writer == .nil then ledger~append(.array~of(ledger~items + 1, steps, line, w, old, new, by))
  self~event("WRITE", w, old, new, by)
::method event
  expose keepTrace keepJournal recorder writes events steps line
  use strict arg kind, where, old = "", new = "", by = "PROGRAM"
  if \(keepTrace | keepJournal) then return
  if \keepTrace then do
    if kind == "WRITE" then writes = writes + 1
    x = where || old || new
    if x~verify("\" || "000a0d"x, "M") > 0 then do; where = .OcRecording~coded(where); old = .OcRecording~coded(old); new = .OcRecording~coded(new); end
    recorder~event(steps, line, kind, where, old, new, by)
  end
  else events~append(.array~of(events~items + 1, steps, line, kind, where, old, new, by))
::method called private
  use strict arg o
  return o~cls~name "#" || o~id "(line" o~line || ")"

/* a C string as Rexx text, and text as memory that may not be written */
::method cText
  use strict arg v
  if v == .nil then return .nil
  if \v~isA(.OcPtr) then return v
  r = .mutableBuffer~new; i = v~at
  do forever
    if i > v~cells~items then self~refuse("OUT_OF_BOUNDS", "the text in" v~cells[1]~name "has no zero at its end")
    c = self~load(v~cells[i]); if c~v = 0 then leave
    r~append(self~wrap(c~v, "uchar")~d2c); i = i + 1
  end
  return r~string
::method asPointer
  expose literals
  use strict arg s
  if \var("literals") then literals = .directory~new
  if \literals~hasIndex(s) then do
    a = .array~new
    do i = 1 to s~length + 1
      c = .OcCell~new("char", "a string literal"); c~set = .true; c~v = 0
      if i <= s~length then c~v = self~wrap(s~subchar(i)~c2d, "char")
      c~const = .true; a~append(c)
    end
    literals[s] = a
  end
  return .OcPtr~new(literals[s], 1)

::class OcById
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::method compare
  use strict arg a, b
  return a~id - b~id

::class OcScope public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute names
::attribute order
::method init
  expose names order
  names = .directory~new; order = .array~new
::method add
  expose names order
  use strict arg c
  names[c~name] = c; order~append(c)

::class OcFrame public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute name
::attribute me
::attribute cls
::attribute scopes
::attribute ret
::attribute value
::attribute missing
::attribute sel
::attribute calledAt     /* the line it was called from */
::attribute caught
::attribute block
::method init
  expose name me cls scopes ret value missing caught block sel calledAt
  use strict arg name, me, cls
  scopes = .array~new; ret = "void"; value = .nil; missing = .false; caught = .nil; block = .false; sel = ""; calledAt = 0
::method open
  expose scopes
  s = .OcScope~new; scopes~append(s)
  return s
/* OcRun.cls -- one run as text in and text out, for a place that has nothing
 *  but memory: a µMI. No file, no command, no clock, no hash in here; the
 *  parent hashes what comes out.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  ocRun(request) answers a recording, OBJC_RECORDING/2 without its SHA-256
 *  line, which .OcRecording~read reads; or, for a request that is not one,
 *    OBJC_NOT_RUN/1
 *    WHY words
 *  The request, each line ending in "0a"x, all but the first and SOURCE at will:
 *    OBJC_RUN/1
 *    MODE arc | mrc             without it the source decides
 *    UNTIL n                    stop before step n
 *    STEPS n                    at most, 1000000
 *    BYTES n                    of recording, about; 6000000. Then it stops
 *                               before a step, with the code RECORDING_FULL
 *    CALLS 1                    events of kind CALL: what may fail, its number
 *                               and what it answers then
 *    CHANGE step 00 function 00 variable 00 value
 *    FAULT kind 00 ..           as .OcEngine~fault takes them
 *    SOURCE text                "\" as "\\", and 00 0a 0d as "\0" "\n" "\r"
 *  00 is the byte "00"x. .OcRequest makes such a text.
 */

::routine ocRun public
  use arg text                                     /* a host may add job and step */
  signal on syntax name not
  e = .OcEngine~new; most = 6000000; source = .nil; mode = ""
  lines = text~makeArray("0a"x)
  if lines~items = 0 then raise syntax 88.900 array("an empty request")
  if lines[1] \== "OBJC_RUN/1" then raise syntax 88.900 array("the request does not begin with OBJC_RUN/1")
  do i = 2 to lines~items
    parse value lines[i] with k rest
    if wordpos(k, "UNTIL STEPS BYTES CALLS") > 0 then if \rest~datatype("W") then raise syntax 88.900 array(k "takes a whole number")
    select case k
      when "MODE" then do; if wordpos(rest, "arc mrc") = 0 then raise syntax 88.900 array("MODE is arc or mrc"); mode = rest; end
      when "UNTIL" then e~stopAt = rest
      when "STEPS" then e~stepLimit = rest
      when "BYTES" then most = rest
      when "CALLS" then e~keepCalls = rest = 1
      when "CHANGE" then do; f = .OcRecording~split(rest); if f~items \= 4 then raise syntax 88.900 array("CHANGE takes four fields"); e~change(f[1], f[2], f[3], f[4]); end
      when "FAULT" then e~fault(.OcRecording~split(rest))
      when "SOURCE" then source = .OcRecording~plain(rest)
      otherwise raise syntax 88.900 array("no line begins with" k)
    end
  end
  if source == .nil then raise syntax 88.900 array("there is no SOURCE")
  w = .OcWriter~new(most); e~writer = w; r = e~run(source, mode)
  return w~text
not:
  c = condition("O"); why = c~message; if c~additional~isA(.array) then if c~additional~items > 0 then why = c~additional[1]
  if why == .nil then why = c~errortext
  return "OBJC_NOT_RUN/1" || "0a"x || "WHY" .OcRecording~coded(why) || "0a"x

/* for the one who asks */
::class OcRequest public
::constant module_version "0.5"
::constant module_lastChanged "2026-12-24"
::attribute mode
::attribute until
::attribute steps
::attribute bytes
::attribute calls
::method init
  expose source changes faults
  use strict arg source
  self~mode = ""; self~until = ""; self~steps = ""; self~bytes = ""; self~calls = .false; changes = .array~new; faults = .array~new
::method change
  expose changes
  use strict arg step, function, variable, value
  changes~append(.array~of(step, function, variable, value))
::method fault
  expose faults
  faults~append(arg(1, "A"))
::method string
  expose source changes faults
  b = .array~of("OBJC_RUN/1")
  if self~mode \== "" then b~append("MODE" self~mode)
  if self~until \== "" then b~append("UNTIL" self~until)
  if self~steps \== "" then b~append("STEPS" self~steps)
  if self~bytes \== "" then b~append("BYTES" self~bytes)
  if self~calls then b~append("CALLS 1")
  do c over changes; b~append("CHANGE" .OcRecording~fields(c)); end
  do c over faults; b~append("FAULT" .OcRecording~fields(c)); end
  b~append("SOURCE" .OcRecording~coded(source))
  return b~toString("L", "0a"x) || "0a"x

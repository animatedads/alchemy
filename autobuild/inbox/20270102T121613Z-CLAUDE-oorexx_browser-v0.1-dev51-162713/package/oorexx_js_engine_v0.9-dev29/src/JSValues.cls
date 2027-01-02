/* Rexxmas - a JavaScript engine written entirely in ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).
   JSValues.cls - JS value objects and conversion helpers.

   Every JavaScript value in Rexxmas is an ooRexx object, and the
   operator methods live on the value classes themselves: in ooRexx
   C = A + B is C = A~"+"(B), so JS coercion semantics are defined
   here, once, and both the evaluator and ooRexx host code get them
   by sending operator messages. From ooRexx you can literally write
   jsA + jsB, jsA = jsB (JS loose equality), jsA == jsB (strict), -jsA, \jsA and get JavaScript behaviour. Comparison operators
   return JSBoolean objects, so host code writes (jsA < jsB)~value
   in an ooRexx IF. */

::class JSValue public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
/* Boundary helper: wrap a plain ooRexx value as a JS value.
   Needed because "5" + jsNumber(3) is Rexx String arithmetic, not JS coercion; .JSValue~wrap("5") + jsNumber(3) is JS. */
::method wrap class unguarded
  use strict arg o
  return .JSConvert~ensureValue(o)
::method jsType unguarded
  return "value"
::method isObject unguarded
  return 0

/* Generated-id method dispatch also reaches primitives: the
   evaluator sends obj~jsmethod<...> to a JSString/JSNumber when JS
   calls a prototype method on it, and UNKNOWN routes it through
   the single dispatch registry. Anything else is a plain ooRexx
   method-not-found. JSObject overrides this with the full
   convenience dispatch. */
::method unknown unguarded
  use strict arg msg, args
  if left(msg, 8) = "JSMETHOD" then do
    if .environment~hasIndex("REXXMAS.DISPATCH") then do
      dispatchClass = .environment["REXXMAS.DISPATCH"]
      return dispatchClass~dispatchById(self, lower(msg), args)
    end
  end
  raised = .array~of(msg)
  raise syntax 97.1 additional (raised)

::method jsObjId unguarded
  return ""

/* ---- operator methods: JavaScript semantics ---- */

::method "+" unguarded
  use arg other
  if arg() = 0 then return .JSNumber~new(.JSConvert~toNumber(self))
  return .JSConvert~addValues(self, .JSConvert~ensureValue(other))

::method "-" unguarded
  use arg other
  if arg() = 0 then return .JSNumber~new(.JSConvert~negate(.JSConvert~toNumber(self)))
  return .JSConvert~numericBinary("-", self, .JSConvert~ensureValue(other))

::method "*" unguarded
  use strict arg other
  return .JSConvert~numericBinary("*", self, .JSConvert~ensureValue(other))

::method "/" unguarded
  use strict arg other
  return .JSConvert~numericBinary("/", self, .JSConvert~ensureValue(other))

/* JS % is remainder (sign of dividend). ooRexx % is integer division
   and // is remainder; on JS values both mean JS remainder. */
::method "%" unguarded
  use strict arg other
  return .JSConvert~numericBinary("%", self, .JSConvert~ensureValue(other))

::method "//" unguarded
  use strict arg other
  return .JSConvert~numericBinary("%", self, .JSConvert~ensureValue(other))

::method "**" unguarded
  use strict arg other
  return .JSConvert~numericBinary("**", self, .JSConvert~ensureValue(other))

::method "=" unguarded
  use strict arg other
  return .JSConvert~bool(.JSConvert~looseEqual(self, .JSConvert~ensureValue(other)))

::method "\=" unguarded
  use strict arg other
  return .JSConvert~bool(\.JSConvert~looseEqual(self, .JSConvert~ensureValue(other)))

::method "<>" unguarded
  use strict arg other
  return .JSConvert~bool(\.JSConvert~looseEqual(self, .JSConvert~ensureValue(other)))

::method "><" unguarded
  use strict arg other
  return .JSConvert~bool(\.JSConvert~looseEqual(self, .JSConvert~ensureValue(other)))

::method "==" unguarded
  use strict arg other
  return .JSConvert~bool(.JSConvert~strictEqual(self, .JSConvert~ensureValue(other)))

::method "\==" unguarded
  use strict arg other
  return .JSConvert~bool(\.JSConvert~strictEqual(self, .JSConvert~ensureValue(other)))

::method "<" unguarded
  use strict arg other
  return .JSConvert~bool(.JSConvert~relational("<", self, .JSConvert~ensureValue(other)))

::method ">" unguarded
  use strict arg other
  return .JSConvert~bool(.JSConvert~relational(">", self, .JSConvert~ensureValue(other)))

::method "<=" unguarded
  use strict arg other
  return .JSConvert~bool(.JSConvert~relational("<=", self, .JSConvert~ensureValue(other)))

::method ">=" unguarded
  use strict arg other
  return .JSConvert~bool(.JSConvert~relational(">=", self, .JSConvert~ensureValue(other)))

::method "\>" unguarded
  use strict arg other
  return .JSConvert~bool(\.JSConvert~relational(">", self, .JSConvert~ensureValue(other)))

::method "\<" unguarded
  use strict arg other
  return .JSConvert~bool(\.JSConvert~relational("<", self, .JSConvert~ensureValue(other)))

::method "\" unguarded
  return .JSConvert~bool(\.JSConvert~truthy(self))

::method "&" unguarded
  use strict arg other
  o = .JSConvert~ensureValue(other)
  if .JSConvert~truthy(self) then return .JSConvert~bool(.JSConvert~truthy(o))
  return .JSBoolean~false

::method "|" unguarded
  use strict arg other
  o = .JSConvert~ensureValue(other)
  if .JSConvert~truthy(self) then return .JSBoolean~true
  return .JSConvert~bool(.JSConvert~truthy(o))

::method "&&" unguarded
  use strict arg other
  o = .JSConvert~ensureValue(other)
  a = .JSConvert~truthy(self)
  b = .JSConvert~truthy(o)
  return .JSConvert~bool(a \= b)

/* ooRexx concatenation operators: JS string conversion of both sides. */
::method "||" unguarded
  use strict arg other
  o = .JSConvert~ensureValue(other)
  return .JSString~new(.JSConvert~toStringJS(self) || .JSConvert~toStringJS(o))

::method " " unguarded
  use strict arg other
  o = .JSConvert~ensureValue(other)
  return .JSString~new(.JSConvert~toStringJS(self) || " " || .JSConvert~toStringJS(o))

::method "" unguarded
  use strict arg other
  o = .JSConvert~ensureValue(other)
  return .JSString~new(.JSConvert~toStringJS(self) || .JSConvert~toStringJS(o))

/* what a part of an optional chain gives to the next part when nothing more is done */
::class JSSkipped public subclass JSValue
::method instance class unguarded
  expose one
  if \var("one") then one = self~new
  return one

::class JSNumber public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
/* Signed zero: ooRexx decimal normalises -0 away, so the sign of
   zero is an explicit flag. Internally the raw numeric encoding
   "-0" (like "NaN"/"Infinity") carries it through JSConvert
   helpers; JSNumber~new("-0") sets the flag and stores val = 0.
   String(-0) is "0" (formatNumber), Object.is sees the flag. */
/* the number x, which is finite and no -0; small whole ones are made once */
::method of class unguarded
  expose small
  use strict arg x
  if length(x) < 4 then if datatype(x, "W") then if x >= 0 then do
    if \var("small") then small = .array~new(1000)
    i = x + 1
    if \small~hasIndex(i) then small[i] = self~new(x % 1)
    return small[i]
  end
  return self~new(x)
::method init unguarded
  expose val negZero
  use arg val, negZeroArg = 0
  negZero = 0
  if val == "-0" then do
    val = 0
    negZero = 1
  end
  else if negZeroArg then do
    if val = 0 then negZero = 1
  end
::method value unguarded
  expose val
  return val
::method isNegZero unguarded
  expose negZero
  return negZero
::method jsType unguarded
  return "number"
::method string unguarded
  expose val
  return .JSConvert~formatNumber(val)

/* BigInt primitive: arbitrary-precision integer stored as a
   canonical decimal string (ooRexx arithmetic with enough
   numeric digits carries it exactly beyond 2^53). */
::class JSBigInt public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose val
  use strict arg raw
  val = .JSBigInt~canonical(raw)
::method canonical class unguarded
  use strict arg raw
  s = strip(raw)
  sign = ""
  if left(s, 1) = "-" then do
    sign = "-"
    s = substr(s, 2)
  end
  else if left(s, 1) = "+" then s = substr(s, 2)
  do while length(s) > 1
    if left(s, 1) \= "0" then leave
    s = substr(s, 2)
  end
  if s == "" then s = "0"
  if s == "0" then sign = ""
  return sign || s
::method value unguarded
  expose val
  return val
::method jsType unguarded
  return "bigint"
::method string unguarded
  expose val
  return val
/* Unary + on BigInt is a TypeError in JS; binary + via addValues. */
::method "+" unguarded
  use arg other
  if arg() = 0 then .JSConvert~throwType("Cannot convert a BigInt value to a number")
  return .JSConvert~addValues(self, .JSConvert~ensureValue(other))
::method "-" unguarded
  use arg other
  if arg() = 0 then return .JSBigInt~new(.JSConvert~bigIntNegate(self~value))
  return .JSConvert~numericBinary("-", self, .JSConvert~ensureValue(other))

::class JSString public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose val
  use strict arg val
::method value unguarded
  expose val
  return val
::method jsType unguarded
  return "string"
/* .nil for text that is all ASCII: there one byte is one unit of JavaScript */
::method map unguarded
  expose val map
  if \var("map") then map = .JSText~newMap(val)
  return map
::method units unguarded
  expose val
  map = self~map
  if map~identityHash == .nil~identityHash then return length(val)
  return map~units
::method string unguarded
  expose val
  return val

/* TEXT. A string holds UTF-8, as the rest of this program does; JavaScript counts in units of
   UTF-16: one for a letter of the first 65536, two for the others. Nearly all text of a script is
   ASCII, where both are the same. For the rest a map tells which unit is where. Half of such a
   pair, when a script cuts one, is kept in three bytes (WTF-8) and joined again when its other
   half comes behind it. */
::class JSText public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::constant ASCII (xrange("00"x, "7f"x))
::constant KINDS (copies("a", 128) || copies("c", 64) || copies("b", 48) || copies("d", 16))     /* plain, within, first of 2 or 3, first of 4 */
::constant WHITE ("090a0b0c0d20"x)
::method newMap class unguarded
  use strict arg s
  if verify(s, self~ASCII) = 0 then return .nil
  return .JSTextMap~new(s, translate(s, self~KINDS))
/* the same for a plain ooRexx string; the last one is remembered */
::method mapOf class unguarded
  expose last lastMap
  use strict arg s
  if \var("last") then last = .nil
  if s~identityHash == last~identityHash then return lastMap
  map = .JSText~newMap(s)
  last = s
  lastMap = map
  return map
::method units class unguarded
  use strict arg s
  map = .JSText~mapOf(s)
  if map~identityHash == .nil~identityHash then return length(s)
  return map~units
/* byte offset for a unit, and the other way round */
::method toByte class unguarded
  use strict arg s, unit
  map = .JSText~mapOf(s)
  if map~identityHash == .nil~identityHash then return unit
  return map~byteAt(unit)
::method toUnit class unguarded
  use strict arg s, byte
  map = .JSText~mapOf(s)
  if map~identityHash == .nil~identityHash then return byte
  return map~unitAt(byte)
/* the part from unit a up to unit b, which is not in it */
::method part class unguarded
  use strict arg s, a, b
  map = .JSText~mapOf(s)
  if map~identityHash == .nil~identityHash then return substr(s, a + 1, max(0, min(b, length(s)) - a))
  return map~part(a, b)
/* one unit, or one character, as UTF-8 */
::method encode class unguarded
  use strict arg n
  if n < 128 then return d2c(n)
  if n < 2048 then return d2c(192 + n % 64) || d2c(128 + n // 64)
  if n < 65536 then return d2c(224 + n % 4096) || d2c(128 + n % 64 // 64) || d2c(128 + n // 64)
  return d2c(240 + n % 262144) || d2c(128 + n % 4096 // 64) || d2c(128 + n % 64 // 64) || d2c(128 + n // 64)
::method code class unguarded                  /* the character whose first byte stands at offset at */
  use strict arg s, at
  b = c2d(substr(s, at + 1, 1))
  select
    when b < 192 then return b
    when b < 224 then return b // 32 * 64 + c2d(substr(s, at + 2, 1, "80"x)) // 64
    when b < 240 then return (b // 16 * 64 + c2d(substr(s, at + 2, 1, "80"x)) // 64) * 64 + c2d(substr(s, at + 3, 1, "80"x)) // 64
    otherwise return ((b // 8 * 64 + c2d(substr(s, at + 2, 1, "80"x)) // 64) * 64 + c2d(substr(s, at + 3, 1, "80"x)) // 64) * 64 + c2d(substr(s, at + 4, 1, "80"x)) // 64
  end
/* two texts one after the other; halves of a pair that meet become one character */
::method join class unguarded
  use strict arg a, b
  if left(b, 1) \== "ed"x then return a || b
  if length(a) < 3 then return a || b
  if \.JSText~isHalf(right(a, 3), "a0"x, "af"x) | \.JSText~isHalf(left(b, 3), "b0"x, "bf"x) then return a || b
  cp = 65536 + (.JSText~code(right(a, 3), 0) - 55296) * 1024 + .JSText~code(left(b, 3), 0) - 56320
  return left(a, length(a) - 3) || .JSText~encode(cp) || substr(b, 4)
::method isHalf class private unguarded
  use strict arg three, low, high
  return left(three, 1) == "ed"x & substr(three, 2, 1) >>= low & substr(three, 2, 1) <<= high
::method mend class unguarded                  /* all such pairs within a text */
  use strict arg s
  p = pos("ed"x, s)
  if p = 0 then return s
  out = .MutableBuffer~new(, length(s))
  at = 1
  do while p > 0
    if .JSText~isHalf(substr(s, p, 3), "a0"x, "af"x) then if .JSText~isHalf(substr(s, p + 3, 3), "b0"x, "bf"x) then do
      out~append(substr(s, at, p - at), .JSText~join(substr(s, p, 3), substr(s, p + 3, 3)))
      at = p + 6
      p = p + 5
    end
    p = pos("ed"x, s, p + 1)
  end
  return out~append(substr(s, at))~string
/* the other way: each character above the first 65536 as its two halves, for a regular expression that looks for halves */
::method apart class unguarded
  use strict arg s
  p = verify(s, xrange("f0"x, "f4"x), "M")
  if p = 0 then return s
  out = .MutableBuffer~new(, length(s) + 64)
  at = 1
  do while p > 0
    out~append(substr(s, at, p - at))
    at = p
    if length(s) < p + 3 then leave
    cp = .JSText~code(s, p - 1) - 65536
    out~append(.JSText~encode(55296 + cp % 1024), .JSText~encode(56320 + cp // 1024))
    at = p + 4
    p = verify(s, xrange("f0"x, "f4"x), "M", at)
  end
  return out~append(substr(s, at))~string
/* bytes as JavaScript has them in a "binary" string, one unit each, and back; .nil when a unit is above 255 */
::method fromBytes class unguarded
  use strict arg bytes
  if verify(bytes, self~ASCII) = 0 then return bytes
  out = .MutableBuffer~new(, length(bytes) * 2)
  i = 1
  do forever
    k = verify(bytes, self~ASCII, "N", i)
    if k = 0 then leave
    b = c2d(substr(bytes, k, 1))
    out~append(substr(bytes, i, k - i), d2c(192 + b % 64), d2c(128 + b // 64))
    i = k + 1
  end
  out~append(substr(bytes, i))
  return out~string
::method toBytes class unguarded
  use strict arg s
  if verify(s, self~ASCII) = 0 then return s
  out = .MutableBuffer~new(, length(s))
  i = 1
  do forever
    k = verify(s, self~ASCII, "N", i)
    if k = 0 then leave
    b = c2d(substr(s, k, 1))
    if b < 194 | b > 195 then return .nil
    out~append(substr(s, i, k - i), d2c(b // 4 * 64 + c2d(substr(s, k + 1, 1)) // 64))
    i = k + 2
  end
  out~append(substr(s, i))
  return out~string
/* white space at the ends, all that JavaScript counts as such. where: B, L or T */
::method trim class unguarded
  use strict arg s, where
  do until s == before
    before = s
    s = strip(s, where, self~WHITE)
    if s == "" then return s
    if where \== "T" then do n = 2 to 3
      if left(s, 1) >>= "c2"x then if .JSText~isWhite(left(s, n)) then s = substr(s, n + 1)
    end
    if where \== "L" then do n = 2 to 3
      if right(s, 1) >>= "80"x then if .JSText~isWhite(right(s, n)) then s = left(s, length(s) - n)
    end
  end
  return s
::method isWhite class private unguarded
  use strict arg c
  return wordpos(c2x(c), "C2A0 E19A80 E28080 E28081 E28082 E28083 E28084 E28085 E28086 E28087 E28088 E28089 E2808A E280A8 E280A9 E280AF E2819F E38080 EFBBBF") > 0

/* Where the units of one text are. kinds says of each byte what it is, so that counting is left
   to ooRexx: units = first bytes, and one more for each character of four bytes. */
::class JSTextMap public
::constant STEP 1024
::method init unguarded
  expose s kinds size units steps lastUnit lastByte
  use strict arg s, kinds
  size = length(s)
  units = size - countstr("c", kinds) + countstr("d", kinds)
  lastUnit = 0
  lastByte = 0
  steps = .array~of(0)                         /* units before each 1024 bytes */
  if size > self~STEP then do at = 0 to size - self~STEP by self~STEP
    piece = substr(kinds, at + 1, self~STEP)
    steps~append(steps~lastItem + self~STEP - countstr("c", piece) + countstr("d", piece))
  end
::method units unguarded
  expose units
  return units
::method unitAt unguarded
  expose kinds size steps
  use strict arg byte
  byte = min(max(byte, 0), size)
  k = byte % self~STEP
  if k >= steps~items then k = steps~items - 1
  piece = substr(kinds, k * self~STEP + 1, byte - k * self~STEP)
  return steps[k + 1] + length(piece) - countstr("c", piece) + countstr("d", piece)
/* the byte where the character of this unit begins; half says whether the unit is its second one */
::method byteAt unguarded
  expose half
  use strict arg unit
  parse value self~find(unit) with byte half
  return byte
::method find private unguarded
  expose kinds size units steps lastUnit lastByte
  use strict arg unit
  if unit <= 0 then return "0 0"
  if unit >= units then return size "0"
  if unit = lastUnit then return lastByte "0"
  if unit = lastUnit + 1 then do               /* the one after the last: scripts go from letter to letter */
    b = lastByte
    u = lastUnit
  end
  else do
    lo = 1
    hi = steps~items
    do while lo < hi
      mid = (lo + hi + 1) % 2
      if steps[mid] <= unit then lo = mid
      else hi = mid - 1
    end
    if steps[lo] > unit then lo = max(1, lo - 1)
    b = (lo - 1) * self~STEP
    u = steps[lo]
  end
  do while u < unit
    n = unit - u
    piece = substr(kinds, b + 1, n)
    k = pos("d", piece)
    if k = 1 then do
      if n = 1 then return b "1"
      u = u + 2
      b = b + 4
      iterate
    end
    if k > 1 then piece = left(piece, k - 1)
    u = u + length(piece) - countstr("c", piece)
    b = b + length(piece)
  end
  k = verify(kinds, "c", "N", b + 1)           /* past the rest of the character before */
  if k = 0 then b = size
  else b = k - 1
  lastUnit = unit
  lastByte = b
  return b "0"
::method codeAt unguarded                      /* as charCodeAt */
  expose s kinds
  use strict arg unit
  parse value self~find(unit) with b second
  if second then return 56320 + .JSText~code(s, b) // 1024
  if substr(kinds, b + 1, 1) == "d" then return 55296 + (.JSText~code(s, b) - 65536) % 1024
  return .JSText~code(s, b)
::method part unguarded
  expose s units
  use strict arg a, b
  a = min(max(a, 0), units)
  b = min(b, units)
  if b <= a then return ""
  parse value self~find(a) with from cutFirst
  parse value self~find(b) with to cutLast
  out = ""
  if cutFirst then do
    out = .JSText~encode(56320 + .JSText~code(s, from) // 1024)
    from = from + 4
  end
  if to > from then out = out || substr(s, from + 1, to - from)
  if cutLast then if to >= from then out = out || .JSText~encode(55296 + (.JSText~code(s, to) - 65536) % 1024)
  return out

::class JSBoolean public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose val
  use strict arg val
  if val then val = 1
  else val = 0
::method value unguarded
  expose val
  return val
::method jsType unguarded
  return "boolean"
::method string unguarded
  expose val
  if val then return "true"
  return "false"
::method true class unguarded
  expose trueInstance
  if \var("trueInstance") then trueInstance = .JSBoolean~new(1)
  return trueInstance
::method false class unguarded
  expose falseInstance
  if \var("falseInstance") then falseInstance = .JSBoolean~new(0)
  return falseInstance

::class JSNull public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method jsType unguarded
  return "null"
::method string unguarded
  return "null"
::method instance class unguarded
  expose onlyInstance
  if \var("onlyInstance") then onlyInstance = .JSNull~new
  return onlyInstance

::class JSUndefined public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method jsType unguarded
  return "undefined"
::method string unguarded
  return "undefined"
::method instance class unguarded
  expose onlyInstance
  if \var("onlyInstance") then onlyInstance = .JSUndefined~new
  return onlyInstance

/* Symbol primitive. Each Symbol() is a unique ooRexx object;
   identity is the equality. Symbol.for uses a global registry;
   well-known symbols are singletons. Symbol-keyed properties are
   stored under an encoded storage key (see JSConvert~storageKey)
   so the exact-case string property tables keep working, with
   the symbol object recoverable from the id registry. */
::class JSSymbol public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose desc hasDesc symId
  use arg descArg = .nil
  if descArg~identityHash == .nil~identityHash then do
    desc = ""
    hasDesc = 0
  end
  else do
    desc = descArg
    hasDesc = 1
  end
  symId = .JSSymbol~nextId(self)
::method jsType unguarded
  return "symbol"
::method description unguarded
  expose desc hasDesc
  if \hasDesc then return .nil
  return desc
::method symId unguarded
  expose symId
  return symId
::method string unguarded
  expose desc
  return "Symbol("desc")"
::method nextId class unguarded
  expose counter byId
  use strict arg sym
  if \var("counter") then do
    counter = 0
    byId = .table~new
  end
  counter = counter + 1
  byId[counter] = sym
  return counter
::method byId class unguarded
  expose byId
  use strict arg id
  if \var("byId") then return .nil
  if byId~hasIndex(id) then return byId[id]
  return .nil
::method forKey class unguarded
  expose registry
  use strict arg key
  if \var("registry") then registry = .table~new
  if registry~hasIndex(key) then return registry[key]
  sym = .JSSymbol~new(key)
  registry[key] = sym
  return sym
::method registeredKey class unguarded
  expose registry
  use strict arg sym
  if \var("registry") then return .nil
  sup = registry~supplier
  do while sup~available
    if sup~item~identityHash == sym~identityHash then return sup~index
    sup~next
  end
  return .nil
::method wellKnown class unguarded
  expose known
  use strict arg name
  if \var("known") then known = .table~new
  if known~hasIndex(name) then return known[name]
  sym = .JSSymbol~new("Symbol."name)
  known[name] = sym
  return sym

/* Sparse-array hole sentinel. A hole is not undefined: it is the
   absence of a property, so `1 in [1,,3]` is false and iteration
   methods that check presence skip it, while for-of/spread yield
   undefined for it. Never exposed to JS code as a value. */
::class JSHole public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method jsType unguarded
  return "hole"
::method string unguarded
  return ""
::method instance class unguarded
  expose onlyInstance
  if \var("onlyInstance") then onlyInstance = .JSHole~new
  return onlyInstance

/* Conversion and arithmetic helpers used by the operator methods,
   the evaluator and the builtins. */
::class JSConvert public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"

::method num class unguarded
  use strict arg x
  return .JSNumber~new(x)

::method str class unguarded
  use strict arg x
  return .JSString~new(x)

::method bool class unguarded
  use strict arg x
  if x then return .JSBoolean~true
  return .JSBoolean~false

::method undefined class unguarded
  return .JSUndefined~instance

::method hole class unguarded
  return .JSHole~instance

::method isHole class unguarded
  use strict arg v
  return v~isA(.JSHole)

/* Raw numeric encoding: numbers, "NaN", "Infinity", "-Infinity",
   and "-0" for negative zero. */
::method isNegZeroRaw class unguarded
  use strict arg x
  return x == "-0"

/* Sign for zero-result rules: +0 counts as positive. */
::method signForZero class unguarded
  use strict arg x
  if x == "-0" then return -1
  if x = "-Infinity" then return -1
  numeric digits 17
  if x < 0 then return -1
  return 1

::method numericSign class unguarded
  use strict arg x
  if x == "-0" then return -1
  if x = "-Infinity" then return -1
  if x = "Infinity" then return 1
  if x = "NaN" then return 0
  numeric digits 17
  if x < 0 then return -1
  if x > 0 then return 1
  return 0

::method null class unguarded
  return .JSNull~instance

/* Throw a JS TypeError from conversion code, catchable in JS.
   Uses the registered interpreter to build the error object. */
::method throwRange class unguarded
  use strict arg message
  if .environment~hasIndex("REXXMAS.INTERPRETER") then do
    interp = .environment["REXXMAS.INTERPRETER"]
    if interp~identityHash \== .nil~identityHash then do
      raised = .array~of(interp~makeError("RangeError", message))
      raise syntax 93.900 additional (raised)
    end
  end
  raised = .array~of("RangeError: "message)
  raise syntax 93.900 additional (raised)

::method throwType class unguarded
  use strict arg message
  if .environment~hasIndex("REXXMAS.INTERPRETER") then do
    interp = .environment["REXXMAS.INTERPRETER"]
    if interp~identityHash \== .nil~identityHash then do
      raised = .array~of(interp~makeError("TypeError", message))
      raise syntax 93.900 additional (raised)
    end
  end
  raised = .array~of("TypeError: "message)
  raise syntax 93.900 additional (raised)

/* Property storage keys: JS property keys are strings or symbols.
   Internally both become ooRexx strings for the property tables:
   a symbol encodes as 01x"RexxmasSymbol:<id>", and a literal
   string key starting with 01x escapes as 01x"RexxmasString:"
   followed by the original, so the two can never collide. */
::method storageKey class unguarded
  use strict arg key
  if key~isA(.JSSymbol) then return "01"x"RexxmasSymbol:"key~symId
  if left(key, 1) == "01"x then return "01"x"RexxmasString:"key
  return key

::method isSymbolStorageKey class unguarded
  use strict arg skey
  return left(skey, 15) == "01"x"RexxmasSymbol:"

::method decodeKey class unguarded
  use strict arg skey
  if left(skey, 15) == "01"x"RexxmasSymbol:" then do
    return .JSSymbol~byId(substr(skey, 16))
  end
  if left(skey, 15) == "01"x"RexxmasString:" then return substr(skey, 16)
  return skey

::method isObject class unguarded
  use strict arg v
  return v~isObject

::method isCallable class unguarded
  use strict arg v
  if \v~isObject then return 0
  return v~jsClassName = "Function"

::method typeOf class unguarded
  use strict arg v
  if v~isObject then do
    if v~jsClassName = "Function" then return "function"
    if v~hasMethod("PROXYTARGET") then return .JSConvert~typeOf(v~proxyTarget)
    return "object"
  end
  if v~isA(.JSNull) then return "object"
  return v~jsType

::method truthy class unguarded
  use strict arg v
  if v~isA(.JSUndefined) then return 0
  if v~isA(.JSNull) then return 0
  if v~isA(.JSBoolean) then return v~value
  if v~isA(.JSNumber) then do
    if v~value = "NaN" then return 0
    return v~value \= 0
  end
  if v~isA(.JSString) then return v~value \== ""
  if v~isA(.JSBigInt) then return v~value \== "0"
  return 1

::method ensureValue class unguarded
  use strict arg o
  if o~isA(.JSValue) then return o
  return .JSConvert~fromRexx(o)

/* ToPrimitive. If an interpreter is registered it may call JS
   valueOf/toString; otherwise a safe default conversion is used. */
::method toPrimitive class unguarded
  use strict arg v, hint = "default"
  if \v~isObject then return v
  if .environment~hasIndex("REXXMAS.INTERPRETER") then do
    interp = .environment["REXXMAS.INTERPRETER"]
    if interp~identityHash \== .nil~identityHash then return interp~toPrimitive(v, hint)
  end
  return .JSConvert~defaultPrimitive(v, hint)

::method defaultPrimitive class unguarded
  use strict arg v, hint = "default"
  if v~jsClassName = "Array" then return .JSString~new(.JSConvert~arrayJoin(v, ","))
  if v~jsClassName = "Function" then if v~nativeName~identityHash \== .nil~identityHash then return .JSString~new("function "v~fname"() { [native code] }")
  if v~jsClassName = "Function" then return .JSString~new(v~asText)
  if v~jsClassName = "Error" then do
    nm = v~jsGet("name")
    msg = v~jsGet("message")
    return .JSString~new(.JSConvert~toStringPrimitive(nm)": ".JSConvert~toStringPrimitive(msg))
  end
  if v~jsClassName = "String" then return v~jsGet("[[PrimitiveValue]]")
  if v~jsClassName = "Number" then return v~jsGet("[[PrimitiveValue]]")
  if v~jsClassName = "Boolean" then return v~jsGet("[[PrimitiveValue]]")
  if v~jsClassName = "BigInt" then return v~jsGet("[[PrimitiveValue]]")
  if v~jsClassName = "RegExp" then do
    src = v~jsGet("source")
    flg = v~jsGet("flags")
    return .JSString~new("/".JSConvert~toStringPrimitive(src)"/".JSConvert~toStringPrimitive(flg))
  end
  return .JSString~new("[object "v~jsClassName"]")

::method arrayJoin class unguarded
  use strict arg arr, sep
  parts = .array~new
  do e over arr~getElems
    if e~isA(.JSHole) then parts~append("")
    else if e~isA(.JSUndefined) then parts~append("")
    else if e~isA(.JSNull) then parts~append("")
    else parts~append(.JSConvert~toStringJS(e))
  end
  out = parts~toString("L", sep)
  if pos("ed"x, out) > 0 then out = .JSText~mend(out)
  return out

::method toNumber class unguarded
  use strict arg v
  p = .JSConvert~toPrimitive(v, "number")
  return .JSConvert~toNumberPrimitive(p)

::method toStringJS class unguarded
  use strict arg v
  p = .JSConvert~toPrimitive(v, "string")
  return .JSConvert~toStringPrimitive(p)

::method toNumberPrimitive class unguarded
  use strict arg v
  if v~isA(.JSNumber) then do
    if v~isNegZero then return "-0"
    return v~value
  end
  if v~isA(.JSBoolean) then return v~value
  if v~isA(.JSNull) then return 0
  if v~isA(.JSUndefined) then return "NaN"
  if v~isA(.JSString) then return .JSConvert~stringToNumber(v~value)
  if v~isA(.JSSymbol) then .JSConvert~throwType("Cannot convert a Symbol value to a number")
  if v~isA(.JSBigInt) then .JSConvert~throwType("Cannot convert a BigInt value to a number")
  return "NaN"

::method stringToNumber class unguarded
  use strict arg s
  t = strip(s)
  if t == "" then return 0
  if t = "Infinity" then return "Infinity"
  if t = "+Infinity" then return "Infinity"
  if t = "-Infinity" then return "-Infinity"
  if length(t) > 2 then do
    p = substr(t, 1, 2)
    if p = "0x" then return .JSConvert~hexToNumber(substr(t, 3))
    if p = "0X" then return .JSConvert~hexToNumber(substr(t, 3))
    if p = "0b" | p = "0B" then do
      if verify(substr(t, 3), "01") > 0 then return "NaN"
      return .JSConvert~hexToNumber(b2x(substr(t, 3)))
    end
    if p = "0o" | p = "0O" then do
      if verify(substr(t, 3), "01234567") > 0 then return "NaN"
      bits = ""
      do i = 3 to length(t)
        bits = bits || substr(x2b(substr(t, i, 1)), 2)
      end
      return .JSConvert~hexToNumber(b2x(bits))
    end
  end
  if datatype(t, "N") then do
    numeric digits 17
    n = t + 0
    if abs(n) > 9007199254740992 then return .JSConvert~settle(t)
    if n = 0 then do
      if left(t, 1) = "-" then return "-0"
    end
    return n
  end
  return "NaN"

::method hexToNumber class unguarded
  use strict arg h
  if h == "" then return "NaN"
  if \datatype(h, "X") then return "NaN"
  numeric digits max(17, length(h) * 2)
  return .JSConvert~settle(x2d(h))

/* A number as JavaScript writes it: the fewest digits that give the same number of 53 bits. */
::method formatNumber class unguarded
  use strict arg x
  if x == "-0" then return "0"
  if x = "NaN" then return "NaN"
  if x = "Infinity" then return "Infinity"
  if x = "-Infinity" then return "-Infinity"
  numeric digits 17
  n = x + 0
  if n = 0 then return "0"
  if pos("E", n) = 0 then if length(n) < 16 then if abs(n) >= 0.000001 then do
    if pos(".", n) = 0 then return n
    return strip(strip(n, "T", "0"), "T", ".")           /* 1.25 - 0.25 is 1.00 here, and 1 for a script */
  end
  sign = ""
  if n < 0 then sign = "-"
  parse value .JSConvert~digitsOf(abs(n)) with digits point
  if length(digits) > 15 then if point > -300 then parse value .JSConvert~digitsOf(.JSConvert~shortest(digits || "E" || (point - length(digits)))) with digits point
  count = length(digits)
  select
    when point > 21 | point < -5 then do
      out = left(digits, 1)
      if count > 1 then out = out"."substr(digits, 2)
      if point > 0 then return sign || out || "e+" || (point - 1)
      return sign || out || "e" || (point - 1)
    end
    when point >= count then return sign || digits || copies("0", point - count)
    when point > 0 then return sign || left(digits, point)"."substr(digits, point + 1)
    otherwise return sign"0."copies("0", -point)digits
  end
/* a number above 0 -> its digits without zeros at the ends, and the place of its point: 0.DIGITS times 10 ** point */
::method digitsOf class unguarded
  use strict arg n
  parse var n mantissa "E" power
  if power == "" then power = 0
  parse var mantissa whole "." part
  digits = whole || part
  point = length(whole) + power
  lead = verify(digits, "0")
  if lead = 0 then return "0 1"
  return strip(substr(digits, lead), "T", "0") point - lead + 1
/* a number above 0 -> M E, the number of 53 bits next to it is M * 2 ** E */
::method binary class unguarded
  use strict arg n
  numeric digits 60
  parse value .JSConvert~digitsOf(n) with . point
  e = trunc((point - 1) * 3.321928095) - 52
  q = n / (2 ** e)
  do while q >= 9007199254740992
    q = q / 2
    e = e + 1
  end
  do while q < 4503599627370496
    q = q * 2
    e = e - 1
  end
  if e < -1074 then do
    q = q / (2 ** (-1074 - e))
    e = -1074
  end
  m = trunc(q)
  rest = q - m
  if rest > 0.5 then m = m + 1
  else if rest = 0.5 then m = m + m // 2
  if m = 9007199254740992 then return 4503599627370496 (e + 1)
  return m e
::method shortest class unguarded
  use strict arg n
  numeric digits 60
  bits = .JSConvert~binary(n)
  parse var bits m e
  exact = m * (2 ** e)
  do wide = 15 to 16
    short = .JSConvert~cut(exact, wide)
    if .JSConvert~binary(short) == bits then return short
  end
  return .JSConvert~cut(exact, 17)
::method cut class private unguarded
  use strict arg n, wide
  numeric digits wide
  return n + 0
/* x op y when the result has more than 53 bits: what a number of 53 bits keeps of it. Whole to the last digit up
   to 2 ** 70, for the operators that take the low 32 bits. */
::method large class unguarded
  use strict arg op, x, y
  numeric digits 60
  select case op
    when "*" then r = x * y
    when "+" then r = x + y
    when "-" then r = x - y
    otherwise r = x / y
  end
  return .JSConvert~settle(r)
::method remainder class unguarded
  use strict arg x, y
  numeric digits 700
  if abs(x) > 9007199254740992 then do
    parse value .JSConvert~binary(abs(x)) with m e
    whole = m * (2 ** e)
    if x < 0 then x = -whole
    else x = whole
  end
  return x // y
::method settle class unguarded
  use strict arg r
  numeric digits 60
  if abs(r) <= 9007199254740992 then return r
  sign = ""
  if r < 0 then sign = "-"
  if abs(r) >= 1.797693134862315807E+308 then return sign"Infinity"
  parse value .JSConvert~binary(abs(r)) with m e
  if e < 18 then return sign || (m * (2 ** e))
  exact = m * (2 ** e)
  numeric digits 17
  return sign || (exact + 0)
/* the whole number that x stands for, modulo 2 ** 32 */
::method low32 class unguarded
  use strict arg x
  numeric digits 17
  if abs(x) <= 9007199254740992 then return trunc(x) // 4294967296
  parse value .JSConvert~binary(abs(x)) with m e
  if e >= 32 then return 0
  numeric digits 40
  r = (m * (2 ** e)) // 4294967296
  if x < 0 then return -r
  return r
/* toFixed: from the number of 53 bits, halves go up */
::method fixed class unguarded
  use strict arg x, places
  numeric digits 400
  if x = 0 then a = 0
  else do
    parse value .JSConvert~binary(abs(x)) with m e
    a = m * (2 ** e)
  end
  t = trunc(a * (10 ** places) + 0.5)
  t = right(t, max(length(t), places + 1), "0")
  out = left(t, length(t) - places)
  if places > 0 then out = out"."right(t, places)
  if x < 0 then return "-"out
  return out

::method toStringPrimitive class unguarded
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSNumber) then return .JSConvert~formatNumber(v~value)
  if v~isA(.JSBoolean) then do
    if v~value then return "true"
    return "false"
  end
  if v~isA(.JSNull) then return "null"
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSSymbol) then .JSConvert~throwType("Cannot convert a Symbol value to a string")
  if v~isA(.JSBigInt) then return v~value
  return "[object Object]"

::method stringCompare class unguarded
  use strict arg a, b
  if a == b then return 0
  /* compare() is the C-implemented first-difference scan; it
     pads the shorter string with blanks, so a difference past
     the shorter length is decided by length alone. */
  pos = compare(a, b)
  if pos = 0 then do
    if length(a) < length(b) then return -1
    return 1
  end
  if pos > length(a) then return -1
  if pos > length(b) then return 1
  ca = c2d(substr(a, pos, 1))
  cb = c2d(substr(b, pos, 1))
  if ca < cb then return -1
  return 1

::method isIntegerKey class unguarded
  use strict arg key
  if key~isA(.JSSymbol) then return 0
  if key == "" then return 0
  if \datatype(key, "W") then return 0
  if key < 0 then return 0
  if length(key) > 1 then do
    if left(key, 1) = "0" then return 0
  end
  if key > 4294967294 then return 0
  return 1

/* ---- JS arithmetic on numeric strings with NaN/Infinity ---- */

::method negate class unguarded
  use strict arg x
  if x = "NaN" then return "NaN"
  if x = "Infinity" then return "-Infinity"
  if x = "-Infinity" then return "Infinity"
  if x == "-0" then return 0
  numeric digits 17
  if x = 0 then return "-0"
  return -x

::method addValues class unguarded
  use strict arg a, b
  pa = .JSConvert~toPrimitive(a, "default")
  pb = .JSConvert~toPrimitive(b, "default")
  if pa~isA(.JSBigInt) then do
    if pb~isA(.JSString) then return .JSString~new(pa~value || pb~value)
    if \pb~isA(.JSBigInt) then .JSConvert~throwType("Cannot mix BigInt and other types, use explicit conversions")
    return .JSBigInt~new(.JSConvert~bigIntOp("+", pa~value, pb~value))
  end
  if pb~isA(.JSBigInt) then do
    if pa~isA(.JSString) then return .JSString~new(pa~value || pb~value)
    .JSConvert~throwType("Cannot mix BigInt and other types, use explicit conversions")
  end
  if pa~isA(.JSString) then return .JSString~new(.JSText~join(pa~value, .JSConvert~toStringPrimitive(pb)))
  if pb~isA(.JSString) then return .JSString~new(.JSText~join(.JSConvert~toStringPrimitive(pa), pb~value))
  x = .JSConvert~toNumberPrimitive(pa)
  y = .JSConvert~toNumberPrimitive(pb)
  return .JSNumber~new(.JSConvert~numericAdd(x, y))

::method numericAdd class unguarded
  use strict arg x, y
  if x = "NaN" then return "NaN"
  if y = "NaN" then return "NaN"
  if x = "Infinity" then do
    if y = "-Infinity" then return "NaN"
    return "Infinity"
  end
  if x = "-Infinity" then do
    if y = "Infinity" then return "NaN"
    return "-Infinity"
  end
  if y = "Infinity" then return "Infinity"
  if y = "-Infinity" then return "-Infinity"
  numeric digits 17
  /* -0 + -0 is -0; any other zero sum is +0 */
  if x = 0 then do
    if y = 0 then do
      if x == "-0" then do
        if y == "-0" then return "-0"
      end
      return 0
    end
    return y
  end
  if y = 0 then return x
  r = x + y
  if length(r) > 15 then return .JSConvert~large("+", x, y)
  return r

::method numericBinary class unguarded
  use strict arg op, a, b
  pa = .JSConvert~toPrimitive(a, "number")
  pb = .JSConvert~toPrimitive(b, "number")
  if pa~isA(.JSBigInt) then do
    if \pb~isA(.JSBigInt) then .JSConvert~throwType("Cannot mix BigInt and other types, use explicit conversions")
    return .JSBigInt~new(.JSConvert~bigIntOp(op, pa~value, pb~value))
  end
  if pb~isA(.JSBigInt) then .JSConvert~throwType("Cannot mix BigInt and other types, use explicit conversions")
  x = .JSConvert~toNumber(a)
  y = .JSConvert~toNumber(b)
  return .JSNumber~new(.JSConvert~numericOp(op, x, y))

::method numericOp class unguarded
  use strict arg op, x, y
  if x = "NaN" then return "NaN"
  if y = "NaN" then return "NaN"
  numeric digits 17
  select
    when op = "-" then return .JSConvert~numericAdd(x, .JSConvert~negate(y))
    when op = "*" then do
      if x = "Infinity" then return .JSConvert~infTimes(y, 1)
      if x = "-Infinity" then return .JSConvert~infTimes(y, -1)
      if y = "Infinity" then return .JSConvert~infTimes(x, 1)
      if y = "-Infinity" then return .JSConvert~infTimes(x, -1)
      r = x * y
      if abs(r) > 9007199254740992 then return .JSConvert~large(op, x, y)
      if r = 0 then do
        if .JSConvert~signForZero(x) * .JSConvert~signForZero(y) < 0 then return "-0"
        return 0
      end
      return r
    end
    when op = "/" then do
      if x = "Infinity" then do
        if y = "Infinity" then return "NaN"
        if y = "-Infinity" then return "NaN"
        if .JSConvert~numericSign(y) < 0 then return "-Infinity"
        return "Infinity"
      end
      if x = "-Infinity" then do
        if y = "Infinity" then return "NaN"
        if y = "-Infinity" then return "NaN"
        if .JSConvert~numericSign(y) < 0 then return "Infinity"
        return "-Infinity"
      end
      if y = "Infinity" then do
        if .JSConvert~numericSign(x) < 0 then return "-0"
        return 0
      end
      if y = "-Infinity" then do
        if .JSConvert~numericSign(x) < 0 then return 0
        return "-0"
      end
      if y = 0 then do
        if x = 0 then return "NaN"
        if .JSConvert~signForZero(x) * .JSConvert~signForZero(y) < 0 then return "-Infinity"
        if .JSConvert~numericSign(y) < 0 then do
          if x > 0 then return "-Infinity"
          return "Infinity"
        end
        if x > 0 then return "Infinity"
        return "-Infinity"
      end
      r = x / y
      if abs(r) > 9007199254740992 then return .JSConvert~large(op, x, y)
      if r = 0 then do
        if .JSConvert~signForZero(x) * .JSConvert~signForZero(y) < 0 then return "-0"
        return 0
      end
      return r
    end
    when op = "%" then do
      if x = "Infinity" then return "NaN"
      if x = "-Infinity" then return "NaN"
      if y = "Infinity" then return x
      if y = "-Infinity" then return x
      if y = 0 then return "NaN"
      if x = 0 then return x
      /* JS remainder: sign of dividend, including -0 results */
      q = trunc(x / y)
      if abs(x) > 9007199254740992 | length(q) > 15 then r = .JSConvert~remainder(x, y)
      else r = x - q * y
      if r = 0 then do
        if .JSConvert~numericSign(x) < 0 then return "-0"
        return 0
      end
      return r
    end
    when op = "**" then return .JSConvert~pow(x, y)
    otherwise return "NaN"
  end

::method infTimes class unguarded
  use strict arg y, sign
  if y = 0 then return "NaN"
  if y = "Infinity" then do
    if sign > 0 then return "Infinity"
    return "-Infinity"
  end
  if y = "-Infinity" then do
    if sign > 0 then return "-Infinity"
    return "Infinity"
  end
  if y > 0 then do
    if sign > 0 then return "Infinity"
    return "-Infinity"
  end
  if sign > 0 then return "-Infinity"
  return "Infinity"

::method pow class unguarded
  use strict arg x, y
  numeric digits 17
  if y = 0 then return 1
  if x = "Infinity" then do
    if y > 0 then return "Infinity"
    return 0
  end
  if x = "-Infinity" then do
    if y > 0 then do
      if datatype(y, "W") then do
        if y // 2 \= 0 then return "-Infinity"
      end
      return "Infinity"
    end
    return 0
  end
  if y = "Infinity" then do
    if abs(x) > 1 then return "Infinity"
    if abs(x) = 1 then return "NaN"
    return 0
  end
  if y = "-Infinity" then do
    if abs(x) > 1 then return 0
    if abs(x) = 1 then return "NaN"
    return "Infinity"
  end
  if x = 0 then do
    oddInt = 0
    if datatype(y, "W") then do
      if y // 2 \= 0 then oddInt = 1
    end
    if y > 0 then do
      if x == "-0" then do
        if oddInt then return "-0"
      end
      return 0
    end
    if x == "-0" then do
      if oddInt then return "-Infinity"
    end
    return "Infinity"
  end
  if datatype(y, "W") then return x ** y
  if x < 0 then return "NaN"
  numeric digits 24
  return .JSConvert~to17(.JSConvert~expFine(y * .JSConvert~lnFine(x)))

/* The ...Fine methods work with 24 digits; what leaves here has 17, so that
   log10(1000) is 3 and not 2.9999999999999996. */
::method to17 class unguarded
  use strict arg r
  if \datatype(r, "N") then return r
  if r = 0 then return r
  numeric digits 17
  near = r / 1
  if length(near) < 17 then return near
  if abs(near) < 1e-300 | abs(near) > 1e300 then return near
  numeric digits 24
  if r < 0 then return -.JSConvert~shortest(-r)
  return .JSConvert~shortest(r)

::method ln class unguarded
  use strict arg x
  return .JSConvert~to17(.JSConvert~lnFine(x))

::method exp class unguarded
  use strict arg x
  return .JSConvert~to17(.JSConvert~expFine(x))

::method sin class unguarded
  use strict arg x
  return .JSConvert~to17(.JSConvert~sinFine(x))

::method cos class unguarded
  use strict arg x
  return .JSConvert~to17(.JSConvert~cosFine(x))

::method atan class unguarded
  use strict arg x
  return .JSConvert~to17(.JSConvert~atanFine(x))

::method sqrt class unguarded
  use strict arg x
  return .JSConvert~to17(.JSConvert~sqrtFine(x))

::method sqrtFine class unguarded
  use strict arg x
  if x = "NaN" then return "NaN"
  if x = "Infinity" then return "Infinity"
  if x = "-Infinity" then return "NaN"
  numeric digits 24
  if x < 0 then return "NaN"
  if x = 0 then return x
  /* Scale by 10^(2k) into [1,100) using the decimal exponent,
     so Newton starts close at any magnitude. */
  text = format(x, , , , 0)
  parse var text mant "E" expo
  if expo == "" then expo = 0
  k = trunc(expo / 2)
  if expo < 0 then do
    if expo // 2 \= 0 then k = k - 1
  end
  m = x / (10 ** (2 * k))
  scale = 10 ** k
  do while m >= 100
    m = m / 100
    scale = scale * 10
  end
  do while m < 1
    m = m * 100
    scale = scale / 10
  end
  guess = (m + 10) / 2
  if guess > 10 then guess = 10
  do 10
    next = (guess + m / guess) / 2
    if abs(next - guess) < 1e-22 * guess then do
      guess = next
      leave
    end
    guess = next
  end
  result = guess * scale
  if result = trunc(result) then return trunc(result)
  return result

::method lnFine class unguarded
  use strict arg x
  numeric digits 24
  if x <= 0 then return "NaN"
  /* range reduction: x = m * 2^k, m in [0.5, 1.5); estimate k
     from the decimal exponent instead of looping per halving */
  text = format(x, , , , 0)
  parse var text mant "E" expo
  if expo == "" then expo = 0
  k = trunc(expo * 3.321928094887362)
  m = x / (2 ** k)
  do while m >= 1.5
    m = m / 2
    k = k + 1
  end
  do while m < 0.5
    m = m * 2
    k = k - 1
  end
  t = (m - 1) / (m + 1)
  t2 = t * t
  sum = 0
  term = t
  do i = 1 to 60 by 2
    sum = sum + term / i
    term = term * t2
    if abs(term) < 1e-23 then leave
  end
  return 2 * sum + k * 0.693147180559945309417232121458

::method expFine class unguarded
  use strict arg x
  numeric digits 24
  if x > 709 then return "Infinity"
  if x < -745 then return 0
  /* range reduction by ln2 */
  k = trunc(x / 0.693147180559945309417232121458)
  r = x - k * 0.693147180559945309417232121458
  sum = 1
  term = 1
  do i = 1 to 40
    term = term * r / i
    sum = sum + term
    if abs(term) < 1e-23 then leave
  end
  if k >= 0 then return sum * (2 ** k)
  return sum / (2 ** (-k))

::method sinFine class unguarded
  use strict arg x
  numeric digits 24
  pi = 3.14159265358979323846264338327950288419716939937510582
  r = .JSConvert~reduceAngle(x)
  sign = 1
  if r > pi / 2 then r = pi - r
  else if r < -pi / 2 then r = -pi - r
  r2 = r * r
  sum = r
  term = r
  do i = 3 to 41 by 2
    term = -term * r2 / ((i - 1) * i)
    sum = sum + term
    if abs(term) < 1e-23 then leave
  end
  return sign * sum

::method cosFine class unguarded
  use strict arg x
  numeric digits 24
  pi = 3.14159265358979323846264338327950288419716939937510582
  r = .JSConvert~reduceAngle(x)
  sign = 1
  if r > pi / 2 then do
    r = pi - r
    sign = -1
  end
  else if r < -pi / 2 then do
    r = -pi - r
    sign = -1
  end
  r2 = r * r
  sum = 1
  term = 1
  do i = 2 to 42 by 2
    term = -term * r2 / ((i - 1) * i)
    sum = sum + term
    if abs(term) < 1e-23 then leave
  end
  return sign * sum

::method reduceAngle class unguarded
  use strict arg x
  numeric digits 24
  if abs(x) > 100000 then numeric digits 50
  pi = 3.14159265358979323846264338327950288419716939937510582
  if abs(x) <= pi then return x
  k = trunc(x / (2 * pi))
  r = x - k * 2 * pi
  if r > pi then r = r - 2 * pi
  if r < -pi then r = r + 2 * pi
  return r

::method atanFine class unguarded
  use strict arg x
  numeric digits 24
  pi = 3.14159265358979323846264338327950288419716939937510582
  if x = "Infinity" then return pi / 2
  if x = "-Infinity" then return -pi / 2
  sign = 1
  a = x
  if a < 0 then do
    sign = -1
    a = -a
  end
  invert = 0
  if a > 1 then do
    invert = 1
    a = 1 / a
  end
  /* halve angle twice: atan(a) = 2*atan(a/(1+sqrt(1+a^2))) */
  a = a / (1 + .JSConvert~sqrtFine(1 + a * a))
  a = a / (1 + .JSConvert~sqrtFine(1 + a * a))
  sum = a
  term = a
  do i = 3 to 61 by 2
    term = -term * a * a
    sum = sum + term / i
    if abs(term) < 1e-23 then leave
  end
  res = 4 * sum
  if invert then res = pi / 2 - res
  return sign * res

/* ---- equality and relational ---- */

::method strictEqual class unguarded
  use strict arg a, b
  if a~isObject then do
    if \b~isObject then return 0
    return a~identityHash == b~identityHash
  end
  if b~isObject then return 0
  if a~jsType \= b~jsType then return 0
  if a~isA(.JSUndefined) then return 1
  if a~isA(.JSNull) then return 1
  if a~isA(.JSNumber) then do
    if a~value = "NaN" then return 0
    if b~value = "NaN" then return 0
    numeric digits 17
    if a~value = "Infinity" then return b~value = "Infinity"
    if a~value = "-Infinity" then return b~value = "-Infinity"
    if b~value = "Infinity" then return 0
    if b~value = "-Infinity" then return 0
    return a~value = b~value
  end
  if a~isA(.JSSymbol) then return a~identityHash == b~identityHash
  if a~isA(.JSBigInt) then return a~value == b~value
  if a~isA(.JSString) then return a~value == b~value
  if a~isA(.JSBoolean) then return a~value = b~value
  return 0

/* SameValue (Object.is): NaN equals NaN, -0 differs from +0. */
::method sameValue class unguarded
  use strict arg a, b
  if a~isA(.JSNumber) then do
    if b~isA(.JSNumber) then do
      if a~value = "NaN" then return b~value = "NaN"
      if b~value = "NaN" then return 0
      if a~value = 0 then do
        if b~value = 0 then return a~isNegZero = b~isNegZero
      end
    end
  end
  return .JSConvert~strictEqual(a, b)

::method looseEqual class unguarded
  use strict arg a, b
  /* null == undefined, and nothing else equals either */
  aNullish = a~isA(.JSNull)
  if a~isA(.JSUndefined) then aNullish = 1
  bNullish = b~isA(.JSNull)
  if b~isA(.JSUndefined) then bNullish = 1
  if aNullish then return bNullish
  if bNullish then return 0
  if a~isObject then do
    if b~isObject then return a~identityHash == b~identityHash
    return .JSConvert~looseEqual(.JSConvert~toPrimitive(a, "default"), b)
  end
  if b~isObject then return .JSConvert~looseEqual(a, .JSConvert~toPrimitive(b, "default"))
  if a~isA(.JSBigInt) then do
    if b~isA(.JSBigInt) then return a~value == b~value
    if b~isA(.JSString) then do
      parsed = .JSConvert~stringToBigInt(b~value)
      if parsed~identityHash == .nil~identityHash then return 0
      return a~value == parsed
    end
    if b~isA(.JSNumber) then return .JSConvert~bigIntEqualsNumber(a~value, b)
    if b~isA(.JSBoolean) then return .JSConvert~looseEqual(a, .JSBigInt~new(b~value))
    return 0
  end
  if b~isA(.JSBigInt) then return .JSConvert~looseEqual(b, a)
  if a~isA(.JSBoolean) then return .JSConvert~looseEqual(.JSNumber~new(a~value), b)
  if b~isA(.JSBoolean) then return .JSConvert~looseEqual(a, .JSNumber~new(b~value))
  if a~jsType = b~jsType then return .JSConvert~strictEqual(a, b)
  if a~isA(.JSSymbol) then return 0
  if b~isA(.JSSymbol) then return 0
  /* number vs string */
  x = .JSConvert~toNumberPrimitive(a)
  y = .JSConvert~toNumberPrimitive(b)
  if x = "NaN" then return 0
  if y = "NaN" then return 0
  if x = "Infinity" then return y = "Infinity"
  if x = "-Infinity" then return y = "-Infinity"
  if y = "Infinity" then return 0
  if y = "-Infinity" then return 0
  numeric digits 17
  return x = y

::method relational class unguarded
  use strict arg op, a, b
  pa = .JSConvert~toPrimitive(a, "number")
  pb = .JSConvert~toPrimitive(b, "number")
  if pa~isA(.JSString) then do
    if pb~isA(.JSString) then do
      c = .JSConvert~stringCompare(pa~value, pb~value)
      select
        when op = "<" then return c < 0
        when op = ">" then return c > 0
        when op = "<=" then return c <= 0
        when op = ">=" then return c >= 0
        otherwise return 0
      end
    end
  end
  if pa~isA(.JSBigInt) then do
    if pb~isA(.JSBigInt) then return .JSConvert~relResult(op, .JSConvert~bigIntCompare(pa~value, pb~value))
    if pb~isA(.JSString) then do
      parsed = .JSConvert~stringToBigInt(pb~value)
      if parsed~identityHash == .nil~identityHash then return 0
      return .JSConvert~relResult(op, .JSConvert~bigIntCompare(pa~value, parsed))
    end
    if pb~isA(.JSNumber) then return .JSConvert~relResult(op, .JSConvert~bigIntCompareNumber(pa~value, pb))
    if pb~isA(.JSBoolean) then return .JSConvert~relResult(op, .JSConvert~bigIntCompare(pa~value, pb~value))
    return 0
  end
  if pb~isA(.JSBigInt) then do
    if pa~isA(.JSString) then do
      parsed = .JSConvert~stringToBigInt(pa~value)
      if parsed~identityHash == .nil~identityHash then return 0
      return .JSConvert~relResult(op, .JSConvert~bigIntCompare(parsed, pb~value))
    end
    if pa~isA(.JSNumber) then return .JSConvert~relResult(op, -.JSConvert~bigIntCompareNumber(pb~value, pa))
    if pa~isA(.JSBoolean) then return .JSConvert~relResult(op, .JSConvert~bigIntCompare(pa~value, pb~value))
    return 0
  end
  x = .JSConvert~toNumberPrimitive(pa)
  y = .JSConvert~toNumberPrimitive(pb)
  if x = "NaN" then return 0
  if y = "NaN" then return 0
  /* infinities compare correctly as ooRexx strings only via cases */
  xv = .JSConvert~infRank(x)
  yv = .JSConvert~infRank(y)
  if xv \= "" then do
    if yv \= "" then c = sign(xv - yv)
    else c = xv
  end
  else if yv \= "" then c = -yv
  else do
    numeric digits 17
    if x < y then c = -1
    else if x > y then c = 1
    else c = 0
  end
  select
    when op = "<" then return c < 0
    when op = ">" then return c > 0
    when op = "<=" then return c <= 0
    when op = ">=" then return c >= 0
    otherwise return 0
  end

::method infRank class unguarded
  use strict arg x
  if x = "Infinity" then return 1
  if x = "-Infinity" then return -1
  return ""

/* ---- host conversion ---- */

::method fromRexx class unguarded
  use strict arg o
  if o~isA(.JSValue) then return o
  if o~identityHash == .nil~identityHash then return .JSUndefined~instance
  if o~identityHash == .true~identityHash then return .JSBoolean~true
  if o~identityHash == .false~identityHash then return .JSBoolean~false
  if o == "-0" then return .JSNumber~new("-0")
  if o~isA(.Array) then do
    elems = .array~new
    do item over o
      elems~append(.JSConvert~fromRexx(item))
    end
    if .environment~hasIndex("REXXMAS.INTERPRETER") then do
      interp = .environment["REXXMAS.INTERPRETER"]
      if interp~identityHash \== .nil~identityHash then return interp~makeArray(elems)
    end
    raised = .array~of("Rexxmas: no interpreter registered for array conversion")
    raise syntax 93.900 additional (raised)
  end
  if datatype(o, "N") then do
    numeric digits 17
    return .JSNumber~new(o / 1)
  end
  if o~isA(.String) then return .JSString~new(o)
  /* Any other ooRexx object crossing into JS is a host object:
     wrap it (identity-cached by the interpreter, so the same
     host object is === in JS every time). A Directory becomes a
     plain JS object with converted entries. */
  if .environment~hasIndex("REXXMAS.INTERPRETER") then do
    interp = .environment["REXXMAS.INTERPRETER"]
    if interp~identityHash \== .nil~identityHash then do
      if o~isA(.Directory) then do
        obj = interp~makeObject
        sup = o~supplier
        do while sup~available
          obj~jsSet(sup~index, .JSConvert~fromRexx(sup~item))
          sup~next
        end
        return obj
      end
      return interp~wrapHost(o)
    end
  end
  return .JSString~new(o~string)

::method toRexx class unguarded
  use strict arg v
  if v~isA(.JSUndefined) then return .nil
  if v~isA(.JSNull) then return v
  if v~isA(.JSBoolean) then do
    if v~value then return .true
    return .false
  end
  if v~isA(.JSNumber) then do
    if v~isNegZero then return "-0"
    return v~value
  end
  if v~isA(.JSString) then return v~value
  if v~isA(.JSBigInt) then return v~value
  if v~isObject then do
    /* a host wrapper crossing back to ooRexx unwraps to the
       original host object, so appendChild(child) hands the host
       its own element, not the wrapper */
    if v~jsClassName = "HostObject" then return v~hostObject
  end
  return v

::method inspect class unguarded
  use strict arg v, depth = 0
  if v~isA(.JSHole) then return "<empty>"
  if v~isA(.JSSymbol) then return v~string
  if v~isA(.JSBigInt) then return v~value"n"
  if v~isA(.JSNumber) then do
    if v~isNegZero then return "-0"
  end
  if v~isObject then do
    if v~jsClassName = "RegExp" then do
      return "/".JSConvert~toStringPrimitive(v~jsGet("source"))"/".JSConvert~toStringPrimitive(v~jsGet("flags"))
    end
  end
  if v~isA(.JSString) then do
    if depth > 0 then return "'"v~value"'"
    return v~value
  end
  if v~isObject then do
    if v~jsClassName = "Array" then do
      if depth > 2 then return "[Array]"
      parts = .array~new
      do e over v~getElems
        parts~append(.JSConvert~inspect(e, depth + 1))
      end
      return "["parts~toString("L", ", ")"]"
    end
    if v~jsClassName = "Function" then return "[Function: "v~fname"]"
    if v~jsClassName = "Error" then do
      nm = v~jsGet("name")
      msg = v~jsGet("message")
      return .JSConvert~toStringPrimitive(nm)": ".JSConvert~toStringPrimitive(msg)
    end
    if depth > 2 then return "[Object]"
    parts = .array~new
    do k over v~jsKeys
      parts~append(k": ".JSConvert~inspect(v~jsGet(k), depth + 1))
    end
    if parts~items = 0 then return "{}"
    return "{ "parts~toString("L", ", ")" }"
  end
  return .JSConvert~toStringPrimitive(v)

/* ---- BigInt helpers: values are canonical decimal strings,
   arithmetic via ooRexx with digits sized to operands ---- */

::method bigIntDigits class unguarded
  use strict arg a, b = ""
  return max(50, length(a) + length(b) + 10)

::method bigIntNegate class unguarded
  use strict arg a
  if a == "0" then return "0"
  if left(a, 1) = "-" then return substr(a, 2)
  return "-"a

::method bigIntOp class unguarded
  use strict arg op, a, b
  numeric digits .JSConvert~bigIntDigits(a, b)
  select
    when op = "+" then r = a + b
    when op = "-" then r = a - b
    when op = "*" then r = a * b
    when op = "/" then do
      if b == "0" then .JSConvert~throwRange("Division by zero")
      r = trunc(a / b)
    end
    when op = "%" then do
      if b == "0" then .JSConvert~throwRange("Division by zero")
      r = a - trunc(a / b) * b
    end
    when op = "**" then do
      if left(b, 1) = "-" then .JSConvert~throwRange("Exponent must be positive")
      if length(b) > 6 then .JSConvert~throwRange("BigInt exponent too large")
      numeric digits max(50, length(a) * max(1, b) + 10)
      r = a ** b
    end
    otherwise .JSConvert~throwType("Unsupported BigInt operator "op)
  end
  return .JSBigInt~canonical(r)

::method bigIntCompare class unguarded
  use strict arg a, b
  numeric digits .JSConvert~bigIntDigits(a, b)
  if a < b then return -1
  if a > b then return 1
  return 0

::method relResult class unguarded
  use strict arg op, c
  select
    when op = "<" then return c < 0
    when op = ">" then return c > 0
    when op = "<=" then return c <= 0
    when op = ">=" then return c >= 0
    otherwise return 0
  end

/* Compare bigint decimal string with JSNumber: -1/0/1, or 2 for NaN */
::method bigIntCompareNumber class unguarded
  use strict arg a, numVal
  y = .JSConvert~toNumberPrimitive(numVal)
  if y = "NaN" then return 2
  if y = "Infinity" then return -1
  if y = "-Infinity" then return 1
  numeric digits max(60, length(a) + 25)
  if a < y then return -1
  if a > y then return 1
  return 0

::method bigIntEqualsNumber class unguarded
  use strict arg a, numVal
  return .JSConvert~bigIntCompareNumber(a, numVal) = 0

/* Parse string to bigint decimal or .nil. Accepts decimal integer,
   0x/0o/0b, surrounding whitespace, empty = 0. */
::method stringToBigInt class unguarded
  use strict arg s
  t = strip(s)
  if t == "" then return "0"
  sign = ""
  body = t
  if left(body, 1) = "-" then do
    sign = "-"
    body = substr(body, 2)
  end
  else if left(body, 1) = "+" then body = substr(body, 2)
  if length(body) > 2 then do
    p = lower(left(body, 2))
    if p = "0x" then return .JSConvert~radixToBigInt(substr(body, 3), 16, sign)
    if p = "0o" then return .JSConvert~radixToBigInt(substr(body, 3), 8, sign)
    if p = "0b" then return .JSConvert~radixToBigInt(substr(body, 3), 2, sign)
  end
  if verify(body, "0123456789") \= 0 then return .nil
  return .JSBigInt~canonical(sign || body)

::method radixToBigInt class unguarded
  use strict arg digitsText, radix, sign = ""
  if digitsText == "" then return .nil
  numeric digits max(50, length(digitsText) * 2)
  acc = 0
  do i = 1 to length(digitsText)
    c = lower(substr(digitsText, i, 1))
    d = pos(c, "0123456789abcdefghijklmnopqrstuvwxyz") - 1
    if d < 0 then return .nil
    if d >= radix then return .nil
    acc = acc * radix + d
  end
  return .JSBigInt~canonical(sign || acc)

::method bigIntToRadix class unguarded
  use strict arg a, radix
  if a == "0" then return "0"
  sign = ""
  n = a
  if left(n, 1) = "-" then do
    sign = "-"
    n = substr(n, 2)
  end
  numeric digits max(50, length(n) + 10)
  out = ""
  do while n > 0
    r = n // radix
    out = substr("0123456789abcdefghijklmnopqrstuvwxyz", r + 1, 1) || out
    n = trunc(n / radix)
  end
  return sign || out

/* ToBigInt abstract operation (throws for number/symbol/null/undefined) */
::method toBigInt class unguarded
  use strict arg v
  p = .JSConvert~toPrimitive(v, "number")
  if p~isA(.JSBigInt) then return p
  if p~isA(.JSBoolean) then return .JSBigInt~new(p~value)
  if p~isA(.JSString) then do
    parsed = .JSConvert~stringToBigInt(p~value)
    if parsed~identityHash == .nil~identityHash then do
      raised = .array~of(.JSConvert~makeSyntaxError("Cannot convert "p~value" to a BigInt"))
      raise syntax 93.900 additional (raised)
    end
    return .JSBigInt~new(parsed)
  end
  .JSConvert~throwType("Cannot convert value to a BigInt")

::method makeSyntaxError class unguarded
  use strict arg message
  if .environment~hasIndex("REXXMAS.INTERPRETER") then do
    interp = .environment["REXXMAS.INTERPRETER"]
    if interp~identityHash \== .nil~identityHash then return interp~makeError("SyntaxError", message)
  end
  return .JSString~new("SyntaxError: "message)

/* BigInt() constructor conversion: numbers must be integers */
::method bigIntFromValue class unguarded
  use strict arg v
  p = .JSConvert~toPrimitive(v, "number")
  if p~isA(.JSNumber) then do
    y = .JSConvert~toNumberPrimitive(p)
    if y = "NaN" then .JSConvert~throwRange("The number NaN cannot be converted to a BigInt")
    if y = "Infinity" then .JSConvert~throwRange("Infinity cannot be converted to a BigInt")
    if y = "-Infinity" then .JSConvert~throwRange("-Infinity cannot be converted to a BigInt")
    numeric digits 40
    if trunc(y) \= y then .JSConvert~throwRange("The number "y" cannot be converted to a BigInt because it is not an integer")
    return .JSBigInt~new(.JSBigInt~canonical(y))
  end
  return .JSConvert~toBigInt(v)

/* Bitwise: returns JSBigInt, or .nil if neither operand is BigInt.
   Two's-complement semantics via sign-magnitude byte arrays. */
::method bigIntBitwise class unguarded
  use strict arg op, a, b
  pa = .JSConvert~toPrimitive(a, "number")
  pb = .JSConvert~toPrimitive(b, "number")
  if \pa~isA(.JSBigInt) then do
    if \pb~isA(.JSBigInt) then return .nil
  end
  if op = ">>>" then .JSConvert~throwType("BigInts have no unsigned right shift, use >> instead")
  if \pa~isA(.JSBigInt) then .JSConvert~throwType("Cannot mix BigInt and other types, use explicit conversions")
  if \pb~isA(.JSBigInt) then .JSConvert~throwType("Cannot mix BigInt and other types, use explicit conversions")
  if op = "<<" then return .JSBigInt~new(.JSConvert~bigIntShift(pa~value, pb~value))
  if op = ">>" then return .JSBigInt~new(.JSConvert~bigIntShift(pa~value, .JSConvert~bigIntNegate(pb~value)))
  return .JSBigInt~new(.JSConvert~bigIntBitOp(op, pa~value, pb~value))

::method bigIntShift class unguarded
  use strict arg a, shift
  numeric digits max(60, length(a) + 20)
  if length(shift) > 7 then .JSConvert~throwRange("BigInt shift too large")
  s = shift + 0
  if s >= 0 then do
    if a == "0" then return "0"
    numeric digits max(60, length(a) + s + 10)
    return .JSBigInt~canonical(a * (2 ** s))
  end
  /* arithmetic right shift: floor division by 2^|s| */
  d = 2 ** (-s)
  q = trunc(a / d)
  if a < 0 then do
    if q * d \= a then q = q - 1
  end
  return .JSBigInt~canonical(q)

::method bigIntNot class unguarded
  use strict arg v
  p = .JSConvert~toPrimitive(v, "number")
  numeric digits max(60, length(p~value) + 10)
  neg = -p~value
  return .JSBigInt~new(.JSBigInt~canonical(neg - 1))

::method bigIntBitOp class unguarded
  use strict arg op, a, b
  /* convert to two's complement byte strings, wide enough */
  width = max(length(a), length(b)) + 2
  aBytes = .JSConvert~bigIntToTwos(a, width)
  bBytes = .JSConvert~bigIntToTwos(b, width)
  if op = "&" then rBytes = bitand(aBytes, bBytes)
  else if op = "|" then rBytes = bitor(aBytes, bBytes)
  else rBytes = bitxor(aBytes, bBytes)
  return .JSConvert~twosToBigInt(rBytes)

::method bigIntToTwos class unguarded
  use strict arg a, width
  numeric digits max(60, length(a) + 20)
  n = a + 0
  bytes = .array~new
  do i = 1 to width
    /* floor-mod 256 gives two's complement byte for negatives */
    q = trunc(n / 256)
    r = n - q * 256
    if r < 0 then do
      r = r + 256
      q = q - 1
    end
    bytes~append(d2c(r))
    n = q
  end
  out = ""
  do i = width to 1 by -1
    out = out || bytes[i]
  end
  return out

::method twosToBigInt class unguarded
  use strict arg bytes
  numeric digits max(60, length(bytes) * 3)
  acc = 0
  do i = 1 to length(bytes)
    acc = acc * 256 + c2d(substr(bytes, i, 1))
  end
  if c2d(left(bytes, 1)) >= 128 then acc = acc - (256 ** length(bytes))
  return .JSBigInt~canonical(acc)

/* BigInt.asIntN/asUintN */
::method bigIntAsIntN class unguarded
  use strict arg bits, a
  if bits = 0 then return "0"
  numeric digits max(60, length(a) + bits)
  mod = 2 ** bits
  r = a // mod
  if r < 0 then r = r + mod
  if r >= 2 ** (bits - 1) then r = r - mod
  return .JSBigInt~canonical(r)

::method bigIntAsUintN class unguarded
  use strict arg bits, a
  if bits = 0 then return "0"
  numeric digits max(60, length(a) + bits)
  mod = 2 ** bits
  r = a // mod
  if r < 0 then r = r + mod
  return .JSBigInt~canonical(r)

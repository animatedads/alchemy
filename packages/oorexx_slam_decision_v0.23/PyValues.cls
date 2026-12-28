/* PyValues.cls -- Decision Python SLAM, part 2: Python values.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  Written: 2026-12-21.
 *
 *  A value is a PyV: a type name t and a Rexx value v.
 *    NoneType  v "None" (one object, .PyOps~None)    bool  v 1 or 0 (two objects)
 *    int       v a Rexx whole number               float v a Rexx number
 *    str       v the bytes                         list / tuple  v an Array
 *    dict      v a PyStore (keys in order)        set   v a PyStore (keys only)
 *    range     v Array(start, stop, step)          function, builtin, method,
 *    type      v the type's name                  exception v Array(type, args)
 *  .Py holds the operations Python defines on them: truth, equality, order,
 *  hashing, repr and str. Ints are exact (100 digits); floats are decimal
 *  at 17 digits, so a result that depends on binary rounding (0.1 + 0.2)
 *  can differ from CPython.
 */

::class PyV public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute t
::attribute v
::method init
  expose t v
  use strict arg t, v

::method string
  expose t
  return "PyV:" t .PyOps~repr(self)


/* keyword arguments: a Directory that remembers the order they came in */
::class PyKw public subclass Directory
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::method init
  expose order
  order = .array~new
  self~init:super
::method "[]="
  expose order
  use strict arg v, k
  if \self~hasIndex(k) then order~append(k)
  self~put:super(v, k)
::method put
  expose order
  use strict arg v, k
  if \self~hasIndex(k) then order~append(k)
  self~put:super(v, k)
::method allIndexes
  expose order
  return order~copy

/* an ordered map from Python values to values: keys kept in insertion
   order; hk is the hash key of each */
::class PyStore public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute keys get
::attribute vals get
::attribute pos get
::attribute log get           -- ("a" key) and ("d" key) in the order they happened
::method init
  expose keys vals pos log
  keys = .array~new; vals = .array~new; pos = .directory~new; log = .array~new
::method items
  expose keys
  return keys~items
::method has
  expose pos
  use strict arg k
  return pos~hasIndex(.PyOps~hash(k))
::method get
  expose pos vals
  use strict arg k
  h = .PyOps~hash(k)
  if \pos~hasIndex(h) then return .nil
  return vals[pos[h]]
::method put
  expose keys vals pos
  use strict arg k, v
  h = .PyOps~hash(k)
  if pos~hasIndex(h) then do
    vals[pos[h]] = v
    return
  end
  keys~append(k); vals~append(v)
  pos[h] = keys~items
  self~log~append(.array~of("a", k))
::method remove
  expose keys vals pos
  use strict arg k
  h = .PyOps~hash(k)
  if \pos~hasIndex(h) then return .nil
  i = pos[h]
  v = vals[i]
  self~log~append(.array~of("d", keys[i]))
  keys~delete(i); vals~delete(i)
  pos = .directory~new
  do j = 1 to keys~items
    pos[.PyOps~hash(keys[j])] = j
  end
  return v
::method clear
  expose keys vals pos log
  keys = .array~new; vals = .array~new; pos = .directory~new; log = .array~new
::method copy
  expose keys vals
  c = .PyStore~new
  order = keys
  if self~isIntSet then order = .PyOps~setOrder(self)
  do k over order
    c~put(k, self~get(k))
  end
  return c
::method isIntSet
  expose keys
  do k over keys
    if k~t \= "int" & k~t \= "bool" then return .false
  end
  return keys~items > 1


::class PyOps public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method init class
  expose none yes no
  none = .PyV~new("NoneType", "None")
  yes = .PyV~new("bool", 1)
  no = .PyV~new("bool", 0)

::method None class
  expose none
  return none
::method True class
  expose yes
  return yes
::method False class
  expose no
  return no
::method bool class
  expose yes no
  use strict arg b
  if b then return yes
  return no
::method int class
  use strict arg n
  numeric digits 100
  return .PyV~new("int", n / 1)
::method float class
  use strict arg n
  if n = "inf" | n = "-inf" | n = "nan" then return .PyV~new("float", n)
  return .PyV~new("float", .PyOps~toDouble(n))

/* the exact decimal value of the binary double nearest to n (ties to
   even), so float arithmetic rounds as CPython's does */
::method toDouble class
  use strict arg n
  numeric digits 1000
  if n = 0 then do
    if n~strip~left(1) = "-" then return "-0"
    return "0"
  end
  neg = n < 0
  x = abs(n)
  ex = x~format(1, , , 0)
  parse var ex . "E" de
  if de = "" then de = 0
  k = trunc(de * 3.321928)
  if k >= 0 then x = x / 2 ** k
  else x = x * 2 ** (-k)
  e = k
  do while x >= 2; x = x / 2; e = e + 1; end
  do while x < 1; x = x * 2; e = e - 1; end
  if e > 1023 then do
    if neg then return "-inf"
    return "inf"
  end
  bits = 52
  if e < -1022 then do            -- subnormal: fewer mantissa bits
    bits = 52 - (-1022 - e)
    if bits < 0 then return "0"
  end
  m = x * 2 ** bits
  f = m % 1
  r = m - f
  if r > 0.5 | (r = 0.5 & f // 2 = 1) then f = f + 1
  if f = 2 ** (bits + 1) & bits = 52 then do; f = f / 2; e = e + 1; end
  if e > 1023 then do
    if neg then return "-inf"
    return "inf"
  end
  if e - bits >= 0 then v = f * 2 ** (e - bits)
  else v = f / 2 ** (bits - e)
  if neg then v = -v
  return v

::method str class
  use strict arg s
  return .PyV~new("str", s)
::method list class
  use strict arg a = (.array~new)
  return .PyV~new("list", a)
::method tuple class
  use strict arg a = (.array~new)
  return .PyV~new("tuple", a)
::method dict class
  use strict arg s = (.PyStore~new)
  return .PyV~new("dict", s)
::method set class
  use strict arg s = (.PyStore~new)
  return .PyV~new("set", s)
::method type class
  use strict arg name
  return .PyV~new("type", name)

/* a numeric literal: int (decimal, hex, octal, binary) or float */
::method number class
  use strict arg text
  numeric digits 100
  t = text~lower
  select
    when t~left(2) = "0x" then return .PyOps~int(t~substr(3)~x2d)
    when t~left(2) = "0o" then do
      n = 0
      do c over t~substr(3)~makeArray("")
        n = n * 8 + c
      end
      return .PyOps~int(n)
    end
    when t~left(2) = "0b" then do
      n = 0
      do c over t~substr(3)~makeArray("")
        n = n * 2 + c
      end
      return .PyOps~int(n)
    end
    when t~verify("0123456789") = 0 then return .PyOps~int(t)
    otherwise do
      if t~left(1) = "." then t = "0" || t
      if t~right(1) = "." then t = t || "0"
      t = t~changeStr(".e", ".0e")
      return .PyOps~float(t)
    end
  end

::method isNumber class
  use strict arg x
  return x~t = "int" | x~t = "float" | x~t = "bool"

::method truthy class
  use strict arg x
  select
    when x~t = "NoneType" then return .false
    when x~t = "bool" | x~t = "int" then return x~v \= 0
    when x~t = "float" then return x~v \= 0
    when x~t = "str" then return x~v \== ""
    when x~t = "list" | x~t = "tuple" | x~t = "gen" then return x~v~items > 0
    when x~t = "dict" | x~t = "set" then return x~v~items > 0
    when x~t = "range" then return .PyOps~rangeLen(x) > 0
    when x~t = "float" then return x~v \= 0
    otherwise return .true
  end

::method rangeLen class
  use strict arg r
  numeric digits 100
  parse value r~v~makeString("L", " ") with a b s
  if s > 0 then n = (b - a + s - 1) % s
  else n = (a - b - s - 1) % (-s)
  return max(0, n)

/* equality by Python's rules */
::method eq class
  use strict arg a, b
  numeric digits 1000
  if a == b then return .true
  if .PyOps~isNumber(a) & .PyOps~isNumber(b) then do
    if \a~v~datatype("N") | \b~v~datatype("N") then return a~v == b~v
    return a~v = b~v
  end
  if a~t \= b~t then do
    if (a~t = "list" | a~t = "gen") & (b~t = "list" | b~t = "gen") then nop
    else return .false
  end
  select
    when a~t = "str" then return a~v == b~v
    when a~t = "NoneType" then return .true
    when a~t = "list" | a~t = "tuple" | a~t = "gen" then do
      if a~v~items \= b~v~items then return .false
      do i = 1 to a~v~items
        if \.PyOps~eq(a~v[i], b~v[i]) then return .false
      end
      return .true
    end
    when a~t = "dict" then do
      if a~v~items \= b~v~items then return .false
      do i = 1 to a~v~items
        k = a~v~keys[i]
        w = b~v~get(k)
        if w == .nil then return .false
        if \.PyOps~eq(a~v~vals[i], w) then return .false
      end
      return .true
    end
    when a~t = "set" then do
      if a~v~items \= b~v~items then return .false
      do k over a~v~keys
        if \b~v~has(k) then return .false
      end
      return .true
    end
    when a~t = "range" then return .PyOps~eq(.PyOps~list(.PyOps~rangeItems(a)), .PyOps~list(.PyOps~rangeItems(b)))
    when a~t = "type" | a~t = "builtin" then return a~v == b~v
    otherwise return .false
  end

/* a < b by Python's rules; answers .nil when the types do not order */
::method lt class
  use strict arg a, b
  numeric digits 1000
  if .PyOps~isNumber(a) & .PyOps~isNumber(b) then return a~v < b~v
  if a~t = "str" & b~t = "str" then return a~v << b~v
  if (a~t = "list" & b~t = "list") | (a~t = "tuple" & b~t = "tuple") then do
    n = min(a~v~items, b~v~items)
    do i = 1 to n
      if .PyOps~eq(a~v[i], b~v[i]) then iterate
      return .PyOps~lt(a~v[i], b~v[i])
    end
    return a~v~items < b~v~items
  end
  if a~t = "set" & b~t = "set" then do
    if a~v~items >= b~v~items then return .false
    do k over a~v~keys
      if \b~v~has(k) then return .false
    end
    return .true
  end
  return .nil

/* the hash key: equal values share one; .nil for an unhashable value */
::method hash class
  use strict arg x
  numeric digits 1000
  select
    when .PyOps~isNumber(x) then do
      if x~v~datatype("N") then return "n" || x~v / 1
      return "n" || x~v
    end
    when x~t = "str" then return "s" || x~v
    when x~t = "NoneType" then return "N"
    when x~t = "tuple" then do
      h = "t("
      do e over x~v
        h = h || .PyOps~hash(e)~length || ":" || .PyOps~hash(e)
      end
      return h || ")"
    end
    when x~t = "type" | x~t = "builtin" then return "y" || x~v
    when x~t = "function" then return "f" || x~identityHash
    otherwise raise syntax 98.900 array("PYTYPE unhashable type:" x~t)
  end

::method rangeItems class
  use strict arg r
  numeric digits 100
  parse value r~v~makeString("L", " ") with a b s
  out = .array~new
  if s > 0 then do i = a by s while i < b
    out~append(.PyOps~int(i))
  end
  else do i = a by s while i > b
    out~append(.PyOps~int(i))
  end
  return out

/* ---------- text ---------- */
::method repr class
  use strict arg x
  numeric digits 100
  select
    when x~t = "NoneType" then return "None"
    when x~t = "bool" then do
      if x~v then return "True"
      return "False"
    end
    when x~t = "int" then return x~v
    when x~t = "float" then return .PyOps~floatRepr(x~v)
    when x~t = "str" then return .PyOps~strRepr(x~v)
    when x~t = "list" | x~t = "gen" then return "[" || .PyOps~joinRepr(x~v) || "]"
    when x~t = "tuple" then do
      if x~v~items = 1 then return "(" || .PyOps~repr(x~v[1]) || ",)"
      return "(" || .PyOps~joinRepr(x~v) || ")"
    end
    when x~t = "dict" then do
      out = ""
      do i = 1 to x~v~items
        if i > 1 then out = out || ", "
        out = out || .PyOps~repr(x~v~keys[i]) || ": " || .PyOps~repr(x~v~vals[i])
      end
      return "{" || out || "}"
    end
    when x~t = "set" then do
      if x~v~items = 0 then return "set()"
      return "{" || .PyOps~joinRepr(.PyOps~setOrder(x~v)) || "}"
    end
    when x~t = "range" then do
      parse value x~v~makeString("L", " ") with a b s
      if s = 1 then return "range(" || a || ", " || b || ")"
      return "range(" || a || ", " || b || ", " || s || ")"
    end
    when x~t = "type" then return "<class '" || x~v || "'>"
    when x~t = "exception" then return x~v[1] || "(" || .PyOps~joinRepr(x~v[2]) || ")"
    otherwise return "<" || x~t || ">"
  end

::method joinRepr class
  use strict arg arr
  out = ""
  do i = 1 to arr~items
    if i > 1 then out = out || ", "
    out = out || .PyOps~repr(arr[i])
  end
  return out

::method toStr class
  use strict arg x
  if x~t = "str" then return x~v
  if x~t = "exception" then do
    if x~v[1] = "KeyError" & x~v[2]~items = 1 then return .PyOps~repr(x~v[2][1])
    if x~v[2]~items = 0 then return ""
    if x~v[2]~items = 1 then return .PyOps~toStr(x~v[2][1])
    return .PyOps~repr(.PyOps~tuple(x~v[2]))
  end
  return .PyOps~repr(x)

::method strRepr class
  use strict arg s
  q = "'"
  if s~pos("'") > 0 & s~pos('"') = 0 then q = '"'
  out = ""
  do i = 1 to s~length
    c = s~subchar(i)
    select
      when c == "\" then out = out || "\\"
      when c == q then out = out || "\" || q
      when c == "0a"x then out = out || "\n"
      when c == "0d"x then out = out || "\r"
      when c == "09"x then out = out || "\t"
      when c~c2d < 32 | c~c2d = 127 then out = out || "\x" || c~c2x~lower
      otherwise out = out || c
    end
  end
  return q || out || q

/* Python's repr of a float: the shortest digits that read back the same,
   here at most 16 significant digits; scientific below 1e-4 or from 1e16 */
::method floatRepr class
  use strict arg n
  if n = "inf" | n = "-inf" | n = "nan" then return n
  numeric digits 1000
  if n = 0 then do
    if n~strip~left(1) = "-" then return "-0.0"
    return "0.0"
  end
  sign = ""
  if n < 0 then do; sign = "-"; n = -n; end
  sci = n~format(1, , , 0)
  parse var sci mant0 "E" e0
  if e0 = "" then e0 = 0
  do p = 1 to 17
    m = mant0~format(1, p - 1)
    c = m || "E" || e0
    if m >= 10 then c = (m / 10) || "E" || (e0 + 1)
    c = c + 0
    if .PyOps~toDouble(c) = n then leave
  end
  /* c in Rexx form: digits and a decimal exponent */
  numeric digits 1000
  sci = c~format(1, , , 0)
  parse var sci mant "E" e
  if e = "" then e = 0
  e = e + 0
  digits = mant~changeStr(".", "")~strip("T", "0")
  if digits = "" then digits = "0"
  if e >= 16 | e < -4 then do
    m = digits~left(1)
    if digits~length > 1 then m = m || "." || digits~substr(2)
    es = abs(e)
    if es < 10 then es = "0" || es
    if e < 0 then return sign || m || "e-" || es
    return sign || m || "e+" || es
  end
  if e < 0 then return sign || "0." || "0"~copies(-e - 1) || digits
  if digits~length <= e + 1 then return sign || digits || "0"~copies(e + 1 - digits~length) || ".0"
  return sign || digits~left(e + 1) || "." || digits~substr(e + 2)

/* the order CPython iterates a set in. For int and bool keys it is the
   hash table's slot order, simulated here as CPython 3.11+ builds the table
   (table of 8, linear probes of 9, perturbation by 5 bits, resize to 4 x
   used when fill reaches 3/5). Other keys (str hashes are randomised per
   process) keep insertion order. */
::method setOrder class
  use strict arg store
  keys = store~keys
  if keys~items < 2 then return keys~copy
  do e over store~log
    if e[2]~t \= "int" & e[2]~t \= "bool" then return keys~copy
  end
  numeric digits 60
  size = 8; table = .array~new(size); fill = 0; used = 0
  dummy = .object~new
  do e over store~log
    if e[1] == "d" then do
      i = slotOf(table, size, e[2])
      if i > 0 then do; table[i] = dummy; used = used - 1; end
      iterate
    end
    r = place(table, size, e[2], dummy)
    if r = "present" then iterate
    used = used + 1
    if r = "unused" then fill = fill + 1
    if fill * 5 >= (size - 1) * 3 then do
      newsize = 8
      want = used * 4
      if used > 50000 then want = used * 2
      do while newsize <= want; newsize = newsize * 2; end
      old = table
      table = .array~new(newsize)
      do i = 1 to size
        if old[i] \== .nil & old[i] \== dummy then call place table, newsize, old[i], dummy
      end
      size = newsize; fill = used
    end
  end
  out = .array~new
  do i = 1 to size
    if table[i] \== .nil & table[i] \== dummy then out~append(table[i])
  end
  return out

/* the probe sequence of CPython's set table for an int key */
probe: procedure
  use arg k, size
  numeric digits 60
  h = k~v
  m = 2 ** 61 - 1
  if h >= 0 then h = h // m
  else h = -((-h) // m)
  if h = -1 then h = -2
  if h < 0 then h = h + 2 ** 64
  return h

slotOf: procedure
  use arg table, size, k
  numeric digits 60
  h = probe(k, size)
  i = h // size; perturb = h
  do 64
    probes = 0
    if i + 9 <= size - 1 then probes = 9
    do j = 0 to probes
      e = table[i + j + 1]
      if e == .nil then return 0
      if e~isA(.PyV) then if .PyOps~eq(e, k) then return i + j + 1
    end
    perturb = perturb % 32
    i = (i * 5 + 1 + perturb) // size
  end
  return 0

/* add k: answers "present", "unused" (a new slot) or "dummy" (a reused one) */
place: procedure
  use arg table, size, k, dummy
  numeric digits 60
  h = probe(k, size)
  i = h // size; perturb = h; free = 0
  do forever
    probes = 0
    if i + 9 <= size - 1 then probes = 9
    do j = 0 to probes
      e = table[i + j + 1]
      if e == .nil then do
        if free > 0 then do; table[free] = k; return "dummy"; end
        table[i + j + 1] = k
        return "unused"
      end
      if e == dummy then do
        if free = 0 then free = i + j + 1
      end
      else if .PyOps~eq(e, k) then return "present"
    end
    perturb = perturb % 32
    i = (i * 5 + 1 + perturb) // size
  end

/* text as characters: ASCII is the fast case; otherwise UTF-8 sequences */
::method isAscii class
  use strict arg s
  return s~verify(xrange("00"x, "7f"x)) = 0
::method chars class
  use strict arg s
  out = .array~new
  i = 1; n = s~length
  do while i <= n
    b = s~subchar(i)~c2d
    k = 1
    if b >= 240 then k = 4
    else if b >= 224 then k = 3
    else if b >= 192 then k = 2
    out~append(s~substr(i, k))
    i = i + k
  end
  return out
::method ulen class
  use strict arg s
  if .PyOps~isAscii(s) then return s~length
  return .PyOps~chars(s)~items
::method codePoint class
  use strict arg c
  b = c~subchar(1)~c2d
  if c~length = 1 then return b
  if c~length = 2 then return (b - 192) * 64 + c~subchar(2)~c2d - 128
  if c~length = 3 then return (b - 224) * 4096 + (c~subchar(2)~c2d - 128) * 64 + c~subchar(3)~c2d - 128
  return (b - 240) * 262144 + (c~subchar(2)~c2d - 128) * 4096 + (c~subchar(3)~c2d - 128) * 64 + c~subchar(4)~c2d - 128
/* case of one character by code point: Latin-1, Latin Extended-A, Greek
   and Cyrillic; "U" upper, "L" lower; ASCII and everything else as is
   (except sharp s, whose upper case is "SS") */
::method caseChar class
  use strict arg c, how
  if c~length = 1 then do
    if how == "U" then return c~upper
    return c~lower
  end
  cp = .PyOps~codePoint(c)
  isUp = .PyOps~isUpperCp(cp); isLo = .PyOps~isLowerCp(cp)
  if how == "U" & cp = 223 then return "SS"
  if how == "U" & isLo then return .PyOps~utf8(.PyOps~otherCase(cp))
  if how == "L" & isUp then return .PyOps~utf8(.PyOps~otherCase(cp))
  return c
::method utf8 class
  use strict arg cp
  if cp < 128 then return cp~d2c
  if cp < 2048 then return (192 + cp % 64)~d2c || (128 + cp // 64)~d2c
  if cp < 65536 then return (224 + cp % 4096)~d2c || (128 + cp % 64 // 64)~d2c || (128 + cp // 64)~d2c
  return (240 + cp % 262144)~d2c || (128 + cp % 4096 // 64)~d2c || (128 + cp % 64 // 64)~d2c || (128 + cp // 64)~d2c
::method isUpperCp class
  use strict arg cp
  if cp >= 192 & cp <= 222 & cp \= 215 then return .true
  if cp >= 256 & cp <= 383 then return cp // 2 = 0 & cp \= 312
  if cp >= 913 & cp <= 937 & cp \= 930 then return .true
  if cp >= 1024 & cp <= 1071 then return .true
  return .false
::method isLowerCp class
  use strict arg cp
  if cp >= 223 & cp <= 255 & cp \= 247 then return .true
  if cp >= 256 & cp <= 383 then return cp // 2 = 1 | cp = 312
  if cp >= 940 & cp <= 974 then return .true
  if cp >= 1072 & cp <= 1119 then return .true
  return .false
::method otherCase class
  use strict arg cp
  select
    when cp >= 192 & cp <= 222 then return cp + 32
    when cp >= 224 & cp <= 254 then return cp - 32
    when cp = 255 then return 376
    when cp >= 256 & cp <= 383 then do
      if cp // 2 = 0 then return cp + 1
      return cp - 1
    end
    when cp >= 913 & cp <= 937 then return cp + 32
    when cp = 962 then return 931
    when cp >= 945 & cp <= 969 then return cp - 32
    when cp >= 1040 & cp <= 1071 then return cp + 32
    when cp >= 1072 & cp <= 1103 then return cp - 32
    when cp >= 1024 & cp <= 1039 then return cp + 80
    when cp >= 1104 & cp <= 1119 then return cp - 80
    otherwise return cp
  end
::method isLetterChar class
  use strict arg c
  if c~length = 1 then return c~datatype("M")
  cp = .PyOps~codePoint(c)
  return .PyOps~isUpperCp(cp) | .PyOps~isLowerCp(cp) | (cp >= 880 & cp <= 1279)
::method caseStr class
  use strict arg s, how
  if .PyOps~isAscii(s) then do
    if how == "U" then return s~upper
    return s~lower
  end
  out = ""
  do c over .PyOps~chars(s)
    out = out || .PyOps~caseChar(c, how)
  end
  return out

/* Python's whitespace, by code point */
::method isSpaceChar class
  use strict arg c
  cp = .PyOps~codePoint(c)
  if (cp >= 9 & cp <= 13) | (cp >= 28 & cp <= 32) then return .true
  return wordpos(cp, "133 160 5760 8232 8233 8239 8287 12288") > 0 | (cp >= 8192 & cp <= 8202)

::method typeName class
  use strict arg x
  if x~t = "gen" then return "generator"
  return x~t


/* a lazy iterator, as CPython's: seq (an Array read live), enum, zip,
   map, filter, rev (an Array read from the end) */
::class PyIter public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute kind
::attribute src
::attribute idx
::attribute fn
::method init
  expose kind src idx fn
  use strict arg kind, src, fn = .nil, idx = 1
::method next
  expose kind src idx fn
  use strict arg interp
  select
    when kind = "seq" then do
      if idx > src~items then return .nil
      x = src[idx]; idx = idx + 1
      return x
    end
    when kind = "rev" then do
      if idx < 1 | idx > src~items then do; idx = 0; return .nil; end
      x = src[idx]; idx = idx - 1
      return x
    end
    when kind = "enum" then do
      x = src~next(interp)
      if x == .nil then return .nil
      r = .PyOps~tuple(.array~of(.PyOps~int(idx), x))
      idx = idx + 1
      return r
    end
    when kind = "zip" then do
      if src~items = 0 then return .nil
      t = .array~new
      do it over src
        x = it~next(interp)
        if x == .nil then return .nil
        t~append(x)
      end
      return .PyOps~tuple(t)
    end
    when kind = "map" then do
      t = .array~new
      do it over src
        x = it~next(interp)
        if x == .nil then return .nil
        t~append(x)
      end
      return interp~callValue(fn, t, .directory~new)
    end
    when kind = "filter" then do forever
      x = src~next(interp)
      if x == .nil then return .nil
      if fn~t = "NoneType" then keep = .PyOps~truthy(x)
      else keep = .PyOps~truthy(interp~callValue(fn, .array~of(x), .directory~new))
      if keep then return x
    end
  end



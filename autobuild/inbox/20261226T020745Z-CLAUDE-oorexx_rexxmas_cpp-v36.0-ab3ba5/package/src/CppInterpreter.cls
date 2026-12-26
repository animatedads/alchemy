/* CppInterpreter.cls - a C++ interpreter, entirely in ooRexx.
   Rexxmas project, architecture Tom Dyer, code Muse, 24 Dec 2026.
   "Have you ever thought, what would a c++ interpreter look like?"
   Answer: ooRexx objects executing it, naturally.
   Subset v0.1: types, functions/overloads, classes, constructors,
   references, pointers (boxed), templates (function, deduction),
   namespaces, cout/cin, control flow, strings, vectors-lite.
   UB is not undefined here: it raises, with a line number. Testing
   C++ stops being a nightmare when the interpreter refuses to lie.

   v32.0, 24 Dec 2026. Architecture: Tom Dyer. Code up to v31.0: Muse.
   Candidate on v31.0 (double printing, object lifetime, constructors,
   smart pointers, vector capacity, maps, exceptions by family): Claude
   (Opus 5.6), lane rexxmas-objc. Merge and the v32.0 additions (template
   type binding, specialisations, brace members, digit separators, fold
   with a start value, throw of a named object, C++17 assignment order):
   Claude (Fable 5.2), holding lane rexxmas-c-cpp for Muse.
   v33.0, 25 Dec 2026 (one rule each for how a value becomes an object, for
   order and equality, for floating point, for what a name means, for the
   arguments of a template, for a closure's this; common algorithms):
   Claude (Opus 5.6), holding the same lane for Muse. */

::class CppDir public
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::method of class
  numeric digits 40
  use arg a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15, a16, a17, a18, a19, a20, a21, a22, a23, a24
  args = .array~new
  args~append(a1); args~append(a2); args~append(a3); args~append(a4)
  args~append(a5); args~append(a6); args~append(a7); args~append(a8)
  args~append(a9); args~append(a10); args~append(a11); args~append(a12)
  args~append(a13); args~append(a14); args~append(a15); args~append(a16)
  args~append(a17); args~append(a18); args~append(a19); args~append(a20)
  args~append(a21); args~append(a22); args~append(a23); args~append(a24)
  d = .directory~new
  do i = 1 to args~items by 2
    if args[i] = .nil then leave
    d[args[i]] = args[i + 1]
  end
  return d

::class CppValue public
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::attribute type
::attribute value
::attribute initialized
::attribute expired
::attribute dangling
::attribute tainted
::attribute lastWriter
::attribute isStatic
::attribute partial
::attribute isConst
::attribute failed
::attribute chars                          /* of a string: the cells that data() pointed to */
::attribute keyCells                        /* of a map whose keys are not one word: the keys themselves */
::attribute capacity                        /* of a vector: how many fit before it moves */
::attribute isLiteral                       /* "text" as written: a const char*, not a std::string */
::attribute category                        /* 0 has a name; 1 a fresh value, may be taken as it is; 2 std::move(x) */
::attribute temporary                       /* on the engine's list of temporaries: ends with the full expression */
::attribute source                          /* of std::move(x): the cell of x */
::attribute rule                            /* of a set, map or priority_queue: the comparison it was given */
::attribute braced                          /* a pair that is { a, b } as written */
::attribute home                            /* of an element: the list it was spliced into */
::attribute inOrder                         /* of a map: its pairs, as last put in order */
::attribute stream                          /* of a stream: how it writes, and where it reads */
::method init
  expose type value initialized expired tainted lastWriter isStatic partial dangling isConst failed isLiteral capacity category temporary source keyCells stream home inOrder chars rule braced
  numeric digits 40
  failed = 0; stream = .nil; home = .nil; inOrder = .nil; rule = .nil; braced = 0
  category = 0
  temporary = 0
  source = .nil
  keyCells = .nil; chars = .nil
  capacity = 0
  isLiteral = 0
  use strict arg type = "int", value = 0
  initialized = 1
  expired = 0
  dangling = 0
  tainted = 0
  lastWriter = ""
  isStatic = 0
  partial = 0
  isConst = 0
  return self
::method copy
  expose type value initialized expired tainted lastWriter
  numeric digits 40
  copiedValue = value
  if value~isA(.Array) then do
    copiedValue = .array~new
    do elem over value
      copiedValue~append(elem~copy)
    end
  end
  if value~isA(.CppHashTable) then do
    copiedValue = value~twin; do k over value; copiedValue~hold(value~take(k)~copy, k); end
  end
  else if value~isA(.Directory), (left(type, 4) = "map<" | left(type, 4) = "set<") then do
    copiedValue = .directory~new
    do k over value
      copiedValue[k] = value[k]~copy
    end
  end
  if value~isA(.CppObject) then do
    copiedValue = .CppObject~new(value~className)
    copiedValue~typeBindings = value~typeBindings
    do k over value~fields
      copiedValue~fields[k] = value~fields[k]~copy
    end
  end
  c = .CppValue~new(type, copiedValue)
  c~keyCells = self~keyCells; c~rule = self~rule
  c~initialized = initialized
  c~expired = 0
  c~dangling = expired
  c~tainted = tainted
  c~lastWriter = lastWriter
  return c
::method shown                             /* for a look from outside: what may not be read is a question mark */
  numeric digits 40
  signal on syntax name notShown
  return self~toString
  notShown:
  return "?"
::method toString
  expose type value
  numeric digits 40
  if type = "bool" then do
    if value then return "1"
    return "0"
  end
  if type = "string" | type = "string_view" then return value
  if type = "char*", value~isA(.Directory), value~hasIndex("holder"), value["holder"]~isA(.Array), datatype(value["key"], "W") then do
    text = ""                                          /* up to its zero */
    do ci = value["key"] to value["holder"]~items
      if value["holder"][ci]~value = 0 then leave
      text ||= value["holder"][ci]~toString
    end
    return text
  end
  if type = "char" | type = "signed char" | type = "unsigned char" then do
    if datatype(value, "N") then return d2c((value // 256 + 256) // 256, 1)
    return value
  end
  if type = "char[]", value~isA(.Array) then do
    text = ""                                          /* an array of characters: up to its zero too */
    do elem over value
      if \elem~initialized then raise syntax 93.900 additional ("text that is not set - UB refused")
      ch = elem~toString; if ch == "00"x then return text
      text ||= ch
    end
    raise syntax 93.900 additional ("text without its zero - UB refused")
  end
  if cppWidth(type) > 0 then do
    return cppGeneral(value, 6, cppWidth(type))
  end
  if datatype(value, "N") then return format(value, , 0)
  if value~isA(.Directory), value~hasIndex("holder") then do
    target = value["holder"][value["key"]]
    if target = .nil then return "null"
    if target~isA(.CppValue) then if target~value~isA(.CppObject) then return "&" || target~value~className"@"target~value~identityHash
    return "&" || target~toString
  end
  if value~isA(.CppObject) then do
    parts = ""
    do fieldName over value~fields
      parts ||= fieldName || "=" || value~fields[fieldName]~toString || " "
    end
    return value~className || "{" || strip(parts) || "}"
  end
  if value~isA(.Array) then do
    parts = ""
    do elem over value
      if elem~isA(.CppValue) then parts ||= elem~toString || " "
    end
    return "[" || strip(parts) || "]"
  end
  return value
::method truthy
  expose value type failed
  numeric digits 40
  if wordpos(type, "stringstream istream ostream ifstream ofstream") > 0 then return \failed
  if value = .nil then return 0
  return value \= 0 & value \= ""

::class CppStream public                      /* setw, hex, setprecision .. belong to one stream each */
::attribute width
::attribute precision
::attribute fixed
::attribute base
::attribute fill
::attribute words
::attribute align
::attribute upper
::attribute plus
::attribute prefixed
::attribute readAt
::attribute ended
::attribute begun                           /* it was given a text, and writes over it */
::method init
  expose width precision fixed base fill words align upper plus prefixed readAt ended begun
  numeric digits 40
  width = 0; precision = 6; fixed = 0; base = 10; fill = " "; words = 0; align = "right"; upper = 0; plus = 0; prefixed = 0; readAt = 1; ended = 0; begun = 0
::method set
  expose width precision fixed base fill words align upper plus prefixed
  numeric digits 40
  use strict arg manipulator
  parse value changestr("std::", manipulator, "") with what number
  select
    when what = "setw" then width = number
    when what = "setprecision" then precision = max(0, number)
    when what = "setfill" then fill = d2c(number)
    when what = "fixed" then fixed = 1
    when what = "scientific" then fixed = 2
    when what = "defaultfloat" then fixed = 0
    when what = "hex" then base = 16
    when what = "oct" then base = 8
    when what = "dec" then base = 10
    when what = "left" | what = "right" | what = "internal" then align = what
    when what = "boolalpha" then words = 1
    when what = "noboolalpha" then words = 0
    when what = "uppercase" then upper = 1
    when what = "nouppercase" then upper = 0
    when what = "showpos" then plus = 1
    when what = "noshowpos" then plus = 0
    when what = "showbase" then prefixed = 1
    when what = "noshowbase" then prefixed = 0
    when wordpos(what, "flush skipws ws") > 0 then nop
    when what = "endl" then return "0a"x
    when what = "ends" then return "00"x
    otherwise raise syntax 93.900 additional ("the manipulator" what "- not supported yet")
  end
  return ""
::method shown                              /* the text that << writes for this value */
  expose width precision fixed base fill words align upper plus prefixed
  numeric digits 40
  use strict arg cell, whole
  type = cell~type; value = cell~value; front = ""
  select
    when cppWidth(type) > 0 then do
      bits = cppWidth(type)
      if \datatype(value, "N") then text = cppGeneral(value, 6)
      else if fixed = 2 then text = cppScientific(value, precision, bits)
      else if fixed = 1 then text = cppFixed(value, precision, bits)
      else text = cppGeneral(value, precision, bits)
      if upper then text = upper(text)
      if left(text, 1) = "-" then do; front = "-"; text = substr(text, 2); end
      else if plus then front = "+"
    end
    when type = "bool" & words then text = word("false true", 1 + (value \= 0))
    when datatype(value, "N"), wordpos(type, "bool short int long unsigned size_t") > 0 | wordpos(type, "unsigned") = 0 & pos("long", type) > 0 & right(type, 1) \= "*" | type = "unsigned short" | type = "unsigned long" | type = "unsigned long long" then do
      if type = "bool" then value = (value \= 0)
      if base = 10 then do
        text = format(value, , 0)
        if value < 0 then do; front = "-"; text = substr(text, 2); end
        else if plus, type \= "bool", type \= "size_t", word(type, 1) \= "unsigned" then front = "+"
      end
      else do
        if value < 0 then do; bits = 32; if type = "short" then bits = 16; if pos("long", type) > 0 then bits = 64; value += 2 ** bits; end
        if base = 16 then do; text = strip(d2x(value), "L", "0"); if text = "" then text = 0; if \upper then text = lower(text); end
        else do; text = ""; do until value = 0; text = (value // 8) || text; value = value % 8; end; end
        if prefixed, text \= "0" then do; front = "0"; if base = 16 then front = word("0x 0X", 1 + upper); if base = 8 then do; text = "0"text; front = ""; end; end
      end
    end
    otherwise text = whole
  end
  length = length(front || text)
  if width > length then do
    if align = "left" then text = front || text || copies(fill, width - length)
    else if align = "internal" then text = front || copies(fill, width - length) || text
    else text = copies(fill, width - length) || front || text
  end
  else text = front || text
  width = 0
  return text

::class CppCharCell public subclass CppValue    /* one character of a string: read and written in the string itself */
::method init
  expose owner at zero
  numeric digits 40
  use strict arg owner, at, zero = 0                /* zero: the one after the last character, always \0 */
  self~init:super("char", 0)
::method value
  expose owner at zero
  numeric digits 40
  text = owner~value
  if zero, at = length(text) + 1 then return 0
  if at > length(text) then raise syntax 93.900 additional ("a character that the string no longer has - UB refused")
  code = c2d(substr(text, at, 1)); if code > 127 then code -= 256
  return code
::method "value="
  expose owner at zero
  numeric digits 40
  use strict arg given
  if zero, at = length(owner~value) + 1 then do; if given = 0 | given == "00"x then return; raise syntax 93.900 additional ("a write over the zero that ends a string - UB refused"); end
  if at > length(owner~value) then raise syntax 93.900 additional ("a character that the string no longer has - UB refused")
  if datatype(given, "N") then given = d2c((given // 256 + 256) // 256, 1)
  owner~value = overlay(given, owner~value, at)
::method copy
  numeric digits 40
  return .CppValue~new("char", self~value)
::method toString
  numeric digits 40
  return d2c((self~value + 256) // 256, 1)
::method truthy
  numeric digits 40
  return self~value \= 0

::class CppByteCell public subclass CppValue    /* one byte of a number in a union: read and written in the number itself */
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::method init
  expose owner at engine kind
  numeric digits 40
  use strict arg owner, at, engine, kind
  self~init:super(kind, 0)
::method bytes
  expose owner engine
  numeric digits 40
  parse value engine~sizeOf(owner~type) with size .
  return engine~bytesOf(engine~leavesAt(.CppDir~of("holder", .array~of(owner), "key", 1), size, "a union"), size)
::method value
  expose at engine kind
  numeric digits 40
  return engine~fromBytes(substr(self~bytes, at, 1), kind)~value
::method "value="
  expose owner at engine
  numeric digits 40
  use strict arg given
  owner~value = engine~fromBytes(overlay(d2c((given // 256 + 256) // 256, 1), self~bytes, at), owner~type)~value
::method copy
  expose kind
  numeric digits 40
  return .CppValue~new(kind, self~value)
::method toString
  numeric digits 40
  return d2c((self~value + 256) // 256, 1)
::method truthy
  numeric digits 40
  return self~value \= 0

::class CppBitCell public subclass CppValue    /* one bit of a bitset */
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::method init
  expose owner at
  numeric digits 40
  use strict arg owner, at
  self~init:super("bool", 0)
::method value
  expose owner at
  numeric digits 1300
  return (owner~value % 2 ** at) // 2
::method "value="
  expose owner at
  numeric digits 1300
  use strict arg given
  owner~value = owner~value + ((given \= 0) - (owner~value % 2 ** at) // 2) * 2 ** at
::method copy
  numeric digits 40
  return .CppValue~new("bool", self~value)
::method toString
  numeric digits 40
  return self~value
::method truthy
  numeric digits 40
  return self~value

::class CppView public subclass CppValue       /* a std::string_view: it sees the characters where they are, as they are now */
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::method init
  expose seen from count size text
  numeric digits 40
  use strict arg seen = .nil, from = 0, count = 0, text = ""
  size = 0; if seen~isA(.CppValue) then size = length(seen~value)
  self~init:super("string_view", "")
::method state
  expose seen from count size text
  numeric digits 40
  return .array~of(seen, from, count, size, text)
::method follow                            /* v = w */
  expose seen from count size text
  numeric digits 40
  use strict arg other
  held = other~state; seen = held[1]; from = held[2]; count = held[3]; size = held[4]; text = held[5]
::method part                              /* a view of a part of it */
  expose seen from count size text
  numeric digits 40
  use strict arg first, many
  made = .CppView~new; made~follow(self); made~narrow(first, many)
  return made
::method many
  expose seen from count size text
  numeric digits 40
  if seen = .nil then return length(text)
  return count
::method narrow
  expose seen from count size text
  numeric digits 40
  use strict arg first, many
  if seen = .nil then text = substr(text, first + 1, many); else do; from += first; count = many; end
::method value
  expose seen from count size text
  numeric digits 40
  if seen = .nil then return text
  if seen~isA(.Array) then do
    out = ""
    do ci = from + 1 to from + count
      cell = seen[ci]; if cell = .nil then raise syntax 93.900 additional ("a std::string_view beyond its array - UB refused")
      if cell~expired then raise syntax 93.900 additional ("a std::string_view of characters that are gone - UB refused")
      out ||= cell~toString
    end
    return out
  end
  if seen~expired then raise syntax 93.900 additional ("a std::string_view of a string that is gone - UB refused")
  now = seen~value
  if length(now) = size then return substr(now, from + 1, count)
  if length(now) > max(15, size) then raise syntax 93.900 additional ("a std::string_view of a string that has grown since - not supported yet")
  if length(now) < from + count then raise syntax 93.900 additional ("a std::string_view of a string that is shorter now - not supported yet")
  return substr(now, from + 1, count)
::method "value="
  expose seen from count size text
  numeric digits 40
  use strict arg given
  seen = .nil; text = given
::method copy
  numeric digits 40
  made = .CppView~new; made~follow(self); made~initialized = self~initialized; made~tainted = self~tainted; made~lastWriter = self~lastWriter
  return made
::method toString
  numeric digits 40
  return self~value

::class CppHashTable public subclass directory   /* unordered_map and unordered_set: walked in the order that libstdc++ has */
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::constant PRIMES "1 2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59 61 67 71 73 79 83 89 97 103 109 113 127 137 139 149 157 167 179 193 199 211 227 241 257 277 293 313 337 359 383 409 439 467 503 541 577 619 661 709 761 823 887 953 1031 1109 1193 1289 1381 1493 1613 1741 1879 2029 2179 2357 2549 2753 2971 3209 3469 3739 4027 4349 4703 5087 5503 5953 6427 6949 7517 8123 8783 9497 10273 11113 12011 12983 14033 15173 16411 17749 19183 20753 22447 24281 26267 28411 30727 33223 35933 38873 42043 45481 49201 53201 57557 62233 67307 72817 78779 85229 92203 99733 107897 116731 126271 136607 147793 159871 172933 187091 202409 218971 236897 256279 277261 299951 324503 351061 379787 410857 444487 480881 520241 562841 608903 658753 712697 771049 834181 902483 976369 1056323 1142821 1236397 1337629 1447153 1565659 1693859 1832561 1982627 2144977 2320627 2510653 2716249 2938679 3179303"
::constant HEAD "the head of the list, no key"
::attribute codes                         /* what a hash function of the program gave */
::attribute kind                          /* of the keys */
::attribute engine
::attribute buckets
::attribute limit                         /* more elements than this: more buckets */
::attribute after                         /* the list: after each key the next */
::attribute first                         /* of each bucket: the key before its first one */
::method init
  numeric digits 40
  use strict arg kind = "int", engine = .nil
  self~init:super
  self~kind = kind; self~engine = engine; self~codes = .directory~new; self~buckets = 1; self~limit = 0; self~after = .directory~new; self~first = .directory~new
::method twin                              /* another one with the same order; its elements are for the caller */
  numeric digits 40
  use strict arg
  t = .CppHashTable~new(self~kind, self~engine); t~codes = self~codes~copy; t~buckets = self~buckets; t~limit = self~limit; t~after = self~after~copy; t~first = self~first~copy
  do key over self; t~hold(self~take(key), key); end
  return t
::method hold
  numeric digits 40
  use strict arg value, key
  self~"[]=":super(value, key)
::method take
  numeric digits 40
  use strict arg key
  return self~"[]":super(key)
::method codeOf
  numeric digits 40
  use strict arg key
  if self~codes~hasIndex(key) then return self~codes[key]
  code = self~engine~hashOfText(self~kind, key); self~codes[key] = code
  return code
::method bucketOf
  numeric digits 40
  use strict arg key
  return self~codeOf(key) // self~buckets
::method nextPrime
  numeric digits 40
  use strict arg n
  if n > 0 & n < 3 then return 2
  do p over self~PRIMES~makeArray(" "); if p >= n then return p; end
  raise syntax 93.900 additional ("more than 3 million buckets - not supported yet")
::method "[]="
  numeric digits 40
  use strict arg value, key
  if self~hasIndex(key) then do; self~"[]=":super(value, key); return; end
  many = self~items + 1
  if many > self~limit then do
    least = many; if self~limit = 0 then least = max(many, 11)
    if least >= self~buckets then self~rebuild(self~nextPrime(max(least + 1, self~buckets * 2))); else self~limit = self~buckets
  end
  b = self~bucketOf(key)
  if self~first~hasIndex(b) then do; p = self~first[b]; self~link(key, self~after[p]); self~after[p] = key; end
  else do
    self~link(key, self~after[self~HEAD]); self~after[self~HEAD] = key; if self~after[key] \= .nil then self~first[self~bucketOf(self~after[key])] = key
    self~first[b] = self~HEAD
  end
  self~"[]=":super(value, key)
::method link private
  numeric digits 40
  use strict arg key, next
  if next = .nil then self~after~remove(key); else self~after[key] = next
::method rebuild
  numeric digits 40
  use strict arg n
  old = self~after; self~after = .directory~new; self~first = .directory~new; self~buckets = n; self~limit = n; begins = 0
  p = old[self~HEAD]
  do while p \= .nil
    next = old[p]; b = self~bucketOf(p)
    if self~first~hasIndex(b) then do; q = self~first[b]; self~link(p, self~after[q]); self~after[q] = p; end
    else do
      self~link(p, self~after[self~HEAD]); self~after[self~HEAD] = p; self~first[b] = self~HEAD
      if self~after[p] \= .nil then self~first[begins] = p
      begins = b
    end
    p = next
  end
::method room                              /* reserve and rehash */
  numeric digits 40
  use strict arg n
  n = self~nextPrime(max(n, self~items + 1)); if n \= self~buckets then self~rebuild(n)
::method put
  numeric digits 40
  use strict arg value, key
  self[key] = value
::method remove
  numeric digits 40
  use strict arg key
  if \self~hasIndex(key) then return .nil
  b = self~bucketOf(key); before = self~first[b]; p = before; do while self~after[p] \== key; p = self~after[p]; end
  next = self~after[key]; other = -1; if next \= .nil then other = self~bucketOf(next)
  if p == before then do
    if other \= b then do; if next \= .nil then self~first[other] = before; self~first~remove(b); end
  end
  else if next \= .nil, other \= b then self~first[other] = p
  self~link(p, next); self~after~remove(key); self~codes~remove(key)
  return self~remove:super(key)
::method empty
  numeric digits 40
  self~empty:super; self~codes = .directory~new; self~after = .directory~new; self~first = .directory~new
::method allIndexes
  numeric digits 40
  out = .array~new; p = self~after[self~HEAD]
  do while p \= .nil; out~append(p); p = self~after[p]; end
  return out
::method makeArray
  numeric digits 40
  return self~allIndexes
::method copy
  numeric digits 40
  return self~twin

::class CppClasses public subclass directory   /* the classes; an instance of a template with specialisations is made when it is first asked for */
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::attribute engine
::method hasIndex
  numeric digits 40
  use strict arg name
  if self~hasIndex:super(name) then return 1
  if pos("<", name) < 2 then return 0
  return self~engine~instance(name) \= .nil
::method "[]"
  numeric digits 40
  use strict arg name
  if self~hasIndex:super(name) then return self~"[]":super(name)
  if pos("<", name) < 2 then return .nil
  return self~engine~instance(name)
::method has                               /* without making it */
  numeric digits 40
  use strict arg name
  return self~hasIndex:super(name)
::method take
  numeric digits 40
  use strict arg name
  return self~"[]":super(name)

::class CppObject public
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::attribute className
::attribute fields
::attribute typeBindings                    /* of an object of a class template: T is int */
::attribute owner                           /* the shared_ptr it began in, for shared_from_this() */
::attribute ended                           /* its destructor is done: every later use is refused */
::attribute built                           /* while its constructor runs: the base, then each member that is ready */
::method init
  expose className fields typeBindings built ended owner
  numeric digits 40
  use strict arg className
  owner = .nil
  ended = 0
  built = .array~new
  fields = .directory~new
  typeBindings = .nil
  return self

::class CppLexer public
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::method tokenize class
  numeric digits 40
  use strict arg source
  tokens = .array~new
  i = 1
  n = length(source)
  line = 1
  do while i <= n
    c = substr(source, i, 1)
    if c = "0a"x then do
      line += 1; i += 1; iterate
    end
    if c = " " | c = "09"x | c = "0d"x then do
      i += 1; iterate
    end
    if substr(source, i, 2) = "//" then do
      do while i <= n & substr(source, i, 1) \= "0a"x
        i += 1
      end
      iterate
    end
    if substr(source, i, 2) = "/*" then do
      i += 2
      do while i < n & substr(source, i, 2) \= "*/"
        if substr(source, i, 1) = "0a"x then line += 1
        i += 1
      end
      i += 2
      iterate
    end
    if c = "#" then do
      /* preprocessor line: handled before lexing, skip here */
      do while i <= n & substr(source, i, 1) \= "0a"x
        i += 1
      end
      iterate
    end
    if pos(c, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_") > 0 then do
      start = i
      do while i <= n & pos(substr(source, i, 1), "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") > 0
        i += 1
      end
      word = substr(source, start, i - start)
      if word == "R", substr(source, i, 1) = '"' then do                       /* R"x( .. )x" */
        open = pos("(", source, i); closing = ")" || substr(source, i + 1, open - i - 1) || '"'
        stop = pos(closing, source, open); if open = 0 | stop = 0 then raise syntax 93.900 additional ("C++ parse error line" line": a raw string without an end")
        text = substr(source, open + 1, stop - open - 1); i = stop + length(closing)
        if tokens~items > 0, tokens[tokens~items]["kind"] = "string" then tokens[tokens~items]["text"] ||= text
        else tokens~append(.CppDir~of("kind", "string", "text", text, "line", line))
        line += length(text) - length(changestr("0a"x, text, ""))
        iterate
      end
      if wordpos(word, "u8 u U L u8R uR UR LR") > 0, pos(substr(source, i, 1), """'") > 0 then raise syntax 93.900 additional ("C++ parse error line" line": wide and unicode literals - not supported yet")
      last = tokens~items; afterStd = 0
      if wordpos(word, "less greater less_equal greater_equal equal_to not_equal_to plus minus multiplies divides modulus") > 0, last >= 2 then if tokens[last]["text"] = "::" then do     /* std::ranges::less is std::less<> here, and so is std::less{} */
        if tokens[last - 1]["text"] = "ranges" then do; tokens~delete(last); tokens~delete(last - 1); afterStd = 1; end
        else afterStd = tokens[last - 1]["text"] = "std"
      end
      tokens~append(.CppDir~of("kind", "id", "text", word, "line", line))
      if afterStd, left(strip(substr(source, i, 60), "L"), 1) = "{" then tokens~append(.CppDir~of("kind", "op", "text", "<>", "line", line))
      iterate
    end
    if datatype(c, "N") | (c = "." & datatype(substr(source, i + 1, 1), "N")) then do
      start = i
      isDouble = 0
      if substr(source, i, 2) = "0x" | substr(source, i, 2) = "0X" then do
        i += 2
        hexStart = i
        do while i <= n & pos(substr(source, i, 1), "0123456789abcdefABCDEF'") > 0
          i += 1
        end
        hexText = changestr("'", substr(source, hexStart, i - hexStart), "")
        ahead = verify(source" ", "0123456789abcdefABCDEF", "N", i + (substr(source, i, 1) = "."))
        if pos(substr(source, ahead, 1), "pP") > 0, ahead = i | substr(source, i, 1) = "." then do            /* 0x1.8p3 */
          part = ""; if ahead > i then part = substr(source, i + 1, ahead - i - 1)
          i = ahead + 1; signOf = 1; if pos(substr(source, i, 1), "+-") > 0 then do; if substr(source, i, 1) = "-" then signOf = -1; i += 1; end
          stop = verify(source" ", "0123456789", "N", i); power = signOf * substr(source, i, stop - i) - 4 * length(part); i = stop
          numeric digits 1200
          whole = 0; do ch over (hexText || part)~makeArray(""); whole = whole * 16 + pos(upper(ch), "0123456789ABCDEF") - 1; end
          if power >= 0 then whole = whole * 2 ** power; else whole = whole / 2 ** (-power)
          litType = "double"; bits = 53
          if pos(substr(source, i, 1), "fF") > 0 then do; litType = "float"; bits = 24; i += 1; end
          else if pos(substr(source, i, 1), "lL") > 0 then do; litType = "float80"; bits = 64; i += 1; end
          whole = cppNearest(whole, bits); numeric digits 40
          tokens~append(.CppDir~of("kind", "double", "text", whole, "line", line, "litType", litType, "said", whole)); iterate
        end
        hexSuffix = ""
        do while i <= n & pos(substr(source, i, 1), "uUlL") > 0
          hexSuffix ||= upper(substr(source, i, 1))
          i += 1
        end
        value = 0
        do hi = 1 to length(hexText)
          value = value * 16 + pos(upper(substr(hexText, hi, 1)), "0123456789ABCDEF") - 1
        end
        select
          when value > 9223372036854775807 | (pos("U", hexSuffix) > 0 & pos("L", hexSuffix) > 0) then hexType = "unsigned long"
          when pos("L", hexSuffix) > 0 then hexType = "long"
          when value > 4294967295 then do; hexType = "long"; if pos("U", hexSuffix) > 0 then hexType = "unsigned long"; end
          when value > 2147483647 | pos("U", hexSuffix) > 0 then hexType = "unsigned"
          otherwise hexType = "int"
        end
        tokens~append(.CppDir~of("kind", "int", "text", value, "line", line, "litType", hexType))
        iterate
      end
      if substr(source, start, 2) = "0b" | substr(source, start, 2) = "0B" then do
        i = start + 2
        binValue = 0
        do while i <= n & pos(substr(source, i, 1), "01'") > 0
          if substr(source, i, 1) \= "'" then binValue = binValue * 2 + substr(source, i, 1)
          i += 1
        end
        binSuffix = ""
        do while i <= n & pos(substr(source, i, 1), "uUlL") > 0; binSuffix ||= upper(substr(source, i, 1)); i += 1; end
        select
          when binValue > 9223372036854775807 | (pos("U", binSuffix) > 0 & (pos("L", binSuffix) > 0 | binValue > 4294967295)) then binType = "unsigned long"
          when pos("L", binSuffix) > 0 | binValue > 4294967295 then binType = "long"
          when pos("U", binSuffix) > 0 | binValue > 2147483647 then binType = "unsigned"
          otherwise binType = "int"
        end
        tokens~append(.CppDir~of("kind", "int", "text", binValue, "line", line, "litType", binType))
        iterate
      end
      do while i <= n & (datatype(substr(source, i, 1), "W") | (substr(source, i, 1) = "'" & datatype(substr(source, i + 1, 1), "W")))
        i += 1
      end
      if i <= n & substr(source, i, 1) = "." & \datatype(substr(source, i + 1, 1), "W") & (pos(substr(source, i + 1, 1), "._") = 0 & \datatype(substr(source, i + 1, 1), "M") | (pos(lower(substr(source, i + 1, 1)), "f") = 1 & \datatype(substr(source, i + 2, 1), "M"))) then do
        isDouble = 1; i += 1                                                      /* 1. and 1.f */
      end
      if i <= n & substr(source, i, 1) = "." & datatype(substr(source, i + 1, 1), "N") then do
        isDouble = 1; i += 1
        do while i <= n & datatype(substr(source, i, 1), "N")
          i += 1
        end
      end
      if i <= n & (substr(source, i, 1) = "e" | substr(source, i, 1) = "E") then do
        isDouble = 1; i += 1
        if substr(source, i, 1) = "+" | substr(source, i, 1) = "-" then i += 1
        do while i <= n & datatype(substr(source, i, 1), "N")
          i += 1
        end
      end
      suffixStart = i
      wordEnd = verify(source" ", "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789", "N", i)
      if wordpos(substr(source, i, wordEnd - i), "us min h s ms ns") = 0 then do while i <= n & pos(substr(source, i, 1), "uUlLfF") > 0
        i += 1
      end
      text = changestr("'", substr(source, start, suffixStart - start), "")
      if \isDouble, length(text) > 1, left(text, 1) = "0", datatype(text, "W") then do
        value = 0
        do oi = 2 to length(text)
          value = value * 8 + substr(text, oi, 1)
        end
        text = value
      end
      kind = "int"
      if isDouble then kind = "double"
      suffix = upper(substr(source, suffixStart, i - suffixStart))
      litType = "int"
      if pos("U", suffix) > 0 & pos("L", suffix) > 0 then litType = "unsigned long"
      else if pos("U", suffix) > 0 then litType = "unsigned"
      else if pos("L", suffix) > 0 then litType = "long"
      if \isDouble, datatype(text, "W") then do
        if litType = "int", text > 2147483647 then litType = "long"
        if litType = "unsigned", text > 4294967295 then litType = "unsigned long"
      end
      if isDouble then do
        litType = "double"; bits = 53
        if pos("F", suffix) > 0 then do; litType = "float"; bits = 24; end
        if pos("L", suffix) > 0 then do; litType = "float80"; bits = 64; end
        said = text; text = cppNearest(text, bits)
      end
      tokens~append(.CppDir~of("kind", kind, "text", text, "line", line, "litType", litType))
      if isDouble then tokens[tokens~items]["said"] = said
      iterate
    end
    if c = '"' then do
      i += 1
      text = ""
      do while i <= n & substr(source, i, 1) \= '"'
        ch = substr(source, i, 1)
        if ch = "\" then do
          i += 1
          parse value cppEscape(source, i) with code i
          text ||= d2c(code)
        end
        else text ||= ch
        i += 1
      end
      i += 1
      if tokens~items > 0, tokens[tokens~items]["kind"] = "string" then tokens[tokens~items]["text"] ||= text       /* "a" "b" */
      else tokens~append(.CppDir~of("kind", "string", "text", text, "line", line))
      iterate
    end
    if c = "'" then do
      i += 1
      text = ""
      do while i <= n & substr(source, i, 1) \= "'"
        ch = substr(source, i, 1)
        if ch = "\" then do
          i += 1
          parse value cppEscape(source, i) with code i
          text ||= d2c(code)
        end
        else text ||= ch
        i += 1
      end
      i += 1
      tokens~append(.CppDir~of("kind", "char", "text", text, "line", line))
      iterate
    end
    three = substr(source, i, 3)
    two = substr(source, i, 2)
    if two = "&=" | two = "|=" | two = "^=" then do
      tokens~append(.CppDir~of("kind", "op", "text", two, "line", line))
      i += 2; iterate
    end
    if three = "<<=" | three = ">>=" | three = "..." | three = "<=>" then do
      tokens~append(.CppDir~of("kind", "op", "text", three, "line", line))
      i += 3; iterate
    end
    if wordpos(two, "<< >> <= >= == != && || ++ -- += -= *= /= %= -> :: [[ ]]") > 0 then do
      tokens~append(.CppDir~of("kind", "op", "text", two, "line", line))
      i += 2; iterate
    end
    tokens~append(.CppDir~of("kind", "op", "text", c, "line", line))
    i += 1
  end
  tokens~append(.CppDir~of("kind", "eof", "text", "", "line", line))
  return self~tidied(tokens)
::method tidied class                      /* without [[attributes]]; std::pair(a, b) is std::make_pair(a, b) */
  numeric digits 40
  use strict arg tokens
  kept = .array~new; depth = 0; closing = .array~new
  ti = 0
  do while ti < tokens~items
    ti += 1; t = tokens[ti]; isOp = t["kind"] = "op"
    if isOp, t["text"] = "[[" then do; depth += 1; iterate; end
    if depth > 0 then do; if isOp, t["text"] = "]]" then depth -= 1; if t["kind"] \= "eof" then iterate; end
    if t["kind"] = "id", t["text"] = "long", tokens[ti + 1]["text"] = "double", tokens[ti + 1]["kind"] = "id" then do; t["text"] = "float80"; ti += 1; end
    if t["kind"] = "id", wordpos(t["text"], "pair tuple optional") > 0, ti > 2 then do
      after = tokens[ti + 1]
      if after["kind"] = "op", after["text"] = "(" | after["text"] = "{", tokens[ti - 1]["text"] = "::", tokens[ti - 2]["text"] = "std" then do
        t["text"] = "make_" || t["text"]
        if after["text"] = "{" then do
          after["text"] = "("; level = 0
          do close = ti + 1 to tokens~items
            if tokens[close]["kind"] \= "op" then iterate
            if wordpos(tokens[close]["text"], "( {") > 0 then level += 1
            if wordpos(tokens[close]["text"], ") }") > 0 then do; level -= 1; if level = 0 then do; tokens[close]["text"] = ")"; leave; end; end
          end
        end
      end
    end
    kept~append(t)
  end
  return self~withoutAliases(kept)
::method withoutAliases class              /* template<class T> using W = vector<T>;  W<int> is vector<int> from here on */
  numeric digits 40
  use strict arg tokens
  found = .directory~new; seen = 0
  do t over tokens; if t["text"] == "using" then do; seen = 1; leave; end; end
  if \seen then return tokens
  kept = .array~new; depth = 0; open = .array~new; spaces = 0; ti = 0
  do while ti < tokens~items
    ti += 1; t = tokens[ti]; text = t["text"]; plain = t["kind"] = "op" | t["kind"] = "id"
    if plain, text == "{" then do; space = 0; if ti > 2 then space = tokens[ti - 1]["text"] == "namespace" | tokens[ti - 2]["text"] == "namespace"; open~append(space); if \space then depth += 1; end
    if plain, text == "}", open~items > 0 then do; if \open[open~items] then depth -= 1; open~delete(open~items); end
    if plain, text == "template", depth = 0, tokens[ti + 1]["text"] == "<" then do
      close = self~angleEnd(tokens, ti + 1)
      if close > 0 then if tokens[close + 1]["text"] == "using", tokens[close + 3]["text"] == "=" then do
        params = .array~new; good = 1; part = .array~new
        do pi = ti + 2 to close
          if pi = close | tokens[pi]["text"] == "," then do
            if part~items = 2 then params~append(part[2]); else good = 0; part = .array~new
          end
          else part~append(tokens[pi]["text"])
        end
        body = .array~new; used = .directory~new; bi = close + 4
        do while tokens[bi]["text"] \== ";", tokens[bi]["kind"] \= "eof"; body~append(tokens[bi]); used[tokens[bi]["text"]] = 1; bi += 1; end
        do p over params; if \used~hasIndex(p) then good = 0; end
        if good, tokens[bi]["text"] == ";" then do
          found[tokens[close + 2]["text"]] = .array~of(params, self~spliced(body, found)); ti = bi; iterate
        end
      end
    end
    if t["kind"] = "id", found~hasIndex(text) then if tokens[ti + 1]["text"] == "<" then do
      close = self~angleEnd(tokens, ti + 1)
      if close > 0 then do
        piece = .array~new; do pi = ti to close; piece~append(tokens[pi]); end
        do one over self~spliced(piece, found); kept~append(one); end
        ti = close; iterate
      end
    end
    kept~append(t)
  end
  return kept
::method angleEnd class                    /* where the < here is closed; >> is made two */
  numeric digits 40
  use strict arg tokens, from
  depth = 0
  do ai = from to min(from + 400, tokens~items)
    t = tokens[ai]; if t["kind"] \= "op" then iterate
    if wordpos(t["text"], "( [ {") > 0 then depth += 100
    if wordpos(t["text"], ") ] }") > 0 then depth -= 100
    if wordpos(t["text"], "; && ||") > 0 then return 0
    if t["text"] = "<" then depth += 1
    if t["text"] = ">>", depth // 100 = 1 then do; t["text"] = ">"; tokens~insert(.CppDir~of("kind", "op", "text", ">", "line", t["line"]), ai); end
    else if t["text"] = ">>" then do; t["text"] = ">"; tokens~insert(.CppDir~of("kind", "op", "text", ">", "line", t["line"]), ai); end
    if t["text"] = ">" then do; depth -= 1; if depth = 0 then return ai; end
    if depth < 0 then return 0
  end
  return 0
::method spliced class                     /* these tokens, with every W<..> in them written out */
  numeric digits 40
  use strict arg tokens, found
  out = .array~new; ti = 0
  do while ti < tokens~items
    ti += 1; t = tokens[ti]
    if t["kind"] \= "id" | \found~hasIndex(t["text"]) | ti = tokens~items then do; out~append(t); iterate; end
    if tokens[ti + 1]["text"] \== "<" then do; out~append(t); iterate; end
    close = self~angleEnd(tokens, ti + 1); if close = 0 then do; out~append(t); iterate; end
    params = found[t["text"]][1]; body = found[t["text"]][2]; given = .directory~new; part = .array~new; which = 1; depth = 0
    do pi = ti + 2 to close
      p = tokens[pi]["text"]; if tokens[pi]["kind"] \= "op" then p = ""
      if wordpos(p, "< ( [ {") > 0 then depth += 1
      if wordpos(p, "> ) ] }") > 0 then depth -= 1
      if pi = close | (p = "," & depth = 0) then do; if params~hasIndex(which) then given[params[which]] = self~spliced(part, found); which += 1; part = .array~new; end
      else part~append(tokens[pi])
    end
    do b over body
      if b["kind"] = "id", given~hasIndex(b["text"]) then do g over given[b["text"]]; out~append(self~sameToken(g, t["line"])); end
      else out~append(self~sameToken(b, t["line"]))
    end
    ti = close
  end
  return out
::method sameToken class
  numeric digits 40
  use strict arg token, line
  made = .CppDir~of; do key over token; made[key] = token[key]; end
  made["line"] = line
  return made

::class CppParser public
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::attribute tokens
::attribute pos
::attribute macros
::attribute knownTypes
::attribute typeAliases
::attribute typeNodes                     /* what stands in each decltype( ) */
::attribute concepts                      /* names of concepts */
::attribute typeNeeds                     /* the conditions of each enable_if that stood for a type */
::attribute enabledType
::attribute specials                      /* the class templates that have specialisations: a directory of their declarations */
::attribute classNames                    /* every class that the program has */
::attribute inSpecial                     /* 1 while the header of such a declaration is read */
::attribute shared
::attribute aliasLog                      /* what setAlias has changed, to be undone */
::attribute inOuter                       /* the class whose body is read, for a class template inside it */
::attribute genericNow
::attribute alignedNames                   /* what is declared with alignas */
::attribute mutables                       /* members that are declared mutable, by their name */
::attribute varTemplates                   /* the variable templates, by their name */
::attribute inArgument                    /* 1 while an argument between < and > is read */
::attribute memberTypes                   /* P::type of these */
::method init
  expose tokens pos macros knownTypes typeAliases typeNodes concepts
  typeNodes = .array~new; concepts = .directory~new; self~typeNeeds = .array~new; self~enabledType = "void"
  self~specials = .directory~new; self~memberTypes = .directory~new; self~inSpecial = 0; self~inArgument = 0; self~varTemplates = .directory~new; self~mutables = .directory~new; self~alignedNames = .directory~new; self~inOuter = ""; self~genericNow = 0; self~aliasLog = .array~new; self~shared = 0; self~classNames = .directory~new
  numeric digits 40
  knownTypes = .directory~new
  do kt over .array~of("multimap", "multiset", "errc", "array", "string_view", "span", "initializer_list", "optional", "variant", "any", "function", "unique_ptr", "shared_ptr", "weak_ptr", "vector", "map", "set", "deque", "unordered_map", "priority_queue", "stack", "queue", "bitset", "complex", "future", "regex", "expected", "generator", "source_location", "mdspan", "extents", "inplace_vector", "flat_map", "flat_set", "hive", "simd", "exception_ptr", "thread", "lock_guard", "unique_lock", "scoped_lock", "mutex", "atomic", "pair", "tuple", "stringstream", "ostringstream", "istringstream", "ofstream", "ifstream", "fstream")
    knownTypes[kt] = 1
  end
  typeAliases = .directory~new
  self~knownTypes["int8_t"] = 1; self~typeAliases["int8_t"] = "signed char"
  self~knownTypes["uint8_t"] = 1; self~typeAliases["uint8_t"] = "unsigned char"
  self~knownTypes["int16_t"] = 1; self~typeAliases["int16_t"] = "short"
  self~knownTypes["uint16_t"] = 1; self~typeAliases["uint16_t"] = "unsigned short"
  self~knownTypes["int32_t"] = 1; self~typeAliases["int32_t"] = "int"
  self~knownTypes["uint32_t"] = 1; self~typeAliases["uint32_t"] = "unsigned"
  self~knownTypes["int64_t"] = 1; self~typeAliases["int64_t"] = "long"
  self~knownTypes["uint64_t"] = 1; self~typeAliases["uint64_t"] = "unsigned long"
  self~knownTypes["ptrdiff_t"] = 1; self~typeAliases["ptrdiff_t"] = "long"
  self~knownTypes["intptr_t"] = 1; self~typeAliases["intptr_t"] = "long"
  self~knownTypes["uintptr_t"] = 1; self~typeAliases["uintptr_t"] = "unsigned long"
  use arg tokens, macros
  if macros = .nil then macros = .directory~new
  pos = 1
  return self
::method share                            /* the names that another parser knows */
  expose knownTypes typeAliases typeNodes concepts
  numeric digits 40
  use strict arg main
  knownTypes = main~knownTypes; typeAliases = main~typeAliases; typeNodes = main~typeNodes; concepts = main~concepts; self~memberTypes = main~memberTypes; self~specials = main~specials; self~classNames = main~classNames; self~shared = 1
  return self
::method peek
  expose tokens pos
  numeric digits 40
  return tokens[pos]
::method next
  expose tokens pos endReads
  numeric digits 40
  if \endReads~datatype("W") then endReads = 0
  t = tokens[pos]
  if pos < tokens~items then pos += 1
  else do
    endReads += 1
    if endReads > 40 then raise syntax 93.900 additional ("C++ parse error line" t["line"]": the file ends too early")
  end
  return t
::method atOp
  expose tokens pos
  numeric digits 40
  use strict arg text
  t = self~peek
  if text = "<", t["text"] = "<>" then do
    t["text"] = "<"
    tokens~insert(.CppDir~of("kind", "op", "text", ">", "line", t["line"]), pos)
    return 1
  end
  if text = "]", t["text"] = "]]" then do
    t["text"] = "]"
    tokens~insert(.CppDir~of("kind", "op", "text", "]", "line", t["line"]), pos)
    return 1
  end
  return t["kind"] = "op" & t["text"] = text
::method atId
  numeric digits 40
  use strict arg text
  t = self~peek
  return t["kind"] = "id" & t["text"] = text
::method closeAngle                        /* the > of a template; of >> only the first */
  numeric digits 40
  use strict arg
  if self~atOp(">>") then do; self~peek["text"] = ">"; self~tokens~insert(.CppDir~of("kind", "op", "text", ">", "line", self~peek["line"]), self~pos); end
  return self~expectOp(">")
::method expectOp
  numeric digits 40
  use strict arg text
  if \self~atOp(text) then self~fail("expected" text "got" self~peek["text"])
  return self~next
::method expectId
  numeric digits 40
  t = self~next
  if t["kind"] \= "id" then self~fail("expected identifier got" t["text"])
  return t["text"]
::method fail
  numeric digits 40
  use strict arg message
  raise syntax 93.900 additional ("C++ parse error line" self~peek["line"]":" message)
::method isTypeStart
  numeric digits 40
  t = self~peek
  if t["kind"] \= "id" then return 0
  if self~tokens[self~pos + 1]["text"] = "::", t["text"] \= "std" then do                      /* a::b::T x */
    ti = self~pos; do while self~tokens[ti + 1]["text"] = "::" & self~tokens[ti + 2]["kind"] = "id"; ti += 2; end
    if self~knownTypes~hasIndex(self~tokens[ti]["text"]) then return 1
  end
  if wordpos(t["text"], "typename decltype const constexpr static int long short char bool double float float80 void string auto unsigned signed size_t vector std map set pair unique_ptr shared_ptr thread mutex stringstream struct enum") > 0 then return 1
  return self~knownTypes~hasIndex(t["text"])
::method typeSuffix
  numeric digits 40
  suffix = ""
  do while self~atOp("*") | self~atOp("&") | self~atOp("&&") | self~atId("const") | self~atOp("[")
    tok = self~next["text"]
    if tok = "[" then do
      self~expectOp("]")
      suffix ||= "[]"
    end
    else if tok \= "const" then suffix ||= tok
  end
  return suffix
::method parseType
  numeric digits 40
  /* returns type name string; consumes qualifiers/pointers/refs/templates */
  type = ""
  do while self~atId("const"); self~next; end
  if self~enableIfAhead then do
    self~typeNeeds~append(self~enableIf)
    return self~enabledType || self~typeSuffix
  end
  if self~atId("decltype") then do
    self~next; self~expectOp("(")
    if self~atId("auto") then do
      self~next; self~expectOp(")")
      if self~peek["kind"] = "id", self~tokens[self~pos + 1]["text"] = "(" then return "decltype(auto)"
      if self~peek["kind"] = "id", self~tokens[self~pos + 1]["text"] = "=", self~tokens[self~pos + 2]["kind"] = "id" | self~tokens[self~pos + 2]["kind"] = "int", self~tokens[self~pos + 3]["text"] = ";" then return "auto"
      self~fail("decltype(auto) - not supported yet")
    end
    self~typeNodes~append(self~parseExpression); self~expectOp(")")
    return "decltype#"self~typeNodes~items || self~typeSuffix
  end
  dependent = 0
  if self~atId("signed"), wordpos(self~tokens[self~pos + 1]["text"], "char int long short const") = 0 then do; self~next; return "int" || self~typeSuffix; end
  do while self~atId("const") | self~atId("static") | self~atId("virtual") | self~atId("inline") | self~atId("constexpr") | self~atId("signed") | self~atId("mutable") | self~atId("typename")
    if self~atId("typename") then dependent = 1
    self~next
  end
  do while self~peek["kind"] = "id" & self~tokens[self~pos + 1]["text"] = "::"                     /* a::b::T: classes are known by their own name */
    if self~atId("std") | self~knownTypes~hasIndex(self~peek["text"]) | self~tokens[self~pos + 2]["kind"] \= "id" then leave
    self~next; self~next
  end
  if self~atId("unsigned") then do
    self~next
    type = "unsigned"
    if self~atId("char") then do
      self~next
      return "unsigned char" || self~typeSuffix
    end
    if self~atId("long") then do
      self~next
      if self~atId("long") then self~next
      return "unsigned long" || self~typeSuffix
    end
    if self~atId("short") then do
      self~next
      return "unsigned short" || self~typeSuffix
    end
    if self~atId("int") then self~next
    return type || self~typeSuffix
  end
  if self~atId("long") then do
    self~next
    if self~atId("long") then self~next
    if self~atId("int") then self~next
    return "long" || self~typeSuffix
  end
  if self~atId("short") then do
    self~next
    if self~atId("int") then self~next
    return "short" || self~typeSuffix
  end
  if self~atOp("(") then do
    saveFn = self~pos
    self~next
    if self~atOp("*") then do
      self~next
      self~expectOp(")")
      innerParams = self~parseParams
      return "functionptr"
    end
    self~pos = saveFn
  end
  if self~atId("enum") then do
    self~next
    self~expectId
    return "int" || self~typeSuffix
  end
  if self~atId("struct") | self~atId("class") then self~next
  if self~atId("std") then do
    self~next
    if self~atOp("::") then self~next
  end
  base = self~expectId
  if type = "long" & base = "long" then base = "long"
  else if type = "unsigned" then base = "unsigned"
  else if type \= "" & base \= "int" then base = type
  type = base
  if self~atOp("::"), self~tokens[self~pos + 1]["kind"] = "id" then do      /* Outer::Inner */
    qualified = base || "::" || self~tokens[self~pos + 1]["text"]
    if self~typeAliases~hasIndex(qualified) then do; self~next; self~next; base = qualified; type = base; end
  end
  if self~typeAliases~hasIndex(base) then type = self~typeAliases[base]
  if self~atOp("::"), self~tokens[self~pos + 1]["kind"] = "id" then do      /* T::value_type */
    inside = self~tokens[self~pos + 1]["text"]
    if wordpos(inside, "value_type size_type key_type mapped_type iterator const_iterator") > 0 then do
      self~next; self~next
      if inside = "size_type" then type = "size_t"
      else if pos("iterator", inside) > 0, \self~inArgument then type = ".iterator"
      else type = type || "::" || inside
    end
    else if dependent, type = base then do; self~next; self~next; type = type || "::" || inside; self~memberTypes[inside] = 1; end      /* typename T::Node */
  end
  if self~atOp("<") then do
    self~next
    if self~atOp(">") | self~atOp(">>") then do                     /* std::greater<> */
      self~closeAngle
      return type || "<>" || self~typeSuffix
    end
    if base = "function" then do
      depth = 1
      inner = ""
      do while depth > 0
        token = self~next
        if token["text"] = "<" then depth += 1
        if token["text"] = ">>" then do                      /* two closings in one token */
          if depth = 1 then do; token["text"] = ">"; self~tokens~insert(.CppDir~of("kind", "op", "text", ">", "line", token["line"]), self~pos - 1); depth = 0; end
          else do; depth -= 2; if depth = 0 then inner ||= ">"; end
        end
        if token["text"] = ">", depth > 0 then depth -= 1
        if depth > 0 then inner ||= token["text"]
      end
      type = type || "<" || inner || ">"
      return type || self~typeSuffix
    end
    inner = self~templateText; if self~atOp("...") then do; self~next; inner ||= "..."; end
    do while self~atOp(",")
      self~next
      inner ||= "," || self~templateText; if self~atOp("...") then do; self~next; inner ||= "..."; end
    end
    self~closeAngle
    type = type || "<" || inner || ">"
    do while self~atOp("::"), self~memberTypes~hasIndex(self~tokens[self~pos + 1]["text"]), self~specials~hasIndex(base) | pos("::", type) > 0; self~next; type ||= "::" || self~next["text"]; end
    if self~atOp("::"), wordpos(self~tokens[self~pos + 1]["text"], "iterator const_iterator reverse_iterator size_type value_type key_type mapped_type difference_type reference pointer iterator_category") > 0 then do
      self~next; inside = self~next["text"]
      if inside = "size_type" then type = "size_t"
      else if wordpos(inside, "value_type key_type mapped_type difference_type reference pointer iterator_category") > 0 then type = type || "::" || inside
      else if self~inArgument, inside \= "reverse_iterator" then type = type || "::" || inside
      else type = ".iterator"
    end
  end
  do while self~atOp("*") | self~atOp("&") | self~atOp("&&") | (self~atId("const") & wordpos(self~tokens[self~pos + 1]["text"], "* & &&") > 0) | self~atOp("[")
    suffix = self~next["text"]
    if suffix = "[" then do
      if self~atOp("]") then do
        self~next
        type ||= "[]"
      end
      else if self~peek["kind"] = "int" | (self~inSpecial & self~tokens[self~pos + 1]["text"] = "]") then do
        dim = self~next["text"]
        self~expectOp("]")
        type ||= "[" || dim || "]"
      end
      else do
        self~pos -= 1
        leave
      end
    end
    else if suffix \= "const" then type ||= suffix
  end
  return type
::method templateText                      /* one argument between < and >: a type, or an expression as text */
  numeric digits 40
  save = self~pos; depth = 0; value = 0; text = ""; round = 0
  do ti = self~pos to self~tokens~items
    t = self~tokens[ti]
    if depth = 0, wordpos(t["text"], ", > >>") > 0, t["kind"] = "op" then leave
    if depth = 1, t["text"] = ">>", t["kind"] = "op" then do
      if \value then leave
      t["text"] = ">"; self~tokens~insert(.CppDir~of("kind", "op", "text", ">", "line", t["line"]), ti)                     /* Dim<A + C>> */
    end
    if t["kind"] = "op", wordpos(t["text"], "( [") > 0 then round += 1
    if t["kind"] = "op", wordpos(t["text"], ") ]") > 0 then round -= 1
    if t["kind"] = "op", wordpos(t["text"], "( [") > 0 | (t["text"] = "<" & round = 0) then depth += 1
    if t["kind"] = "op", wordpos(t["text"], ") ]") > 0 | (t["text"] = ">" & round = 0) then depth -= 1
    if t["kind"] = "op", t["text"] = ">>", round = 0 then depth -= 2
    if t["kind"] = "op", round > 0, wordpos(t["text"], "< > >= <= == != && || !") > 0 then value = 1
    if t["kind"] = "eof" | t["text"] = ";" | t["text"] = "{" then leave
    if t["kind"] = "op", wordpos(t["text"], "+ - / %") > 0 then value = 1
    if t["kind"] = "op", t["text"] = "*", self~tokens[ti + 1]["kind"] = "int" | self~tokens[ti + 1]["kind"] = "id" & self~tokens[ti + 1]["text"] \= "const" then value = 1
    if t["kind"] = "int" & ti = self~pos then value = 1
    if t["kind"] = "char" then do; value = 1; text ||= c2d(t["text"]); iterate; end
    if t["kind"] = "id", t["text"] = "true" | t["text"] = "false" then do; value = 1; text ||= (t["text"] = "true"); iterate; end
    if t["kind"] = "id", t["text"] = "decltype" then leave
    text ||= t["text"]
  end
  if value then do; self~pos = ti; return text; end
  was = self~inArgument; self~inArgument = 1; type = self~parseType; self~inArgument = was
  if self~atOp("("), self~tokens[self~pos + 1]["text"] = "*", self~tokens[self~pos + 2]["text"] = ")", self~tokens[self~pos + 3]["text"] = "(" then do   /* bool (*)(int, int) */
    self~pos = self~matching(self~pos + 3) + 1; return "functionptr"
  end
  return type
::method parseAlias                        /* using X = T;  using a::f;  using namespace a;  typedef T X; */
  numeric digits 40
  use strict arg outer = ""
  if self~next["text"] = "typedef" then do
    targetType = self~parseType
    if self~atOp("(") then do
      self~next
      self~expectOp("*")
      aliasName = self~expectId
      self~expectOp(")")
      innerParams = self~parseParams
      targetType = "functionptr"
      if innerParams~items >= 1 then targetType = "functionptr:" || innerParams[1]["type"]
    end
    else aliasName = self~expectId
    if self~atOp("[") then self~fail("typedef of an array - not supported yet")
  end
  else if self~atId("namespace") then do
    self~next; space = self~expectId
    do while self~atOp("::"); self~next; space ||= "::" || self~expectId; end
    self~expectOp(";")
    return .CppDir~of("node", "usespace", "name", space)
  end
  else do
    aliasName = self~expectId
    if \self~atOp("=") then do
      full = aliasName
      do while self~atOp("::"); self~next; full ||= "::" || self~expectId; end
      if self~atOp("=") | self~atOp("<") | self~atOp("==") then self~fail("this using - not supported yet")
      self~expectOp(";")
      return .CppDir~of("node", "usename", "name", full~substr(full~lastPos(":") + 1), "full", full)
    end
    self~expectOp("=")
    targetType = self~parseType
    if self~atOp("(") then do                                            /* using F = int(*)(int); */
      self~next; self~expectOp("*"); self~expectOp(")")
      innerParams = self~parseParams; targetType = "functionptr"
    end
  end
  self~expectOp(";")
  self~setAlias(aliasName, targetType)
  if outer \= "" then self~typeAliases[outer || "::" || aliasName] = targetType
  return .CppDir~of("node", "empty")
::method plainTypedef                      /* typedef struct N {..} N, *P;  is read as  struct N {..}; typedef N *P; */
  numeric digits 40
  if \self~atId("typedef") then return
  at = self~pos + 1; if wordpos(self~tokens[at]["text"], "struct class union enum") = 0 then return
  tag = ""; open = at + 1; if self~tokens[open]["kind"] = "id" then do; tag = self~tokens[open]["text"]; open += 1; end
  if self~tokens[open]["text"] \= "{" then return
  line = self~peek["line"]; depth = 0
  do close = open to self~tokens~items
    if self~tokens[close]["text"] = "{" then depth += 1
    if self~tokens[close]["text"] = "}" then do; depth -= 1; if depth = 0 then leave; end
  end
  each = .array~new; one = .array~new
  do stop = close + 1 to self~tokens~items
    t = self~tokens[stop]
    if t["text"] = "," | t["text"] = ";" then do; each~append(one); one = .array~new; if t["text"] = ";" then leave; end
    else one~append(t)
  end
  if tag = "" then do one over each; if one~items = 1 then do; tag = one[1]["text"]; leave; end; end
  if tag = "" then self~fail("a typedef of a type without a name - not supported yet")
  after = .array~of(.CppDir~of("kind", "op", "text", ";", "line", line))
  do one over each
    if one~items = 1 then if one[1]["text"] = tag then iterate
    after~append(.CppDir~of("kind", "id", "text", "typedef", "line", line)); after~append(.CppDir~of("kind", "id", "text", tag, "line", line))
    after~appendAll(one); after~append(.CppDir~of("kind", "op", "text", ";", "line", line))
  end
  made = self~tokens~section(1, self~pos - 1); made~append(self~tokens[at]); made~append(.CppDir~of("kind", "id", "text", tag, "line", line))
  made~appendAll(self~tokens~section(open, close - open + 1)); made~appendAll(after); made~appendAll(self~tokens~section(stop + 1))
  self~tokens = made
::method spaceAlias                        /* namespace c = a::b;  from here on c:: is read as a::b:: */
  numeric digits 40
  aliasName = self~expectId; self~expectOp("=")
  parts = .array~of(self~expectId)
  do while self~atOp("::"); self~next; parts~append(self~expectId); end
  self~expectOp(";")
  ti = self~pos
  do while ti <= self~tokens~items
    t = self~tokens[ti]
    if t["kind"] = "id", t["text"] = aliasName, self~tokens[ti + 1]["text"] = "::", self~tokens[ti - 1]["text"] \= "::" then do
      self~tokens[ti] = .CppDir~of("kind", "id", "text", parts[1], "line", t["line"])
      do pi = parts~items to 2 by -1
        self~tokens~insert(.CppDir~of("kind", "id", "text", parts[pi], "line", t["line"]), ti)
        self~tokens~insert(.CppDir~of("kind", "op", "text", "::", "line", t["line"]), ti)
      end
    end
    ti += 1
  end
::method ownNames                         /* two classes that each have a Node inside: each Node gets a name of its own */
  numeric digits 40
  all = self~tokens; places = .array~new; stack = .array~new; owners = .directory~new
  do ti = 1 to all~items - 2                                                  /* where the classes are, and in which class */
    t = all[ti]
    do while stack~items > 0; if places[stack[stack~items]]["close"] > ti then leave; stack~delete(stack~items); end
    if t["kind"] \= "id" then iterate
    if wordpos(t["text"], "class struct union enum") = 0 then iterate
    if ti > 1 then if wordpos(all[ti - 1]["text"], "friend enum < ,") > 0 then iterate
    at = ti + 1; if t["text"] = "enum" then if wordpos(all[at]["text"], "class struct") > 0 then at += 1
    if all[at]["kind"] \= "id" then iterate
    open = 0
    do oi = at + 1 to min(at + 80, all~items); if all[oi]["kind"] \= "op" then iterate; if all[oi]["text"] = "{" then do; open = oi; leave; end; if wordpos(all[oi]["text"], "; ( ) =") > 0 then leave; end
    if open = 0 then iterate
    outer = ""; if stack~items > 0 then outer = places[stack[stack~items]]["name"]
    names = .array~new; do bi = at + 1 to open - 1; if all[bi]["kind"] = "id" then names~append(all[bi]["text"]); end
    if all[at + 1]["text"] \= ":" then names = .array~new                       /* a specialisation P<..> has no bases to look at */
    places~append(.CppDir~of("name", all[at]["text"], "outer", outer, "open", open, "close", self~matching(open), "bases", names))
    if \owners~hasIndex(all[at]["text"]) then owners[all[at]["text"]] = .directory~new
    owners[all[at]["text"]][" "outer] = 1
    stack~append(places~items)
  end
  twice = .directory~new; do name over owners; if owners[name]~items > 1 then twice[name] = 1; end
  if twice~items = 0 then return
  inside = .directory~new                                                      /* class: the names it has inside that are not alone */
  do p over places
    if p["outer"] = "" | \twice~hasIndex(p["name"]) then iterate
    if \inside~hasIndex(p["outer"]) then inside[p["outer"]] = .directory~new
    inside[p["outer"]][p["name"]] = 1; self~memberTypes[p["name"]] = 1; self~memberTypes[p["name"]"__of__"p["outer"]] = 1
  end
  do pi = places~items to 1 by -1                                              /* the inner ones first */
    p = places[pi]; if inside~hasIndex(p["name"]) then self~renameIn(p["open"], p["close"], p["name"], inside[p["name"]])
  end
  do p over places; do base over p["bases"]; if inside~hasIndex(base) then self~renameIn(p["open"], p["close"], base, inside[base]); end; end
  depth = 0; ti = 0
  do while ti < all~items - 3                                                  /* O::Node, O<T>::Node, and what is defined outside of O */
    ti += 1; t = all[ti]
    if t["kind"] \= "id" then iterate
    if \inside~hasIndex(t["text"]) then iterate
    owner = t["text"]; next = ti + 1
    if all[next]["text"] = "<" then do; next = .CppLexer~angleEnd(all, next); if next = 0 then iterate; next += 1; end
    if all[next]["text"] \= "::" then iterate
    if all[next + 1]["kind"] = "id", inside[owner]~hasIndex(all[next + 1]["text"]) then do; all[next + 1]["text"] ||= "__of__"owner; iterate; end
    if self~atTop(ti), all[next + 1]["kind"] = "id" | all[next + 1]["text"] = "~" then do                    /* O<T>::f(..) { .. } */
      do oi = next + 1 to all~items; if all[oi]["kind"] \= "op" then iterate; if all[oi]["text"] = "(" then do; oi = self~matching(oi); iterate; end; if all[oi]["text"] = "{" | all[oi]["text"] = ";" then leave; end
      if oi <= all~items then if all[oi]["text"] = "{" then self~renameIn(next, self~matching(oi), owner, inside[owner])
    end
  end
::method renameIn
  numeric digits 40
  use strict arg from, to_, owner, names
  all = self~tokens
  do ti = from + 1 to min(to_, all~items) - 1
    t = all[ti]; if t["kind"] \= "id" then iterate
    if \names~hasIndex(t["text"]) then iterate
    before = all[ti - 1]["text"]; if before = "." | before = "->" then iterate
    if before = "::" then if all[ti - 2]["text"] \= owner then iterate
    t["text"] ||= "__of__"owner
  end
::method atTop                            /* outside of every class and function */
  numeric digits 40
  use strict arg at
  depth = 0
  do ti = 1 to at - 1
    t = self~tokens[ti]; if t["kind"] \= "op" then iterate
    if t["text"] = "}" then depth -= 1
    if t["text"] = "{" then do; space = 0; if ti > 2 then space = self~tokens[ti - 1]["text"] = "namespace" | self~tokens[ti - 2]["text"] = "namespace"; if \space then depth += 1; end
  end
  return depth <= 0
::method skipAttributes
  numeric digits 40
  do while self~atOp("[[")
    depth = 1
    self~next
    do while depth > 0
      t = self~next
      if t["text"] = "[[" then depth += 1
      if t["text"] = "]]" then depth -= 1
      if t["kind"] = "eof" then leave
    end
  end
  return
::method parseProgram
  numeric digits 40
  decls = .array~new; if \self~shared then do; self~ownNames; self~findLiterals; self~findMemory; self~constInFront; self~findVariables; self~findChrono; end; self~findSpecials
  do while self~peek["kind"] \= "eof"
    self~skipAttributes
    if self~atId("import") | self~atId("export") then do
      do while \self~atOp(";")
        self~next
      end
      self~expectOp(";")
      iterate
    end
    self~plainTypedef; if self~atId("using") | self~atId("typedef") then do; decls~append(self~parseAlias); iterate; end
    decls~append(self~parseDeclaration)
  end
  return decls
::method variableAhead                     /* T a(1); not the function T a(int); */
  numeric digits 40
  if \self~atOp("(") then return 1
  first = self~tokens[self~pos + 1]
  if first["text"] = ")" then return 0
  if first["kind"] \= "id" then return 1
  save = self~pos; self~next; ofType = self~isTypeStart | self~atId("std") & \self~callAhead; self~pos = save
  return \ofType
::method callAhead                         /* std::string("x") is a value */
  numeric digits 40
  do ti = self~pos to self~tokens~items
    if self~tokens[ti]["kind"] = "id" | self~tokens[ti]["text"] = "::" then iterate
    return self~tokens[ti]["text"] = "(" | self~tokens[ti]["text"] = "{"
  end
  return 0
::method parseDeclaration
  numeric digits 40
  if self~atId("constexpr") | self~atId("consteval") | self~atId("constinit") | self~atId("inline") then do
    self~next
    return self~parseDeclaration
  end
  if self~atId("template") then do
    self~next
    if self~specials~items > 0 then do; one = self~specialTemplate; if one \= .nil then return one; end
    if self~atOp("<>") then do
      self~next
      inner = self~parseDeclaration
      inner["templateParams"] = .array~new
      return inner
    end
    defaults = .directory~new
    params = self~parseTemplateParams(defaults); mark = self~aliasLog~items; self~hideAliases(params)
    was = self~genericNow; if self~atId("struct") | self~atId("class") then self~genericNow = 1
    inner = self~parseDeclaration; self~undoAliases(mark); self~genericNow = was
    if inner["node"] = "lasting" then if inner["stmt"]["node"] = "decl" then if self~varTemplates~hasIndex(inner["stmt"]["name"]) then inner = inner["stmt"]
    if inner["node"] = "global" | inner["node"] = "decl", self~varTemplates~hasIndex(inner["name"]~string) then do
      inner["params"] = params; inner["defaults"] = defaults; if \self~varTemplates[inner["name"]]~isA(.String) then self~fail("two variable templates" inner["name"] "- not supported yet")
      if defaults~hasIndex("<values>") then self~fail("a variable template with a pack of values - not supported yet")
      self~varTemplates[inner["name"]] = inner; self~typeNeeds = .array~new; return .CppDir~of("node", "empty")
    end
    inner["templateParams"] = params; inner["templateDefaults"] = defaults
    if defaults~hasIndex("<pack>") then do; inner["templatePack"] = defaults["<pack>"]; defaults~remove("<pack>"); end
    if defaults~hasIndex("<values>") then do
      if inner["node"] \= "function" then self~fail("a pack of values as template parameters here - not supported yet")
      inner["valuePack"] = defaults["<values>"]; defaults~remove("<values>")
    end
    if self~typeNeeds~items > 0 then do
      if \defaults~hasIndex("<needs>") then defaults["<needs>"] = .array~new
      defaults["<needs>"]~appendAll(self~typeNeeds); self~typeNeeds = .array~new
    end
    if defaults~hasIndex("<needs>") then do
      if inner["requires"]~isA(.Array) then inner["requires"]~appendAll(defaults["<needs>"]); else inner["requires"] = defaults["<needs>"]
      defaults~remove("<needs>")
    end
    return inner
  end
  self~plainTypedef; if self~atId("using") | self~atId("typedef") then return self~parseAlias
  if self~atId("static_assert") then do
    do while \self~atOp(";"); self~next; end
    self~next
    return .CppDir~of("node", "empty")
  end
  if self~atId("concept") then do
    self~next; name = self~expectId; self~concepts[name] = 1; self~expectOp("=")
    expr = self~parseExpression; self~expectOp(";")
    return .CppDir~of("node", "concept", "name", name, "expr", expr)
  end
  if self~atId("requires") then do                                      /* template<class T> requires C<T> .. */
    self~next; needs = self~parseConstraint
    inner = self~parseDeclaration
    if inner["requires"]~isA(.Array) then inner["requires"]~append(needs); else inner["requires"] = .array~of(needs)
    return inner
  end
  if self~peek["kind"] = "id", self~tokens[self~pos + 1]["text"] = "(", self~knownTypes~hasIndex(self~peek["text"]) then do     /* Box(T) -> Box<T>; */
    guideAt = self~matching(self~pos + 1)
    if self~tokens[guideAt + 1]["text"] = "->" then do
      plain = 1
      do gi = self~pos + 2 to guideAt - 1
        if self~tokens[gi]["kind"] = "id", self~tokens[gi]["text"]~length > 2, self~tokens[gi]["text"] \= "const" then plain = 0
      end
      name = self~next["text"]; if \plain then do                                /* as a constructor says it, or else refused */
        given = self~parseParams; self~expectOp("->"); target = self~parseType; self~expectOp(";")
        return .CppDir~of("node", "guide", "name", name, "params", given, "target", target)
      end
      do while \self~atOp(";"); self~next; end
      self~next
      return .CppDir~of("node", "empty")
    end
  end
  if self~atId("namespace") then do
    self~next
    name = ""
    if \self~atOp("{") then name = self~expectId
    if self~atOp("=") then do; self~pos -= 1; self~spaceAlias; return .CppDir~of("node", "empty"); end
    outerNames = .array~new
    do while self~atOp("::"); self~next; outerNames~append(name); name = self~expectId; end
    self~expectOp("{")
    body = .array~new
    do while \self~atOp("}")
      body~append(self~parseDeclaration)
    end
    self~expectOp("}")
    do oi = outerNames~items to 1 by -1
      body = .array~of(.CppDir~of("node", "namespace", "name", name, "body", body)); name = outerNames[oi]
    end
    return .CppDir~of("node", "namespace", "name", name, "body", body)
  end
  self~splitType
  if self~atId("class") | self~atId("struct") | self~atId("union") then do
    save = self~pos
    self~next
    if self~peek["kind"] = "id" then do
      self~next
      if self~atOp("{") | self~atOp(":") | self~atOp(";") | self~atOp("<") | self~atId("final") then do
        self~pos = save
        return self~parseClass
      end
    end
    self~pos = save
  end
  if self~atOp("(") then do
    saveFn = self~pos
    self~next
    if self~atOp("*") then do
      self~next
      self~expectOp(")")
      innerParams = self~parseParams
      return "functionptr"
    end
    self~pos = saveFn
  end
  if self~atId("enum") then do
    self~next
    scoped = self~atId("class") | self~atId("struct"); if scoped then self~next
    if self~atOp("{") | self~atOp(":") then name = "int"
    else do; name = self~expectId; self~knownTypes[name] = 1; end
    under = "int"; if self~atOp(":") then do; self~next; under = self~parseType; end
    if self~atOp(";") then do; self~next; return .CppDir~of("node", "empty"); end
    self~expectOp("{")
    values = self~parseEnumerators
    self~expectOp("}")
    if self~peek["kind"] = "id" then do                /* read on as:  Kind kind; */
      self~pos -= 1
      self~tokens[self~pos] = .CppDir~of("kind", "id", "text", name, "line", self~peek["line"])
    end
    else self~expectOp(";")
    return .CppDir~of("node", "enum", "name", name, "values", values, "scoped", scoped, "under", under)
  end
  if self~peek["kind"] = "id", self~knownTypes~hasIndex(self~peek["text"]), self~tokens[self~pos + 1]["text"] = "::" then do
    third = self~tokens[self~pos + 2]["text"]
    if third = self~peek["text"] | third = "~" then do
      outer = self~next["text"]; self~next
      if third = "~" then self~next
      self~next
      return self~parseOutside(outer, third)
    end
  end
  declStart = self~pos; constAhead = self~constAhead
  type = self~parseType
  if self~atOp(";") then do
    self~next
    return .CppDir~of("node", "empty")
  end
  if self~atOp("(") then do
    saveFn = self~pos
    self~next
    if self~atOp("*") then do
      self~next
      name = self~expectId
      self~expectOp(")")
      innerParams = self~parseParams
      init = .nil
      if self~atOp("=") then do
        self~next
        init = self~parseAssign
      end
      self~expectOp(";")
      return .CppDir~of("node", "global", "type", "functionptr", "name", name, "init", init, "arraySize", .nil)
    end
    self~pos = saveFn
  end
  name = self~expectId
  if name = "operator" then name ||= self~next["text"]
  else if self~atOp("<") then do
    specDepth = 0
    do forever
      specToken = self~next["text"]
      if specToken = "<" then specDepth += 1
      if specToken = ">" then do
        specDepth -= 1
        if specDepth = 0 then leave
      end
    end
  end
  if self~atOp("::") then do
    self~next
    memberName = self~expectId
    if memberName = "operator" then do
      memberName ||= self~next["text"]
      if right(memberName, 1) = "[" then do; self~expectOp("]"); memberName ||= "]"; end
      if right(memberName, 1) = "(" then do; self~expectOp(")"); memberName ||= ")"; end
    end
    if self~atOp("(") then do
      mark = self~aliasLog~items; self~openAliases(name)
      params = self~parseParams
      isConstMember = 0
      do while self~atId("const") | self~atId("noexcept"); if self~atId("const") then isConstMember = 1; self~next; end
      outside = .CppDir~of("node", "outside", "class", name, "member", .CppDir~of("node", "method", "type", type, "name", memberName, "params", params, "body", self~parseBlock, "virtual", 0, "const", isConstMember))
      self~undoAliases(mark)
      return outside
    end
    init = .nil
    if self~atOp("=") then do
      self~next
      init = self~parseAssign
    end
    self~expectOp(";")
    return .CppDir~of("node", "staticmember", "class", name, "member", memberName, "type", type, "init", init)
  end
  if name \= "", pos("operator", name) = 0, self~variableAhead then do
    self~pos = declStart
    return .CppDir~of("node", "lasting", "stmt", self~parseSimpleStatement(1))
  end
  if self~atOp("(") then do
    params = self~parseParams; calm = 0
    if self~atId("noexcept") then do; calm = 1 + self~peek~hasIndex("conditional"); self~next; end
    if self~atOp("->") then do; self~next; type = self~parseReturnType; end
    trailing = .nil; if self~atId("requires") then do; self~next; trailing = self~parseConstraint; end
    if self~atOp(";") then do
      self~next
      return .CppDir~of("node", "prototype", "type", type, "name", name, "params", params)
    end
    body = self~parseBlock
    made = .CppDir~of("node", "function", "type", type, "name", name, "params", params, "body", body, "givesConst", constAhead, "noexcept", calm); if trailing \= .nil then made["requires"] = .array~of(trailing)
    return made
  end
  arraySize = .nil
  arraySize2 = .nil
  if self~atOp("[") then do
    self~next
    arraySize = self~parseExpression
    self~expectOp("]")
    if self~atOp("[") then do
      self~next
      arraySize2 = self~parseExpression
      self~expectOp("]")
    end
  end
  init= .nil
  if self~atOp("=") then do
    self~next
    init = self~parseAssign
  end
  if self~atOp(",") then do
    decls = .array~of(.CppDir~of("node", "global", "type", type, "name", name, "init", init, "arraySize", arraySize))
    do while self~atOp(",")
      self~next
      extraType = type
      do while self~atOp("*") | self~atOp("&")
        extraType ||= self~next["text"]
      end
      extraName = self~expectId
      extraInit = .nil
      if self~atOp("=") then do
        self~next
        extraInit = self~parseAssign
      end
      decls~append(.CppDir~of("node", "global", "type", extraType, "name", extraName, "init", extraInit, "arraySize", .nil))
    end
    self~expectOp(";")
    return .CppDir~of("node", "namespace", "name", "", "body", decls)
  end
  self~expectOp(";")
  return .CppDir~of("node", "global", "type", type, "name", name, "init", init, "arraySize", arraySize, "arraySize2", arraySize2)
::method parseOutside                      /* the rest of A::A(..) or A::~A() */
  numeric digits 40
  use strict arg outer, third
  mark = self~aliasLog~items; self~openAliases(outer); decl = self~parseOutsideBody(outer, third); self~undoAliases(mark)
  return decl
::method parseOutsideBody
  numeric digits 40
  use strict arg outer, third
  params = self~parseParams
  if self~atId("noexcept") then self~next
  if self~atOp("="), self~tokens[self~pos + 1]["text"] = "default" then do                          /* W::~W() = default; */
    self~next; self~next; self~expectOp(";"); body = .CppDir~of("node", "block", "stmts", .array~new)
    if third = "~" then return .CppDir~of("node", "outside", "class", outer, "member", .CppDir~of("node", "dtor", "name", outer, "params", params, "body", body))
    return .CppDir~of("node", "outside", "class", outer, "member", .CppDir~of("node", "ctor", "name", outer, "params", params, "body", body, "initList", .array~new, "noexcept", 0, "defaulted", params~items > 0))
  end
  if third = "~" then return .CppDir~of("node", "outside", "class", outer, "member", .CppDir~of("node", "dtor", "name", outer, "params", params, "body", self~parseBlock))
  initList = .array~new
  if self~atOp(":") then do
    self~next
    do while \self~atOp("{")
      fieldName = self~expectId
      do while self~atOp("::"); self~next; fieldName ||= "::" || self~expectId; end
      closing = ")"; if self~atOp("{") then closing = "}"
      self~next
      fieldExpr = .nil
      if \self~atOp(closing) then fieldExpr = self~parseExpression
      self~expectOp(closing)
      initList~append(.CppDir~of("field", fieldName, "expr", fieldExpr, "braces", closing = "}"))
      if self~atOp(",") then self~next
    end
  end
  return .CppDir~of("node", "outside", "class", outer, "member", .CppDir~of("node", "ctor", "name", outer, "params", params, "body", self~parseBlock, "initList", initList, "noexcept", 0, "defaulted", 0))
::method parseClass
  numeric digits 40
  mark = self~aliasLog~items; was = self~genericNow; decl = self~parseClassBody; self~undoAliases(mark); self~genericNow = was
  return decl
::method parseClassBody
  numeric digits 40
  kind = self~next["text"]
  name = self~expectId
  if self~atId("final") then self~next
  if self~atOp("<") then do                          /* a specialisation, F<0> */
    self~next
    name ||= "<"
    depth = 0
    do forever
      tok = self~next
      name ||= tok["text"]
      if tok["text"] = "<" then depth += 1
      if tok["text"] = ">" then do
        if depth = 0 then leave
        depth -= 1
      end
    end
  end
  self~knownTypes[name] = 1; self~classNames[name] = 1
  if self~atOp(";") then do; self~next; return .CppDir~of("node", "empty"); end
  base = ""; bases = .array~new; baseTypes = .array~new; packed = ""; virtualAt = .directory~new
  if self~atOp(":") then do
    self~next
    do until \more
      do while self~atId("public") | self~atId("private") | self~atId("protected") | self~atId("virtual")
        if self~atId("virtual") then virtualAt[bases~items + 1] = 1
        self~next
      end
      baseStart = self~pos
      oneBase = self~expectId
      do while self~atOp("::"); self~next; oneBase ||= "::" || self~expectId; end
      oneType = oneBase
      if self~atOp("<") then do; self~pos = baseStart; oneType = self~parseType; end
      if self~atOp("...") then do; self~next; if bases~items > 0 | self~atOp(",") then self~fail("a pack of base classes beside others - not supported yet"); packed = oneBase; bases = .array~new; baseTypes = .array~new; more = 0; iterate; end
      bases~append(oneBase); baseTypes~append(oneType)
      more = self~atOp(","); if more then self~next
    end
    if bases~items > 0 then base = bases[1]
    do oneBase over baseTypes; self~openAliases(oneBase); end
  end
  self~expectOp("{")
  members = .array~new; memberTemplate = .nil; templateAt = 0; unnamed = .array~new
  depth = 0                                                                    /* its types are known in all of its functions, also above them */
  do ti = self~pos to self~tokens~items - 2
    t = self~tokens[ti]; if t["kind"] = "op" then do; if t["text"] = "{" then depth += 1; if t["text"] = "}" then do; if depth = 0 then leave; depth -= 1; end; iterate; end
    if depth > 0 | t["kind"] \= "id" then iterate
    if wordpos(t["text"], "struct class enum union using") > 0, self~tokens[ti + 1]["kind"] = "id" then do
      named = self~tokens[ti + 1]["text"]; if t["text"] = "enum", named = "class" then named = self~tokens[ti + 2]["text"]
      if t["text"] = "using" then if self~tokens[ti + 2]["text"] \= "=" then iterate
      if wordpos(self~tokens[ti + 2]["text"], "{ : = final ;") > 0 | t["text"] = "enum" then if \self~knownTypes~hasIndex(named) then self~knownTypes[named] = 1
    end
  end
  do while \self~atOp("}")
    if memberTemplate \= .nil, members~items >= templateAt then do
      self~memberIsTemplate(members[templateAt], memberTemplate, memberDefaults); memberTemplate = .nil; self~undoAliases(templateMark)
      if members[templateAt]["node"] = "friend" then members[templateAt]["decl"]["templateParams"] = members[templateAt]["templateParams"]
    end
    if self~atId("template"), self~specials~items > 0 then do                      /* a class template inside a class: made for each list of arguments */
      from = self~pos; self~next; self~inOuter = name; one = self~specialTemplate; self~inOuter = ""
      if one \= .nil then iterate
      self~pos = from
    end
    if self~atId("template") then do
      self~next; memberDefaults = .directory~new; memberTemplate = self~parseTemplateParams(memberDefaults); templateAt = members~items + 1; templateMark = self~aliasLog~items; self~hideAliases(memberTemplate)
      if self~atId("requires") then do; self~next; if \memberDefaults~hasIndex("<needs>") then memberDefaults["<needs>"] = .array~new; memberDefaults["<needs>"]~append(self~parseConstraint); end
    end
    if self~atOp(";") then do; self~next; iterate; end
    if self~atId("mutable") then do                                               /* its names, up to the ; */
      depth = 0
      do ti = self~pos + 1 to self~tokens~items while \(depth = 0 & self~tokens[ti]["text"] = ";")
        t = self~tokens[ti]; if t["kind"] = "op" then do; if wordpos(t["text"], "( [ {") > 0 then depth += 1; if wordpos(t["text"], ") ] }") > 0 then depth -= 1; end
        if depth = 0, t["kind"] = "id", self~tokens[ti + 1]["kind"] = "op", wordpos(self~tokens[ti + 1]["text"], "; , = { [") > 0 then self~mutables[name"/"t["text"]] = 1
      end
    end
    if self~atId("struct") | self~atId("union"), self~tokens[self~pos + 1]["text"] = "{" then do                /* without a name: a hidden type, and a hidden member unless one follows */
      hidden = "unnamed__" || self~typeNodes~items || "_" || self~pos; line = self~peek["line"]; close = self~matching(self~pos + 1)
      if self~tokens[close + 1]["text"] = ";" then do; self~tokens~insert(.CppDir~of("kind", "id", "text", "in"hidden, "line", line), close); unnamed~append("in"hidden); end
      self~tokens~insert(.CppDir~of("kind", "id", "text", hidden, "line", line), close); self~tokens~insert(.CppDir~of("kind", "op", "text", ";", "line", line), close)
      self~tokens~insert(.CppDir~of("kind", "id", "text", hidden, "line", line), self~pos); self~knownTypes[hidden] = 1
    end
    if self~atId("struct") | self~atId("class") | self~atId("union") | self~atId("enum") then do          /* a type inside a type */
      saveNested = self~pos
      nestedKind = self~next["text"]
      if nestedKind = "enum", self~atId("class") | self~atId("struct") then self~next
      if self~peek["kind"] = "id" | (nestedKind = "enum" & (self~atOp("{") | self~atOp(":"))) then do
        if self~peek["kind"] = "id" then nestedName = self~next["text"]; else nestedName = "int"
        if self~atOp(";"), nestedKind \= "enum" then do; self~next; self~knownTypes[nestedName] = 1; self~classNames[nestedName] = 1; self~typeAliases[name || "::" || nestedName] = nestedName; iterate; end
        if self~atOp("{") | self~atOp(":") | self~atId("final") then do
          self~pos = saveNested
          nestedDecl = self~parseDeclaration
          if nestedName \= "int" then self~typeAliases[name || "::" || nestedName] = nestedName
          if pos("__of__", nestedName) > 0 then self~typeAliases[name || "::" || left(nestedName, pos("__of__", nestedName) - 1)] = nestedName
          members~append(.CppDir~of("node", "nested", "decl", nestedDecl, "name", nestedName))
          iterate
        end
      end
      self~pos = saveNested
    end
    if self~atId("public") | self~atId("private") | self~atId("protected") then do
      self~next
      self~expectOp(":")
      iterate
    end
    saidExplicit = self~atId("explicit")
    do while self~atId("explicit") | self~atId("constexpr") & (self~tokens[self~pos + 1]["text"] = name | self~tokens[self~pos + 1]["text"] = "explicit"); self~next; end
    if self~atId(name) then do
      save = self~pos
      self~next
      if \self~atOp("(") then self~pos = save
      else do
      params = self~parseParams
      initList = .array~new
      ctorNoexcept = 0; ctorDefaulted = 0
      if self~atId("noexcept") then do; self~next; ctorNoexcept = 1; end
      ctorNeeds = .nil; if self~atId("requires") then do; self~next; ctorNeeds = .array~of(self~parseConstraint); end
      if self~atOp(":") then do
        self~next
        do while \self~atOp("{")
          fieldName = self~expectId
          do while self~atOp("::")
            self~next
            fieldName ||= "::" || self~expectId
          end
          fieldExpr = .nil; closing = ")"
          if self~atOp("{") then do
            self~next; closing = "}"
            if \self~atOp("}") then fieldExpr = self~parseExpression
            self~expectOp("}")
          end
          else do
            self~expectOp("(")
            if \self~atOp(")") then fieldExpr = self~parseExpression
            self~expectOp(")")
          end
          initList~append(.CppDir~of("field", fieldName, "expr", fieldExpr, "braces", closing = "}"))
          if self~atOp(",") then self~next
        end
      end
      if self~atOp(";") then do                                 /* its body stands outside the class */
        self~next
        members~append(.CppDir~of("node", "declared", "name", name, "params", params, "virtual", 0, "static", 0))
        iterate
      end
      if self~atOp("=") then do
        self~next; ctorHow = self~next["text"]; self~expectOp(";")
        if ctorHow = "delete" then do; members~append(.CppDir~of("node", "deletedctor", "params", params)); iterate; end
        ctorDefaulted = 1
        body = .CppDir~of("node", "block", "stmts", .array~new)
      end
      else body = self~parseBlock
      members~append(.CppDir~of("node", "ctor", "name", name, "params", params, "body", body, "initList", initList, "noexcept", ctorNoexcept, "defaulted", ctorDefaulted)); if ctorNeeds \= .nil then members[members~items]["requires"] = ctorNeeds
      iterate
      end
    end
    if self~atId("virtual") then do
      saveVirtual = self~pos
      self~next
      if \self~atOp("~") then self~pos = saveVirtual
    end
    if self~atOp("~") then do
      virtualEnd = self~tokens[self~pos - 1]["text"] = "virtual"
      self~next
      self~expectId
      params = self~parseParams
      do while self~atId("override") | self~atId("final") | self~atId("noexcept"); self~next; end
      body = .CppDir~of("node", "block", "stmts", .array~new)
      if self~atOp("=") then do
        self~next; self~next
        self~expectOp(";")
      end
      else if self~atOp(";") then do
        self~next
        members~append(.CppDir~of("node", "declared", "name", "~" || name, "params", params, "virtual", 1, "static", 0))
        iterate
      end
      else body = self~parseBlock
      members~append(.CppDir~of("node", "dtor", "name", name, "params", params, "body", body, "virtual", virtualEnd))
      iterate
    end
    if self~atId("using"), self~peek["kind"] = "id" then do                /* using Base::Base;  using Ts::operator()...; */
      ti = self~pos + 1; last = ""
      do while self~tokens[ti]["kind"] = "id" & self~tokens[ti + 1]["text"] = "::"; last = self~tokens[ti]["text"]; ti += 2; end
      if last \= "", self~tokens[ti]["text"] = last | self~tokens[ti]["text"] = "operator" | bases~hasItem(last) then do
        if self~tokens[ti]["text"] = last then members~append(.CppDir~of("node", "inherits", "base", last))
        do while \self~atOp(";"); self~next; end
        self~next; iterate
      end
    end
    self~plainTypedef; if self~atId("using") | self~atId("typedef") then do; self~parseAlias(name); iterate; end
    if self~atId("friend") then do
      self~next
      hasBody = 0
      do ahead = self~pos to self~tokens~items
        if self~tokens[ahead]["kind"] \= "op" then iterate
        if self~tokens[ahead]["text"] = "{" then do; hasBody = 1; leave; end
        if self~tokens[ahead]["text"] = ";" then leave
      end
      if hasBody then do
        members~append(.CppDir~of("node", "friend", "decl", self~parseDeclaration))
        iterate
      end
      from = self~pos; what = ""
      do while \self~atOp(";")
        what ||= " " || self~next["text"]
      end
      self~expectOp(";")
      if pos("operator ==", what) > 0 | pos("operator <=>", what) > 0, right(what, 9) = "= default" then do
        made = .array~of("operator=="); if pos("operator <=>", what) > 0 then made~append("operator<=>")
        do oneName over made
          other = .CppDir~of("type", name || "&", "name", "<other>", "default", .nil, "const", 1, "pointsConst", 0, "sizeName", "")
          members~append(.CppDir~of("node", "method", "type", "auto", "name", oneName, "params", .array~of(other), "virtual", 0, "const", 1, "body", -
            .CppDir~of("node", "block", "stmts", .array~of(.CppDir~of("node", "return", "expr", .CppDir~of("node", "eachmember", "op", oneName, "with", .CppDir~of("node", "name", "name", "<other>")))))))
        end
      end
      iterate
    end
    if self~atId("constexpr") | self~atId("inline"), self~tokens[self~pos + 1]["text"] = "operator" then self~next
    if self~atId("operator") then do                            /* operator bool() const */
      self~next
      convertsTo = self~parseType
      params = self~parseParams
      do while self~atId("const") | self~atId("noexcept"); self~next; end
      body = self~parseBlock
      members~append(.CppDir~of("node", "method", "type", convertsTo, "name", "operator" convertsTo, "params", params, "body", body, "virtual", 0, "explicit", saidExplicit))
      iterate
    end
    isStaticMember = self~atId("static")
    isVirtualMember = self~atId("virtual"); constAhead = self~constAhead
    type = self~parseType
    if self~atOp("(") then do
      saveFn = self~pos
      self~next
      if self~atOp("*") then do
        self~next
        memberName = self~expectId
        memberType = "functionptr"
        if self~atOp("[") then do
          self~next
          self~parseExpression
          self~expectOp("]")
          memberType = "functionptr[]"
        end
        self~expectOp(")")
        innerParams = self~parseParams
        self~expectOp(";")
        members~append(.CppDir~of("node", "field", "type", memberType, "name", memberName, "init", .nil, "static", 0))
        iterate
      end
      self~pos = saveFn
    end
    if self~atId("operator") then do
      self~next
      opToken = self~next
      memberName = "operator" || opToken["text"]
      if opToken["text"] = "[" then do
        self~expectOp("]")
        memberName = "operator[]"
      end
      if opToken["text"] = "(" then do
        self~expectOp(")")
        memberName = "operator()"
      end
    end
    else memberName = self~expectId
    if self~atOp("(") then do
      params = self~parseParams
      isConstMember = 0; refQualified = ""; calm = 0
      do while self~atId("const") | self~atId("override") | self~atId("final") | self~atId("noexcept") | self~atOp("&") | self~atOp("&&")
        if self~atId("noexcept") then calm = 1 + self~peek~hasIndex("conditional")
        if self~atId("const") then isConstMember = 1
        if self~atOp("&") | self~atOp("&&") then refQualified = self~peek["text"]
        self~next
      end
      if self~atOp("->") then do; self~next; type = self~parseReturnType; end
      trailing = .nil; if self~atId("requires") then do; self~next; trailing = self~parseConstraint; end
      if trailing \= .nil, \self~atOp("{") then self~fail("a member with requires, without its body - not supported yet")
      if self~atOp(";") then do
        self~next
        members~append(.CppDir~of("node", "declared", "name", memberName, "params", params, "virtual", isVirtualMember, "static", isStaticMember, "const", isConstMember))
        iterate
      end
      if self~atOp("=") then do
        self~next
        methodHow = self~next["text"]
        self~expectOp(";")
        if methodHow = "default", memberName = "operator==" | memberName = "operator<=>" then do
          made = .array~of(memberName); if memberName = "operator<=>" then made~append("operator==")
          do oneName over made
            members~append(.CppDir~of("node", "method", "type", "auto", "name", oneName, "params", params, "virtual", 0, "const", 1, "body", -
              .CppDir~of("node", "block", "stmts", .array~of(.CppDir~of("node", "return", "expr", .CppDir~of("node", "eachmember", "op", oneName, "with", .CppDir~of("node", "name", "name", params[1]["name"])))))))
          end
          if params[1]["name"] = "" then params[1]["name"] = "<other>"
          do mi = members~items - made~items + 1 to members~items; members[mi]["body"]["stmts"][1]["expr"]["with"]["name"] = params[1]["name"]; end
        end
        if methodHow = 0 then members~append(.CppDir~of("node", "declared", "name", memberName, "params", params, "virtual", 1, "static", 0, "pure", 1))
        iterate
      end
      body = self~parseBlock
      members~append(.CppDir~of("node", "method", "type", type, "name", memberName, "params", params, "body", body, "virtual", isVirtualMember, "static", isStaticMember, "const", isConstMember, "ref", refQualified, "givesConst", constAhead))
      if trailing \= .nil then members[members~items]["requires"] = .array~of(trailing)
      members[members~items]["noexcept"] = calm
    end
    else do
      fieldType = type
      if self~atOp("[") then do
        self~next
        if self~atOp("]") then do                                              /* static constexpr char text[] = ..; */
          if self~tokens[self~pos + 1]["text"] \= "=" then self~fail("an array member without its size - not supported yet")
          keep = self~pos; self~next; self~next; given = self~parseAssign; self~pos = keep; many = 0
          if given["node"] = "initlist" then do; many = given["items"]~items; do item over given["items"]; if item["node"] = "expand" then many = 0; end; end
          if given["node"] = "literal", given["type"] = "string" then many = length(given["value"]) + 1
          if many = 0 then self~fail("an array member without its size - not supported yet")
          arraySize = .CppDir~of("node", "literal", "type", "int", "value", many)
        end
        else arraySize = self~parseExpression
        self~expectOp("]")
        fieldType = type || "[]"
        arraySize2 = .nil
        if self~atOp("[") then do
          self~next
          arraySize2 = self~parseExpression
          self~expectOp("]")
          fieldType ||= "[]"
        end
        init = .nil
        if self~atOp("=") then do; self~next; init = self~parseAssign; end
        else if self~atOp("{") then init = self~parsePrimary
        members~append(.CppDir~of("node", "field", "type", fieldType, "name", memberName, "init", init, "static", isStaticMember, "arraySize", arraySize, "arraySize2", arraySize2))
      end
      else do
        init= .nil
        bits = 0
        if self~atOp(":") then do
          self~next
          bitNode = self~parsePrimary; if datatype(bitNode["value"], "W") then bits = bitNode["value"]
        end
        if self~atOp("=") then do
          self~next
          init = self~parseAssign
        end
        else if self~atOp("{") then do
          init = self~parsePrimary
          init["braced"] = 1
        end
        members~append(.CppDir~of("node", "field", "type", fieldType, "name", memberName, "init", init, "static", isStaticMember, "bits", bits))
      end
      do while self~atOp(",")
        self~next
        extraType = type; do while pos(right(extraType, 1), "*&") > 0; extraType = left(extraType, length(extraType) - 1); end                          /* int *p, q[2], n = 3; A &a, &b; */
        do while self~atOp("*") | self~atOp("&"); extraType ||= self~next["text"]; end
        extraName = self~expectId
        extraInit = .nil; extraBits = 0
        if self~atOp("[") then do
          self~next; extraSize = self~parseExpression; self~expectOp("]")
          if self~atOp("[") then self~fail("a second dimension in a list of members - not supported yet")
          members~append(.CppDir~of("node", "field", "type", extraType || "[]", "name", extraName, "init", .nil, "static", isStaticMember, "arraySize", extraSize, "arraySize2", .nil))
          iterate
        end
        if self~atOp(":") then do; self~next; bitNode = self~parsePrimary; if datatype(bitNode["value"], "W") then extraBits = bitNode["value"]; end
        if self~atOp("=") then do; self~next; extraInit = self~parseAssign; end
        else if self~atOp("{") then do; extraInit = self~parsePrimary; extraInit["braced"] = 1; end
        members~append(.CppDir~of("node", "field", "type", extraType, "name", extraName, "init", extraInit, "static", isStaticMember, "bits", extraBits))
      end
      self~expectOp(";")
    end
  end
  self~expectOp("}")
  if \self~atOp(";") then self~fail("variables declared with their class - not supported yet, got" self~peek["text"])
  self~expectOp(";")
  if memberTemplate \= .nil, members~items >= templateAt then self~memberIsTemplate(members[templateAt], memberTemplate, memberDefaults)
  return .CppDir~of("node", "class", "kind", kind, "name", name, "members", members, "base", base, "bases", bases, "baseTypes", baseTypes, "packed", packed, "virtualAt", virtualAt)
::method memberIsTemplate                  /* with its constraints */
  numeric digits 40
  use strict arg m, params, defaults
  m["templateParams"] = params; m["templateDefaults"] = defaults
  if defaults~hasIndex("<pack>") then do; m["templatePack"] = defaults["<pack>"]; defaults~remove("<pack>"); end
  if defaults~hasIndex("<values>") then do; m["valuePack"] = defaults["<values>"]; defaults~remove("<values>"); end
  if defaults~hasIndex("<needs>") then do
    if m["requires"]~isA(.Array) then m["requires"]~appendAll(defaults["<needs>"]); else m["requires"] = defaults["<needs>"]
    defaults~remove("<needs>")
  end
::method memberArguments                   /* the texts between < and > where a call follows, or .nil */
  numeric digits 40
  depth = 0; texts = .array~new; piece = ""
  do ti = self~pos to self~tokens~items
    text = self~tokens[ti]["text"]; kind = self~tokens[ti]["kind"]
    if text = "<" then do; depth += 1; if depth = 1 then iterate; end
    else if text = ">" then do; depth -= 1; if depth = 0 then leave; end
    else if text = "," & depth = 1 then do; texts~append(piece); piece = ""; iterate; end
    else if kind \= "id", kind \= "int", wordpos(text, ":: , * &") = 0 then return .nil
    piece ||= text
  end
  if depth \= 0 | self~tokens[ti + 1]["text"] \= "(" then return .nil
  texts~append(piece); self~pos = ti + 1
  return texts
::method parseReturnType                   /* after ->; what decltype says is what the body returns */
  numeric digits 40
  if \self~atId("decltype") then return self~parseType
  self~next; depth = 0
  do until depth = 0
    if self~atOp("(") then depth += 1
    if self~atOp(")") then depth -= 1
    self~next
  end
  do while self~atOp("&") | self~atOp("&&"); self~fail("a reference to decltype - not supported yet"); end
  return "auto"
::method findLiterals                      /* operator"" _km and 12_km */
  numeric digits 40
  use strict arg
  all = self~tokens; found = 0
  ti = 2
  do while ti < all~items - 2                                                  /* noexcept(..) after a function's head */
    if all[ti]["text"] = "noexcept", all[ti + 1]["text"] = "(", wordpos(all[ti - 1]["text"], ") const & &&") > 0 then do
      close = self~matching(ti + 1); from = ti + 1; if all[ti + 2]["text"] = "false" then from = ti
      if from > ti, all[ti + 2]["text"] \= "true" then all[ti]["conditional"] = 1
      do close - from + 1; all~delete(from); end
    end
    ti += 1
  end
  do ti = 1 to all~items - 3
    if all[ti]["kind"] = "id", all[ti]["text"] = "operator", all[ti + 1]["kind"] = "string", all[ti + 1]["text"] == "", all[ti + 2]["kind"] = "id" then found = 1
  end
  do ti = 2 to all~items; if all[ti]["kind"] = "id", wordpos(all[ti]["text"], "s sv") > 0, all[ti - 1]["kind"] = "string" then found = 1; end
  if \found then return
  out = .array~new; ti = 1; long = .directory~new
  do ti = 1 to all~items - 5                                                   /* operator""_km(long double) */
    if all[ti]["text"] \= "operator" | all[ti + 1]["kind"] \= "string" | all[ti + 3]["text"] \= "(" | all[ti + 4]["text"] \= "float80" then iterate
    long[all[ti + 2]["text"]] = 1
  end
  ti = 1
  do while ti <= all~items
    t = all[ti]
    if ti < all~items - 2 then do
      a = all[ti + 1]; b = all[ti + 2]
      if t["kind"] = "id", t["text"] = "operator", a["kind"] = "string", a["text"] == "", b["kind"] = "id" then do; out~append(.CppDir~of("kind", "id", "text", "__literal" || b["text"], "line", t["line"])); ti += 3; iterate; end
      if t["kind"] = "string", a["kind"] = "id", wordpos(a["text"], "s sv") > 0 then do
        what = word("string string_view", wordpos(a["text"], "s sv")); out~append(.CppDir~of("kind", "id", "text", "std", "line", t["line"])); out~append(.CppDir~of("kind", "op", "text", "::", "line", t["line"])); out~append(.CppDir~of("kind", "id", "text", what, "line", t["line"]))
        out~append(.CppDir~of("kind", "op", "text", "(", "line", t["line"])); out~append(t); out~append(.CppDir~of("kind", "op", "text", ")", "line", t["line"])); ti += 2; iterate
      end
      if wordpos(t["kind"], "int double float float80 char string") > 0, a["kind"] = "id", left(a["text"], 1) = "_" then do
        if t["kind"] = "double", long~hasIndex(a["text"]) then do; t["litType"] = "float80"; t["text"] = cppNearest(t["said"], 64); end
        out~append(.CppDir~of("kind", "id", "text", "__literal" || a["text"], "line", t["line"])); out~append(.CppDir~of("kind", "op", "text", "(", "line", t["line"])); out~append(t)
        if t["kind"] = "string" then do; out~append(.CppDir~of("kind", "op", "text", ",", "line", t["line"])); out~append(.CppDir~of("kind", "int", "text", length(t["text"]), "line", t["line"], "litType", "unsigned long")); end
        out~append(.CppDir~of("kind", "op", "text", ")", "line", t["line"])); ti += 2; iterate
      end
    end
    out~append(t); ti += 1
  end
  self~tokens = out
::method findMemory                        /* ::operator new(n), ::operator delete(p) and alignas(..) */
  numeric digits 40
  use strict arg
  all = self~tokens; found = 0
  do t over all; if t["kind"] = "id" then if t["text"] = "alignas" | t["text"] = "operator" then do; found = 1; leave; end; end
  if \found then return
  out = .array~new; ti = 1
  do while ti <= all~items
    t = all[ti]
    if t["kind"] = "id", t["text"] = "alignas", all[ti + 1]["text"] = "(" then do
      ti = self~matching(ti + 1) + 1; close = ti
      do while close < all~items, wordpos(all[close]["text"], "[ ; { = (") = 0; close += 1; end
      if all[close - 1]["kind"] = "id" then self~alignedNames[all[close - 1]["text"]] = 1
      iterate
    end
    if t["kind"] = "id", t["text"] = "operator", all[ti + 1]["text"] = "new" | all[ti + 1]["text"] = "delete", all[ti + 2]["text"] = "(", ti > 1 then do
      before = all[ti - 1]["text"]; global = before = "::"; if global, ti > 2 then before = all[ti - 2]["text"]
      if global & all[max(1, ti - 2)]["kind"] \= "id" | wordpos(before, "( = , return ; { } ? : )") > 0 then do
        if global then out~delete(out~items)
        out~append(.CppDir~of("kind", "id", "text", "operator_"all[ti + 1]["text"], "line", t["line"])); ti += 2; iterate
      end
    end
    out~append(t); ti += 1
  end
  self~tokens = out
::method constInFront                      /* char const* is const char* */
  numeric digits 40
  use strict arg
  all = self~tokens; ti = 2
  words = "unsigned signed long short int char"
  do while ti < all~items
    if all[ti]["text"] = "namespace", all[ti - 1]["text"] = "inline", all[ti + 1]["kind"] = "id", all[ti]["kind"] = "id" then do; all~delete(ti + 1); all~delete(ti - 1); iterate; end      /* what is in it is also around it */
    if all[ti]["kind"] = "id", all[ti]["text"] = "struct" | all[ti]["text"] = "class", ti + 5 < all~items, all[ti + 2]["text"] = "::", all[ti + 1]["kind"] = "id", all[ti + 3]["kind"] = "id" then ,
      if wordpos(all[ti + 4]["text"], "{ : final") > 0 then do; self~typeAliases["?"all[ti + 3]["text"]] = all[ti + 1]["text"]; all~delete(ti + 1); all~delete(ti + 1); ti += 1; iterate; end
    if all[ti]["kind"] \= "id" | all[ti]["text"] \= "const" then do; ti += 1; iterate; end
    from = ti - 1; before = all[from]
    if before["kind"] = "op", wordpos(before["text"], "> >>") > 0 then do                       /* vector<int> const& */
      depth = 0
      do while from > 1
        t = all[from]["text"]; if all[from]["kind"] = "op" then do; if t = ">" then depth += 1; if t = ">>" then depth += 2; if t = "<" then depth -= 1; end
        if depth <= 0 then leave; from -= 1
      end
      from -= 1; if from < 1 then do; ti += 1; iterate; end
      if all[from]["kind"] \= "id" | all[from]["text"] = "template" then do; ti += 1; iterate; end
    end
    else if before["kind"] \= "id" | wordpos(before["text"], "static constexpr inline mutable extern volatile typename using return new const operator virtual friend thread_local constinit consteval explicit public private protected else case class struct") > 0 then do; ti += 1; iterate; end
    do while from > 2, all[from - 1]["text"] = "::", all[from - 2]["kind"] = "id"; from -= 2; end
    do while from > 1, wordpos(all[from]["text"], words) > 0, wordpos(all[from - 1]["text"], words) > 0; from -= 1; end
    t = all[ti]; all~delete(ti); all~insert(t, from - 1); if from = 1 then nop
    ti += 1
  end
::method findVariables                     /* template <class T> constexpr T pi = ..; */
  numeric digits 40
  use strict arg
  all = self~tokens; ti = 1
  do while ti < all~items - 4
    if all[ti]["kind"] \= "id" | all[ti]["text"] \= "template" | all[ti + 1]["text"] \= "<" then do; ti += 1; iterate; end
    at = self~closing(ti + 1) + 1
    do tj = at to all~items
      t = all[tj]; if t["kind"] \= "op" then do; if wordpos(t["text"], "struct class using concept operator requires union enum") > 0 then leave; iterate; end
      if t["text"] = "<" then do; tj = self~closing(tj); iterate; end
      if t["text"] = "=", all[tj - 1]["kind"] = "id" then self~varTemplates[all[tj - 1]["text"]] = .nil~string
      if wordpos(t["text"], "= ; ( ) { } ,") > 0 then leave
    end
    ti = at
  end
::method findChrono                        /* std::chrono::milliseconds is duration<long,1,1000>, 250ms is one of these */
  numeric digits 40
  use strict arg
  all = self~tokens; used = 0; do t over all; if t["kind"] = "id", t["text"] = "chrono" | t["text"] = "chrono_literals" then do; used = 1; leave; end; end
  if \used then return
  spaces = .directory~new; open = .directory~new; whole = 0; out = .array~new; ti = 1
  units = "nanoseconds 1 1000000000 microseconds 1 1000000 milliseconds 1 1000 seconds 1 1 minutes 60 1 hours 3600 1 days 86400 1 weeks 604800 1"
  marks = "ns 1 1000000000 us 1 1000000 ms 1 1000 s 1 1 min 60 1 h 3600 1"
  do while ti <= all~items
    t = all[ti]; line = t["line"]; at = ti; inside = 0
    if ti + 3 < all~items, t["text"] = "namespace", all[ti + 2]["text"] = "=" then do                /* namespace c = std::chrono; */
      upto = ti + 3; path = ""; do while all[upto]["text"] \= ";"; path ||= all[upto]["text"]; upto += 1; end
      if path = "std::chrono" | path = "chrono" then do; spaces[all[ti + 1]["text"]] = 1; ti = upto + 1; iterate; end
    end
    if ti + 3 < all~items, t["text"] = "using" then do
      upto = ti + 1; path = ""; do while wordpos(all[upto]["text"], "; =") = 0; path ||= all[upto]["text"]; upto += 1; end
      if all[upto]["text"] = ";" then do
        if left(path, 9) = "namespace", pos("chrono", path) > 0 | pos("literals", path) > 0 then do; if right(path, 6) = "chrono" then whole = 1; ti = upto + 1; iterate; end
        parse var path . "chrono::" one; if one \= "", pos("::", one) = 0 then do; open[one] = 1; ti = upto + 1; iterate; end
      end
    end
    if wordpos(t["kind"], "int double float float80") > 0, ti < all~items then if all[ti + 1]["kind"] = "id", wordpos(all[ti + 1]["text"], marks) > 0 then do
      m = wordpos(all[ti + 1]["text"], marks); rep = "long"; if t["kind"] \= "int" then rep = "double"
      self~typeToken(out, "duration<"rep","word(marks, m + 1)","word(marks, m + 2)">", line)
      out~append(.CppDir~of("kind", "op", "text", "(", "line", line)); out~append(t); out~append(.CppDir~of("kind", "op", "text", ")", "line", line)); ti += 2; iterate
    end
    if t["kind"] = "id" then do
      if t["text"] = "std", at + 3 < all~items, all[at + 1]["text"] = "::" then if all[at + 2]["text"] = "chrono" then at += 2
      if all[at]["text"] = "chrono" | spaces~hasIndex(all[at]["text"]) then if at < all~items then if all[at + 1]["text"] = "::" then do; at += 2; inside = 1; end
      if at = ti then if whole | open~hasIndex(t["text"]) then do; inside = 1; if ti > 1 then if wordpos(all[ti - 1]["text"], ". -> ::") > 0 then inside = 0; end
    end
    if \inside then do; out~append(t); ti += 1; iterate; end
    word = all[at]["text"]
    select
      when wordpos(word, units) > 0 then do; m = wordpos(word, units); self~typeToken(out, "duration<long,"word(units, m + 1)","word(units, m + 2)">", line); ti = at + 1; end
      when word = "duration", all[at + 1]["text"] = "<" then do
        close = self~closing(at + 1); rep = ""; ratio = ""; second = 0
        do tj = at + 2 to close - 1; x = all[tj]["text"]; if x = "," & \second then do; second = 1; iterate; end; if second then ratio ||= x; else rep ||= x" "; end
        rep = strip(changestr("std :: ", rep, "")); if wordpos(rep, "long int") > 0 | rep = "long long" | rep = "int64_t" then rep = "long"; if rep = "float" then self~fail("a duration of float - not supported yet")
        if rep \= "long" & rep \= "double" then self~fail("a duration of" rep "- not supported yet")
        ratio = changestr("std::", ratio, ""); n = "1,1"
        select
          when ratio = "" then nop
          when wordpos(ratio, "milli micro nano centi deci kilo") > 0 then n = word("1,1000 1,1000000 1,1000000000 1,100 1,10 1000,1", wordpos(ratio, "milli micro nano centi deci kilo"))
          when left(ratio, 6) = "ratio<" then do; n = substr(ratio, 7, length(ratio) - 7); if pos(",", n) = 0 then n ||= ",1"; end
          when right(ratio, 8) = "::period" & left(ratio, 9) = "duration<" then do; parse var ratio "duration<" . "," n ">"; end
          otherwise self~fail("a duration of" ratio "- not supported yet")
        end
        if verify(n, "0123456789,") > 0 then self~fail("a duration of" ratio "- not supported yet")
        self~typeToken(out, "duration<"rep","n">", line); ti = close + 1
      end
      when wordpos(word, "steady_clock system_clock high_resolution_clock") > 0 then do
        ti = at + 1
        if all[ti]["text"] = "::", all[ti + 1]["text"] = "time_point" then do; self~typeToken(out, "time_point<steady>", line); ti += 2; end
        else if all[ti]["text"] = "::", all[ti + 1]["text"] = "duration" then do; self~typeToken(out, "duration<long,1,1000000000>", line); ti += 2; end
        else self~typeToken(out, "steady_clock", line)
      end
      when word = "time_point", all[at + 1]["text"] = "<" then do; self~typeToken(out, "time_point<steady>", line); ti = self~closing(at + 1) + 1; end
      when wordpos(word, "duration_cast time_point_cast") > 0 then do; out~append(.CppDir~of("kind", "id", "text", word, "line", line)); ti = at + 1; end
      when wordpos(word, "floor ceil round") > 0, all[at + 1]["text"] = "<" then do; out~append(.CppDir~of("kind", "id", "text", "duration_"word, "line", line)); ti = at + 1; end
      when at = ti then do; out~append(t); ti += 1; end
      otherwise self~fail("std::chrono::" || word "- not supported yet")
    end
  end
  self~tokens = out
::method typeToken private
  numeric digits 40
  use strict arg out, text, line
  self~knownTypes[text] = 1; out~append(.CppDir~of("kind", "id", "text", text, "line", line))
::method findSpecials                      /* the class templates that are made instance by instance, from their tokens */
  numeric digits 40
  use strict arg
  if self~shared then return
  do ti = 1 to self~tokens~items - 5
    if self~tokens[ti]["text"] = "template", self~tokens[ti]["kind"] = "id" then nop; else iterate
    at = ti + 1; if self~tokens[at]["text"] = "<>" then at += 1; else at = self~closing(at) + 1
    if at + 4 > self~tokens~items then leave
    if wordpos(self~tokens[at]["text"], "struct class") = 0 then iterate
    if self~tokens[at + 1]["text"] = "std", self~tokens[at + 2]["text"] = "::" then do; self~tokens~delete(at + 1); self~tokens~delete(at + 1); end
    if self~tokens[at + 1]["text"] = "hash", self~tokens[at + 2]["text"] = "<", \self~knownTypes~hasIndex("hash") then do
      self~knownTypes["hash"] = 1; more = .CppLexer~tokenize("template<class T> struct hash{ size_t operator()(const T& k)const{ return __stdhash<T>(k); } };")
      do while more[more~items]["kind"] = "eof"; more~delete(more~items); end
      tj = 3
      do while tj <= self~tokens~items
        if self~tokens[tj]["text"] = "hash", self~tokens[tj - 1]["text"] = "::", self~tokens[tj - 2]["text"] = "std" then do; self~tokens~delete(tj - 2); self~tokens~delete(tj - 2); end
        tj += 1
      end
      more~appendAll(self~tokens); self~tokens = more; leave
    end
  end
  all = self~tokens; heads = .array~new; names = .directory~new; more = 0
  do ti = 1 to all~items - 4
    if all[ti]["kind"] \= "id" | all[ti]["text"] \= "template" then iterate
    if ti > 1 then if all[ti - 1]["text"] = "<" | all[ti - 1]["text"] = "," then iterate            /* template <template <class> class P> */
    at = ti + 1; if all[at]["text"] = "<>" then at += 1; else at = self~closing(at) + 1
    if at > all~items - 3 then leave
    if all[at]["text"] = "requires" then do while at < all~items - 3, wordpos(all[at]["text"], "struct class {  ;") = 0; at += 1; end
    if wordpos(all[at]["text"], "struct class") = 0 | all[at + 1]["kind"] \= "id" then iterate
    name = all[at + 1]["text"]; special = all[at + 2]["text"] = "<" | all[at + 2]["text"] = "<>"
    open = at + 2; do while open < all~items, wordpos(all[open]["text"], "{ ;") = 0; open += 1; end
    heads~append(.CppDir~of("name", name, "from", at + 2, "open", open))
    if special then names[name] = 1
    else if \self~usedBare(name, at + 1) then names[name] = 1                  /* each class template is made for each list of arguments; one whose arguments are left out is not */
  end
  if heads~items = 0 then return
  do ti = 2 to all~items - 2                                                    /* P<..>::type of a template without specialisations */
    if all[ti]["text"] \= "::" | all[ti - 1]["text"] \= ">" | all[ti + 1]["kind"] \= "id" then iterate
    want = all[ti + 1]["text"]; if wordpos(want, "iterator const_iterator reverse_iterator size_type value_type key_type mapped_type") > 0 then iterate
    back = ti - 1; depth = 0
    do while back > 1; if all[back]["text"] = ">" then depth += 1; if all[back]["text"] = ">>" then depth += 2; if all[back]["text"] = "<" then depth -= 1; if depth <= 0 then leave; back -= 1; end
    if back < 2 then iterate
    do head over heads; if head["name"] = all[back - 1]["text"], self~namesType(head["open"], want) then names[head["name"]] = 1; end
  end
  if names~items = 0 then return
  do until \more                                                              /* and those that are derived from such a one */
    more = 0
    do head over heads
      if names~hasIndex(head["name"]) then iterate
      do ti = head["from"] to head["open"] - 1; if names~hasIndex(all[ti]["text"]) then do; names[head["name"]] = 1; more = 1; leave; end; end
    end
  end
  do head over heads
    if \names~hasIndex(head["name"]) then iterate
    do ti = head["open"] to self~matching(head["open"])
      if all[head["open"]]["text"] \= "{" then leave
      if all[ti]["text"] = "using", all[ti + 2]["text"] = "=" then self~memberTypes[all[ti + 1]["text"]] = 1
      if all[ti]["text"] = "typedef" then do; upto = ti; do while all[upto]["text"] \= ";"; upto += 1; end; self~memberTypes[all[upto - 1]["text"]] = 1; end
    end
  end
  do name over names; self~specials[name] = .array~new; self~knownTypes[name] = 1; end
::method usedBare private                  /* Box b(3): the arguments are to be found from the constructor */
  numeric digits 40
  use strict arg name, declared
  all = self~tokens; open = declared + 1; do while open < all~items, wordpos(all[open]["text"], "{ ;") = 0; open += 1; end
  close = open; if all[open]["text"] = "{" then close = self~matching(open)
  do ti = 1 to all~items - 1
    if ti = declared then do; ti = close; iterate; end
    if all[ti]["kind"] \= "id" then iterate
    if all[ti]["text"] \== name then iterate
    if ti > 1 then if wordpos(all[ti - 1]["text"], "struct class friend ~ :: . ->") > 0 then iterate
    if wordpos(all[ti + 1]["text"], "< ::") > 0 then iterate
    if ti > 1 then if wordpos(all[ti - 1]["text"], "< ,") > 0 & wordpos(all[ti + 1]["text"], "> >> ,") > 0 then iterate      /* Cache<int, Fifo>: the template itself */
    return 1
  end
  return 0
::method namesType private                 /* using NAME = .. in the class that opens here */
  numeric digits 40
  use strict arg open, name
  if self~tokens[open]["text"] \= "{" then return 0
  do ti = open to self~matching(open)
    if self~tokens[ti]["text"] = "using", self~tokens[ti + 1]["text"] = name, self~tokens[ti + 2]["text"] = "=" then return 1
    if self~tokens[ti]["text"] = "typedef" then do; upto = ti; do while self~tokens[upto]["text"] \= ";"; upto += 1; end; if self~tokens[upto - 1]["text"] = name then return 1; end
  end
  return 0
::method closing                           /* where the < here is closed */
  numeric digits 40
  use strict arg from
  depth = 0; round = 0
  do ti = from to self~tokens~items
    t = self~tokens[ti]; if t["kind"] \= "op" then iterate
    select
      when wordpos(t["text"], "( [ {") > 0 then round += 1
      when wordpos(t["text"], ") ] }") > 0 then round -= 1
      when round > 0 then nop
      when t["text"] = "<" then depth += 1
      when t["text"] = ">" then depth -= 1
      when t["text"] = ">>" then do
        depth -= 2
        if depth < 0 then do; t["text"] = ">"; self~tokens~insert(.CppDir~of("kind", "op", "text", ">", "line", t["line"]), ti); depth = 0; end
      end
      otherwise nop
    end
    if depth = 0 then return ti
  end
  return self~tokens~items
::method specialTemplate                   /* one declaration of such a template, kept as it is written; .nil when it is another */
  numeric digits 40
  use strict arg
  start = self~pos; at = start
  if self~tokens[at]["text"] = "<>" then at += 1; else at = self~closing(at) + 1
  plain = at; if self~tokens[at]["text"] = "requires" then do while wordpos(self~tokens[plain]["text"], "struct class { ;") = 0, plain < self~tokens~items; plain += 1; end
  if wordpos(self~tokens[plain]["text"], "{ ;") > 0 then plain = at                                 /* requires .. of a function */
  do while wordpos(self~tokens[plain]["text"], "struct class { ; (") = 0, plain < self~tokens~items; plain += 1; end
  isClass = wordpos(self~tokens[plain]["text"], "struct class") > 0; name = ""
  if isClass then name = self~tokens[plain + 1]["text"]
  else do ti = at to plain                                                     /* template<class T> int P<T>::f() */
    if self~specials~hasIndex(self~tokens[ti]["text"]), self~tokens[ti + 1]["text"] = "<" then if self~tokens[self~closing(ti + 1) + 1]["text"] = "::" then do; name = self~tokens[ti]["text"]; plain = ti; leave; end
  end
  if \self~specials~hasIndex(name) then return .nil
  if self~inOuter \= "" then do                                                 /* inside a class */
    if pos("<", self~inOuter) > 0 | self~genericNow then self~fail("the class template" name "inside a class template - not supported yet")
    self~typeAliases[self~inOuter || "::" || name] = name; self~typeAliases["?"name] = self~inOuter
  end
  defaults = .directory~new; params = .array~new; needs = .array~new; self~inSpecial = 1; had = self~tokens~items
  if self~tokens[start]["text"] = "<>" then self~next; else params = self~parseTemplateParams(defaults)
  do while isClass, self~atId("requires"); self~next; needs~append(self~parseConstraint); end
  if defaults~hasIndex("<needs>") then do; needs~appendAll(defaults["<needs>"]); defaults~remove("<needs>"); end
  info = .CppDir~of("params", params, "defaults", defaults, "needs", needs, "pack", "", "parts", .nil, "isClass", isClass, "line", self~peek["line"])
  if defaults~hasIndex("<pack>") then do; info["pack"] = defaults["<pack>"]; defaults~remove("<pack>"); end
  plain += self~tokens~items - had                                             /* a >> that became two */
  before = .array~new; if \isClass then before = self~tokens~section(self~pos, plain - self~pos)
  if isClass then info["kind"] = self~tokens[plain]["text"]
  if isClass then self~pos = plain + 2; else self~pos = plain + 1
  if self~atOp("<") | self~atOp("<>") then info["parts"] = self~patternParts
  self~inSpecial = 0; from = self~pos; upto = from; do while wordpos(self~tokens[upto]["text"], "{ ;") = 0; upto += 1; end
  if self~tokens[upto]["text"] = "{" then upto = self~matching(upto)
  if isClass, self~tokens[upto]["text"] = "}" then do while self~tokens[upto]["text"] \= ";"; upto += 1; end
  info["before"] = before; info["body"] = self~tokens~section(from, upto - from + 1); info["empty"] = isClass & self~tokens[from]["text"] = ";"
  self~pos = upto + 1; self~specials[name]~append(info)
  return .CppDir~of("node", "empty")
::method patternParts                      /* <T*, 3, enable_if_t<..>, void_t<..>> */
  numeric digits 40
  parts = .array~new
  if self~atOp("<") then self~next
  do while \self~atOp(">"), \self~atOp(">>")
    ti = self~pos; if self~tokens[ti]["text"] = "std" then ti += 2
    constant = 0; do tj = self~pos to self~tokens~items while wordpos(self~tokens[tj]["text"], ", > <") = 0; if self~tokens[tj]["text"] = "const" then constant = 1; if self~tokens[tj]["text"] = "(" then self~fail("a specialisation for a type of function - not supported yet"); end
    if constant, self~tokens[self~pos + 1]["text"] \= "char" then self~fail("a specialisation for a const type - not supported yet")
    select
      when self~enableIfAhead then do
        needs = self~enableIf; parts~append(.CppDir~of("what", "if", "needs", needs, "type", self~enabledType))
      end
      when self~tokens[ti]["text"] = "void_t" then do
        self~pos = ti + 1; self~expectOp("<"); checks = .array~new
        do while \self~atOp(">"), \self~atOp(">>")
          if self~atId("decltype") then do; self~next; self~expectOp("("); checks~append(.CppDir~of("expr", self~parseExpression)); self~expectOp(")"); do while self~atOp("&") | self~atOp("*"); self~next; end; end
          else checks~append(.CppDir~of("type", self~memberTypeText))
          if self~atOp(",") then self~next
        end
        self~closeAngle
        parts~append(.CppDir~of("what", "valid", "checks", checks, "type", "void"))
      end
      otherwise do
        text = self~templateText; pack = self~atOp("..."); if pack then self~next
        parts~append(.CppDir~of("what", "type", "type", text, "pack", pack))
      end
    end
    if self~atOp(",") then self~next
  end
  self~closeAngle
  return parts
::method memberTypeText                    /* typename T::value_type, as it stands */
  numeric digits 40
  text = ""; depth = 0
  if self~atId("typename") then self~next
  do while depth > 0 | wordpos(self~peek["text"], ", > >>") = 0
    t = self~next; if t["text"] = "<" then depth += 1; if t["text"] = ">" then depth -= 1; if t["text"] = ">>" then depth -= 2
    text ||= t["text"]
  end
  return changestr("std::", text, "")
::method parseNew                          /* after new: the type and its values */
  numeric digits 40
  newType = self~parseType
  newArgs = .array~new
  if right(newType, 1) = "]" then do                   /* the type has taken the [2] with it */
    parse value newType with newType "[" typeSize "]"
    arraySize = .nil; if datatype(typeSize, "W") then arraySize = .CppDir~of("node", "literal", "type", "int", "value", typeSize)
    if self~atOp("(") then do; self~next; self~expectOp(")"); if arraySize \= .nil then return .CppDir~of("node", "newarray", "type", newType, "args", newArgs, "size", arraySize, "parens", 1); end
    if self~atOp("{") then do
      self~next
      do while \self~atOp("}")
        newArgs~append(self~listItem)
        if self~atOp(",") then self~next
      end
      self~expectOp("}")
    end
    if arraySize \= .nil then return .CppDir~of("node", "newarray", "type", newType, "args", newArgs, "size", arraySize)
  end
  if self~atOp("[") then do
    self~next
    arraySize = self~parseExpression
    self~expectOp("]")
    if self~atOp("("), self~tokens[self~pos + 1]["text"] = ")" then do; self~next; self~next; return .CppDir~of("node", "newarray", "type", newType, "args", newArgs, "size", arraySize, "parens", 1); end
    if self~atOp("{") then do
      self~next
      do while \self~atOp("}")
        newArgs~append(self~listItem)
        if self~atOp(",") then self~next
      end
      self~expectOp("}")
    end
    return .CppDir~of("node", "newarray", "type", newType, "args", newArgs, "size", arraySize)
  end
  if self~atOp("(") then do
    self~next
    if \self~atOp(")") then do
      newArgs~append(self~listItem)
      do while self~atOp(",")
        self~next
        newArgs~append(self~listItem)
      end
    end
    self~expectOp(")")
    if newArgs~items = 0 then return .CppDir~of("node", "new", "type", newType, "args", newArgs, "parens", 1)
  end
  else if self~atOp("{") then do                              /* new Box{v, 1} */
    self~next
    do while \self~atOp("}")
      newArgs~append(self~listItem)
      if self~atOp(",") then self~next
    end
    self~expectOp("}")
    return .CppDir~of("node", "new", "type", newType, "args", newArgs, "braces", 1)
  end
  return .CppDir~of("node", "new", "type", newType, "args", newArgs)
::method parseTemplateParams
  numeric digits 40
  use strict arg defaults
  self~expectOp("<")
  params = .array~new
  do while \self~atOp(">"), \self~atOp(">>")
    if self~peek["kind"] \= "id" then self~fail("a template parameter like this - not supported yet")
    if self~atId("template") then do; self~next; self~pos = self~closing(self~pos) + 1; if \self~atId("class"), \self~atId("typename") then self~fail("a template parameter like this - not supported yet"); end
    if self~enableIfAhead then do                                      /* std::enable_if_t<C, int> = 0 */
      if \defaults~hasIndex("<needs>") then defaults["<needs>"] = .array~new
      defaults["<needs>"]~append(self~enableIf)
      do while self~atOp("*"); self~next; end
      paramName = "#" || params~items + 1; if self~peek["kind"] = "id" then paramName = self~next["text"]
      if self~atOp("=") then do; self~next; self~next; end
      params~append(paramName); defaults[paramName] = "int"
      if self~atOp(",") then self~next
      iterate
    end
    ofType = self~atId("typename") | self~atId("class")
    if ofType then self~next
    else do                                                           /* int N, std::size_t N, or a concept */
      ti = self~pos
      do while self~tokens[ti + 1]["text"] = "::", self~tokens[ti]["kind"] = "id"; ti += 2; end
      do while self~tokens[ti + 1]["kind"] = "id"; ti += 1; end
      if self~tokens[ti + 1]["text"] = "...", \self~inSpecial then defaults["<values>"] = self~tokens[ti + 2]["text"]
      if self~tokens[ti + 1]["text"] = "..." then ti += 1
      ofType = self~knownTypes~hasIndex(self~tokens[self~pos]["text"])
      conceptName = self~conceptAhead
      if conceptName \= "" then do                                  /* template<Num T>: Num<T> must hold */
        ti = self~pos
        ofType = 1
        do while self~tokens[ti]["text"] \= conceptName~substr(conceptName~lastPos(":") + 1); ti += 1; end
        self~pos = ti + 1
        more = ""
        if self~atOp("<") then do
          self~next
          do while \self~atOp(">"); more ||= "," || self~templateText; if self~atOp(",") then self~next; end
          self~next
        end
        if self~atOp("...") then self~next
        if \defaults~hasIndex("<needs>") then defaults["<needs>"] = .array~new
        givenArgs = .array~of(self~peek["text"]); if more \= "" then do piece over more~substr(2)~makeArray(","); givenArgs~append(piece); end
        defaults["<needs>"]~append(.CppDir~of("node", "name", "name", conceptName, "line", self~peek["line"], "templateArgs", givenArgs))
        ti = self~pos
      end
      self~pos = ti
    end
    isPack = self~atOp("..."); if isPack then self~next
    unnamed = 0
    if self~atOp("=") | self~atOp(",") | self~atOp(">") | self~atOp(">>") then do; paramName = "#" || params~items + 1; unnamed = 1; end
    else paramName = self~expectId
    params~append(paramName); if ofType then self~knownTypes[paramName] = 1; else self~knownTypes~remove(paramName)
    if isPack then defaults["<pack>"] = paramName
    if self~atOp("=") then do
      self~next
      if unnamed, self~enableIfAhead then do
        if \defaults~hasIndex("<needs>") then defaults["<needs>"] = .array~new
        defaults["<needs>"]~append(self~enableIf); defaults[paramName] = "int"
      end
      else if self~peek["kind"] = "int" then defaults[paramName] = self~next["text"]
      else if self~atId("true") | self~atId("false") then defaults[paramName] = (self~next["text"] = "true")
      else defaults[paramName] = self~parseType
    end
    if self~atOp(",") then self~next
  end
  self~closeAngle
  return params
::method parseParams
  numeric digits 40
  self~expectOp("(")
  params = .array~new
  if self~atOp(")") then do
    self~next
    return params
  end
  if self~atId("void") then do
    save = self~pos
    self~next
    if self~atOp(")") then do
      self~next
      return params
    end
    self~pos = save
  end
  do forever
    if self~atId("this") then do
      self~next
      type = self~parseType
      name = self~expectId
      params~append(.CppDir~of("node", "param", "type", "explicitthis", "name", name, "default", .nil))
      if self~atOp(",") then do
        self~next
        iterate
      end
      self~expectOp(")")
      return params
    end
    if self~memberPointerAhead then do                                          /* M T::*m  and  int (T::*f)(int) const */
      memberFrom = self~pos; round = 0
      do while \self~atOp("*") | self~tokens[self~pos - 1]["text"] \= "::"; if self~atOp("(") then round = 1; self~next; end
      ofMember = ""; if \round then do; keep = self~pos; self~pos = memberFrom; ofMember = self~parseType; self~pos = keep; end
      ofClass = self~tokens[self~pos - 2]["text"]; self~next; name = ""; if self~peek["kind"] = "id" then name = self~next["text"]
      if round then do; self~expectOp(")"); self~pos = self~matching(self~pos) + 1; do while self~atId("const") | self~atId("noexcept"); self~next; end; end
      params~append(.CppDir~of("node", "param", "type", "auto", "name", name, "default", .nil, "ofMember", ofMember, "ofClass", ofClass))
      if self~atOp(",") then do; self~next; iterate; end
      self~expectOp(")")
      return params
    end
    wasConst = self~atId("const"); sizeName = ""
    if self~peek["kind"] = "id", self~conceptAhead \= "", pos(" auto", " "self~tokens[self~pos + 1]["text"] self~tokens[self~pos + 3]["text"]) > 0 then self~fail("a concept before auto - not supported yet")
    type = self~parseType; packOf = ""
    name = ""
    if self~atOp("("), self~tokens[self~pos + 1]["text"] = "&" then do
      self~next; self~next; name = ""; if self~peek["kind"] = "id" then name = self~next["text"]
      self~expectOp(")"); self~expectOp("[")
      if self~peek["kind"] = "id" then sizeName = self~next["text"]; else self~parseExpression
      self~expectOp("]"); type = type || "[]&"
    end
    else     if self~atOp("...") then do
      self~next
      packOf = type; type = "pack"
    end
    if self~atOp("(") then do
      self~next
      self~expectOp("*")
      name = self~expectId
      type = "functionptr"
      if self~atOp("[") then do
        self~next
        self~parseExpression
        self~expectOp("]")
        type = "functionptr[]"
      end
      self~expectOp(")")
      innerParams = self~parseParams
    end
    else if self~peek["kind"] = "id" then name = self~next["text"]
    if type \= "functionptr[]", right(type, 1) \= "&", self~atOp("[") then do                  /* int a[] and int a[3] are int* */
      self~next; if \self~atOp("]") then self~parseExpression
      self~expectOp("]")
      if self~atOp("[") then do; self~next; self~parseExpression; self~expectOp("]"); type = type || "[]"; end
      type = type || "*"
    end
    default= .nil
    if self~atOp("=") then do
      self~next
      default = self~parseAssign
    end
    params~append(.CppDir~of("type", type, "name", name, "default", default, "const", wasConst & right(type, 1) \= "*", "pointsConst", wasConst & right(type, 1) = "*", "sizeName", sizeName, "packOf", packOf))
    if self~atOp(",") then do
      self~next
      iterate
    end
    leave
  end
  self~expectOp(")")
  return params
::method setAlias                          /* a name for a type, until the block or the class ends */
  numeric digits 40
  use strict arg name, type
  entry = .CppDir~of("name", name, "known", self~knownTypes~hasIndex(name)); if self~typeAliases~hasIndex(name) then entry["was"] = self~typeAliases[name]
  unique = pos("__", name) > 1 & datatype(substr(name, lastpos("__", name) + 2), "W")       /* a name that ownTypes made is for this class alone, and is asked for later */
  if \unique then self~aliasLog~append(entry)
  if type == "" then self~typeAliases~remove(name); else do; self~typeAliases[name] = type; self~knownTypes[name] = 1; end
::method undoAliases                       /* back to what the names meant before */
  numeric digits 40
  use strict arg mark
  log = self~aliasLog
  do while log~items > mark
    entry = log[log~items]; log~delete(log~items); name = entry["name"]
    if entry~hasIndex("was") then self~typeAliases[name] = entry["was"]; else self~typeAliases~remove(name)
    if \entry["known"] then self~knownTypes~remove(name)
  end
::method hideAliases                       /* template<class T>: T is not what an earlier using said */
  numeric digits 40
  use strict arg params
  do param over params; if self~typeAliases~hasIndex(param) then self~setAlias(param, ""); end
::method openAliases                       /* the types of a class, by their short names, as its members see them */
  numeric digits 40
  use strict arg className
  found = .array~new
  do key over self~typeAliases; if left(key, length(className) + 2) == className"::" then if pos("::", key, length(className) + 3) = 0 then found~append(key); end
  do key over found; self~setAlias(substr(key, length(className) + 3), self~typeAliases[key]); end
::method parseBlock
  numeric digits 40
  mark = self~aliasLog~items; block = self~parseBlockBody; self~undoAliases(mark)
  return block
::method parseBlockBody
  numeric digits 40
  if self~atId("try") then return .CppDir~of("node", "block", "stmts", .array~of(self~parseStatement))
  self~expectOp("{")
  stmts = .array~new
  do while \self~atOp("}")
    stmtLine = self~peek["line"]
    parsedStmt = self~parseStatement
    parsedStmt["line"] = stmtLine
    stmts~append(parsedStmt)
  end
  self~expectOp("}")
  return .CppDir~of("node", "block", "stmts", stmts)
::method parseStatement
  numeric digits 40
  self~skipAttributes
  if self~atOp(";") then do; self~next; return .CppDir~of("node", "empty"); end
  if self~atId("co_yield") then do
    self~next
    expr = self~parseExpression
    self~expectOp(";")
    return .CppDir~of("node", "coyield", "expr", expr)
  end
  if self~atId("co_return") then do
    self~next
    if \self~atOp(";") then self~parseExpression
    self~expectOp(";")
    return .CppDir~of("node", "return", "expr", .nil)
  end
  if self~atId("static_assert") then do
    do while \self~atOp(";")
      self~next
    end
    self~expectOp(";")
    return .CppDir~of("node", "expr", "expr", .CppDir~of("node", "literal", "type", "int", "value", 0))
  end
  if self~atOp("{") then return self~parseBlock
  if self~atId("if") then do
    self~next
    if self~atId("constexpr") then self~next
    self~expectOp("(")
    save = self~pos
    initStmt = .nil; declared = .nil
    if self~isTypeStart then do
      candidate = self~parseSimpleStatement(0)
      if self~atOp(";") then do
        self~next
        initStmt = candidate
        save = self~pos
        if self~isTypeStart then candidate = self~parseSimpleStatement(0)
      end
      if \self~atOp(")") | candidate["node"] \= "decl" then self~pos = save
      else declared = candidate
    end
    if declared \= .nil then cond = .CppDir~of("node", "name", "name", declared["name"], "line", self~peek["line"])
    else cond = self~parseExpression
    self~expectOp(")")
    thenBranch = self~parseStatement
    elseBranch= .nil
    if self~atId("else") then do
      self~next
      elseBranch = self~parseStatement
    end
    if initStmt = .nil, declared = .nil then return .CppDir~of("node", "if", "cond", cond, "then", thenBranch, "else", elseBranch, "init", .nil)
    whole = .array~new                                         /* a block of its own, so that what it declares ends */
    if initStmt \= .nil then whole~append(initStmt)
    if declared \= .nil then whole~append(declared)
    whole~append(.CppDir~of("node", "if", "cond", cond, "then", thenBranch, "else", elseBranch, "init", .nil))
    return .CppDir~of("node", "block", "stmts", whole)
  end
  if self~atId("while") then do
    self~next
    self~expectOp("(")
    save = self~pos; declared = .nil
    if self~isTypeStart then do
      candidate = self~parseSimpleStatement(0)
      if self~atOp(")"), candidate["node"] = "decl" then declared = candidate
      else self~pos = save
    end
    if declared \= .nil then do
      self~expectOp(")")
      body = self~parseStatement
      test = .CppDir~of("node", "if", "cond", .CppDir~of("node", "name", "name", declared["name"], "line", self~peek["line"]), "then", body, "else", .CppDir~of("node", "break"), "init", .nil)
      return .CppDir~of("node", "while", "cond", .CppDir~of("node", "literal", "type", "int", "value", 1), "body", .CppDir~of("node", "block", "stmts", .array~of(declared, test)))
    end
    cond = self~parseExpression
    self~expectOp(")")
    body = self~parseStatement
    return .CppDir~of("node", "while", "cond", cond, "body", body)
  end
  if self~atId("do") then do
    self~next
    body = self~parseStatement
    if \self~atId("while") then self~fail("expected while after do")
    self~next
    self~expectOp("(")
    cond = self~parseExpression
    self~expectOp(")")
    self~expectOp(";")
    return .CppDir~of("node", "dowhile", "cond", cond, "body", body)
  end
  self~plainTypedef; if self~atId("using") | self~atId("typedef") then return self~parseAlias
  if self~atId("namespace") then do; self~next; self~spaceAlias; return .CppDir~of("node", "empty"); end
  if self~memberPointerAhead then do
    round = 0; do while \self~atOp("*") | self~tokens[self~pos - 1]["text"] \= "::"; if self~atOp("(") then round = 1; self~next; end
    self~next; name = self~expectId; if round then self~expectOp(")")
    if self~atOp("(") then do; self~pos = self~matching(self~pos) + 1; do while self~atId("const") | self~atId("noexcept"); self~next; end; end
    init = .nil; if self~atOp("=") then do; self~next; init = self~parseAssign; end
    self~expectOp(";")
    if init = .nil then self~fail("a member pointer without a value - not supported yet")
    return .CppDir~of("node", "decl", "type", "auto", "name", name, "init", init, "ctorArgs", .nil, "static", 0, "const", 0, "pointsConst", 0, "arraySize", .nil, "line", self~peek["line"])
  end
  self~splitType
  if (self~atId("struct") | self~atId("class") | self~atId("union")), self~tokens[self~pos + 1]["kind"] = "id", wordpos(self~tokens[self~pos + 2]["text"], "{ : final") > 0 then do
    decl = self~parseClass
    return .CppDir~of("node", "localtype", "decl", decl)
  end
  if self~atId("enum") then do
    saveEnum = self~pos
    self~next
    if self~atId("class") | self~atId("struct") then self~next
    if self~atOp("{") then enumName = "int"; else enumName = self~expectId
    under = "int"; if self~atOp(":") then do; self~next; under = self~parseType; end
    if \self~atOp("{") then self~pos = saveEnum
    else do
    if enumName \= "int" then self~knownTypes[enumName] = 1
    self~expectOp("{")
    enumValues = self~parseEnumerators
    self~expectOp("}")
    self~expectOp(";")
    return .CppDir~of("node", "enumdecl", "name", enumName, "values", enumValues, "scoped", self~tokens[saveEnum + 1]["text"] = "class", "under", under)
    end
  end
  if self~atId("for") then do
    self~next
    self~expectOp("(")
    /* range-for: type name : expr */
    save = self~pos
    if self~isTypeStart then do
      type = self~parseType
      if self~atOp("[") then do
        self~next
        bindNames = .array~new
        do while \self~atOp("]")
          bindNames~append(self~expectId)
          if self~atOp(",") then self~next
        end
        self~expectOp("]")
        if self~atOp(":") then do
          self~next
          range = self~parseExpression
          self~expectOp(")")
          body = self~parseStatement
          return .CppDir~of("node", "rangefor", "type", type, "name", bindNames[1], "bindNames", bindNames, "range", range, "body", body)
        end
      end
      if self~peek["kind"] = "id" then do
        name = self~next["text"]
        if self~atOp(":") then do
          self~next
          range = self~parseExpression
          self~expectOp(")")
          body = self~parseStatement
          return .CppDir~of("node", "rangefor", "type", type, "name", name, "range", range, "body", body)
        end
      end
      self~pos = save
    end
    init= .nil
    if \self~atOp(";") then init = self~parseSimpleStatement(0)
    self~expectOp(";")
    depth = 0; ranged = 0
    do ti = self~pos to self~tokens~items                                       /* for (init; auto x : range) */
      t = self~tokens[ti]; if t["kind"] \= "op" then iterate
      if wordpos(t["text"], "( [ {") > 0 then depth += 1
      if wordpos(t["text"], ") ] }") > 0 then depth -= 1
      if depth < 0 | (depth = 0 & wordpos(t["text"], "; ?") > 0) then leave
      if depth = 0, t["text"] = ":" then do; ranged = 1; leave; end
    end
    if ranged then do
      line = self~peek["line"]; self~tokens~insert(.CppDir~of("kind", "op", "text", "(", "line", line), self~pos - 1); self~tokens~insert(.CppDir~of("kind", "id", "text", "for", "line", line), self~pos - 1)
      body = self~parseStatement; if init = .nil then return body
      return .CppDir~of("node", "block", "stmts", .array~of(init, body))
    end
    cond= .nil
    if \self~atOp(";") then cond = self~parseExpression
    self~expectOp(";")
    step= .nil
    if \self~atOp(")") then step = self~parseExpression
    self~expectOp(")")
    body = self~parseStatement
    if init \= .nil, init["node"] = "decl" then do
      if self~knownTypes[init["type"]] = 1 | pos("<", init["type"]) > 0 then ,     /* an object: a block of its own, so that it ends */
        return .CppDir~of("node", "block", "stmts", .array~of(init, .CppDir~of("node", "for", "init", .nil, "cond", cond, "step", step, "body", body)))
    end
    return .CppDir~of("node", "for", "init", init, "cond", cond, "step", step, "body", body)
  end
  if self~atId("goto") then do
    self~next
    label = self~expectId
    self~expectOp(";")
    return .CppDir~of("node", "goto", "label", label)
  end
  if self~peek["kind"] = "id" then do
    save = self~pos
    label = self~next["text"]
    if self~atOp(":") then do
      self~next
      return .CppDir~of("node", "label", "label", label)
    end
    self~pos = save
  end
  if self~atId("try") then do
    self~next
    body = self~parseBlock
    catches = .array~new
    do while self~atId("catch")
      self~next
      self~expectOp("(")
      if self~atOp("...") then do
        self~next
        catchType = "..."
        catchName = ""
      end
      else do
        catchType = self~parseType
        catchName = ""
        if self~peek["kind"] = "id" then catchName = self~next["text"]
      end
      self~expectOp(")")
      catchBody = self~parseBlock
      catches~append(.CppDir~of("type", catchType, "name", catchName, "body", catchBody))
    end
    return .CppDir~of("node", "try", "body", body, "catches", catches)
  end
  if self~atId("throw") then do
    self~next
    expr = .nil
    if \self~atOp(";") then expr = self~parseExpression
    self~expectOp(";")
    return .CppDir~of("node", "throw", "expr", expr)
  end
  if self~atId("return") then do
    self~next
    expr= .nil
    if self~atOp("{") then expr = self~parsePrimary
    else if \self~atOp(";") then expr = self~parseExpression
    self~expectOp(";")
    return .CppDir~of("node", "return", "expr", expr)
  end
  if self~atId("break") then do
    self~next; self~expectOp(";")
    return .CppDir~of("node", "break")
  end
  if self~atId("continue") then do
    self~next; self~expectOp(";")
    return .CppDir~of("node", "continue")
  end
  if self~atId("switch") then do
    self~next
    self~expectOp("(")
    expr = self~parseExpression
    self~expectOp(")")
    self~expectOp("{")
    cases = .array~new
    do while \self~atOp("}")
      if self~atId("case") then do
        self~next
        value = self~parseExpression
        self~expectOp(":")
      end
      else if self~atId("default") then do
        self~next
        value= .nil
        self~expectOp(":")
      end
      else self~fail("expected case/default")
      stmts = .array~new
      do while \self~atId("case") & \self~atId("default") & \self~atOp("}")
        stmts~append(self~parseStatement)
      end
      cases~append(.CppDir~of("value", value, "stmts", stmts))
    end
    self~expectOp("}")
    return .CppDir~of("node", "switch", "expr", expr, "cases", cases)
  end
  stmt = self~parseSimpleStatement(1)
  return stmt
::method parseSimpleStatement
  numeric digits 40
  use strict arg needSemi
  if self~atId("auto") | self~atId("const") | self~atId("static") then do
    save = self~pos; isConst = 0; isStatic = 0; how = ""
    do while self~atId("const") | self~atId("static"); if self~atId("const") then isConst = 1; else isStatic = 1; self~next; end
    if self~atId("auto") then self~next; else self~pos = save
    if self~atId("const") then do; isConst = 1; self~next; end
    if self~pos > save, self~atOp("&") | self~atOp("&&"), self~tokens[self~pos + 1]["text"] = "[" then how = self~next["text"]
    if self~pos > save, self~atOp("["), \isStatic then do
      self~next
      names = .array~new
      do while \self~atOp("]")
        names~append(self~expectId)
        if self~atOp(",") then self~next
      end
      self~expectOp("]")
      if self~atOp("=") then do; self~next; init = self~parseAssign; end
      else do; closing = ")"; if self~atOp("{") then closing = "}"; if self~atOp("{") | self~atOp("(") then self~next; else self~fail("expected = after auto [..]"); init = self~parseAssign; self~expectOp(closing); end
      if needSemi then self~expectOp(";")
      return .CppDir~of("node", "structured", "names", names, "init", init, "how", how, "const", isConst)
    end
    self~pos = save
  end
  if self~isTypeStart then do
    save = self~pos
    isStatic = self~atId("static")
    isConstDecl = self~atId("const") | self~atId("constexpr")
    type = self~parseType
    pointsConst = isConstDecl & right(type, 1) = "*"
    if right(type, 1) = "*" then isConstDecl = 0
    if self~atId("const") then do
      self~next
      isConstDecl = 1
    end
    baseDeclType = strip(type, "T", "*"); do while right(baseDeclType, 1) = "&" | right(baseDeclType, 1) = "*"; baseDeclType = left(baseDeclType, length(baseDeclType) - 1); end
    if self~atOp("("), wordpos(self~tokens[self~pos + 1]["text"], "& *") > 0, self~tokens[self~pos + 2]["kind"] = "id", self~tokens[self~pos + 3]["text"] = ")", self~tokens[self~pos + 4]["text"] = "[" then do
      how = self~tokens[self~pos + 1]["text"]; name = self~tokens[self~pos + 2]["text"]; self~pos = self~matching(self~pos + 4) + 1
      if how = "*" | \self~atOp("=") then self~fail("a pointer to an array - not supported yet")
      self~next; init = self~parseAssign; if needSemi then self~expectOp(";")
      return .CppDir~of("node", "decl", "type", "auto&", "name", name, "init", init, "ctorArgs", .nil, "static", isStatic, "const", isConstDecl, "pointsConst", 0)
    end
    if self~atOp("(") then do
      saveFn = self~pos
      self~next
      if self~atOp("*"), self~tokens[self~pos + 1]["kind"] = "id", self~tokens[self~pos + 2]["text"] = "[" | (self~tokens[self~pos + 2]["text"] = ")" & self~tokens[self~pos + 3]["text"] = "(") then do
        self~next
        name = self~expectId
        arrayCount = .nil
        if self~atOp("[") then do
          self~next
          arrayCount = self~parseExpression
          self~expectOp("]")
        end
        self~expectOp(")")
        innerParams = self~parseParams
        init = .nil
        if self~atOp("=") then do
          self~next
          if self~atOp("{") then do
            self~next
            fnItems = .array~new
            do while \self~atOp("}")
              fnItems~append(self~parseAssign)
              if self~atOp(",") then self~next
            end
            self~expectOp("}")
            init = .CppDir~of("node", "initlist", "items", fnItems)
          end
          else init = self~parseAssign
        end
        if arrayCount \= .nil then do
          if init = .nil then init = .CppDir~of("node", "arraysize", "size", arrayCount)
          if needSemi then self~expectOp(";")
          return .CppDir~of("node", "decl", "type", "functionptr[]", "name", name, "init", init, "ctorArgs", .nil, "static", isStatic)
        end
        if needSemi then self~expectOp(";")
        fnType = "functionptr"
        if innerParams~items >= 1 then fnType = "functionptr:" || innerParams[1]["type"]
        return .CppDir~of("node", "decl", "type", fnType, "name", name, "init", init, "ctorArgs", .nil, "static", isStatic)
      end
      self~pos = saveFn
    end
    if self~peek["kind"] = "id" then do
      name = self~next["text"]
      init= .nil
      ctorArgs= .nil
      if self~atOp("=") then do
        self~next
        if self~atOp("{") then do
          self~next
          items = .array~new
          do while \self~atOp("}")
            if self~atOp(".") then do
              self~next
              fieldName = self~expectId
              self~expectOp("=")
              items~append(.CppDir~of("node", "designated", "field", fieldName, "expr", self~parseAssign))
            end
            else items~append(self~listItem)
            if self~atOp(",") then self~next
          end
          self~expectOp("}")
          init = .CppDir~of("node", "initlist", "items", items)
        end
        else init = self~parseAssign
      end
      else if self~atOp("(") then do
        ctorArgs = self~parseArgs
      end
      else if self~atOp("{") then do
        self~next
        items = .array~new
        do while \self~atOp("}")
          if self~atOp(".") then do
            self~next
            fieldName = self~expectId
            self~expectOp("=")
            items~append(.CppDir~of("node", "designated", "field", fieldName, "expr", self~parseAssign))
          end
          else items~append(self~listItem)
          if self~atOp(",") then self~next
        end
        self~expectOp("}")
        init = .CppDir~of("node", "initlist", "items", items)
      end
      else if self~atOp("[") then do; made = self~arrayDeclarator(type); type = made["type"]; init = made["init"]; end
      decl = .CppDir~of("node", "decl", "type", type, "name", name, "init", init, "ctorArgs", ctorArgs, "static", isStatic, "const", isConstDecl, "pointsConst", pointsConst)
      if self~atOp(",") then do
        decls = .array~of(decl)
        do while self~atOp(",")
          self~next
          extraType = baseDeclType
          do while self~atOp("*") | self~atOp("&")
            extraType ||= self~next["text"]
          end
          extraName = self~expectId
          extraInit = .nil
          if self~atOp("[") then do
            made = self~arrayDeclarator(extraType)
            decls~append(.CppDir~of("node", "decl", "type", made["type"], "name", extraName, "init", made["init"], "ctorArgs", .nil, "static", isStatic, "const", isConstDecl, "pointsConst", 0))
            iterate
          end
          extraCtorArgs = .nil
          if self~atOp("(") then extraCtorArgs = self~parseArgs
          if self~atOp("{") then extraInit = self~parsePrimary
          if self~atOp("=") then do
            self~next
            if self~atOp("{") then extraInit = self~parsePrimary
            else extraInit = self~parseAssign
          end
          decls~append(.CppDir~of("node", "decl", "type", extraType, "name", extraName, "init", extraInit, "ctorArgs", extraCtorArgs, "static", isStatic, "const", isConstDecl & right(extraType, 1) \= "*" & right(extraType, 1) \= "&", "pointsConst", pointsConst & right(extraType, 1) = "*"))
        end
        if needSemi then self~expectOp(";")
        return .CppDir~of("node", "block", "stmts", decls, "sameScope", 1)
      end
      if needSemi then self~expectOp(";")
      return decl
    end
    self~pos = save
  end
  expr = self~parseExpression
  if needSemi then self~expectOp(";")
  return .CppDir~of("node", "expr", "expr", expr)
::method arrayDeclarator                   /* [3], [2][3] and what they start with */
  numeric digits 40
  use strict arg type
  self~next
  size = .nil; size2 = .nil
  if \self~atOp("]") then size = self~parseExpression
  self~expectOp("]")
  type ||= "[]"
  if self~atOp("[") then do
    self~next
    size2 = self~parseExpression
    self~expectOp("]")
    type ||= "[]"
    init = .CppDir~of("node", "arraysize2", "size", size, "size2", size2)
  end
  else init = .CppDir~of("node", "arraysize", "size", size)
  if self~atOp("=") | self~atOp("{") then do
    if self~atOp("=") then self~next
    if self~peek["kind"] = "string" then do
      text = self~next["text"]
      items = .array~new
      do ci = 1 to length(text)
        items~append(.CppDir~of("node", "literal", "type", "int", "value", c2d(substr(text, ci, 1))))
      end
      items~append(.CppDir~of("node", "literal", "type", "int", "value", 0))
      init = .CppDir~of("node", "arrayinit", "size", size, "items", items)
    end
    else do
    self~expectOp("{")
    items = .array~new
    do while \self~atOp("}")
      if self~atOp("{") then do
        self~next
        subItems = .array~new
        do while \self~atOp("}")
          subItems~append(self~parseAssign)
          if self~atOp(",") then self~next
        end
        self~expectOp("}")
        items~append(.CppDir~of("node", "arrayinit", "size", .nil, "items", subItems))
      end
      else items~append(self~listItem)
      if self~atOp(",") then self~next
    end
    self~expectOp("}")
    init = .CppDir~of("node", "arrayinit", "size", size, "items", items, "size2", size2)
    end
  end
  return .CppDir~of("type", type, "init", init)
::method listItem                          /* one item between braces, or a pack: {x, args...} */
  numeric digits 40
  if self~atOp("."), self~tokens[self~pos + 1]["kind"] = "id" then do
    self~next; field = self~expectId; if self~atOp("{") then given = self~parsePrimary; else do; self~expectOp("="); given = self~parseAssign; end
    return .CppDir~of("node", "designated", "field", field, "expr", given)
  end
  item = self~parseAssign
  if self~atOp("...") then do; self~next; item = .CppDir~of("node", "expand", "expr", item); end
  return item
::method parseArgs
  numeric digits 40
  self~expectOp("(")
  args = .array~new
  if \self~atOp(")") then do forever
    argument = self~parseAssign
    if self~atOp("...") then do; self~next; argument = .CppDir~of("node", "expand", "expr", argument); end
    args~append(argument)
    if self~atOp(",") then do
      self~next
      iterate
    end
    leave
  end
  self~expectOp(")")
  return args
::method parseExpression
  numeric digits 40
  left = self~parseAssign
  do while self~atOp(",")
    self~next
    right = self~parseAssign
    left = .CppDir~of("node", "comma", "left", left, "right", right)
  end
  return left
::method parseAssign
  numeric digits 40
  left = self~parseTernary
  t = self~peek
  if t["kind"] = "op" & wordpos(t["text"], "= += -= *= /= %= <<= >>= &= |= ^=") > 0 then do
    op = self~next["text"]
    right = self~parseAssign
    return .CppDir~of("node", "assign", "op", op, "left", left, "right", right)
  end
  return left
::method parseTernary
  numeric digits 40
  cond = self~parseBinary(1)
  if self~atOp("?") then do
    self~next
    thenExpr = self~parseExpression
    self~expectOp(":")
    elseExpr = self~parseAssign
    return .CppDir~of("node", "ternary", "cond", cond, "then", thenExpr, "else", elseExpr)
  end
  return cond
::method precedence
  numeric digits 40
  use strict arg op
  select
    when op = "||" then return 1
    when op = "&&" then return 2
    when op = "|" then return 3
    when op = "^" then return 4
    when op = "&" then return 5
    when op = "==" | op = "!=" then return 6
    when wordpos(op, "< > <= >=") > 0 then return 7
    when op = "<<" | op = ">>" | op = "<=>" then return 8
    when op = "+" | op = "-" then return 9
    when wordpos(op, "* / %") > 0 then return 10
    otherwise return 0
  end
::method parseBinary
  numeric digits 40
  use strict arg minPrec
  left = self~parseUnary
  do forever
    t = self~peek
    if t["kind"] \= "op" then leave
    prec = self~precedence(t["text"])
    if prec < minPrec | prec = 0 then leave
    op = self~next["text"]
    right = self~parseBinary(prec + 1)
    left = .CppDir~of("node", "binary", "op", op, "left", left, "right", right)
  end
  return left
::method parseUnary
  numeric digits 40
  t = self~peek
  if t["kind"] = "op" & wordpos(t["text"], "- + ! ~ ++ -- * &") > 0 then do
    op = self~next["text"]
    operand = self~parseUnary
    return .CppDir~of("node", "unary", "op", op, "operand", operand)
  end
  if self~atId("alignof"), self~tokens[self~pos + 1]["text"] = "(" then do
    self~next; self~next; type = self~parseType; self~expectOp(")")
    return .CppDir~of("node", "sizeof", "type", type, "aligned", 1)
  end
  if self~atId("sizeof") then do
    self~next
    if self~atOp("...") then do
      self~next; self~expectOp("("); packName = self~expectId; self~expectOp(")")
      return .CppDir~of("node", "sizeofpack", "name", packName)
    end
    if self~atOp("(") then do
      self~next
      if self~isTypeStart then do
        inside = self~pos; type = self~parseType
        if self~atOp("("), self~tokens[self~pos + 1]["text"] = "*" then do
          self~next
          self~expectOp("*")
          self~expectOp(")")
          innerParams = self~parseParams
          type = "functionptr"
        end
        if self~atOp(")") then do; self~next; return .CppDir~of("node", "sizeof", "type", type); end
        self~pos = inside                                                  /* sizeof(short(1) + 1) */
      end
      expr = self~parseExpression
      self~expectOp(")")
      return .CppDir~of("node", "sizeofexpr", "expr", expr)
    end
    expr = self~parseUnary
    return .CppDir~of("node", "sizeofexpr", "expr", expr)
  end
  return self~parsePostfix
::method parsePostfix
  numeric digits 40
  expr = self~parsePrimary
  do forever
    if self~atOp("(") then do
      args = self~parseArgs
      expr = .CppDir~of("node", "call", "callee", expr, "args", args)
      iterate
    end
    if self~atOp("[") then do
      self~next
      index = self~parseExpression
      self~expectOp("]")
      expr = .CppDir~of("node", "index", "object", expr, "index", index)
      iterate
    end
    if self~atOp(".") | self~atOp("->") then do
      op = self~next["text"]
      if self~atOp("*") then do                                         /* (x.*p)(1) */
        self~next; expr = .CppDir~of("node", "memptr", "object", expr, "pointer", self~parsePrimary, "arrow", op = "->"); iterate
      end
      if self~atOp("~") then do                                              /* p->~T() */
        self~next; self~expectId; if self~atOp("<") then self~pos = self~closing(self~pos) + 1
        self~expectOp("("); self~expectOp(")"); expr = .CppDir~of("node", "dtorcall", "object", expr, "arrow", op = "->"); iterate
      end
      member = self~expectId
      within = ""
      do while self~atOp("::"); self~next; within = member; member = self~expectId; end
      expr = .CppDir~of("node", "member", "object", expr, "member", member, "arrow", op = "->")
      if within \= "" then expr["within"] = within
      if self~atOp("<") then do                                        /* a.by<4>(2) */
        given = self~memberArguments; if given \= .nil then expr["templateArgs"] = given
      end
      iterate
    end
    if self~atOp("++") | self~atOp("--") then do
      op = self~next["text"]
      expr = .CppDir~of("node", "postfix", "op", op, "operand", expr)
      iterate
    end
    leave
  end
  return expr
::method constAhead                        /* static inline const T& .. */
  numeric digits 40
  ti = self~pos; do while wordpos(self~tokens[ti]["text"], "static inline virtual constexpr friend") > 0; ti += 1; end
  return self~tokens[ti]["text"] = "const"
::method enableIfAhead
  numeric digits 40
  ti = self~pos; if self~tokens[ti]["text"] = "typename" then ti += 1
  if self~tokens[ti]["text"] = "std", self~tokens[ti + 1]["text"] = "::" then ti += 2
  return self~tokens[ti]["text"] = "enable_if_t" | self~tokens[ti]["text"] = "enable_if"
::method enableIf                          /* what must hold; the type it gives is int or void */
  numeric digits 40
  do while \self~atOp("<"); short = self~next["text"] = "enable_if_t"; end
  self~next; needs = self~parseConstraint
  self~enabledType = "void"
  if self~atOp(",") then do; self~next; self~enabledType = self~templateText; end
  self~closeAngle
  if self~atOp("::") then do; self~next; self~next; end
  return needs
::method conceptAhead                      /* the name of a concept, here in the text, or nothing */
  numeric digits 40
  name = self~peek["text"]; ti = self~pos
  do while self~tokens[ti + 1]["text"] = "::"; name ||= "::" || self~tokens[ti + 2]["text"]; ti += 2; end
  bare = name; if left(bare, 5) = "std::" then bare = substr(bare, 6)
  if self~concepts~hasIndex(name) then return name
  if name = bare, wordpos(bare, "integral floating_point signed_integral unsigned_integral") > 0, \self~knownTypes~hasIndex(bare) then return "std::"bare
  if left(name, 5) = "std::", wordpos(bare, "integral signed_integral unsigned_integral floating_point same_as convertible_to derived_from input_iterator forward_iterator bidirectional_iterator random_access_iterator contiguous_iterator totally_ordered equality_comparable copyable movable semiregular regular copy_constructible move_constructible default_initializable") > 0 then return name
  return ""
::method parseConstraint                   /* C<T> && (D<T> || ..) after requires */
  numeric digits 40
  left = self~constraintTerm
  do while self~atOp("&&") | self~atOp("||")
    op = self~next["text"]; left = .CppDir~of("node", "binary", "op", op, "left", left, "right", self~constraintTerm)
  end
  return left
::method constraintTerm
  numeric digits 40
  if self~atId("requires") then return self~requiresHere
  if self~atOp("(") then do; self~next; term = self~parseExpression; self~expectOp(")"); return term; end
  if self~atOp("!") then do; self~next; return .CppDir~of("node", "unary", "op", "!", "operand", self~constraintTerm); end
  line = self~peek["line"]; name = self~expectId
  do while self~atOp("::"); self~next; name ||= "::" || self~expectId; end
  if \self~atOp("<") then return .CppDir~of("node", "name", "name", name, "line", line)
  self~next; args = .array~of(self~templateText)
  do while self~atOp(","); self~next; args~append(self~templateText); end
  self~closeAngle
  if self~atOp("::") then do; self~next; name ||= "::" || self~expectId; end
  return .CppDir~of("node", "name", "name", name, "line", line, "templateArgs", args)
::method requiresHere
  numeric digits 40
  use strict arg
  line = self~next["line"]; params = .array~new; checks = .array~new
  if self~atOp("(") then params = self~parseParams
  self~expectOp("{")
  do while \self~atOp("}")
    select
      when self~atId("typename") then do; checks~append(.CppDir~of("type", self~memberTypeText2)); self~expectOp(";"); end
      when self~atId("requires") then do; self~next; checks~append(.CppDir~of("holds", self~parseConstraint)); self~expectOp(";"); end
      when self~atOp("{") then do
        self~next; one = .CppDir~of("expr", self~parseExpression); self~expectOp("}"); if self~atId("noexcept") then self~next
        if self~atOp("->") then do                                             /* std::convertible_to<int>, std::same_as<T>, C */
          self~next; name = self~expectId; do while self~atOp("::"); self~next; name ||= "::" || self~expectId; end
          args = .array~new; if self~atOp("<") then do; self~next; args~append(self~templateText); do while self~atOp(","); self~next; args~append(self~templateText); end; self~closeAngle; end
          one["gives"] = name; one["givesArgs"] = args
        end
        checks~append(one); self~expectOp(";")
      end
      otherwise checks~append(.CppDir~of("expr", self~parseExpression)); self~expectOp(";")
    end
  end
  self~expectOp("}")
  return .CppDir~of("node", "requires", "params", params, "checks", checks, "line", line)
::method memberTypeText2                   /* the same, up to a semicolon */
  numeric digits 40
  text = ""; self~next; do while \self~atOp(";"); text ||= self~next["text"]; end
  return changestr("std::", text, "")
::method splitType                         /* struct N { .. } v, w;  is  struct N { .. }; N v, w; and a type without a name gets one */
  numeric digits 40
  use strict arg
  if \(self~atId("struct") | self~atId("class") | self~atId("union")) then return
  open = self~pos + 1; name = ""
  if self~tokens[open]["kind"] = "id" then do; name = self~tokens[open]["text"]; do while wordpos(self~tokens[open]["text"], "{ ; ( ) = * &") = 0, open < self~tokens~items; open += 1; end; end
  if self~tokens[open]["text"] \= "{" then return
  close = self~matching(open); if self~tokens[close + 1]["text"] = ";" then return
  line = self~peek["line"]
  if name = "" then do; name = "unnamedtype__"close; self~tokens~insert(.CppDir~of("kind", "id", "text", name, "line", line), self~pos); close += 1; end
  self~knownTypes[name] = 1
  self~tokens~insert(.CppDir~of("kind", "id", "text", name, "line", line), close); self~tokens~insert(.CppDir~of("kind", "op", "text", ";", "line", line), close)
::method memberPointerAhead                /* T (C::*name) */
  numeric digits 40
  inside = 0
  do ti = self~pos to self~pos + 12 while ti < self~tokens~items - 4
    t = self~tokens[ti]
    if t["kind"] = "op" then do; if t["text"] = "<" then inside += 1; if t["text"] = ">" then inside -= 1; if t["text"] = ",", inside = 0 then return 0; end
    if t["kind"] = "op", t["text"] = "::", self~tokens[ti + 1]["text"] = "*", ti > self~pos + 1 then if self~tokens[ti - 1]["kind"] = "id" & self~tokens[ti - 2]["kind"] = "id" & self~tokens[ti + 2]["kind"] = "id" then return 1
    if t["kind"] = "op", t["text"] = "(" then return self~tokens[ti + 1]["kind"] = "id" & self~tokens[ti + 2]["text"] = "::" & self~tokens[ti + 3]["text"] = "*"
    if t["kind"] = "op", wordpos(t["text"], ":: < > * & ,") = 0 then return 0
  end
  return 0
::method matching                          /* where the bracket that opens here is closed */
  numeric digits 40
  use strict arg from
  depth = 0
  do ti = from to self~tokens~items
    if self~tokens[ti]["kind"] \= "op" then iterate
    if wordpos(self~tokens[ti]["text"], "( [ {") > 0 then depth += 1
    if self~tokens[ti]["text"] = "[[" then depth += 2
    if wordpos(self~tokens[ti]["text"], ") ] } ]]") > 0 then do; depth -= length(self~tokens[ti]["text"]); if depth <= 0 then return ti; end
  end
  return self~tokens~items - 1
::method templateArgList
  expose tokens pos
  numeric digits 40
  signal on syntax name notTemplateArgs
  args = .array~new
  do while \self~atOp(">")
    if wordpos(self~peek["kind"], "int id char") > 0 | self~atOp("-") | self~atOp("(") then args~append(self~templateText)
    else return .nil
    if self~atOp("...") then do; self~next; args[args~items] ||= "..."; end
    if self~atOp(",") then self~next
    else if \self~atOp(">") then do; if self~atOp(">>") then self~peek["text"] = ">"; else return .nil; end
  end
  return args
  notTemplateArgs:
  return .nil
::method parsePrimary
  expose tokens pos
  numeric digits 40
  t = self~next
  if t["text"] = "::" then do
    globalName = self~expectId
    return .CppDir~of("node", "name", "name", "::" || globalName)
  end
  select
    when t["kind"] = "int" then do
        litType = "int"
        if t~hasIndex("litType") then litType = t["litType"]
        return .CppDir~of("node", "literal", "type", litType, "value", t["text"])
      end
    when t["kind"] = "double" then return .CppDir~of("node", "literal", "type", t["litType"], "value", t["text"])
    when t["kind"] = "string" then return .CppDir~of("node", "literal", "type", "string", "value", t["text"])
    when t["kind"] = "char" then return .CppDir~of("node", "literal", "type", "char", "value", c2d(t["text"]) - 256 * (c2d(t["text"]) > 127))
    when t["kind"] = "id" then do
      if t["text"] = "true" then return .CppDir~of("node", "literal", "type", "bool", "value", 1)
      if t["text"] = "false" then return .CppDir~of("node", "literal", "type", "bool", "value", 0)
      if t["text"] = "nullptr" | t["text"] = "NULL" then return .CppDir~of("node", "literal", "type", "nullptr", "value", 0)
      if t["text"] = "this" then return .CppDir~of("node", "this")
      if t["text"] = "typeid" then do
        self~expectOp("(")
        if self~isTypeStart then do
          save = self~pos
          typeName = self~parseType
          if self~atOp(")") then do
            self~next
            return .CppDir~of("node", "typeidtype", "type", typeName)
          end
          self~pos = save
        end
        operand = self~parseExpression
        self~expectOp(")")
        return .CppDir~of("node", "typeid", "operand", operand)
      end
      if t["text"] = "new" then do
        if self~atOp("(") then do                                              /* new (p) T(..): in memory that is there */
          self~next; at = self~parseAssign; if self~atOp(",") then self~fail("new with more than a place - not supported yet"); self~expectOp(")")
          made = self~parseNew; if at["node"] = "name", wordpos(at["name"], "std::nothrow nothrow") > 0 then return made
          if made["node"] \= "new" then self~fail("new (place) of an array - not supported yet")
          made["place"] = at; return made
        end
        return self~parseNew
      end
      if t["text"] = "delete" then do
        whole = 0
        if self~atOp("[") then do
          self~next
          self~expectOp("]")
          whole = 1
        end
        operand = self~parseUnary
        return .CppDir~of("node", "delete", "operand", operand, "whole", whole)
      end
      name = t["text"]
      if name = "requires" then do; self~pos -= 1; return self~requiresHere; end
      if self~atOp("("), wordpos(name, "size_t unsigned short") > 0 | self~typeAliases~hasIndex(name) then do      /* size_t(2), uint8_t(x) */
        castType = name; if self~typeAliases~hasIndex(name) then castType = self~typeAliases[name]
        if \self~knownTypes~hasIndex(castType), pos("<", castType) = 0 then do
          castArgs = self~parseArgs
          if castArgs~items = 1 then return .CppDir~of("node", "cast", "type", castType, "operand", castArgs[1])
          return .CppDir~of("node", "literal", "type", castType, "value", 0)
        end
      end
      if self~typeAliases~hasIndex(name), self~atOp("(") | self~atOp("::") then do     /* using Q = F<4>; Q(3) is F<4>(3) */
        target = self~typeAliases[name]; head = left(target, pos("<", target"<") - 1)
        if head \= name, (pos("<", target) > 0 & right(target, 1) = ">") | self~classNames~hasIndex(target), left(target, 9) \= "duration<", pos("clock", target) = 0 then do
          if wordpos(head, "vector map set list deque multimap multiset unordered_map unordered_set array pair tuple optional variant function stack queue priority_queue unique_ptr shared_ptr initializer_list complex bitset span numeric_limits") > 0 then target = "std::" || target
          written = .CppLexer~tokenize(target); written~delete(written~items); self~pos -= 1; self~tokens~delete(self~pos)
          do wi = written~items to 1 by -1; written[wi]["line"] = t["line"]; if self~pos = 1 then self~tokens~insert(written[wi], .nil); else self~tokens~insert(written[wi], self~pos - 1); end
          return self~parsePrimary
        end
      end
      do while self~atOp("::")
        self~next
        name ||= "::" || self~expectId
      end
      if pos("::", name) > 0 then do
        parse var name head "::" more
        if self~typeAliases~hasIndex(head) then if self~typeAliases[head] = "steady_clock" | left(self~typeAliases[head], 9) = "duration<" then name = self~typeAliases[head]"::"more
      end
      if pos("::", name) > 0, left(name, 5) \= "std::", self~atOp("{") | self~atOp("<") then do
        last = substr(name, lastpos(":", name) + 1); head = left(name, pos("::", name) - 1)
        if self~knownTypes~hasIndex(last), \self~knownTypes~hasIndex(head) then name = last
      end
      if self~atOp("<") then do
        /* template args in call: name<T>(...) - try, backtrack */
        save = self~pos
        self~next; startsConst = self~atId("const")
        /* v32: a < b < t[i] is two comparisons; when what follows the < is
           no list of template arguments, go back and read it as an expression */
        args = self~templateArgList
        ok = (args \= .nil)
        if ok & self~atOp(">") then do
          self~next
          if left(changestr("std::", name, ""), 3) = "is_", right(name, 2) \= "_v", self~atOp("("), self~tokens[self~pos + 1]["text"] = ")" then do; self~next; self~next; return .CppDir~of("node", "traitobject", "of", .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)); end
          if self~atOp("(") then return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args, "constArg", startsConst)
          if self~atOp("::") then do
            self~next
            name ||= "::" || self~expectId
            if self~specials~hasIndex(left(name, lastpos("::", name) - 1)) then do while self~atOp("::"); self~next; name ||= "::" || self~expectId; end
            return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)
          end
          if self~concepts~hasIndex(name) then return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)
          if left(name, 5) = "std::", wordpos(substr(name, 6), "integral signed_integral unsigned_integral floating_point same_as convertible_to derived_from input_iterator forward_iterator bidirectional_iterator random_access_iterator contiguous_iterator totally_ordered equality_comparable copyable movable semiregular regular copy_constructible move_constructible default_initializable") > 0 then return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)
          if pos("is_", name) > 0, pos("_v", name) = 0, self~atOp("{") then if self~tokens[self~pos + 1]["text"] = "}" then do; self~next; self~next; return .CppDir~of("node", "traitobject", "of", .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)); end
          if pos("_v", name) > 0 | pos("is_", name) > 0 then return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)
          if self~atOp("{") then do
            self~next
            aggArgs = .array~new
            do while \self~atOp("}")
              aggArgs~append(self~listItem)
              if self~atOp(",") then self~next
            end
            self~expectOp("}")
            return .CppDir~of("node", "aggregate", "type", name || "<" || args~toString("L", ",") || ">", "args", aggArgs)
          end
        end
        self~pos = save
      end
      if self~atOp("{"), wordpos(name, "std::array std::vector std::pair std::tuple std::optional std::set std::deque std::list") > 0 then do      /* what it holds is seen from its values */
        self~next; items = .array~new; do while \self~atOp("}"); items~append(self~listItem); if self~atOp(",") then self~next; end; self~expectOp("}")
        return .CppDir~of("node", "deduced", "name", substr(name, 6), "args", items)
      end
      if self~atOp("("), wordpos(name, "std::size_t std::ptrdiff_t ptrdiff_t") > 0 | self~typeAliases~hasIndex(changestr("std::", name, "")) then do                            /* std::uint8_t(x) */
        whole = self~typeAliases[changestr("std::", name, "")]; if whole = .nil then whole = word("size_t long", 1 + (pos("diff", name) > 0))
        if wordpos(changestr(" ", whole, "_"), "bool char signed_char unsigned_char short unsigned_short int unsigned long unsigned_long size_t double float float80") > 0 then do
          self~next; if self~atOp(")") then do; self~next; return .CppDir~of("node", "literal", "type", "int", "value", 0); end
          expr = self~parseExpression; self~expectOp(")"); return .CppDir~of("node", "cast", "type", whole, "operand", expr)
        end
      end
      if self~atOp("<"), self~varTemplates~items > 0 then if self~varTemplates~hasIndex(substr(name, lastpos(":", name) + 1)) then do                 /* pi<double> */
        self~next; items = .array~new; do while \self~atOp(">"), \self~atOp(">>"); items~append(self~templateText); if self~atOp("...") then self~fail("a pack in the arguments of a variable template - not supported yet"); if self~atOp(",") then self~next; end; self~closeAngle
        return .CppDir~of("node", "varinstance", "name", substr(name, lastpos(":", name) + 1), "templateArgs", items)
      end
      if self~atOp("{") | self~atOp("("), left(name, 5) = "std::", self~typeAliases~hasIndex(substr(name, 6)), pos("<", self~typeAliases[substr(name, 6)]) = 0 then name = substr(name, 6)     /* std::uint64_t{a} */
      if self~atOp("(") | self~atOp("{"), pos("::", name) > 0, self~typeAliases~hasIndex(name) then if self~knownTypes~hasIndex(self~typeAliases[name]) then name = self~typeAliases[name]
      if self~atOp("{"), self~knownTypes~hasIndex(name) | wordpos(name, "int double float float80 bool char long short unsigned size_t string std::string std::size_t std::true_type std::false_type true_type false_type std::errc errc") > 0 then do
        self~next
        aggArgs = .array~new
        do while \self~atOp("}")
          aggArgs~append(self~listItem)
          if self~atOp(",") then self~next
        end
        self~expectOp("}")
        if self~typeAliases~hasIndex(name) then name = self~typeAliases[name]
        return .CppDir~of("node", "aggregate", "type", name, "args", aggArgs)
      end
      return .CppDir~of("node", "name", "name", name, "line", t["line"])
    end
    when t["kind"] = "op" & t["text"] = "{" then do
      initItems = .array~new
      do while \self~atOp("}")
        initItems~append(self~listItem)
        if self~atOp(",") then self~next
      end
      self~expectOp("}")
      return .CppDir~of("node", "initlist", "items", initItems)
    end
    when t["kind"] = "op" & t["text"] = "[" then do
      captures = .array~new
      captureAll = ""
      do while \self~atOp("]")
        if self~atOp("&") then do
          self~next
          if self~peek["kind"] = "id" then captures~append(.CppDir~of("name", self~next["text"], "byRef", 1))
          else captureAll = "&"
        end
        else if self~atOp("=") then do
          self~next
          captureAll = "="
        end
        else do
          capName = self~expectId
          if self~atOp("=") then do
            self~next
            captures~append(.CppDir~of("name", capName, "byRef", 0, "init", self~parseAssign))
          end
          else if capName \= "this" then captures~append(.CppDir~of("name", capName, "byRef", 0))
        end
        if self~atOp(",") then self~next
      end
      self~expectOp("]")
      params = .array~new
      if self~atOp("(") then params = self~parseParams
      if self~atId("mutable") then self~next
      if self~atId("noexcept") then self~next
      returns = "auto"
      if self~atOp("->") then do
        self~next
        returns = self~parseReturnType
      end
      body = self~parseBlock
      return .CppDir~of("node", "lambda", "captures", captures, "captureAll", captureAll, "params", params, "body", body, "returns", returns)
    end
    when t["kind"] = "op" & t["text"] = "(" then do
      folded = self~foldAhead; if folded \= .nil then return folded
      saveFold = self~pos
      if self~peek["kind"] = "id" then do
        packName = self~next["text"]
        if self~atOp("+") | self~atOp("*") then do
          foldOp = self~next["text"]
          if self~atOp("...") then do
            self~next
            foldInit = .nil
            if self~atOp(foldOp) then do
              self~next
              foldInit = self~parseAssign
            end
            self~expectOp(")")
            return .CppDir~of("node", "fold", "name", packName, "op", foldOp, "init", foldInit)
          end
        end
      end
      self~pos = saveFold
      if self~isTypeStart then do
        save = self~pos
        type = self~parseType
        if self~atOp("("), self~tokens[self~pos + 1]["text"] = "*" then do
          self~next
          self~expectOp("*")
          self~expectOp(")")
          innerParams = self~parseParams
          type = "functionptr"
        end
        if self~atOp(")") then do
          self~next
          operand = self~parseUnary
          return .CppDir~of("node", "cast", "type", type, "operand", operand)
        end
        self~pos = save
      end
      expr = self~parseExpression
      self~expectOp(")")
      if expr["node"] = "name" | expr["node"] = "member" then expr["paren"] = 1
      return expr
    end
    otherwise self~fail("unexpected" t["text"])
  end

::method parseEnumerators
  numeric digits 40
  values = .array~new
  do while \self~atOp("}")
    valueName = self~expectId; expr = .nil
    if self~atOp("=") then do; self~next; expr = self~parseAssign; end
    values~append(.CppDir~of("name", valueName, "expr", expr))
    if self~atOp(",") then self~next
  end
  return values
::method foldAhead                         /* after a ( : a fold, or .nil */
  numeric digits 40
  depth = 0; dots = 0
  do ti = self~pos to self~tokens~items
    if self~tokens[ti]["kind"] \= "op" then iterate
    text = self~tokens[ti]["text"]
    if pos(text, "([{") > 0 then depth += 1
    if pos(text, ")]}") > 0 then do; if depth = 0 then leave; depth -= 1; end
    if text = "...", depth = 0 then do; dots = 1; leave; end
    if text = ";" then leave
  end
  if \dots then return .nil
  left = .nil; right = .nil; style = "right"
  if self~atOp("...") then do; self~next; style = "left"; op = self~foldOperator; right = self~parseUnary; end
  else do
    left = self~parseUnary; op = self~foldOperator
    self~expectOp("...")
    if \self~atOp(")") then do; self~foldOperator; right = self~parseUnary; style = "both"; end
  end
  self~expectOp(")")
  return .CppDir~of("node", "fold", "op", op, "left", left, "right", right, "style", style)
::method foldOperator
  numeric digits 40
  op = self~next["text"]
  if op = ">", self~atOp(">") then do; self~next; op = ">>"; end
  if wordpos(op, "+ - * / % ^ & | << >> && || , == != < > <= >=") = 0 then self~fail("a fold with" op "- not supported yet")
  return op

::class CppScope public
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::attribute vars
::attribute parent
::attribute order
::attribute refs                           /* names that are references */
::attribute consts                         /* names of const objects; *name where a pointer points to one */
::method init
  expose vars parent order refs consts
  numeric digits 40
  refs = .directory~new; consts = .directory~new
  use arg parent
  vars = .directory~new
  order = .array~new
  return self
::method lookup
  expose vars parent
  numeric digits 40
  use strict arg name
  if vars~hasIndex(name) then return vars[name]
  if parent \= .nil then return parent~lookup(name)
  return .nil
::method define
  expose vars order
  numeric digits 40
  use strict arg name, value
  if \vars~hasIndex(name) then order~append(name)
  if value~isA(.CppValue) then value~category = 0       /* what has a name is an lvalue */
  vars[name] = value
  return value

::class CppEngine public
::constant module_version "36.0"
::constant module_lastChanged "2026-12-26"
::attribute functions
::attribute classes
::attribute globals
::attribute output
::attribute input
::attribute inputPos
::attribute steps
::attribute stepLimit
::attribute trace
::attribute traceEnabled
::attribute dummyApi
::attribute faultAtStep
::attribute faultKind
::attribute pendingThrow
::attribute pendingTemplateArgs
::attribute typeNodes                     /* what stands in each decltype( ) */
::attribute concepts
::attribute usedSpaces                    /* using namespace a; */
::attribute usedNames                     /* using a::f; */
::attribute lineages                      /* each class with all above it */
::attribute objectConst                   /* of the object whose method is looked for next */
::attribute thisConst                     /* inside f() const */
::attribute lasting                       /* what lives until main is done, in the order it was made */
::attribute registerPass
::attribute unwinding                     /* 1 from a throw to its handler */
::attribute parser
::attribute cutAt                         /* where strtok goes on */
::attribute callNode                      /* the call whose arguments are worked out next */
::attribute hasUnnamed                    /* there are unions or structs without a name inside a class */
::attribute instanceTypes                 /* the types inside each instance of a template */
::attribute timed                         /* the program uses std::chrono */
::attribute clock                         /* its time in nanoseconds, moved by steps and by sleep_for */
::attribute argNodes                      /* the last arguments worked out, and the expressions they came from */
::attribute enumTypes                     /* each enum and the type it is kept in */
::attribute givenBindings                 /* for the object that is made next */
::attribute wholeStd                      /* using namespace std */
::attribute writeLedger
::attribute methodStack
::attribute sinks
::attribute callDepth
::attribute heap
::attribute threadCount
::attribute lastWriterByWhere
::attribute eventId
::attribute statics
::attribute dummyFiles
::attribute modifiedNames
::attribute coutStream
::attribute ownLogic                      /* has the program an operator && or || of its own? */
::attribute keyCount
::attribute library
::attribute heapKind                       /* new or new[], by the cells that it made */
::attribute pendingFor                     /* the function that pendingTemplateArgs were written for */
::attribute nestedIn                       /* the exception that std::throw_with_nested put into this one */
::attribute rawOf                          /* memory without objects: by its array of cells */
::attribute asking                         /* only a question about the type of a call */
::attribute virtualNames                   /* the classes that are virtual bases, and those that are plain ones */
::attribute outerOf                        /* the class around a class */
::attribute typeSpaces                    /* the namespace of a class or an enum */
::attribute objectCategory                /* of the object that a method is called on */
::attribute outsideInits                  /* template<class T> int C<T>::n = 0; */
::attribute staticOwners
::attribute constantLists                 /* the names in a type like array<int,N> that may be constants */
::attribute cinStream
::attribute cinFailed
::attribute errorOutput                   /* what went to std::cerr */
::attribute generatorValues
::attribute recording
::attribute snapshots
::attribute readLedger
::attribute overrides
::attribute currentLine
::attribute stopAt
::attribute allocCount
::attribute failAllocAt
::attribute frameScopes
::attribute activeScopes
::attribute digester
::attribute currentException
::attribute currentNamespace
::attribute currentDtorClass
::attribute staticDepth
::attribute bindingStack
::attribute pendingBindings
::attribute temps                           /* cells that end with the full expression */
::attribute returnType                      /* of the function that runs */
::attribute watchedTypes
::attribute closures                        /* the lambdas that stand for a comparison in a type */
::attribute orderKinds
::attribute friendNow                       /* the class whose friend, written inside it, runs */
::attribute returnName                      /* the one local variable it returns, built in place, or "" */
::attribute phaseObject                    /* the object being made or destroyed */
::attribute preserveReturn
::method init
  expose givenBindings functions classes globals output input inputPos steps stepLimit trace traceEnabled dummyApi faultAtStep faultKind pendingThrow writeLedger methodStack sinks callDepth heap threadCount lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues pendingTemplateArgs recording snapshots readLedger overrides currentLine stopAt allocCount failAllocAt formatBase formatFill frameScopes activeScopes digester formatBool formatAlign formatUpper currentException currentNamespace
  numeric digits 40
  functions = .directory~new
  classes = .directory~new
  globals = .CppScope~new(.nil)
  output = ""
  input = ""
  inputPos = 1
  steps = 0
  stepLimit = 10000000
  trace = .array~new
  traceEnabled = 0
  dummyApi = .directory~new
  faultAtStep = 0
  faultKind = ""
  pendingThrow = .nil
  self~library = .nil; self~heapKind = .identityTable~new; self~pendingFor = ""; self~virtualNames = .directory~new; self~nestedIn = .identityTable~new; self~rawOf = .identityTable~new; self~asking = 0; self~outerOf = .directory~new; self~ownLogic = 0; self~keyCount = 1; self~typeSpaces = .directory~new; self~objectCategory = 0; self~outsideInits = .directory~new; self~staticOwners = .directory~new; self~constantLists = .directory~new; self~coutStream = .CppStream~new; self~cinStream = .CppStream~new; self~cinFailed = 0; self~errorOutput = ""
  self~lineages = .directory~new; self~objectConst = 0; self~thisConst = 0; self~lasting = .array~new; self~registerPass = 0
  pendingTemplateArgs = .nil; givenBindings = .nil
  wholeStd = 0
  writeLedger = .array~new
  methodStack = .array~new
  sinks = .directory~new
  callDepth = 0
  heap = .directory~new
  threadCount = 0
  lastWriterByWhere = .directory~new
  eventId = 0
  statics = .directory~new
  dummyFiles = .directory~new
  formatWidth = 0
  formatPrecision = 6
  formatFixed = 0
  modifiedNames = .directory~new
  generatorValues = .array~new
  recording = 0
  snapshots = .array~new
  readLedger = .array~new
  overrides = .directory~new
  currentLine = 0
  stopAt = 0
  allocCount = 0
  failAllocAt = 0
  formatBase = 10
  formatFill = " "
  frameScopes = .array~new
  activeScopes = .array~new
  digester = .nil
  self~bindingStack = .array~new
  self~pendingBindings = .nil
  self~temps = .array~new
  self~returnType = ""
  self~returnName = ""
  formatBool = 0
  formatAlign = "right"
  formatUpper = 0
  return self
::method raceReport
  /* Happens-before: a thread's interval is [CREATE, JOIN] in ledger
     order. Two thread writes to one location race only if their
     intervals overlap; sequential create/join pairs are ordered.
     Atomics excluded. */
  expose writeLedger
  numeric digits 40
  createAt = .directory~new
  joinAt = .directory~new
  position = 0
  do entry over writeLedger
    position += 1
    if entry["category"] = "CREATE" then createAt[entry["where"]] = position
    if entry["category"] = "JOIN" then joinAt[entry["where"]] = position
  end
  writersByWhere = .directory~new
  do entry over writeLedger
    if entry["category"] = "WRITE", left(entry["writer"], 7) = "thread:" then do
      where = entry["where"]
      if right(where, 7) = ":atomic" then iterate
      if \writersByWhere~hasIndex(where) then writersByWhere[where] = .directory~new
      writersByWhere[where][entry["writer"]] = 1
    end
  end
  races = .array~new
  do where over writersByWhere
    writerNames = .array~new
    do writerName over writersByWhere[where]
      writerNames~append(writerName)
    end
    raceFound = 0
    do i = 1 to writerNames~items
      do j = i + 1 to writerNames~items
        a = writerNames[i]
        b = writerNames[j]
        aCreate = 0
        aJoin = 999999999
        bCreate = 0
        bJoin = 999999999
        if createAt~hasIndex(a) then aCreate = createAt[a]
        if joinAt~hasIndex(a) then aJoin = joinAt[a]
        if createAt~hasIndex(b) then bCreate = createAt[b]
        if joinAt~hasIndex(b) then bJoin = joinAt[b]
        if aCreate < bJoin & bCreate < aJoin then raceFound = 1
      end
    end
    if raceFound then races~append(.CppDir~of("where", where, "writers", writerNames~items))
  end
  return races
::method registerSink
  /* pen-test sink: dummy api name/arg index/kind command|sql|path|format|html */
  expose sinks
  numeric digits 40
  use strict arg name, argIndex, kind
  sinks[name] = .CppDir~of("arg", argIndex, "kind", kind)
  return self
::method recordWrite
  expose writeLedger methodStack steps lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues pendingTemplateArgs recording snapshots readLedger overrides currentLine stopAt allocCount failAllocAt formatBase formatFill frameScopes activeScopes digester formatBool formatAlign formatUpper currentException
  numeric digits 40
  use strict arg where, oldValue, newValue
  writer = "main"
  if methodStack~items > 0 then writer = methodStack[methodStack~items]
  if left(newValue~type, 7) = "atomic<" then where ||= ":atomic"
  eventId += 1
  previousWriter = ""
  if lastWriterByWhere~hasIndex(where) then previousWriter = lastWriterByWhere[where]
  writeLedger~append(.CppDir~of("id", eventId, "step", steps, "writer", writer, "where", where, -
    "old", oldValue, "new", newValue~shown, "tainted", newValue~tainted, -
    "previousWriter", previousWriter, "category", "WRITE", "line", currentLine))
  lastWriterByWhere[where] = writer || "#" || eventId
  newValue~lastWriter = writer
  return self
::method writesTo
  expose writeLedger
  numeric digits 40
  use strict arg where
  found = .array~new
  do entry over writeLedger
    if entry["where"] = where then found~append(entry)
  end
  return found
::method registerDummy
  /* dummy API: name/arity -> CppValue to return, or "FAIL" to throw */
  expose dummyApi
  numeric digits 40
  use strict arg name, arity, result
  dummyApi[name || "/" || arity] = result
  return self
::method injectFaultAt
  expose faultAtStep faultKind pendingThrow writeLedger methodStack sinks callDepth heap threadCount lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues pendingTemplateArgs recording snapshots readLedger overrides currentLine stopAt allocCount failAllocAt formatBase formatFill frameScopes activeScopes digester formatBool formatAlign formatUpper currentException
  numeric digits 40
  use strict arg step, kind = "throw"
  faultAtStep = step
  faultKind = kind
  return self
::method injectAllocationFailure
  numeric digits 40
  use strict arg ordinal
  self~failAllocAt = ordinal
  return self
::method runTo
  numeric digits 40
  use arg source, stopStep, inputText, overrideDir
  if arg(3, "O") then inputText = ""
  if arg(4, "O") then overrideDir = .directory~new
  self~stopAt = stopStep
  session = self~recordSession(source, inputText, overrideDir)
  self~stopAt = 0
  return session

::method freezeSession
  numeric digits 40
  use strict arg session
  lines = .array~new
  lines~append("schema rexxmas-cpp-freeze/1")
  lines~append("status" session["status"])
  lines~append("steps" session["steps"])
  lines~append("output-hex" c2x(session["output"]))
  do snap over session["snapshots"]
    lines~append("snapshot" snap["step"] snap["line"] snap["function"] snap["node"])
    vars = snap["variables"]
    do varName over vars
      lines~append("variable" snap["step"] vars[varName]["function"] varName vars[varName]["type"] vars[varName]["initialized"] c2x(vars[varName]["value"]) c2x(vars[varName]["fields"]))
    end
  end
  do entry over session["writes"]
    lines~append("write" entry["id"] entry["step"] entry["line"] entry["category"] entry["writer"] entry["where"] c2x(entry["old"]) c2x(entry["new"]))
  end
  do entry over session["reads"]
    lines~append("read" entry["step"] entry["line"] entry["where"] c2x(entry["value"]))
  end
  body = ""
  do line over lines
    body ||= line || "0a"x
  end
  return body || "sha256" self~sha256Hex(body) || "0a"x
::method thawSession
  numeric digits 40
  use strict arg frozen
  digestPos = lastpos("0a"x || "sha256 ", frozen)
  if digestPos = 0 then raise syntax 93.900 additional ("freeze refused: no digest")
  body = left(frozen, digestPos)
  claimed = strip(substr(frozen, digestPos + 8), "B", "20090a0d"x)
  if self~sha256Hex(body) \= claimed then ,
    raise syntax 93.900 additional ("freeze refused: digest mismatch - altered or incomplete")
  if pos("schema rexxmas-cpp-freeze/1", body) = 0 then ,
    raise syntax 93.900 additional ("freeze refused: unknown schema")
  status = ""
  steps = 0
  outputText = ""
  snapshots = 0
  writes = 0
  reads = 0
  do line over body~makeArray("0a"x)
    parse var line kind rest
    select
      when kind = "status" then status = rest
      when kind = "steps" then steps = rest
      when kind = "output-hex" then outputText = x2c(rest)
      when kind = "snapshot" then snapshots += 1
      when kind = "write" then writes += 1
      when kind = "read" then reads += 1
      otherwise nop
    end
  end
  return .CppDir~of("status", status, "steps", steps, "output", outputText, -
    "snapshots", snapshots, "writes", writes, "reads", reads, "digest", claimed)
::method stateAt
  numeric digits 40
  use strict arg session, stepWanted
  do snap over session["snapshots"]
    if snap["step"] = stepWanted then return snap
  end
  raise syntax 93.900 additional ("no snapshot at step" stepWanted)
::method recordSession
  numeric digits 40
  use arg source, inputText, overrideDir
  if arg(2, "O") then inputText = ""
  if arg(3, "O") then overrideDir = .directory~new
  self~recording = 1
  self~steps = 0
  self~writeLedger = .array~new
  self~snapshots = .array~new
  self~readLedger = .array~new
  self~overrides = overrideDir
  signal on syntax name sessionStopped
  runValue = self~run(source, inputText)
  signal off syntax
  self~recording = 0
  return .CppDir~of("status", "finished", "returnValue", runValue, "output", self~output, "steps", self~steps, -
    "snapshots", self~snapshots, "writes", self~writeLedger, "reads", self~readLedger)
  sessionStopped:
    self~recording = 0
    stopMessage = condition("O")~message
    if pos("CPP_STOP", stopMessage) > 0 then ,
      return .CppDir~of("status", "stopped", "step", self~steps, "line", self~currentLine, -
        "output", self~output, "steps", self~steps, "snapshots", self~snapshots, -
        "writes", self~writeLedger, "reads", self~readLedger)
    refusalCode = "REFUSED"
    if pos("division by zero", stopMessage) > 0 then refusalCode = "UB_DIVISION"
    else if pos("out of bounds", stopMessage) > 0 then refusalCode = "OUT_OF_BOUNDS"
    else if pos("uninitialized", stopMessage) > 0 then refusalCode = "UNINITIALIZED"
    else if pos("null", stopMessage) > 0 then refusalCode = "NULL_POINTER"
    else if pos("dangling", stopMessage) > 0 | pos("use after free", stopMessage) > 0 then refusalCode = "DANGLING"
    else if pos("overflow", stopMessage) > 0 then refusalCode = "UB_OVERFLOW"
    else if pos("override refused", stopMessage) > 0 then refusalCode = "OVERRIDE_REFUSED"
    else if pos("parse error", stopMessage) > 0 then refusalCode = "PARSE"
    else if pos("step limit", stopMessage) > 0 then refusalCode = "LIMIT_STEPS"
    else if pos("tainted", stopMessage) > 0 then refusalCode = "TAINT"
    return .CppDir~of("status", "refused", "code", refusalCode, "line", self~currentLine, -
      "sentence", stopMessage, "output", self~output, "steps", self~steps, -
      "snapshots", self~snapshots, "writes", self~writeLedger, "reads", self~readLedger)
::method snapshotVariables
  numeric digits 40
  use arg scope, functionName
  if arg(2, "O") then functionName = "main"
  vars = .directory~new
  chain = .array~new
  cursor = scope
  do while cursor \= .nil
    chain~append(cursor)
    cursor = cursor~parent
  end
  frames = .array~new
  do frame over self~frameScopes
    frames~append(frame)
  end
  do frame over self~activeScopes
    frames~append(frame)
  end
  if frames~items = 0 then frames~append(.CppDir~of("function", functionName, "scope", scope))
  do frame over frames
    frameChain = .array~of(frame["scope"])
    do ci = frameChain~items to 1 by -1
      do varName over frameChain[ci]~vars
        cell = frameChain[ci]~vars[varName]
        if cell~isA(.CppValue) then do
          held = .nil; if \cell~isA(.CppView) then held = cell~value
          fieldText = ""
          if held~isA(.CppObject) then do
            do fieldName over held~fields
              fieldText ||= fieldName || "=" || held~fields[fieldName]~shown || " "
            end
          end
          valueText = cell~shown
          if held~isA(.Array) then do
            valueText = "["
            do elem over held
              if elem~isA(.CppValue) then valueText ||= elem~shown || " "
            end
            valueText = strip(valueText) || "]"
          end
          entry = .CppDir~of("function", frame["function"], "name", varName, "type", cell~type, -
            "value", valueText, "initialized", cell~initialized, "lastWriter", cell~lastWriter, "fields", strip(fieldText))
          vars[frame["function"] || ":" || varName] = entry
          if frame["function"] = functionName then vars[varName] = entry
        end
      end
    end
  end
  return vars
::method snapshotFrames
  numeric digits 40
  frames = .array~new
  do depth = 1 to self~frameScopes~items
    frame = self~frameScopes[depth]
    vars = .directory~new
    scopes = .array~of(frame["scope"])
    do active over self~activeScopes
      if active~hasIndex("depth"), active["depth"] = depth then scopes~append(active["scope"])
    end
    do frameScope over scopes
      do varName over frameScope~vars
        cell = frameScope~vars[varName]
        if cell~isA(.CppValue) then do
          held = .nil; if \cell~isA(.CppView) then held = cell~value
          valueText = cell~shown
          if held~isA(.Array) then do
            valueText = "["
            do elem over held
              if elem~isA(.CppValue) then valueText ||= elem~shown || " "
            end
            valueText = strip(valueText) || "]"
          end
          fieldDir = .directory~new
          if held~isA(.CppObject) then do
            do fieldName over held~fields
              fieldCell = held~fields[fieldName]
              fieldDir[fieldName] = .CppDir~of("name", fieldName, "type", fieldCell~type, "value", fieldCell~shown, "initialized", fieldCell~initialized)
            end
          end
          vars[varName] = .CppDir~of("function", frame["function"], "name", varName, "type", cell~type, -
            "value", valueText, "initialized", cell~initialized, "lastWriter", cell~lastWriter, "fields", fieldDir)
        end
      end
    end
    frames~append(.CppDir~of("function", frame["function"], "depth", depth, "variables", vars))
  end
  return frames
::method run
  expose output functions classes globals steps
  numeric digits 40
  use strict arg source, inputText = ""
  functions = .directory~new
  classes = .directory~new
  globals = .CppScope~new(.nil)
  output = ""
  steps = 0; self~enumTypes = .directory~new; self~argNodes = .nil; self~callNode = .nil; self~unwinding = 0; self~staticDepth = 0; self~temps = .array~new; self~friendNow = .nil; self~closures = .array~new; self~watchedTypes = .directory~new; self~orderKinds = .directory~new; self~returnType = ""; self~returnName = ""
  self~input = inputText; self~wholeStd = pos("using namespace std", source) > 0
  source = self~preprocess(source)
  tokens = .CppLexer~tokenize(source)
  parser = .CppParser~new(tokens)
  self~parser = parser; self~typeNodes = parser~typeNodes; self~concepts = .directory~new; self~usedSpaces = .array~new; self~usedNames = .directory~new
  decls = parser~parseProgram
  self~timed = 0; self~clock = 0; self~instanceTypes = .directory~new; self~hasUnnamed = 0; do key over parser~knownTypes; if left(key, 9) = "unnamed__" then self~hasUnnamed = 1; end; self~cutAt = .nil; do key over parser~knownTypes; if left(key, 9) = "duration<" | key = "steady_clock" then self~timed = 1; end
  if parser~specials~items > 0 then do
    classes = .CppClasses~new; classes~engine = self
    do name over parser~specials; found = 0; do one over parser~specials[name]; if one["isClass"], one["parts"] = .nil then found = 1; end
      if \found then raise syntax 93.900 additional ("specialisations of" name || ", whose own declaration is inside a class or missing - not supported yet")
    end
  end
  self~coutStream = .CppStream~new; self~cinStream = .CppStream~new; self~cinFailed = 0; self~errorOutput = ""
  self~virtualNames = .directory~new; self~outerOf = .directory~new; do key over parser~typeAliases; if left(key, 1) = "?" then self~outerOf[substr(key, 2)] = parser~typeAliases[key]; end
  self~outsideInits = .directory~new; self~staticOwners = .directory~new; self~constantLists = .directory~new; self~lineages = .directory~new; self~callDepth = 0; self~typeSpaces = .directory~new
  self~lasting = .array~new; self~registerPass = 1                          /* the functions first: a global may call one that stands below it */
  do d over decls
    self~registerDecl(d, "")
  end
  self~registerPass = 2
  do d over decls
    self~registerDecl(d, "")
  end
  self~registerPass = 0
  self~ownLogic = 0; do key over functions; if right(key, 12) = "operator&&/2" | right(key, 12) = "operator||/2" then self~ownLogic = 1; end
  exitValue = self~runMain
  do li = self~lasting~items to 1 by -1; self~endValue(self~lasting[li]); end
  return exitValue
::method preprocess
  numeric digits 40
  use strict arg source
  lines = source~makeArray("0a"x)
  out = ""
  macros = .directory~new
  fnMacros = .directory~new
  condStack = .array~new
  active = 1
  do line over lines
    trimmed = strip(line)
    if left(trimmed, 6) = "#ifdef" | left(trimmed, 7) = "#ifndef" then do
      negate = left(trimmed, 7) = "#ifndef"
      parse var trimmed . name .
      defined = macros~hasIndex(name) | fnMacros~hasIndex(name)
      if negate then defined = \defined
      condStack~append(.CppDir~of("parent", active, "taken", defined))
      active = active & defined
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 3) = "#if" & left(trimmed, 6) \= "#ifdef" then do
      expr = strip(substr(trimmed, 4))
      if left(expr, 8) = "defined(" then do
        parse var expr "defined(" defName ")"
        if macros~hasIndex(defName) | fnMacros~hasIndex(defName) then expr = "1"
        else expr = "0"
      end
      do name over macros
        expr = self~expandMacro(expr, name, macros[name])
      end
      value = 0
      if datatype(expr, "N") then value = expr + 0
      condStack~append(.CppDir~of("parent", active, "taken", value \= 0))
      active = active & (value \= 0)
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 5) = "#else" then do
      top = condStack[condStack~items]
      active = top["parent"] & \top["taken"]
      top["taken"] = 1
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 6) = "#endif" then do
      top = condStack[condStack~items]
      condStack~delete(condStack~items)
      active = top["parent"]
      out ||= "0a"x
      iterate
    end
    if \active then do
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 8) = "#include" then do
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 7) = "#define" then do
      rest = strip(substr(trimmed, 8))
      parse var rest name value
      if pos("(", name) > 0 then do
        parse var name fnName "(" params ")"
        fnMacros[fnName] = .CppDir~of("params", params~makeArray(","), "body", strip(value))
      end
      else macros[name] = strip(value)
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 6) = "#undef" then do
      rest = strip(substr(trimmed, 7))
      parse var rest name .
      macros~remove(name)
      fnMacros~remove(name)
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 1) = "#" then do
      out ||= "0a"x
      iterate
    end
    do 10
      changed = 0
      do name over fnMacros
        expanded = self~expandFnMacro(line, name, fnMacros[name])
        if expanded \= line then changed = 1
        line = expanded
      end
      do name over macros
        expanded = self~expandMacro(line, name, macros[name])
        if expanded \= line then changed = 1
        line = expanded
      end
      if \changed then leave
    end
    out ||= line || "0a"x
  end
  return out
::method expandFnMacro
  numeric digits 40
  use strict arg line, name, macro
  out = ""
  i = 1
  do while i <= length(line)
    if substr(line, i, length(name)) = name, substr(line, i + length(name), 1) = "(" then do
      depth = 0
      j = i + length(name)
      argText = ""
      do while j <= length(line)
        ch = substr(line, j, 1)
        if ch = "(" then depth += 1
        if ch = ")" then depth -= 1
        if depth = 0 then leave
        if depth > 1 | ch \= "(" then argText ||= ch
        j += 1
      end
      args = argText~makeArray(",")
      body = macro["body"]
      do pi = 1 to macro["params"]~items
        param = strip(macro["params"][pi])
        arg = ""
        if pi <= args~items then arg = strip(args[pi])
        body = self~expandMacro(body, param, "(" || arg || ")")
      end
      out ||= body
      i = j + 1
      iterate
    end
    out ||= substr(line, i, 1)
    i += 1
  end
  return out
::method expandMacro
  numeric digits 40
  use strict arg line, name, value
  out = ""
  i = 1
  do while i <= length(line)
    if substr(line, i, length(name)) = name then do
      before = ""
      if i > 1 then before = substr(line, i - 1, 1)
      after = substr(line, i + length(name), 1)
      if pos(before, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & ,
         pos(after, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then do
        out ||= value
        i += length(name)
        iterate
      end
    end
    out ||= substr(line, i, 1)
    i += 1
  end
  return out
::method registerDecl
  expose functions classes globals
  numeric digits 40
  use strict arg decl, prefix
  if self~registerPass = 1, wordpos(decl["node"], "function namespace") = 0 then return
  if self~registerPass = 2, decl["node"] = "function" then return
  select
    when decl["node"] = "function" then do
      decl["namespace"] = prefix
      key = prefix || decl["name"] || "/" || decl["params"]~items
      if \functions~hasIndex(key) then functions[key] = .array~new
      functions[key]~append(decl)
    end
    when decl["node"] = "guide" then self~checkGuide(decl)
    when decl["node"] = "usespace" then self~usedSpaces~append(decl["name"])
    when decl["node"] = "usename" then self~usedNames[decl["name"]] = decl["full"]
    when decl["node"] = "concept" then self~concepts[decl["name"]] = decl
    when decl["node"] = "class" then do
      if classes~hasIndex(decl["name"]), classes[decl["name"]] \== decl then raise syntax 93.900 additional ("two classes with the name" decl["name"] "- not supported yet")
      if self~parser~specials~items > 0 then self~namedBases(decl)
      classes[decl["name"]] = decl; if prefix \= "" then self~typeSpaces[decl["name"]] = prefix
      self~lineages = .directory~new; self~staticOwners = .directory~new
      self~ownConstants(decl); self~constantLists = .directory~new
      self~checkBases(decl)
      do m over decl["members"]
        m["owner"] = decl["name"]
        if m["node"] = "friend" then m["decl"]["friendOf"] = decl["name"]
        if m["node"] = "friend" then do; kept = self~registerPass; self~registerPass = 0; self~registerDecl(m["decl"], prefix); self~registerPass = kept; end
        if m["node"] = "nested" then do
          if m["decl"]["node"] = "class" then self~outerOf[m["decl"]["name"]] = decl["name"]
          if m["decl"]["node"] = "class", classes~hasIndex(m["name"]) then raise syntax 93.900 additional ("two types with the name" m["name"] "inside classes - not supported yet")
          if m["decl"]["node"] = "enum" then self~defineEnum(m["decl"], globals, decl["name"] || "::", globals)
          else self~registerDecl(m["decl"], prefix)
        end
      end
    end
    when decl["node"] = "outside" then do
      if \classes~hasIndex(decl["class"]) then raise syntax 93.900 additional ("a member of the unknown class" decl["class"])
      given = decl["member"]; members = classes[decl["class"]]["members"]
      wanted = given["name"]; if given["node"] = "dtor" then wanted = "~" || wanted
      do m over members                                          /* defaults, virtual and static are said inside the class */
        if m["node"] \= "declared" then iterate
        if m["name"] \= wanted | m["params"]~items \= given["params"]~items then iterate
        if given["node"] = "method", m["const"] \== given["const"] then iterate
        if given["node"] = "method" then do; given["virtual"] = m["virtual"]; given["static"] = m["static"]; end
        do pi = 1 to given["params"]~items; if given["params"][pi]["default"] = .nil then given["params"][pi]["default"] = m["params"][pi]["default"]; end
      end
      given["owner"] = decl["class"]
      members~append(given)
    end
    when decl["node"] = "namespace" then do
      do d over decl["body"]
        if decl["name"] = "" then self~registerDecl(d, prefix)
        else self~registerDecl(d, prefix || decl["name"] || "::")
      end
    end
    when decl["node"] = "staticmember" then do
      if classes~hasIndex(decl["class"]) then if classes[decl["class"]]~hasIndex("templateParams") then if classes[decl["class"]]["templateParams"]~items > 0 then do; self~outsideInits[decl["class"] || "::" || decl["member"]] = decl; return; end
      value = self~defaultValue(decl["type"])
      if decl["init"] \= .nil then value = self~convert(self~eval(decl["init"], globals, .nil), decl["type"])
      globals~define(decl["class"] || "::" || decl["member"], value)
    end
    when decl["node"] = "lasting" then do
      own = .CppScope~new(globals); stmt = decl["stmt"]
      if stmt["node"] = "block" then list = stmt["stmts"]; else list = .array~of(stmt)
      savedSpace = self~currentNamespace; self~currentNamespace = prefix
      do one over list
        if one["node"] \= "decl" then raise syntax 93.900 additional ("a statement outside every function - does not compile")
        parse value one["name"] with inClass "::" .
        if pos("::", one["name"]) > 0, self~classes~hasIndex(inClass) then if self~classes[inClass]~hasIndex("templateParams") then do; self~outsideInits[one["name"]] = one; iterate; end
        if one["static"] = 1 then one["static"] = 0
        mark = self~temps~items; self~modifiedNames = .directory~new
        signal = self~exec(one, own, .nil)
        if signal["kind"] = "throw" then do; self~pendingThrow = signal["value"]; raise syntax 93.900 additional ("CPP_THROW"); end
        self~endTemporaries(mark)
        cell = own~vars[one["name"]]
        if \own~refs~hasIndex(one["name"]) then do; self~zeroed(cell); self~lasting~append(cell); end
        globals~define(prefix || one["name"], cell); own~vars~remove(one["name"])
        if one["const"] = 1 then globals~consts[prefix || one["name"]] = 1
      end
      self~currentNamespace = savedSpace
    end
    when decl["node"] = "global" then do
      if decl~hasIndex("arraySize"), decl["arraySize"] \= .nil then do
        size = self~eval(decl["arraySize"], globals, .nil)~value
        cells = .array~new
        if decl~hasIndex("arraySize2"), decl["arraySize2"] \= .nil then do
          size2 = self~eval(decl["arraySize2"], globals, .nil)~value
          do i = 1 to size
            row = .array~new
            do j = 1 to size2
              row~append(self~defaultValue(decl["type"]))
            end
            cells~append(.CppValue~new(decl["type"] || "[]", row))
          end
          globals~define(prefix || decl["name"], .CppValue~new(decl["type"] || "[][]", cells))
        end
        else do
          do i = 1 to size
            cells~append(self~defaultValue(decl["type"]))
          end
          globals~define(prefix || decl["name"], .CppValue~new(decl["type"] || "[]", cells))
        end
      end
      else if self~classes~hasIndex(decl["type"]) then do
        object = self~construct(decl["type"], .array~new)
        do fieldName over object~value~fields
          object~value~fields[fieldName]~initialized = 1
        end
        globals~define(prefix || decl["name"], object)
      end
      else do
        value = self~defaultValue(decl["type"])
        if decl["init"] \= .nil then value = self~eval(decl["init"], globals, .nil)
        globals~define(prefix || decl["name"], self~convert(value, decl["type"]))
      end
    end
    when decl["node"] = "enum" then do
      self~defineEnum(decl, globals, prefix, globals)
    end
    otherwise nop
  end
::method defaultValue
  expose classes
  numeric digits 40
  use strict arg type
  type = self~boundType(type)
  bare = type; if left(bare, 5) = "std::" then bare = substr(bare, 6)
  if pos("<", bare) > 0, wordpos(left(bare, pos("<", bare) - 1), self~FUNCTORS) > 0, \self~classes~hasIndex(left(bare, pos("<", bare) - 1)) then return .CppValue~new("comparator", left(bare, pos("<", bare) - 1))
  if pos("?", type) > 0 then raise syntax 93.900 additional ("the template argument" substr(type, pos("?", type) + 1) "is not known here - not supported yet")
  select
    when left(bare, 9) = "duration<" | left(bare, 11) = "time_point<" then return .CppValue~new(bare, 0)
    when bare = "errc" then return .CppValue~new("errc", 0)
    when left(bare, 5) = "hash<", \self~isSpecial("hash") then return .CppValue~new("stdhash", self~typeParts(bare)[1])
    when wordpos(type, "int size_t unsigned short") > 0 | type = "long" | type = "long long" | type = "unsigned long" | type = "unsigned short" | type = "unsigned char" | type = "signed char" then return .CppValue~new(type, 0)
    when cppWidth(type) > 0 then return .CppValue~new(type, 0)
    when type = "bool" then return .CppValue~new("bool", 0)
    when type = "string" then return .CppValue~new("string", "")
    when bare = "string_view" then return .CppView~new
    when type = "char" then return .CppValue~new("char", 0)
    when left(type, 7) = "vector<" | left(type, 15) = "inplace_vector<" | left(type, 5) = "hive<" | left(type, 5) = "simd<" then return .CppValue~new(type, .array~new)
    when left(type, 14) = "unordered_map<" | left(type, 14) = "unordered_set<" then return .CppValue~new(type, self~hashTable(type))
    when left(type, 9) = "multimap<" | left(type, 9) = "multiset<" then return .CppValue~new(type, .array~new)
    when left(type, 4) = "map<" | left(type, 9) = "flat_map<" then return .CppValue~new(type, .directory~new)
    when left(type, 6) = "deque<" | left(type, 5) = "list<" then return .CppValue~new(type, .array~new)
    when left(type, 9) = "function<" then return .CppValue~new(type, .nil)
    when left(type, 8) = "variant<" then do; first = self~typeParts(type)[1]; if self~classes~hasIndex(first) then return .CppValue~new(type, self~construct(first, .array~new)); return .CppValue~new(type, self~defaultValue(first)); end
    when type = "exception_ptr" | type = "std::exception_ptr" then return .CppValue~new("exception_ptr", .nil)
    when type = "nullptr_t" | type = "std::nullptr_t" then return .CppValue~new("nullptr", 0)
    when type = "monostate" | type = "std::monostate" then return .CppValue~new("monostate", 0)
    when type = "any" then return .CppValue~new("any", .nil)
    when left(type, 15) = "priority_queue<" | left(type, 6) = "stack<" | left(type, 6) = "queue<" then return .CppValue~new(type, .array~new)
    when left(type, 7) = "bitset<" then return .CppValue~new(type, 0)
    when left(type, 8) = "complex<" then return .CppValue~new(type, .array~of(.CppValue~new("double", 0), .CppValue~new("double", 0)))
    when left(type, 7) = "future<" then return .CppValue~new(type, .nil)
    when type = "regex" then return .CppValue~new("regex", "")
    when left(type, 6) = "array<" & right(type, 1) = ">" then do
      cut = lastpos(",", type); cells = .array~new
      if cut = 0 then raise syntax 93.900 additional (type "- does not compile")
      if \datatype(strip(substr(type, cut + 1, length(type) - cut - 1)), "W") then raise syntax 93.900 additional ("the size of" type "is not known here - not supported yet")
      do strip(substr(type, cut + 1, length(type) - cut - 1))
        cells~append(self~defaultValue(strip(substr(type, 7, cut - 7))))
      end
      return .CppValue~new(type, cells)
    end
    when left(type, 4) = "set<" then return .CppValue~new(type, .directory~new)
    when left(type, 11) = "unique_ptr<" | left(type, 11) = "shared_ptr<" then return .CppValue~new(type, .nil)
    when type = "mutex" then return .CppValue~new("mutex", .CppDir~of("locked", 0, "owner", ""))
    when type = "stringstream" | type = "ostringstream" | type = "istringstream" then return .CppValue~new("stringstream", "")
    when type = "thread" then return .CppValue~new("thread", .nil)
    when left(type, 14) = "unordered_set<" | left(type, 4) = "set<" | left(type, 4) = "map<" then return .CppValue~new(type, .directory~new)
    when left(type, 9) = "optional<" then return .CppValue~new(type, .nil)
    when left(type, 7) = "atomic<" then return .CppValue~new(type, 0)
    when left(type, 5) = "pair<" then do
      parts = self~typeParts(type); both = .CppObject~new("pair")
      both~fields["first"] = self~defaultValue(parts[1]); both~fields["second"] = self~defaultValue(parts[2])
      return .CppValue~new("pair", both)
    end
    when left(type, 6) = "tuple<" then do
      made = .array~new; do part over self~typeParts(type); made~append(self~defaultValue(part)); end
      return .CppValue~new(type, made)
    end
    when type = "functionptr[]" then do
      slots = .array~new
      do i = 1 to 8
        slots~append(.CppValue~new("functionptr", .nil))
      end
      return .CppValue~new(type, slots)
    end
    when right(type, 2) = "[]" then return .CppValue~new(type, .array~new)
    when right(type, 1) = "*" then return .CppValue~new(type, .nil)
    when classes~hasIndex(type) then return self~valueInit(type)
    otherwise return .CppValue~new(type, 0)
  end
::method valueInit                         /* T(): zero first, unless the class has a default constructor of its own */
  numeric digits 40
  use strict arg type
  made = self~construct(type, .array~new); class = type; if made~value~isA(.CppObject) then class = made~value~className
  if \self~ownDefault(class) then self~zeroAll(made)
  return made
::method ownDefault
  numeric digits 40
  use strict arg class
  if \self~classes~hasIndex(class) then return 0
  do m over self~classes[class]["members"]
    if m["node"] \= "ctor" | m["defaulted"] = 1 then iterate
    all = 1; do p over m["params"]; if p["default"] = .nil, p["type"] \= "pack" then all = 0; end
    if all then return 1
  end
  return 0
::method zeroAll                           /* whatever has no value yet, all the way down */
  numeric digits 40
  use strict arg cell
  if \cell~isA(.CppValue) | cell~isA(.CppView) then return
  held = cell~value
  if held~isA(.CppObject) then do name over held~fields; self~zeroAll(held~fields[name]); end
  else if held~isA(.Array), right(cell~type, 2) = "[]" | left(cell~type, 6) = "array<" then do; do elem over held; self~zeroAll(elem); end; cell~initialized = 1; end
  else if \cell~initialized then do; cell~initialized = 1; if held == "" & cell~type \= "string" then cell~value = 0; end
::method defaultInit                       /* T x; : members without a value have none */
  numeric digits 40
  use strict arg type
  type = self~boundType(type); if left(type, 5) = "std::" then type = substr(type, 6)
  if self~classes~hasIndex(type) then return self~construct(type, .array~new)
  return self~defaultValue(type)
::method construct
  numeric digits 40
  use strict arg className, args, bare = 0       /* bare: the members, and no constructor yet */
  if pos("<", className) = 0, \bare, args~items > 0 then className = self~withDeduced(className, args)
  if left(className, 9) = "duration<" then do; if args~items = 0 then return .CppValue~new(className, 0); return self~toDuration(args[1], className, 5); end
  if pos("<", className) > 0, \self~classes~hasIndex(left(className, pos("<", className) - 1)) then do      /* of the library, with ( ) */
    head = left(className, pos("<", className) - 1)
    if args~items = 0, wordpos(head, "pair tuple map set unordered_map unordered_set multimap multiset") > 0 then return self~defaultValue(className)
    if wordpos(head, "multimap multiset") > 0 then do
      if args~items = 1 then return self~elementFrom(args[1], className)
      from = self~asIterator(args[1]); upto = self~asIterator(args[2]); if from~type \= ".iterator" | upto~type \= ".iterator" | args~items \= 2 then raise syntax 93.900 additional ("a" head "made like this - not supported yet")
      made = self~defaultValue(className); do item over self~rangeItems(from, upto); self~multiInsert(made, self~named(item)); end
      return made
    end
    if wordpos(head, "pair tuple") > 0 then do
      if args~items = 1 then return self~elementFrom(args[1], className)
      return self~elementFrom(.CppValue~new("initlist", args), className)
    end
    if wordpos(head, "map set unordered_map unordered_set") > 0 then do
      if args~items = 1, left(args[1]~type, length(head) + 1) = head"<" then return self~place(args[1], "auto")
      if args~items = 2 then do
        from = self~asIterator(args[1]); to = self~asIterator(args[2])
        if from~type = ".iterator", to~type = ".iterator" then return self~containerFrom(self~rangeItems(from, to), className, 0)
      end
      raise syntax 93.900 additional ("a" head "made like this - not supported yet")
    end
  end
  around = .nil; if self~callDepth > 0 then around = self~bindingStack[self~callDepth]
  own = around                                   /* a class inside Tree<K,V> knows K and V; Mat inside Mat<2,3> is Mat<2,3> */
  if pos("<", className) > 0 then if self~parser~specials~hasIndex(left(className, pos("<", className) - 1)) then className = self~wholeName(className)
  if pos("<", className) > 0 then own = self~classBindings(className)
  else if self~givenBindings \= .nil then do; own = self~givenBindings; self~givenBindings = .nil; end
  if own = .nil then return self~constructBody(className, args, bare, .nil)
  self~callDepth += 1; self~bindingStack[self~callDepth] = own
  made = self~constructBody(className, args, bare, own)
  self~callDepth -= 1
  return made
::method constructBody
  expose classes
  numeric digits 40
  use strict arg className, args, bare, ownBindings
  decl = classes[className]
  if decl = .nil, pos("<", className) > 0 then do
    baseName = left(className, pos("<", className) - 1)
    decl = classes[baseName]
    if decl \= .nil then do
      /* instantiate: substitute template param types in fields */
      inst = .CppDir~of("node", "class", "kind", decl["kind"], "name", className, "members", decl["members"], "base", decl["base"], "bases", decl["bases"], "baseTypes", decl["baseTypes"])
      classes[className] = inst
      decl = inst
    end
  end
  if decl = .nil then raise syntax 93.900 additional ("unknown class" className)
  object = .CppObject~new(className)
  object~typeBindings = ownBindings
  do bi = 1 to decl["bases"]~items
    if \classes~hasIndex(decl["bases"][bi]) then iterate
    baseValue = self~construct(self~boundType(decl["baseTypes"][bi]), .array~new, 1)
    do fieldName over baseValue~value~fields
      object~fields[fieldName] = baseValue~value~fields[fieldName]
    end
  end
  do m over decl["members"]
    if m["node"] = "field", \(m~hasIndex("static") & m["static"]) then do
      if decl["kind"] = "union" then do
        if object~fields~items = 0 then do
          shared = .CppValue~new("int", 0)
          shared~initialized = 0
          object~fields[m["name"]] = shared
        end
        else do
          do existingName over object~fields
            object~fields[m["name"]] = object~fields[existingName]
            leave
          end
        end
      end
      else if right(m["type"], 2) = "[]" then do
        elemType = left(m["type"], length(m["type"]) - 2)
        size = 0
        if m["type"] = "functionptr[]" then size = 8
        if m~hasIndex("arraySize"), m["arraySize"] \= .nil then do
          size = self~eval(m["arraySize"], self~globals, object)~value
          if \datatype(size, "W") then raise syntax 93.900 additional ("the size of the array" m["name"] "is not a whole constant - refused")
          if m~hasIndex("arraySize2"), m["arraySize2"] \= .nil then size2 = self~eval(m["arraySize2"], self~globals, object)~value
        end
        cells = .array~new
        do ci = 1 to size
          if right(elemType, 2) = "[]", m~hasIndex("arraySize2"), m["arraySize2"] \= .nil then do
            row = .array~new
            do rj = 1 to size2
              cell = self~defaultInit(left(elemType, length(elemType) - 2))
              cell~initialized = 0
              row~append(cell)
            end
            cells~append(.CppValue~new(elemType, row))
          end
          else do
            cell = self~defaultInit(elemType)
            cell~initialized = 0
            cells~append(cell)
          end
        end
        object~fields[m["name"]] = .CppValue~new(self~boundType(m["type"]), cells)
      end
      else do
        if classes~hasIndex(m["type"]) then value = self~construct(m["type"], .array~new, 1)   /* its constructor comes with ours */
        else value = self~defaultValue(m["type"])
        if wordpos(m["type"], "int long double float float80 bool char") > 0 then value~initialized = 0
        object~fields[m["name"]] = value
      end
    end
  end
  if \bare, args~items = 1 then do                       /* a copy or a move: no member initialiser runs */
    if args[1]~value~isA(.CppObject), self~classIsA(args[1]~value~className, className) then do
      self~initialise(className, args, object)
      return .CppValue~new(className, object)
    end
  end
  if bare then return .CppValue~new(className, object)
  self~initialise(className, args, object)
  return .CppValue~new(className, object)
::method fitness                           /* how well do these parameters take these arguments? */
  numeric digits 40
  use strict arg params, args
  score = 0
  do ai = 1 to min(args~items, params~items)
    pType = strip(strip(params[ai]["type"], "T", "&")); aType = args[ai]~type
    if left(pType, 5) = "std::" then pType = substr(pType, 6); if left(aType, 5) = "std::" then aType = substr(aType, 6)
    if right(params[ai]["type"], 2) = "&&", params[ai]["forwarding"] \= 1 then do
      if self~categoryOf(args, ai) > 0 then score += 1; else score -= 500
    end
    if aType = "initlist" | args[ai]~braced = 1, pos("<", pType) > 0 then do
      fits = self~listFits(args[ai], pType); if fits < 0 then do; score -= 500; iterate; end
      if fits > 0 then do; score += 4; iterate; end
    end
    isObject = args[ai]~value~isA(.CppObject) & pos("pair", aType) \= 1
    if isObject, wordpos(pType, "true_type false_type") > 0 then do                          /* std::is_x<T>{} and classes made from std::true_type */
      truth = self~truthAbove(args[ai]~value~className); if truth = .nil then score -= 500; else if truth~value = (pType = "true_type") then score += 5; else score -= 500
      iterate
    end
    if right(params[ai]["type"], 1) = "&", right(params[ai]["type"], 2) \= "&&" then do                 /* T& takes no temporary, no const and nothing of another type */
      if params[ai]["const"] = 1 then do; if self~bindsTo(args, ai) = 0 then score -= 0.5; end
      else if self~bindsTo(args, ai) = 1 then score -= 500
      else if \args[ai]~value~isA(.CppObject), self~classes~hasIndex(pType) then score -= 500
      else if pType \= aType, self~isNumber(args[ai]), self~numberOf(pType)~type \= "void", \self~sameNumber(pType, aType) then score -= 500
    end
    whole = "|bool|char|signed char|unsigned char|short|unsigned short|int|unsigned|long|unsigned long|long long|size_t|"
    select
      when aType = "nullptr" then do; if pType = "nullptr_t" | pType = "std::nullptr_t" then score += 6; else if right(pType, 1) = "*" | self~isSmart(pType) then score += 2; else score -= 100; end
      when aType = "string" & args[ai]~isLiteral then do
        if pType = "char*" then score += 4; else if pType = "string" | pType = "string_view" then score += 2; else if pType = "auto" then score += 1; else score -= 20
      end
      when left(pType, 16) = "initializer_list" | left(pType, 21) = "std::initializer_list" then do; if aType = "initlist" then score += 6; else score -= 100; end
      when pType = aType then score += 4
      when pos("<", aType) > 0 & right(aType, 1) = ">" & (pos("|"pType"|", "|bool|char|signed char|unsigned char|short|unsigned short|int|unsigned|long|unsigned long|long long|size_t|double|float|float80|string|string_view|") > 0 | right(pType, 1) = "*") & (pType \= "bool" | pos("_ptr<", aType) = 0) then score -= 100
      when isObject \= self~classes~hasIndex(pType) then score -= 9
      when isObject, args[ai]~value~className \== pType, self~classes~hasIndex(args[ai]~value~className) then do                 /* two classes: made from it, converted, or not at all */
        if self~classIsA(args[ai]~value~className, pType) then score += 2
        else if self~convertsInto(args[ai]~value~className, pType) then score -= 9
        else score -= 500
      end
      when (pType = "string") \= (aType = "string" | aType = "char*" | aType = "char[]") then score -= 9
      when pos("|"pType"|", whole) > 0 & pos("|"aType"|", whole) > 0 then do
        if pType = "int", self~promotedType(aType) = "int" then score += 3; else score += 1
      end
      when pType = "double" & aType = "float" then score += 3
      when cppWidth(pType) > 0 then score += 1
      otherwise nop
    end
  end
  return score
::method hasConstructor
  numeric digits 40
  use strict arg className
  if \self~classes~hasIndex(className) then return 0
  do m over self~classes[className]["members"]; if m["node"] = "ctor" then return 1; end
  return 0
::method initialise                        /* the constructor of this class, and those above it, on this object */
  numeric digits 40
  use strict arg className, args, object
  if \self~classes~hasIndex(className) then return
  self~pendingTemplateArgs = .nil; decl = self~classes[className]; chosen = .nil; best = -1
  if args~items = 1, args[1]~value~isA(.CppObject) then do
    greedy = .nil; if self~classIsA(args[1]~value~className, className) then greedy = self~greedyConstructor(decl, args, object)
    if greedy \= .nil then do; self~invokeConstructor(greedy, args, object, className); return; end
    if self~classIsA(args[1]~value~className, className) then do
      chosen = self~copyConstructor(className, self~categoryOf(args, 1))
      if chosen \= .nil then self~invokeConstructor(chosen, args, object, className)
      else self~memberwise(className, args[1], object, self~categoryOf(args, 1) > 0 & self~movesByMember(className))
      return
    end
  end
  do m over decl["members"]
    if m["node"] \= "ctor" then iterate
    packed = 0; if m["params"]~items > 0 then packed = m["params"][m["params"]~items]["type"] = "pack"
    if m["params"]~items < args~items, \packed then iterate
    fits = 1
    do pi = args~items + 1 to m["params"]~items - packed; if m["params"][pi]["default"] = .nil then fits = 0; end
    if \fits then iterate
    if args~items = 1, strip(strip(m["params"][1]["type"], "T", "&")) = className then iterate       /* a copy of what is not one of these */
    if packed then score = self~fitOf(m, m["params"]~section(1, m["params"]~items - 1), args, object~typeBindings) - 1
    else score = self~fitOf(m, m["params"], args, object~typeBindings)
    if score < -50 then iterate
    if m["requires"]~isA(.Array) then do; if \m~hasIndex("templateParams") then if \self~constraintsHold(m, args) then iterate; score += 0.1 * m["requires"]~items; end
    if score > best | chosen = .nil then do; best = score; chosen = m; end
  end
  if chosen = .nil, args~items > 0 then do m over decl["members"]
    if m["node"] \= "inherits" then iterate
    if self~virtualNames~hasIndex(" on") then if self~virtualBases(className)~items > 0 then raise syntax 93.900 additional ("inherited constructors with a virtual base - not supported yet")
    do oneBase over decl["bases"]
      if \self~classes~hasIndex(oneBase) then do; if substr(oneBase, lastpos(":", oneBase) + 1) = substr(m["base"], lastpos(":", m["base"]) + 1), args~items = 1 then object~fields["message"] = .CppValue~new("string", args[1]~toString); iterate; end      /* std::runtime_error */
      if oneBase = m["base"] then self~initialise(oneBase, args, object); else self~initialise(oneBase, .array~new, object); end
    self~initialiseMembers(decl, object)
    return
  end
  if chosen = .nil, args~items > 0 then do
    if self~hasConstructor(className) then raise syntax 93.900 additional ("no constructor of" className "takes" args~items "values like these - does not compile")
    if decl["base"] = "" then do                                                 /* P(1, 2) of an aggregate, C++20 */
      at = 1
      do m over decl["members"]
        if m["node"] \= "field" then iterate
        if m["static"] = 1 then iterate
        if at <= args~items then do; object~fields[m["name"]] = self~memberValue(args[at], m["type"]); object~fields[m["name"]]~initialized = 1; end
        else if m["init"] \= .nil then self~memberInit(m, object)
        at += 1
      end
      if at <= args~items then raise syntax 93.900 additional ("too many values for" className "- does not compile")
      return
    end
  end
  if chosen = .nil then do
    if decl["bases"]~items > 1, args~items > 0 then raise syntax 93.900 additional ("no constructor of" className "takes" args~items "values like these - does not compile")
    if self~virtualNames~hasIndex(" on") then if self~virtualBases(className)~items > 0 then do
      if args~items > 0 then raise syntax 93.900 additional ("no constructor of" className "takes" args~items "values like these - does not compile")
      first = .array~new; if object~className == className then first = self~virtualBases(className)
      do oneBase over decl["bases"]; if \self~isVirtualBase(oneBase) then first~append(oneBase); end
      self~initialiseAll(decl, object, first, args); return
    end
    self~initialiseAll(decl, object, decl["bases"], args)                               /* its own does nothing, or is inherited */
    return
  end
  self~invokeConstructor(chosen, args, object, className)
::method memberValue                       /* a value as a member of that type takes it */
  numeric digits 40
  use strict arg value, type
  if right(type, 1) = "&" then return self~bound(value)
  if right(type, 1) = "]" | type = "auto" then return value~copy
  if value~type = "initlist" | (value~type = "pair" & left(self~boundType(type), 5) \= "pair<" & value~category = 0 & value~value~isA(.CppObject) & \self~classes~hasIndex("pair")) then return self~elementFrom(value, type)
  return self~place(value, type)
::method bitsOf                            /* the width of a member that is a bit field, or 0 */
  numeric digits 40
  use strict arg node, scope, thisObject
  object = self~eval(node["object"], scope, thisObject)
  if right(object~type, 1) = "*" then object = object~value["holder"][object~value["key"]]
  if \object~value~isA(.CppObject) then return 0
  if \self~classes~hasIndex(object~value~className) then return 0
  do m over self~classes[object~value~className]["members"]
    if m["node"] = "field", m["name"] = node["member"], m~hasIndex("bits") then return m["bits"]
  end
  return 0
::method fieldType                         /* of a member, here or above */
  numeric digits 40
  use strict arg className, name
  do current over self~lineage(className)
    if \self~classes~hasIndex(current) then iterate
    do m over self~classes[current]["members"]; if m["node"] = "field", m["name"] = name then return self~boundType(m["type"]); end
  end
  return ""
::method flatArgs                          /* what stands between the ( and ) of an initialiser */
  numeric digits 40
  use strict arg node
  list = .array~new
  if node = .nil then return list
  if node["node"] = "comma" then do; list~appendAll(self~flatArgs(node["left"])); list~append(node["right"]); return list; end
  list~append(node); return list
::method sqrtValue
  use strict arg x
  return cppSqrt(x)
::method bitsToFloat
  numeric digits 40
  use strict arg bits
  if bits < 0 then bits += 4294967296
  sign = 1
  if bits >= 2147483648 then do
    sign = -1
    bits -= 2147483648
  end
  exponent = trunc(bits / 8388608)
  mantissa = bits - exponent * 8388608
  if exponent = 0 then return sign * (mantissa / 8388608) / (2 ** 126)
  return sign * (1 + mantissa / 8388608) * (2 ** (exponent - 127))
::method floatToBits
  numeric digits 40
  use arg x, bits
  if arg(2, "O") then bits = 53
  if x = 0 then return 0
  sign = 0
  if x < 0 then do
    sign = 2147483648
    x = -x
  end
  exponent = 127
  do while x >= 2
    x = x / 2
    exponent += 1
  end
  do while x < 1
    x = x * 2
    exponent -= 1
  end
  mantissa = trunc((x - 1) * 8388608 + 0.5)
  return sign + exponent * 8388608 + mantissa
::method sameWant
  numeric digits 40
  use strict arg want, value
  if want = "auto" | want = value~type then return 1
  if value~value~isA(.CppObject) then return want = value~value~className
  return 0
::method signedByte
  numeric digits 40
  use strict arg ch
  code = c2d(ch); if code > 127 then code -= 256
  return code
::method stepped                           /* ++ and -- */
  numeric digits 40
  use strict arg cell, delta
  if cell~type = "double" then return .CppValue~new("double", cppFloat("+", cell~value, delta, 53))
  if cppWidth(cell~type) > 0 then return .CppValue~new(cell~type, cppFloat("+", cell~value, delta, cppWidth(cell~type)))
  stepped = cell~value + delta
  if cell~type = "int", stepped > 2147483647 | stepped < -2147483648 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
  if (cell~type = "long" | cell~type = "long long"), stepped > 9223372036854775807 | stepped < -9223372036854775808 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
  return .CppValue~new("raw", stepped)
::method fitsWhole                         /* a double without its fraction, in this type */
  numeric digits 40
  use strict arg x, type
  if \datatype(x, "N") then return 0
  x = trunc(x)
  select
    when type = "char" | type = "signed char" then return x >= -128 & x <= 127
    when type = "unsigned char" then return x >= 0 & x <= 255
    when type = "short" then return x >= -32768 & x <= 32767
    when type = "unsigned short" then return x >= 0 & x <= 65535
    when type = "int" then return x >= -2147483648 & x <= 2147483647
    when type = "unsigned" then return x >= 0 & x <= 4294967295
    when type = "long" | type = "long long" then return x >= -9223372036854775808 & x <= 9223372036854775807
    otherwise return x >= 0 & x <= 18446744073709551615
  end
::method isMaths
  numeric digits 40
  use strict arg name, args
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  if wordpos(bare, "sqrt cbrt exp exp2 expm1 log log2 log10 log1p sin cos tan asin acos atan sinh cosh tanh ceil floor round trunc rint nearbyint fabs lround llround lrint isnan isinf isfinite signbit") > 0 then return args~items = 1
  return wordpos(bare, "pow atan2 fmod hypot fmax fmin fdim copysign ldexp") > 0 & args~items = 2
::method maths                             /* <cmath>: worked out to 60 places, then the nearest binary number */
  numeric digits 40
  use strict arg name, args
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  kind = "float"; bits = 24
  do arg over args
    if arg~value~isA(.CppObject) | arg~value~isA(.Directory) | arg~value~isA(.Array) | arg~value = .nil then raise syntax 93.900 additional (name "of a" arg~type "- does not compile")
    if arg~type = "float80" then do; kind = "float80"; bits = 64; end
    else if arg~type \= "float", bits < 64 then do; kind = "double"; bits = 53; end
  end
  if bare == name, \self~wholeStd then do; kind = "double"; bits = 53; end        /* the one of C */
  if bare = "ldexp" then do; kind = args[1]~type; if cppWidth(kind) = 0 then kind = "double"; bits = cppWidth(kind); end
  x = cppNearest(args[1]~value, bits); y = 0; if args~items > 1 then y = cppNearest(args[2]~value, bits)
  select
    when bare = "isnan" then return .CppValue~new("bool", x == "nan")
    when bare = "isinf" then return .CppValue~new("bool", x == "inf" | x == "-inf")
    when bare = "isfinite" then return .CppValue~new("bool", datatype(x, "N"))
    when bare = "signbit" then do
      if x == "nan" then raise syntax 93.900 additional ("the sign of a NaN is not given by the standard - refused")
      return .CppValue~new("bool", left(x, 1) == "-")
    end
    when wordpos(bare, "lround llround lrint") > 0 then do
      if bare = "lrint" then bare = "rint"; else bare = "round"
      whole = cppMaths(bare, x, y)
      if \self~fitsWhole(whole, "long") then raise syntax 93.900 additional (name "does not fit long - UB refused")
      return .CppValue~new("long", trunc(whole))
    end
    otherwise return .CppValue~new(kind, cppNearest(cppMaths(bare, x, y), bits))
  end
::method placeOf                           /* where a name lives, or .nil */
  numeric digits 40
  use strict arg name, scope, thisObject
  if pos("::", name) > 1 then name = self~classPath(name)
  whole = self~globals; s = scope
  do while s \= .nil, s \== whole
    if s~vars~hasIndex(name) then return .CppDir~of("holder", s~vars, "key", name)
    s = s~parent
  end
  if left(name, 2) = "::" then do
    name = substr(name, 3)
    if wordpos(name, "toupper tolower isalpha isdigit isspace isupper islower isalnum ispunct") > 0 then return .CppDir~of("holder", .array~of(.CppValue~new("functionptr", name)), "key", 1)
    if whole~vars~hasIndex(name) then return .CppDir~of("holder", whole~vars, "key", name)
    return .nil
  end
  if thisObject~isA(.CppObject) then do
    if thisObject~fields~hasIndex(name) then return .CppDir~of("holder", thisObject~fields, "key", name, "field", 1)
    if self~hasUnnamed then do
      inner = self~unnamedOf(.CppValue~new(thisObject~className, thisObject), name)
      if inner~value \== thisObject then do
        at = .CppDir~of("holder", inner~value~fields, "key", name, "field", 1); if self~classes[inner~value~className]["kind"] = "union" then at["union"] = inner~value
        return at
      end
    end
    if thisObject~className \= .nil then do
      own = thisObject~typeBindings; if own = .nil, self~callDepth > 0 then own = self~bindingStack[self~callDepth]
      at = self~staticPlace(thisObject~className, own, name); if at \= .nil then return at
      if self~outerOf~items > 0, pos("::", name) = 0 then do outer over self~aroundClass(thisObject~className)   /* the static members of the class around it */
        at = self~staticPlace(outer, own, name); if at \= .nil then return at
        cell = self~classStatic(outer || "::" || name, .CppDir~of("node", "name", "name", outer || "::" || name), scope); if cell \= .nil then return .CppDir~of("holder", .array~of(cell), "key", 1)
      end
    end
  end
  if thisObject = .nil, self~friendNow \= .nil, pos("::", name) = 0 then if self~classes~hasIndex(self~friendNow) then do   /* a friend written in its class sees the static members */
    own = .nil; if self~callDepth > 0 then own = self~bindingStack[self~callDepth]
    at = self~staticPlace(self~friendNow, own, name); if at \= .nil then return at
    cell = self~classStatic(self~friendNow || "::" || name, .CppDir~of("node", "name", "name", self~friendNow || "::" || name), scope); if cell \= .nil then return .CppDir~of("holder", .array~of(cell), "key", 1)
  end
  if pos("::", name) > 1 then do
    head = left(name, lastpos("::", name) - 1); member = substr(name, lastpos("::", name) + 2); own = .nil
    if self~callDepth > 0 then own = self~bindingStack[self~callDepth]
    if own \= .nil then if own~hasIndex(head) then head = own[head]
    at = self~staticPlace(head, own, member); if at \= .nil then return at
  end
  bindings = .nil; if self~callDepth > 0 then bindings = self~bindingStack[self~callDepth]
  if bindings \= .nil, bindings~hasIndex(name), datatype(bindings[name], "W") then return .CppDir~of("holder", .array~of(.CppValue~new("int", bindings[name])), "key", 1)
  if thisObject~isA(.CppObject), thisObject~typeBindings \= .nil, thisObject~typeBindings~hasIndex(name), datatype(thisObject~typeBindings[name], "W") then return .CppDir~of("holder", .array~of(.CppValue~new("int", thisObject~typeBindings[name])), "key", 1)
  key = self~spaceName(name)
  if whole~vars~hasIndex(key) then return .CppDir~of("holder", whole~vars, "key", key)
  if thisObject~isA(.CppObject), pos("::", name) = 0 then do                      /* static constexpr int K = .. inside the class */
    do current over self~lineage(thisObject~className)
      if \self~classes~hasIndex(current) then iterate
      cell = self~classStatic(current || "::" || name, .CppDir~of("node", "name", "name", current || "::" || name), scope)
      if cell \= .nil then return .CppDir~of("holder", .array~of(cell), "key", 1)
    end
  end
  return .nil
::method boundParts                        /* what [a, b] names */
  numeric digits 40
  use strict arg cell, count
  parts = .array~new
  if cell~value~isA(.Array) then parts = cell~value
  else if cell~type = "pair" | left(cell~type, 5) = "pair<" then do; parts~append(cell~value~fields["first"]); parts~append(cell~value~fields["second"]); end
  else if cell~value~isA(.CppObject) then do name over self~memberNames(cell~value~className); parts~append(cell~value~fields[name]); end
  if parts~items \= count then raise syntax 93.900 additional (count "names for" parts~items "parts - does not compile")
  return parts
::method fillArray                         /* the rest of the elements are zero */
  numeric digits 40
  use strict arg cell, node, scope, object
  given = .array~new
  if node["node"] = "initlist" then given = node["items"]
  else if node["node"] = "literal", node["type"] = "string" then do ci = 1 to length(node["value"])
    given~append(.CppDir~of("node", "literal", "type", "char", "value", self~signedByte(substr(node["value"], ci, 1))))
  end
  else raise syntax 93.900 additional ("an array member from" node["node"] "- not supported yet")
  if given~items > cell~value~items then raise syntax 93.900 additional ("too many values for an array of" cell~value~items "- does not compile")
  elem = left(cell~type, length(cell~type) - 2)
  do at = 1 to cell~value~items
    item = cell~value[at]
    if right(elem, 2) = "[]" then do
      if at <= given~items, given[at]["node"] \= "initlist" then raise syntax 93.900 additional ("an array of arrays without inner braces - not supported yet")
      if at <= given~items then self~fillArray(item, given[at], scope, object); else self~fillArray(item, .CppDir~of("node", "initlist", "items", .array~new), scope, object)
      iterate
    end
    if at <= given~items then item~value = self~convert(self~eval(given[at], scope, object), elem)~value
    else if wordpos(elem, "bool char short int unsigned long size_t float double float80") > 0 then item~value = 0
    item~initialized = 1
  end
  cell~initialized = 1
::method textFrom                          /* std::string(3, 'x'), std::string("abc", 2), std::string(s, 1, 2) */
  numeric digits 40
  use strict arg args
  if args~items = 2, args[1]~type = "char*" | args[1]~type = "char[]", args[2]~type = "char*" then return .CppValue~new("string", self~pointerText(args[1], args[2]))
  if \self~isText(args[1]) then do
    if args[1]~value < 0 then raise syntax 93.900 additional ("a string of negative length - refused")
    return .CppValue~new("string", copies(d2c((args[2]~value // 256 + 256) // 256, 1), args[1]~value))
  end
  text = args[1]~toString; from = 1; many = args[2]~value
  if args~items > 2 | (args[1]~type \= "char*" & args[1]~type \= "char[]" & \args[1]~isLiteral) then do
    from = args[2]~value + 1; many = length(text); if args~items > 2 then many = args[3]~value
    if from - 1 > length(text) then raise syntax 93.900 additional ("std::string from beyond the end - not supported yet")
    return .CppValue~new("string", substr(text, from, min(many, length(text) - from + 1)))
  end
  if many > length(text) + 1 then raise syntax 93.900 additional ("std::string from beyond the end of an array - UB refused")
  return .CppValue~new("string", left(text, many, "00"x))
::method mirror
  numeric digits 40
  use strict arg cells, original, member
  holder = .array~new; do ci = cells~items to 1 by -1; holder~append(cells[ci]); end
  place = .CppDir~of("holder", holder, "key", 1, "mirrored", 1)
  if original \= .nil then place["mirrorOf"] = original
  if right(member, 3) = "end" then place["key"] = holder~items + 1
  return .CppValue~new(".iterator", place)
::method reorders
  numeric digits 40
  use strict arg name, args
  if args[1]~type \= ".iterator" then return 0
  if \args[1]~value~hasIndex("mirrored") then return 0
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  return wordpos(bare, "reverse rotate shuffle partition stable_partition nth_element partial_sort next_permutation prev_permutation inplace_merge") > 0
::method isAlgorithm
  numeric digits 40
  use strict arg name, args
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  if wordpos(bare, "strlen strcmp strncmp atoi atof isspace isupper islower isalnum ispunct isxdigit") > 0 then return args~items > 0
  if args~items = 0 then return 0
  if wordpos(bare, "distance next prev advance fill_n copy_n generate_n") > 0 then return args[1]~type = ".iterator"
  if wordpos(bare, "adjacent_difference copy copy_if for_each fill generate remove remove_if unique equal lower_bound upper_bound binary_search equal_range partial_sum inner_product replace replace_if partition stable_partition is_sorted minmax_element nth_element partial_sort adjacent_find find_if_not merge set_union set_intersection set_difference includes") = 0 then return 0
  return args~items >= 2 & args[1]~type = ".iterator"
::method put                               /* *to = from */
  numeric digits 40
  use strict arg to, from
  if to~value~isA(.CppObject) | self~hasParts(to) then self~assignCell(to, from, to~type, from~category > 0)
  else to~value = self~convert(from, to~type)~value
  to~initialized = 1
::method iteratorAt
  numeric digits 40
  use strict arg given, key
  return .CppValue~new(".iterator", self~shifted(given~value, key - given~value["key"]))
::method emit                              /* *out++ = cell, into a range or through a back_inserter */
  numeric digits 40
  use strict arg out, cell
  if out~type = ".iterator" then do
    at = out~value["key"]; holder = out~value["holder"]
    if at > holder~items then raise syntax 93.900 additional ("an algorithm writes beyond the end - UB refused")
    self~put(holder[at], cell); return self~iteratorAt(out, at + 1)
  end
  if out~type = "inserter" then do; self~emit(out~value, cell); return out; end
  if out~type = "outiter" then do
    if cell~value~isA(.CppObject) then self~callFunction(self~freeFunction("operator<<", .array~of(out~value["stream"], cell)), .array~of(out~value["stream"], cell), .nil); else self~writeTo(out~value["stream"], cell)
    if out~value["between"] \== "" then self~writeTo(out~value["stream"], .CppValue~new("string", out~value["between"]))
    return out
  end
  if left(out~type, 7) = "vector<" then self~vectorRoom(out, out~value~items + 1)
  if left(out~type, 7) = "vector<" | left(out~type, 6) = "deque<" | left(out~type, 5) = "list<" then do; out~value~append(self~place(self~named(cell), self~elementType(out~type))); return out; end
  if out~type = "string" then do; out~value = out~value || self~convert(cell, "char")~toString; return out; end
  raise syntax 93.900 additional ("an algorithm that writes to" out~type "- not supported yet")
::method upToZero                          /* the text at a const char* */
  numeric digits 40
  use strict arg cell
  if cell~type = "string" then do; text = cell~value; cut = pos("00"x, text); if cut > 0 then text = left(text, cut - 1); return text; end
  if right(cell~type, 2) = "[]" then do; cells = cell~value; at = 1; end
  else do; cells = cell~value["holder"]; at = cell~value["key"]; end
  text = ""
  do at = at to cells~items
    if \cells[at]~initialized then raise syntax 93.900 additional ("text that is not set - UB refused")
    if cells[at]~value = 0 then return text
    text ||= d2c((cells[at]~value // 256 + 256) // 256, 1)
  end
  raise syntax 93.900 additional ("text without its zero - UB refused")
::method algorithm
  numeric digits 40
  use strict arg name, args, node, scope, thisObject
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  yes = .CppValue~new("bool", 1); no = .CppValue~new("bool", 0); count = args~items
  if wordpos(bare, "isspace isupper islower isalnum ispunct isxdigit") > 0 then do
    code = args[1]~value
    if code < -1 | code > 255 then raise syntax 93.900 additional (name "of" code "- UB refused")
    upper = code >= 65 & code <= 90; lower = code >= 97 & code <= 122; digit = code >= 48 & code <= 57
    select
      when bare = "isspace" then made = code = 32 | (code >= 9 & code <= 13)
      when bare = "isupper" then made = upper
      when bare = "islower" then made = lower
      when bare = "isalnum" then made = upper | lower | digit
      when bare = "isxdigit" then made = digit | (code >= 65 & code <= 70) | (code >= 97 & code <= 102)
      otherwise made = code > 32 & code < 127 & \(upper | lower | digit)
    end
    return .CppValue~new("bool", made)
  end
  if wordpos(bare, "strlen strcmp strncmp atoi atof") > 0 then do
    do arg over args; if arg~value = .nil then raise syntax 93.900 additional (name "of a null pointer - UB refused"); end
    text = self~upToZero(args[1])
    if bare = "strlen" then return .CppValue~new("size_t", length(text))
    if bare = "atoi" | bare = "atof" then do
      text = strip(text, "L"); stop = 0
      do n = 1 to length(text); if datatype(left(text, n), "N"), bare = "atof" | datatype(left(text, n), "W") & pos(".", left(text, n)) = 0 & pos("e", lower(left(text, n))) = 0 then stop = n; end
      if stop = 0 then number = 0; else number = left(text, stop) + 0
      if bare = "atof" then return .CppValue~new("double", cppNearest(number))
      if abs(number) > 2147483647 then raise syntax 93.900 additional ("atoi of a number too large - UB refused")
      return .CppValue~new("int", number)
    end
    other = self~upToZero(args[2])
    if bare = "strncmp" then do; text = left(text, min(length(text), args[3]~value)); other = left(other, min(length(other), args[3]~value)); end
    if text == other then return .CppValue~new("int", 0)
    if text << other then return .CppValue~new("int", -1)
    return .CppValue~new("int", 1)
  end
  first = args[1]~value["key"]; holder = args[1]~value["holder"]; end = first
  if count > 1, args[2]~type = ".iterator" then end = args[2]~value["key"]
  if end < first then raise syntax 93.900 additional ("a range that ends before it starts - UB refused")
  if args[1]~value~hasIndex("holder"), end - 1 > holder~items then raise syntax 93.900 additional ("a range beyond the end - UB refused")
  compare = .nil
  select
    when bare = "distance" then return .CppValue~new("long", end - first)
    when bare = "next" | bare = "prev" | bare = "advance" then do
      steps = 1; if count > 1 then steps = args[2]~value
      if bare = "prev" then steps = -steps
      if first + steps < 1 | first + steps > holder~items + 1 then raise syntax 93.900 additional (name "goes beyond the range - UB refused")
      if bare \= "advance" then return self~iteratorAt(args[1], first + steps)
      at = self~lvalue(node["args"][1], scope, thisObject); at["holder"][at["key"]]~value = self~shifted(args[1]~value, steps)
      return .CppValue~new("void", 0)
    end
    when bare = "copy" then do; out = args[3]; do at = first to end - 1; out = self~emit(out, holder[at]); end; return out; end
    when bare = "copy_if" then do; out = args[3]; do at = first to end - 1; if self~truthOf(self~callable(args[4], .array~of(holder[at]), thisObject)) then out = self~emit(out, holder[at]); end; return out; end
    when bare = "copy_n" then do; out = args[3]; do at = first to first + args[2]~value - 1; if at > holder~items then raise syntax 93.900 additional ("copy_n beyond the end - UB refused"); out = self~emit(out, holder[at]); end; return out; end
    when bare = "for_each" then do; do at = first to end - 1; self~callable(args[3], .array~of(holder[at]), thisObject); end; return args[3]; end
    when bare = "fill" then do; do at = first to end - 1; self~put(holder[at], args[3]); end; return .CppValue~new("void", 0); end
    when bare = "fill_n" then do; out = args[1]; do args[2]~value; out = self~emit(out, args[3]); end; return out; end
    when bare = "generate" then do; do at = first to end - 1; self~put(holder[at], self~callable(args[3], .array~new, thisObject)); end; return .CppValue~new("void", 0); end
    when bare = "generate_n" then do; out = args[1]; do args[2]~value; out = self~emit(out, self~callable(args[3], .array~new, thisObject)); end; return out; end
    when bare = "remove" | bare = "remove_if" | bare = "unique" then do
      write = first; last = .nil
      do at = first to end - 1
        select
          when bare = "remove" then gone = self~same(holder[at], args[3])
          when bare = "remove_if" then gone = self~truthOf(self~callable(args[3], .array~of(holder[at]), thisObject))
          when last = .nil then gone = 0
          when count > 2 then gone = self~truthOf(self~callable(args[3], .array~of(last, holder[at]), thisObject))
          otherwise gone = self~same(last, holder[at])
        end
        if gone then iterate
        if write \= at then self~put(holder[write], self~movedView(holder[at]))
        last = holder[write]; write += 1
      end
      return self~iteratorAt(args[1], write)
    end
    when bare = "replace" | bare = "replace_if" then do
      do at = first to end - 1
        if bare = "replace" then hit = self~same(holder[at], args[3]); else hit = self~truthOf(self~callable(args[3], .array~of(holder[at]), thisObject))
        if hit then self~put(holder[at], args[4])
      end
      return .CppValue~new("void", 0)
    end
    when bare = "equal" then do
      from = args[3]~value["key"]; others = args[3]~value["holder"]; test = .nil
      if count > 3, args[4]~type = ".iterator" then do; if args[4]~value["key"] - from \= end - first then return no; if count > 4 then test = args[5]; end
      else if count > 3 then test = args[4]
      do at = first to end - 1
        other = from + at - first
        if other > others~items then raise syntax 93.900 additional ("equal reads beyond the second range - UB refused")
        if test = .nil then hit = self~same(holder[at], others[other]); else hit = self~truthOf(self~callable(test, .array~of(holder[at], others[other]), thisObject))
        if \hit then return no
      end
      return yes
    end
    when wordpos(bare, "lower_bound upper_bound binary_search equal_range") > 0 then do
      if count > 3 then compare = args[4]
      low = first; do while low < end, self~before(holder[low], args[3], compare, thisObject); low += 1; end
      do at = low to end - 1; if self~before(holder[at], args[3], compare, thisObject) then raise syntax 93.900 additional (name "of a range that is not in order - UB refused"); end
      if bare = "lower_bound" then return self~iteratorAt(args[1], low)
      high = low; do while high < end, \self~before(args[3], holder[high], compare, thisObject); high += 1; end
      if bare = "upper_bound" then return self~iteratorAt(args[1], high)
      if bare = "binary_search" then return .CppValue~new("bool", high > low)
      both = .CppObject~new("pair"); both~fields["first"] = self~iteratorAt(args[1], low); both~fields["second"] = self~iteratorAt(args[1], high)
      return .CppValue~new("pair", both)
    end
    when bare = "partition" then do                                          /* the order that libstdc++ gives */
      out = end
      do forever
        do while first < out; if \self~truthOf(self~callable(args[3], .array~of(self~named(holder[first])), thisObject)) then leave; first += 1; end
        if first >= out then leave
        out -= 1
        do while first < out; if self~truthOf(self~callable(args[3], .array~of(self~named(holder[out])), thisObject)) then leave; out -= 1; end
        if first >= out then leave
        self~trade(holder[first], holder[out]); first += 1
      end
      return self~iteratorAt(args[1], first)
    end
    when bare = "stable_partition" then do
      yesses = .array~new; noes = .array~new
      do at = first to end - 1
        kept = self~place(self~movedView(holder[at]), "auto")
        if self~truthOf(self~callable(args[3], .array~of(self~named(holder[at])), thisObject)) then yesses~append(kept); else noes~append(kept)
      end
      do ci = 1 to yesses~items; self~assignCell(holder[first + ci - 1], yesses[ci], yesses[ci]~type, 1); end
      do ci = 1 to noes~items; self~assignCell(holder[first + yesses~items + ci - 1], noes[ci], noes[ci]~type, 1); end
      return self~iteratorAt(args[1], first + yesses~items)
    end
    when bare = "nth_element" | bare = "partial_sort" then do                  /* what the standard leaves open is sorted here as well */
      last = self~asIterator(args[3])~value["key"]; if count > 3 then compare = args[4]
      self~sortCells(holder, first, last - 1, compare, thisObject, 0)
      if args[1]~value~hasIndex("stringCell") then self~writeBack(args[1]~value)
      return .CppValue~new("void", 0)
    end
    when bare = "is_sorted" then do
      if count > 2 then compare = args[3]
      do at = first + 1 to end - 1; if self~before(holder[at], holder[at - 1], compare, thisObject) then return no; end
      return yes
    end
    when bare = "adjacent_find" then do
      do at = first to end - 2
        if count > 2 then hit = self~truthOf(self~callable(args[3], .array~of(holder[at], holder[at + 1]), thisObject)); else hit = self~same(holder[at], holder[at + 1])
        if hit then return self~iteratorAt(args[1], at)
      end
      return args[2]
    end
    when bare = "find_if_not" then do; do at = first to end - 1; if \self~truthOf(self~callable(args[3], .array~of(holder[at]), thisObject)) then return self~iteratorAt(args[1], at); end; return args[2]; end
    when bare = "minmax_element" then do
      if count > 2 then compare = args[3]
      least = first; most = first
      do at = first + 1 to end - 1; if self~before(holder[at], holder[least], compare, thisObject) then least = at; if \self~before(holder[at], holder[most], compare, thisObject) then most = at; end
      both = .CppObject~new("pair"); both~fields["first"] = self~iteratorAt(args[1], least); both~fields["second"] = self~iteratorAt(args[1], most)
      return .CppValue~new("pair", both)
    end
    when bare = "adjacent_difference" then do
      out = args[3]
      do at = first to end - 1
        if at = first then out = self~emit(out, holder[at]); else out = self~emit(out, self~combine("-", self~named(holder[at]), self~named(holder[at - 1]), scope, thisObject))
      end
      return out
    end
    when bare = "partial_sum" then do
      out = args[3]; held = .nil
      do at = first to end - 1
        if held = .nil then held = self~place(self~named(holder[at]), "auto")
        else if count > 3 then held = self~convert(self~callable(args[4], .array~of(held, holder[at]), thisObject), held~type)
        else held = self~convert(self~combine("+", held, holder[at], scope, thisObject), held~type)
        out = self~emit(out, held)
      end
      return out
    end
    when bare = "inner_product" then do
      if count > 4 then raise syntax 93.900 additional ("inner_product with operations of its own - not supported yet")
      held = self~place(self~named(args[4]), "auto"); from = args[3]~value["key"]; others = args[3]~value["holder"]
      do at = first to end - 1
        if from + at - first > others~items then raise syntax 93.900 additional ("inner_product reads beyond the second range - UB refused")
        held = self~convert(self~combine("+", held, self~combine("*", holder[at], others[from + at - first], scope, thisObject), scope, thisObject), held~type)
      end
      return held
    end
    when wordpos(bare, "merge set_union set_intersection set_difference includes") > 0 then do
      others = args[3]~value["holder"]; b = args[3]~value["key"]; bEnd = args[4]~value["key"]; a = first; out = .nil
      if bare = "includes" then do; if count > 4 then compare = args[5]; end
      else do; out = args[5]; if count > 5 then compare = args[6]; end
      do while a < end | b < bEnd
        select
          when b >= bEnd then which = -1
          when a >= end then which = 1
          when self~before(holder[a], others[b], compare, thisObject) then which = -1
          when self~before(others[b], holder[a], compare, thisObject) then which = 1
          otherwise which = 0
        end
        if bare = "merge", which = 0 then which = -1
        if bare = "includes", which = 1 then return no
        if which < 0, wordpos(bare, "merge set_union set_difference") > 0 then out = self~emit(out, holder[a])
        if which > 0, wordpos(bare, "merge set_union") > 0 then out = self~emit(out, others[b])
        if which = 0, wordpos(bare, "set_union set_intersection") > 0 then out = self~emit(out, holder[a])
        if which <= 0 then a += 1
        if which >= 0 then b += 1
      end
      if bare = "includes" then return yes
      return out
    end
    otherwise raise syntax 93.900 additional (name "- not supported yet")
  end
::method isNumber
  numeric digits 40
  use strict arg cell
  return datatype(cell~value, "N") & (wordpos(cell~type, "bool char short int unsigned long size_t float double float80") > 0 | wordpos(word(cell~type, 1), "signed unsigned long") > 0)
::method sizeOf                            /* size and alignment, as gcc and clang lay it out for x86-64 */
  numeric digits 40
  use strict arg type
  type = strip(self~boundType(type)); if left(type, 5) = "std::" then type = substr(type, 6)
  if right(type, 1) = "&" then return self~sizeOf(left(type, length(type) - 1))
  if right(type, 1) = "*" | type = "nullptr" then return "8 8"
  if left(type, 11) = "functionptr", right(type, 1) \= "]" then return "8 8"
  if right(type, 1) = "]" then do
    parse var type elem "[" dims; parse value self~sizeOf(elem) with size align .
    do while dims \= ""
      parse var dims dim "]" "[" dims; if \datatype(dim, "W") then raise syntax 93.900 additional ("sizeof" type "- not supported yet"); size = size * dim
    end
    return size align
  end
  if self~parser~alignedNames~items > 0 then if self~parser~alignedNames~hasIndex(type) then raise syntax 93.900 additional ("sizeof" type || ", which has alignas - not supported yet")
  at = wordpos(changestr(" ", type, "_"), "bool char signed_char unsigned_char short unsigned_short int unsigned float long unsigned_long long_long double size_t string string_view")
  if type = "float80" then return "16 16"
  if at > 0 then return word("1/1 1/1 1/1 1/1 2/2 2/2 4/4 4/4 4/4 8/8 8/8 8/8 8/8 8/8 32/8 16/8", at)~translate(" ", "/")
  if pos("<", type) > 0, self~classes~hasIndex(type) then return self~sizeOfClass(self~classes[type]["name"])
  if pos("<", type) > 0, \self~classes~hasIndex(left(type, pos("<", type) - 1)) then do
    head = left(type, pos("<", type) - 1); parts = self~typeParts(type)
    at = wordpos(head, "vector deque list map set unordered_map unordered_set unique_ptr shared_ptr weak_ptr function")
    if at > 0 then do
      if head = "unique_ptr", parts~items > 1 then raise syntax 93.900 additional ("sizeof" type "- not supported yet")
      return word("24 80 24 48 48 56 56 8 16 16 32", at) 8
    end
    if head = "pair" then return self~laidOut(.array~of(self~sizeOf(parts[1]), self~sizeOf(parts[2])))
    if head = "optional" then return self~laidOut(.array~of(self~sizeOf(parts[1]), "1 1"))
    if head = "array" then do; parse value self~sizeOf(parts[1]) with size align .; return (size * parts[2]) align; end
    raise syntax 93.900 additional ("sizeof" type "- not supported yet")
  end
  if self~enumTypes~hasIndex(type) then return self~sizeOf(self~enumTypes[type])
  base = left(type, pos("<", type"<") - 1)
  if \self~classes~hasIndex(base) then raise syntax 93.900 additional ("sizeof" type "- not supported yet")
  own = .nil; if pos("<", type) > 0 then own = self~classBindings(type)
  if own \= .nil then do; self~callDepth += 1; self~bindingStack[self~callDepth] = own; end
  made = self~sizeOfClass(base)
  if own \= .nil then self~callDepth -= 1
  return made
::method laidOut                           /* parts one after the other, each at a multiple of its alignment */
  numeric digits 40
  use strict arg parts
  offset = 0; most = 1
  do part over parts
    parse var part size align .
    offset = (offset + align - 1) % align * align + size; most = max(most, align)
  end
  return ((offset + most - 1) % most * most) most
::method sizeOfClass
  numeric digits 40
  use strict arg className
  decl = self~classes[className]; offset = 0; most = 1; bitsLeft = 0; widest = 0; virtual = 0
  if self~parser~alignedNames~items > 0 then do m over decl["members"]; if m["node"] = "field" then if self~parser~alignedNames~hasIndex(m["name"]) then raise syntax 93.900 additional ("sizeof" className || ", which has alignas - not supported yet"); end
  do m over decl["members"]
    if m~hasIndex("virtual"), m["virtual"] = 1 then virtual = 1
  end
  if decl["bases"]~items > 1 then raise syntax 93.900 additional ("sizeof of a class with more than one base - not supported yet")
  if decl["base"] \= "" then do
    if \self~classes~hasIndex(decl["base"]) then raise syntax 93.900 additional ("sizeof of a class made from" decl["base"] "- not supported yet")
    parse value self~sizeOfClass(decl["base"]) with size align used
    if used = 0 then nop
    else do
      if used \= size, \self~isPlainData(decl["base"]) then raise syntax 93.900 additional ("sizeof where a member may lie in the padding of the base - not supported yet")
      offset = size; most = align
    end
    if virtual, \self~hasVirtual(decl["base"]) then raise syntax 93.900 additional ("sizeof of the first virtual class above a base - not supported yet")
  end
  else if virtual then do; offset = 8; most = 8; end
  do m over decl["members"]
    if m["node"] \= "field" then iterate
    if m["static"] = 1 then iterate
    if right(m["type"], 1) = "&" then parse value "8 8" with size align .
    else if right(m["type"], 2) = "[]" then do
      parse value self~sizeOf(left(m["type"], pos("[", m["type"]) - 1)) with size align .
      holder = .CppObject~new(className); if self~callDepth > 0 then holder~typeBindings = self~bindingStack[self~callDepth]
      if m["arraySize"] \= .nil then size = size * self~eval(m["arraySize"], self~globals, holder)~value
      if m~hasIndex("arraySize2"), m["arraySize2"] \= .nil then size = size * self~eval(m["arraySize2"], self~globals, holder)~value
    end
    else parse value self~sizeOf(m["type"]) with size align .
    if m~hasIndex("bits"), m["bits"] > 0 then do
      if m["bits"] <= bitsLeft then do; bitsLeft -= m["bits"]; iterate; end
      bitsLeft = size * 8 - m["bits"]
    end
    else bitsLeft = 0
    most = max(most, align)
    if decl["kind"] = "union" then widest = max(widest, size)
    else offset = (offset + align - 1) % align * align + size
  end
  if decl["kind"] = "union" then offset = widest
  if offset = 0 then return "1 1 0"
  return ((offset + most - 1) % most * most) most offset
::method hasVirtual
  numeric digits 40
  use strict arg className
  do current over self~lineage(className)
    if \self~classes~hasIndex(current) then iterate
    do m over self~classes[current]["members"]; if m~hasIndex("virtual"), m["virtual"] = 1 then return 1; end
  end
  return 0
::method isPlainData                       /* no constructor, base or virtual: its padding is its own */
  numeric digits 40
  use strict arg className
  decl = self~classes[className]; if decl["base"] \= "" | self~hasVirtual(className) then return 0
  do m over decl["members"]
    if wordpos(m["node"], "ctor dtor deletedctor") > 0 then return 0
    if m["node"] = "field", m["init"] \= .nil then return 0
    if m["node"] = "field", pos("<", m["type"]) > 0 | m["type"] = "string" then return 0
    if m["node"] = "field", self~classes~hasIndex(m["type"]) then do; if \self~isPlainData(m["type"]) then return 0; end
  end
  return 1
::method expireFields
  numeric digits 40
  use strict arg object
  do fieldName over object~fields
    if self~classes~hasIndex(object~className), right(self~fieldType(object~className, fieldName), 1) = "&" then iterate
    object~fields[fieldName]~expired = 1
  end
::method braced                            /* T{a, b, c} of a class with constructors */
  numeric digits 40
  use strict arg type, cells
  if cells~items > 0, self~classes~hasIndex(type) then do m over self~classes[type]["members"]
    if m["node"] \= "ctor" then iterate
    if m["params"]~items = 0 then iterate
    first = strip(m["params"][1]["type"], "T", "&"); if left(first, 5) = "std::" then first = substr(first, 6)
    if left(first, 17) \= "initializer_list<" then iterate
    own = self~classBindings(type); listed = .array~new
    if own \= .nil then do; self~callDepth += 1; self~bindingStack[self~callDepth] = own; end
    if cells~items = 1, cells[1]~value~isA(.CppObject) then if self~classIsA(cells[1]~value~className, type) then do; if own \= .nil then self~callDepth -= 1; leave; end      /* G h{g} is a copy */
    listed = self~listCell(.CppValue~new("initlist", cells), self~boundType(self~typeParts(first)[1]))
    if own \= .nil then self~callDepth -= 1
    return self~construct(type, .array~of(listed))
  end
  return self~construct(type, cells)
::method itemsOf
  numeric digits 40
  use strict arg given
  if given~type = "initlist" then return given~value
  return self~halves(given)
::method containerFrom                     /* a map or a set from its items; the first of equal keys stays */
  numeric digits 40
  use strict arg items, type, braces = 1
  if braces then do
    parts = self~typeParts(type); part = parts[1]; if pos("map<", type) > 0 then part = "pair<"parts[1]","parts[2]">"
    if self~watched(part) then items = self~listed(items, part)
  end
  if left(type, 10) = "unordered_" then do
    value = .CppValue~new(type, self~hashTable(type)); parts = self~typeParts(type)
    do item over items
      if left(type, 14) = "unordered_map<" then self~mapInsert(value, item)
      else do; item = self~elementFrom(item, parts[1]); key = self~keyText(value, item); if \value~value~hasIndex(key) then value~value[key] = item; end
    end
    return value
  end
  parts = self~typeParts(type); cells = .directory~new; keys = .directory~new; value = .CppValue~new(type, .directory~new)
  if self~classes~hasIndex(parts[1]) | self~customOrder(value) then do
    do item over items
      if pos("map<", type) > 0 then do; self~mapInsert(value, item); iterate; end
      item = self~elementFrom(item, parts[1]); key = self~keyText(value, item); if \value~value~hasIndex(key) then value~value[key] = item
    end
    return value
  end
  if pos("map<", type) > 0 then do item over items
    pairCell = self~elementFrom(item, "pair<" || parts[1] || "," || parts[2] || ">")
    keyCell = pairCell~value~fields["first"]; text = keyCell~toString
    if cells~hasIndex(text) then iterate
    cells[text] = pairCell~value~fields["second"]; keys[text] = keyCell
  end
  else do item over items
    item = self~elementFrom(item, parts[1]); if \cells~hasIndex(item~toString) then cells[item~toString] = item
  end
  value = .CppValue~new(type, cells)
  if pos("map<", type) > 0, pos("<", parts[1]) > 0 then value~keyCells = keys
  return value
::method elementFrom                       /* an item of a braced list, as an element of this type */
  numeric digits 40
  use strict arg given, type
  type = strip(self~boundType(type))
  if left(type, 5) = "std::" then type = substr(type, 6)
  if given~type = "designated" then do
    if \self~classes~hasIndex(type) then raise syntax 93.900 additional ("{.member = ..} for a" type "- not supported yet")
    fieldNames = .array~new; do m over self~classes[type]["members"]; if m["node"] = "field", m["static"] \= 1 then fieldNames~append(m["name"]); end
    if self~classes[type]["bases"]~items > 0 then raise syntax 93.900 additional ("{.member = ..} for a class with a base - not supported yet")
    values = .array~new; do one over given~value; at = fieldNames~index(one["name"]); if at = .nil then raise syntax 93.900 additional ("no member" one["name"] "in" type "- does not compile"); values[at] = one["cell"]; end
    return self~aggregateOf(type, values)
  end
  listed = given~type = "initlist" | given~type = "pair"
  if given~type = "pair", given~value~isA(.CppObject) then if given~value~fields["first"]~type = ".iterator", given~value~fields["second"]~type = ".iterator" then do      /* vector<T>{first, last} */
    head = left(type, pos("<", type"<") - 1); part = "char"; if pos("<", type) > 0 then part = self~typeParts(type)[1]
    if wordpos(head, "string vector deque list set multiset map multimap unordered_set unordered_map") > 0, left(part, 9) \= ".iterator" then return self~builtWith(type, self~halves(given))
  end
  if listed, type = "string" then return self~stringOf(self~itemsOf(given))
  if listed, pos("<", type) > 0 then if self~counted(type, self~itemsOf(given)) then return self~builtWith(type, self~itemsOf(given))
  if left(type, 8) = "variant<" then do
    if left(given~type, 8) = "variant<" then return self~place(given, "auto")
    if given~type = "initlist", given~value~items = 0 then return self~defaultValue(type)
    if given~type = "initlist", given~value~items = 1 then return self~elementFrom(given~value[1], type)
    return self~convert(given, type)
  end
  if left(type, 9) = "multimap<" | left(type, 9) = "multiset<" then do
    if given~type = type then return self~place(given, "auto")
    made = .CppValue~new(type, .array~new); do item over self~itemsOf(given); self~multiInsert(made, item); end
    return made
  end
  if left(type, 9) = "duration<" then return self~toDuration(given, type, 5 * (given~type = "initlist" | given~value~isA(.Array)))
  if left(type, 17) = "initializer_list<" then do                              /* a list of lists: each { a, b } in it is a list, not a pair */
    if \listed then return given
    return self~listCell(given, self~typeParts(type)[1])
  end
  if pos("<", type) > 0, self~classes~hasIndex(left(type, pos("<", type) - 1)) then do
    if given~value~isA(.CppObject), \listed then return self~store(given, "auto", 1)
    if \self~classes~hasIndex(type) then do                                   /* the class with these arguments */
      plain = self~classes[left(type, pos("<", type) - 1)]
      self~classes[type] = .CppDir~of("node", "class", "kind", plain["kind"], "name", type, "members", plain["members"], "base", plain["base"], "bases", plain["bases"], "baseTypes", plain["baseTypes"])
    end
    self~callDepth += 1; self~bindingStack[self~callDepth] = self~classBindings(type)
    if listed then made = self~convert(given, type); else made = self~construct(type, .array~of(given))
    self~callDepth -= 1
    return made
  end
  if left(type, 5) = "pair<" then do
    if given~type \= "initlist", \given~value~isA(.CppObject) then return self~place(given, type)
    parts = self~typeParts(type)
    if right(parts[1], 1) = "&" | right(parts[2], 1) = "&" then do                                                /* pair<int&, string&> */
      if given~type = "initlist" then halves = given~value; else halves = .array~of(given~value~fields["first"], given~value~fields["second"])
      if halves~items \= 2 then raise syntax 93.900 additional ("a pair from" halves~items "values - does not compile")
      made = .CppObject~new("pair"); made~fields["first"] = self~refPart(halves[1], parts[1]); made~fields["second"] = self~refPart(halves[2], parts[2])
      return .CppValue~new(type, made)
    end
    if given~value~isA(.CppObject), given~category = 1, given~value~fields["first"]~type == self~boundType(parts[1]), given~value~fields["second"]~type == self~boundType(parts[2]) then return given
    if given~value~isA(.CppObject), given~category = 2 then given = .CppValue~new("initlist", .array~of(self~movedView(given~value~fields["first"]), self~movedView(given~value~fields["second"])))
    if (given~braced = 1) then given = .CppValue~new("initlist", .array~of(self~passed(given~value~fields["first"]), self~passed(given~value~fields["second"])))
    if given~value~isA(.CppObject), given~category = 0 then given = .CppValue~new("initlist", .array~of(self~named(given~value~fields["first"]), self~named(given~value~fields["second"])))
    if given~type = "initlist" then halves = given~value; else halves = self~halves(given)
    if halves~items \= 2 then raise syntax 93.900 additional ("a pair from" halves~items "values - does not compile")
    made = .CppObject~new("pair")
    made~fields["first"] = self~elementFrom(halves[1], parts[1]); made~fields["second"] = self~elementFrom(halves[2], parts[2])
    return .CppValue~new("pair", made)
  end
  if listed, wordpos(left(type, pos("<", type"<") - 1), "vector deque list array") > 0, pos("<", type) > 0 then do
    if given~type = "initlist" then items = given~value; else items = self~halves(given)
    if left(type, 6) = "array<", items~items = 1, items[1]~type = "initlist" | items[1]~type = "pair" then do
      inside = self~itemsOf(items[1]); elem = self~typeParts(type)[1]
      if inside~items > 0 then if self~isNumber(self~defaultValue(elem)) | inside[1]~type = "initlist" | inside[1]~type = "pair" then items = inside      /* the braces of the array inside */
    end
    if left(type, 6) \= "array<" then do; made = self~filled(given, self~typeParts(type)[1]); return .CppValue~new(type, made); end
    made = .array~new; do item over items; made~append(self~elementFrom(item, self~typeParts(type)[1])); end
    if left(type, 6) = "array<", \datatype(self~typeParts(type)[2], "W") then raise syntax 93.900 additional ("the size" self~typeParts(type)[2] "of an array is not known here - not supported yet")
    if left(type, 6) = "array<" then do while made~items < self~typeParts(type)[2]; made~append(self~defaultValue(self~typeParts(type)[1])); end
    return .CppValue~new(type, made)
  end
  if given~type = "initlist", \self~classes~hasIndex(type) then do
    if left(type, 9) = "optional<" then do
      if given~value~items = 0 then return .CppValue~new(type, .nil)
      return self~convert(self~elementFrom(given~value[1], self~elementType(type)), type)
    end
    if self~isPlainType(type), pos("<", type) = 0 then do
      if given~value~items = 0 then return self~defaultValue(type)
      if given~value~items = 1 then return self~elementFrom(given~value[1], type)
    end
  end
  if left(type, 6) = "tuple<", listed then do
    parts = self~typeParts(type); items = self~itemsOf(given); made = .array~new
    if items~items = 0 then do part over parts; made~append(self~defaultValue(part)); end
    else do
      if items~items \= parts~items then raise syntax 93.900 additional ("a tuple of" parts~items "from" items~items "values - does not compile")
      do ti = 1 to parts~items; if right(parts[ti], 1) = "&" then made~append(self~bound(items[ti])); else made~append(self~elementFrom(items[ti], parts[ti])); end
    end
    return .CppValue~new(type, made)
  end
  if listed, wordpos(left(type, pos("<", type"<") - 1), "map unordered_map set unordered_set") > 0, pos("<", type) > 0 then return self~containerFrom(self~itemsOf(given), type)
  if self~classes~hasIndex(type), listed | \given~value~isA(.CppObject) then return self~convert(given, type)
  if wordpos(type, "bool char short int unsigned long size_t float double float80 string") > 0 | type = "unsigned long" | type = "unsigned char" then return self~convert(given, type)
  return self~place(given, type)
::method zeroed                            /* what lives from the start of the program starts as zero */
  numeric digits 40
  use strict arg cell
  if \cell~isA(.CppValue) then return
  if \cell~initialized then do; cell~initialized = 1; if cell~value == "" & cell~type \= "string" then cell~value = 0; end
  if cell~value~isA(.Array) then do elem over cell~value; self~zeroed(elem); end
  else if cell~value~isA(.CppObject) then do name over cell~value~fields; if self~classes~hasIndex(cell~value~className) then if self~hasConstructor(cell~value~className) then iterate; self~zeroed(cell~value~fields[name]); end
::method lineage                           /* the class and all above it; as they are destroyed: the last base first */
  numeric digits 40
  use strict arg className, backwards = 0
  key = className"/"backwards
  if self~lineages~hasIndex(key) then return self~lineages[key]
  line = .array~of(className)
  if self~classes~hasIndex(className) then do
    bases = self~classes[className]["bases"]
    if backwards then do bi = bases~items to 1 by -1; line~appendAll(self~lineage(bases[bi], 1)); end
    else do oneBase over bases; line~appendAll(self~lineage(oneBase)); end
    if self~virtualNames~hasIndex(" on") then do li = line~items to 2 by -1                   /* one of each virtual base, behind all that are derived from it */
      if self~virtualNames~hasIndex(line[li]) then if self~virtualNames[line[li]] = 1 then do ei = li - 1 to 1 by -1; if line[ei] == line[li] then do; line~delete(ei); li -= 1; end; end
    end
    self~lineages[key] = line
  end
  return line
::method checkBases                        /* what the flat table of members cannot hold is refused by name */
  numeric digits 40
  use strict arg decl
  if decl~hasIndex("virtualAt") then do bi = 1 to decl["bases"]~items
    base = decl["bases"][bi]; if \self~classes~hasIndex(base) then do; if decl["virtualAt"][bi] = 1 then raise syntax 93.900 additional ("the virtual base" base "- not supported yet"); iterate; end
    how = decl["virtualAt"][bi] = 1
    if self~virtualNames~hasIndex(base) then if self~virtualNames[base] \= how then raise syntax 93.900 additional (base "as a virtual base in one class and not in another - not supported yet")
    self~virtualNames[base] = how; if how then self~virtualNames[" on"] = 1
  end
  self~lineages = .directory~new
  seen = .directory~new; seen["at"] = .directory~new; fields = .directory~new
  do current over self~lineage(decl["name"])
    if seen~hasIndex("c "current) then raise syntax 93.900 additional ("class" current "twice above" decl["name"] "- not supported yet")
    seen["c "current] = 1
    if \self~classes~hasIndex(current) then iterate
    do m over self~classes[current]["members"]
      if m["node"] \= "field" then iterate
      if m["static"] = 1 then iterate
      if fields~hasIndex(m["name"]) then raise syntax 93.900 additional ("member" m["name"] "in" fields[m["name"]] "and in" current "- the same name twice is not supported yet")
      fields[m["name"]] = current
    end
  end
::method bindingsOf                        /* what T means in a member of this class, called on this object */
  numeric digits 40
  use strict arg object, owner
  own = object~className
  if left(own, pos("<", own"<") - 1) = owner then return object~typeBindings
  return self~bindingsAbove(own, object~typeBindings, owner)
::method bindingsAbove
  numeric digits 40
  use strict arg className, bindings, owner
  if \self~classes~hasIndex(className) then return bindings
  decl = self~classes[className]
  do bi = 1 to decl["bases"]~items
    type = decl["baseTypes"][bi]
    if bindings \= .nil then type = self~substitute(type, bindings)
    next = .nil; if pos("<", type) > 0 then next = self~classBindings(type)
    if decl["bases"][bi] = owner then return next
    if self~lineage(decl["bases"][bi])~hasItem(owner) then return self~bindingsAbove(decl["bases"][bi], next, owner)
  end
  return bindings
::method withTypes                         /* each decltype( ) in a type, worked out where it stands */
  numeric digits 40
  use strict arg type, scope, thisObject
  if pos("<", type) > 0 then type = self~withConstants(type, scope, thisObject)
  do while pos("decltype#", type) > 0
    parse var type before "decltype#" rest
    stop = verify(rest, "0123456789", "N"); if stop = 0 then stop = length(rest) + 1
    node = self~typeNodes[left(rest, stop - 1)]
    found = self~typeOf(node, scope, thisObject)
    if found = "" then raise syntax 93.900 additional ("decltype of this" node["node"] "- not supported yet")
    if found = "string" & node["node"] = "literal" then found = "char*"
    if found = "lambda", pos("set<", before) > 0 | pos("map<", before) > 0 | pos("priority_queue<", before) > 0 then do      /* which one, for it is the comparison */
      if node["node"] = "name" then closure = self~cellOf(node["name"], scope, thisObject); else closure = self~eval(node, scope, thisObject)
      if closure \= .nil then do
        number = 0; do ci = 1 to self~closures~items; if self~closures[ci]~value == closure~value then number = ci; end
        if number = 0 then do; self~closures~append(self~named(closure)); number = self~closures~items; end
        found = "lambda#"number
      end
    end
    type = before || found || substr(rest, stop)
  end
  if pos("_t<", type) > 0 then type = self~stripped(type)
  return type
::method stripped                          /* decay_t<X>, remove_reference_t<X> .. are X here: const and & are not part of a type */
  numeric digits 40
  use strict arg type
  type = changestr("std::", type, "")
  do name over .array~of("decay_t<", "remove_reference_t<", "remove_const_t<", "remove_cv_t<", "remove_cvref_t<")
    do while pos(name, type) > 0
      at = pos(name, type); depth = 1; from = at + length(name)
      do stop = from to length(type); ch = substr(type, stop, 1); if ch = "<" then depth += 1; if ch = ">" then do; depth -= 1; if depth = 0 then leave; end; end
      inner = strip(substr(type, from, stop - from)); if name \= "remove_const_t<" & name \= "remove_cv_t<" then inner = strip(inner, "T", "&")
      if name = "decay_t<", right(inner, 2) = "[]" then inner = left(inner, length(inner) - 2) || "*"
      type = left(type, at - 1) || inner || substr(type, stop + 1)
    end
  end
  return type
::method typeOf                            /* of an expression that is not run; nothing where it is not known */
  numeric digits 40
  use strict arg node, scope, thisObject
  kind = node["node"]
  select
    when kind = "cell" then return node["cell"]~type
    when kind = "lambda" then return "lambda"
    when kind = "literal" then do; if node~hasIndex("litType") then return node["litType"]; return node["type"]; end
    when kind = "name" then do
      cell = self~cellOf(node["name"], scope, thisObject)
      if cell = .nil then return ""
      if cell~value~isA(.CppObject), cell~value~className \= "pair" then return cell~value~className
      return cell~type
    end
    when kind = "cast" | kind = "aggregate" then return self~boundType(node["type"])
    when kind = "ternary" then do
      a = self~typeOf(node["then"], scope, thisObject); b = self~typeOf(node["else"], scope, thisObject)
      if a = b then return a
      return self~commonType(a, b)
    end
    when kind = "unary" then do
      if node["op"] = "&", node["operand"]["node"] = "name" then if self~cellOf(node["operand"]["name"], scope, thisObject) = .nil then if self~hasFunction(node["operand"]["name"]) then return "functionptr"
      inner = self~typeOf(node["operand"], scope, thisObject)
      if inner = "" then return ""
      if node["op"] = "!" then return "bool"
      if node["op"] = "&" then return inner"*"
      if node["op"] = "*", inner = ".iterator" then do                     /* *v.begin(), *std::begin(v) */
        from = node["operand"]; holder = ""
        if from["node"] = "call" then do
          if from["callee"]["node"] = "member", pos("begin", from["callee"]["member"]) > 0 then holder = self~typeOf(from["callee"]["object"], scope, thisObject)
          if from["callee"]["node"] = "name", pos("begin", from["callee"]["name"]) > 0, from["args"]~items = 1 then holder = self~typeOf(from["args"][1], scope, thisObject)
        end
        if right(holder, 2) = "[]" then return left(holder, length(holder) - 2)
        if holder = "string" then return "char"
        if pos("map<", holder) > 0 then return "pair<" || self~typeParts(holder)[1] || "," || self~typeParts(holder)[2] || ">"
        if pos("<", holder) > 0 then return self~typeParts(holder)[1]
        return ""
      end
      if node["op"] = "*", self~classes~hasIndex(inner) then do; m = self~findMethod(inner, "operator*", 0); if m = .nil then return ""; return strip(self~boundType(m["type"]), "T", "&"); end
      if node["op"] = "*" then do; if right(inner, 1) = "*" then return left(inner, length(inner) - 1); if right(inner, 2) = "[]" then return left(inner, length(inner) - 2); return ""; end
      if self~classes~hasIndex(inner) then do; m = self~findMethod(inner, "operator" || node["op"], 0); if m = .nil then return ""; return strip(self~boundType(m["type"]), "T", "&"); end
      if wordpos(node["op"], "- + ~") > 0 then return self~promotedType(inner)
      return inner
    end
    when kind = "index" then do
      inner = self~typeOf(node["object"], scope, thisObject)
      if inner = "string" then return "char"
      if right(inner, 2) = "[]" then return left(inner, length(inner) - 2)
      if right(inner, 1) = "*" then return left(inner, length(inner) - 1)
      if pos("map<", inner) > 0 then return self~typeParts(inner)[2]
      if wordpos(left(inner, pos("<", inner"<") - 1), "vector deque array") > 0 then return self~typeParts(inner)[1]
      return ""
    end
    when kind = "member" then do
      inner = strip(self~typeOf(node["object"], scope, thisObject), "T", "*")
      if self~classes~hasIndex(inner) then return self~fieldType(inner, node["member"])
      return ""
    end
    when kind = "binary" then do
      if wordpos(node["op"], "== != < > <= >= && ||") > 0 then return "bool"
      a = self~typeOf(node["left"], scope, thisObject); b = self~typeOf(node["right"], scope, thisObject)
      if a = "" | b = "" then return ""
      if a = "string" | b = "string" then return "string"
      if self~numberOf(a)~type = "void" | self~numberOf(b)~type = "void" then do
        if right(a, 1) = "*" | a = ".iterator", wordpos(node["op"], "+ -") > 0, right(b, 1) \= "*", b \= ".iterator" then return a
        if (right(a, 1) = "*" & right(b, 1) = "*") | (a = ".iterator" & b = ".iterator"), node["op"] = "-" then return "long"
        return ""
      end
      if wordpos(node["op"], "<< >>") > 0 then return self~promotedType(a)
      return self~commonType(self~promotedType(a), self~promotedType(b))
    end
    when kind = "call" then do
      callee = node["callee"]
      if callee["node"] = "name" then do
        cell = self~cellOf(callee["name"], scope, thisObject)
        given = .array~new
        do argNode over node["args"]
          made = self~typeOf(argNode, scope, thisObject); if made = "" then return ""
          given~append(self~sampleOf(made))
        end
        if cell \= .nil then do
          if left(cell~type, 9) = "function<" then return strip(left(self~elementType(cell~type), pos("(", self~elementType(cell~type)) - 1))
          if cell~type = "lambda" then do
            if cell~value["returns"] \= "auto" then return self~boundType(cell~value["returns"])
            inside = .CppScope~new(self~globals)
            do capName over cell~value["captures"]; inside~vars[capName] = cell~value["captures"][capName]; end
            if cell~value~hasIndex("scopeVars") then do capName over cell~value["scopeVars"]; if \inside~vars~hasIndex(capName) then inside~vars[capName] = cell~value["scopeVars"][capName]; end
            return self~typeOfBody(cell~value["body"], cell~value["params"], given, inside)
          end
          return ""
        end
        if wordpos(callee["name"], "std::declval declval") > 0, callee~hasIndex("templateArgs") then return strip(self~boundType(callee["templateArgs"][1]), "T", "&")
        if wordpos(callee["name"], "std::begin std::end begin end std::cbegin std::cend") > 0 then return ".iterator"
        if wordpos(callee["name"], "std::forward std::move") > 0, node["args"]~items = 1 then return self~typeOf(node["args"][1], scope, thisObject)
        select
          when wordpos(callee["name"], "std::accumulate std::reduce std::inner_product std::transform_reduce") > 0, node["args"]~items > 2 + (callee["name"] = "std::inner_product") then return given[3 + (callee["name"] = "std::inner_product")]~type
          when wordpos(callee["name"], "std::max std::min std::clamp std::abs") > 0, node["args"]~items > 0 then return given[1]~type
          when callee["name"] = "std::to_string" then return "string"
          when wordpos(callee["name"], "std::count std::count_if std::distance") > 0 then return "long"
          when wordpos(callee["name"], "std::sqrt std::pow std::sin std::cos std::exp std::log std::floor std::ceil std::round") > 0, node["args"]~items > 0 then return word("double" given[1]~type, 1 + (cppWidth(given[1]~type) > 0 & node["args"]~items = 1))
          when wordpos(callee["name"], "std::any_of std::all_of std::none_of std::equal std::is_sorted std::binary_search") > 0 then return "bool"
          otherwise nop
        end
        known = self~boundType(changestr("std::", callee["name"], "")); if self~isPlainType(known) then return known
        key = callee["name"] || "/" || given~items
        if \self~functions~hasIndex(key) then return ""
        decl = self~functions[key][1]
        if self~functions[key]~items > 1 then do
          best = -999; do candidate over self~functions[key]; score = self~fitness(candidate["params"], given); if score > best then do; best = score; decl = candidate; end; end
        end
        gives = strip(strip(decl["type"], "T", "&"))
        if gives \= "auto", \decl~hasIndex("templateParams") then return gives
        self~pendingBindings = .nil; self~bindTemplate(decl, given); own = self~pendingBindings; self~pendingBindings = .nil
        if own \= .nil then do; self~callDepth += 1; self~bindingStack[self~callDepth] = own; end
        if gives \= "auto" then found = self~boundType(gives); else found = self~typeOfBody(decl["body"], decl["params"], given, .CppScope~new(self~globals))
        if own \= .nil then self~callDepth -= 1
        return found
      end
      if callee["node"] = "member" then do
        inner = strip(self~typeOf(callee["object"], scope, thisObject), "T", "*"); name = callee["member"]
        if self~classes~hasIndex(inner) then do
          self~asking = 1; m = self~findMethod(inner, name, node["args"]~items); self~asking = 0; if m = .nil then return ""
          return strip(strip(self~boundType(m["type"]), "T", "&"))
        end
        if wordpos(name, "size length count capacity") > 0 then return "size_t"
        if wordpos(name, "front back at top") > 0, pos("<", inner) > 0, pos("map<", inner) = 0 then return self~typeParts(inner)[1]
        if wordpos(name, "begin end") > 0 then return ".iterator"
      end
      return ""
    end
    otherwise return ""
  end
::method sampleOf                          /* a value of this type, to choose an overload with */
  numeric digits 40
  use strict arg type
  if self~classes~hasIndex(type) then return .CppValue~new(type, .CppObject~new(type))
  if type = "lambda" | type = "functionptr" | type = ".iterator" then return .CppValue~new(type, .nil)
  return self~defaultValue(type)
::method typeOfBody                        /* what auto is, from the first return */
  numeric digits 40
  use strict arg body, params, given, scope
  do pi = 1 to min(params~items, given~items)
    if params[pi]["name"] = "" then iterate
    cell = given[pi]; bare = strip(strip(params[pi]["type"], "T", "&"))
    if bare \= "auto", bare \= "pack" then do; bare = self~boundType(bare); if self~isPlainType(bare) then cell = self~sampleOf(bare); end
    scope~vars[params[pi]["name"]] = cell
  end
  if body["node"] \= "block" then return ""
  do stmt over body["stmts"]
    if stmt["node"] = "return" then do; if stmt["expr"] = .nil then return "void"; return self~typeOf(stmt["expr"], scope, .nil); end
    if stmt["node"] \= "expr" then return ""
  end
  return "void"
::method constraintsHold
  numeric digits 40
  use strict arg decl, args, own = .nil
  if own = .nil then do
    kept = self~pendingTemplateArgs; self~pendingBindings = .nil
    self~bindTemplate(decl, args); own = self~pendingBindings; self~pendingBindings = .nil; self~pendingTemplateArgs = kept
  end
  self~callDepth += 1; self~bindingStack[self~callDepth] = own
  good = 1
  inside = self~globals
  do needs over decl["requires"]; if needs["node"] = "requires" then if inside == self~globals then do                     /* requires requires { t.x; }: t is the parameter */
    inside = .CppScope~new(self~globals); do pi = 1 to min(args~items, decl["params"]~items); if decl["params"][pi]["name"] \= "" then inside~define(decl["params"][pi]["name"], args[pi]~copy); end
  end; end
  do needs over decl["requires"]; if good then good = self~truthOf(self~eval(needs, inside, .nil)); end
  self~callDepth -= 1
  return good
::method isTrait
  numeric digits 40
  use strict arg name
  bare = name; if left(bare, 5) = "std::" then bare = substr(bare, 6)
  if left(bare, 3) = "is_" then return 1
  return left(name, 5) = "std::" & wordpos(bare, "integral signed_integral unsigned_integral floating_point same_as convertible_to derived_from input_iterator forward_iterator bidirectional_iterator random_access_iterator contiguous_iterator totally_ordered equality_comparable copyable movable semiregular regular copy_constructible move_constructible default_initializable") > 0
::method holds                             /* a concept, or a question of <type_traits>, for these types */
  numeric digits 40
  use strict arg name, types
  if self~concepts~hasIndex(name) then do
    decl = self~concepts[name]; own = .directory~new
    do ti = 1 to decl["templateParams"]~items; if ti <= types~items then own[decl["templateParams"][ti]] = types[ti]; end
    self~callDepth += 1; self~bindingStack[self~callDepth] = own
    good = self~truthOf(self~eval(decl["expr"], self~globals, .nil))
    self~callDepth -= 1
    return good
  end
  bare = name; if left(bare, 5) = "std::" then bare = substr(bare, 6)
  if right(bare, 7) = "::value" then bare = left(bare, length(bare) - 7)
  if right(bare, 2) = "_v" then bare = left(bare, length(bare) - 2)
  type = changestr("std::", types[1], ""); other = ""; if types~items > 1 then other = changestr("std::", types[2], "")
  if left(type, 1) = "?" then raise syntax 93.900 additional ("the template argument" substr(type, 2) "is not known here - not supported yet")
  do one over .array~of(type, other)
    if one = "" | datatype(one, "W") then iterate
    bareOne = strip(one, "T", "*&"); if verify(bareOne, "<>()[]., :#", "M") > 0 then iterate
    if \self~wordsKnown(bareOne) then raise syntax 93.900 additional ("the type" bareOne "is not known here - not supported yet")
  end
  plain = "bool char short int unsigned long size_t"
  whole = wordpos(type, plain) > 0 | wordpos(word(type, 1), "signed unsigned") > 0 & right(type, 1) \= "*" | type = "long long"
  float = cppWidth(type) > 0; if right(type, 1) = "&", self~enumTypes~hasIndex(strip(type, "T", "&")) | self~classes~hasIndex(strip(type, "T", "&")) then if wordpos(bare, "is_same same_as is_base_of derived_from is_convertible convertible_to is_reference is_lvalue_reference is_rvalue_reference is_class is_enum is_integral integral is_floating_point floating_point is_pointer is_void is_array is_arithmetic") = 0 then raise syntax 93.900 additional (name "of a reference - not supported yet")
  signedOne = whole & word(type, 1) \= "unsigned" & type \= "size_t" & type \= "bool"
  select
    when bare = "is_integral" | bare = "integral" then return whole
    when bare = "is_floating_point" | bare = "floating_point" then return float
    when bare = "is_arithmetic" then return whole | float
    when bare = "is_signed" then return signedOne | float
    when bare = "is_unsigned" then return whole & \signedOne
    when bare = "signed_integral" then return signedOne
    when bare = "unsigned_integral" then return whole & \signedOne
    when bare = "is_pointer" then return right(type, 1) = "*" | type = "functionptr"
    when bare = "is_array" then return right(type, 1) = "]"
    when bare = "is_same" | bare = "same_as" then return type == other
    when bare = "is_void" then return type = "void"
    when bare = "is_lvalue_reference" then return right(type, 1) = "&" & right(type, 2) \= "&&"
    when bare = "is_rvalue_reference" then return right(type, 2) = "&&"
    when bare = "is_reference" then return right(type, 1) = "&"
    when bare = "is_enum" then return self~enumTypes~hasIndex(type)
    when bare = "is_class" then return self~classes~hasIndex(type) & self~classes[type]["kind"] \= "union" | type = "string" | (pos("<", type) > 0 & right(type, 1) \= "*")
    when bare = "is_base_of" | bare = "derived_from" then do
      if bare = "derived_from" then do; hold = type; type = other; other = hold; end
      if \self~classes~hasIndex(type) | \self~classes~hasIndex(other) then return 0
      return self~classIsA(other, type)
    end
    when bare = "input_iterator" | bare = "forward_iterator" | bare = "bidirectional_iterator" | bare = "random_access_iterator" | bare = "contiguous_iterator" then do
      if right(type, 1) = "*", type \= "void*" then return 1
      if left(type, 10) \= ".iterator<" then do
        if self~classes~hasIndex(type) | type = ".iterator" then raise syntax 93.900 additional (name "of" type "- not supported yet")
        return 0
      end
      parts = self~typeParts(type); kind = ""; if parts~items > 1 then kind = parts[2]
      if bare = "random_access_iterator" then return kind = ""
      if bare = "contiguous_iterator" then do; if kind = "" then raise syntax 93.900 additional (name "of an iterator - not supported yet"); return 0; end
      if bare = "bidirectional_iterator" then return kind \= "forward"
      return 1
    end
    when bare = "totally_ordered" | bare = "equality_comparable" then do
      if whole | float | type = "string" | type = "string_view" | right(type, 1) = "*" | self~enumTypes~hasIndex(type) then return 1
      if self~classes~hasIndex(type) then do
        cell = .CppValue~new(type, .CppObject~new(type)); two = .array~of(cell)
        equal = self~findMethod(type, "operator==", 1) \= .nil | self~freeFunction("operator==", .array~of(cell, cell)) \= ""
        if bare = "equality_comparable" then return equal
        less = self~findMethod(type, "operator<=>", 1) \= .nil | self~findMethod(type, "operator<", 1) \= .nil | self~freeFunction("operator<", .array~of(cell, cell)) \= "" | self~freeFunction("operator<=>", .array~of(cell, cell)) \= ""
        return equal & less
      end
      if pos("<", type) > 0, wordpos(left(type, pos("<", type) - 1), "vector deque list array pair tuple optional set map") > 0 then do
        do part over self~typeParts(type); if datatype(part, "W") then iterate; if \self~holds("std::"bare, .array~of(part)) then return 0; end
        return 1
      end
      return 0
    end
    when wordpos(bare, "copyable movable semiregular regular copy_constructible move_constructible default_initializable") > 0 then do
      if whole | float | type = "string" | type = "string_view" | right(type, 1) = "*" | self~enumTypes~hasIndex(type) then return 1
      if left(type, 11) = "unique_ptr<" then return wordpos(bare, "movable move_constructible default_initializable") > 0
      if left(type, 11) = "shared_ptr<" then return 1
      if pos("<", type) > 0, wordpos(left(type, pos("<", type) - 1), "vector deque list set map") > 0 then return bare \= "regular" | self~holds("std::equality_comparable", .array~of(type))
      raise syntax 93.900 additional (name "of" type "- not supported yet")
    end
    when bare = "is_polymorphic" then return self~classes~hasIndex(type) & self~hasVirtual(type)
    when bare = "is_convertible" | bare = "convertible_to" then do
      if type == other then return 1
      if (whole | float), self~numberOf(other)~type \= "void" then return 1
      if type = "char*", other = "string" then return 1
      if other = "bool" & right(type, 1) = "*" then return 1
      if self~classes~hasIndex(type), \self~classes~hasIndex(other), other \= "string_view" then do
        do current over self~lineage(type); if self~classes~hasIndex(current) then do m over self~classes[current]["members"]; if m["node"] = "method", left(m["name"], 9) = "operator ", m["explicit"] \= 1 then raise syntax 93.900 additional (name "of" type "and" other "- not supported yet"); end; end
        return 0
      end
      if self~classes~hasIndex(type) | self~classes~hasIndex(other) | right(type, 1) = "*" | right(other, 1) = "*" | pos("function", type || other) > 0 then raise syntax 93.900 additional (name "of" type "and" other "- not supported yet")
      if wordpos(type, "string string_view") > 0, wordpos(other, "string string_view") > 0 then return type = "string"
      return 0                                                                 /* numbers, strings and containers of different kinds */
    end
    otherwise raise syntax 93.900 additional (name "- not supported yet")
  end
::method streamOf                          /* the state of this stream */
  numeric digits 40
  use strict arg cell
  if cell~type = "istream" then return self~cinStream
  if cell~type = "ostream", cell~value = "cout" then return self~coutStream
  if cell~stream = .nil then cell~stream = .CppStream~new
  return cell~stream
::method sourceOf                          /* the text a stream reads from */
  numeric digits 40
  use strict arg cell
  if cell~type = "istream" then return self~input
  if cell~type = "stringstream" then return cell~value
  if self~dummyFiles~hasIndex(cell~value) then return self~dummyFiles[cell~value]
  return ""
::method streamFails
  numeric digits 40
  use strict arg cell
  cell~failed = 1; if cell~type = "istream" then self~cinFailed = 1
::method writeTo
  numeric digits 40
  use strict arg cell, given
  st = self~streamOf(cell)
  if given~type = "manipulator" then text = st~set(given~value)
  else do
    if left(given~type, 7) = "bitset<" then whole = self~bitsetString(given)
    else if right(given~type, 2) = "[]", given~value~isA(.Array) then do
      whole = ""
      do charCell over given~value
        code = charCell~value; if \datatype(code, "N") then code = c2d(code)
        if code = 0 then leave
        whole ||= d2c((code // 256 + 256) // 256, 1)
      end
    end
    else if left(given~type, 9) = "optional<" | left(given~type, 8) = "variant<" | (pos("<", given~type) > 0 & given~value~isA(.Array)) then raise syntax 93.900 additional ("<< of a" given~type "- does not compile")
    else whole = given~toString
    text = st~shown(given, whole)
  end
  if text == "" then return
  select
    when cell~type = "stringstream" then do
      if st~begun then raise syntax 93.900 additional ("<< over the text a stream was given - not supported yet")
      cell~value ||= text
    end
    when cell~type = "ofstream" then do; self~dummyFiles[cell~value] ||= text; self~recordWrite(cell~value, "", given); end
    when cell~value = "cerr" then self~errorOutput ||= text
    otherwise self~output = self~output || text
  end
::method readInto                          /* in >> x */
  numeric digits 40
  use strict arg cell, node, scope, thisObject
  st = self~streamOf(cell)
  blanks = "20090a0b0c0d"x
  if node["node"] = "call" then if node["callee"]["name"] = "std::quoted" | node["callee"]["name"] = "quoted" then return self~readQuoted(cell, node, scope, thisObject)
  if node["node"] = "name" then if self~placeOf(node["name"], scope, thisObject) = .nil then do
    given = self~eval(node, scope, thisObject)
    if given~type = "manipulator" then do
      if given~value = "ws" then do; text = self~sourceOf(cell); at = verify(text, blanks, "N", st~readAt); if at = 0 then do; at = length(text) + 1; st~ended = 1; end; st~readAt = at; end
      else call skip st~set(given~value)
      return cell
    end
  end
  ref = self~lvalue(node, scope, thisObject); existing = ref["holder"][ref["key"]]
  if existing~value~isA(.CppObject) then do
    via = self~freeFunction("operator>>", .array~of(cell, existing)); if via = "" then raise syntax 93.900 additional ("no operator>> for" existing~value~className "- does not compile")
    self~callFunction(via, .array~of(cell, existing), thisObject)
    return cell
  end
  if cell~failed then return cell
  if self~enumTypes~hasIndex(existing~type) then do; via = self~freeFunction("operator>>", .array~of(cell, existing)); if via \= "" then do; self~callFunction(via, .array~of(cell, existing), thisObject); return cell; end; end
  type = existing~type; text = self~sourceOf(cell)
  at = 0; if st~readAt <= length(text) then at = verify(text, blanks, "N", st~readAt)
  if at = 0 then do; st~readAt = length(text) + 1; st~ended = 1; self~streamFails(cell); return cell; end
  select
    when type = "char" | type = "signed char" | type = "unsigned char" then do
      existing~value = self~convert(.CppValue~new("char", c2d(substr(text, at, 1))), type)~value; st~readAt = at + 1
    end
    when type = "string" then do
      stop = verify(text, blanks, "M", at); if stop = 0 then do; stop = length(text) + 1; st~ended = 1; end
      existing~value = substr(text, at, stop - at); st~readAt = stop
    end
    when cppWidth(type) > 0 | self~numberOf(type)~type \= "void" then do
      from = at; at += pos(substr(text, at, 1), "+-") > 0
      if cppWidth(type) > 0 then do
        stop = verify(text" ", "0123456789", "N", at); digits = stop - at
        if substr(text, stop, 1) = "." then do; more = verify(text" ", "0123456789", "N", stop + 1); digits += more - stop - 1; stop = more; end
        if digits > 0, pos(translate(substr(text, stop, 1)), "E") > 0 then do
          expAt = stop + 1; expAt += pos(substr(text, expAt, 1), "+-") > 0 & substr(text, expAt, 1) \== ""
          more = verify(text" ", "0123456789", "N", expAt)
          if more = expAt then digits = 0                                        /* 1e and nothing more: it fails */
          stop = more
        end
      end
      else do
        known = "0123456789"; if st~base = 16 then known = "0123456789abcdefABCDEF"; if st~base = 8 then known = "01234567"
        stop = verify(text" ", known, "N", at); digits = stop - at
      end
      st~readAt = stop; if stop > length(text) then st~ended = 1
      if digits = 0 then do; existing~value = 0; existing~initialized = 1; self~streamFails(cell); return cell; end
      word = substr(text, from, stop - from)
      if cppWidth(type) > 0 then existing~value = self~convert(.CppValue~new(type, cppNearest(word + 0, cppWidth(type))), type)~value
      else do
        if st~base \= 10 then do
          minus = left(word, 1) = "-"; word = strip(word, "L", "+-"); number = 0
          do di = 1 to length(word); number = number * st~base + pos(translate(substr(word, di, 1)), "0123456789ABCDEF") - 1; end
          word = number; if minus then word = -number
        end
        word += 0; first = word; last = word
        range = self~rangeOf(type); parse var range low high
        if word < 0, left(type, 8) = "unsigned" | type = "size_t" then raise syntax 93.900 additional (">> of a negative number into" type "- not supported yet")
        if type = "bool", word > 1 then do; word = 1; self~streamFails(cell); end
        if word < low then do; word = low; self~streamFails(cell); end
        if word > high then do; word = high; self~streamFails(cell); end
        existing~value = word
      end
    end
    otherwise raise syntax 93.900 additional (">> into a" type "- not supported yet")
  end
  existing~initialized = 1
  if cell~type = "istream" then do; existing~tainted = 1; self~recordWrite(ref["key"], "", existing); end
  return cell
  skip: return
::method rangeOf
  numeric digits 40
  use strict arg type
  select
    when type = "bool" then return 0 1
    when type = "short" then return -32768 32767
    when type = "unsigned short" then return 0 65535
    when type = "int" then return -2147483648 2147483647
    when type = "unsigned" then return 0 4294967295
    when type = "size_t" | word(type, 1) = "unsigned" then return 0 18446744073709551615
    otherwise return -9223372036854775808 9223372036854775807
  end
::method streamMethod
  numeric digits 40
  use strict arg cell, member, args
  st = self~streamOf(cell); none = .CppValue~new("void", 0)
  if args~items > 0, args[1]~type = "manipulator" then flag = args[1]~value; else flag = ""
  select
    when member = "str" & cell~type = "stringstream" then do
      if args~items = 0 then return .CppValue~new("string", cell~value)
      cell~value = args[1]~toString; st~readAt = 1; st~begun = args[1]~toString \== ""
      return none
    end
    when member = "clear" & args~items = 0 then do; cell~failed = 0; st~ended = 0; if cell~type = "istream" then self~cinFailed = 0; return none; end
    when member = "setstate" & args~items = 1 & flag = "" then do
      bits = args[1]~value; if bits // 2 = 1 then raise syntax 93.900 additional ("setstate(badbit) - not supported yet")
      if bits % 4 // 2 = 1 then self~streamFails(cell); if bits % 2 // 2 = 1 then st~ended = 1
      return none
    end
    when member = "rdstate" then return .CppValue~new("int", 4 * cell~failed + 2 * st~ended)
    when member = "eof" then return .CppValue~new("bool", st~ended)
    when member = "fail" then return .CppValue~new("bool", cell~failed)
    when member = "bad" then return .CppValue~new("bool", 0)
    when member = "good" then return .CppValue~new("bool", \cell~failed & \st~ended)
    when member = "precision" | member = "width" then do
      was = .CppValue~new("long", st~send(member))
      if args~items > 0 then st~send(member"=", args[1]~value)
      return was
    end
    when member = "fill" then do
      was = .CppValue~new("char", c2d(st~fill)); if args~items > 0 then st~fill = left(args[1]~toString, 1)
      return was
    end
    when member = "setf" & flag \= "" then do; call skip st~set(flag); return none; end
    when member = "unsetf" & flag \= "" then do
      select
        when flag = "floatfield" | flag = "fixed" | flag = "scientific" then st~fixed = 0
        when flag = "boolalpha" | flag = "uppercase" | flag = "showpos" | flag = "showbase" then call skip st~set("no"flag)
        otherwise raise syntax 93.900 additional ("unsetf of" flag "- not supported yet")
      end
      return none
    end
    when member = "flush" then return cell
    when member = "tie" | member = "sync_with_stdio" then return none
    when member = "put" then do; hold = st~width; st~width = 0; self~writeTo(cell, self~convert(args[1], "char")); st~width = hold; return cell; end
    when member = "write" then do
      hold = st~width; st~width = 0; text = self~convert(args[1], "string")~value
      if args[2]~value > length(text) then raise syntax 93.900 additional ("write beyond the text - UB refused")
      self~writeTo(cell, .CppValue~new("string", left(text, args[2]~value))); st~width = hold
      return cell
    end
    when member = "close" then return none
    when member = "is_open" then return .CppValue~new("bool", 1)
    when wordpos(member, "get peek ignore") > 0, wordpos(cell~type, "stringstream istream ifstream") > 0 then do
      text = self~sourceOf(cell); over = st~readAt > length(text) | cell~failed
      if member = "peek" then do; if over then do; st~ended = 1; return .CppValue~new("int", -1); end; return .CppValue~new("int", c2d(substr(text, st~readAt, 1))); end
      if member = "ignore" then do
        count = 1; if args~items > 0 then count = args[1]~value
        do while count > 0 & st~readAt <= length(text)
          ch = substr(text, st~readAt, 1); st~readAt += 1; count -= 1
          if args~items > 1 then if c2d(ch) = args[2]~value then return cell
        end
        if count > 0 then st~ended = 1
        return cell
      end
      if over then do; st~ended = 1; self~streamFails(cell); if args~items = 0 then return .CppValue~new("int", -1); return cell; end
      code = c2d(substr(text, st~readAt, 1)); st~readAt += 1
      if args~items = 0 then return .CppValue~new("int", code)
      args[1]~value = self~convert(.CppValue~new("char", code), args[1]~type)~value; args[1]~initialized = 1
      return cell
    end
    otherwise raise syntax 93.900 additional ("a stream has no method" member "here - not supported yet")
  end
  skip: return
::method plainOf                           /* an object with one conversion operator, as what that gives */
  numeric digits 40
  use strict arg cell, must = 1
  found = .array~new
  do current over self~lineage(cell~value~className)
    if \self~classes~hasIndex(current) then iterate
    do m over self~classes[current]["members"]
      if m["node"] = "method", left(m["name"], 9) = "operator ", m["explicit"] \= 1 then found~append(m)
    end
  end
  if found~items = 1 then return self~convert(self~invoke(found[1], .array~new, cell~value), self~boundType(found[1]["type"]))
  if must = 0 then return .nil
  if found~items = 0 then do; truth = self~truthAbove(cell~value~className); if truth \= .nil then return truth; end
  if found~items = 0 then raise syntax 93.900 additional ("no such operator for" cell~value~className "- does not compile")
  raise syntax 93.900 additional (cell~value~className "has more than one conversion operator - not supported yet")
::method throwStd                          /* what the library throws */
  numeric digits 40
  use strict arg kind
  self~pendingThrow = .CppValue~new("string", "std::"kind)
  raise syntax 93.900 additional ("CPP_THROW std::"kind)
::method wholeNumber                       /* std::stoi and its kin */
  numeric digits 40
  use strict arg name, args
  text = args[1]~toString; bare = substr(name, lastpos(":", name) + 1); base = 10
  if args~items > 2 then base = args[3]~value
  if base < 2 | base > 36 then raise syntax 93.900 additional (bare "with base" base "- not supported yet")
  at = verify(text, "20090a0b0c0d"x, "N"); if at = 0 then self~throwStd("invalid_argument")
  minus = substr(text, at, 1) = "-"; at += pos(substr(text, at, 1), "+-") > 0
  if base = 16, translate(substr(text, at, 2)) = "0X", pos(translate(substr(text, at + 2, 1)), "0123456789ABCDEF") > 0, length(text) >= at + 2 then at += 2
  number = 0; from = at
  do at = at to length(text)
    digit = pos(translate(substr(text, at, 1)), "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ") - 1
    if digit < 0 | digit >= base then leave
    number = number * base + digit
    if number > 1e30 then leave
  end
  if at = from then self~throwStd("invalid_argument")
  if minus then number = -number
  type = "int"; if bare = "stol" | bare = "stoll" then type = "long"; if bare = "stoul" | bare = "stoull" then type = "unsigned long"
  if type = "unsigned long" then do; if abs(number) > 18446744073709551615 then self~throwStd("out_of_range"); number = self~convert(.CppValue~new("raw", number), type)~value; end
  range = self~rangeOf(type); parse var range low high
  if number < low | number > high then self~throwStd("out_of_range")
  self~tellPlace(args, at - 1)
  return .CppValue~new(type, number)
::method realNumber                        /* std::stod, std::stof */
  numeric digits 40
  use strict arg name, args
  text = args[1]~toString; at = verify(text, "20090a0b0c0d"x, "N"); if at = 0 then self~throwStd("invalid_argument")
  best = 0
  do stop = length(text) to at by -1
    piece = substr(text, at, stop - at + 1)
    if verify(piece, "0123456789+-.eE") = 0, datatype(piece, "N") then do; best = stop; leave; end
  end
  if best = 0 then do
    if verify(translate(substr(text, at, 3)), "INFA0X", "M") > 0 then raise syntax 93.900 additional (name "of" text "- not supported yet")
    self~throwStd("invalid_argument")
  end
  self~tellPlace(args, best)
  type = "double"; if right(name, 4) = "stof" then type = "float"; if right(name, 5) = "stold" then type = "float80"
  return .CppValue~new(type, cppNearest(piece + 0, cppWidth(type)))
::method tellPlace
  numeric digits 40
  use strict arg args, read
  if args~items < 2 then return
  if \args[2]~value~isA(.Directory) then return
  cell = args[2]~value["holder"][args[2]~value["key"]]; cell~value = read; cell~initialized = 1
::method samePlace
  numeric digits 40
  use strict arg a, b
  if a["holder"] == b["holder"] & a["key"] = b["key"] then do
    if a~hasIndex("offset") | b~hasIndex("offset") then do; x = 0; y = 0; if a~hasIndex("offset") then x = a["offset"]; if b~hasIndex("offset") then y = b["offset"]; return x = y; end
    return 1
  end
  do one over .array~of(a, b)                                                  /* this, &x and a pointer into an array may be one object */
    if one["holder"]~isA(.Array) then do; if \datatype(one["key"], "W") then return 0; if one["key"] < 1 then return 0; end
    if one~hasIndex("offset") then if one["offset"] \= 0 then return 0
  end
  x = a["holder"][a["key"]]; y = b["holder"][b["key"]]
  if x = .nil | y = .nil then return 0
  if x == y then return 1
  if \x~isA(.CppValue) | \y~isA(.CppValue) then return 0
  if \x~value~isA(.CppObject) then return 0
  return x~value == y~value
::method heldBy                            /* which alternative a variant holds, from 1 */
  numeric digits 40
  use strict arg cell
  parts = self~typeParts(cell~type); found = 0
  do pi = 1 to parts~items
    if \self~isOfType(cell~value, parts[pi]) then iterate
    if found > 0 then raise syntax 93.900 additional ("a variant with" parts[pi] "twice - not supported yet")
    found = pi
  end
  if found = 0 then raise syntax 93.900 additional ("what this" cell~type "holds is not known here - not supported yet")
  return found
::method isOfType
  numeric digits 40
  use strict arg cell, type
  type = strip(self~boundType(type)); if left(type, 5) = "std::" then type = substr(type, 6)
  given = cell~type; if cell~value~isA(.CppObject), given \= "pair" then given = cell~value~className
  if given = "nullptr" then return type = "nullptr_t"
  if given = "pair" then do
    if left(type, 5) \= "pair<" then return 0
    parts = self~typeParts(type)
    return self~isOfType(cell~value~fields["first"], parts[1]) & self~isOfType(cell~value~fields["second"], parts[2])
  end
  return space(given) == space(type) | wordpos(given, "size_t") > 0 & type = "unsigned long" | wordpos(type, "size_t") > 0 & given = "unsigned long"
::method alternative                       /* get<1> or get<int>, from 1 */
  numeric digits 40
  use strict arg type, wanted
  parts = self~typeParts(type)
  if datatype(wanted, "W") then do; if wanted < 0 | wanted >= parts~items then raise syntax 93.900 additional (type "has no alternative" wanted "- does not compile"); return wanted + 1; end
  wanted = changestr("std::", wanted, "")
  do pi = 1 to parts~items; if changestr("std::", self~boundType(parts[pi]), "") == wanted then return pi; end
  raise syntax 93.900 additional (type "has no alternative" wanted "- does not compile")
::method chosen                            /* the alternative that a value goes to */
  numeric digits 40
  use strict arg value, type
  parts = self~typeParts(type); given = value~type; if value~value~isA(.CppObject), given \= "pair" then given = value~value~className
  do pi = 1 to parts~items
    if self~isOfType(value, parts[pi]) then return self~store(value, parts[pi], 1)
  end
  fits = .array~new; numbers = "short int long"
  do part over parts
    part = strip(self~boundType(part)); if left(part, 5) = "std::" then part = substr(part, 6)
    select
      when given = "char*" | given = "char[]" | given = "string" & value~isLiteral = 1 then if part = "string" then fits~append(part)
      when given = "float" & part = "double" then fits~append(part)
      when wordpos(given, "bool char short") > 0 & wordpos(part, "int long") > 0 then fits~append(part)
      when given = "int" & part = "long" then fits~append(part)
      when self~classes~hasIndex(part) & self~hasConstructor(part) & \self~classes~hasIndex(given) & given \= "string" then raise syntax 93.900 additional ("which alternative of" type "takes a" given "- not supported yet")
      when left(part, 9) = "function<" & (given = "lambda" | given = "functionptr") then fits~append(part)
      otherwise nop
    end
  end
  if fits~items = 1 then return self~store(value, fits[1], 1)
  raise syntax 93.900 additional ("which alternative of" type "takes a" given "- not supported yet")
::method madeUp                            /* a != b from ==, and the four from <=>, also turned round */
  numeric digits 40
  use strict arg op, left, right, thisObject
  if wordpos(op, "== != < > <= >=") = 0 then return .nil
  if op = "!=" then do
    m = .nil; if left~value~isA(.CppObject) then m = self~findMethod(left~value~className, "operator==", 1, .array~of(right))
    if m \= .nil then return .CppValue~new("bool", \self~truthOf(self~invoke(m, .array~of(right), left~value)))
    via = self~freeFunction("operator==", .array~of(left, right)); if via \= "" then return .CppValue~new("bool", \self~truthOf(self~callFunction(via, .array~of(left, right), thisObject)))
  end
  if op = "==" | op = "!=" then do
    if right~value~isA(.CppObject) then do                                    /* 3 == x is x == 3 */
      m = self~findMethod(right~value~className, "operator==", 1, .array~of(left))
      if m \= .nil then do; alike = self~truthOf(self~invoke(m, .array~of(left), right~value)); if op = "!=" then alike = \alike; return .CppValue~new("bool", alike); end
    end
    return .nil
  end
  which = self~threeWay(left, right, thisObject); if which = .nil then return .nil
  select
    when op = "<" then return .CppValue~new("bool", which < 0)
    when op = ">" then return .CppValue~new("bool", which > 0)
    when op = "<=" then return .CppValue~new("bool", which <= 0)
    otherwise return .CppValue~new("bool", which >= 0)
  end
::method threeWay                          /* a <=> b as -1, 0, 1, or .nil without such an operator */
  numeric digits 40
  use strict arg left, right, thisObject
  if left~value~isA(.CppObject) then do
    m = self~findMethod(left~value~className, "operator<=>", 1, .array~of(right))
    if m \= .nil then return self~invoke(m, .array~of(right), left~value)~value
  end
  via = self~freeFunction("operator<=>", .array~of(left, right)); if via \= "" then return self~callFunction(via, .array~of(left, right), thisObject)~value
  if right~value~isA(.CppObject) then do
    m = self~findMethod(right~value~className, "operator<=>", 1, .array~of(left))
    if m \= .nil then return -self~invoke(m, .array~of(left), right~value)~value
  end
  return .nil
::method eachMember                        /* a defaulted == or <=>: the bases, then the members, in order */
  numeric digits 40
  use strict arg op, mine, other
  its = other~value; order = .array~new
  do current over self~lineage(mine~className, 1); order~insert(current, .nil); end
  do current over order
    if \self~classes~hasIndex(current) then iterate
    do m over self~classes[current]["members"]
      if m["node"] \= "field" | m["static"] = 1 then iterate
      x = mine~fields[m["name"]]; y = its~fields[m["name"]]
      if op = "operator==" then do; if \self~same(x, y) then return .CppValue~new("bool", 0); end
      else do; which = self~order(x, y); if which \= 0 then return .CppValue~new("ordering", which); end
    end
  end
  if op = "operator==" then return .CppValue~new("bool", 1)
  return .CppValue~new("ordering", 0)
::method decayed                           /* an array where its address is meant */
  numeric digits 40
  use strict arg cell
  if \cell~value~isA(.Array) | right(cell~type, 2) \= "[]" then return cell
  return .CppValue~new(left(cell~type, length(cell~type) - 2) || "*", .CppDir~of("holder", cell~value, "key", 1))
::method instancePlace                     /* C<int>::n */
  numeric digits 40
  use strict arg node, scope, thisObject
  name = self~realHead(node["name"]); cut = lastpos("::", name)
  head = left(name, pos("::", name) - 1)
  if self~isSpecial(head) then do                                              /* P<int*>::type::value */
    text = head || "<" || self~templateArgsOf(node["templateArgs"], scope, thisObject)~toString("L", ",") || ">"
    if head"::" \== left(name, cut + 1) then text = self~memberType(text || "::" || substr(name, length(head) + 3, cut - length(head) - 3))
    if \self~classes~hasIndex(text) then return .nil
    return self~staticPlace(self~classes[text]["name"], .nil, substr(name, cut + 2))
  end
  if \self~classes~hasIndex(left(name, cut - 1)) then return .nil
  text = left(name, cut - 1) || "<" || self~templateArgsOf(node["templateArgs"], scope, thisObject)~toString("L", ",") || ">"
  return self~staticPlace(text, .nil, substr(name, cut + 2))
::method staticPlace                       /* where a static member lives: each instance of a template has its own */
  numeric digits 40
  use strict arg className, bindings, member
  cut = pos("<", className); if cut > 1 then if self~isSpecial(left(className, cut - 1)) then do; if \self~classes~hasIndex(className) then return .nil; cut = 0; end
  if cut > 1 then do
    plain = left(className, cut - 1); if \self~classes~hasIndex(plain) then return .nil
    if self~classes~hasIndex(className) then if self~classes[className]["members"] == self~classes[plain]["members"] then cut = -1; else nop; else cut = -1
    if cut = -1 then do; bindings = self~classBindings(className); className = plain; end
  end
  if \self~classes~hasIndex(className) then return .nil
  key = className"/"member
  if \self~staticOwners~hasIndex(key) then do
    found = ""
    do current over self~lineage(className)
      if self~globals~vars~hasIndex(current || "::" || member) then do; found = current; leave; end
      if \self~classes~hasIndex(current) then iterate
      do m over self~classes[current]["members"]; if m["node"] = "field", m["name"] = member then if m["static"] = 1 then found = current; end
      if found \= "" then leave
    end
    if found = "", member = "value" then do
      truth = self~truthAbove(className); if truth \= .nil then return .CppDir~of("holder", .array~of(truth), "key", 1)
    end
    if found = "", self~registerPass \= 0 then return .nil
    self~staticOwners[key] = found
  end
  owner = self~staticOwners[key]; if owner = "" then do; if member = "value" then do; truth = self~truthAbove(className); if truth \= .nil then return .CppDir~of("holder", .array~of(truth), "key", 1); end; return .nil; end
  vars = self~globals~vars; key = owner || "::" || member; decl = .nil; if self~classes~hasIndex(owner) then decl = self~classes[owner]
  if vars~hasIndex(key) then return .CppDir~of("holder", vars, "key", key)
  if owner \= className then bindings = self~bindingsAbove(className, bindings, owner)
  field = .nil; do m over decl["members"]; if m["node"] = "field", m["name"] = member then field = m; end
  if decl~hasIndex("templateParams") then if decl["templateParams"]~items > 0 then do
    if bindings = .nil then raise syntax 93.900 additional ("which" owner "<..> this" member "belongs to is not known here - not supported yet")
    text = ""
    do param over decl["templateParams"]
      if \bindings~hasIndex(param) then raise syntax 93.900 additional ("which" owner "<..> this" member "belongs to is not known here - not supported yet")
      text ||= "," || bindings[param]
    end
    key = owner || "<" || substr(text, 2) || ">::" || member
    if vars~hasIndex(key) then return .CppDir~of("holder", vars, "key", key)
  end
  init = field["init"]; type = field["type"]
  if init = .nil, self~outsideInits~hasIndex(owner || "::" || member) then do
    given = self~outsideInits[owner || "::" || member]; init = given["init"]
    if init = .nil then do; if given["ctorArgs"]~isA(.Array) then if given["ctorArgs"]~items > 0 then raise syntax 93.900 additional ("a static member of a template made with arguments - not supported yet"); init = "zero"; end
  end
  if init = .nil then return .nil
  self~callDepth += 1; self~bindingStack[self~callDepth] = bindings; self~staticDepth += 1
  if self~staticDepth > 300 then raise syntax 93.900 additional ("template recursion without an end - refused")
  type = self~boundType(type)
  if right(type, 2) = "[]", type \= "functionptr[]", field~hasIndex("arraySize"), init~isA(.Directory) then made = self~staticArray(field, type, init)
  else if init == "zero" then do; made = self~defaultValue(type); self~zeroed(made); end
  else if init~isA(.Directory), init["node"] = "initlist" then made = self~elementFrom(self~eval(init, self~globals, .nil), type)
  else if type = "auto" then made = self~place(self~eval(init, self~globals, .nil), "auto")
  else made = self~elementFrom(self~eval(init, self~globals, .nil), type)
  self~staticDepth -= 1; self~callDepth -= 1
  made~initialized = 1; vars[key] = made; self~lasting~append(made)
  return .CppDir~of("holder", vars, "key", key)
::method moreOfString
  numeric digits 40
  use strict arg object, member, args
  none = .CppValue~new("void", 0)
  select
    when member = "resize" then do
      pad = "00"x; if args~items > 1 then pad = self~convert(args[2], "char")~toString
      if args[1]~value < 0 then raise syntax 93.900 additional ("a string of negative length - refused")
      object~value = left(object~value, args[1]~value, pad)
      return none
    end
    when member = "assign" then do
      if args~items = 1 then text = args[1]~toString
      else if args[1]~type = ".iterator" then text = self~textOf(args[1], args[2])~value
      else text = self~textFrom(args)~value
      object~value = text
      return object
    end
    when member = "swap" then do; other = self~bound(args[1]); hold = object~value; object~value = other~value; other~value = hold; return none; end
    when member = "reserve" | member = "shrink_to_fit" then return none
    when member = "cbegin" then return .CppValue~new(".iterator", .CppDir~of("holder", self~charsOf(object), "key", 1, "stringRef", 1, "stringCell", object))
    when member = "cend" then do; cells = self~charsOf(object); return .CppValue~new(".iterator", .CppDir~of("holder", cells, "key", cells~items + 1, "stringRef", 1, "stringCell", object)); end
    otherwise raise syntax 93.900 additional ("string has no method" member "here - not supported yet")
  end
::method moreOfMap                         /* what maps and sets have besides */
  numeric digits 40
  use strict arg object, member, args
  none = .CppValue~new("void", 0); mapped = pos("map<", object~type) > 0; kind = left(object~type, pos("<", object~type) - 1)
  select
    when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
    when member = "clear" then do
      do key over object~value; self~endValue(object~value[key]); object~value[key]~expired = 1; end
      if object~value~isA(.CppHashTable) then object~value~empty; else object~value = .directory~new
      object~inOrder = .nil; return none
    end
    when object~value~isA(.CppHashTable), wordpos(member, "reserve rehash bucket_count load_factor max_load_factor hash_function") > 0 then do
      if member = "bucket_count" then return .CppValue~new("size_t", object~value~buckets)
      if member = "load_factor" then return self~convert(.CppValue~new("double", object~value~items / object~value~buckets), "float")
      if member = "max_load_factor" | member = "hash_function" then raise syntax 93.900 additional (member "- not supported yet")
      object~value~room(args[1]~value); object~inOrder = .nil; return none
    end
    when member = "swap" then do
      other = self~bound(args[1]); hold = object~value; object~value = other~value; other~value = hold; object~inOrder = .nil; other~inOrder = .nil
      hold = object~keyCells; object~keyCells = other~keyCells; other~keyCells = hold
      return none
    end
    when member = "cbegin" & \mapped then return self~anchored(object, self~setInOrder(object), 1)
    when member = "cend" & \mapped then do; items = self~setInOrder(object); return self~anchored(object, items, items~items + 1); end
    when wordpos(member, "rbegin rend crbegin crend") > 0, left(kind, 9) \= "unordered" then do
      if mapped then items = self~mapPairs(object); else items = self~setInOrder(object)
      return self~mirror(items, .nil, member)
    end
    when wordpos(member, "lower_bound upper_bound") > 0, kind = "map" | kind = "set" then do
      if mapped then items = self~mapPairs(object); else items = self~setInOrder(object)
      compare = self~orderOf(object, 2 + mapped); wanted = self~elementFrom(self~named(args[1]), self~typeParts(object~type)[1])
      do at = 1 to items~items
        cell = items[at]; if mapped then cell = cell~value~fields["first"]
        if member = "lower_bound" then reached = \self~before(cell, wanted, compare, .nil); else reached = self~before(wanted, cell, compare, .nil)
        if reached then leave
      end
      return self~anchored(object, items, at)
    end
    when member = "reserve" then return none
    otherwise raise syntax 93.900 additional (kind "has no method" member "here - not supported yet")
  end
::method plainIndex                        /* a[i] where i is an object that converts to a number */
  numeric digits 40
  use strict arg given, holder
  if \given~value~isA(.CppObject) | holder~value~isA(.CppObject) | pos("map<", holder~type) > 0 then return given
  return self~plainOf(given)
::method isCallable
  numeric digits 40
  use strict arg cell
  return wordpos(cell~type, "stdhash comparator functionptr lambda bound memberptr boundmember overloads") > 0 | cell~value~isA(.CppObject) | left(cell~type, 9) = "function<"
::method throughPointer                    /* x.*p: a member, or a method together with its object */
  numeric digits 40
  use strict arg pointer, holder
  if pointer~type \= "memberptr" then raise syntax 93.900 additional (".* with a" pointer~type "- does not compile")
  if holder~type = "reference" then holder = holder~value
  if holder~type = ".iterator" then self~settle(holder~value)
  if \holder~value~isA(.CppObject), holder~value~isA(.Directory) then holder = holder~value["holder"][holder~value["key"]]
  if holder = .nil then raise syntax 93.900 additional ("a member of a null pointer - UB refused")
  if holder~value = .nil then raise syntax 93.900 additional ("a member of a null pointer - UB refused")
  if \holder~value~isA(.CppObject) then raise syntax 93.900 additional (".* on a" holder~type "- does not compile")
  self~alive(holder~value); member = pointer~value["member"]
  if holder~value~fields~hasIndex(member) then return holder~value~fields[member]
  return .CppValue~new("boundmember", .CppDir~of("object", holder~value, "member", member))
::method owned                             /* an object that wants to know its first owner is told */
  numeric digits 40
  use strict arg smart
  if left(smart~type, 11) \= "shared_ptr<" then return smart
  cell = smart~value["holder"][smart~value["key"]]
  if \cell~isA(.CppValue) then return smart
  if cell~value~isA(.CppObject) then if self~sharedBase(cell~value~className) \= "" then cell~value~owner = smart
  return smart
::method sharedBase                        /* T of std::enable_shared_from_this<T>, here or above */
  numeric digits 40
  use strict arg className
  do current over self~lineage(className)
    if \self~classes~hasIndex(current) then iterate
    do type over self~classes[current]["baseTypes"]
      if pos("enable_shared_from_this<", type) > 0 then return self~typeParts(substr(type, pos("enable", type)))[1]
    end
  end
  return ""
::method fromThis                          /* one more owner of this object */
  numeric digits 40
  use strict arg object, weak
  type = self~sharedBase(object~className); if type = "" then return .nil
  if object~owner = .nil then self~throwStd("bad_weak_ptr")
  place = object~owner~value; first = .CppValue~new("shared_ptr<" || type || ">", .CppDir~of("holder", place["holder"], "key", place["key"], "refcount", place["refcount"]))
  if place["refcount"][1] < 1 then self~throwStd("bad_weak_ptr")
  if weak then return self~convert(first, "weak_ptr<" || type || ">")
  return self~fresh(self~place(first, "auto"))
::method keepsReference                    /* decltype(auto): auto or auto&, by what it returns */
  numeric digits 40
  use strict arg decl
  found = .array~new; self~returnNodes(decl["body"], found); kinds = .directory~new
  do node over found
    select
      when node = .nil then kinds["auto"] = 1
      when wordpos(node["node"], "literal binary cast lambda") > 0 then kinds["auto"] = 1
      when wordpos(node["node"], "name member") > 0, node["paren"] \= 1 then kinds["auto"] = 1
      when wordpos(node["node"], "call index") > 0 then kinds["auto&"] = 1
      otherwise raise syntax 93.900 additional ("decltype(auto) of this" node["node"] "- not supported yet")
    end
  end
  if kinds~items > 1 then raise syntax 93.900 additional ("decltype(auto) with several kinds of return - not supported yet")
  do kind over kinds; return kind; end
  return "auto"
::method returnNodes private
  numeric digits 40
  use strict arg node, found
  if node~isA(.Array) then do; do item over node; self~returnNodes(item, found); end; return; end
  if \node~isA(.Directory) then return
  if node~hasIndex("node") then do
    if node["node"] = "lambda" | node["node"] = "class" then return
    if node["node"] = "return" then do; found~append(node["expr"]); return; end
  end
  do key over node; if node[key]~isA(.Array) | node[key]~isA(.Directory) then self~returnNodes(node[key], found); end
::method smartFrom                         /* unique_ptr<T> p(new T), shared_ptr<T> p(new T, deleter) */
  numeric digits 40
  use strict arg type, args
  parts = self~typeParts(type); keeper = .nil
  if left(type, 11) = "unique_ptr<", parts~items > 1 then do
    type = "unique_ptr<" || parts[1] || ">"
    if self~classes~hasIndex(parts[2]) then keeper = self~construct(parts[2], .array~new)
  end
  if args~items = 0 then return self~defaultValue(type)
  if args~items = 1, args[1]~value~isA(.Directory), right(args[1]~type, 1) = "*" then do
    made = self~heapKind[args[1]~value["holder"]]
    if made = "new[]", pos("[]", type) = 0 | made = "new" & pos("[]", type) > 0 then raise syntax 93.900 additional ("a" type "for what" made "made - UB refused")
  end
  if args~items > 1 then keeper = self~place(args[2], "auto")
  if args~items > 2 then raise syntax 93.900 additional ("a shared_ptr with an allocator - not supported yet")
  if parts~items > 1, keeper = .nil, \self~isSmart(args[1]~type) then raise syntax 93.900 additional ("a unique_ptr with this deleter - not supported yet")
  made = self~place(args[1], type)
  if keeper \= .nil, made~value~isA(.Directory) then do
    if \made~value~hasIndex("refcount") then raise syntax 93.900 additional ("a deleter for this pointer - not supported yet")
    if made~value["refcount"]~items = 1 then made~value["refcount"]~append(keeper)
  end
  return made
::method ownDeleter                        /* did a deleter of the program see to it? */
  numeric digits 40
  use strict arg cell
  if \cell~value~hasIndex("refcount") then return 0
  if cell~value["refcount"]~items < 2 then return 0
  place = .CppDir~of; do key over cell~value; if key \= "refcount" then place[key] = cell~value[key]; end
  self~callable(cell~value["refcount"][2], .array~of(.CppValue~new(self~typeParts(cell~type)[1] || "*", place)), .nil)
  return 1
::method bitsetFrom
  numeric digits 100
  use strict arg type, given
  size = self~typeParts(type)[1]
  if self~isText(given) then do
    text = given~toString; if text == "" | verify(text, "01") > 0 then self~throwStd("invalid_argument")
    text = left(text, min(size, length(text))); number = 0
    do ci = 1 to length(text); number = number * 2 + substr(text, ci, 1); end
    return .CppValue~new(type, number)
  end
  number = given~value; if number < 0 then number += 2 ** 64
  return .CppValue~new(type, number // 2 ** min(size, 64))
::method trade                             /* std::swap of two elements */
  numeric digits 40
  use strict arg a, b
  held = self~place(self~movedView(a), "auto")
  self~assignCell(a, b, a~type, 1); self~assignCell(b, held, b~type, 1); self~endValue(held)
::method withDefaults                      /* what the call leaves out, as the class it is called through has it */
  numeric digits 40
  use strict arg className, member, args, scope
  do current over self~lineage(className)
    if \self~classes~hasIndex(current) then iterate
    do m over self~classes[current]["members"]
      if m["name"] \= member | wordpos(m["node"], "method declared") = 0 then iterate
      if m["params"]~items <= args~items then return args
      do pi = args~items + 1 to m["params"]~items; if m["params"][pi]["default"] = .nil then return args; end
      args = args~section(1)
      do pi = args~items + 1 to m["params"]~items; args~append(self~eval(m["params"][pi]["default"], self~globals, .nil)); end
      return args
    end
  end
  return args
::method tupleType
  numeric digits 40
  use strict arg cells
  text = ""; do cell over cells; text ||= "," || self~typeNameOf(cell); end
  return "tuple<" || substr(text, 2) || ">"
::method typeNameOf                        /* the type of a value, as the program would write it */
  numeric digits 40
  use strict arg cell
  if cell~value~isA(.CppObject) then do
    if cell~type \= "pair", left(cell~type, 5) \= "pair<" then return cell~value~className
    return "pair<" || self~typeNameOf(cell~value~fields["first"]) || "," || self~typeNameOf(cell~value~fields["second"]) || ">"
  end
  if cell~type = ".iterator", cell~value~isA(.Directory) then do
    place = cell~value
    if place~hasIndex("stringRef") then return ".iterator<char>"
    if place["holder"]~isA(.Array) then if place["holder"]~items > 0 then do; first = place["holder"][1]; if first~isA(.CppValue) then do; kind = ""; if place~hasIndex("owner") then kind = self~iteratorKind(place["owner"]~type); return ".iterator<" || self~typeNameOf(first) || kind || ">"; end; end
  end
  return cell~type
::method constantNames                     /* in array<int,N>: N; in map<K,V> with classes K and V: none */
  numeric digits 40
  use strict arg type
  if self~constantLists~hasIndex(type) then return self~constantLists[type]
  found = .array~new; letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789:#."
  at = pos("<", type)
  do while at > 0 & at <= length(type)
    from = verify(type, letters, "M", at); if from = 0 then leave
    at = verify(type, letters, "N", from); if at = 0 then at = length(type) + 1
    word = substr(type, from, at - from)
    if substr(type, at, 1) = "<" | datatype(left(word, 1), "W") | left(word, 1) = "." then iterate
    if wordpos(word, "int char bool short long unsigned signed float double float80 string size_t auto void const string_view any monostate typename nullptr_t lambda functionptr") > 0 | left(word, 5) = "std::" | left(word, 9) = "decltype#" then iterate
    if self~classes~hasIndex(word) | self~enumTypes~hasIndex(word) then iterate
    found~append(word)
  end
  self~constantLists[type] = found
  return found
::method withConstants                     /* array<int,N> with constexpr int N = 3 is array<int,3> */
  numeric digits 40
  use strict arg type, scope, thisObject
  do name over self~constantNames(type)
    bindings = .nil; if self~callDepth > 0 then bindings = self~bindingStack[self~callDepth]
    if bindings \= .nil then if bindings~hasIndex(name) then iterate
    at = self~placeOf(name, scope, thisObject)
    if at = .nil then do                                             /* an alias out of a namespace: its constant is in there */
      hits = 0; do key over self~globals~vars; if right(key, length(name) + 2) == "::" || name then do; hits += 1; at = .CppDir~of("holder", self~globals~vars, "key", key); end; end
      if hits \= 1 then iterate
    end
    cell = at["holder"][at["key"]]; if \cell~isA(.CppValue) then iterate
    if \datatype(cell~value, "W") | \cell~initialized then iterate
    out = ""; rest = type; letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789:#."
    do while rest \== ""
      from = verify(rest, letters, "M"); if from = 0 then do; out ||= rest; leave; end
      stop = verify(rest, letters, "N", from); if stop = 0 then stop = length(rest) + 1
      word = substr(rest, from, stop - from); if word = name, substr(rest, stop, 1) \= "<" then word = cell~value
      out ||= left(rest, from - 1) || word; rest = substr(rest, stop)
    end
    type = out
  end
  return type
::method ownConstants                      /* a type in a class that names a constant of the class: C::N */
  numeric digits 40
  use strict arg decl
  names = .array~new; do m over decl["members"]; if m["node"] = "field" then if m["static"] = 1 then names~append(m["name"]); end
  if names~items = 0 then return
  do m over decl["members"]
    if m["type"] \= .nil then m["type"] = self~ownNamed(m["type"], names, decl["name"])
    if m["params"]~isA(.Array) then do p over m["params"]; if p["type"] \= .nil then p["type"] = self~ownNamed(p["type"], names, decl["name"]); end
  end
::method ownNamed private
  numeric digits 40
  use strict arg type, names, className
  if pos("<", type) = 0 then return type
  letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789:#."; out = left(type, pos("<", type)); rest = substr(type, pos("<", type) + 1)
  do while rest \== ""
    from = verify(rest, letters, "M"); if from = 0 then do; out ||= rest; leave; end
    stop = verify(rest, letters, "N", from); if stop = 0 then stop = length(rest) + 1
    word = substr(rest, from, stop - from); if names~hasItem(word) then word = className || "::" || word
    out ||= left(rest, from - 1) || word; rest = substr(rest, stop)
  end
  return out
::method threadFrom
  numeric digits 40
  use strict arg args
  self~threadCount += 1; what = args[1]
  if args~items > 1 then do
    held = .array~new; do ai = 2 to args~items; if args[ai]~type = "reference" then held~append(args[ai]); else held~append(self~place(args[ai], "auto")); end
    what = .CppValue~new("bound", .CppDir~of("what", self~place(args[1], "auto"), "args", held))
  end
  else if what~category > 0 | what~type = "lambda" then what = self~place(what, "auto")
  return .CppValue~new("thread", .CppDir~of("callable", what, "id", self~threadCount, "joined", 0))
::method bitWork
  numeric digits 40
  use strict arg name, args
  type = args[1]~type; value = args[1]~value; own = left(name, 2) = "__"
  if \own, word(type, 1) \= "unsigned", type \= "size_t" then raise syntax 93.900 additional ("std::" || name "of a" type "- does not compile")
  bits = 32; if type = "unsigned char" then bits = 8; if type = "unsigned short" then bits = 16; if pos("long", type) > 0 | type = "size_t" then bits = 64
  if own then do; bits = 32; if right(name, 1) = "l" then bits = 64; value = value // 2 ** bits; if value < 0 then value += 2 ** bits; if value = 0 then raise syntax 93.900 additional (name "of 0 - UB refused"); end
  low = 0; do while low < bits & (value % 2 ** low) // 2 = 0; low += 1; end
  width = 0; do while value % 2 ** width > 0; width += 1; end
  select
    when name = "countr_zero" | left(name, 13) = "__builtin_ctz" then return .CppValue~new("int", low)
    when name = "countl_zero" | left(name, 13) = "__builtin_clz" then return .CppValue~new("int", bits - width)
    when name = "countr_one" then do; n = 0; do while n < bits & (value % 2 ** n) // 2 = 1; n += 1; end; return .CppValue~new("int", n); end
    when name = "countl_one" then do; n = 0; do while n < bits & (value % 2 ** (bits - 1 - n)) // 2 = 1; n += 1; end; return .CppValue~new("int", n); end
    when name = "has_single_bit" then return .CppValue~new("bool", value > 0 & low + 1 = width)
    when name = "bit_width" then return .CppValue~new("int", width)
    when name = "bit_floor" then do; if value = 0 then return .CppValue~new(type, 0); return .CppValue~new(type, 2 ** (width - 1)); end
    when name = "bit_ceil" then do
      if value < 2 then return .CppValue~new(type, 1)
      if low + 1 = width then return .CppValue~new(type, value)
      if width >= bits then raise syntax 93.900 additional ("bit_ceil beyond the type - UB refused")
      return .CppValue~new(type, 2 ** width)
    end
    otherwise
      by = args[2]~value // bits; if name = "rotr" then by = -by; if by < 0 then by += bits
      return .CppValue~new(type, (value * 2 ** by) // 2 ** bits + value % 2 ** (bits - by))
  end
::method lockOf                            /* std::lock_guard g(m): held until it goes */
  numeric digits 40
  use strict arg args
  held = .array~new
  do arg over args
    cell = self~bound(arg); if cell~type \= "mutex" then raise syntax 93.900 additional ("a lock of a" cell~type "- not supported yet")
    if cell~value["locked"] then raise syntax 93.900 additional ("mutex already locked - deadlock refused, deterministically")
    cell~value["locked"] = 1; held~append(cell)
  end
  return .CppValue~new("lock", .CppDir~of("mutexes", held))
::method spaceOfType
  numeric digits 40
  use strict arg type
  if left(type, 5) = "std::" then return ""
  if pos("<", type) > 1 then type = left(type, pos("<", type) - 1)
  if self~typeSpaces~hasIndex(type) then return self~typeSpaces[type]
  return ""
::method freeFunction                      /* its full name, here, around here, or beside the types of its arguments; "" without one */
  numeric digits 40
  use strict arg name, args
  spaces = .array~new; space = self~currentNamespace; if space = .nil then space = ""
  do while space \= ""
    spaces~append(space); space = left(space, length(space) - 2); cut = lastpos("::", space); if cut = 0 then space = ""; else space = left(space, cut + 1)
  end
  spaces~append(""); do used over self~usedSpaces; spaces~append(used"::"); end
  do arg over args
    type = arg~type; if arg~value~isA(.CppObject), type \= "pair" then type = arg~value~className
    space = self~spaceOfType(strip(type, "T", "*")); if space \= "" then spaces~append(space)
  end
  best = -51; found = ""; seen = .directory~new; around = 0; hidden = 0
  do space over spaces
    if space == "" then around = 1
    if seen~hasIndex(space" ") then iterate
    seen[space" "] = 1; key = space || name || "/" || args~items
    if \self~functions~hasIndex(key) then iterate
    if hidden, space == "" then iterate                                          /* a nearer namespace has the name */
    if \around then hidden = 1
    do candidate over self~functions[key]
      score = self~fitOf(candidate, candidate["params"], args)
      if candidate~hasIndex("templateParams") then score -= 1
      if score > best then do; best = score; found = space || name; end
    end
  end
  return found
::method memberInit                        /* int x = 3; inside the class: where no constructor says otherwise */
  numeric digits 40
  use strict arg m, object
  self~modifiedNames = .directory~new; scope = .CppScope~new(self~globals); name = m["name"]
  own = object~typeBindings; if m["owner"] \= .nil then own = self~bindingsOf(object, m["owner"])
  self~callDepth += 1; self~bindingStack[self~callDepth] = own
  if right(m["type"], 2) = "[]", \m["type"]~caselessPos("functionptr") then self~fillArray(object~fields[name], m["init"], scope, object)
  else if m["init"]~hasIndex("braced"), m["init"]["node"] = "initlist" then object~fields[name] = self~bracedMember(m, scope, object)
  else object~fields[name] = self~memberValue(self~eval(m["init"], scope, object), m["type"])
  self~callDepth -= 1
  object~fields[name]~initialized = 1
::method initialiseMembers                 /* each member of this class in its order */
  numeric digits 40
  use strict arg decl, object
  do m over decl["members"]
    if m["node"] \= "field" | m["static"] = 1 then iterate
    if m["init"] \= .nil then self~memberInit(m, object)
    else do; type = self~boundType(m["type"]); if self~classes~hasIndex(type) then self~initialise(type, .array~new, object~fields[m["name"]]~value); end
  end
::method asList                            /* the braces of an array, as an ordinary list */
  numeric digits 40
  use strict arg node
  if node["node"] \= "arrayinit" then return node
  items = .array~new; do item over node["items"]; items~append(self~asList(item)); end
  return .CppDir~of("node", "initlist", "items", items)
::method optionalOrder                     /* an empty optional comes before every value */
  numeric digits 40
  use strict arg op, left, right
  a = left; b = right; emptyA = 0; emptyB = 0
  if left(a~type, 9) = "optional<" then do; if a~value = .nil then emptyA = 1; else a = a~value; end
  if left(b~type, 9) = "optional<" then do; if b~value = .nil then emptyB = 1; else b = b~value; end
  if emptyA | emptyB then which = emptyB - emptyA
  else if wordpos(op, "== !=") > 0 then which = \self~same(self~named(a), self~named(b))
  else which = self~order(self~named(a), self~named(b))
  select
    when op = "==" then yes = which = 0
    when op = "!=" then yes = which \= 0
    when op = "<" then yes = which < 0
    when op = ">" then yes = which > 0
    when op = "<=" then yes = which <= 0
    otherwise yes = which >= 0
  end
  return .CppValue~new("bool", yes)
::method mapInsert                         /* the pair that insert gives: where it is, and whether it is new */
  numeric digits 40
  use strict arg object, given
  parts = self~typeParts(object~type); pairCell = self~elementFrom(given, "pair<" || parts[1] || "," || parts[2] || ">")
  key = self~mapKey(object, pairCell~value~fields["first"]); inserted = \object~value~hasIndex(key)
  seen = given~type = "initlist" | given~braced = 1; if seen | (given~type = "pair" & given~category = 1) then seen = self~classes~hasIndex(parts[1]) | self~classes~hasIndex(parts[2]) | self~watched(parts[1]) | self~watched(parts[2]); else seen = 0
  if seen then do                                                            /* the pair is a temporary: what goes in is moved out of it */
    if inserted then do; object~value[key] = self~place(self~movedView(self~named(pairCell~value~fields["second"])), "auto"); self~noteKey(object, key, pairCell~value~fields["first"]); end
    if pairCell~temporary \= 1 then self~endPassing(pairCell)
  end
  else if inserted then do; object~value[key] = pairCell~value~fields["second"]; self~noteKey(object, key, pairCell~value~fields["first"]); end
  else if pairCell \== given then self~endPassing(pairCell)
  made = .CppObject~new("pair")
  made~fields["first"] = self~anchoredAt(object, object~value[key]); made~fields["second"] = .CppValue~new("bool", inserted)
  return .CppValue~new("pair", made)
::method mapKey                            /* the text under which a map keeps this key */
  numeric digits 40
  use strict arg object, cell
  kind = self~keyTypeOf(object)
  if left(object~type, 14) = "unordered_map<" then if self~hasherOf(object) \= "" then return self~hashedKey(object, cell)
  own = 0; if left(object~type, 4) = "map<", pos(",", object~type) \= lastpos(",", object~type) then own = self~customOrder(object)
  if \own, cell~type == kind, \cell~value~isA(.CppObject) then return cell~toString
  if own | self~classes~hasIndex(kind) then do
    if left(object~type, 4) \= "map<" then return self~hashedKey(object, cell)
    given = cell; if \given~value~isA(.CppObject) | given~type = "pair" then given = self~elementFrom(self~named(cell), kind)
    if \object~keyCells~isA(.Directory) then return "object 1"
    compare = self~orderOf(object, 3)
    do key over object~value
      if \self~before(object~keyCells[key], given, compare, .nil), \self~before(given, object~keyCells[key], compare, .nil) then return key
    end
    self~keyCount += 1
    return "object 1" self~keyCount
  end
  if pos("<", kind) > 0 then return self~elementFrom(self~named(cell), kind)~toString
  if wordpos(kind, "string string_view") > 0 then return cell~toString
  if self~enumTypes~hasIndex(kind) then return cell~toString
  return self~convert(cell~copy, kind)~toString
::method oneArray
  numeric digits 40
  use strict arg args
  if args~items \= 1 then return 0
  return args[1]~value~isA(.Array)
::method runMain                           /* what leaves main() is named */
  numeric digits 40
  signal on syntax name leftMain
  return self~callFunction("main", .array~new, .nil)
  leftMain:
    if pos("CPP_THROW", condition("O")~message) \= 1 then raise propagate
    thrown = self~pendingThrow; what = "an exception"
    if thrown~isA(.CppValue) then do
      what = "std::"thrown~type
      if thrown~type = "string", left(thrown~toString, 5) = "std::", thrown~isLiteral \= 1 then what = thrown~toString
      else if self~classes~hasIndex(thrown~type) | wordpos(thrown~type, "int double char bool long unsigned float") > 0 | right(thrown~type, 1) = "*" then what = thrown~type
      if thrown~value~isA(.CppObject), thrown~value~fields~hasIndex("message") then what ||= " ("thrown~value~fields["message"]~toString")"
    end
    raise syntax 93.900 additional ("CPP_THROW" what "left main()")
::method rangeOfTwo                        /* {a, b} as it stands in a call, not a std::pair */
  numeric digits 40
  use strict arg cell
  return cell~value~isA(.CppObject)
::method sameNumber                        /* size_t and unsigned long are one type here */
  numeric digits 40
  use strict arg a, b
  a = changestr("std::", a, ""); b = changestr("std::", b, "")
  if a = "size_t" then a = "unsigned long"; if b = "size_t" then b = "unsigned long"
  if a = "long long" then a = "long"; if b = "long long" then b = "long"
  return a = b
::method ownCopying                        /* a copy, a move or an assignment that the program wrote */
  numeric digits 40
  use strict arg className
  plain = left(className, pos("<", className"<") - 1)
  do m over self~classes[className]["members"]
    if m["node"] = "method", m["name"] = "operator=" then return 1
    if m["node"] = "ctor", m["params"]~items = 1, m["defaulted"] \= 1 then do
      first = strip(strip(m["params"][1]["type"], "T", "&")); if left(first, pos("<", first"<") - 1) = plain, right(m["params"][1]["type"], 1) = "&" then return 1
    end
  end
  return 0
::method tupleFrom                         /* tuple<int,double> from make_tuple(1, 1), {1, 1} or a pair */
  numeric digits 40
  use strict arg value, type
  if value~type = "initlist" then return self~elementFrom(value, type)
  parts = self~typeParts(type); made = .array~new
  if value~value~isA(.Array) then given = value~value; else if value~value~isA(.CppObject) then given = self~halves(value); else raise syntax 93.900 additional ("a" type "from a" value~type "- does not compile")
  if parts~items \= given~items then raise syntax 93.900 additional ("a" type "from" given~items "values - does not compile")
  do pi = 1 to parts~items; part = given[pi]; if right(parts[pi], 1) = "&" then do; made~append(self~bound(part)); iterate; end; if value~category = 2 then part = self~movedView(part); else part = self~named(part); made~append(self~elementFrom(part, parts[pi])); end
  return .CppValue~new(type, made)
::method onRawHeap                         /* from malloc, or no pointer into anything here */
  numeric digits 40
  use strict arg arg
  ref = arg~value
  if \ref~isA(.Directory) then return 0
  return ref~hasIndex("heapId")
::method textInto                          /* text into the char array that is given */
  numeric digits 40
  use strict arg to, text, name
  if right(to~type, 2) = "[]" then do; cells = to~value; at = 1; end
  else do
    if to~value = .nil then raise syntax 93.900 additional (name "to a null pointer - UB refused")
    if \to~value~isA(.Directory) then raise syntax 93.900 additional (name "into" to~type "- not supported yet")
    cells = to~value["holder"]; at = to~value["key"]
  end
  if \cells~isA(.Array) then raise syntax 93.900 additional (name "into" to~type "- not supported yet")
  if at + length(text) - 1 > cells~items then raise syntax 93.900 additional (name "beyond the end of the array - UB refused")
  do ci = 1 to length(text)
    cell = cells[at + ci - 1]; if cell~expired then raise syntax 93.900 additional (name "into memory that is gone - UB refused")
    cell~value = self~convert(.CppValue~new("char", c2d(substr(text, ci, 1))), "char")~value; cell~initialized = 1
  end
::method leavesAt                          /* the plain values that lie in the next so many bytes: type, size, place and cell */
  numeric digits 40
  use strict arg from, many, name
  out = .array~new; offset = 0
  if from~isA(.CppValue) then do
    if from~value = .nil then do; if many = 0 then return out; raise syntax 93.900 additional (name "of a null pointer - UB refused"); end
    if from~type = "string" then do
      text = from~value || "00"x; if many > length(text) then raise syntax 93.900 additional (name "beyond the end of the text - UB refused")
      do ci = 1 to many; out~append(.CppDir~of("type", "char", "size", 1, "at", ci - 1, "cell", self~convert(.CppValue~new("char", c2d(substr(text, ci, 1))), "char"))); end
      return out
    end
    if right(from~type, 2) = "[]", from~value~isA(.Array) then from = .CppDir~of("holder", from~value, "key", 1)
    else from = from~value
  end
  if \from~isA(.Directory) then raise syntax 93.900 additional (name "of this - not supported yet")
  holder = from["holder"]; key = from["key"]
  do while offset < many
    if holder~isA(.Array) then do
      if key < 1 | key > holder~items then raise syntax 93.900 additional (name "beyond the end - UB refused")
      cell = holder[key]; key += 1
    end
    else do
      if offset > 0 then raise syntax 93.900 additional (name "beyond the end of the object - UB refused")
      cell = holder[key]
    end
    offset = self~leavesOf(cell, offset, out, name)
  end
  if offset > many then do                                                       /* the last ones are not asked for */
    kept = .array~new; do leaf over out; if leaf["at"] < many then kept~append(leaf); end
    out = kept
  end
  return out
::method leavesOf
  numeric digits 40
  use strict arg cell, offset, out, name
  if cell~expired then raise syntax 93.900 additional (name "of memory that is gone - UB refused")
  if cell~value~isA(.Array) then do
    if right(cell~type, 1) \= "]" & left(cell~type, 6) \= "array<" then raise syntax 93.900 additional (name "of a" cell~type "- UB refused")
    do inner over cell~value; offset = self~leavesOf(inner, offset, out, name); end
    return offset
  end
  if cell~value~isA(.CppObject) then do
    className = cell~value~className; decl = self~classes[className]
    if decl = .nil | className = "string" then raise syntax 93.900 additional (name "of a" className "- UB refused")
    if decl["base"] \= "" | decl["kind"] = "union" then raise syntax 93.900 additional (name "of a" className "- not supported yet")
    if self~hasVirtual(className) then raise syntax 93.900 additional (name "of" className || ", which has virtual functions - UB refused")
    parse value self~sizeOf(className) with size .; at = offset
    do m over decl["members"]
      if m["node"] = "dtor" then raise syntax 93.900 additional (name "of" className || ", which has a destructor - UB refused")
      if m["node"] \= "field" then iterate
      if m["static"] = 1 then iterate
      if right(m["type"], 1) = "&" then raise syntax 93.900 additional (name "of" className || ", which holds a reference - UB refused")
      if m~hasIndex("bits"), m["bits"] > 0 then raise syntax 93.900 additional (name "of a class with bit fields - not supported yet")
      inner = cell~value~fields[m["name"]]; parse value self~sizeOf(self~leafType(inner)) with . align .
      at = (at - offset + align - 1) % align * align + offset
      at = self~leavesOf(inner, at, out, name)
    end
    return offset + size
  end
  if pos("<", cell~type) > 0 | cell~type = "string" then raise syntax 93.900 additional (name "of a" cell~type "- UB refused")
  parse value self~sizeOf(cell~type) with size .
  out~append(.CppDir~of("type", cell~type, "size", size, "at", offset, "cell", cell))
  return offset + size
::method leafType
  numeric digits 40
  use strict arg cell
  if cell~value~isA(.Array), cell~value~items > 0 then return self~leafType(cell~value[1])
  if cell~value~isA(.CppObject) then return cell~value~className
  return cell~type
::method bytesOf                           /* what lies in memory, least byte first */
  numeric digits 40
  use strict arg leaves, many
  out = ""
  do leaf over leaves
    out = left(out, leaf["at"], "00"x); cell = leaf["cell"]; size = leaf["size"]; value = cell~value
    if \cell~initialized then raise syntax 93.900 additional ("the bytes of a value that is not set - UB refused")
    select
      when leaf["type"] = "float80" then raise syntax 93.900 additional ("the bytes of a long double - not supported yet")
      when wordpos(leaf["type"], "float double float80") > 0 then bits = cppBits(value, size)
      when value~isA(.String), datatype(value, "W") then bits = value
      when value = .nil then bits = 0
      otherwise raise syntax 93.900 additional ("the bytes of a" leaf["type"] "- not supported yet")
    end
    if bits < 0 then bits += 256 ** size
    out ||= reverse(d2c(bits, size))
  end
  return left(out, many, "00"x)
::method fromBytes
  numeric digits 40
  use strict arg bytes, type
  parse value self~sizeOf(type) with size .
  if length(bytes) \= size then raise syntax 93.900 additional (length(bytes) "bytes as a" type "- not supported yet")
  bits = c2d(reverse(bytes)); kind = type; if self~enumTypes~hasIndex(kind) then do; kind = self~enumTypes[kind]; if kind = "" then kind = "int"; end
  select
    when kind = "float80" then raise syntax 93.900 additional ("a long double from bytes - not supported yet")
    when wordpos(kind, "float double float80") > 0 then return .CppValue~new(type, cppFromBits(bits, size))
    when right(kind, 1) = "*" then do; if bits = 0 then return .CppValue~new(type, .nil); raise syntax 93.900 additional ("a pointer made from bytes - not supported yet"); end
    when kind = "bool" then do; if bits > 1 then raise syntax 93.900 additional ("a bool that is neither 0 nor 1 - UB refused"); return .CppValue~new(type, bits); end
    when self~isNumber(.CppValue~new(kind, 0)) then do
      if left(kind, 8) \= "unsigned" & kind \= "size_t" & bits >= 256 ** size / 2 then bits -= 256 ** size
      return .CppValue~new(type, bits)
    end
    otherwise raise syntax 93.900 additional ("bytes as a" type "- not supported yet")
  end
::method memoryWork                        /* memset, memcpy, memmove, true to the byte */
  numeric digits 40
  use strict arg name, args
  many = args[3]~value; if many = 0 then return args[1]
  dest = self~leavesAt(args[1], many, name); last = dest[dest~items]
  if last["at"] + last["size"] > many then raise syntax 93.900 additional (name "that ends inside a" last["type"] "- not supported yet")
  if name = "memset" then do
    byte = d2c((args[2]~value // 256 + 256) // 256, 1)
    do leaf over dest; self~setLeaf(leaf, self~fromBytes(copies(byte, leaf["size"]), leaf["type"]), name); end
    return args[1]
  end
  from = self~leavesAt(args[2], many, name); alike = dest~items = from~items
  if name = "memcpy" then do a over dest; if a["cell"] == from[1]["cell"] | a["cell"] == from[from~items]["cell"] then raise syntax 93.900 additional ("memcpy overlapping ranges - UB refused, use memmove"); end
  if alike then do i = 1 to dest~items
    if dest[i]["at"] \= from[i]["at"] | dest[i]["size"] \= from[i]["size"] | \(dest[i]["type"] = from[i]["type"] | self~sameNumber(dest[i]["type"], from[i]["type"]) | (left(dest[i]["type"], 11) = "functionptr" & left(from[i]["type"], 11) = "functionptr")) then do; alike = 0; leave; end
  end
  if alike then do
    values = .array~new; do leaf over from; values~append(leaf["cell"]~copy); end
    do i = 1 to dest~items; self~setLeaf(dest[i], values[i], name); end
    self~padsOver(args[2], args[1], many); return args[1]
  end
  bytes = self~bytesOf(from, many)
  do leaf over dest; self~setLeaf(leaf, self~fromBytes(substr(bytes, leaf["at"] + 1, leaf["size"]), leaf["type"]), name); end
  return args[1]
::method setLeaf
  numeric digits 40
  use strict arg leaf, value, name
  cell = leaf["cell"]; cell~value = value~value; cell~initialized = value~initialized; cell~tainted = value~tainted
  if left(value~type, 11) = "functionptr" then cell~type = value~type
  self~recordWrite(name, "", cell)
::method overRange                         /* std::ranges::sort(v, {}, &E::age): as the algorithm of two iterators; .nil where it is none of these */
  numeric digits 40
  use strict arg bare, args, nodes, thisObject
  byOrder = "sort stable_sort max_element min_element is_sorted"; byTest = "find_if find_if_not count_if any_of all_of none_of for_each"; byValue = "find count"
  if wordpos(bare, byOrder byTest byValue "max min copy copy_if transform reverse fill generate lower_bound upper_bound binary_search replace replace_if") = 0 then return .nil
  if args[1]~type = "initlist" then return .nil
  if wordpos(bare, "max min") > 0, args~items > 1, \args[1]~value~isA(.Array) then do
    if args~items = 2 then return self~callNamed("std::" || bare, args, thisObject)
    return .nil
  end
  if args[1]~type = ".iterator" then do; if args~items < 2 then return .nil; first = args[1]; last = args[2]; rest = args~section(3); at = 3; end
  else do; first = self~callNamed("std::begin", .array~of(args[1]), thisObject); last = self~callNamed("std::end", .array~of(args[1]), thisObject); rest = args~section(2); at = 2; end
  do i = 1 to rest~items                                                          /* {} is the default: std::less, or the value itself */
    if nodes[at + i - 1] \= .nil, nodes[at + i - 1]["node"] = "initlist", nodes[at + i - 1]["items"]~items = 0 then rest[i] = .nil
  end
  do while rest~items > 0, rest[rest~items] = .nil; rest = rest~section(1, rest~items - 1); end
  call = "std::" || bare; given = .array~of(first, last)
  select
    when wordpos(bare, byOrder "max min") > 0 then do
      if rest~items > 2 then return .nil
      if rest~items = 2 then given~append(.CppValue~new("projected", .CppDir~of("by", rest[2], "then", rest[1], "equals", .nil)))
      else if rest~items = 1 then given~append(rest[1])
      if bare = "max" | bare = "min" then do
        if first~value["key"] = last~value["key"] then raise syntax 93.900 additional ("std::ranges::" || bare "of nothing - UB refused")
        found = self~callNamed(call"_element", given, thisObject); return self~place(self~named(found~value["holder"][found~value["key"]]), "auto")
      end
    end
    when wordpos(bare, byTest byValue) > 0 then do
      if rest~items = 0 | rest~items > 2 then return .nil
      if rest~items = 1 then given~append(rest[1])
      else if wordpos(bare, byValue) > 0 then do; call ||= "_if"; given~append(.CppValue~new("projected", .CppDir~of("by", rest[2], "then", .nil, "equals", rest[1]))); end
      else given~append(.CppValue~new("projected", .CppDir~of("by", rest[2], "then", rest[1], "equals", .nil)))
    end
    otherwise do
      if rest~items > 1 + (wordpos(bare, "copy_if transform replace replace_if") > 0) then raise syntax 93.900 additional ("std::ranges::" || bare "with a projection - not supported yet")
      do one over rest; given~append(one); end
    end
  end
  return self~callNamed(call, given, thisObject)
::method callNamed                         /* a library function by its name, on values */
  numeric digits 40
  use strict arg name, args, thisObject
  given = .array~new; do arg over args; given~append(.CppDir~of("node", "cell", "cell", arg)); end
  return self~evalCall(.CppDir~of("node", "call", "args", given, "callee", .CppDir~of("node", "name", "name", name)), self~globals, thisObject)
::method seenAs                            /* the shared cell of a union, about to be written or pointed to as this member */
  numeric digits 40
  use strict arg object, member
  cell = object~fields[member]; if cell~value~isA(.CppObject) | cell~value~isA(.Array) then return
  do m over self~classes[object~className]["members"]
    if m["node"] \= "field" then iterate
    if m["name"] \= member then iterate
    type = self~boundType(m["type"])
    if right(type, 1) = "]" | pos("<", type) > 0 | self~classes~hasIndex(type) | type = "string" | cell~type = type then return
    if self~sameNumber(type, cell~type) then do; cell~type = type; return; end
    parse value self~sizeOf(type) with size .; parse value self~sizeOf(cell~type) with had .
    if cell~initialized, had >= size, right(type, 1) \= "*", right(cell~type, 1) \= "*" then cell~value = self~fromBytes(self~bytesOf(self~leavesAt(.CppDir~of("holder", .array~of(cell), "key", 1), size, "a union"), size), type)~value
    else do; cell~value = 0; if right(type, 1) = "*" then cell~value = .nil; cell~initialized = 0; end
    cell~type = type; return
  end
::method bindsTo                           /* 1: this argument is const or has no name, and T& does not take it */
  numeric digits 40
  use strict arg args, at
  if args[at]~category > 0 | args[at]~isLiteral = 1 then return 1
  told = self~argNodes; if told = .nil then return 0
  if \(told[1] == args) then return 0
  if told[2]~items \= args~items then return 0
  node = told[2][at]
  if self~isRvalue(node, args[at]) then return 1
  if node["node"] = "call", args[at]~value~isA(.Array), node["callee"]["node"] = "name" then if left(changestr("std::", node["callee"]["name"], ""), 6) = "vector" then return 1
  return self~constOf(node, told[3], told[4]) == 1
::method isOrdered                         /* a set or a map */
  numeric digits 40
  use strict arg cell
  return cell~value~isA(.Directory) & wordpos(left(cell~type, pos("<", cell~type"<") - 1), "set map unordered_set unordered_map") > 0
::method walked                            /* what the program's own iterators pass over */
  numeric digits 40
  use strict arg first, last, scope, thisObject
  at = .CppDir~of("node", "cell", "cell", self~place(self~named(first), "auto")); stop = .CppDir~of("node", "cell", "cell", last); cells = .array~new
  if self~findMethod(first~value~className, "operator!=", 1) \= .nil then test = .CppDir~of("node", "binary", "op", "!=", "left", at, "right", stop)
  else test = .CppDir~of("node", "unary", "op", "!", "operand", .CppDir~of("node", "binary", "op", "==", "left", at, "right", stop))
  do while self~truthOf(self~eval(test, scope, thisObject))
    cells~append(self~named(self~bound(self~eval(.CppDir~of("node", "unary", "op", "*", "operand", at), scope, thisObject))))
    self~eval(.CppDir~of("node", "unary", "op", "++", "operand", at), scope, thisObject)
    if cells~items > 100000 then raise syntax 93.900 additional ("iterators of the program's own that do not meet - refused")
  end
  return cells
::method padsOver                          /* bytes that were written between the members go along with the whole object */
  numeric digits 40
  use strict arg from, into, many
  places = .array~new
  do one over .array~of(from, into)
    if one~type = "string" then return
    if right(one~type, 2) = "[]", one~value~isA(.Array) then places~append(.CppDir~of("holder", one~value, "key", 1)); else places~append(one~value)
  end
  do step = 0
    cells = .array~new
    do place over places
      if step = 0 then do; cells~append(place["holder"][place["key"]]); iterate; end
      if \place["holder"]~isA(.Array) then return
      if place["key"] + step > place["holder"]~items then return
      cells~append(place["holder"][place["key"] + step])
    end
    if \cells[1]~value~isA(.CppObject) then return
    if \cells[2]~value~isA(.CppObject) then return
    parse value self~sizeOf(cells[1]~value~className) with size .; if (step + 1) * size > many then return
    kept = cells[2]~value~fields
    do key over kept~allIndexes; if left(key, 5) = "__pad" then kept~remove(key); end
    do key over cells[1]~value~fields~allIndexes; if left(key, 5) = "__pad" then kept[key] = cells[1]~value~fields[key]~copy; end
  end
::method isSpecial                         /* a class template that is made instance by instance */
  numeric digits 40
  use strict arg name
  return self~parser~specials~hasIndex(name)
::method instance                          /* P<int*>: the class, or .nil when its arguments are not known here */
  numeric digits 40
  use strict arg text
  cut = pos("<", text); name = left(text, cut - 1); if \self~parser~specials~hasIndex(name) | right(text, 1) \= ">" then return .nil
  if text = name"<>" then parts = .array~new; else parts = self~typeParts(text)
  given = .array~new
  do part over parts
    part = self~instancePart(part); if part = "" then return .nil
    given~append(part)
  end
  list = self~parser~specials[name]; first = .nil
  do info over list; 
    if \info["isClass"] | info["parts"] \= .nil then iterate
    if first = .nil then first = info
    else if first["empty"] then do; if info["defaults"]~items = 0 then do; info["defaults"] = .directory~new; do pi = 1 to info["params"]~items; if first["defaults"]~hasIndex(first["params"][pi]) then info["defaults"][info["params"][pi]] = first["defaults"][first["params"][pi]]; end; end; first = info; end
  end
  binds = .directory~new; many = first["params"]~items; fixed = many - (first["pack"] \= "")
  if given~items > fixed, first["pack"] = "" then return .nil
  do pi = given~items + 1 to fixed
    param = first["params"][pi]; if \first["defaults"]~hasIndex(param) then raise syntax 93.900 additional ("too few arguments in" text "- does not compile")
    do gi = 1 to pi - 1; binds[first["params"][gi]] = given[gi]; end
    part = self~instancePart(self~substitute(first["defaults"][param], binds)); if part = "" then return .nil
    given~append(part)
  end
  whole = name"<"given~toString("L", ",")">"
  if whole \== text then do                                                    /* P<int> with a default, P<4-1> */
    if self~classes~has(whole) then decl = self~classes~take(whole); else decl = self~instance(whole)
    if decl \= .nil then self~classes[text] = decl
    return decl
  end
  best = .nil; high = -1; twice = 0; bestBinds = .nil
  do info over list
    if \info["isClass"] | info["parts"] = .nil then iterate
    own = self~matched(info, given, first); if own = .nil then iterate
    weight = self~weightOf(info)
    if weight = high then twice = 1
    if weight > high then do; high = weight; best = info; bestBinds = own; twice = 0; end
  end
  if twice then raise syntax 93.900 additional ("which specialisation is meant by" text "- not supported yet")
  if best = .nil then do
    best = first; bestBinds = .directory~new
    do pi = 1 to fixed; bestBinds[first["params"][pi]] = given[pi]; end
    if first["pack"] \= "" then bestBinds[first["pack"]] = given~section(fixed + 1)
    if \self~needsHold(first["needs"], bestBinds) then raise syntax 93.900 additional ("the constraint of" text "does not hold - does not compile")
  end
  if best["empty"] then raise syntax 93.900 additional (text "is declared and not defined - does not compile")
  if self~staticDepth > 300 then raise syntax 93.900 additional ("template recursion without an end - refused")
  self~staticDepth += 1
  tokens = .array~of(.CppDir~of("kind", "id", "text", best["kind"], "line", best["line"]), .CppDir~of("kind", "id", "text", text, "line", best["line"]))
  tokens~appendAll(self~instanceTokens(best["body"], bestBinds, name, text)); decls = self~parseInstance(tokens, text)
  do info over list                                                            /* its members that are written outside */
    if info["isClass"] then iterate
    if info["parts"] = .nil then iterate
    if self~shapeOf(info, best) \== self~shapeOf(best, best) then iterate
    own = .directory~new
    if best["parts"] = .nil then do pi = 1 to info["params"]~items; own[info["params"][pi]] = bestBinds[best["params"][pi]]; end
    else own = self~matched(info, given, first)
    tokens = self~instanceTokens(info["before"], own, name, text); tokens~append(.CppDir~of("kind", "id", "text", text, "line", info["line"]))
    tokens~appendAll(self~instanceTokens(info["body"], own, name, text)); decls~appendAll(self~parseInstance(tokens, text))
  end
  decl = decls[1]; self~classes[text] = decl
  kept = self~registerPass; self~registerPass = 0; self~callDepth += 1; self~bindingStack[self~callDepth] = .nil
  do one over decls; self~registerDecl(one, ""); end
  self~callDepth -= 1; self~registerPass = kept; self~staticDepth -= 1
  return decl
::method shapeOf                           /* a pattern with its parameters as numbers */
  numeric digits 40
  use strict arg info, like
  if info["parts"] = .nil then do; out = ""; do pi = 1 to info["params"]~items; out ||= ",#"pi; end; return out; end
  numbers = .directory~new; do pi = 1 to info["params"]~items; numbers[info["params"][pi]] = "#"pi; end
  out = ""; do part over info["parts"]; out ||= "," || self~substitute(part["type"], numbers); end
  return out
::method parseInstance
  numeric digits 40
  use strict arg tokens, text
  p = .CppParser~new(tokens); main = self~parser
  tokens~append(.CppDir~of("kind", "eof", "text", "", "line", 0)); tokens~append(.CppDir~of("kind", "eof", "text", "", "line", 0)); tokens~append(.CppDir~of("kind", "eof", "text", "", "line", 0))
  p~share(main); p~knownTypes[text] = 1; p~specials = main~specials
  return p~parseProgram
::method instancePart                      /* one argument, worked out; "" when it names what is not known here */
  numeric digits 40
  use strict arg part
  part = changestr("std::", strip(part), "")
  if datatype(part, "W") then return part + 0
  if part = "true" | part = "false" then return part = "true"
  core = strip(part, "T", "*&"); if right(core, 1) = ">", verify(core, "-+/%*", "M") > 0, pos("(", core) = 0, left(core, 3) \= "is_", pos("_v<", core) = 0 then do      /* Dim<1,-1> and Dim<2-1,0> are types */
    made = ""; do one over self~typeParts(core); one = self~instancePart(one); if one = "" then return ""; made ||= "," || one; end
    return left(core, pos("<", core)) || substr(made, 2) || ">" || substr(part, length(core) + 1)
  end
  if pos("::value", part"::") > 0 & pos("::value_type", part) = 0 | pos("_v<", part) > 0 | verify(strip(part, "T", "*&"), "+-/%*(!=|", "M") > 0 then do
    if \self~wordsKnown(part) then return ""
    cell = self~eval(.CppParser~new(.CppLexer~tokenize(part || ";"))~share(self~parser)~parseExpression, self~globals, .nil)
    if datatype(cell~value, "W") then return cell~value
    raise syntax 93.900 additional ("the template argument" part "- not supported yet")
  end
  if pos("iter", part) > 0 then part = self~traitTypes(part)
  if pos("::", part) > 0 then part = self~memberType(part)
  if part = "" then return ""
  if \self~wordsKnown(part) then do
    at = self~globals~vars[self~spaceName(part)]; if at \= .nil then if datatype(at~value, "W") then return at~value
    return ""
  end
  return part
::method wordsKnown                        /* every name in this type is a type */
  numeric digits 40
  use strict arg text
  letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789"; rest = text
  do while rest \== ""
    from = verify(rest, letters, "M"); if from = 0 then return 1
    stop = verify(rest, letters, "N", from); if stop = 0 then stop = length(rest) + 1
    word = substr(rest, from, stop - from); qualified = from > 2 & substr(rest, max(1, from - 2), 2) = "::"; rest = substr(rest, stop)
    if qualified | datatype(word, "W") | left(word, 3) = "is_" | (from > 1 & substr(text, max(1, length(text) - length(rest) - length(word)), 1) = ".") then iterate
    if wordpos(word, "int bool char short long unsigned signed float double float80 void size_t string string_view const auto true false nullptr less greater less_equal greater_equal equal_to not_equal_to plus minus multiplies divides modulus negate logical_and logical_or logical_not hash duration time_point errc true_type false_type integral_constant bool_constant ratio functionptr ostream istream stringstream ostringstream istringstream mutex thread nullptr_t byte bitset atomic complex list deque queue stack tuple pair") > 0 then iterate
    if self~classes~hasIndex(word) | self~parser~classNames~hasIndex(word) | self~enumTypes~hasIndex(word) | self~isSpecial(word) | .CppParser~new(.array~new)~knownTypes~hasIndex(word) | self~concepts~hasIndex(word) then iterate
    if self~globals~vars~hasIndex(self~spaceName(word)), left(text, length(word)) = word | verify(text, "+-/%*(!=|", "M") > 0 then iterate
    return 0
  end
  return 1
::method memberType                        /* P<int*>::type */
  numeric digits 40
  use strict arg text
  do while pos("::", text) > 0
    depth = 0; at = 0
    do ci = 1 to length(text) - 2
      ch = substr(text, ci, 1); if ch = "<" then depth += 1; if ch = ">" then depth -= 1
      if depth = 0, substr(text, ci, 2) = "::" then do; at = ci; leave; end
    end
    if at = 0 then return text
    holder = left(text, at - 1); rest = substr(text, at + 2); stop = verify(rest, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789", "N"); if stop = 0 then stop = length(rest) + 1
    member = left(rest, stop - 1); found = ""
    if self~classes~hasIndex(holder) then do current over self~lineage(self~classes[holder]["name"])
      if \self~parser~typeAliases~hasIndex(current"::"member) then iterate
      found = self~parser~typeAliases[current"::"member]; do while self~parser~typeAliases~hasIndex(found); found = self~parser~typeAliases[found]; end; leave
    end
    if found = "" then return text
    text = self~settled(found) || substr(rest, stop)
  end
  return text
::method weightOf                          /* the more a pattern says, the more special it is */
  numeric digits 40
  use strict arg info
  marks = .directory~new; do param over info["params"]; marks[param] = " "; end
  weight = info["needs"]~items; seen = .directory~new
  do part over info["parts"]
    if part["what"] \= "type" then do; weight += 1; iterate; end
    weight += 10 * length(space(self~substitute(part["type"], marks), 0)); if \part["pack"] then weight += 2
    do param over info["params"]; if wordpos(param, translate(part["type"], "   ", "<,>*&")) > 0 then do; if seen~hasIndex(param) then weight += 5; seen[param] = 1; end; end
  end
  return weight
::method matched                           /* what the parameters of this specialisation are, or .nil */
  numeric digits 40
  use strict arg info, given, first
  binds = .directory~new; gi = 0; late = .array~new
  if info["pack"] = "", info["parts"]~items < given~items, first["pack"] = "" then do
    own = .directory~new; do pi = 1 to given~items; own[first["params"][pi]] = given[pi]; end
    do pi = info["parts"]~items + 1 to given~items
      if \first["defaults"]~hasIndex(first["params"][pi]) then return .nil
      if self~instancePart(self~substitute(first["defaults"][first["params"][pi]], own)) \== given[pi] then return .nil
    end
    given = given~section(1, info["parts"]~items)
  end
  do part over info["parts"]
    if part["what"] = "type", part["pack"] then do
      if part["type"] \= info["pack"] then raise syntax 93.900 additional ("a specialisation with the pack" part["type"]"... - not supported yet")
      binds[info["pack"]] = given~section(gi + 1); gi = given~items; iterate
    end
    gi += 1; if gi > given~items then return .nil
    if part["what"] \= "type" then do; if given[gi] \== changestr("std::", part["type"], "") then return .nil; late~append(part); iterate; end
    if \self~unify(changestr("std::", part["type"], ""), given[gi], info, binds) then return .nil
  end
  if gi < given~items then return .nil
  if info["pack"] \= "", \binds~hasIndex(info["pack"]) then return .nil
  do param over info["params"]; if \binds~hasIndex(param) then return .nil; end
  if \self~needsHold(info["needs"], binds) then return .nil
  do part over late
    if part["what"] = "if" then do; if \self~needsHold(.array~of(part["needs"]), binds) then return .nil; iterate; end
    self~callDepth += 1; self~bindingStack[self~callDepth] = binds; good = 1
    do check over part["checks"] while good
      if check~hasIndex("type") then good = self~typeExists(self~substitute(check["type"], binds)); else good = self~compiles(check["expr"])
    end
    self~callDepth -= 1; if \good then return .nil
  end
  return binds
::method typeExists                        /* T::value_type */
  numeric digits 40
  use strict arg text
  if pos("::", text) = 0 then return self~wordsKnown(text)
  holder = left(text, lastpos("::", text) - 1); member = substr(text, lastpos("::", text) + 2); found = self~memberType(text)
  if found \== text then return 1
  if self~classes~hasIndex(holder) then return 0
  head = left(holder, pos("<", holder"<") - 1)
  if wordpos(head, "vector deque list array set map unordered_set unordered_map string string_view") > 0 then do
    if wordpos(member, "value_type size_type iterator const_iterator reference const_reference difference_type") > 0 then return 1
    if member = "key_type" then return wordpos(head, "set map unordered_set unordered_map") > 0
    if member = "mapped_type" then return wordpos(head, "map unordered_map") > 0
    return 0
  end
  if pos("<", holder) = 0 | right(holder, 1) = "*" then return 0
  if head = "optional" then return member = "value_type"
  if head = "pair" then return wordpos(member, "first_type second_type") > 0
  if head = "unique_ptr" | head = "shared_ptr" then return member = "element_type" | (head = "unique_ptr" & wordpos(member, "pointer deleter_type") > 0) | (head = "shared_ptr" & member = "weak_type")
  if wordpos(head, "tuple variant") > 0 then return 0
  raise syntax 93.900 additional ("whether there is a" text "- not supported yet")
::method needsHold
  numeric digits 40
  use strict arg needs, binds
  if needs~items = 0 then return 1
  self~callDepth += 1; self~bindingStack[self~callDepth] = binds; good = 1
  do one over needs while good; good = self~truthOf(self~eval(one, self~globals, .nil)); end
  self~callDepth -= 1
  return good
::method unify                             /* the pattern T* against int** */
  numeric digits 40
  use strict arg pattern, given, info, binds
  if info["params"]~hasItem(pattern), pattern \= info["pack"] then do
    if binds~hasIndex(pattern) then return binds[pattern] == given
    binds[pattern] = given; return 1
  end
  if pattern == given then return 1
  do ending over .array~of("&&", "&", "*", "[]")
    if right(pattern, length(ending)) = ending then do
      if right(given, length(ending)) \= ending then return 0
      if ending = "&", right(given, 2) = "&&" then return 0
      return self~unify(left(pattern, length(pattern) - length(ending)), left(given, length(given) - length(ending)), info, binds)
    end
  end
  if right(pattern, 1) = "]" then do
    if right(given, 1) \= "]" then return 0
    parse value reverse(pattern) with "]" size "[" rest; parse value reverse(given) with "]" have "[" from
    return self~unify(reverse(size), reverse(have), info, binds) & self~unify(reverse(rest), reverse(from), info, binds)
  end
  if right(pattern, 1) \= ">" | right(given, 1) \= ">" then return 0
  head = left(pattern, pos("<", pattern) - 1); if head \== left(given, pos("<", given) - 1) then return 0
  a = self~typeParts(pattern); b = self~typeParts(given)
  do i = 1 to a~items
    if info["pack"] \= "", a[i] = info["pack"]"..." then do; binds[info["pack"]] = b~section(i); return 1; end
    if i > b~items then return 0
    if \self~unify(a[i], b[i], info, binds) then return 0
  end
  return a~items = b~items
::method instanceTokens                    /* the tokens of a template with what its parameters stand for */
  numeric digits 40
  use strict arg from, binds, name, text
  tokens = .array~new; do t over from; copy = .CppDir~of; do key over t; copy[key] = t[key]; end; tokens~append(copy); end
  packs = .directory~new; do param over binds; if binds[param]~isA(.Array) then packs[param] = binds[param]; end
  if packs~items > 0 then tokens = self~unpacked(tokens, packs)
  self~ownTypes(tokens, text)
  out = .array~new
  do ti = 1 to tokens~items
    t = tokens[ti]; after = ""; if ti < tokens~items then after = tokens[ti + 1]["text"]; before = ""; if ti > 1 then before = tokens[ti - 1]["text"]
    if t["kind"] \= "id" | wordpos(before, ". ->") > 0 then do; out~append(t); iterate; end
    if t["text"] = name, after \= "<" then do; t["text"] = text; out~append(t); iterate; end
    if t["text"] = "template", after = "<" | after = "<>" then nop
    if \binds~hasIndex(t["text"]) | (before = "::" & ti > 2) then do; out~append(t); iterate; end
    given = binds[t["text"]]; if given~isA(.Array) then raise syntax 93.900 additional ("the pack" t["text"] "used like this - not supported yet")
    if datatype(given, "W") then do
      if given < 0 then do; out~append(.CppDir~of("kind", "op", "text", "(", "line", t["line"])); out~append(.CppDir~of("kind", "op", "text", "-", "line", t["line"])); end
      out~append(.CppDir~of("kind", "int", "text", abs(given), "line", t["line"]))
      if given < 0 then out~append(.CppDir~of("kind", "op", "text", ")", "line", t["line"]))
      iterate
    end
    t["text"] = given; self~parser~knownTypes[given] = 1; out~append(t)
  end
  ti = 1
  do while ti < out~items
    if out[ti]["kind"] = "id", out[ti + 1]["text"] = "<" then if self~isSpecial(out[ti]["text"]) then do
      depth = 0; do tj = ti + 1 to out~items; if out[tj]["text"] = "<" then depth += 1; if out[tj]["text"] = ">" then depth -= 1; if out[tj]["text"] = ">>" then depth -= 2; if depth <= 0 then leave; end
      if depth = 0, tj < out~items then if wordpos(out[tj + 1]["text"], "( {") > 0 then do
        piece = ""; do tk = ti to tj; if tk > ti then if out[tk]["kind"] = "id", out[tk - 1]["kind"] = "id" then piece ||= " "; piece ||= out[tk]["text"]; end; piece = changestr("long long", piece, "long"); piece = changestr("std::", piece, "")
        out[ti]["text"] = piece; self~parser~knownTypes[piece] = 1; do tj - ti; out~delete(ti + 1); end
      end
    end
    ti += 1
  end
  return out
::method unpacked                          /* f(args)... for each of the pack */
  numeric digits 40
  use strict arg tokens, packs
  ti = 1
  do while ti <= tokens~items
    if tokens[ti]["text"] \= "..." | tokens[ti]["kind"] \= "op" then do; ti += 1; iterate; end
    line = tokens[ti]["line"]
    if ti > 1, tokens[ti - 1]["text"] = "sizeof" then do
      which = tokens[ti + 2]["text"]; if \packs~hasIndex(which) then do; ti += 1; iterate; end
      new = tokens~section(1, ti - 2); new~append(.CppDir~of("kind", "int", "text", packs[which]~items, "line", line)); new~appendAll(tokens~section(ti + 4)); tokens = new; iterate
    end
    /* a fold: ( e op ... )  ( ... op e )  ( a op ... op e ) */
    if self~isFold(tokens, ti) then do
      open = ti; depth = 0; do until depth < 0; open -= 1; if wordpos(tokens[open]["text"], ") ] }") > 0 then depth += 1; if wordpos(tokens[open]["text"], "( [ {") > 0 then depth -= 1; end
      close = ti; depth = 0; do until depth < 0; close += 1; if wordpos(tokens[close]["text"], "( [ {") > 0 then depth += 1; if wordpos(tokens[close]["text"], ") ] }") > 0 then depth -= 1; end
      made = self~folded(tokens~section(open + 1, close - open - 1), ti - open, packs)
      if made = .nil then do; ti += 1; iterate; end
      new = tokens~section(1, open); new~appendAll(made); new~appendAll(tokens~section(close)); tokens = new; ti = open + 1; iterate
    end
    from = ti; depth = 0
    do while from > 1
      p = tokens[from - 1]["text"]; op = tokens[from - 1]["kind"] = "op"
      if op, wordpos(p, ") ] } >") > 0 then depth += 1
      if op, p = ">>" then depth += 2
      if op, wordpos(p, "( [ { <") > 0 then do; if depth = 0 then leave; depth -= 1; end
      if op, depth = 0, wordpos(p, ", ; :") > 0 then leave
      from -= 1
    end
    pattern = tokens~section(from, ti - from); many = -1
    do t over pattern; if t["kind"] = "id", packs~hasIndex(t["text"]) then many = packs[t["text"]]~items; end
    if many < 0 then do; ti += 1; iterate; end
    new = tokens~section(1, from - 1); rest = ti + 1; valueName = ""
    if tokens[ti + 1]["kind"] = "id" then do; valueName = tokens[ti + 1]["text"]; rest = ti + 2; list = .array~new; do i = 1 to many; list~append(valueName"__"i); end; packs[valueName] = list; end
    if many = 0 then do                                                       /* nothing, and one comma less */
      if new~items > 0, new[new~items]["text"] = "," then new~delete(new~items); else if tokens[rest]["text"] = "," then rest += 1
    end
    do i = 1 to many
      if i > 1 then new~append(.CppDir~of("kind", "op", "text", ",", "line", line))
      new~appendAll(self~eachOf(pattern, packs, i)); if valueName \= "" then new~append(.CppDir~of("kind", "id", "text", valueName"__"i, "line", line))
    end
    ti = new~items + 1; new~appendAll(tokens~section(rest)); tokens = new
  end
  return tokens
::method eachOf
  numeric digits 40
  use strict arg pattern, packs, i
  out = .array~new
  do t over pattern
    copy = .CppDir~of; do key over t; copy[key] = t[key]; end
    if t["kind"] = "id", packs~hasIndex(t["text"]) then do
      copy["text"] = packs[t["text"]][i]; if datatype(copy["text"], "W") then copy["kind"] = "int"; else if \datatype(translate(copy["text"], "a", "_"), "A") then self~parser~knownTypes[copy["text"]] = 1
    end
    out~append(copy)
  end
  return out
::method isFold
  numeric digits 40
  use strict arg tokens, at
  signs = "+ - * / % && || & | ^ << >> == != < <= >= ,"
  if at > 1, at < tokens~items then do
    if tokens[at - 1]["kind"] = "op", wordpos(tokens[at - 1]["text"], signs) > 0, tokens[at + 1]["text"] = ")" then return tokens[at - 1]["text"] \= "," | self~foldOpens(tokens, at)
    if tokens[at - 1]["text"] = "(", tokens[at + 1]["kind"] = "op", wordpos(tokens[at + 1]["text"], signs) > 0 then return 1
    if tokens[at - 1]["kind"] = "op", tokens[at + 1]["kind"] = "op", tokens[at - 1]["text"] = tokens[at + 1]["text"], wordpos(tokens[at - 1]["text"], signs) > 0 then return 1
  end
  return 0
::method foldOpens
  numeric digits 40
  use strict arg tokens, at
  depth = 0
  do open = at - 1 to 1 by -1 until depth < 0; if wordpos(tokens[open]["text"], ") ] }") > 0 then depth += 1; if wordpos(tokens[open]["text"], "( [ {") > 0 then depth -= 1; end
  if open < 2 then return 1
  return tokens[open - 1]["kind"] = "op" & tokens[open - 1]["text"] \= ">"
::method folded
  numeric digits 40
  use strict arg inner, dots, packs
  line = inner[1]["line"]; start = .nil; right = 0
  if dots = inner~items then do; op = inner[dots - 1]; pattern = inner~section(1, dots - 2); right = 1; end
  else if dots = 1 then do; op = inner[2]; pattern = inner~section(3); end
  else do
    op = inner[dots - 1]; a = inner~section(1, dots - 2); b = inner~section(dots + 2); packed = 0
    do t over a; if t["kind"] = "id", packs~hasIndex(t["text"]) then packed = 1; end
    if packed then do; pattern = a; start = b; right = 1; end; else do; pattern = b; start = a; end
  end
  many = -1; do t over pattern; if t["kind"] = "id", packs~hasIndex(t["text"]) then many = packs[t["text"]]~items; end
  if many < 0 then return .nil
  terms = .array~new; if start \= .nil, \right then terms~append(start)
  do i = 1 to many; terms~append(self~eachOf(pattern, packs, i)); end
  if start \= .nil, right then terms~append(start)
  if terms~items = 0 then do
    what = wordpos(op["text"], "&& || ,"); if what = 0 then raise syntax 93.900 additional ("a fold of nothing with" op["text"] "- does not compile")
    return .array~of(.CppDir~of("kind", "int", "text", what = 1, "line", line))
  end
  open = .CppDir~of("kind", "op", "text", "(", "line", line); close = .CppDir~of("kind", "op", "text", ")", "line", line)
  if right then do; out = terms[terms~items]; do i = terms~items - 1 to 1 by -1; new = .array~of(open~copy); new~appendAll(terms[i]); new~append(op~copy); new~append(open~copy); new~appendAll(out); new~append(close~copy); new~append(close~copy); out = new; end; end
  else do; out = terms[1]; do i = 2 to terms~items; new = .array~of(open~copy); new~appendAll(out); new~append(close~copy); new~append(op~copy); new~appendAll(terms[i]); out = new; end; end
  return out
::method compiles                          /* whether this expression means something: std::void_t, requires */
  numeric digits 40
  use strict arg node, scope = .nil
  if scope = .nil then scope = self~globals
  kind = node["node"]
  select
    when kind = "literal" | kind = "name" then return 1
    when kind = "call", node["callee"]["node"] = "member" then do
      type = self~nakedType(self~typeOf(node["callee"]["object"], scope, .nil))
      if type = "" then raise syntax 93.900 additional ("whether this expression compiles - not supported yet")
      if self~classes~hasIndex(left(type, pos("<", type"<") - 1)) | self~classes~hasIndex(type) then return self~findMethod(type, node["callee"]["member"], node["args"]~items) \= .nil
      if pos("<", type) = 0, wordpos(type, "string string_view") = 0 then return 0
      return self~tried(.CppDir~of("node", "call", "callee", .CppDir~of("node", "member", "member", node["callee"]["member"], "object", .CppDir~of("node", "cell", "cell", self~sampleOf(type))), "args", self~samples(node["args"], scope)))
    end
    when kind = "call", node["callee"]["node"] = "name" then do
      if wordpos(node["callee"]["name"], "std::declval declval") > 0 then return 1
      types = .array~new; do arg over node["args"]; types~append(self~sampleOf(self~nakedType(self~typeOf(arg, scope, .nil)))); end
      cell = scope~lookup(node["callee"]["name"]); if cell \= .nil then do
        if self~classes~hasIndex(cell~type) then return self~findMethod(cell~type, "operator()", node["args"]~items) \= .nil
        if self~isNumber(cell) | cell~type = "string" then return 0
      end
      if self~isUserFunction(node["callee"]["name"], node["args"]~items, .nil) then return self~freeFunction(node["callee"]["name"], types) \== ""
      raise syntax 93.900 additional ("whether" node["callee"]["name"] "can be called - not supported yet")
    end
    when kind = "binary" then do
      a = self~nakedType(self~typeOf(node["left"], scope, .nil)); if node["left"]["node"] = "name", wordpos(node["left"]["name"], "std::cout cout") > 0 then a = "ostream"
      b = self~nakedType(self~typeOf(node["right"], scope, .nil)); if a = "" | b = "" then raise syntax 93.900 additional ("whether this expression compiles - not supported yet")
      if self~classes~hasIndex(a) | self~classes~hasIndex(b) then do
        op = "operator" || node["op"]; if self~classes~hasIndex(a) then if self~findMethod(a, op, 1) \= .nil then return 1
        return self~freeFunction(op, .array~of(self~sampleOf(a), self~sampleOf(b))) \== ""
      end
      if a = "ostream" then return self~isNumber(.CppValue~new(b, 0)) | wordpos(b, "string string_view char* bool char") > 0
      if self~isNumber(.CppValue~new(a, 0)), self~isNumber(.CppValue~new(b, 0)) then return \(wordpos(node["op"], "% << >> & | ^") > 0 & (a = "double" | b = "double" | a = "float" | b = "float"))
      if a = b, wordpos(node["op"], "== !=") > 0 then return 1
      if a = b, wordpos(node["op"], "< > <= >=") > 0 then return left(a, 10) \= "unordered_"
      if a = "string", b = "string" then return node["op"] = "+"
      if wordpos(node["op"], "- * / %") > 0, right(a, 1) \= "*" then return 0
      if node["op"] = "+", right(a, 1) \= "*", right(b, 1) \= "*" then return 0
      raise syntax 93.900 additional ("whether" a node["op"] b "compiles - not supported yet")
    end
    when kind = "unary" | kind = "postfix" then do
      a = self~nakedType(self~typeOf(node["operand"], scope, .nil))
      if a = "" then raise syntax 93.900 additional ("whether this expression compiles - not supported yet")
      if self~classes~hasIndex(a) then return self~findMethod(a, "operator" || node["op"], 0) \= .nil | self~findMethod(a, "operator" || node["op"], 1) \= .nil
      if node["op"] = "*" then return right(a, 1) = "*" | a = ".iterator" | wordpos(left(a, pos("<", a"<") - 1), "optional unique_ptr shared_ptr") > 0
      return self~isNumber(.CppValue~new(a, 0)) | (right(a, 1) = "*" & node["op"] \= "-") | a = ".iterator"
    end
    when kind = "member" then do
      a = self~nakedType(self~typeOf(node["object"], scope, .nil)); if a = "" then raise syntax 93.900 additional ("whether this expression compiles - not supported yet")
      if \self~classes~hasIndex(a) then return 0
      return self~sampleOf(a)~value~fields~hasIndex(node["member"]) | self~fieldType(a, node["member"]) \= ""
    end
    otherwise raise syntax 93.900 additional ("whether this" kind "compiles - not supported yet")
  end
::method nakedType
  numeric digits 40
  use strict arg type
  return changestr("std::", strip(type, "T", "&"), "")
::method samples
  numeric digits 40
  use strict arg nodes, scope
  out = .array~new; do node over nodes; out~append(.CppDir~of("node", "cell", "cell", self~sampleOf(self~nakedType(self~typeOf(node, scope, .nil))))); end
  return out
::method tried                             /* a call on a sample of the library: only "no method" is a no */
  numeric digits 40
  use strict arg node
  signal on syntax name broke
  kept = self~output; self~eval(node, self~globals, .nil); self~output = kept
  return 1
broke:
  text = condition("O")~message; self~output = kept
  if pos("no method", text) > 0 | pos("has no", text) > 0 then return 0
  return 1
::method memberTypes                       /* every P<int*>::type in a type */
  numeric digits 40
  use strict arg type
  do 50
    at = 0; letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789"; from = 1
    do forever
      at = pos("::", type, from); if at = 0 then return type
      from = at + 2; stop = verify(type, letters, "N", from); if stop = 0 then stop = length(type) + 1
      if self~parser~memberTypes~hasIndex(substr(type, from, stop - from)) then leave
    end
    start = at - 1; depth = 0
    do start = at - 1 to 1 by -1
      ch = substr(type, start, 1)
      if ch = ">" then depth += 1
      if ch = "<" then do; if depth = 0 then leave; depth -= 1; end
      if ch = ",", depth = 0 then leave
    end
    whole = substr(type, start + 1, stop - start - 1); found = self~memberType(whole); if found == whole then return type
    type = left(type, start) || found || substr(type, stop)
  end
  raise syntax 93.900 additional ("the type" type "- not supported yet")
::method namedBases                        /* a base such as F<4-1> is F<3> */
  numeric digits 40
  use strict arg decl
  do bi = 1 to decl["bases"]~items
    if \self~isSpecial(decl["bases"][bi]) then iterate
    base = self~classes[decl["baseTypes"][bi]]; if base = .nil then raise syntax 93.900 additional ("the base" decl["baseTypes"][bi] "of" decl["name"] "- not supported yet")
    decl["bases"][bi] = base["name"]; decl["baseTypes"][bi] = base["name"]
  end
  if decl["bases"]~items > 0 then decl["base"] = decl["bases"][1]
::method truthAbove                        /* ::value out of std::true_type, std::false_type or std::integral_constant */
  numeric digits 40
  use strict arg className
  do current over self~lineage(className)
    if wordpos(changestr("std::", current, ""), "true_type false_type") > 0 then return .CppValue~new("bool", changestr("std::", current, "") = "true_type")
    if \self~classes~hasIndex(current) then iterate
    do bi = 1 to self~classes[current]["bases"]~items
      type = changestr("std::", self~classes[current]["baseTypes"][bi], ""); if left(type, 18) = "integral_constant<" then do; parts = self~typeParts(type); return self~convert(.CppValue~new("int", self~templateArg(parts[2], self~globals, .nil)), parts[1]); end
      if left(type, 14) = "bool_constant<" then return .CppValue~new("bool", self~templateArg(self~typeParts(type)[1], self~globals, .nil) \= 0)
    end
  end
  return .nil
::method hashTable
  numeric digits 40
  use strict arg type
  return .CppHashTable~new(self~typeParts(type)[1], self)
::method hasherOf                          /* the hash function that the type of an unordered container names, or "" */
  numeric digits 40
  use strict arg object
  parts = self~typeParts(object~type); at = 2 + (left(object~type, 14) = "unordered_map<")
  if parts~items < at then return ""
  if parts~items > at then raise syntax 93.900 additional ("an unordered container with its own == - not supported yet")
  if left(parts[at], 5) = "hash<", \self~isSpecial("hash") then return ""
  return parts[at]
::method hashedKey                         /* the text of a key, found by the hash function and the == of the program */
  numeric digits 40
  use strict arg object, cell
  kind = self~keyTypeOf(object); given = self~elementFrom(self~named(cell), kind); table = object~value; hasher = self~hasherOf(object)
  if hasher = "" then do; hasher = "hash<"kind">"; if \self~isSpecial("hash") then raise syntax 93.900 additional ("no std::hash for" kind "- does not compile"); end
  if \self~classes~hasIndex(hasher) then raise syntax 93.900 additional ("the hash function" hasher "- not supported yet")
  code = self~callable(self~construct(hasher, .array~new), .array~of(given), .nil)~value; if code < 0 then code += 18446744073709551616
  if \self~classes~hasIndex(kind) then do
    if pos("<", kind) > 0 then text = given~toString; else text = self~convert(given~copy, kind)~toString
    if \table~hasIndex(text) then table~codes[text] = code
    return text
  end
  do key over table~allIndexes
    if table~codeOf(key) \= code then iterate
    if left(object~type, 14) = "unordered_map<" then have = object~keyCells[key]; else have = table[key]
    if self~same(have, given) then return key
  end
  self~keyCount += 1; text = "object 2" self~keyCount; table~codes[text] = code
  return text
::method hashOfText                        /* std::hash of a key that is kept as its text */
  numeric digits 40
  use strict arg kind, text
  kind = changestr("std::", kind, "")
  if self~enumTypes~hasIndex(kind) then do; kind = self~enumTypes[kind]; if kind = "" then kind = "int"; end
  select
    when wordpos(kind, "string string_view") > 0 then return cppHashBytes(text)
    when wordpos(kind, "char") > 0, \datatype(text, "W") | length(text) = 1 then do; code = c2d(text); if code > 127 then code += 18446744073709551616 - 256; return code; end
    when wordpos(kind, "double float float80") > 0 then return self~hashOf(kind, .CppValue~new(kind, text))
    when datatype(text, "W") then do; if text < 0 then return text + 18446744073709551616; return text + 0; end
    otherwise raise syntax 93.900 additional ("the order of an unordered container with keys of" kind "- not supported yet")
  end
::method hashOf                            /* std::hash<kind> of a value */
  numeric digits 40
  use strict arg kind, cell
  kind = changestr("std::", kind, "")
  if wordpos(kind, "string string_view") > 0 then return cppHashBytes(cell~toString)
  if wordpos(kind, "double float float80") > 0 then do
    if kind = "float80" then raise syntax 93.900 additional ("std::hash of long double - not supported yet")
    value = self~convert(cell~copy, kind)~value; if value = 0 then return 0
    size = 8; if kind = "float" then size = 4
    return cppHashBytes(reverse(d2c(cppBits(value, size), size)))
  end
  if self~enumTypes~hasIndex(kind) then value = cell~value; else value = self~convert(cell~copy, kind)~value
  if \datatype(value, "W") then if kind = "char" then value = c2d(value) - 256 * (c2d(value) > 127); else raise syntax 93.900 additional ("std::hash of" kind "- not supported yet")
  if value < 0 then value += 18446744073709551616
  return value
::method isTime
  numeric digits 40
  use strict arg cell
  return left(cell~type, 9) = "duration<" | left(cell~type, 11) = "time_point<"
::method timeParts                         /* duration<long,1,1000>: long 1 1000 */
  numeric digits 40
  use strict arg type
  if left(type, 11) = "time_point<" then return "long 1 1000000000"
  return translate(substr(type, 10, length(type) - 10), " ", ",")
::method toDuration                        /* how: 0 only what loses nothing, 1 cut off, 2 down, 3 up, 4 to the nearest, 5 a number is taken as it is */
  numeric digits 60
  use strict arg value, type, how
  parse value self~timeParts(type) with kind n d
  if value~value~isA(.Array), value~type \= "initlist" then value = .CppValue~new("initlist", value~value)
  if \self~isTime(value) then do
    if value~type = "initlist" then do; if value~value~items = 0 then return .CppValue~new(type, 0); value = value~value[1]; if self~isTime(value) then return self~toDuration(value, type, how); how = 5; end
    if how \= 5 then raise syntax 93.900 additional ("a duration from a" value~type "without its unit - does not compile")
    if kind = "long", wordpos(value~type, "double float float80") > 0 then raise syntax 93.900 additional ("a whole duration from a" value~type "- does not compile")
    return .CppValue~new(type, value~value)
  end
  parse value self~timeParts(value~type) with from fn fd
  if \value~initialized then raise syntax 93.900 additional ("a duration that is not set is read - UB refused")
  top = fn * d; low = fd * n
  if kind = "double" then do; numeric digits 40; g = self~common(top, low); top = top / g; low = low / g; x = cppNearest(value~value * top, 53); return .CppValue~new(type, cppNearest(x / low, 53)); end
  if how = 0 | how = 5 then if from = "double" | top // low \= 0 then raise syntax 93.900 additional ("this duration would lose something here; std::chrono::duration_cast is missing - does not compile")
  exact = value~value * top; cut = exact % low
  select
    when how = 2 then if exact < 0, exact // low \= 0 then cut -= 1; else nop
    when how = 3 then if exact > 0, exact // low \= 0 then cut += 1; else nop
    when how = 4 then do
      if exact < 0, exact // low \= 0 then cut -= 1
      over = 2 * (exact - cut * low); if over > low | (over = low & cut // 2 \= 0) then cut += 1
    end
    otherwise nop
  end
  return .CppValue~new(type, cut)
::method common
  numeric digits 60
  use strict arg a, b
  do while b \= 0; parse value a // b b with b a; end
  return a
::method timeType                          /* the type that two of them have in common */
  numeric digits 60
  use strict arg a, b
  parse value self~timeParts(a) with ka na da; parse value self~timeParts(b) with kb nb db
  kind = "long"; if ka = "double" | kb = "double" then kind = "double"
  return "duration<"kind"," || self~common(na, nb) || "," || da * db / self~common(da, db) || ">"
::method timeOp
  numeric digits 40
  use strict arg op, left, right, scope, thisObject
  if self~isTime(left), self~isTime(right) then do
    if \left~initialized | \right~initialized then raise syntax 93.900 additional ("a duration that is not set is read - UB refused")
    points = (left(left~type, 11) = "time_point<") + 2 * (left(right~type, 11) = "time_point<")
    type = self~timeType(left~type, right~type); a = self~toDuration(left, type, 0)~value; b = self~toDuration(right, type, 0)~value; parse value self~timeParts(type) with kind .
    if wordpos(op, "< > <= >= == !=") > 0 then do
      if points = 1 | points = 2 then raise syntax 93.900 additional ("a time_point" op "a duration - does not compile")
      return self~combine(op, .CppValue~new(kind, a), .CppValue~new(kind, b), scope, thisObject)
    end
    if op = "/", points = 0 then return self~combine("/", .CppValue~new(kind, a), .CppValue~new(kind, b), scope, thisObject)
    if wordpos(op, "+ - %") = 0 | (points = 3 & op \= "-") | (points = 2 & op \= "+") then raise syntax 93.900 additional ("a" left~type op "a" right~type "- does not compile")
    made = self~combine(op, .CppValue~new(kind, a), .CppValue~new(kind, b), scope, thisObject)~value
    if points = 1 | points = 2 then return .CppValue~new("time_point<steady>", made)
    return .CppValue~new(type, made)
  end
  if wordpos(left~type, "ostream stringstream ostringstream") > 0, op = "<<" then return self~combine("<<", left, .CppValue~new("string", self~timeText(right)), scope, thisObject)
  if self~isTime(left), wordpos(op, "* / %") > 0, self~isNumber(right) then do
    parse value self~timeParts(left~type) with kind n d; if cppWidth(right~type) > 0 then kind = "double"
    return .CppValue~new("duration<"kind","n","d">", self~combine(op, .CppValue~new(kind, left~value), right, scope, thisObject)~value)
  end
  if self~isTime(right), op = "*", self~isNumber(left) then return self~timeOp("*", right, left, scope, thisObject)
  raise syntax 93.900 additional ("a" left~type op "a" right~type "- does not compile")
::method timeText                          /* 250ms */
  numeric digits 40
  use strict arg cell
  if left(cell~type, 11) = "time_point<" then raise syntax 93.900 additional ("a time_point as text - not supported yet")
  parse value self~timeParts(cell~type) with kind n d; text = cppGeneral(cell~value, 6); if kind = "long" then text = cell~value
  known = "1/1000000000 1/1000000 1/1000 1/100 1/10 1/1 60/1 3600/1 86400/1"; at = wordpos(n"/"d, known)
  if at > 0 then return text || word("ns us ms cs ds s min h d", at)
  if d = 1 then return text"["n"]s"
  return text"["n"/"d"]s"
::method timeMember
  numeric digits 40
  use strict arg object, member, args
  if \object~initialized then raise syntax 93.900 additional ("a duration that is not set is read - UB refused")
  parse value self~timeParts(object~type) with kind n d
  if left(object~type, 9) = "duration<" then do
    if member = "count" then return .CppValue~new(kind, object~value)
    if wordpos(member, "zero min max") > 0 then return self~timeStatic(object~type, member)
  end
  else if member = "time_since_epoch" then return .CppValue~new("duration<long,1,1000000000>", object~value)
  raise syntax 93.900 additional (object~type "has no method" member "here - not supported yet")
::method timeStatic
  numeric digits 40
  use strict arg type, member
  parse value self~timeParts(type) with kind .
  if member = "zero" then return .CppValue~new(type, 0)
  if kind = "long", member = "max" then return .CppValue~new(type, 9223372036854775807)
  if kind = "long", member = "min" then return .CppValue~new(type, -9223372036854775808)
  raise syntax 93.900 additional (type"::"member "- not supported yet")
::method pointerText                       /* the characters between two pointers, which must point into one text */
  numeric digits 40
  use strict arg from, stop
  a = self~decayed(from); b = self~decayed(stop); if a~value = .nil | b~value = .nil then do; if a~value = .nil & b~value = .nil then return ""; raise syntax 93.900 additional ("a range from a null pointer - UB refused"); end
  if \a~value~isA(.Directory) | \b~value~isA(.Directory) then raise syntax 93.900 additional ("characters from a" a~type "- not supported yet")
  if a~value["holder"] \== b~value["holder"] | a~value["key"] > b~value["key"] then raise syntax 93.900 additional ("a range of two pointers that do not belong together - UB refused")
  text = ""; do at = a~value["key"] to b~value["key"] - 1
    cell = a~value["holder"][at]; if cell = .nil then raise syntax 93.900 additional ("a range beyond the end - UB refused"); if \cell~initialized then raise syntax 93.900 additional ("a character that is not set is read - UB refused")
    code = cell~value; if \datatype(code, "W") | (cell~type = "char" & length(code) = 1 & \datatype(code, "W")) then code = c2d(code); text ||= d2c((code // 256 + 256) // 256, 1)
  end
  return text
::method charsResult                       /* what from_chars and to_chars give: ptr and ec */
  numeric digits 40
  use strict arg from, gone, code
  if \self~classes~hasIndex("to_chars_result") then self~registerDecl(.CppParser~new(.CppLexer~tokenize("struct to_chars_result{ char* ptr; errc ec; };"))~share(self~parser)~parseDeclaration, "")
  made = .CppObject~new("to_chars_result"); at = self~decayed(from); place = at~value; if place \= .nil then place = .CppDir~of("holder", place["holder"], "key", place["key"] + gone)
  made~fields["ptr"] = .CppValue~new("char*", place); made~fields["ec"] = .CppValue~new("errc", code)
  return .CppValue~new("to_chars_result", made)
::method fromChars
  numeric digits 40
  use strict arg args
  text = self~pointerText(args[1], args[2]); target = args[3]; base = 10; if args~items > 3 then base = args[4]~value
  if wordpos(target~type, "double float float80") > 0 then do
    if args~items > 3 then raise syntax 93.900 additional ("std::from_chars with a format - not supported yet")
    at = 1; if left(text, 1) = "-" then at = 2
    stop = verify(text" ", "0123456789", "N", at); digits = stop - at
    if substr(text, stop, 1) = "." then do; more = verify(text" ", "0123456789", "N", stop + 1); digits += more - stop - 1; stop = more; end
    if digits = 0 then do; if wordpos(lower(substr(text, at, 3)), "inf nan") > 0 then raise syntax 93.900 additional ("std::from_chars of inf or nan - not supported yet"); return self~charsResult(args[1], 0, 22); end
    if lower(substr(text, stop, 1)) = "e" then do; expAt = stop + 1; if pos(substr(text" ", expAt, 1), "+-") > 0 then expAt += 1; more = verify(text" ", "0123456789", "N", expAt); if more > expAt then stop = more; end
    bits = 53; if target~type = "float" then bits = 24
    number = left(text, stop - 1); if right(number, 1) = "." then number = left(number, length(number) - 1)
    value = cppNearest(number, bits); if \datatype(value, "N") then return self~charsResult(args[1], stop - 1, 34)
    target~value = value; target~initialized = 1; return self~charsResult(args[1], stop - 1, 0)
  end
  if \self~isNumber(target) | target~type = "bool" then raise syntax 93.900 additional ("std::from_chars into a" target~type "- not supported yet")
  known = left("0123456789abcdefghijklmnopqrstuvwxyz", base); at = 1; low = lower(text); signed = self~wrapped(-1, target~type) < 0
  if left(text, 1) = "-", signed then at = 2
  stop = verify(low"!", known, "N", at); if stop = at then return self~charsResult(args[1], 0, 22)
  value = 0; do ci = at to stop - 1; value = value * base + pos(substr(low, ci, 1), known) - 1; end
  if at = 2 then value = -value
  if self~wrapped(value, target~type) \= value then return self~charsResult(args[1], stop - 1, 34)
  target~value = value; target~initialized = 1
  return self~charsResult(args[1], stop - 1, 0)
::method wrapped                           /* this whole number as this type */
  numeric digits 40
  use strict arg value, type
  parse value self~sizeOf(type) with size .; all = 256 ** size; value = (value // all + all) // all
  if (word(type, 1) = "unsigned") | type = "size_t" then return value
  if value >= all / 2 then return value - all
  return value
::method toChars
  numeric digits 40
  use strict arg args
  if wordpos(args[3]~type, "double float float80") > 0 then raise syntax 93.900 additional ("std::to_chars of a" args[3]~type "- not supported yet")
  base = 10; if args~items > 3 then base = args[4]~value
  value = abs(args[3]~value); text = ""; do until value = 0; text = substr("0123456789abcdefghijklmnopqrstuvwxyz", value // base + 1, 1) || text; value = value % base; end
  if args[3]~value < 0 then text = "-"text
  a = self~decayed(args[1]); b = self~decayed(args[2]); if a~value["holder"] \== b~value["holder"] then raise syntax 93.900 additional ("a range of two pointers that do not belong together - UB refused")
  room = b~value["key"] - a~value["key"]
  if length(text) > room then return self~charsResult(args[2], 0, 75)
  self~textInto(a, text, "std::to_chars")
  return self~charsResult(args[1], length(text), 0)
::method cutText                           /* strtok */
  numeric digits 40
  use strict arg args
  marks = self~upToZero(args[2]); start = args[1]
  if start~value \= .nil, start~type \= "nullptr", \(datatype(start~value, "W")) then self~cutAt = self~decayed(start)~value~copy
  at = self~cutAt; if at = .nil then return .CppValue~new("char*", .nil)
  if start~type = "string" then raise syntax 93.900 additional ("strtok on a text that is const - UB refused")
  holder = at["holder"]; key = at["key"]; from = 0
  do forever
    if \holder~isA(.Array) | key > holder~items then raise syntax 93.900 additional ("strtok beyond the end of the array - UB refused")
    code = holder[key]~value; if \datatype(code, "W") then code = c2d(code); ch = d2c((code // 256 + 256) // 256, 1)
    if code = 0 then do; self~cutAt = .nil; if from = 0 then return .CppValue~new("char*", .nil); leave; end
    if pos(ch, marks) = 0 then do; if from = 0 then from = key; end
    else if from > 0 then do; self~textInto(.CppValue~new("char*", .CppDir~of("holder", holder, "key", key)), "00"x, "strtok"); self~cutAt = .CppDir~of("holder", holder, "key", key + 1); leave; end
    key += 1
  end
  return .CppValue~new("char*", .CppDir~of("holder", holder, "key", from))
::method unsetPlace                        /* a place without a value yet, found without doing anything */
  numeric digits 40
  use strict arg node, scope, thisObject
  if node["node"] = "name" then do
    if node~hasIndex("templateArgs") then return 0
    at = self~placeOf(node["name"], scope, thisObject)
  end
  else do
    if \self~isStill(node) then return 0
    root = node; do while wordpos(root["node"], "index member") > 0; root = root["object"]; end
    if root["node"] \= "name" then return 0
    signal on syntax name notThere
    at = self~lvalue(node, scope, thisObject)
  end
  if at = .nil then return 0
  cell = at["holder"][at["key"]]; if \cell~isA(.CppValue) then return 0
  if cell~value~isA(.CppObject) | cell~value~isA(.Array) then return 0
  return \cell~initialized & \cell~expired
notThere: return 0
::method setsIt                            /* every function that can be meant takes this argument by T& */
  numeric digits 40
  use strict arg node, at, scope, thisObject
  callee = node["callee"]; many = node["args"]~items; lists = .array~new
  if callee["node"] = "name" then do
    name = callee["name"]; bare = substr(name, lastpos(":", name) + 1)
    if bare = "from_chars" then return at = 3
    cell = scope~lookup(name); if cell \= .nil then if cell~type = "lambda", cell~value~isA(.Directory) then if cell~value["params"]~isA(.Array) then lists~append(cell~value["params"])
    if cell = .nil then do key over self~functions
      parse value reverse(key) with count "/" whole; whole = reverse(whole); count = reverse(count)
      if substr(whole, lastpos(":", whole) + 1) \== bare then iterate
      do fn over self~functions[key]; if fn["params"]~items >= many | fn["templatePack"] \= .nil then lists~append(fn["params"]); end
    end
    if lists~items = 0, thisObject~isA(.CppObject) then callee = .CppDir~of("node", "member", "member", bare)
  end
  if callee["node"] = "member" then do className over self~classes~allIndexes
    decl = self~classes[className]; if \decl["members"]~isA(.Array) then iterate
    do m over decl["members"]; if wordpos(m["node"], "method declared") > 0, m["name"] = callee["member"] then if m["params"]~isA(.Array) then if m["params"]~items >= many then lists~append(m["params"]); end
  end
  if lists~items = 0 then return 0
  do params over lists
    if at > params~items then return 0
    if right(params[at]["type"], 1) \= "&" | right(params[at]["type"], 2) = "&&" & params[at]["forwarding"] \= 1 | params[at]["const"] = 1 then return 0
  end
  return 1
::method unnamedOf                         /* the object that really has this member: x.i where i stands in a union without a name */
  numeric digits 40
  use strict arg object, member
  if \self~hasUnnamed then return object
  if object~value~fields~hasIndex(member) then return object
  do key over object~value~fields~allIndexes
    if left(key, 11) \= "inunnamed__" then iterate
    inner = object~value~fields[key]; if \inner~value~isA(.CppObject) then iterate
    deeper = self~unnamedOf(inner, member); if deeper~value~fields~hasIndex(member) then return deeper
  end
  return object
::method meets                             /* a requires expression */
  numeric digits 40
  use strict arg node, scope
  own = .CppScope~new(scope)
  do p over node["params"]; own~define(p["name"], self~sampleOf(self~nakedType(self~boundType(p["type"])))); own~vars[p["name"]]~initialized = 1; end
  good = 1
  do check over node["checks"] while good
    select
      when check~hasIndex("type") then do
        bindings = .nil; if self~callDepth > 0 then bindings = self~bindingStack[self~callDepth]
        text = check["type"]; if bindings \= .nil then text = self~substitute(text, bindings); good = self~typeExists(text)
      end
      when check~hasIndex("holds") then good = self~truthOf(self~eval(check["holds"], own, .nil))
      otherwise do
        good = self~compiles(check["expr"], own)
        if good, check~hasIndex("gives") then do
          type = self~typeOf(check["expr"], own, .nil); if type = "" then raise syntax 93.900 additional ("the type of this expression in requires - not supported yet")
          types = .array~of(type); do one over check["givesArgs"]; types~append(self~boundType(one)); end; good = self~holds(check["gives"], types)
        end
      end
    end
  end
  return good
::method multiKey
  numeric digits 40
  use strict arg object, cell
  if left(object~type, 9) = "multimap<" then return cell~value~fields["first"]
  return cell
::method multiAt                           /* the first place whose key is not less (after = 0) or is greater (after = 1) */
  numeric digits 40
  use strict arg object, key, after
  compare = self~orderOf(object, 2 + (left(object~type, 9) = "multimap<")); items = object~value; low = 1; high = items~items + 1
  do while low < high
    middle = (low + high) % 2; have = self~multiKey(object, items[middle])
    if after then left = \self~before(key, have, compare, .nil); else left = self~before(have, key, compare, .nil)
    if left then low = middle + 1; else high = middle
  end
  return low
::method multiInsert                       /* behind its equals */
  numeric digits 40
  use strict arg object, item
  parts = self~typeParts(object~type)
  passing = item~category = 1 | item~braced \= 0 | item~type = "initlist"
  if left(object~type, 9) = "multimap<" then cell = self~elementFrom(item, "pair<"parts[1]","parts[2]">"); else cell = self~elementFrom(item, parts[1])
  if cell == item then cell = self~place(self~named(cell), "auto")
  cell~initialized = 1; at = self~multiAt(object, self~multiKey(object, cell), 1); if at = 1 then object~value~insert(cell, .nil); else object~value~insert(cell, at - 1)
  return at
::method multiMember
  numeric digits 40
  use strict arg object, member, args
  items = object~value; none = .CppValue~new("void", 0); mapped = left(object~type, 9) = "multimap<"
  if args~items = 1, wordpos(member, "find count contains equal_range lower_bound upper_bound") > 0 then do
    key = self~elementFrom(self~named(args[1]), self~typeParts(object~type)[1]); low = self~multiAt(object, key, 0); high = self~multiAt(object, key, 1)
    select
      when member = "count" then return .CppValue~new("size_t", high - low)
      when member = "contains" then return .CppValue~new("bool", high > low)
      when member = "find" then do; if high = low then low = items~items + 1; return self~anchored(object, items, low); end
      when member = "lower_bound" then return self~anchored(object, items, low)
      when member = "upper_bound" then return self~anchored(object, items, high)
      otherwise made = .CppObject~new("pair"); made~fields["first"] = self~anchored(object, items, low); made~fields["second"] = self~anchored(object, items, high); return .CppValue~new("pair", made)
    end
  end
  select
    when wordpos(member, "insert emplace") > 0 then do
      if member = "insert", args~items = 2 then do
        from = self~asIterator(args[1]); upto = self~asIterator(args[2]); if from~type \= ".iterator" | upto~type \= ".iterator" then raise syntax 93.900 additional ("insert like this - not supported yet")
        do item over self~rangeItems(from, upto); self~multiInsert(object, self~named(item)); end; return none
      end
      if member = "insert", args[1]~type = "initlist", \mapped then do; do item over self~itemsOf(args[1]); self~multiInsert(object, item); end; return none; end
      if member = "insert", args~items = 1 then given = args[1]; else given = .CppValue~new("initlist", args)
      if member = "emplace", args~items = 1 then given = args[1]
      return self~anchored(object, items, self~multiInsert(object, given))
    end
    when member = "erase" then do
      if args[1]~type = ".iterator" then do
        self~settle(args[1]~value); from = args[1]~value["key"]; upto = from; if args~items > 1 then do; self~settle(args[2]~value); upto = args[2]~value["key"] - 1; end
        if from > items~items, args~items = 1 then raise syntax 93.900 additional ("erase of end() - UB refused")
      end
      else do; key = self~elementFrom(self~named(args[1]), self~typeParts(object~type)[1]); from = self~multiAt(object, key, 0); upto = self~multiAt(object, key, 1) - 1; end
      many = max(0, upto - from + 1)
      do many
        gone = items[from]; self~endValue(gone); gone~expired = 1; if mapped then gone~value~fields["second"]~expired = 1
        items~delete(from)
      end
      if args[1]~type = ".iterator" then return self~anchored(object, items, from)
      return .CppValue~new("size_t", many)
    end
    when wordpos(member, "begin cbegin") > 0 then return self~anchored(object, items, 1)
    when wordpos(member, "end cend") > 0 then return self~anchored(object, items, items~items + 1)
    when wordpos(member, "rbegin rend crbegin crend") > 0 then return self~mirror(items, .nil, member)
    when member = "size" then return .CppValue~new("size_t", items~items)
    when member = "empty" then return .CppValue~new("bool", items~items = 0)
    when member = "clear" then do; do cell over items; self~endValue(cell); cell~expired = 1; end; object~value = .array~new; return none; end
    when member = "swap" then do; other = self~bound(args[1]); hold = object~value; object~value = other~value; other~value = hold; return none; end
    otherwise raise syntax 93.900 additional (left(object~type, 8) "has no method" member "here - not supported yet")
  end
::method ownTypes                          /* the types inside an instance get names of their own: Node of Tree<int> and Node of Tree<char> are two */
  numeric digits 40
  use strict arg tokens, text
  if \self~instanceTypes~hasIndex(text) then do
    own = .directory~new; self~instanceTypes[text] = own; depth = 0; number = self~instanceTypes~items; round = 0
    do ti = 1 to tokens~items - 2
      t = tokens[ti]
      if t["kind"] = "op" then do; if t["text"] = "{" then depth += 1; if t["text"] = "}" then depth -= 1; iterate; end
      if depth \= 1 | t["kind"] \= "id" then iterate
      if wordpos(t["text"], "struct class enum union using") = 0 | tokens[ti + 1]["kind"] \= "id" then iterate
      if ti > 1 then if tokens[ti - 1]["text"] = "friend" | tokens[ti - 1]["text"] = "enum" | tokens[ti - 1]["text"] = "<" | tokens[ti - 1]["text"] = "," then iterate
      named = tokens[ti + 1]["text"]; next = tokens[ti + 2]["text"]
      if t["text"] = "enum", wordpos(named, "class struct") > 0 then do; named = next; next = "{"; end
      if t["text"] = "using", next \= "=" then iterate
      if wordpos(next, "{ : = final ;") = 0 | wordpos(named, "value_type size_type key_type mapped_type iterator const_iterator reference const_reference pointer difference_type iterator_category") > 0 then iterate
      own[named] = named"__"number; self~parser~typeAliases[text"::"named] = own[named]; self~parser~memberTypes[named] = 1
      if pos("__of__", named) > 0 then do; short = left(named, pos("__of__", named) - 1); self~parser~typeAliases[text"::"short] = own[named]; self~parser~memberTypes[short] = 1; end
    end
  end
  own = self~instanceTypes[text]; if own~items = 0 then return
  do ti = 1 to tokens~items
    t = tokens[ti]; if t["kind"] \= "id" then iterate
    if \own~hasIndex(t["text"]) then iterate
    if ti > 1 then if wordpos(tokens[ti - 1]["text"], ". ->") > 0 then iterate
    if ti > 2 then if tokens[ti - 1]["text"] = "::", tokens[ti - 2]["text"] \= ">" then iterate
    t["text"] = own[t["text"]]
  end
::method convertsInto                      /* by a constructor of the one or an operator of the other */
  numeric digits 40
  use strict arg from, upto
  do m over self~classes[upto]["members"]
    if m["node"] \= "ctor" | m["explicit"] = 1 then iterate
    if m["params"]~items = 0 then iterate
    p = strip(strip(m["params"][1]["type"], "T", "&")); if p == upto then iterate
    if \self~classes~hasIndex(p) then do; if wordpos(p, "int bool char double float float80 long short unsigned size_t string string_view") > 0 | right(p, 1) = "*" then iterate; return 1; end
    if self~classIsA(from, p) then return 1
  end
  do current over self~lineage(from); if self~classes~hasIndex(current) then do m over self~classes[current]["members"]; if m["node"] = "method", left(m["name"], 9) = "operator " then return 1; end; end
  return 0
::method deepCopy                          /* a copy whose elements are copies too, each made as its class says */
  numeric digits 40
  use strict arg value
  held = value~value
  if held~isA(.CppObject), value~type = "pair", \self~classes~hasIndex("pair") then do
    if \(self~hasParts(held~fields["first"]) | self~hasParts(held~fields["second"])) then return value~copy
    made = value~copy
    do half over .array~of("first", "second")
      if self~hasParts(held~fields[half]) then made~value~fields[half] = self~place(self~named(held~fields[half]), "auto")
    end
    return made
  end
  if held~isA(.Array), pos("*", right(value~type, 1)) = 0, left(value~type, 5) \= "span<" then do
    if held~items = 0 then return value~copy
    deep = 0; if left(value~type, 6) = "tuple<" then do cell over held; deep = deep | self~hasParts(cell); end; else deep = self~hasParts(held[1])
    if \deep then return value~copy
    items = .array~new
    do item over held; items~append(self~place(self~named(item), "auto")); end
    made = .CppValue~new(value~type, .array~new); made~value = items; made~initialized = value~initialized; made~tainted = value~tainted
    return made
  end
  if held~isA(.Directory), self~isOrdered(value) | held~isA(.CppHashTable) then do
    deep = 0
    do k over held
      item = held[k]; if held~isA(.CppHashTable) then item = held~take(k)
      deep = self~hasParts(item); leave
    end
    made = value~copy
    if \deep then return made
    do k over held
      if held~isA(.CppHashTable) then made~value~hold(self~place(self~named(held~take(k)), "auto"), k)
      else made~value[k] = self~place(self~named(held[k]), "auto")
    end
    return made
  end
  return value~copy
::method hasParts                          /* is it more than a number, a text or a pointer? */
  numeric digits 40
  use strict arg cell
  if cell~isA(.CppView) then return 0
  if \cell~isA(.CppValue) then return 0
  if self~isSmart(cell~type) then return 1
  if right(cell~type, 1) = "*" then return 0
  return cell~value~isA(.CppObject) | cell~value~isA(.Array) | cell~value~isA(.CppValue) | cell~value~isA(.Directory)
::method baseLike                          /* the base of this class that is made from that template */
  numeric digits 40
  use strict arg plain, type
  if \self~classes~hasIndex(type) then return ""
  decl = self~classes[type]; if decl["baseTypes"] = .nil then return ""
  own = .nil; if pos("<", type) > 0 then own = self~classBindings(type)
  do base over decl["baseTypes"]
    if left(base, 5) = "std::" then base = substr(base, 6)
    if own \= .nil then base = self~settled(self~substitute(base, own))
    if left(base, pos("<", base"<") - 1) = plain, pos("<", base) > 0 then return base
    above = self~baseLike(plain, base); if above \= "" then return above
  end
  return ""
::method quotedText                        /* std::quoted(s, delim, escape), to be written */
  numeric digits 40
  use strict arg args
  delim = '"'; escape = "\"; if args~items > 1 then delim = d2c(args[2]~value); if args~items > 2 then escape = d2c(args[3]~value)
  text = args[1]~toString; out = delim
  do ci = 1 to length(text); ch = substr(text, ci, 1); if ch == delim | ch == escape then out ||= escape; out ||= ch; end
  return .CppValue~new("string", out || delim)
::method readQuoted                        /* in >> std::quoted(s) */
  numeric digits 40
  use strict arg cell, node, scope, thisObject
  if cell~failed then return cell
  delim = '"'; escape = "\"; given = node["args"]
  if given~items > 1 then delim = d2c(self~eval(given[2], scope, thisObject)~value); if given~items > 2 then escape = d2c(self~eval(given[3], scope, thisObject)~value)
  st = self~streamOf(cell); text = self~sourceOf(cell); at = 0
  if st~readAt <= length(text) then at = verify(text, "20090a0b0c0d"x, "N", st~readAt)
  if at = 0 then return self~readInto(cell, given[1], scope, thisObject)
  if substr(text, at, 1) \== delim then return self~readInto(cell, given[1], scope, thisObject)
  ref = self~lvalue(given[1], scope, thisObject); existing = ref["holder"][ref["key"]]; out = ""; at += 1
  do forever
    if at > length(text) then do; st~ended = 1; self~streamFails(cell); leave; end
    ch = substr(text, at, 1); at += 1
    if ch == delim then leave
    if ch == escape then do; if at > length(text) then iterate; ch = substr(text, at, 1); at += 1; end
    out ||= ch
  end
  existing~value = out; existing~initialized = 1; st~readAt = at
  return cell
::method withArguments                     /* std::vector v{1, 2}: which vector is it? */
  numeric digits 40
  use strict arg stmt, scope, thisObject
  made = .CppDir~of; do key over stmt; made[key] = stmt[key]; end
  kind = stmt["type"]; nodes = stmt["ctorArgs"]; listed = 0
  if nodes = .nil then do
    if stmt["init"] = .nil then raise syntax 93.900 additional ("a" kind "without its arguments - does not compile")
    if stmt["init"]["node"] = "initlist" then do; nodes = stmt["init"]["items"]; listed = 1; end
    else do; made["type"] = "auto"; return made; end
  end
  cells = self~evalArgs(nodes, scope, thisObject)
  if cells~items = 0 then raise syntax 93.900 additional ("a" kind "without its arguments - does not compile")
  first = cells[1]; own = self~typeNameOf(first)
  held = .array~new; do cell over cells; held~append(.CppDir~of("node", "cell", "cell", cell)); end
  if listed then made["init"] = .CppDir~of("node", "initlist", "items", held); else made["ctorArgs"] = held
  if cells~items = 1, left(own, length(kind) + 1) = kind"<" then do; made["type"] = own; if listed then do; made["init"] = held[1]; end; return made; end    /* a copy */
  select
    when kind = "tuple" then made["type"] = self~tupleType(cells)
    when kind = "pair" then made["type"] = "pair<" || own || "," || self~typeNameOf(cells[2]) || ">"
    when kind = "optional" then do; made["type"] = "optional<" || own || ">"; made["init"] = held[1]; made["ctorArgs"] = .nil; end
    when kind = "array" then made["type"] = "array<" || own || "," || cells~items || ">"
    when kind = "priority_queue" then do
      at = .nil; if first~type = ".iterator" then at = first~value["holder"][first~value["key"]]; else if cells~items = 2, cells[2]~value~isA(.Array) then at = cells[2]~value[1]
      if at = .nil then raise syntax 93.900 additional ("a" kind "from these arguments, its own left out - not supported yet")
      named = self~typeNameOf(at); made["type"] = kind"<"named",vector<"named">"
      compare = cells[cells~items]; if first~type \= ".iterator" then compare = first
      if compare~type = "lambda" | self~isOrder(compare, self~typeNameOf(compare)) | compare~type = "comparator" then made["type"] ||= "," || self~typeNameOf(compare)
      made["type"] ||= ">"
    end
    when first~type = ".iterator" then do
      if listed then raise syntax 93.900 additional ("a" kind "of iterators, its arguments left out - not supported yet")
      at = first~value["holder"][first~value["key"]]; if at = .nil then raise syntax 93.900 additional ("a" kind "from an empty range, its arguments left out - not supported yet")
      made["type"] = kind"<" || self~typeNameOf(at) || ">"
    end
    when listed then made["type"] = kind"<" || own || ">"
    when cells~items = 2, wordpos(kind, "vector deque list") > 0 then made["type"] = kind"<" || self~typeNameOf(cells[2]) || ">"
    otherwise raise syntax 93.900 additional ("a" kind "from these arguments, its own left out - not supported yet")
  end
  if pos("initlist", made["type"]) > 0 then raise syntax 93.900 additional ("a" kind "of lists, its arguments left out - not supported yet")
  return made
::method customOrder                       /* a set or a map whose own comparison says which keys are the same */
  numeric digits 40
  use strict arg object
  if object~rule \= .nil then return 1
  type = object~type
  if self~orderKinds~hasIndex(type) then return self~orderKinds[type]
  at = 0; if left(type, 4) = "set<" then at = 2; if left(type, 4) = "map<" then at = 3
  own = 0
  if at > 0 then do; parts = self~typeParts(type); if parts~items >= at then own = \(left(parts[at], 7) = "greater" | left(parts[at], 4) = "less"); end
  self~orderKinds[type] = own
  return own
::method orderedFrom                       /* set<T,C> s(cmp), (first, last, cmp); priority_queue<..> q(cmp, v) and q(first, last): or .nil */
  numeric digits 40
  use strict arg type, args
  head = left(type, pos("<", type) - 1); queue = head = "priority_queue"
  at = 2; if head = "map" | head = "multimap" | queue then at = 3
  parts = self~typeParts(type); items = args~section(1); rule = .nil
  if items~items > 0, parts~items >= at then do
    first = items[1]; last = items[items~items]
    if queue, self~isOrder(first, parts[at]) then do; rule = first; items~delete(1); end
    else if self~isOrder(last, parts[at]) then do; rule = last; items~delete(items~items); end
  end
  if rule = .nil, \queue then return .nil
  if rule = .nil, items~items = 1 then if left(items[1]~type, 15) = "priority_queue<" then return .nil
  made = self~defaultValue(type)
  if rule \= .nil, left(parts[at], 7) \= "lambda#" then made~rule = self~place(self~named(rule), "auto")
  if items~items = 0 then return made
  if items~items >= 2, items[1]~type = ".iterator" | right(items[1]~type, 1) = "*" then values = self~rangeItems(self~asIterator(items[1]), self~asIterator(items[2]))
  else if items~items = 1, items[1]~value~isA(.Array) then values = items[1]~value
  else raise syntax 93.900 additional ("a" head "made like this - not supported yet")
  do item over values
    item = self~named(item)
    select
      when queue then made~value~append(self~elementFrom(item, parts[1]))
      when head = "map" then self~mapInsert(made, item)
      when head = "set" then do; key = self~keyText(made, item); if \made~value~hasIndex(key) then made~value[key] = self~elementFrom(item, parts[1]); end
      otherwise self~multiInsert(made, item)
    end
  end
  return made
::method isOrder                           /* is this the comparison that the type names? */
  numeric digits 40
  use strict arg cell, part
  if left(part, 7) = "lambda#" | part = "lambda" then return cell~type = "lambda"
  if left(part, 9) = "function<" | left(part, 11) = "functionptr" then return left(cell~type, 9) = "function<" | cell~type = "functionptr" | cell~type = "lambda"
  if cell~type = "comparator" then return left(part, 7) = "greater" | left(part, 4) = "less"
  return cell~value~isA(.CppObject) & cell~type \= "pair" & self~classes~hasIndex(part) & cell~value~className == part
::method hasFunction
  numeric digits 40
  use strict arg name
  do key over self~functions; parse var key known "/" .; if known == name then return 1; end
  return 0
::method endPassing                        /* a temporary pair goes: only what the program can see of it */
  numeric digits 40
  use strict arg pairCell
  do half over .array~of("second", "first"); cell = pairCell~value~fields[half]; if self~hasParts(cell) then self~endValue(cell); end
::method passed                            /* an argument that is passed on: a fresh object is moved, all else is copied */
  numeric digits 40
  use strict arg cell
  if cell~category = 1, cell~value~isA(.CppObject), cell~type \= "pair" then return self~movedView(self~named(cell))
  return cell
::method callParts                         /* R(A,B): R, A and B */
  numeric digits 40
  use strict arg text
  depth = 0; parts = .array~new; part = ""; open = 0
  do ci = 1 to length(text)
    ch = substr(text, ci, 1)
    if ch = "(", depth = 0, \open then do; parts~append(part); part = ""; open = 1; iterate; end
    if ch = ")", depth = 0 then leave
    if pos(ch, "<(") > 0 then depth += 1
    if pos(ch, ">)") > 0 then depth -= 1
    if ch = ",", depth = 0 then do; parts~append(part); part = ""; iterate; end
    part ||= ch
  end
  parts~append(part)
  return parts

::method builtWith                         /* T(a, b, ..) of any type, as emplace makes it */
  numeric digits 40
  use strict arg type, args
  if self~classes~hasIndex(type), args~items = 0 then return self~valueInit(type)
  if self~classes~hasIndex(type) then return self~construct(type, args)
  if type = "thread" then return self~threadFrom(args)
  if args~items = 0 then do; made = self~defaultValue(type); made~initialized = 1; return made; end
  head = left(type, pos("<", type"<") - 1)
  if head = "pair" | head = "tuple", args~items > 1 then do
    if pos("&", type) > 0 then return self~elementFrom(.CppValue~new("initlist", args), type)
    given = .array~new; do arg over args; given~append(self~passed(arg)); end
    return self~elementFrom(.CppValue~new("initlist", given), type)
  end
  if type = "string" & args~items > 1 then do; if args[1]~type = ".iterator" then return self~textOf(args[1], args[2]); return self~textFrom(args); end
  if head = "vector", self~isNumber(args[1]) | args[1]~type = ".iterator" then return self~buildVector(type, args)
  if wordpos(type, "stringstream ostringstream istringstream") > 0 then do
    if args~items > 1 then raise syntax 93.900 additional ("a stream with an open mode - not supported yet")
    if left(args[1]~type, 7) = "stringst" | args[1]~type = "stringstream" then return self~place(args[1], "auto")
    made = .CppValue~new("stringstream", args[1]~toString); self~streamOf(made)~begun = args[1]~toString \== ""
    return made
  end
  if head = "bitset" then return self~bitsetFrom(type, args[1])
  if args~items = 1, \self~isNumber(args[1]) | wordpos(head, "deque list") = 0 then return self~store(args[1], type)
  if pos("<", type) = 0 then raise syntax 93.900 additional ("a" type "from" args~items "values - does not compile")
  held = .array~new; do arg over args; held~append(.CppDir~of("node", "cell", "cell", arg)); end
  inner = .CppScope~new(self~globals)
  self~execStatement(.CppDir~of("node", "decl", "type", type, "name", "made here", "init", .nil, "ctorArgs", held, "static", 0, "const", 0, "pointsConst", 0), inner, .nil)
  return inner~vars["made here"]
::method wholeName                         /* M<2> is M<2,double> when the template says so */
  numeric digits 40
  use strict arg type
  tail = ""; do while pos(right(type, 1), "*&") > 0; tail = right(type, 1) || tail; type = left(type, length(type) - 1); end
  if right(type, 1) \= ">" then return type || tail
  if \self~parser~specials~hasIndex(left(type, pos("<", type) - 1)) then return type || tail
  if \self~classes~hasIndex(type) then return type || tail
  name = self~classes[type]["name"]
  if left(name, pos("<", type)) = left(type, pos("<", type)) then return name || tail
  return type || tail
::method listFits                          /* could this { .. } be a T? -1 no, 0 not known, 1 yes */
  numeric digits 40
  use strict arg cell, type
  head = left(type, pos("<", type"<") - 1); listed = cell~type = "initlist" | (cell~braced = 1)
  if \listed then do
    if wordpos(head, "vector deque list set map multimap multiset unordered_map unordered_set pair tuple array") > 0 then return -1 + (left(cell~type, length(head)) = head) * 2
    number = self~numberOf(type)~type \= "void"
    if number then return -1 + 2 * self~isNumber(cell)
    if type = "string" then return -1 + 2 * (cell~type = "string" | cell~type = "char*" | cell~type = "char[]")
    return 0
  end
  if self~numberOf(type)~type \= "void" then return -1
  if type = "string" then return -1
  if head = "pair" then do; if cell~type = "initlist" then return -1; parts = self~typeParts(type); return min(self~listFits(cell~value~fields["first"], parts[1]), self~listFits(cell~value~fields["second"], parts[2])); end
  if wordpos(head, "vector deque list set multiset unordered_set initializer_list") > 0 then part = self~typeParts(type)[1]
  else if wordpos(head, "map multimap unordered_map") > 0 then do; parts = self~typeParts(type); part = "pair<"parts[1]","parts[2]">"; end
  else return 0
  least = 1; do item over self~itemsOf(cell); least = min(least, self~listFits(item, part)); end
  return least
::method checkGuide                        /* Seq(vector<T>) -> Seq<T>; says no more than the constructor Seq(vector<T>): any other is refused */
  numeric digits 40
  use strict arg guide
  name = guide["name"]; own = .nil
  if self~classes~hasIndex(name) then own = self~classes[name]
  target = guide["target"]; if left(target, 5) = "std::" then target = substr(target, 6)
  if own \= .nil, own["templateParams"]~isA(.Array), left(target, length(name) + 1) = name"<" then do
    parts = self~typeParts(target); params = own["templateParams"]; to_ = .directory~new
    if parts~items = params~items then do
      do pi = 1 to params~items; to_[parts[pi]] = params[pi]; end
      do m over own["members"]
        if m["node"] \= "ctor" then iterate
        if m["params"]~items \= guide["params"]~items then iterate
        alike = 1
        do pi = 1 to m["params"]~items while alike
          a = strip(strip(m["params"][pi]["type"], "T", "&"))~changeStr("std::", ""); b = strip(strip(self~substitute(guide["params"][pi]["type"], to_), "T", "&"))~changeStr("std::", "")
          alike = a == b
        end
        if alike then return
      end
    end
  end
  raise syntax 93.900 additional ("the deduction guide of" name "- not supported yet")
::method traitTypes                        /* iterator_traits<It>::value_type, iter_value_t<It>, It::value_type, vector<int>::iterator */
  numeric digits 40
  use strict arg type
  do name over .array~of("iter_value_t<", "iter_difference_t<", "iter_reference_t<")
    do while pos(name, type) > 0
      at = pos(name, type); stop = self~closing(type, at + length(name) - 1); if stop = 0 then leave
      type = left(type, at - 1) || "iterator_traits<" || substr(type, at + length(name), stop - at - length(name)) || ">::" || word("value_type difference_type reference", wordpos(name, "iter_value_t< iter_difference_t< iter_reference_t<")) || substr(type, stop + 1)
    end
  end
  type = changestr("std::iterator_traits<", type, "iterator_traits<"); from = 1
  do forever
    at = pos("::", type, from); if at = 0 then return type
    stop = verify(type, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789", "N", at + 2); if stop = 0 then stop = length(type) + 1
    member = substr(type, at + 2, stop - at - 2); from = at + 2
    if wordpos(member, "value_type difference_type reference pointer iterator const_iterator iterator_category") = 0 then iterate
    begin = at; depth = 0                                                      /* where the holder begins */
    do bi = at - 1 to 1 by -1
      ch = substr(type, bi, 1)
      if ch = ">" then depth += 1
      if ch = "<" then do; if depth = 0 then leave; depth -= 1; end
      if depth = 0, pos(ch, ",(&* ") > 0 then leave
      begin = bi
    end
    holder = substr(type, begin, at - begin); head = left(holder, pos("<", holder"<") - 1); if left(head, 5) = "std::" then head = substr(head, 6)
    if head = "iterator_traits" then do
      of = substr(holder, pos("<", holder) + 1); of = left(of, length(of) - 1)
      if right(of, 1) = "*" then elem = left(of, length(of) - 1)
      else if left(of, 10) = ".iterator<" then elem = self~typeParts(of)[1]
      else if of = ".iterator" then raise syntax 93.900 additional ("what this iterator points to is not known here - not supported yet")
      else if self~classes~hasIndex(of) then elem = ""
      else iterate
    end
    else if head = ".iterator" then do
      if pos("<", holder) = 0 then raise syntax 93.900 additional ("what this iterator points to is not known here - not supported yet")
      elem = self~typeParts(holder)[1]; of = holder
    end
    else if wordpos(member, "iterator const_iterator") > 0, wordpos(head, "vector deque list set multiset unordered_set map multimap unordered_map array string string_view") > 0 then do
      select
        when head = "string" | head = "string_view" then elem = "char"
        when pos("map", head) > 0 then do; parts = self~typeParts(holder); elem = "pair<"parts[1]","parts[2]">"; end
        otherwise elem = self~typeParts(holder)[1]
      end
      type = left(type, begin - 1) || ".iterator<" || elem || self~iteratorKind(holder) || ">" || substr(type, stop); from = 1; iterate
    end
    else iterate
    select
      when elem = "" then do
        made = self~memberType(of"::"member); if made = of"::"member then raise syntax 93.900 additional (made "- not supported yet")
      end
      when member = "value_type" then made = elem
      when member = "difference_type" then made = "long"
      when member = "reference" then made = elem"&"
      when member = "pointer" then made = elem"*"
      otherwise raise syntax 93.900 additional ("the" member "of an iterator - not supported yet")
    end
    type = left(type, begin - 1) || made || substr(type, stop); from = begin + length(made)
  end
::method closing                           /* where the < here is closed */
  numeric digits 40
  use strict arg text, from
  depth = 0
  do ci = from to length(text)
    ch = substr(text, ci, 1); if ch = "<" then depth += 1
    if ch = ">" then do; depth -= 1; if depth = 0 then return ci; end
  end
  return 0
::method stringOf                          /* std::string{..}: its characters, or what a constructor takes */
  numeric digits 40
  use strict arg items
  if items~items = 0 then return self~defaultValue("string")
  text = ""; chars = 1
  do cell over items
    if \self~isNumber(cell) then do; chars = 0; leave; end
    if cell~type \= "char", cell~value < -128 | cell~value > 127 then raise syntax 93.900 additional ("a narrowing" cell~type "in the braces of a string - does not compile")
    text ||= d2c((cell~value + 256) // 256)
  end
  if chars then return .CppValue~new("string", text)
  return self~builtWith("string", items)
::method counted                           /* vector<string>{2, "a"}: a number is no string, so it is how many */
  numeric digits 40
  use strict arg type, items
  if wordpos(left(type, pos("<", type"<") - 1), "vector deque list") = 0 | items~items = 0 | items~items > 2 then return 0
  part = self~typeParts(type)[1]
  if \(self~isNumber(items[1]) & items[1]~type \= "char") then return 0
  if part = "string" then return 1
  return wordpos(left(part, pos("<", part"<") - 1), "vector deque list map set pair optional") > 0 & left(part, 9) \= "optional<"
/* ---- v36.0, Claude (Opus 5.6): lists in braces and assignment of containers, with every copy and every end that C++ has ---- */
::method watched                           /* can the program see how a T is copied and ended? */
  numeric digits 40
  use strict arg type
  if left(type, 5) = "std::" then type = substr(type, 6)
  if self~watchedTypes~hasIndex(type) then return self~watchedTypes[type]
  self~watchedTypes[type] = 0; seen = 0
  if left(type, 11) = "shared_ptr<" | left(type, 9) = "weak_ptr<" then seen = 1
  else if right(type, 1) = "*" | right(type, 1) = "&" then nop
  else if self~classes~hasIndex(type) then do current over self~lineage(type) while \seen
    if \self~classes~hasIndex(current) then iterate
    plain = left(current, pos("<", current"<") - 1)
    do m over self~classes[current]["members"] while \seen
      select
        when m["node"] = "dtor" then seen = 1
        when m["node"] = "method" then seen = m["name"] = "operator="
        when m["node"] = "ctor" then if m["params"]~items > 0 then do; first = strip(strip(m["params"][1]["type"], "T", "&")); seen = left(first, pos("<", first"<") - 1) = plain & m["defaulted"] \= 1; end
        when m["node"] = "field" then if m["static"] \= 1 then do; inner = m["type"]; do while right(inner, 1) = "]"; inner = left(inner, lastpos("[", inner) - 1); end; seen = self~watched(self~boundType(inner)); end
        otherwise nop
      end
    end
  end
  else if pos("<", type) > 0, left(type, 9) \= "function<" then do part over self~typeParts(type) while \seen; if \datatype(part, "W") then seen = self~watched(part); end
  self~watchedTypes[type] = seen
  return seen
::method listed                            /* the elements of the initializer_list<T> that { .. } makes; they end with the full expression */
  numeric digits 40
  use strict arg items, part
  out = .array~new; seen = self~watched(part)
  do item over items; out~append(self~listedOne(item, part, seen)); end
  return out
::method listedOne
  numeric digits 40
  use strict arg item, part, seen
  if \seen then return self~elementFrom(item, part)
  if item~category = 1, item~temporary = 1, item~value~isA(.CppObject), item~type \= "pair" then if item~value~className = part then do; item~category = 0; return item; end
  if item~category = 2 then made = self~place(item, part); else made = self~elementFrom(item, part)
  return self~named(self~fresh(made))
::method listCell                          /* the initializer_list itself */
  numeric digits 40
  use strict arg given, part
  if given~type = "initlist", given~braced = 2 then return given
  made = .CppValue~new("initlist", self~listed(self~itemsOf(given), part)); made~braced = 2
  return made
::method filled                            /* new elements from { .. } or from an initializer_list: each is copied out of the list */
  numeric digits 40
  use strict arg given, part
  if \self~watched(part), given~braced \= 2 then do; out = .array~new; do item over self~itemsOf(given); out~append(self~elementFrom(item, part)); end; return out; end
  out = .array~new; do cell over self~listCell(given, part)~value; out~append(self~place(self~named(cell), part)); end
  return out
::method refill                            /* existing = these, as libstdc++ does it: assign what is there, then build or end the rest */
  numeric digits 40
  use strict arg existing, sources, part
  have = existing~value; many = sources~items; deep = self~watched(part) | (have~items > 0 & self~hasParts(have[1]))
  room = max(existing~capacity, have~items)
  if left(existing~type, 7) = "vector<", many > room then do
    new = .array~new; do cell over sources; new~append(self~place(self~named(cell), part)); end
    old = existing~value; existing~value = new; existing~capacity = many
    do gone over old; if deep then self~endValue(gone); gone~expired = 1; end
    return
  end
  existing~capacity = room; same = min(have~items, many)
  do i = 1 to same
    if deep then self~assignCell(have[i], self~named(sources[i]), part, 0)
    else do; made = sources[i]; if made~type \= part then made = self~convert(made, part); have[i]~value = made~value; have[i]~initialized = sources[i]~initialized; have[i]~tainted = sources[i]~tainted; end
  end
  do i = same + 1 to have~items; gone = have[same + 1]; have~delete(same + 1); if deep then self~endValue(gone); gone~expired = 1; end
  do i = same + 1 to many; have~append(self~place(self~named(sources[i]), part)); end
::method takeOver                          /* existing = std::move(given) of a container: its elements come along, the old ones end */
  numeric digits 40
  use strict arg existing, given
  old = .CppValue~new(existing~type, existing~value); old~keyCells = existing~keyCells
  made = self~place(given, "auto")
  existing~value = made~value; existing~capacity = max(made~capacity, given~capacity); existing~keyCells = made~keyCells; existing~inOrder = .nil; existing~rule = made~rule
  if old~value~isA(.Array) then do; if old~value~items > 0 then if self~hasParts(old~value[1]) then do cell over old~value; self~endValue(cell); end; do cell over old~value; if cell~isA(.CppValue) then cell~expired = 1; end; end
  else self~endValue(old)
::method assignBox                         /* optional and variant: what is inside is assigned, built or ended */
  numeric digits 40
  use strict arg existing, given
  type = existing~type; moving = given~category > 0
  if left(type, 9) = "optional<" then do
    part = self~typeParts(type)[1]; inner = given
    if left(given~type, 9) = "optional<" then inner = given~value
    else if given~type = "initlist", given~value~items = 0 then inner = .nil
    if inner = .nil then do; if existing~value \= .nil then self~endValue(existing~value); existing~value = .nil; return; end
    if left(given~type, 9) = "optional<" then do; inner = self~named(inner); if moving then inner = self~movedView(inner); end
    if inner~value~isA(.CppObject) \= self~classes~hasIndex(part) | inner~type = "initlist" | (inner~type = "pair" & left(part, 5) \= "pair<") then inner = self~elementFrom(inner, part)
    if existing~value \= .nil then do
      if existing~value~value~isA(.CppObject), inner~value~isA(.CppObject), inner~type \= "pair" then self~assignCell(existing~value, self~named(inner), part, moving)
      else do; old = existing~value; existing~value = self~store(inner, part); self~endValue(old); end
    end
    else existing~value = self~store(inner, part)
    return
  end
  if left(given~type, 8) = "variant<" then do; inner = self~named(given~value); if moving then inner = self~movedView(inner); end
  else do
    inner = .nil; do part over self~typeParts(type); if self~isOfType(given, part) then do; inner = given; leave; end; end
    if inner = .nil then do; inner = self~convert(given, type)~value; inner~category = 1; moving = 1; end
  end
  part = inner~type; if inner~value~isA(.CppObject), part \= "pair" then part = inner~value~className
  old = existing~value; same = 0
  if old~value~isA(.CppObject), inner~value~isA(.CppObject), old~type \= "pair" then same = old~value~className = part
  if same then self~assignCell(old, self~named(inner), part, moving)
  else do
    if \moving, inner~value~isA(.CppObject), self~watched(part), self~movesQuietly(part) then do           /* a copy that may throw is made first, then moved in */
      held = self~fresh(self~place(inner, "auto")); inner = self~movedView(self~named(held))
      self~endValue(old); existing~value = self~place(inner, "auto"); return
    end
    if inner == given | moving then do; if inner~category = 1 then new = self~store(inner, "auto"); else new = .nil; end; else new = .nil
    self~endValue(old); if new = .nil then new = self~place(inner, "auto"); existing~value = new
  end
::method movesQuietly                      /* its move constructor is noexcept */
  numeric digits 40
  use strict arg type
  if \self~classes~hasIndex(type) then return 1
  plain = left(type, pos("<", type"<") - 1)
  do m over self~classes[type]["members"]
    if m["node"] \= "ctor" then iterate
    if m["params"]~items \= 1 then iterate
    first = m["params"][1]["type"]; if right(first, 2) \= "&&" then iterate
    bare = strip(strip(first, "T", "&")); if left(bare, pos("<", bare"<") - 1) = plain then return m["noexcept"] = 1 | m["defaulted"] = 1
  end
  return 0
::method assignWhole                       /* a container, an optional or a variant = given; 0 when it is none of them */
  numeric digits 40
  use strict arg existing, given
  if existing~isA(.CppView) then do; existing~follow(self~convert(given, "string_view")); existing~initialized = 1; return 1; end
  type = existing~type; if left(type, 5) = "std::" then type = substr(type, 6)
  head = left(type, pos("<", type"<") - 1); if head = "" then return 0
  if head = "optional" | head = "variant" then do; self~assignBox(existing, given); existing~initialized = 1; return 1; end
  own = left(given~type, length(head) + 1) = head"<"
  if wordpos(head, "vector deque list") > 0, existing~value~isA(.Array) then do
    part = self~typeParts(type)[1]
    if own, given~value == existing~value then return 1
    if own, given~category > 0 then self~takeOver(existing, given)
    else if own then self~refill(existing, given~value~section(1), part)
    else if given~type = "initlist" | given~type = "pair" then self~refill(existing, self~listCell(given, part)~value, part)
    else return 0
    existing~initialized = 1
    return 1
  end
  if head = "array", \own, given~type = "initlist" | given~braced = 1 then do; given = self~elementFrom(given, type); given~category = 1; own = 1; end
  if head = "array", own, existing~value~isA(.Array) then do
    part = self~typeParts(type)[1]; if \self~hasParts(existing~value[1]) then return 0
    if given~value \== existing~value then do i = 1 to existing~value~items; self~assignCell(existing~value[i], self~named(given~value[i]), part, given~category > 0); end
    return 1
  end
  if wordpos(head, "map set multimap multiset unordered_map unordered_set") > 0 then do
    if own, given~value == existing~value then return 1
    if given~type = "initlist" | given~type = "pair" then do; made = self~elementFrom(given, type); made~category = 1; self~takeOver(existing, made); end
    else if \own then return 0
    else if given~category > 0 then self~takeOver(existing, given)
    else do; made = self~place(given, "auto"); made~category = 1; self~takeOver(existing, made); end
    existing~initialized = 1
    return 1
  end
  return 0
::method wholeCopy                         /* what auto e = value makes, arrays too */
  numeric digits 40
  use strict arg value
  if right(value~type, 2) = "[]", value~value~isA(.Array) then do
    items = .array~new; do item over value~value; items~append(self~place(self~named(item), "auto")); end
    made = .CppValue~new(value~type, .array~new); made~value = items
    return made
  end
  return self~place(value, "auto")
::method bitsetWork                        /* an operator between two bitsets, or a shift of one */
  numeric digits 1300
  use strict arg op, left, right
  size = self~typeParts(left~type)[1]; whole = 2 ** size; a = left~value; b = right~value
  if op = "<<" | op = ">>" then do
    if \self~isNumber(right) then raise syntax 93.900 additional (op "of a bitset and a" right~type "- does not compile")
    if b >= size then a = 0; else if op = "<<" then a = a * 2 ** b // whole; else a = a % 2 ** b
    return .CppValue~new(left~type, a)
  end
  if right~type \= left~type then raise syntax 93.900 additional (op "of" left~type "and" right~type "- does not compile")
  if op = "==" then return .CppValue~new("bool", a = b)
  if op = "!=" then return .CppValue~new("bool", a \= b)
  if wordpos(op, "& | ^") = 0 then raise syntax 93.900 additional (op "of two bitsets - does not compile")
  bytes = (size + 7) % 8; x = d2c(a, bytes); y = d2c(b, bytes)
  select; when op = "&" then z = bitand(x, y); when op = "|" then z = bitor(x, y); otherwise z = bitxor(x, y); end
  return .CppValue~new(left~type, c2d(z))
::method iteratorKind                      /* what an iterator of this container cannot do */
  numeric digits 40
  use strict arg type
  head = left(type, pos("<", type"<") - 1)
  if left(head, 9) = "unordered" then return ",forward"
  if wordpos(head, "list set map multiset multimap") > 0 then return ",list"
  return ""
::method realHead                          /* P<int>::name where P is a parameter that stands for a template */
  numeric digits 40
  use strict arg name
  if self~callDepth = 0 then return name
  bindings = self~bindingStack[self~callDepth]; if bindings = .nil then return name
  parse var name head "::" .
  if \bindings~hasIndex(head) then return name
  if \self~isSpecial(bindings[head]) then return name
  return bindings[head] || substr(name, length(head) + 1)
::method classPath                         /* bank::Ledger::count: classes are known by their own name */
  numeric digits 40
  use strict arg name
  cut = lastpos("::", name); if cut < 2 then return name
  before = lastpos("::", name, cut - 1); if before < 1 then return name
  holder = substr(name, before + 2, cut - before - 2)
  if self~classes~hasIndex(holder) | self~enumTypes~hasIndex(holder) then return substr(name, before + 2)
  return name
::method algorithmSource                   /* algorithms written in C++ itself, read when they are first called */
  numeric digits 40
  t = .directory~new
  t["erase_if/2:sequence"] = "template <class C, class P> size_t erase_if(C& c, P p) { auto was = c.size(); c.erase(std::remove_if(c.begin(), c.end(), p), c.end()); return was - c.size(); }"
  t["erase_if/2:list"] = "template <class C, class P> size_t erase_if(C& c, P p) { auto was = c.size(); c.remove_if(p); return was - c.size(); }"
  t["erase_if/2:set"] = "template <class C, class P> size_t erase_if(C& c, P p) { auto was = c.size(); for (auto i = c.begin(); i != c.end();) { if (p(*i)) i = c.erase(i); else ++i; } return was - c.size(); }"
  t["erase/2:sequence"] = "template <class C, class T> size_t erase(C& c, const T& x) { auto was = c.size(); c.erase(std::remove(c.begin(), c.end(), x), c.end()); return was - c.size(); }"
  t["erase/2:list"] = "template <class C, class T> size_t erase(C& c, const T& x) { auto was = c.size(); c.remove(x); return was - c.size(); }"
  t["inclusive_scan/3"] = "template <class I, class O> O inclusive_scan(I b, I e, O o) { if (b == e) return o; auto sum = *b; *o = sum; ++o; ++b; for (; b != e; ++b) { sum = sum + *b; *o = sum; ++o; } return o; }"
  t["inclusive_scan/4"] = "template <class I, class O, class F> O inclusive_scan(I b, I e, O o, F f) { if (b == e) return o; auto sum = *b; *o = sum; ++o; ++b; for (; b != e; ++b) { sum = f(sum, *b); *o = sum; ++o; } return o; }"
  t["inclusive_scan/5"] = "template <class I, class O, class F, class T> O inclusive_scan(I b, I e, O o, F f, T sum) { for (; b != e; ++b) { sum = f(sum, *b); *o = sum; ++o; } return o; }"
  t["exclusive_scan/4"] = "template <class I, class O, class T> O exclusive_scan(I b, I e, O o, T sum) { for (; b != e; ++b) { auto v = sum; sum = sum + *b; *o = v; ++o; } return o; }"
  t["exclusive_scan/5"] = "template <class I, class O, class T, class F> O exclusive_scan(I b, I e, O o, T sum, F f) { for (; b != e; ++b) { auto v = sum; sum = f(sum, *b); *o = v; ++o; } return o; }"
  t["transform_inclusive_scan/5"] = "template <class I, class O, class F, class U> O transform_inclusive_scan(I b, I e, O o, F f, U u) { if (b == e) return o; auto sum = u(*b); *o = sum; ++o; ++b; for (; b != e; ++b) { sum = f(sum, u(*b)); *o = sum; ++o; } return o; }"
  t["transform_inclusive_scan/6"] = "template <class I, class O, class F, class U, class T> O transform_inclusive_scan(I b, I e, O o, F f, U u, T sum) { for (; b != e; ++b) { sum = f(sum, u(*b)); *o = sum; ++o; } return o; }"
  t["transform_exclusive_scan/6"] = "template <class I, class O, class T, class F, class U> O transform_exclusive_scan(I b, I e, O o, T sum, F f, U u) { for (; b != e; ++b) { auto v = sum; sum = f(sum, u(*b)); *o = v; ++o; } return o; }"
  t["search_n/4"] = "template <class I, class T> I search_n(I b, I e, long n, const T& x) { if (n <= 0) return b; for (; b != e; ++b) { if (!(*b == x)) continue; I from = b; long have = 0; while (true) { ++have; if (have >= n) return from; ++b; if (b == e) return e; if (!(*b == x)) break; } } return e; }"
  t["search_n/5"] = "template <class I, class T, class P> I search_n(I b, I e, long n, const T& x, P p) { if (n <= 0) return b; for (; b != e; ++b) { if (!p(*b, x)) continue; I from = b; long have = 0; while (true) { ++have; if (have >= n) return from; ++b; if (b == e) return e; if (!p(*b, x)) break; } } return e; }"
  t["search/4"] = "template <class I, class J> I search(I b, I e, J sb, J se) { while (true) { I i = b; for (J j = sb;; ++i, ++j) { if (j == se) return b; if (i == e) return e; if (!(*i == *j)) break; } ++b; } }"
  t["search/5"] = "template <class I, class J, class P> I search(I b, I e, J sb, J se, P p) { while (true) { I i = b; for (J j = sb;; ++i, ++j) { if (j == se) return b; if (i == e) return e; if (!p(*i, *j)) break; } ++b; } }"
  t["find_end/4"] = "template <class I, class J> I find_end(I b, I e, J sb, J se) { if (sb == se) return e; I result = e; while (true) { I next = std::search(b, e, sb, se); if (next == e) return result; result = next; b = result; ++b; } }"
  t["find_end/5"] = "template <class I, class J, class P> I find_end(I b, I e, J sb, J se, P p) { if (sb == se) return e; I result = e; while (true) { I next = std::search(b, e, sb, se, p); if (next == e) return result; result = next; b = result; ++b; } }"
  t["find_first_of/4"] = "template <class I, class J> I find_first_of(I b, I e, J sb, J se) { for (; b != e; ++b) for (J j = sb; j != se; ++j) if (*b == *j) return b; return e; }"
  t["find_first_of/5"] = "template <class I, class J, class P> I find_first_of(I b, I e, J sb, J se, P p) { for (; b != e; ++b) for (J j = sb; j != se; ++j) if (p(*b, *j)) return b; return e; }"
  t["is_sorted_until/2"] = "template <class I> I is_sorted_until(I b, I e) { if (b == e) return e; I next = b; for (++next; next != e; b = next, ++next) if (*next < *b) return next; return next; }"
  t["is_sorted_until/3"] = "template <class I, class F> I is_sorted_until(I b, I e, F f) { if (b == e) return e; I next = b; for (++next; next != e; b = next, ++next) if (f(*next, *b)) return next; return next; }"
  t["heap_up/5"] = "template <class I, class T, class F> void heap_up(I b, long hole, long top, T value, F f) { long parent = (hole - 1) / 2; while (hole > top && f(*(b + parent), value)) { *(b + hole) = std::move(*(b + parent)); hole = parent; parent = (hole - 1) / 2; } *(b + hole) = std::move(value); }"
  t["heap_down/5"] = "template <class I, class T, class F> void heap_down(I b, long hole, long n, T value, F f) { long top = hole; long child = hole; while (child < (n - 1) / 2) { child = 2 * (child + 1); if (f(*(b + child), *(b + (child - 1)))) child--; *(b + hole) = std::move(*(b + child)); hole = child; } if ((n & 1) == 0 && child == (n - 2) / 2) { child = 2 * (child + 1); *(b + hole) = std::move(*(b + (child - 1))); hole = child - 1; } std::heap_up(b, hole, top, std::move(value), f); }"
  t["push_heap/3"] = "template <class I, class F> void push_heap(I b, I e, F f) { auto value = std::move(*(e - 1)); std::heap_up(b, (e - b) - 1, 0L, std::move(value), f); }"
  t["push_heap/2"] = "template <class I> void push_heap(I b, I e) { std::push_heap(b, e, std::less<>()); }"
  t["pop_heap/3"] = "template <class I, class F> void pop_heap(I b, I e, F f) { if (e - b > 1) { --e; auto value = std::move(*e); *e = std::move(*b); std::heap_down(b, 0L, e - b, std::move(value), f); } }"
  t["pop_heap/2"] = "template <class I> void pop_heap(I b, I e) { std::pop_heap(b, e, std::less<>()); }"
  t["make_heap/3"] = "template <class I, class F> void make_heap(I b, I e, F f) { if (e - b < 2) return; long n = e - b; long parent = (n - 2) / 2; while (true) { auto value = std::move(*(b + parent)); std::heap_down(b, parent, n, std::move(value), f); if (parent == 0) return; parent--; } }"
  t["make_heap/2"] = "template <class I> void make_heap(I b, I e) { std::make_heap(b, e, std::less<>()); }"
  t["sort_heap/3"] = "template <class I, class F> void sort_heap(I b, I e, F f) { while (e - b > 1) { std::pop_heap(b, e, f); --e; } }"
  t["sort_heap/2"] = "template <class I> void sort_heap(I b, I e) { std::sort_heap(b, e, std::less<>()); }"
  t["is_heap_until/3"] = "template <class I, class F> I is_heap_until(I b, I e, F f) { long n = e - b; long parent = 0; for (long child = 1; child < n; ++child) { if (f(*(b + parent), *(b + child))) return b + child; if ((child & 1) == 0) ++parent; } return e; }"
  t["is_heap_until/2"] = "template <class I> I is_heap_until(I b, I e) { return std::is_heap_until(b, e, std::less<>()); }"
  t["is_heap/3"] = "template <class I, class F> bool is_heap(I b, I e, F f) { return std::is_heap_until(b, e, f) == e; }"
  t["is_heap/2"] = "template <class I> bool is_heap(I b, I e) { return std::is_heap_until(b, e, std::less<>()) == e; }"
  t["partition_copy/5"] = "template <class I, class O, class Q, class P> std::pair<O, Q> partition_copy(I b, I e, O o, Q q, P p) { for (; b != e; ++b) { if (p(*b)) { *o = *b; ++o; } else { *q = *b; ++q; } } return std::pair<O, Q>(o, q); }"
  t["partition_point/3"] = "template <class I, class P> I partition_point(I b, I e, P p) { auto n = std::distance(b, e); while (n > 0) { auto half = n >> 1; I mid = std::next(b, half); if (p(*mid)) { b = mid; ++b; n = n - half - 1; } else n = half; } return b; }"
  t["is_partitioned/3"] = "template <class I, class P> bool is_partitioned(I b, I e, P p) { while (b != e && p(*b)) ++b; if (b == e) return true; ++b; for (; b != e; ++b) if (p(*b)) return false; return true; }"
  t["remove_copy/4"] = "template <class I, class O, class T> O remove_copy(I b, I e, O o, const T& x) { for (; b != e; ++b) if (!(*b == x)) { *o = *b; ++o; } return o; }"
  t["remove_copy_if/4"] = "template <class I, class O, class P> O remove_copy_if(I b, I e, O o, P p) { for (; b != e; ++b) if (!p(*b)) { *o = *b; ++o; } return o; }"
  t["replace_copy/5"] = "template <class I, class O, class T, class U> O replace_copy(I b, I e, O o, const T& x, const U& y) { for (; b != e; ++b, ++o) if (*b == x) *o = y; else *o = *b; return o; }"
  t["replace_copy_if/5"] = "template <class I, class O, class P, class U> O replace_copy_if(I b, I e, O o, P p, const U& y) { for (; b != e; ++b, ++o) if (p(*b)) *o = y; else *o = *b; return o; }"
  t["unique_copy/3"] = "template <class I, class O> O unique_copy(I b, I e, O o) { if (b == e) return o; I next = b; *o = *b; ++o; for (++next; next != e; ++next) if (!(*b == *next)) { b = next; *o = *b; ++o; } return o; }"
  t["unique_copy/4"] = "template <class I, class O, class P> O unique_copy(I b, I e, O o, P p) { if (b == e) return o; I next = b; *o = *b; ++o; for (++next; next != e; ++next) if (!p(*b, *next)) { b = next; *o = *b; ++o; } return o; }"
  t["reverse_copy/3"] = "template <class I, class O> O reverse_copy(I b, I e, O o) { while (b != e) { --e; *o = *e; ++o; } return o; }"
  t["rotate_copy/4"] = "template <class I, class O> O rotate_copy(I b, I m, I e, O o) { for (I i = m; i != e; ++i) { *o = *i; ++o; } for (; b != m; ++b) { *o = *b; ++o; } return o; }"
  t["copy_backward/3"] = "template <class I, class O> O copy_backward(I b, I e, O o) { while (b != e) { --e; --o; *o = *e; } return o; }"
  t["move_backward/3"] = "template <class I, class O> O move_backward(I b, I e, O o) { while (b != e) { --e; --o; *o = std::move(*e); } return o; }"
  t["shift_left/3"] = "template <class I> I shift_left(I b, I e, long n) { if (n <= 0) return e; if (n >= std::distance(b, e)) return b; I from = std::next(b, n); for (; from != e; ++from, ++b) *b = std::move(*from); return b; }"
  t["shift_right/3"] = "template <class I> I shift_right(I b, I e, long n) { if (n <= 0) return b; if (n >= std::distance(b, e)) return e; I from = std::prev(e, n); I to = e; while (from != b) { --from; --to; *to = std::move(*from); } return to; }"
  t["for_each_n/3"] = "template <class I, class F> I for_each_n(I b, long n, F f) { for (; n > 0; --n, ++b) f(*b); return b; }"
  t["is_permutation/3"] = "template <class I, class J> bool is_permutation(I b, I e, J s) { for (; b != e; ++b, ++s) if (!(*b == *s)) break; if (b == e) return true; J t = s; std::advance(t, std::distance(b, e)); for (I i = b; i != e; ++i) { bool seen = false; for (I k = b; k != i; ++k) if (*k == *i) { seen = true; break; } if (seen) continue; long there = 0, here = 0; for (J j = s; j != t; ++j) if (*j == *i) ++there; if (there == 0) return false; for (I k = i; k != e; ++k) if (*k == *i) ++here; if (here != there) return false; } return true; }"
  t["is_permutation/4:iterator"] = "template <class I, class J> bool is_permutation(I b, I e, J s, J t) { if (std::distance(b, e) != std::distance(s, t)) return false; return std::is_permutation(b, e, s); }"
  t["set_symmetric_difference/5"] = "template <class I, class J, class O> O set_symmetric_difference(I b, I e, J s, J t, O o) { while (b != e && s != t) { if (*b < *s) { *o = *b; ++b; ++o; } else if (*s < *b) { *o = *s; ++s; ++o; } else { ++b; ++s; } } for (; b != e; ++b) { *o = *b; ++o; } for (; s != t; ++s) { *o = *s; ++o; } return o; }"
  t["set_symmetric_difference/6"] = "template <class I, class J, class O, class F> O set_symmetric_difference(I b, I e, J s, J t, O o, F f) { while (b != e && s != t) { if (f(*b, *s)) { *o = *b; ++b; ++o; } else if (f(*s, *b)) { *o = *s; ++s; ++o; } else { ++b; ++s; } } for (; b != e; ++b) { *o = *b; ++o; } for (; s != t; ++s) { *o = *s; ++o; } return o; }"
  t["swap_ranges/3"] = "template <class I, class J> J swap_ranges(I b, I e, J s) { for (; b != e; ++b, ++s) std::iter_swap(b, s); return s; }"
  t["partial_sort_copy/5"] = "template <class I, class J, class F> J partial_sort_copy(I b, I e, J s, J t, F f) { if (s == t) return t; J r = s; while (b != e && r != t) { *r = *b; ++r; ++b; } std::make_heap(s, r, f); while (b != e) { if (f(*b, *s)) { auto value = *b; std::heap_down(s, 0L, r - s, std::move(value), f); } ++b; } std::sort_heap(s, r, f); return r; }"
  t["partial_sort_copy/4"] = "template <class I, class J> J partial_sort_copy(I b, I e, J s, J t) { return std::partial_sort_copy(b, e, s, t, std::less<>()); }"
  t["destroy/2"] = "template <class I> void destroy(I b, I e) { for (; b != e; ++b) std::destroy_at(std::addressof(*b)); }"
  t["destroy_n/2"] = "template <class I> I destroy_n(I b, long n) { for (; n > 0; --n, ++b) std::destroy_at(std::addressof(*b)); return b; }"
  t["uninitialized_copy/3"] = "template <class I, class T> T uninitialized_copy(I b, I e, T o) { for (; b != e; ++b, ++o) std::construct_at(o, *b); return o; }"
  t["uninitialized_copy_n/3"] = "template <class I, class T> T uninitialized_copy_n(I b, long n, T o) { for (; n > 0; --n, ++b, ++o) std::construct_at(o, *b); return o; }"
  t["uninitialized_move/3"] = "template <class I, class T> T uninitialized_move(I b, I e, T o) { for (; b != e; ++b, ++o) std::construct_at(o, std::move(*b)); return o; }"
  t["uninitialized_move_n/3"] = "template <class I, class T> std::pair<I, T> uninitialized_move_n(I b, long n, T o) { for (; n > 0; --n, ++b, ++o) std::construct_at(o, std::move(*b)); return std::pair<I, T>(b, o); }"
  t["uninitialized_fill/3"] = "template <class T, class V> void uninitialized_fill(T b, T e, const V& x) { for (; b != e; ++b) std::construct_at(b, x); }"
  t["uninitialized_fill_n/3"] = "template <class T, class V> T uninitialized_fill_n(T b, long n, const V& x) { for (; n > 0; --n, ++b) std::construct_at(b, x); return b; }"
  t["uninitialized_value_construct/2"] = "template <class T> void uninitialized_value_construct(T b, T e) { for (; b != e; ++b) std::construct_at(b); }"
  t["uninitialized_value_construct_n/2"] = "template <class T> T uninitialized_value_construct_n(T b, long n) { for (; n > 0; --n, ++b) std::construct_at(b); return b; }"
  t["lexicographical_compare_three_way/4"] = "template <class I, class J> auto lexicographical_compare_three_way(I b, I e, J s, J t) { while (b != e && s != t) { auto c = *b <=> *s; if (c != 0) return c; ++b; ++s; } if (b != e) return 1 <=> 0; if (s != t) return 0 <=> 1; return 0 <=> 0; }"
  t["lexicographical_compare_three_way/5"] = "template <class I, class J, class F> auto lexicographical_compare_three_way(I b, I e, J s, J t, F f) { while (b != e && s != t) { auto c = f(*b, *s); if (c != 0) return c; ++b; ++s; } if (b != e) return 1 <=> 0; if (s != t) return 0 <=> 1; return 0 <=> 0; }"
  return t
::method fromLibrary                       /* std::erase_if(v, p): the answer, or .nil when it is not in the library */
  numeric digits 40
  use strict arg name, args
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  if pos("::", bare) > 0 | args~items = 0 then return .nil
  if self~library = .nil then self~library = self~algorithmSource
  key = bare || "/" || args~items; type = args[1]~type
  if bare = "erase_if" | bare = "erase" then do
    head = left(type, pos("<", type"<") - 1)
    select
      when wordpos(head, "vector deque string") > 0 then key ||= ":sequence"
      when wordpos(head, "list forward_list") > 0 then key ||= ":list"
      when bare = "erase_if" then key ||= ":set"
      otherwise return .nil
    end
  end
  if key = "is_permutation/4" then key ||= ":iterator"
  if \self~library~hasIndex(key) then return .nil
  if key = "is_permutation/4:iterator" then if self~asIterator(args[4])~type \= ".iterator" then return .nil
  own = "std::" || translate(key, "__", "/:")                                  /* a name of its own for each of them */
  if \self~functions~hasIndex(own || "/" || args~items) then do
    text = self~library[key]; at = pos(" " || bare || "(", text); text = left(text, at) || substr(own, 6) || substr(text, at + 1 + length(bare))
    decls = .CppParser~new(.CppLexer~tokenize(text))~share(self~parser)~parseProgram
    kept = self~registerPass; self~registerPass = 0; do one over decls; self~registerDecl(one, "std::"); end; self~registerPass = kept
  end
  return self~callFunction(own, args, .nil)
::method fitOf                             /* fitness of a candidate; a template with its parameters as this call binds them; -100000 when its constraints do not hold */
  numeric digits 40
  use strict arg decl, params, args, around = .nil
  if \decl~hasIndex("templateParams") then return self~fitness(params, args)
  kept = self~pendingTemplateArgs; self~pendingBindings = .nil
  self~bindTemplate(decl, args); own = self~pendingBindings; self~pendingBindings = .nil; self~pendingTemplateArgs = kept
  if own = .nil then own = .directory~new
  if around \= .nil then do key over around; if \own~hasIndex(key) then own[key] = around[key]; end
  if decl["requires"]~isA(.Array) then if \self~constraintsHold(decl, args, own) then return -100000
  bound = .array~new; exact = 0
  do pi = 1 to params~items
    p = params[pi]; type = p["type"]; bare = strip(type, "T", "&"); refs = length(type) - length(bare)
    if pi > args~items | type = "pack" then do; bound~append(p); iterate; end
    single = decl["templateParams"]~hasItem(bare)
    if \single then exact += 0.05
    new = bare
    if single then do; if own~hasIndex(bare) then if left(own[bare], 1) \= "?" then new = own[bare]; end
    else if verify(bare, "<*[", "M") > 0 then do
      known = .directory~new; do key over own; if left(own[key], 1) \= "?" then known[key] = own[key]; end
      new = self~substitute(bare, known)
      if pos("...", bare) = 0, args[pi]~type \= "initlist", args[pi]~braced \= 1 then do word over translate(bare, , "<>,*&()[]", " ")~makeArray(" ")        /* vector<T> does not take an int */
        if word \= "" then if decl["templateParams"]~hasItem(word), \known~hasIndex(word) then do; exact -= 300; leave; end
      end
    end
    else do; bound~append(p); iterate; end
    p = p~copy
    if refs > 0, single then do
      there = self~hasNoName(args, pi); if there, refs = 2 then exact += 1
      if refs = 2 then do                                                      /* T&& takes everything as it is */
        if there then p["type"] = new"&&"; else do; p["type"] = new"&"; if self~bindsTo(args, pi) = 1 then p["const"] = 1; end
        p["forwarding"] = 1
      end
      else do; p["type"] = new"&"; if \there then do; bound_ = self~bindsTo(args, pi) = 1; if p["const"] = 1 | \bound_ then exact += 0.05; if p["const"] \= 1, bound_ then p["const"] = 1; end; end
    end
    else p["type"] = new || copies("&", refs)
    bound~append(p)
  end
  return self~fitness(bound, args) - 0.3 + exact
::method hasNoName                         /* this argument is a temporary */
  numeric digits 40
  use strict arg args, at
  if args[at]~category > 0 then return 1
  told = self~argNodes; if told = .nil then return 0
  if \(told[1] == args) then return 0
  if told[2]~items \= args~items then return 0
  return self~isRvalue(told[2][at], args[at]) = 1
::method greedyConstructor                 /* template <class T> S(T&&) takes an S that has a name and is not const, unless it is constrained */
  numeric digits 40
  use strict arg decl, args, object
  if self~hasNoName(args, 1) then do; if \(args[1]~value~className \== decl["name"]) then return .nil; end
  else if self~bindsTo(args, 1) = 1, args[1]~value~className == decl["name"] then return .nil
  best = .nil; high = -50
  do m over decl["members"]
    if m["node"] \= "ctor" then iterate
    if \m~hasIndex("templateParams") then iterate
    if m["params"]~items = 0 then iterate
    p = m["params"][1]
    if p["type"] = "pack" then raise syntax 93.900 additional ("a copy of" decl["name"] || ", which has a constructor for any number of arguments - not supported yet")
    if m["params"]~items > 1 then if m["params"][2]["default"] = .nil, m["params"][2]["type"] \= "pack" then iterate
    if right(p["type"], 2) \= "&&" | \m["templateParams"]~hasItem(strip(p["type"], "T", "&")) then iterate
    score = self~fitOf(m, m["params"]~section(1, 1), args, object~typeBindings); if score > high then do; high = score; best = m; end
  end
  return best
::method aroundClass                       /* the classes around this one and around those above it, the nearest first */
  numeric digits 40
  use strict arg className
  found = .array~new
  do current over self~lineage(className)
    plain = left(current, pos("<", current"<") - 1); if self~outerOf~hasIndex(current) then plain = current
    do while self~outerOf~hasIndex(plain)
      plain = self~outerOf[plain]; do one over self~lineage(plain); if \found~hasItem(one) then found~append(one); end
    end
  end
  return found
::method viewOf                            /* a std::string_view of this string, view or C text */
  numeric digits 40
  use strict arg given
  if given~isA(.CppView) then return given~copy
  if given~category = 2, given~source \= .nil then given = given~source
  select
    when given~type = "string" & (given~category = 1 | given~isLiteral = 1) then return .CppView~new(.nil, 0, 0, given~toString)
    when given~type = "string" then return .CppView~new(given, 0, length(given~value))
    when given~type = "char[]" & given~value~isA(.Array) then return .CppView~new(given~value, 0, length(given~toString))
    when given~type = "char*" & given~value~isA(.Directory) then do
      if given~value["holder"]~isA(.Array), datatype(given~value["key"], "W") then return .CppView~new(given~value["holder"], given~value["key"] - 1, length(given~toString))
    end
    when given~value = .nil then raise syntax 93.900 additional ("std::string_view from a null pointer - UB refused")
    otherwise nop
  end
  if given~value = .nil then raise syntax 93.900 additional ("std::string_view from a null pointer - UB refused")
  return .CppView~new(.nil, 0, 0, given~toString)
::method rawMemory                         /* so many bytes without an object in them */
  numeric digits 40
  use strict arg bytes
  if bytes < 0 then raise syntax 93.900 additional ("a negative number of bytes - refused")
  spot = .CppValue~new("unsigned char", 0); spot~initialized = 0; holder = .array~of(spot)
  self~rawOf[holder] = .CppDir~of("bytes", bytes, "slots", .nil, "type", "", "own", 1, "gone", 0)
  return .CppValue~new("void*", .CppDir~of("holder", holder, "key", 1))
::method rawCells                          /* this memory as T*, or .nil when it is no memory without objects */
  numeric digits 40
  use strict arg given, type
  base = strip(left(type, length(type) - 1)); if left(base, 5) = "std::" then base = substr(base, 6)
  if wordpos(changestr(" ", base, "_"), "void char unsigned_char signed_char byte auto") > 0 | base = "" then return .nil
  if given~value~isA(.Array), right(given~type, 2) = "[]" then do; holder = given~value; key = 1; end
  else if given~value~isA(.Directory) then do; holder = given~value["holder"]; key = given~value["key"]; end
  else return .nil
  if \holder~isA(.Array) | \datatype(key, "W") then return .nil
  if holder~items = 0 then return .nil
  raw = self~rawOf[holder]
  if raw = .nil then do
    simple = \self~needsBuilding(base)
    first = holder[1]; if \first~isA(.CppValue) then return .nil
    if wordpos(changestr(" ", first~type, "_"), "char unsigned_char byte") > 0, \given~value~isA(.Directory) | given~type \= type then do
      if simple, self~parser~alignedNames~items = 0 then return .nil
      raw = .CppDir~of("bytes", holder~items, "slots", .nil, "type", "", "own", 0, "gone", 0)
    end
    else if given~value~isA(.Directory) then do
      if \given~value~hasIndex("allocBytes") | simple | given~type \= "void*" then return .nil
      raw = .CppDir~of("bytes", given~value["allocBytes"], "slots", .nil, "type", "", "own", 0, "gone", 0, "heapId", given~value["heapId"])
    end
    else return .nil
    self~rawOf[holder] = raw
  end
  if raw["gone"] then raise syntax 93.900 additional ("memory that was given back - UB refused")
  if raw["slots"] == holder then do; if raw["type"] = base then return .nil; end                    /* they are these already */
  size = word(self~sizeOf(base), 1)
  if raw["type"] \= base then do
    if raw["slots"] \= .nil then do cell over raw["slots"]; if cell~initialized then raise syntax 93.900 additional ("memory with a" raw["type"] "in it as a" base "- not supported yet"); end
    slots = .array~new
    do trunc(raw["bytes"] / size); cell = self~emptySlot(base); slots~append(cell); end
    if slots~items = 0 then raise syntax 93.900 additional (raw["bytes"] "bytes are too few for a" base "- UB refused")
    raw["slots"] = slots; raw["type"] = base; self~rawOf[slots] = raw
  end
  if (key - 1) // size \= 0 then raise syntax 93.900 additional ("a place for a" base "that is not aligned - UB refused")
  if raw["slots"] == holder then at = key; else at = (key - 1) % size + 1
  ref = .CppDir~of("holder", raw["slots"], "key", at); if raw~hasIndex("heapId") then ref["heapId"] = raw["heapId"]
  return .CppValue~new(type, ref)
::method emptySlot
  numeric digits 40
  use strict arg base
  if self~needsBuilding(base) then cell = .CppValue~new(base, .nil); else cell = .CppValue~new(base, 0)
  cell~initialized = 0
  return cell
::method needsBuilding                     /* a type whose objects begin with a constructor that does something */
  numeric digits 40
  use strict arg base
  if right(base, 1) = "*" then return 0
  if self~classes~hasIndex(base) then do
    if self~hasConstructor(base) | self~hasVirtual(base) then return 1
    do current over self~lineage(base)
      if \self~classes~hasIndex(current) then iterate
      do m over self~classes[current]["members"]
        if m["node"] = "dtor" | m["node"] = "ctor" then return 1
        if m["node"] = "field", m["static"] \= 1 then do; if m["init"] \= .nil then return 1; if m["type"] \= base, self~needsBuilding(self~boundType(m["type"])) then return 1; end
      end
    end
    return 0
  end
  if base = "string" | base = "string_view" then return 1
  if pos("<", base) > 0 then return 1
  return 0
::method placeNew                          /* new (p) T: the object is there from now on */
  numeric digits 40
  use strict arg pointer, type, made
  if pointer~value = .nil then raise syntax 93.900 additional ("new at a null pointer - UB refused")
  if pointer~type \= type"*" then do; there = self~rawCells(pointer, type"*"); if there \= .nil then pointer = there; end
  if pointer~value~isA(.Array) then raise syntax 93.900 additional ("new in a" pointer~type "- not supported yet")
  holder = pointer~value["holder"]; key = pointer~value["key"]
  if \holder~isA(.Array) then raise syntax 93.900 additional ("new in a variable - not supported yet")
  if key < 1 | key > holder~items then raise syntax 93.900 additional ("new beyond the end of the memory - UB refused")
  old = holder[key]
  if self~rawOf[holder] = .nil then if self~needsBuilding(type) then raise syntax 93.900 additional ("new in the place of an object - not supported yet")
  if old~expired then raise syntax 93.900 additional ("new in memory that is gone - UB refused")
  if old~type \= type, strip(changestr("std::", old~type, "")) \= changestr("std::", type, ""), wordpos(old~type, "int") = 0 then raise syntax 93.900 additional ("new" type "in a" old~type "- not supported yet")
  made~category = 0; made~temporary = 0; made~initialized = 1; holder[key] = made
  return .CppValue~new(type"*", .CppDir~of("holder", holder, "key", key))
::method endPlace                          /* p->~T() */
  numeric digits 40
  use strict arg holder, key
  cell = holder[key]
  if cell = .nil then raise syntax 93.900 additional ("a destructor beyond the memory - UB refused")
  if cell~expired | \cell~initialized then raise syntax 93.900 additional ("a destructor for what is not alive - UB refused")
  if \holder~isA(.Array) then do; if self~needsBuilding(cell~type) then raise syntax 93.900 additional ("a destructor called for a variable - not supported yet"); return; end
  if self~rawOf[holder] = .nil then if self~needsBuilding(self~typeNameOf(cell)) then raise syntax 93.900 additional ("a destructor called for an object that is not in raw memory - not supported yet")
  type = cell~type; if cell~value~isA(.CppObject) then type = cell~value~className
  self~endValue(cell); cell~expired = 1; holder[key] = self~emptySlot(type)
::method scanText                          /* sscanf */
  numeric digits 40
  use strict arg text, format, args
  blanks = " " || "09"x || "0a"x || "0b"x || "0c"x || "0d"x; at = 1; done = 0; ai = 0; fi = 1; seen = 0
  do while fi <= length(format)
    f = substr(format, fi, 1)
    if pos(f, blanks) > 0 then do; do while at <= length(text), pos(substr(text, at, 1), blanks) > 0; at += 1; end; fi += 1; iterate; end
    if f \= "%" then do; if at > length(text) then do; if \seen then done = -1; leave; end; if substr(text, at, 1) \== f then leave; at += 1; fi += 1; iterate; end
    fi += 1; skip = 0; width = ""; size = ""
    if substr(format, fi, 1) = "%" then do
      do while at <= length(text), pos(substr(text, at, 1), blanks) > 0; at += 1; end
      if substr(text, at, 1) \= "%" then leave; at += 1; fi += 1; iterate
    end
    if substr(format, fi, 1) = "*" then do; skip = 1; fi += 1; end
    do while datatype(substr(format, fi, 1), "W"); width ||= substr(format, fi, 1); fi += 1; end
    do while pos(substr(format, fi, 1), "hlLzjt") > 0; size ||= substr(format, fi, 1); fi += 1; end
    kind = substr(format, fi, 1); fi += 1; set = ""; negated = 0
    if pos(kind, "diuxXofeEgGscn[") = 0 then raise syntax 93.900 additional ("%"size || kind "in sscanf - not supported yet")
    if kind = "[" then do
      if substr(format, fi, 1) = "^" then do; negated = 1; fi += 1; end
      stop = pos("]", format, fi + 1); if stop = 0 then raise syntax 93.900 additional ("a set without its end in sscanf - UB refused")
      raw = substr(format, fi, stop - fi); fi = stop + 1; si = 1
      do while si <= length(raw)
        if substr(raw, si + 1, 1) = "-", si + 2 <= length(raw) then do; set ||= xrange(substr(raw, si, 1), substr(raw, si + 2, 1)); si += 3; end
        else do; set ||= substr(raw, si, 1); si += 1; end
      end
    end
    into = .nil; if \skip then do; ai += 1; into = args[ai]; if into = .nil then raise syntax 93.900 additional ("sscanf with too few arguments - UB refused"); end
    if kind = "n" then do; self~scanned(into, size || "d", at - 1); iterate; end
    if pos(kind, "c[") = 0 then do while at <= length(text), pos(substr(text, at, 1), blanks) > 0; at += 1; end
    if at > length(text) then do; if \seen then done = -1; leave; end
    most = length(text) - at + 1; if width \= "" then most = min(most, width); part = substr(text, at, most)
    select
      when kind = "c" then do; if width = "" then taken = 1; else do; taken = width; if most < width then leave; end; end
      when kind = "s" then do; taken = verify(part, blanks, "M") - 1; if taken < 0 then taken = most; end
      when kind = "[" then do; if negated then taken = verify(part, set, "M") - 1; else taken = verify(part, set) - 1; if taken < 0 then taken = most; end
      when pos(kind, "feEgG") > 0 then do
        taken = 0; do n = 1 to most; one = left(part, n); if datatype(one, "N"), one = strip(one), pos(right(one, 1), "eE+-") = 0 then taken = n; end
        after = lower(substr(part, taken + 1, 1)); first = lower(left(strip(part, "L", "-"), 1))
        if after = "e" | after = "x" | first = "n" | first = "i" then raise syntax 93.900 additional ("this number in sscanf - not supported yet")
        if taken > 0 then number = left(part, taken)
      end
      otherwise
        p = 1; negative = 0; if pos(left(part, 1), "+-") > 0, most > 1 then do; negative = left(part, 1) = "-"; p = 2; end
        base = 10; if kind = "o" then base = 8; if upper(kind) = "X" then base = 16
        if kind = "i", substr(part, p, 1) = "0" then raise syntax 93.900 additional ("%i of a number with 0 in front - not supported yet")
        if base = 16, upper(substr(part, p, 2)) = "0X" then p += 2
        digits = left("0123456789abcdef", base); number = 0; from = p
        do while p <= most; d = pos(lower(substr(part, p, 1)), digits); if d = 0 then leave; number = number * base + d - 1; p += 1; end
        taken = p - 1; if p = from then taken = 0; if negative then number = -number
    end
    if taken = 0 then leave
    seen = 1; at += taken; if skip then iterate
    if pos(kind, "cs[") > 0 then do
      into = self~decayed(into); if into~type \= "char*" | \into~value~isA(.Directory) then raise syntax 93.900 additional ("%"kind "into a" into~type "- UB refused")
      cells = into~value["holder"]; key = into~value["key"]; letters = left(part, taken)
      if kind = "c", \cells~isA(.Array) then do; cells[key]~value = self~signedByte(letters); cells[key]~initialized = 1; done += 1; iterate; end
      if \cells~isA(.Array) then raise syntax 93.900 additional ("%"kind "into one char - UB refused")
      if kind \= "c" then letters ||= "00"x
      if key + length(letters) - 1 > cells~items then raise syntax 93.900 additional ("sscanf beyond the end of the array - UB refused")
      do ci = 1 to length(letters); cell = cells[key + ci - 1]; cell~value = self~signedByte(substr(letters, ci, 1)); cell~initialized = 1; end
    end
    else self~scanned(into, size || kind, number)
    done += 1
  end
  return .CppValue~new("int", done)
::method scanned                           /* a number that sscanf has read, into the variable whose address it was given */
  numeric digits 40
  use strict arg into, how, number
  if into~value = .nil | \into~value~isA(.Directory) then raise syntax 93.900 additional ("sscanf into a" into~type "- UB refused")
  kind = right(how, 1); size = left(how, length(how) - 1); unsigned = pos(kind, "uxXo") > 0; real = pos(kind, "feEgG") > 0
  select
    when real then do; want = "float"; if size = "l" then want = "double"; if size = "L" then want = "float80"; end
    when size = "h" then want = "short"
    when size = "hh" then want = "signed char"
    when size = "" then want = "int"
    otherwise want = "long"
  end
  if size = "z" then unsigned = 1
  if unsigned then do; if want = "int" then want = "unsigned"; else if want = "signed char" then want = "unsigned char"; else want = "unsigned" want; end
  have = left(into~type, length(into~type) - 1); if have = "size_t" then have = "unsigned long"; if have = "long long" then have = "long"; if have = "unsigned long long" then have = "unsigned long"; if have = "unsigned int" then have = "unsigned"
  if have \= want, \(wordpos(have, "int unsigned") > 0 & wordpos(want, "int unsigned") > 0) then raise syntax 93.900 additional ("%"how "into a" into~type "- UB refused")
  if real then number = cppNearest(number, cppWidth(have))
  else do; if \self~fitsWhole(number, "long") then raise syntax 93.900 additional ("a number too great for sscanf - UB refused"); number = self~convert(.CppValue~new("long", number), have)~value; end
  cell = into~value["holder"][into~value["key"]]; cell~value = number; cell~initialized = 1
::method isMutable
  numeric digits 40
  use strict arg className, name
  if self~parser~mutables~items = 0 then return 0
  do current over self~lineage(className)
    if self~parser~mutables~hasIndex(current"/"name) then return 1
    if self~parser~mutables~hasIndex(left(current, pos("<", current"<") - 1)"/"name) then return 1
  end
  return 0
::method sequenceOf                        /* the numbers in index_sequence<0,1,2>, make_index_sequence<3> and index_sequence_for<A,B> */
  numeric digits 40
  use strict arg type
  type = changestr("std::", type, ""); head = left(type, pos("<", type"<") - 1); parts = .array~new; if pos("<>", type) = 0 then parts = self~typeParts(type)
  if head = "integer_sequence" | head = "make_integer_sequence" then parts~delete(1)
  if left(head, 5) = "make_" then do
    if parts~items \= 1 then raise syntax 93.900 additional (type "- not supported yet")
    many = parts[1]; if \datatype(many, "W") then raise syntax 93.900 additional ("the length" many "of a sequence is not known here - not supported yet")
    parts = .array~new; do n = 0 to many - 1; parts~append(n); end
  end
  if head = "index_sequence_for" then do
    many = parts~items
    if many = 1, right(parts[1], 3) = "..." then do
      own = .nil; if self~callDepth > 0 then own = self~bindingStack[self~callDepth]; name = left(parts[1], length(parts[1]) - 3)
      if own = .nil then raise syntax 93.900 additional (type "is not known here - not supported yet"); if \own~hasIndex("sizeof..."name) then raise syntax 93.900 additional (type "is not known here - not supported yet")
      many = own["sizeof..."name]
    end
    parts = .array~new; do n = 0 to many - 1; parts~append(n); end
  end
  do one over parts; if \datatype(one, "W") then raise syntax 93.900 additional (type "- not supported yet"); end
  return parts
::method sequenceText                      /* make_index_sequence<sizeof...(T)>, make_index_sequence<std::tuple_size_v<T>>: with its number */
  numeric digits 40
  use strict arg type, scope, thisObject
  type = changestr("std::", type, ""); if left(type, 5) \= "make_" then return type
  inner = substr(type, pos("<", type) + 1); inner = left(inner, length(inner) - 1); before = ""
  if left(type, 13) = "make_integer_" then parse var inner before "," inner
  if \datatype(inner, "W") then inner = self~eval(.CppParser~new(.CppLexer~tokenize(inner || ";"))~share(self~parser)~parseExpression, scope, thisObject)~value
  if before \= "" then before ||= ","
  return left(type, pos("<", type)) || before || inner || ">"
::method withPacked                        /* the expression for one item of a pack; a pack of types is bound to its type */
  numeric digits 40
  use strict arg node, scope, thisObject, names, which
  own = .nil
  do packName over names
    cell = names[packName]~value[which]; if \cell~isA(.CppValue) then iterate
    if cell~type \= "typename" then iterate
    if own = .nil then do; own = .directory~new; was = self~bindingStack[self~callDepth]; do key over was; own[key] = was[key]; end; end
    own[packName] = cell~value; if cell~rule = "&&" then own["rvalue" packName] = cell~category > 0
    scope~vars~remove(packName); scope~refs~remove(packName)
  end
  if own = .nil then return self~eval(node, scope, thisObject)
  self~bindingStack[self~callDepth] = own; value = self~eval(node, scope, thisObject); self~bindingStack[self~callDepth] = was
  return value
::method packWords                         /* the packs that a type or a template argument names */
  numeric digits 40
  use strict arg text, scope, names
  own = .nil; if self~callDepth > 0 then own = self~bindingStack[self~callDepth]
  do word over translate(text, , "<>,*&()+-/%:.[]!=|", " ")~makeArray(" ")
    if word = "" then iterate
    cell = scope~lookup(word); if cell \= .nil then do; if cell~type = "pack" then names[word] = cell; iterate; end
    if own \= .nil then if own~hasIndex("types" word) then names[word] = .CppValue~new("pack", own["types" word])
  end
::method packedType                        /* what a type T of T... is for this argument */
  numeric digits 40
  use strict arg cell
  if cell~value~isA(.CppObject), cell~value~className \= "pair" then return cell~value~className
  if cell~isLiteral then return "char*"
  return self~typeNameOf(cell)
::method variableOf                        /* pi<double>: each list of arguments has its own */
  numeric digits 40
  use strict arg node, scope, thisObject
  decl = self~parser~varTemplates[node["name"]]; if decl~isA(.String) then raise syntax 93.900 additional ("the variable template" node["name"] "- not supported yet")
  given = self~templateArgsOf(node["templateArgs"], scope, thisObject); own = .directory~new; params = decl["params"]; pack = ""
  if decl["defaults"]~hasIndex("<pack>") then pack = decl["defaults"]["<pack>"]
  do pi = 1 to params~items
    if params[pi] = pack then do; types = .array~new; do ti = pi to given~items; types~append(.CppValue~new("typename", changestr("std::", given[ti], ""))); end; own["types" pack] = types; own["sizeof..."pack] = types~items; iterate; end
    if pi <= given~items then own[params[pi]] = changestr("std::", given[pi], "")
    else if decl["defaults"]~hasIndex(params[pi]) then own[params[pi]] = self~substitute(decl["defaults"][params[pi]], own)
    else raise syntax 93.900 additional ("too few arguments for" node["name"] "- does not compile")
  end
  key = node["name"]"<"given~toString("L", ",")">"
  if self~globals~vars~hasIndex(key) then return self~globals~vars[key]
  self~staticDepth += 1; if self~staticDepth > 300 then raise syntax 93.900 additional ("template recursion without an end - refused")
  self~callDepth += 1; self~bindingStack[self~callDepth] = own
  if decl["init"] = .nil then raise syntax 93.900 additional ("the variable template" node["name"] "without a value - not supported yet")
  made = self~elementFrom(self~eval(decl["init"], self~globals, .nil), self~boundType(decl["type"]))
  self~callDepth -= 1; self~staticDepth -= 1
  made~initialized = 1; made~category = 0; made~temporary = 0; self~globals~vars[key] = made; self~globals~consts[key] = 1
  return made
::method virtualBases                      /* in the order in which the whole object builds them */
  numeric digits 40
  use strict arg className, found = (.array~new)
  if \self~virtualNames~hasIndex(" on") | \self~classes~hasIndex(className) then return found
  do base over self~classes[className]["bases"]
    self~virtualBases(base, found)
    if self~virtualNames~hasIndex(base) then if self~virtualNames[base] = 1, \found~hasItem(base) then found~append(base)
  end
  return found
::method isVirtualBase
  numeric digits 40
  use strict arg base
  if \self~virtualNames~hasIndex(base) then return 0
  return self~virtualNames[base] = 1
::method initialiseAll                     /* the constructor that the compiler makes up: when a part throws, what is ready ends */
  numeric digits 40
  use strict arg decl, object, bases, args
  signal on syntax name partThrows
  outer = object~built; mine = .array~new
  do oneBase over bases; self~initialise(oneBase, args, object); mine~append(oneBase); end
  do m over decl["members"]
    if m["node"] \= "field" | m["static"] = 1 then iterate
    if m["init"] \= .nil then self~memberInit(m, object)
    else do; type = self~boundType(m["type"]); if self~classes~hasIndex(type) then self~initialise(type, .array~new, object~fields[m["name"]]~value); end
    if object~fields~hasIndex(m["name"]), right(m["type"], 1) \= "&" then mine~append(object~fields[m["name"]])
  end
  object~built = outer
  return
  partThrows:
    if pos("CPP_THROW", condition("O")~message) = 0 then raise propagate
    thrown = self~pendingThrow; object~built = .array~new
    do bi = mine~items to 1 by -1
      if mine[bi]~isA(.CppValue) then self~endValue(mine[bi])
      else if self~classes~hasIndex(mine[bi]) then self~destroyObject(object, mine[bi])
    end
    self~pendingThrow = thrown
    raise syntax 93.900 additional ("CPP_THROW")
::method staticArray                       /* static constexpr int a[3] = {1, 2}; */
  numeric digits 40
  use strict arg field, type, init
  elem = left(type, length(type) - 2); many = self~eval(field["arraySize"], self~globals, .nil)~value; rows = .array~new
  many2 = 0; if field["arraySize2"] \= .nil then many2 = self~eval(field["arraySize2"], self~globals, .nil)~value
  do many
    if many2 = 0 then do; rows~append(self~defaultValue(elem)); iterate; end
    row = .array~new; do many2; row~append(self~defaultValue(left(elem, length(elem) - 2))); end
    rows~append(.CppValue~new(elem, row))
  end
  made = .CppValue~new(type, rows); self~arrayFrom(made, self~eval(self~asList(init), self~globals, .nil))
  return made
::method withDeduced                       /* W c(2.5) is W<double> c(2.5) */
  numeric digits 40
  use strict arg name, args
  if \self~classes~hasIndex(name) then return name
  decl = self~classes[name]; if \decl["templateParams"]~isA(.Array) then return name
  params = decl["templateParams"]; if params~items = 0 then return name
  if self~callDepth > 0 then do; around = self~bindingStack[self~callDepth]; if around \= .nil then if around~hasIndex(params[1]) then return name; end        /* inside of its own members */
  if self~givenBindings \= .nil then return name
  do ai = 1 to args~items; if \args~hasIndex(ai) then return name; end
  if args~items = 1, args[1]~value~isA(.CppObject) then if left(args[1]~value~className, length(name) + 1) == name"<" then return args[1]~value~className
  lists = .array~new; fields = .array~new; ctors = 0
  do m over decl["members"]
    if m["node"] = "ctor" then do
      ctors += 1; if m["params"]~items < args~items | m~hasIndex("templateParams") then iterate
      fits = 1; do pi = args~items + 1 to m["params"]~items; if m["params"][pi]["default"] = .nil then fits = 0; end
      if fits then lists~append(m["params"])
    end
    if m["node"] = "field", m["static"] \= 1 then fields~append(.CppDir~of("type", m["type"], "name", m["name"], "default", .nil, "const", 0, "sizeName", ""))
  end
  if ctors = 0, fields~items >= args~items then lists~append(fields)
  best = .nil; high = -1000
  do list over lists
    score = self~fitness(list, args)
    if score > high then do; high = score; best = list; end
  end
  if best = .nil then return name
  kept = self~pendingTemplateArgs; self~pendingTemplateArgs = .nil; self~pendingBindings = .nil
  defaults = decl["templateDefaults"]; if defaults = .nil then defaults = .directory~new
  self~bindTemplate(.CppDir~of("templateParams", params, "params", best, "templateDefaults", defaults), args); own = self~pendingBindings; self~pendingBindings = .nil; self~pendingTemplateArgs = kept
  if own = .nil then return name
  text = ""
  do param over params; if \own~hasIndex(param) then return name; if left(own[param], 1) = "?" then return name; text ||= "," || changestr("std::", own[param], ""); end
  return name"<"substr(text, 2)">"
::method valueInitAny
  numeric digits 40
  use strict arg type
  made = self~defaultValue(type); self~zeroAll(made); made~initialized = 1
  return made
::method refPart                           /* a part of a pair or a tuple: a reference is the thing itself */
  numeric digits 40
  use strict arg cell, type
  if right(type, 1) = "&" then return self~bound(cell)
  return self~elementFrom(self~named(cell), type)
::method templateConversion                /* template <int G> operator Fix<G>() const */
  numeric digits 40
  use strict arg cell, type
  do current over self~lineage(cell~value~className)
    if \self~classes~hasIndex(current) then iterate
    do m over self~classes[current]["members"]
      if m["node"] \= "method" then iterate
      if left(m["name"], 9) \= "operator " | \m~hasIndex("templateParams") then iterate
      own = .directory~new; pattern = substr(m["name"], 10)
      if m["templateParams"]~hasItem(pattern) then own[pattern] = type; else self~deduce(pattern, type, m["templateParams"], own)
      all = 1; do param over m["templateParams"]; if \own~hasIndex(param) then all = 0; end
      if \all then iterate
      given = .array~new; do param over m["templateParams"]; given~append(own[param]); end
      self~pendingTemplateArgs = given; self~pendingFor = m["name"]; made = self~invoke(m, .array~new, cell~value); self~pendingTemplateArgs = .nil
      return made
    end
  end
  return .nil
::method canThrow                          /* what noexcept(..) asks: 1, 0, or .nil where it is not known */
  numeric digits 40
  use strict arg node, scope, thisObject
  if \node~isA(.Directory) then return 0
  kind = node["node"]; parts = .array~new
  select
    when wordpos(kind, "literal name this lambda sizeof") > 0 then return 0
    when kind = "new" | kind = "newarray" then return 1
    when kind = "cast" then do; if self~classes~hasIndex(self~boundType(node["type"])) then return .nil; parts~append(node["operand"]); end
    when wordpos(kind, "unary binary postfix assign index member ternary") > 0 then do
      do key over .array~of("left", "right", "operand", "object", "index", "cond", "then", "else"); if node~hasIndex(key) then if node[key]~isA(.Directory) then parts~append(node[key]); end
      if kind \= "member", kind \= "ternary" then do one over parts
        type = self~typeOf(one, scope, thisObject); if type = "" then return .nil
        if \self~isNumber(.CppValue~new(type, 0)), right(type, 1) \= "*", right(type, 2) \= "[]" then return .nil
      end
    end
    when kind = "call" then do
      callee = node["callee"]; parts~appendAll(node["args"]); decl = .nil
      if callee["node"] = "name" then do
        key = callee["name"] || "/" || node["args"]~items
        if self~functions~hasIndex(key) then do; if self~functions[key]~items > 1 then return .nil; decl = self~functions[key][1]; end
        else if wordpos(callee["name"], "std::move std::forward std::addressof") > 0 then decl = .CppDir~of("noexcept", 1)
        else return .nil
      end
      else if callee["node"] = "member" then do
        type = strip(self~typeOf(callee["object"], scope, thisObject), "T", "*"); parts~append(callee["object"])
        if self~classes~hasIndex(type) then do; self~asking = 1; decl = self~findMethod(type, callee["member"], node["args"]~items); self~asking = 0; end
        else if pos("<", type) > 0 | type = "string" then do
          if wordpos(callee["member"], "size empty begin end cbegin cend rbegin rend capacity data c_str length clear") > 0 then decl = .CppDir~of("noexcept", 1)
          else if wordpos(callee["member"], "push_back emplace_back at insert reserve resize append substr") > 0 then decl = .CppDir~of("noexcept", 0)
        end
      end
      if decl = .nil then return .nil
      if decl["noexcept"] = 2 then return .nil
      if decl["noexcept"] \= 1 then return 1
      if decl~hasIndex("params") then do p over decl["params"]; type = p["type"]; if right(type, 1) \= "&", \self~isNumber(.CppValue~new(type, 0)), right(type, 1) \= "*" then return .nil; end
    end
    otherwise return .nil
  end
  worst = 0; do one over parts; answer = self~canThrow(one, scope, thisObject); if answer = .nil then return .nil; if answer then worst = 1; end
  return worst
::method cellOf
  numeric digits 40
  use strict arg name, scope, thisObject
  at = self~placeOf(name, scope, thisObject)
  if at = .nil then return .nil
  return at["holder"][at["key"]]
::method readable                          /* the cell of a name, if it may be read now */
  numeric digits 40
  use strict arg value, name, node, field = 0                  /* a member lives as long as its object */
  if self~modifiedNames~hasIndex(name) then raise syntax 93.900 additional ("unsequenced read of modified" name "- UB refused")
  if value~partial then raise syntax 93.900 additional ("partially initialized read of" name "- UB refused")
  if value~expired, \field then raise syntax 93.900 additional ("expired cell read - UB refused")
  if \value~initialized then raise syntax 93.900 additional ("uninitialized read of" name "- UB refused")
  if self~recording then do
    readLine = self~currentLine
    if node~hasIndex("line") then readLine = node["line"]
    self~readLedger~append(.CppDir~of("step", self~steps, "where", name, "line", readLine, "value", value~shown))
  end
  return value
::method arrowed                           /* what x-> means where x has an operator-> */
  numeric digits 40
  use strict arg node, object
  if \node~hasIndex("arrow") then return object
  if \node["arrow"] then return object
  do while object~value~isA(.CppObject), right(object~type, 1) \= "*"
    m = self~findMethod(object~value~className, "operator->", 0)
    if m = .nil then return object
    object = self~invoke(m, .array~new, object~value)
  end
  return object
::method defineEnum
  numeric digits 40
  use strict arg decl, target, prefix, scope
  known = .CppScope~new(scope); last = -1; type = decl["name"]
  if type \= "int" then do; self~enumTypes[type] = decl["under"]; if prefix \= "" then self~typeSpaces[type] = prefix; end
  do entry over decl["values"]
    if entry["expr"] = .nil then last += 1
    else do
      made = self~eval(entry["expr"], known, .nil)
      if \datatype(made~value, "W") then raise syntax 93.900 additional ("the value of the enumerator" entry["name"] "is not a whole constant - refused")
      last = made~value
    end
    known~define(entry["name"], .CppValue~new(type, last))
    if \decl["scoped"] then target~define(prefix || entry["name"], .CppValue~new(type, last))
    if type \= "int" then do
      target~define(prefix || type || "::" || entry["name"], .CppValue~new(type, last))
      if prefix \= "" then target~define(type || "::" || entry["name"], .CppValue~new(type, last))
    end
  end
::method evalFold
  numeric digits 40
  use strict arg node, scope, thisObject
  names = .directory~new; count = 0
  if self~hasPack(node["left"], scope) then pack = node["left"]; else pack = node["right"]
  self~packNames(pack, scope, names)
  if names~items = 0 then raise syntax 93.900 additional ("... without a pack - refused")
  do packName over names; count = names[packName]~value~items; end
  other = .nil; if node["left"] \= .nil, node["right"] \= .nil then other = node["right"]; if other == pack then other = node["left"]
  op = node["op"]; forward = node["style"] = "left" | (other \= .nil & other == node["left"])
  steps = .array~new                                                             /* the operands, as they are read */
  if other \= .nil, forward then steps~append(0)
  do pi = 1 to count; steps~append(pi); end
  if other \= .nil, \forward then steps~append(0)
  if steps~items = 0 then select
    when op = "&&" then return .CppValue~new("bool", 1)
    when op = "||" then return .CppValue~new("bool", 0)
    when op = "," then return .CppValue~new("void", 0)
    otherwise raise syntax 93.900 additional ("a fold of" op "over nothing - does not compile")
  end
  cells = .array~new
  do which over steps
    self~modifiedNames = .directory~new
    if which = 0 then cell = self~eval(other, scope, thisObject)
    else do
      inner = .CppScope~new(scope)
      do packName over names; inner~vars[packName] = names[packName]~value[which]; inner~refs[packName] = 1; end
      cell = self~withPacked(pack, inner, thisObject, names, which)
    end
    if op = "&&" | op = "||" then do
      truth = self~truthOf(cell)
      if truth = (op = "||") then return .CppValue~new("bool", truth)
      cells = .array~of(.CppValue~new("bool", truth)); iterate
    end
    if forward, op \= ",", cells~items > 0 then cells = .array~of(self~combine(op, cells[1], cell, scope, thisObject))
    else if op = "," then cells = .array~of(cell)
    else cells~append(cell)
  end
  made = cells[cells~items]
  do ci = cells~items - 1 to 1 by -1; made = self~combine(op, cells[ci], made, scope, thisObject); end
  return made
::method hasPack
  numeric digits 40
  use strict arg node, scope
  if node = .nil then return 0
  names = .directory~new; self~packNames(node, scope, names)
  return names~items > 0
::method combine
  numeric digits 40
  use strict arg op, a, b, scope, thisObject
  return self~evalBinary(.CppDir~of("node", "binary", "op", op, "left", .CppDir~of("node", "cell", "cell", a), "right", .CppDir~of("node", "cell", "cell", b)), scope, thisObject)
::method roundBinary
  use strict arg x, bits = 53
  return cppNearest(x, bits)
::method convert
  expose classes
  use strict arg value, type
  numeric digits 40
  type = self~boundType(type)
  if value~type = "designated" then return self~elementFrom(value, type)
  if left(type, 5) = "auto*" then type = value~type
  if value~type = "initlist", value~value~isA(.Array) then if value~value~items = 0, \self~classes~hasIndex(type), type \= "initlist", left(type, 16) \= "initializer_list" then return self~defaultValue(type)
  if left(type, 9) = "duration<" then return self~toDuration(value, type, 0)
  if wordpos(changestr("std::", type, ""), "true_type false_type") > 0, value~value~isA(.CppObject) then return .CppValue~new(changestr("std::", type, ""), changestr("std::", type, "") = "true_type")
  if type = "string", value~isLiteral = 1 then return .CppValue~new("string", value~value)          /* a std::string is no literal */
  if left(type, 6) = "tuple<", type \= value~type then return self~tupleFrom(value, type)
  if left(type, 5) = "pair<", value~value~isA(.CppObject) | value~type = "initlist" then return self~elementFrom(value, type)
  if type = "string", value~type = "char[]" then return .CppValue~new("string", value~toString)
  if type = "string_view", wordpos(value~type, "char* char[] string string_view") > 0 then return self~viewOf(value)
  if type = "string", value~type = "char*" then do
    if value~value = .nil then raise syntax 93.900 additional ("std::string from a null pointer - UB refused")
    return .CppValue~new("string", value~toString)
  end
  if right(type, 1) = "*", value~type = "string" then do
    charCells = .array~new
    do ci = 1 to length(value~value)
      charCells~append(.CppValue~new("char", self~signedByte(substr(value~value, ci, 1))))
    end
    charCells~append(.CppValue~new("char", 0))
    return .CppValue~new(type, .CppDir~of("holder", charCells, "key", 1))
  end
  if right(type, 1) = "*", value~type \= type, value~value~isA(.Array) | value~value~isA(.Directory) then do; there = self~rawCells(value, type); if there \= .nil then return there; end
  if right(type, 1) = "*", right(value~type, 2) = "[]", value~value~isA(.Array) then ,
    return .CppValue~new(type, .CppDir~of("holder", value~value, "key", 1))
  if left(type, 7) = "vector<", (value~type = "pair" | value~type = "initlist") then do
    if value~value~isA(.CppObject) then given = .array~of(value~value~fields["first"], value~value~fields["second"]); else given = value~value
    made = .array~new; do item over given; made~append(self~elementFrom(item, self~elementType(type))); end
    return .CppValue~new(type, made)
  end
  if classes~hasIndex(type), value~type = "pair", self~hasConstructor(type) then return self~braced(type, .array~of(value~value~fields["first"], value~value~fields["second"]))
  if classes~hasIndex(type), value~type = "pair" then do
    return self~aggregateOf(type, .array~of(value~value~fields["first"], value~value~fields["second"]))
  end
  if classes~hasIndex(type), value~type = "initlist" then do
    if self~hasConstructor(type) then return self~braced(type, value~value)
    return self~aggregateOf(type, value~value)
  end
  if classes~hasIndex(type), value~value~isA(.CppObject) then do
    if pos("<", type) > 0, pos("<", value~value~className) > 0, \self~classIsA(value~value~className, type) then if self~wholeName(value~value~className) \== self~wholeName(type) then do
      m = self~templateConversion(value, self~wholeName(type)); if m \= .nil then return m                    /* Fix<8> to Fix<4> */
    end
    m = .nil; if \self~classIsA(value~value~className, type), self~classes~hasIndex(value~value~className) then m = self~findMethod(value~value~className, "operator" type, 0)
    if m \= .nil then return self~invoke(m, .array~new, value~value)
    if self~classIsA(value~value~className, type) | self~hasConstructor(type) then return self~construct(type, .array~of(value))
    from = self~wholeName(value~value~className); into = self~wholeName(type)
    if from \== into, pos("<", from) > 0, pos("<", into) > 0 then do                                /* Fix<8> to Fix<4>: by an operator that is a template */
      raise syntax 93.900 additional ("no conversion from" from "to" into "- does not compile")
    end
    if self~classes~hasIndex(value~value~className), left(type, pos("<", type"<") - 1) \= left(value~value~className, pos("<", value~value~className"<") - 1) then raise syntax 93.900 additional ("no conversion from" value~value~className "to" type "- does not compile")
    copied = .CppObject~new(type)
    do m over classes[type]["members"]
      if m["node"] = "field", value~value~fields~hasIndex(m["name"]) then do
        copied~fields[m["name"]] = value~value~fields[m["name"]]~copy
        copied~fields[m["name"]]~initialized = 1
      end
    end
    return .CppValue~new(type, copied)
  end
  if value = .nil then return self~defaultValue(type)
  if right(type, 1) = "*", value~type = "nullptr" then return .CppValue~new(type, .nil)
  if right(type, 1) = "*", datatype(value~value, "N"), value~value = 0 then return .CppValue~new(type, .nil)
  if left(type, 7) = "atomic<" then return .CppValue~new(type, self~convert(value, self~elementType(type))~value)
  if left(type, 9) = "function<" then return .CppValue~new(type, value)
  if left(type, 11) = "functionptr", value~type = "lambda" then return value
  if left(type, 11) = "functionptr", right(type, 1) \= "*" then do
    if pos(":", type) > 0, value~type = "functionptr" then do
      expectedSig = substr(type, pos(":", type) + 1)
      fnValueName = value~value
      if fnValueName~isA(.Directory) then fnValueName = fnValueName["name"]
      do key over self~functions
        parse var key fnName "/" .
        if fnName = fnValueName then do
          fnDecl = self~functions[key][1]
          if fnDecl["params"]~items >= 1, fnDecl["params"][1]["type"] \= expectedSig then ,
            return .CppValue~new("functionptr", .CppDir~of("name", fnValueName, "sigMismatch", expectedSig))
        end
      end
    end
    if value~value~isA(.Directory) then return .CppValue~new("functionptr", value~value["name"])
    return value
  end
  if left(type, 8) = "variant<" then do
    if left(value~type, 8) = "variant<" then do
      if value~category = 2 then return .CppValue~new(type, self~place(self~movedView(value~value), "auto"))
      return .CppValue~new(type, self~place(self~named(value~value), "auto"))
    end
    return .CppValue~new(type, self~chosen(value, type))
  end
  if value~type = "initlist" then if value~value~items = 0 then if wordpos(left(changestr("std::", type, ""), pos("<", changestr("std::", type, "")"<") - 1), self~FUNCTORS) > 0 then return self~defaultValue(type)
  if type = "any" then return .CppValue~new(type, self~store(value, "auto"))
  if classes~hasIndex(type), \value~value~isA(.CppObject), self~hasConstructor(type) then return self~construct(type, .array~of(value))
  if left(type, 5) = "span<" then return .CppValue~new(type, value~value)
  if self~isSmart(type), \self~isSmart(value~type), left(value~type, 9) \= "weak_ptr<" then do          /* the pointer gets an owner */
    if value~value = .nil | \value~value~isA(.Directory) then return .CppValue~new(type, .nil)
    return self~owned(.CppValue~new(type, .CppDir~of("holder", value~value["holder"], "key", value~value["key"], "refcount", .array~of(1))))
  end
  if left(type, 9) = "weak_ptr<" then return .CppValue~new(type, value~value)
  if left(type, 9) = "expected<" then return .CppValue~new(type, self~store(value, "auto"))
  if left(type, 9) = "optional<" then do
    if value~value = .nil then return .CppValue~new(type, .nil)
    if self~isBox(value~type), value~type \= "any" then return self~place(value, type)
    return .CppValue~new(type, self~store(value, self~elementType(type)))
  end
  if type = "auto" | type = value~type then return value~copy
  if right(type, 1) = "*", value~value~isA(.Directory) then do
    baseType = left(type, length(type) - 1)
    if classes~hasIndex(baseType), value~type = "void*" then do
      fake = .CppDir~of("node", "sizeof", "type", baseType)
      structSize = self~eval(fake, self~globals, .nil)~value
      count = max(1, trunc(value~value["holder"]~items / structSize))
      cells = .array~new
      do ci = 1 to count
        cells~append(self~construct(baseType, .array~new))
      end
      return .CppValue~new(type, .CppDir~of("holder", cells, "key", 1, "heapId", value~value["heapId"]))
    end
    if baseType = "unsigned char" | baseType = "char" then do
      ref = .CppDir~of("holder", value~value["holder"], "key", value~value["key"], "bytePointer", 1)
      if value~value~hasIndex("allocBytes") then ref["allocBytes"] = value~value["allocBytes"]
      if value~value~hasIndex("effective") then ref["effective"] = value~value["effective"]
      return .CppValue~new(type, ref)
    end
    if value~value~hasIndex("allocBytes"), datatype(value~value["key"], "N") then do
      byteOffset = value~value["key"] - 1
      elemSize = 8
      if baseType = "int" | baseType = "unsigned" | baseType = "float" then elemSize = 4
      if baseType = "short" then elemSize = 2
      if byteOffset // elemSize \= 0 then ,
        raise syntax 93.900 additional ("misaligned" type "pointer - UB refused")
    end
    ref = .CppDir~of("holder", value~value["holder"], "key", value~value["key"], "effective", baseType)
    if value~value~hasIndex("effective") then ref["effective"] = value~value["effective"]
    else if \value~value["holder"]~isA(.Array) then ref["effective"] = value~value["holder"][value~value["key"]]~type
    if value~value~hasIndex("allocBytes") then ref["allocBytes"] = value~value["allocBytes"]
    if value~value~hasIndex("heapId") then ref["heapId"] = value~value["heapId"]
    return .CppValue~new(type, ref)
  end
  if value~value~isA(.CppObject), wordpos(type, "bool int long double float float80 char unsigned string size_t") > 0 then do
    m = self~findMethod(value~value~className, "operator" type, 0)
    if m \= .nil then return self~invoke(m, .array~new, value~value)
    if self~classes~hasIndex(value~value~className) then do
      through = self~plainOf(value, 0); if through \= .nil then if \through~value~isA(.CppObject) then return self~convert(through, type)
      if type = "bool" then do; truth = self~truthAbove(value~value~className); if truth \= .nil then return .CppValue~new("bool", truth~value \= 0); end
      raise syntax 93.900 additional ("class" value~value~className "has no operator" type "- refused")
    end
  end
  if value~value~isA(.CppObject) then return value
  if value~value~isA(.Directory) then do
    if type = "bool" then return .CppValue~new("bool", 1)
    return value
  end
  if cppWidth(value~type) > 0, wordpos(type, "char short int long unsigned size_t") > 0 | wordpos(word(type, 1), "signed unsigned long") > 0 then do
    if \self~fitsWhole(value~value, type) then raise syntax 93.900 additional (value~type cppGeneral(value~value, 6) "does not fit" type "- UB refused")
  end
  if type = "char" | type = "unsigned char" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 256) * 256
    if wrapped < 0 then wrapped += 256
    if type = "char", wrapped >= 128 then wrapped -= 256
    return .CppValue~new(type, wrapped)
  end
  if type = "unsigned short" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 65536) * 65536
    if wrapped < 0 then wrapped += 65536
    return .CppValue~new("unsigned short", wrapped)
  end
  if type = "signed char" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 256) * 256
    if wrapped < 0 then wrapped += 256
    if wrapped >= 128 then wrapped -= 256
    return .CppValue~new("signed char", wrapped)
  end
  if type = "short" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 65536) * 65536
    if wrapped < 0 then wrapped += 65536
    if wrapped >= 32768 then wrapped -= 65536
    return .CppValue~new("short", wrapped)
  end
  if type = "unsigned" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 4294967296) * 4294967296
    if wrapped < 0 then wrapped += 4294967296
    return .CppValue~new("unsigned", wrapped)
  end
  if type = "unsigned long" | type = "size_t" then do
    numeric digits 40
    raw = value~value
    if value~type = "char", \datatype(raw, "N") then raw = c2d(raw)
    wrapped = trunc(raw) - trunc(trunc(raw) / 18446744073709551616) * 18446744073709551616
    if wrapped < 0 then wrapped += 18446744073709551616
    return .CppValue~new("unsigned long", wrapped)
  end
  if type = "int" | type = "long" | type = "long long" then do
    numeric digits 40
    raw = value~value
    if value~type = "char", \datatype(raw, "N") then raw = c2d(raw)
    if type = "int" then do
      wrapped = trunc(raw) - trunc(trunc(raw) / 4294967296) * 4294967296
      if wrapped >= 2147483648 then wrapped -= 4294967296
      if wrapped < -2147483648 then wrapped += 4294967296
      return .CppValue~new("int", wrapped)
    end
    wrapped = trunc(raw) - trunc(trunc(raw) / 18446744073709551616) * 18446744073709551616
    if wrapped >= 9223372036854775808 then wrapped -= 18446744073709551616
    if wrapped < -9223372036854775808 then wrapped += 18446744073709551616
    return .CppValue~new(type, wrapped)
  end
  if cppWidth(type) > 0 then do
    raw = value~value; if value~type = "char", \datatype(raw, "N") then raw = c2d(raw)
    return .CppValue~new(type, cppNearest(raw, cppWidth(type)))
  end
  if type = "bool" then return .CppValue~new("bool", value~truthy)
  if type = "string" | type = "string_view" then do
    if value~value~isA(.CppObject) | value~value~isA(.Array) | value~value~isA(.Directory), wordpos(value~type, "char* char[] string string_view") = 0 then raise syntax 93.900 additional ("a" type "from a" value~type "- does not compile")
    return .CppValue~new(type, value~toString)
  end
  if type = "char" | type = "signed char" | type = "unsigned char" then do
    numeric digits 40
    if datatype(value~value, "N") then code = trunc(value~value)
    else code = c2d(left(value~value, 1))
    code = code // 256
    if code < 0 then code += 256
    if type \= "unsigned char", code >= 128 then code -= 256
    return .CppValue~new(type, code)
  end
  return value
::method rangeItems
  numeric digits 40
  use strict arg first, last
  if first~type = ".iterator" then do
    items = .array~new
    do ri = first~value["key"] to last~value["key"] - 1
      items~append(first~value["holder"][ri])
    end
    return items
  end
  return first~value
::method callFunction
  expose functions dummyApi sinks
  numeric digits 40
  use strict arg name, args, thisObject
  whole = left(name, 2) = "::"; if whole then name = substr(name, 3)
  if \whole, pos("::", name) = 0, self~currentNamespace~string \== "" then if functions~hasIndex(name || "/" || args~items) then do                              /* n::f() hides f() inside of n */
    via = self~freeFunction(name, args); if via \== "" then name = via
  end
  if self~pendingTemplateArgs \= .nil then if substr(name, lastpos(":", name) + 1) \== self~pendingFor then self~pendingTemplateArgs = .nil
  if \functions~hasIndex(name || "/" || args~items) then do
    space = self~currentNamespace; if space = .nil then space = ""
    if pos("::", name) > 0 then do while space \= ""
      if functions~hasIndex(space || name || "/" || args~items) then do; name = space || name; leave; end
      space = left(space, length(space) - 2); cut = lastpos("::", space); if cut = 0 then space = ""; else space = left(space, cut + 1)
    end
    if pos("::", name) = 0 then do; via = self~freeFunction(name, args); if via \= "" then name = via; end
    if self~usedNames~hasIndex(name) then name = self~usedNames[name]
    else do space over self~usedSpaces; if functions~hasIndex(space || "::" || name || "/" || args~items) then do; name = space || "::" || name; leave; end; end
  end
  key = name || "/" || args~items
  if sinks~hasIndex(name) then do
    sink = sinks[name]
    if args~items >= sink["arg"], args[sink["arg"]]~tainted then ,
      raise syntax 93.900 additional ("tainted input reached" sink["kind"] "sink" name "- injection refused")
  end
  if dummyApi~hasIndex(key) then do
    dummy = dummyApi[key]
    if dummy = "FAIL" then raise syntax 93.900 additional ("dummy API failure injected:" name)
    return dummy
  end
  if functions~hasIndex(key) then do
    decl = functions[key][1]
    bestScore = -999; refusedBy = 0
    do candidate over functions[key]
      if self~pendingTemplateArgs \= .nil, \candidate~hasIndex("templateParams") then do; if functions[key]~items = 1 then raise syntax 93.900 additional (name || "<..> is no template - does not compile"); iterate; end
      if functions[key]~items = 1 then score = self~fitness(candidate["params"], args); else score = self~fitOf(candidate, candidate["params"], args)
      if candidate["requires"]~isA(.Array) then do
        if score <= -100000 then do; refusedBy += 1; iterate; end
        if functions[key]~items = 1 then if \self~constraintsHold(candidate, args) then do; refusedBy += 1; iterate; end
        score += 0.1 * candidate["requires"]~items                              /* the more constrained one */
      end
      if score > bestScore then do
        bestScore = score
        decl = candidate
      end
    end
    if refusedBy = functions[key]~items then raise syntax 93.900 additional ("no" name "whose constraints hold for these arguments - does not compile")
    self~bindTemplate(decl, args)
    return self~invoke(decl, args, .nil)
  end
  do fnKey over functions
    do candidate over functions[fnKey]
      if candidate["name"] = name, candidate["params"]~items >= args~items then do
        defaultsOk = 1
        do pi = args~items + 1 to candidate["params"]~items
          if candidate["params"][pi]["default"] = .nil then defaultsOk = 0
        end
        if defaultsOk then do; self~bindTemplate(candidate, args); return self~invoke(candidate, args, .nil); end
      end
    end
  end
  /* try std:: prefix variants */
  key2 = "std::" || key
  if functions~hasIndex(key2) then return self~invoke(functions[key2][1], args, .nil)
  do fkey over functions
    parse var fkey fnName "/" .
    if fnName = name then do
      decl = functions[fkey][1]
      do p over decl["params"]
        if p["type"] = "pack", decl["params"]~items - 1 <= args~items then do; self~bindTemplate(decl, args); return self~invoke(decl, args, .nil); end
      end
    end
  end
  if name = "iota" | name = "std::iota", args~items = 3, args[1]~type = ".iterator" then do
    nextValue = args[3]~value; holder = args[1]~value["holder"]
    do ii = args[1]~value["key"] to args[2]~value["key"] - 1
      holder[ii]~value = nextValue; holder[ii]~initialized = 1; nextValue += 1
    end
    return .CppValue~new("void", 0)
  end
  if pos("iota", name) > 0 then do
    iotaItems = .array~new
    iotaEnd = args[1]~value + 100
    if args~items > 1 then iotaEnd = args[2]~value
    do iv = args[1]~value to iotaEnd - 1
      iotaItems~append(.CppValue~new("int", iv))
    end
    return .CppValue~new("vector<int>", iotaItems)
  end
  given = self~fromLibrary(name, args); if given \= .nil then return given
  raise syntax 93.900 additional ("undefined function" name "with" args~items "args - linker error, but readable")
::method invoke
  expose globals methodStack callDepth
  numeric digits 40
  use strict arg decl, args, thisObject
  callDepth += 1
  if callDepth > 500 then raise syntax 93.900 additional ("stack overflow - recursion depth refused")
  if decl~hasIndex("templateParams"), decl["node"] \= "function" then do
    kept = self~pendingBindings; self~pendingBindings = .nil
    self~bindTemplate(decl, args)
    if kept \= .nil then do; if self~pendingBindings = .nil then self~pendingBindings = kept; else do key over kept; if \self~pendingBindings~hasIndex(key) then self~pendingBindings[key] = kept[key]; end; end
  end
  if decl~hasIndex("type"), decl["type"] = "decltype(auto)" then do; keeps = self~keepsReference(decl); decl = decl~copy; decl["type"] = keeps; end
  bindingsNow = self~pendingBindings
  ofObject = .nil
  if thisObject~isA(.CppObject) then do
    ofObject = thisObject~typeBindings
    if decl~hasIndex("owner"), decl["owner"] \== thisObject~className, self~classes~hasIndex(decl["owner"]) then ofObject = self~bindingsOf(thisObject, decl["owner"])
  end
  if bindingsNow = .nil then bindingsNow = ofObject
  else if ofObject \= .nil then do key over ofObject
    if \bindingsNow~hasIndex(key) then bindingsNow[key] = ofObject[key]
  end
  self~bindingStack[callDepth] = bindingsNow
  self~pendingBindings = .nil
  methodStack~append(decl["name"])
  if decl~hasIndex("closure") then scope = .CppScope~new(decl["closure"]); else scope = .CppScope~new(globals)
  if decl~hasIndex("valuePack") then do
    values = .array~new; if bindingsNow \= .nil then if bindingsNow~hasIndex("pack" decl["valuePack"]) then do one over bindingsNow["pack" decl["valuePack"]]; values~append(.CppValue~new(word("int size_t", 1 + (one > 2147483647)), one)); end
    scope~define(decl["valuePack"], .CppValue~new("pack", values))
  end
  self~frameScopes~append(.CppDir~of("function", decl["name"], "scope", scope))
  params = decl["params"]
  savedReturnType = self~returnType; savedReturnName = self~returnName; savedFriend = self~friendNow
  if \decl~hasIndex("closure") then self~friendNow = decl["friendOf"]
  self~returnType = "void"; self~returnName = ""
  later = 0; if decl~hasIndex("type") then do; later = pos("decltype#", decl["type"]) > 0; if \later then self~returnType = self~boundType(decl["type"]); end
  if decl~hasIndex("type"), right(decl["type"], 1) \= "&" then self~returnName = self~builtInPlace(decl)
  do i = 1 to params~items
    p = params[i]
    if i <= args~items then value = args[i]
    else if p["default"] \= .nil then value = self~eval(p["default"], scope, thisObject)
    else value = self~defaultValue(p["type"])
    if pos("initializer_list<", p["type"]) > 0 then if value~type = "initlist" | value~type = "pair" then value = self~elementFrom(value, strip(strip(p["type"], "T", "&")))
    if p["type"] = "explicitthis" then value = .CppValue~new("object", thisObject)
    else if p["type"] = "pack" then do
      pack = .array~new
      do ai = i to args~items
        if right(p["packOf"]~string, 1) = "&" then pack~append(self~boundAs(args[ai], "auto&")); else pack~append(self~place(args[ai], "auto"))
      end
      value = .CppValue~new("pack", pack)
    end
    else if right(p["type"], 1) = "*" then value = self~convert(value, p["type"])
    else if value~braced = 2, value~type = "initlist" then nop                   /* an initializer_list is passed without its elements */
    else if right(p["type"], 1) \= "&" then do
      if value~type = "initlist" | value~braced = 1, pos("<", p["type"]) > 0 then do; want = self~boundType(p["type"]); if \self~classes~hasIndex(left(want, pos("<", want"<") - 1)), left(changestr("std::", want, ""), 17) \= "initializer_list<" then do; value = self~elementFrom(value, want); value~category = 1; end; end
      if right(value~type, 2) = "[]", right(p["type"], 1) \= "]" then do; value = self~decayed(value); if self~boundType(p["type"]) = value~type then p = p~copy~~put("auto", "type"); end
      value = self~place(value, p["type"])
      if self~owns(value) then do        /* g++ and clang++ end it with the caller's full expression */
        value~temporary = 1; self~temps~append(value)
      end
    end
    else value = self~boundAs(value, p["type"])
    if p["name"] \= "" then scope~define(p["name"], value)
    if p["name"] \= "" then do; if p["const"] = 1 then scope~consts[p["name"]] = 1; if p["pointsConst"] = 1 then scope~consts["*" || p["name"]] = 1; end
    if p["name"] \= "", right(p["type"], 1) = "&" then scope~refs[p["name"]] = strip(strip(p["type"], "T", "&"))
  end
  if decl["node"] = "ctor", thisObject \= .nil then do
    own = decl["name"]; bases = .array~new
    if self~classes~hasIndex(own) then bases = self~classes[own]["bases"]
    delegated = 0
    if decl~hasIndex("initList") then do initItem over decl["initList"]; if initItem["field"] = own then delegated = 1; end
    thisObject~built = .array~new
    if self~virtualNames~hasIndex(" on") then do                                   /* the whole object builds its virtual bases, first of all */
      plain = .array~new; do baseName over bases; if \self~isVirtualBase(baseName) then plain~append(baseName); end
      if own == thisObject~className then bases = self~virtualBases(own)~~appendAll(plain); else bases = plain
    end
    if \delegated then do baseName over bases
      baseItem = .nil
      if decl~hasIndex("initList") then do initItem over decl["initList"]; if initItem["field"] = baseName then baseItem = initItem; end
      if \self~classes~hasIndex(baseName) then do                                    /* std::runtime_error("..") keeps its text */
        if baseItem \= .nil then do
          told = self~evalArgs(self~flatArgs(baseItem["expr"]), scope, thisObject)
          if told~items > 0 then thisObject~fields["message"] = .CppValue~new("string", told[1]~toString)
        end
        iterate
      end
      baseArgs = .array~new; if baseItem \= .nil then baseArgs = self~evalArgs(self~flatArgs(baseItem["expr"]), scope, thisObject)
      ready = thisObject~built                                    /* the constructor of the base keeps its own list */
      self~initialise(baseName, baseArgs, thisObject)
      thisObject~built = ready; thisObject~built~append(baseName)
    end
    itemFor = .directory~new
    if decl~hasIndex("initList") then do initItem over decl["initList"]; itemFor[initItem["field"]] = initItem; end
    order = .array~new
    if delegated then order~append(own)
    else if self~classes~hasIndex(own) then do m over self~classes[own]["members"]
      if m["node"] = "field", \(m~hasIndex("static") & m["static"]) then order~append(m["name"])
    end
    memberMark = self~temps~items
    do field over order
      self~modifiedNames = .directory~new             /* each is a full expression */
      if \itemFor~hasIndex(field) then do
        type = self~fieldType(own, field); given = .nil
        do m over self~classes[own]["members"]; if m["node"] = "field", m["name"] = field, m["init"] \= .nil then given = m; end
        if given \= .nil then self~memberInit(given, thisObject)
        else if self~classes~hasIndex(type) then self~initialise(type, .array~new, thisObject~fields[field]~value)
        if right(type, 1) \= "&" then thisObject~built~append(thisObject~fields[field])
        iterate
      end
      initItem = itemFor[field]
      itemArgs = self~evalArgs(self~flatArgs(initItem["expr"]), scope, thisObject)
      if field = own then do; self~initialise(own, itemArgs, thisObject); iterate; end
      type = self~fieldType(own, field)
      whole = self~boundType(type); if left(whole, 5) = "std::" then whole = substr(whole, 6)
      select
        when right(type, 1) = "&" | type = "" then if type = "" then made = itemArgs[1]~copy; else made = self~memberValue(itemArgs[1], type)
        when self~classes~hasIndex(type) then do
          if itemArgs~items = 1, itemArgs[1]~value~isA(.CppObject) then made = self~place(itemArgs[1], type)
          else if initItem["braces"] = 1, self~hasConstructor(type) then made = self~braced(type, itemArgs)
          else if initItem["braces"] = 1, itemArgs~items > 0 then made = self~aggregateOf(type, itemArgs)
          else if itemArgs~items = 0 then made = self~valueInit(type)
          else made = self~construct(type, itemArgs)
        end
        when right(type, 2) = "[]", type \= "functionptr[]" then do
          made = thisObject~fields[field]; given = .CppValue~new("initlist", itemArgs); if itemArgs~items = 1 then if self~isText(itemArgs[1]) then given = itemArgs[1]
          self~arrayFrom(made, given)
        end
        when itemArgs~items = 0 then made = self~defaultValue(type)
        when initItem["braces"] = 1, (pos("<", whole) > 0 & pos("*", whole) = 0) | whole = "string", itemArgs~items > 1 | itemArgs[1]~type \= whole then do
          given = .CppValue~new("initlist", itemArgs); made = self~elementFrom(given, whole)
        end
        when itemArgs~items > 1 then made = self~builtWith(whole, itemArgs)
        when wordpos(left(whole, pos("<", whole"<") - 1), "vector deque list stringstream ostringstream istringstream priority_queue bitset") > 0, itemArgs[1]~type \= whole then made = self~builtWith(whole, itemArgs)
        otherwise made = self~memberValue(itemArgs[1], type)
      end
      thisObject~fields[field] = made
      made~initialized = 1
      if right(type, 1) \= "&" then thisObject~built~append(made)
      self~endTemporaries(memberMark)
    end
  end
  if decl~hasIndex("initList") then self~modifiedNames = .directory~new
  savedGenerator = self~generatorValues
  self~generatorValues = .array~new
  savedNamespace = self~currentNamespace
  savedDtorClass = self~currentDtorClass
  if decl~hasIndex("namespace") then self~currentNamespace = decl["namespace"]
  savedPhase = self~phaseObject
  if (decl["node"] = "dtor" | decl["node"] = "ctor"), decl~hasIndex("name") then do; self~currentDtorClass = decl["name"]; self~phaseObject = thisObject; end
  else if \(thisObject == self~phaseObject) then do; self~currentDtorClass = .nil; self~phaseObject = .nil; end
  savedPreserve = self~preserveReturn
  self~preserveReturn = decl~hasIndex("type") & right(decl["type"], 1) = "&"
  savedConst = self~thisConst; if decl["node"] \= "function" then self~thisConst = (decl["const"] = 1); else if \decl~hasIndex("closure") then self~thisConst = 0
  if later then self~returnType = self~boundType(self~withTypes(decl["type"], scope, thisObject))         /* -> decltype(a + b) */
  signal = self~execBlock(decl["body"], scope, thisObject)
  self~thisConst = savedConst
  gives = self~returnType; if \decl~hasIndex("type") then gives = "void"
  self~returnType = savedReturnType; self~returnName = savedReturnName; self~friendNow = savedFriend
  self~currentNamespace = savedNamespace
  self~currentDtorClass = savedDtorClass
  self~phaseObject = savedPhase
  self~preserveReturn = savedPreserve
  yielded = self~generatorValues
  self~generatorValues = savedGenerator
  if pos("generator<", decl["type"]) > 0 then return .CppValue~new(decl["type"], yielded)
  self~frameScopes~delete(self~frameScopes~items)
  if signal["kind"] = "throw" then do
    /* propagate as Rexx condition carrying value in message for main,
       but try/catch inside functions already handled it; rethrow via
       a directory signal stored on engine for caller frames */
    self~pendingThrow = signal["value"]
    methodStack~delete(methodStack~items)
    callDepth -= 1
    raise syntax 93.900 additional ("CPP_THROW")
  end
  methodStack~delete(methodStack~items)
  callDepth -= 1
  if signal["kind"] = "return" then do
    if decl~hasIndex("type"), right(decl["type"], 1) = "&", signal["value"] \= .nil, signal["value"]~dangling then ,
      raise syntax 93.900 additional ("dangling reference return - UB refused")
    if decl~hasIndex("type"), signal["value"] \= .nil, signal["value"]~type = "initlist" | (signal["value"]~type = "pair" & (left(gives, 5) = "pair<" | left(gives, 4) \= "pair")), gives \= "auto" then ,
      return self~fresh(self~elementFrom(signal["value"], gives))
    if decl~hasIndex("type"), right(decl["type"], 1) = "&", signal["value"] \= .nil then return signal["value"]
    if decl~hasIndex("type"), signal["value"] \= .nil then do
      given = signal["value"]
      if given~category = 1, self~owns(given) | given~value~isA(.CppObject) then return self~fresh(given)
      given = self~convert(given, gives)
      if self~owns(given) | given~value~isA(.CppObject) then return self~fresh(given)
      return given
    end
    if signal["value"] = .nil then return self~defaultValue(gives)
    return signal["value"]
  end
  if decl~hasIndex("type"), decl["type"] \= "void", decl["type"] \= "auto", decl["name"] \= "main" then ,
    raise syntax 93.900 additional ("missing return in" decl["name"] "- undefined behaviour refused")
  if decl~hasIndex("type") then return self~defaultValue(gives)
  return .CppValue~new("void", 0)
::method execTry
  numeric digits 40
  use strict arg stmt, scope, thisObject
  depthAtTry = self~callDepth
  methodsAtTry = self~methodStack~items
  framesAtTry = self~frameScopes~items
  returnTypeAtTry = self~returnType; returnNameAtTry = self~returnName; spaceAtTry = self~currentNamespace; dtorAtTry = self~currentDtorClass; phaseAtTry = self~phaseObject
  constAtTry = self~thisConst; preserveAtTry = self~preserveReturn; yieldedAtTry = self~generatorValues; friendAtTry = self~friendNow
  signal on syntax name cppThrowCaught
  signal = self~execBlock(stmt["body"], scope, thisObject)
  signal off syntax
  if signal["kind"] = "throw" then return self~dispatchCatch(stmt, signal, scope, thisObject)
  return signal
  cppThrowCaught:
  if pos("CPP_THROW", condition("O")~message) = 0 then raise propagate
  self~callDepth = depthAtTry
  self~returnType = returnTypeAtTry; self~returnName = returnNameAtTry; self~currentNamespace = spaceAtTry; self~currentDtorClass = dtorAtTry; self~phaseObject = phaseAtTry
  self~thisConst = constAtTry; self~preserveReturn = preserveAtTry; self~generatorValues = yieldedAtTry; self~friendNow = friendAtTry
  do while self~methodStack~items > methodsAtTry
    self~methodStack~delete(self~methodStack~items)
  end
  do while self~frameScopes~items > framesAtTry
    self~frameScopes~delete(self~frameScopes~items)
  end
  signal = .CppDir~of("kind", "throw", "value", self~pendingThrow)
  return self~dispatchCatch(stmt, signal, scope, thisObject)
::method catches                           /* does this catch take that value? */
  numeric digits 40
  use strict arg wanted, value
  if wanted = "..." then return 1
  kind = value~type; if left(wanted, 6) = "const " then wanted = substr(wanted, 7)
  if kind = "string", left(value~value, 5) = "std::" then kind = value~value            /* thrown by the interpreter */
  if left(wanted, 5) = "std::" then wanted = substr(wanted, 6)
  if kind = "string", pos("injected fault", value~value) > 0 then return wordpos(wanted, "exception string") > 0
  do forever
    if left(kind, 5) = "std::" then kind = substr(kind, 6)
    if kind = wanted then return 1
    if self~classes~hasIndex(kind) then kind = self~classes[kind]["base"]
    else select
      when wordpos(kind, "out_of_range invalid_argument length_error domain_error future_error") > 0 then kind = "logic_error"
      when wordpos(kind, "range_error overflow_error underflow_error system_error") > 0 then kind = "runtime_error"
      when wordpos(kind, "logic_error runtime_error bad_alloc bad_cast bad_optional_access bad_variant_access bad_function_call bad_any_cast bad_typeid") > 0 then kind = "exception"
      otherwise return 0
    end
    if kind = "" then return 0
  end
::method dispatchCatch
  numeric digits 40
  use strict arg stmt, signal, scope, thisObject
  do c over stmt["catches"]
    catchTypeClean = space(translate(c["type"], "", "&*"), 0)
    matched = self~catches(catchTypeClean, signal["value"])
    if matched then do
      self~unwinding = 0; self~currentException = signal["value"]
      child = .CppScope~new(scope)
      thrown = signal["value"]
      byValue = right(strip(c["type"]), 1) \= "&" & thrown~value~isA(.CppObject) & self~classes~hasIndex(catchTypeClean)
      if c["name"] \= "" then do
        if byValue then child~define(c["name"], self~place(thrown, catchTypeClean))
        else child~define(c["name"], thrown)
      end
      signal on syntax name handlerThrows
      signal = self~execBlock(c["body"], child, thisObject)
      signal off syntax
      if byValue, c["name"] \= "" then self~endValue(child~vars[c["name"]])
      if \(signal["kind"] = "throw" & signal["value"] == thrown) then self~endValue(thrown)      /* the exception object ends with its handler */
      return signal
    end
  end
  return signal
  handlerThrows:
    if pos("CPP_THROW", condition("O")~message) = 0 then raise propagate
    if byValue, c["name"] \= "" then self~endValue(child~vars[c["name"]])
    if \(self~pendingThrow == thrown) then self~endValue(thrown)
    raise syntax 93.900 additional ("CPP_THROW")
::method isReference                       /* does it name something that lives elsewhere? */
  numeric digits 40
  use strict arg node
  if node = .nil then return 0
  if wordpos(node["node"], "name member index unary assign") > 0 then return 1
  if node["node"] \= "call" then return 0
  if node["callee"]["node"] = "member" then return 1
  if node["callee"]["node"] \= "name" then return 0
  key = node["callee"]["name"] || "/" || node["args"]~items
  if self~functions~hasIndex(key) then return right(self~functions[key][1]["type"], 1) = "&"
  return 0
::method elementType                       /* vector<pair<int,int>> has pair<int,int> */
  numeric digits 40
  use strict arg type
  if pos("<", type) = 0 then return "int"
  type = substr(type, pos("<", type) + 1)
  return strip(left(type, lastpos(">", type) - 1))
::method buildVector                       /* n items, n of one kind, a range, or a copy */
  numeric digits 40
  use strict arg type, args
  if args~items = 2 then if args[1]~value~isA(.CppObject), args[2]~value~isA(.CppObject) then if args[1]~value~className = args[2]~value~className, self~findMethod(args[1]~value~className, "operator++", 0) \= .nil then do
    cells = self~walked(args[1], args[2], self~globals, .nil)
    args = .array~of(.CppValue~new(".iterator", .CppDir~of("holder", cells, "key", 1)), .CppValue~new(".iterator", .CppDir~of("holder", cells, "key", cells~items + 1)))
  end
  items = .array~new; elem = self~elementType(type)
  if args~items = 0 then return .CppValue~new(type, items)
  if args~items = 2, \args[1]~value~isA(.CppValue) then do; if right(args[1]~type, 1) = "*" | right(args[1]~type, 2) = "[]" then do; args[1] = self~asIterator(args[1]); args[2] = self~asIterator(args[2]); end; end
  first = args[1]
  if first~value~isA(.Array) then return self~place(first, type)
  if first~value~isA(.Directory), args~items > 1 then do
    if args[2]~value~isA(.Directory) then do i = first~value["key"] to args[2]~value["key"] - 1; items~append(self~elementFrom(self~named(first~value["holder"][i]), elem)); end
    return .CppValue~new(type, items)
  end
  do first~value
    if args~items > 1 then items~append(self~place(self~named(args[2]), elem)); else items~append(self~defaultValue(elem))
  end
  return .CppValue~new(type, items)
::method mapPairs                          /* a map as pairs, in the order of its keys; second is the value itself */
  numeric digits 40
  use strict arg object
  if left(object~type, 9) = "multimap<" then return object~value
  if object~inOrder~isA(.Array), object~inOrder~items = object~value~items then do
    fresh = 1
    do pairCell over object~inOrder
      half = pairCell~value~fields; k = pairCell~keyCells
      if \object~value~hasIndex(k) then do; fresh = 0; leave; end
      if object~value[k] \== half["second"] then do; fresh = 0; leave; end
    end
    if fresh then return object~inOrder
  end
  object~inOrder = self~pairsInOrder(object)
  return object~inOrder
::method pairsInOrder
  numeric digits 40
  use strict arg object
  keyType = substr(object~type, pos("<", object~type) + 1); if pos(",", keyType) > 0 then keyType = left(keyType, pos(",", keyType) - 1); else keyType = "int"
  if left(object~type, 4) = "map<" | left(object~type, 14) = "unordered_map<" then do
    keyType = self~keyTypeOf(object)
    if self~classes~hasIndex(keyType) then return self~pairsByCell(object)
    if left(object~type, 4) = "map<" then if self~customOrder(object) then return self~pairsByCell(object)
    if left(object~type, 4) = "map<", wordpos(keyType, "double float float80") > 0 then raise syntax 93.900 additional ("the order of a map with a key of type" keyType "- not supported yet")
    if pos("<", keyType) > 0 then return self~pairsByCell(object)
  end
  keys = object~value~allIndexes; words = wordpos(keyType, "string char string_view") > 0
  if left(object~type, 4) = "map<" | left(object~type, 9) = "flat_map<" then do i = 2 to keys~items
    k = keys[i]; j = i - 1
    do while j >= 1
      if words then after = keys[j] >> k
      else if datatype(k, "N"), datatype(keys[j], "N") then after = keys[j] > k
      else after = keys[j] >> k
      if \after then leave
      keys[j + 1] = keys[j]; j -= 1
    end
    keys[j + 1] = k
  end
  if left(object~type, 4) = "map<" then do
    compare = self~orderOf(object, 3)
    if compare \= .nil then do
      if compare~type \= "comparator" then raise syntax 93.900 additional ("a map with a comparison of its own - not supported yet")
      turned = .array~new; do ki = keys~items to 1 by -1; turned~append(keys[ki]); end; keys = turned
    end
  end
  pairs = .array~new
  do k over keys
    p = .CppObject~new("pair"); p~fields["second"] = object~value[k]
    if words | \datatype(k, "N") then p~fields["first"] = .CppValue~new("string", k); else p~fields["first"] = .CppValue~new(keyType, k)
    if keyType = "char" then p~fields["first"] = .CppValue~new("char", c2d(k))
    made = .CppValue~new("pair", p); made~keyCells = k; pairs~append(made)
  end
  return pairs
::method locks                             /* w.lock() gives an owner more */
  numeric digits 40
  use strict arg node
  if node["node"] \= "call" then return 0
  if node["callee"]["node"] \= "member" then return 0
  return node["callee"]["member"] = "lock"
::method classStatic                       /* C::v and F<N-1>::v, given their value inside the class */
  numeric digits 40
  use strict arg name, node, scope
  cut = lastpos("::", name); className = left(name, cut - 1); member = substr(name, cut + 2)
  if \self~classes~hasIndex(className) then return .nil
  if \node~hasIndex("templateArgs"), self~globals~vars~hasIndex(name) then return .nil      /* defined outside: that one */
  inner = .CppScope~new(self~globals); values = .array~new
  if node~hasIndex("templateArgs") then values = self~templateArgsOf(node["templateArgs"], scope, .nil)
  if values~items > 0 then do
    special = className"<"values~toString("L", ",")">"
    if self~classes~hasIndex(special) then className = special
    else if self~classes[className]~hasIndex("templateParams") then do ti = 1 to min(values~items, self~classes[className]["templateParams"]~items)
      if datatype(values[ti], "N") then inner~define(self~classes[className]["templateParams"][ti], .CppValue~new("int", values[ti]))
    end
  end
  do m over self~classes[className]["members"]
    if m["node"] = "field", m["name"] = member, m["init"] \= .nil, (m~hasIndex("static") & m["static"]) then do
      self~staticDepth += 1
      if self~staticDepth > 300 then raise syntax 93.900 additional ("template recursion without an end - refused")
      if right(m["type"], 2) = "[]", m["type"] \= "functionptr[]", m~hasIndex("arraySize") then made = self~staticArray(m, self~boundType(m["type"]), m["init"])
      else made = self~convert(self~eval(m["init"], inner, .nil), m["type"]); self~staticDepth -= 1
      return made
    end
  end
  return .nil
::method destroyObject                     /* its destructor, its members backwards, then the base */
  numeric digits 40
  use strict arg object, dtorClass = (object~className)
  whole = (dtorClass = object~className)
  if object~className = "pair", \self~classes~hasIndex("pair") then do half over .array~of("second", "first"); if object~fields~hasIndex(half) then self~endValue(object~fields[half]); end
  from = dtorClass
  do dtorClass over self~lineage(dtorClass, 1)
    if \self~classes~hasIndex(dtorClass) then iterate
    if \whole, dtorClass \== from then if self~isVirtualBase(dtorClass) then iterate                  /* the whole object ends those */
    decl = self~classes[dtorClass]
    do m over decl["members"]
      if m["node"] = "dtor" then self~invoke(m, .array~new, object)
    end
    do mi = decl["members"]~items to 1 by -1
      m = decl["members"][mi]
      if m["node"] = "field", right(m["type"], 1) \= "&", \(m~hasIndex("static") & m["static"]), decl["kind"] \= "union" then ,
        if object~fields~hasIndex(m["name"]) then self~endValue(object~fields[m["name"]])
    end
  end
  if whole then object~ended = 1
::method endValue                          /* a variable, member or element goes */
  numeric digits 40
  use strict arg cell
  if cell~isA(.CppView) then return 0
  if \cell~isA(.CppValue) then return
  if left(cell~type, 9) = "weak_ptr<" then return
  if cell~type = "lock" then do; do m over cell~value["mutexes"]; m~value["locked"] = 0; end; cell~value["mutexes"] = .array~new; return; end
  if cell~value~isA(.CppObject) then do
    if cell~value~className = "pair", \self~classes~hasIndex("pair") then do
      do half over .array~of("second", "first"); if cell~value~fields~hasIndex(half) then self~endValue(cell~value~fields[half]); end
      return
    end
    self~destroyObject(cell~value); return
  end
  if cell~value~isA(.CppValue), left(cell~type, 9) = "optional<" | left(cell~type, 8) = "variant<" | cell~type = "any" then do; self~endValue(cell~value); return; end
  if cell~value~isA(.Directory), left(cell~type, 4) = "map<" then do
    pairs = self~mapPairs(cell)                              /* libstdc++ frees its tree from the greatest key down */
    do pi = pairs~items to 1 by -1; self~endValue(pairs[pi]~value~fields["second"]); end
    return
  end
  if cell~value~isA(.CppValue), left(cell~type, 9) = "function<" then do; self~endValue(cell~value); return; end
  if cell~type = "lambda", cell~value~isA(.Directory), cell~value~hasIndex("ownCaptures") then do
    owned = cell~value["ownCaptures"]
    do oi = owned~items to 1 by -1; self~endValue(owned[oi]); end
    return
  end
  if left(cell~type, 11) = "shared_ptr<" | left(cell~type, 11) = "unique_ptr<" then do; self~releaseSmart(cell); return; end
  if cell~value~isA(.Array) then do
    if left(cell~type, 5) = "span<" | cell~value~items = 0 then return
    first = cell~value[1]; if \first~isA(.CppValue) then return; if first~isA(.CppView) then return
    if \(first~value~isA(.CppObject) | first~value~isA(.Array) | first~value~isA(.Directory)) then return
    if left(cell~type, 7) = "vector<" | left(cell~type, 6) = "deque<" | left(cell~type, 5) = "list<" then do i = 1 to cell~value~items; self~endValue(cell~value[i]); end
    else do i = cell~value~items to 1 by -1; self~endValue(cell~value[i]); end
  end
::method vectorRoom                        /* room for so many: when they do not fit, it moves */
  numeric digits 40
  use strict arg object, wanted, exact = 0
  if left(object~type, 7) \= "vector<" then return
  have = max(object~capacity, object~value~items)
  if wanted <= have then do; object~capacity = have; return; end
  self~vectorMove(object)
  if exact then object~capacity = wanted; else object~capacity = max(wanted, 2 * object~value~items)
::method vectorMove                        /* new cells; the old array keeps the old ones, expired, for all who still point there */
  numeric digits 40
  use strict arg object
  old = object~value; new = .array~new; elemType = self~elementType(object~type)
  if \self~classes~hasIndex(elemType) then do
    do cell over old; new~append(cell~copy); end
    do cell over old; cell~expired = 1; end
    object~value = new
    return
  end
  /* a move that cannot throw is used, and each old one ends at once; otherwise all are copied first */
  moves = self~movesSafely(elemType, 1); oneByOne = self~movesSafely(elemType, 0)
  do cell over old
    if moves then new~append(self~construct(elemType, .array~of(self~movedView(cell))))
    else new~append(self~construct(elemType, .array~of(cell)))
    if oneByOne then do; self~endValue(cell); cell~expired = 1; end
  end
  if \oneByOne then do cell over old; self~endValue(cell); cell~expired = 1; end
  object~value = new
::method echoDestroy                       /* the destructor of a copy that goes, where what it owns lives on */
  numeric digits 40
  use strict arg cell
  if \cell~value~isA(.CppObject) then return
  gone = cell~copy
  do name over gone~value~fields
    f = gone~value~fields[name]
    if f~isA(.CppValue), pos("_ptr<", f~type) > 0 then f~value = .nil
  end
  self~destroyObject(gone~value)
::method releaseSmart                      /* a smart pointer lets go; the last one destroys */
  numeric digits 40
  use strict arg cell
  if left(cell~type, 11) \= "shared_ptr<" & left(cell~type, 11) \= "unique_ptr<" then return
  if \cell~value~isA(.Directory) then return
  if \cell~value~hasIndex("holder") then return
  if \cell~value["holder"]~isA(.Array) then return
  if cell~value~hasIndex("refcount"), cell~value["refcount"]~isA(.Array) then do
    cell~value["refcount"][1] -= 1
    if cell~value["refcount"][1] > 0 then return
  end
  key = cell~value["key"]
  if \datatype(key, "W") then return
  if key < 1 | key > cell~value["holder"]~items then return
  if self~ownDeleter(cell) then return
  target = cell~value["holder"][key]
  if target~value~isA(.CppObject) then self~destroyObject(target~value)
::method movedFrom                         /* std::move(x), or nothing */
  numeric digits 40
  use strict arg node
  if node["node"] \= "call" then return .nil
  if node["callee"]["node"] \= "name" then return .nil
  if wordpos(node["callee"]["name"], "move std::move") = 0 | node["args"]~items \= 1 then return .nil
  return node["args"][1]
::method execBlock
  numeric digits 40
  use strict arg block, scope, thisObject
  child = .CppScope~new(scope)
  fnNow = "main"
  if self~methodStack~items > 0 then fnNow = self~methodStack[self~methodStack~items]
  self~activeScopes~append(.CppDir~of("function", fnNow, "scope", child, "depth", self~frameScopes~items))
  signal = .CppDir~of("kind", "normal")
  blockMark = self~temps~items
  signal on syntax name blockThrow
  pc = 1
  do while pc <= block["stmts"]~items
    stmt = block["stmts"][pc]
    signal = self~exec(stmt, child, thisObject)
    if signal["kind"] = "goto" then do
      found = 0
      do i = 1 to block["stmts"]~items
        if block["stmts"][i]["node"] = "label", block["stmts"][i]["label"] = signal["label"] then do
          pc = i + 1
          found = 1
          leave
        end
      end
      if \found then return signal
      signal = .CppDir~of("kind", "normal")
      iterate
    end
    if signal["kind"] \= "normal" then leave
    pc += 1
  end
  if signal["kind"] = "return" then do
    returned = signal["value"]                          /* what is returned is moved out, and does not end here */
    returnIsLocal = 0
    do localName over child~vars
      localCell = child~vars[localName]
      if localCell~isA(.CppValue), localCell == signal["value"], \localCell~isStatic, \child~refs~hasIndex(localName) then returnIsLocal = 1
    end
    if self~preserveReturn then nop
    else if returned~category = 1 then returnIsLocal = 0                 /* already an object of its own */
    else if \signal["value"]~value~isA(.CppObject) then signal["value"] = signal["value"]~copy
    else if returnIsLocal then signal["value"] = signal["value"]~copy
    if returnIsLocal then signal["value"]~dangling = 1
  end
  if signal["kind"] \= "return" then returned = .nil
  orderedNames = child~order
  do oi = orderedNames~items to 1 by -1
    name = orderedNames[oi]
    if child~refs~hasIndex(name) then iterate
    cell = child~vars[name]
    if cell~isA(.CppValue) then if cell~isStatic then iterate
    if returned \= .nil, returned~isA(.CppValue), returned~category = 1, cell == returned then iterate
    if cell~isA(.CppValue) then do
      if right(cell~type, 2) = "[]", \cell~isStatic then do
        do elem over cell~value
          elem~expired = 1
          if elem~value~isA(.Array) then do
            do subElem over elem~value
              subElem~expired = 1
            end
          end
          if elem~value~isA(.CppObject) then do
            self~expireFields(elem~value)
          end
        end
      end
      if cell~value~isA(.CppObject) then do
        self~expireFields(cell~value)
        if right(cell~type, 2) = "[]" then do
          do elem over cell~value
            elem~expired = 1
          end
        end
        self~destroyObject(cell~value)
      end
      if \cell~value~isA(.CppObject), \cell~isStatic, \(signal["kind"] = "return" & cell == returned) then self~endValue(cell)
      aliasElsewhere = 0
      parentScope = scope
      do while parentScope \= .nil
        do parentName over parentScope~vars
          if parentScope~vars[parentName] == cell then aliasElsewhere = 1
        end
        parentScope = parentScope~parent
      end
      if \cell~isStatic, \aliasElsewhere then cell~expired = 1
    end
  end
  self~activeScopes~delete(self~activeScopes~items)
  return signal
  blockThrow:
    self~activeScopes~delete(self~activeScopes~items)
    throwMessage = condition("O")~message
    if pos("CPP_THROW", throwMessage) = 0 then raise propagate
    self~endTemporaries(blockMark)
    do li = child~order~items to 1 by -1
      localName = child~order[li]
      if child~refs~hasIndex(localName) then iterate
      localCell = child~vars[localName]
      if localCell~isA(.CppValue), \localCell~isStatic then do
        self~endValue(localCell)
        if localCell~value~isA(.CppObject) then localCell~expired = 1
      end
    end
    raise syntax 93.900 additional ("CPP_THROW")
::method exec                              /* temporaries end with the statement that made them */
  numeric digits 40
  use strict arg stmt, scope, thisObject
  mark = self~temps~items
  signal = self~execStatement(stmt, scope, thisObject)
  if self~temps~items > mark then self~endTemporaries(mark)
  return signal
::method condition                         /* the value of a condition; its temporaries end before what follows */
  numeric digits 40
  use strict arg node, scope, thisObject
  mark = self~temps~items
  self~modifiedNames = .directory~new
  truth = self~truthOf(self~eval(node, scope, thisObject))
  if self~temps~items > mark then self~endTemporaries(mark)
  return truth
::method execStatement
  expose steps stepLimit trace traceEnabled faultAtStep faultKind output currentLine
  numeric digits 40
  use strict arg stmt, scope, thisObject
  steps += 1
  if stmt~hasIndex("line") then currentLine = stmt["line"]
  if self~recording then do
    writerNow = "main"
    if self~methodStack~items > 0 then writerNow = self~methodStack[self~methodStack~items]
    self~snapshots~append(.CppDir~of("step", steps, "node", stmt["node"], "line", currentLine, -
      "function", writerNow, "variables", self~snapshotVariables(scope, writerNow), -
      "frames", self~snapshotFrames, "outputLength", length(output)))
    do overrideKey over self~overrides
      parse var overrideKey overrideStep ":" restKey
      overrideFunction = ""
      overrideName = restKey
      if pos(":", restKey) > 0 then parse var restKey overrideFunction ":" overrideName
      if overrideStep = steps then do
        if overrideFunction \= "", overrideFunction \= writerNow then ,
          raise syntax 93.900 additional ("override refused: function" overrideFunction "not live at step" steps)
        existingCell = scope~lookup(overrideName)
        if existingCell = .nil then ,
          raise syntax 93.900 additional ("override refused: variable" overrideName "not live at step" steps)
        overrideValue = self~overrides[overrideKey]
        if wordpos(existingCell~type, "int long short unsigned double float float80") > 0, \datatype(overrideValue, "N") then ,
          raise syntax 93.900 additional ("override refused: value" overrideValue "does not fit" existingCell~type overrideName)
        if existingCell~type = "int", datatype(overrideValue, "N"), (overrideValue > 2147483647 | overrideValue < -2147483648) then ,
          raise syntax 93.900 additional ("override refused: value" overrideValue "does not fit int" overrideName)
        if existingCell~type = "short", datatype(overrideValue, "N"), (overrideValue > 32767 | overrideValue < -32768) then ,
          raise syntax 93.900 additional ("override refused: value" overrideValue "does not fit short" overrideName)
        if existingCell~type = "unsigned", datatype(overrideValue, "N"), (overrideValue < 0 | overrideValue > 4294967295) then ,
          raise syntax 93.900 additional ("override refused: value" overrideValue "does not fit unsigned" overrideName)
        oldText = existingCell~toString
        existingCell~value = overrideValue
        existingCell~initialized = 1
        self~recordWrite(overrideName, oldText, existingCell)
        self~writeLedger[self~writeLedger~items]["category"] = "EXTERNAL"
        self~writeLedger[self~writeLedger~items]["writer"] = "outside"
      end
    end
  end
  if self~stopAt = steps then raise syntax 93.900 additional ("CPP_STOP")
  self~modifiedNames = .directory~new
  if traceEnabled then trace~append(.CppDir~of("step", steps, "node", stmt["node"], "outputLength", length(output)))
  if faultAtStep = steps then do
    if faultKind = "throw" then return .CppDir~of("kind", "throw", "value", .CppValue~new("string", "injected fault at step" steps))
    if faultKind = "fail" then raise syntax 93.900 additional ("injected fault at step" steps)
  end
  if steps > stepLimit then raise syntax 93.900 additional ("step limit - infinite loop refused, not hung")
  select
    when stmt["node"] = "block" then do
      if stmt~hasIndex("sameScope"), stmt["sameScope"] then do
        signal = .CppDir~of("kind", "normal")
        do subStmt over stmt["stmts"]
          signal = self~exec(subStmt, scope, thisObject)
          if signal["kind"] \= "normal" then leave
        end
        return signal
      end
      return self~execBlock(stmt, scope, thisObject)
    end
    when stmt["node"] = "decl" then do
      if stmt["static"] = 1 then do
        staticKey = stmt~identityHash":"stmt["name"]
        if self~callDepth > 0 then if self~bindingStack[self~callDepth] \= .nil then do key over self~bindingStack[self~callDepth]~allIndexes~sort; staticKey ||= ";" || key"="self~bindingStack[self~callDepth][key]; end
        if self~statics~hasIndex(staticKey) then do
          scope~define(stmt["name"], self~statics[staticKey]); if stmt["const"] = 1 then scope~consts[stmt["name"]] = 1
          return .CppDir~of("kind", "normal")
        end
      end
      ownType = self~boundType(self~withTypes(stmt["type"], scope, thisObject))
      if ownType \== stmt["type"] then do; plain = stmt; stmt = .CppDir~of; do key over plain; stmt[key] = plain[key]; end; stmt["type"] = ownType; end
      if wordpos(stmt["type"], "vector deque list set multiset array optional pair tuple priority_queue") > 0 then if \self~classes~hasIndex(stmt["type"]) then stmt = self~withArguments(stmt, scope, thisObject)
      if stmt["init"]~isA(.Directory) then if stmt["init"]["node"] = "initlist" then do                    /* {x...}: its items, once and for all */
        packed = 0; do item over stmt["init"]["items"]; if item["node"] = "expand" then packed = 1; end
        if packed then do
          held = .array~new; do cell over self~evalArgs(stmt["init"]["items"], scope, thisObject); held~append(.CppDir~of("node", "cell", "cell", cell)); end
          plain = stmt; stmt = .CppDir~of; do key over plain; stmt[key] = plain[key]; end; stmt["init"] = .CppDir~of("node", "initlist", "items", held)
        end
      end
      value= .nil
      if stmt["ctorArgs"] \= .nil then do
        args = self~evalArgs(stmt["ctorArgs"], scope, thisObject)
        if stmt["type"] = "string_view" then do
          value = self~callNamed("std::string_view", args, thisObject)
          scope~define(stmt["name"], value); if stmt["const"] = 1 then do; scope~consts[stmt["name"]] = 1; value~isConst = 1; end
          return .CppDir~of("kind", "normal")
        end
        if wordpos(left(stmt["type"], pos("<", stmt["type"]"<") - 1), "set map multiset multimap priority_queue") > 0 then value = self~orderedFrom(stmt["type"], args)
        if value \= .nil then nop
        else if wordpos(left(stmt["type"], pos("<", stmt["type"]"<") - 1), "lock_guard unique_lock scoped_lock") > 0 then value = self~lockOf(args)
        else if stmt["type"] = "thread" then do
          value = self~threadFrom(args)
          self~writeLedger~append(.CppDir~of("id", 0, "step", self~steps, "writer", "main", "where", "thread:" || self~threadCount, "old", "", "new", "", "tainted", 0, "previousWriter", "", "category", "CREATE", "line", self~currentLine))
        end
        else if left(stmt["type"], 7) = "bitset<" then value = self~bitsetFrom(stmt["type"], args[1])
        else if left(stmt["type"], 7) = "atomic<" then value = self~convert(args[1], stmt["type"])
        else if left(stmt["type"], 8) = "complex<" then value = .CppValue~new(stmt["type"], args)
        else if left(stmt["type"], 7) = "mdspan<" then do
          mdData = args[1]
          mdCells = .nil
          if mdData~value~isA(.Directory) then mdCells = mdData~value["holder"]
          value = .CppValue~new(stmt["type"], .CppDir~of("cells", mdCells, "rows", args[2]~value, "cols", args[3]~value))
        end
        else if left(stmt["type"], 15) = "inplace_vector<" then do
          value = .CppValue~new(stmt["type"], .array~new)
        end
        else if stmt["type"] = "regex" then value = .CppValue~new("regex", args[1]~toString)
        else if stmt["type"] = "stringstream" | stmt["type"] = "ostringstream" | stmt["type"] = "istringstream" then do
          value = .CppValue~new("stringstream", args[1]~toString); self~streamOf(value)~begun = args[1]~toString \== ""
          if args~items > 1 then raise syntax 93.900 additional ("a stream with an open mode - not supported yet")
        end
        else if stmt["type"] = "string" then do
          if args~items >= 2, args[1]~type = ".iterator" then value = self~textOf(args[1], args[2])
          else if args~items >= 2 then value = self~textFrom(args)
          else value = self~place(args[1], "string")
        end
        else if stmt["type"] = "ofstream" | stmt["type"] = "ifstream" | stmt["type"] = "fstream" then do
          value = .CppValue~new(stmt["type"], args[1]~toString)
          if stmt["type"] = "ofstream" then self~dummyFiles[args[1]~toString] = ""
        end
        else if left(stmt["type"], 11) = "unique_ptr<" | left(stmt["type"], 11) = "shared_ptr<" then do
          value = self~smartFrom(stmt["type"], args)
        end
        else if left(stmt["type"], 7) = "vector<" | left(stmt["type"], 6) = "deque<" | left(stmt["type"], 5) = "list<" then do
          value = self~buildVector(stmt["type"], args)
        end
        else value = self~construct(stmt["type"], args)
      end
      else if pos("<", stmt["type"]) > 0, pos(right(stmt["type"], 1), "*&]") = 0, self~classes~hasIndex(left(stmt["type"], pos("<", stmt["type"]) - 1)) then do
        baseClass = left(stmt["type"], pos("<", stmt["type"]) - 1)
        if stmt["init"] = .nil then do
          self~givenBindings = self~classBindings(stmt["type"])
          value = self~construct(baseClass, .array~new)
          value~type = stmt["type"]
          value~value~typeBindings = self~classBindings(stmt["type"])
        end
        else do
          given = self~eval(stmt["init"], scope, thisObject)
          if stmt["init"]["node"] = "initlist", stmt["init"]["items"]~items = 0 then value = self~construct(stmt["type"], .array~new)
          else if given~value~isA(.CppObject), given~type \= "pair", left(given~value~className, pos("<", given~value~className"<") - 1) = baseClass then value = self~place(given, "auto")
          else value = self~elementFrom(given, stmt["type"])
        end
      end
      else if stmt["init"] \= .nil then do
        if left(stmt["type"], 11) = "functionptr" then do
          expectedSig = .nil
          if pos(":", stmt["type"]) > 0 then expectedSig = substr(stmt["type"], pos(":", stmt["type"]) + 1)
          initNode = stmt["init"]
          if initNode["node"] = "cast" then expectedSig = .nil
          if expectedSig \= .nil, initNode["node"] = "name" then do
            do key over self~functions
              parse var key fnName "/" .
              if fnName = initNode["name"] then do
                fnDecl = self~functions[key][1]
                if fnDecl["params"]~items >= 1, fnDecl["params"][1]["type"] \= expectedSig then ,
                  raise syntax 93.900 additional ("incompatible function pointer signature: expected" expectedSig "got" fnDecl["params"][1]["type"] "- refused")
              end
            end
          end
        end
        if stmt["init"]["node"] = "initlist", stmt["init"]["items"]~items = 2 | stmt["init"]["items"]~items = 1, wordpos(left(stmt["type"], pos("<", stmt["type"]"<") - 1), "vector deque list set multiset map multimap unordered_set unordered_map") > 0 then do
          pairOf = self~evalArgs(stmt["init"]["items"], scope, thisObject)                /* vector<T> v{first, last}; */
          if self~counted(stmt["type"], pairOf) then value = self~builtWith(stmt["type"], pairOf)
          else if pairOf~items = 2, pairOf[1]~type = ".iterator", pairOf[pairOf~items]~type = ".iterator", left(self~typeParts(stmt["type"])[1], 9) \= ".iterator" then value = self~builtWith(stmt["type"], pairOf)
          else do; plain = stmt; stmt = .CppDir~of; do key over plain; stmt[key] = plain[key]; end; held = .array~new; do cell over pairOf; held~append(.CppDir~of("node", "cell", "cell", cell)); end; stmt["init"] = .CppDir~of("node", "initlist", "items", held); end
        end
        if value \= .nil then nop
        else if stmt["init"]["node"] = "initlist", stmt["type"] = "string" then value = self~stringOf(self~evalArgs(stmt["init"]["items"], scope, thisObject))
        else if stmt["init"]["node"] = "initlist", stmt["type"] = "string_view" then value = self~callNamed("std::string_view", self~evalArgs(stmt["init"]["items"], scope, thisObject), thisObject)
        else if stmt["init"]["node"] = "initlist", wordpos(left(stmt["type"], pos("<", stmt["type"]"<") - 1), "array pair tuple duration multimap multiset") > 0 then value = self~elementFrom(self~eval(stmt["init"], scope, thisObject), stmt["type"])
        else if stmt["init"]["node"] = "initlist", (left(stmt["type"], 7) = "vector<" | left(stmt["type"], 15) = "inplace_vector<" | left(stmt["type"], 5) = "simd<" | left(stmt["type"], 6) = "deque<" | left(stmt["type"], 5) = "list<" | left(stmt["type"], 6) = "array<") then do
          items = .array~new; part = self~typeParts(stmt["type"])[1]; seen = 0; if left(stmt["type"], 6) \= "array<" then seen = self~watched(part)
          do itemNode over stmt["init"]["items"]
            cell = self~eval(itemNode, scope, thisObject)
            if seen then items~append(self~listedOne(cell, part, 1)); else items~append(self~elementFrom(cell, part))
          end
          if seen then do; made = .array~new; do cell over items; made~append(self~place(self~named(cell), part)); end; items = made; end
          if left(stmt["type"], 6) = "array<" then do
            arrayCount = self~typeParts(stmt["type"])[2]; if \datatype(arrayCount, "W") then raise syntax 93.900 additional ("the size" arrayCount "of an array is not known here - not supported yet")
            do while items~items < arrayCount
              items~append(self~defaultValue(self~typeParts(stmt["type"])[1]))
            end
          end
          value = .CppValue~new(stmt["type"], items)
        end
        else if stmt["init"]["node"] = "initlist" then do
          if self~hasConstructor(stmt["type"]) then do
            itemArgs = .array~new; do item over stmt["init"]["items"]; itemArgs~append(self~eval(item, scope, thisObject)); end
            value = self~braced(stmt["type"], itemArgs)
          end
          else if self~classes~hasIndex(stmt["type"]) then do
            given = .array~new; at = 1
            fieldNames = .array~new; do oneBase over self~classes[stmt["type"]]["bases"]; if self~classes~hasIndex(oneBase) then fieldNames~append(" "); end
            do m over self~classes[stmt["type"]]["members"]; if m["node"] = "field", m["static"] \= 1 then fieldNames~append(m["name"]); end
            do item over stmt["init"]["items"]
              what = item
              if item["node"] = "designated" then do; at = fieldNames~index(item["field"]); if at = .nil then raise syntax 93.900 additional ("no member" item["field"] "in" stmt["type"] "- does not compile"); what = item["expr"]; end
              given[at] = self~eval(what, scope, thisObject); at += 1
            end
            value = self~aggregateOf(stmt["type"], given)
          end
          else do
            items = .array~new
            do item over stmt["init"]["items"]
              items~append(self~eval(item, scope, thisObject))
            end
            if items~items = 0 then value = self~defaultValue(stmt["type"])
            else if left(stmt["type"], 7) = "atomic<" then value = self~convert(items[1], stmt["type"])
            else if left(stmt["type"], 7) = "bitset<" then value = self~bitsetFrom(stmt["type"], items[1])
            else if left(stmt["type"], 4) = "map<" | left(stmt["type"], 14) = "unordered_map<" then do
              value = self~containerFrom(items, stmt["type"])
            end
            else if left(stmt["type"], 14) = "unordered_set<" | left(stmt["type"], 4) = "set<" then do
              value = self~containerFrom(items, stmt["type"])
            end
            else if items~items = 0 then value = self~defaultValue(stmt["type"])
            else if items~items = 1, wordpos(stmt["type"], "int long double float float80 bool char unsigned short") > 0 then value = self~convert(items[1], stmt["type"])
            else value = .CppValue~new(stmt["type"], items)
          end
        end
        else if stmt["init"]["node"] = "arraysize" | stmt["init"]["node"] = "arrayinit" | stmt["init"]["node"] = "arraysize2" then do
          elemType = left(stmt["type"], length(stmt["type"]) - 2)
          if stmt["init"]["size"] \= .nil then size = self~eval(stmt["init"]["size"], scope, thisObject)~value
          else size = stmt["init"]["items"]~items
          items = .array~new
          do i = 1 to size
            if stmt["init"]["node"] = "arrayinit", i <= stmt["init"]["items"]~items then do
              itemNode = stmt["init"]["items"][i]
              if itemNode["node"] = "arrayinit", right(elemType, 2) \= "[]" then items~append(self~elementFrom(self~eval(self~asList(itemNode), scope, thisObject), elemType))
              else if itemNode["node"] = "arrayinit" then do
                sub = .array~new
                do subNode over itemNode["items"]
                  sub~append(self~convert(self~eval(subNode, scope, thisObject), left(elemType, length(elemType) - 2)))
                end
                if stmt["init"]~hasIndex("size2"), stmt["init"]["size2"] \= .nil then do
                  rowSize = self~eval(stmt["init"]["size2"], scope, thisObject)~value
                  do while sub~items < rowSize
                    sub~append(self~defaultValue(left(elemType, length(elemType) - 2)))
                  end
                end
                items~append(.CppValue~new(elemType, sub))
              end
              else items~append(self~place(self~eval(itemNode, scope, thisObject), elemType))
            end
            else if stmt["init"]["node"] = "arrayinit" then do
              if right(elemType, 2) = "[]", stmt["init"]~hasIndex("size2"), stmt["init"]["size2"] \= .nil then do
                rowSize = self~eval(stmt["init"]["size2"], scope, thisObject)~value
                sub = .array~new
                do rj = 1 to rowSize
                  sub~append(self~defaultValue(left(elemType, length(elemType) - 2)))
                end
                items~append(.CppValue~new(elemType, sub))
              end
              else do; if self~classes~hasIndex(elemType), \self~hasConstructor(elemType) then items~append(self~valueInit(elemType)); else items~append(self~defaultValue(elemType)); end
            end
            else do
              if right(elemType, 2) = "[]", stmt["init"]~hasIndex("size2") then do
                rowSize = self~eval(stmt["init"]["size2"], scope, thisObject)~value
                sub = .array~new
                do rj = 1 to rowSize
                  subElem = self~defaultInit(left(elemType, length(elemType) - 2))
                  subElem~initialized = 0
                  sub~append(subElem)
                end
                items~append(.CppValue~new(elemType, sub))
              end
              else do
                elem = self~defaultInit(elemType)
                if wordpos(elemType, "int long double float float80 bool char") > 0 then elem~initialized = 0
                items~append(elem)
              end
            end
          end
          value = .CppValue~new(stmt["type"], items)
        end
        else do
          if left(stmt["type"], 9) = "function<", stmt["init"]["node"] = "lambda" then do      /* it may call itself: [&f] */
            ahead = .CppValue~new(stmt["type"], .nil)
            scope~define(stmt["name"], ahead)
            ahead~value = self~place(self~eval(stmt["init"], scope, thisObject), stmt["type"])~value
            return .CppDir~of("kind", "normal")
          end
          initValue = self~eval(stmt["init"], scope, thisObject)
          if stmt["type"] = "string_view", initValue~type = "string", initValue~isLiteral \= 1 then if initValue~category = 1 | self~isRvalue(stmt["init"], initValue) then raise syntax 93.900 additional ("a std::string_view of a temporary string - UB refused")
          if stmt["type"] = "auto", right(initValue~type, 2) = "[]", initValue~value~isA(.Array) then initValue = self~decayed(initValue)
          if right(stmt["type"], 1) = "&" then do
            extended = (initValue~category = 1)                                  /* only a reference to the temporary itself keeps it alive */
            value = self~bound(initValue); wanted = strip(strip(stmt["type"], "T", "&"))
            if wanted \= "auto", self~isNumber(value), self~numberOf(wanted)~type \= "void", self~boundType(wanted) \= value~type, \self~sameNumber(self~boundType(wanted), value~type) then value = self~convert(value~copy, wanted)       /* const double& r = 1; */
            if extended then value~temporary = 0
            else if value~value~isA(.CppObject) | self~isSmart(value~type) then scope~refs[stmt["name"]] = strip(strip(stmt["type"], "T", "&"))
          end
          else value = self~place(initValue, stmt["type"])
        end
      end
      else do
        value = self~defaultInit(stmt["type"])
        if wordpos(stmt["type"], "int long double float float80 bool char size_t unsigned") > 0 then value~initialized = 0
      end
      if stmt~hasIndex("static"), stmt["static"] then do
        value~isStatic = 1
        value~initialized = 1
        if value~value~isA(.Array) then do
          do elem over value~value
            elem~initialized = 1
            elem~isStatic = 1
          end
        end
        self~statics[staticKey] = value; self~zeroed(value)
        self~lasting~append(value)
      end
      if stmt~hasIndex("const"), \(right(stmt["type"], 1) = "&" & self~isReference(stmt["init"])) then value~isConst = stmt["const"]
      scope~define(stmt["name"], value)
      if stmt["const"] = 1 then scope~consts[stmt["name"]] = 1
      if stmt["pointsConst"] = 1 then scope~consts["*" || stmt["name"]] = 1
      if right(stmt["type"], 1) = "&", self~isReference(stmt["init"]) then scope~refs[stmt["name"]] = strip(strip(left(stmt["type"], length(stmt["type"]) - 1), "T", "&"))
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "empty" then return .CppDir~of("kind", "normal")
    when stmt["node"] = "usespace" | stmt["node"] = "usename" | stmt["node"] = "localtype" then do
      decl = stmt; if stmt["node"] = "localtype" then decl = stmt["decl"]
      if decl["node"] = "class" then if self~classes~hasIndex(decl["name"]) then if self~classes[decl["name"]] == decl then return .CppDir~of("kind", "normal")
      self~registerDecl(decl, "")
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "enumdecl" then do
      self~defineEnum(stmt, scope, "", scope)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "structured" then do                                   /* one object of its own, or what & is bound to; the names are its parts */
      value = self~eval(stmt["init"], scope, thisObject)
      if stmt["how"] == "" then whole = self~wholeCopy(value)
      else do; whole = self~bound(value); if value~category = 1 then whole = self~wholeCopy(value); end
      parts = self~boundParts(whole, stmt["names"]~items)
      if stmt["how"] == "" | value~category = 1 | whole \== self~bound(value) then scope~define(" bound" stmt~identityHash, whole)      /* it ends with the scope */
      do i = 1 to parts~items
        name = stmt["names"][i]; cat = parts[i]~category
        scope~define(name, parts[i]); scope~refs[name] = "auto"; if stmt["const"] = 1 then scope~consts[name] = 1
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "goto" then return .CppDir~of("kind", "goto", "label", stmt["label"])
    when stmt["node"] = "label" then return .CppDir~of("kind", "normal")
    when stmt["node"] = "expr" then do
      self~eval(stmt["expr"], scope, thisObject)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "if" then do
      ifScope = scope
      if stmt~hasIndex("init"), stmt["init"] \= .nil then do
        ifScope = .CppScope~new(scope)
        self~exec(stmt["init"], ifScope, thisObject)
      end
      if self~condition(stmt["cond"], ifScope, thisObject) then return self~exec(stmt["then"], ifScope, thisObject)
      if stmt["else"] \= .nil then return self~exec(stmt["else"], ifScope, thisObject)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "while" then do
      do while self~condition(stmt["cond"], scope, thisObject)
        signal = self~exec(stmt["body"], scope, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] \= "normal" & signal["kind"] \= "continue" then return signal
        steps += 1
        if steps > stepLimit then raise syntax 93.900 additional ("step limit in while")
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "dowhile" then do
      do forever
        signal = self~exec(stmt["body"], scope, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" | signal["kind"] = "throw" | signal["kind"] = "goto" then return signal
        if \self~condition(stmt["cond"], scope, thisObject) then leave
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "for" then do
      child = .CppScope~new(scope)
      if stmt["init"] \= .nil then do
        if stmt["init"]["node"] = "block" then do
          do initStmt over stmt["init"]["stmts"]
            self~exec(initStmt, child, thisObject)
          end
        end
        else self~exec(stmt["init"], child, thisObject)
      end
      do forever
        if stmt["cond"] \= .nil then do; if \self~condition(stmt["cond"], child, thisObject) then leave; end
        signal = self~exec(stmt["body"], child, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" | signal["kind"] = "throw" | signal["kind"] = "goto" then return signal
        if stmt["step"] \= .nil then do
          stepMark = self~temps~items
          self~evalFresh(stmt["step"], child, thisObject)
          self~endTemporaries(stepMark)
        end
        steps += 1
        if steps > stepLimit then raise syntax 93.900 additional ("step limit in for")
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "rangefor" then do
      if stmt["range"]["node"] = "initlist" then do                             /* for (int x : {1, 2}) */
        listed = .array~new
        do itemNode over stmt["range"]["items"]; listed~append(self~eval(itemNode, scope, thisObject)); end
        range = .CppValue~new("initlist", listed)
      end
      else range = self~eval(stmt["range"], scope, thisObject)
      if range~value~isA(.CppObject), self~classes~hasIndex(range~value~className) then return self~rangeOver(stmt, range, scope, thisObject)
      items = range~value
      if left(range~type, 4) = "map<" | left(range~type, 14) = "unordered_map<" then do
        items = self~mapPairs(range)
      end
      if left(range~type, 4) = "set<" | left(range~type, 14) = "unordered_set<" then do
        items = self~setInOrder(range)
      end
      if range~type = "string" | range~type = "string_view" then do
        items = self~charsOf(range)
      end
      do item over items
        child = .CppScope~new(scope)
        rangeItem = item
        if item~expired then raise syntax 93.900 additional ("the loop reads an element that is gone - UB refused")
        if stmt~hasIndex("bindNames") then do
          own = right(stmt["type"], 1) \= "&"
          if own then rangeItem = self~place(item, "auto")
          parts = self~boundParts(rangeItem, stmt["bindNames"]~items)
          do bi = 1 to parts~items; child~define(stmt["bindNames"][bi], parts[bi]); if \own then child~refs[stmt["bindNames"][bi]] = "auto"; end
        end
        else if right(stmt["type"], 1) = "&" then do; child~define(stmt["name"], item); child~refs[stmt["name"]] = "auto"; end
        else do
          rangeItem = self~place(item, strip(stmt["type"])); child~define(stmt["name"], rangeItem)
        end
        signal = self~exec(stmt["body"], child, thisObject)
        if \(rangeItem == item) then self~endValue(rangeItem)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" | signal["kind"] = "throw" | signal["kind"] = "goto" then return signal
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "throw" then do
      value = self~currentException
      if value = .nil then value = .CppValue~new("string", "throw")
      if stmt["expr"] \= .nil then do
        value = self~eval(stmt["expr"], scope, thisObject)
        thrownLiteral = value~isLiteral
        value = self~place(value, "auto")
        value~isLiteral = thrownLiteral; value~category = 0; value~temporary = 0
      end
      self~unwinding = 1; return .CppDir~of("kind", "throw", "value", value)
    end
    when stmt["node"] = "try" then return self~execTry(stmt, scope, thisObject)
    when stmt["node"] = "coyield" then do
      self~generatorValues~append(self~eval(stmt["expr"], scope, thisObject)~copy)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "return" then do
      value = .CppValue~new("void", 0)
      if stmt["expr"] \= .nil then do
        if right(self~returnType, 1) = "&", right(self~returnType, 2) \= "&&", wordpos(stmt["expr"]["node"], "index member") > 0 then do    /* a place, that may be written first */
          at = self~lvalue(stmt["expr"], scope, thisObject)
          value = at["holder"][at["key"]]
          if value = .nil then value = self~eval(stmt["expr"], scope, thisObject)
          else if value~expired then raise syntax 93.900 additional ("a reference to what is gone - UB refused")
        end
        else value = self~eval(stmt["expr"], scope, thisObject)
        if right(value~type, 2) = "[]", right(self~returnType, 1) \= "&" then value = self~decayed(value)
      end
      if stmt["expr"] \= .nil, right(self~returnType, 1) \= "&" then value = self~returned(value, stmt["expr"], scope)
      return .CppDir~of("kind", "return", "value", value)
    end
    when stmt["node"] = "break" then return .CppDir~of("kind", "break")
    when stmt["node"] = "continue" then return .CppDir~of("kind", "continue")
    when stmt["node"] = "switch" then do
      switchMark = self~temps~items
      value = self~eval(stmt["expr"], scope, thisObject)
      self~endTemporaries(switchMark)
      chosen = 0; other = 0
      do ci = 1 to stmt["cases"]~items while chosen = 0
        case = stmt["cases"][ci]
        if case["value"] = .nil then other = ci
        else if self~eval(case["value"], scope, thisObject)~value = value~value then chosen = ci
      end
      if chosen = 0 then chosen = other
      if chosen > 0 then do ci = chosen to stmt["cases"]~items
        case = stmt["cases"][ci]
        do
          do s over case["stmts"]
            signal = self~exec(s, scope, thisObject)
            if signal["kind"] = "break" then return .CppDir~of("kind", "normal")
            if signal["kind"] \= "normal" then return signal
          end
        end
      end
      return .CppDir~of("kind", "normal")
    end
    otherwise raise syntax 93.900 additional ("cannot execute" stmt["node"])
  end
::method evalArgs
  numeric digits 40
  use strict arg argNodes, scope, thisObject
  args = .array~new; around = self~callNode; self~callNode = .nil
  if around \= .nil then if around["args"] \== argNodes then around = .nil
  do node over argNodes
    if around \= .nil, wordpos(node["node"], "name index member") > 0 then if self~unsetPlace(node, scope, thisObject) then if self~setsIt(around, args~items + 1, scope, thisObject) then do
      at = self~lvalue(node, scope, thisObject); args~append(at["holder"][at["key"]]); iterate                         /* int n; read(n); where read(int& n) sets it */
    end
    if node["node"] = "expand" then do
      names = .directory~new; self~packNames(node["expr"], scope, names)
      if names~items = 0 then raise syntax 93.900 additional ("... without a pack - refused")
      count = -1
      do packName over names; if count = -1 | names[packName]~value~items < count then count = names[packName]~value~items; end
      do pi = 1 to count
        inner = .CppScope~new(scope)
        do packName over names
          inner~vars[packName] = names[packName]~value[pi]
          inner~refs[packName] = 1
        end
        value = self~withPacked(node["expr"], inner, thisObject, names, pi)
        args~append(value)
      end
      iterate
    end
    value = self~eval(node, scope, thisObject)
    if value~category = 0, self~isRvalue(node, value) then value~category = 1
    if value~type = ".iterator" then if value~value~isA(.Directory) then self~settle(value~value)
    args~append(value)
  end
  self~argNodes = .array~of(args, argNodes, scope, thisObject)
  return args
::method lvalue
  numeric digits 40
  /* returns directory with get/set via holder object + key */
  use strict arg node, scope, thisObject
  select
    when node["node"] = "memptr" then return .CppDir~of("holder", .array~of(self~eval(node, scope, thisObject)), "key", 1)
    when node["node"] = "name" then do
      name = node["name"]
      if node~hasIndex("templateArgs"), pos("::", name) > 0 then at = self~instancePlace(node, scope, thisObject); else at = self~placeOf(name, scope, thisObject)
      if at \= .nil then if at~hasIndex("union") then self~seenAs(at["union"], name)
      if at \= .nil then return at
      value = scope~lookup(name)
      if value = .nil, self~spaceName(name) \= name then value = self~globals~vars[self~spaceName(name)]
      if value = .nil, thisObject \= .nil, thisObject~fields~hasIndex(name) then ,
        return .CppDir~of("holder", thisObject~fields, "key", name)
      if value = .nil, thisObject \= .nil then do
        staticKey = self~staticOwner(thisObject~className, name) || "::" || name
        if self~globals~vars~hasIndex(staticKey) then ,
          return .CppDir~of("holder", self~globals~vars, "key", staticKey)
      end
      if value = .nil then do
        do key over self~functions
          parse var key fnName "/" .
          if fnName = name then return .CppValue~new("functionptr", name)
        end
        raise syntax 93.900 additional ("undeclared identifier" name)
      end
      /* find defining scope */
      s = scope
      do while s \= .nil
        if s == self~globals then do
          inSpace = self~spaceName(name); if s~vars~hasIndex(inSpace) then return .CppDir~of("holder", s~vars, "key", inSpace)
        end
        if s~vars~hasIndex(name) then return .CppDir~of("holder", s~vars, "key", name)
        s = s~parent
      end
    end
    when node["node"] = "member" then do
      object = self~arrowed(node, self~eval(node["object"], scope, thisObject))
      if object~type = "object" then object = .CppValue~new(object~value~className, object~value)
      if left(object~type, 9) = "optional<" then object = self~unboxed(object)
      if self~isSmart(object~type) then do
        if object~value = .nil then raise syntax 93.900 additional ("null pointer member - UB refused")
        object = object~value["holder"][object~value["key"]]
      end
      if right(object~type, 1) = "*" then do
        if object~value = .nil then raise syntax 93.900 additional ("null pointer member - UB refused")
        object = object~value["holder"][object~value["key"]]
      end
      if object~type = ".iterator" then do
        self~settle(object~value); object = object~value["holder"][object~value["key"]]
        if object = .nil then raise syntax 93.900 additional ("end iterator dereference - UB refused")
      end
      if object~value~isA(.Array) then do
        if node["member"] = "first" then return .CppDir~of("holder", object~value, "key", 1)
        if node["member"] = "second" then return .CppDir~of("holder", object~value, "key", 2)
      end
      if object~value~isA(.CppObject) then do
        self~alive(object~value); object = self~unnamedOf(object, node["member"])
        if \object~value~fields~hasIndex(node["member"]) then do; at = self~staticPlace(object~value~className, object~value~typeBindings, node["member"]); if at \= .nil then return at; end
         else if self~classes~hasIndex(object~value~className) then if self~classes[object~value~className]["kind"] = "union" then self~seenAs(object~value, node["member"])
      end
      return .CppDir~of("holder", object~value~fields, "key", node["member"])
    end
    when node["node"] = "index" then do
      object = self~eval(node["object"], scope, thisObject)
      indexValue = self~plainIndex(self~eval(node["index"], scope, thisObject), object)
      if self~isSmart(object~type), pos("[]", object~type) > 0 then object = .CppValue~new(changestr("[]", self~elementType(object~type), "") || "*", object~value)
      if left(object~type, 7) = "bitset<" then do
        if indexValue~value < 0 | indexValue~value >= self~typeParts(object~type)[1] then raise syntax 93.900 additional ("index beyond a bitset - UB refused")
        return .CppDir~of("holder", .array~of(.CppBitCell~new(object, indexValue~value)), "key", 1)
      end
      if object~value~isA(.CppObject) then do
        self~objectConst = self~constOf(node["object"], scope, thisObject)
        m = self~findMethod(object~value~className, "operator[]", 1, .array~of(indexValue))
        if m = .nil then raise syntax 93.900 additional ("no operator[] in" object~type)
        return .CppDir~of("holder", .array~of(self~invoke(m, .array~of(indexValue), object~value)), "key", 1)
      end
      if object~type = ".iterator", object~value~isA(.Directory) then do                                 /* it[n] */
        if object~value~hasIndex("owner") then if self~iteratorKind(object~value["owner"]~type) \= "" then raise syntax 93.900 additional ("[] of an iterator of a" object~value["owner"]~type "- does not compile")
        if object~value~hasIndex("reversed") | \object~value["holder"]~isA(.Array) then raise syntax 93.900 additional ("[] of this iterator - not supported yet")
        self~settle(object~value); key = object~value["key"] + indexValue~value
        if key < 1 | key > object~value["holder"]~items then raise syntax 93.900 additional ("an iterator's index beyond the elements - UB refused")
        return .CppDir~of("holder", object~value["holder"], "key", key)
      end
      if right(object~type, 1) = "*" then do
        if object~value = .nil then raise syntax 93.900 additional ("null pointer index - UB refused")
        key = object~value["key"] + indexValue~value
        if object~value~hasIndex("allocBytes") then do
          elemType = left(object~type, length(object~type) - 1)
          elemSize = 1
          if elemType = "int" | elemType = "unsigned" | elemType = "float" then elemSize = 4
          if elemType = "long" | elemType = "double" | right(elemType, 1) = "*" then elemSize = 8
          if elemType = "short" then elemSize = 2
          if (indexValue~value + 1) * elemSize > object~value["allocBytes"] then ,
            raise syntax 93.900 additional ("typed index out of bounds for allocation - UB refused")
        end
        if key < 1 | key > object~value["holder"]~items then raise syntax 93.900 additional ("index out of bounds - UB refused")
        return .CppDir~of("holder", object~value["holder"], "key", key)
      end
      if left(object~type, 4) = "map<" | left(object~type, 14) = "unordered_map<" | left(object~type, 9) = "flat_map<" then do
        key = self~mapKey(object, indexValue)
        if \object~value~hasIndex(key) then do
          mapValueType = "int"
          if pos(",", object~type) > 0 then do
            mapValueType = substr(object~type, pos(",", object~type) + 1)
            mapValueType = left(mapValueType, length(mapValueType) - 1)
          end
          mapParts = self~typeParts(object~type); if mapParts~items > 1 then mapValueType = mapParts[2]
          object~value[key] = self~defaultValue(mapValueType)
          self~noteKey(object, key, indexValue)
        end
        return .CppDir~of("holder", object~value, "key", key)
      end
      index = indexValue~value
      if object~type = "string" then do
        if index < 0 | index >= length(object~value) then raise syntax 93.900 additional ("index" index "out of bounds, size" length(object~value) "- UB refused")
        return .CppDir~of("holder", self~charsOf(object), "key", index + 1)
      end
      if index < 0 | index >= object~value~items then ,
        raise syntax 93.900 additional ("index" index "out of bounds, size" object~value~items "- UB refused")
      return .CppDir~of("holder", object~value, "key", index + 1)
    end
    when node["node"] = "unary" & node["op"] = "*" then do
      pointer = self~eval(node["operand"], scope, thisObject)
      if left(pointer~type, 9) = "optional<" then do
        inner = self~unboxed(pointer)
        return .CppDir~of("holder", .array~of(inner), "key", 1, "cell", inner)
      end
      if pointer~value~isA(.CppObject) then do
        m = self~findMethod(pointer~value~className, "operator*", 0)
        if m = .nil then raise syntax 93.900 additional ("class" pointer~value~className "has no operator* - refused")
        inner = self~invoke(m, .array~new, pointer~value)
        return .CppDir~of("holder", .array~of(inner), "key", 1, "cell", inner)
      end
      if pointer~value = .nil then raise syntax 93.900 additional ("null pointer dereference - UB refused")
      return pointer~value
    end
    when node["node"] = "assign" then return .CppDir~of("holder", .array~of(self~eval(node, scope, thisObject)), "key", 1)
    when node["node"] = "ternary" then do
      if self~eval(node["cond"], scope, thisObject)~truthy then return self~lvalue(node["then"], scope, thisObject)
      return self~lvalue(node["else"], scope, thisObject)
    end
    when node["node"] = "call" then do
      cell = self~evalCall(node, scope, thisObject)
      return .CppDir~of("holder", .array~of(cell), "key", 1, "cell", cell)
    end
    otherwise raise syntax 93.900 additional ("not an lvalue:" node["node"])
  end
::method evalFresh
  numeric digits 40
  use strict arg node, scope, thisObject
  self~modifiedNames = .directory~new
  return self~eval(node, scope, thisObject)
::method spaceName                         /* the name as the namespace, or one around it, has it */
  numeric digits 40
  use strict arg name
  space = self~currentNamespace; if space = .nil then space = ""
  if pos("::", name) > 0, self~globals~vars~hasIndex(name) then return name
  do while space \= ""
    if self~globals~vars~hasIndex(space || name) then return space || name
    space = left(space, length(space) - 2); cut = lastpos("::", space)
    if cut = 0 then space = ""; else space = left(space, cut + 1)
  end
  if self~globals~vars~hasIndex(name) then return name
  if self~usedNames~hasIndex(name) then if self~globals~vars~hasIndex(self~usedNames[name]) then return self~usedNames[name]
  do space over self~usedSpaces; if self~globals~vars~hasIndex(space || "::" || name) then return space || "::" || name; end
  return name
::method noteModification
  numeric digits 40
  use strict arg name
  if self~modifiedNames~hasIndex(name) then ,
    raise syntax 93.900 additional ("unsequenced modification of" name "- UB refused")
  self~modifiedNames[name] = 1
::method eval
  expose output input inputPos classes
  numeric digits 40
  use strict arg node, scope, thisObject
  select
    when node["node"] = "literal" then do
      if node["type"] = "int" | node["type"] = "unsigned" | node["type"] = "long" | node["type"] = "unsigned long" then return .CppValue~new(node["type"], node["value"] + 0)
      if cppWidth(node["type"]) > 0 then return .CppValue~new(node["type"], node["value"])
      if node["type"] = "char" then return .CppValue~new("char", node["value"] + 0)
      made = .CppValue~new(node["type"], node["value"]); if node["type"] = "string" then made~isLiteral = 1
      return made
    end
    when node["node"] = "aggregate" then do
      aggValues = self~evalArgs(node["args"], scope, thisObject)
      made = strip(self~boundType(node["type"])); if left(made, 5) = "std::" then made = substr(made, 6)
      if pos("_sequence", made) > 0, wordpos(left(made, pos("<", made"<") - 1), "index_sequence make_index_sequence index_sequence_for integer_sequence make_integer_sequence") > 0 then return .CppValue~new("index_sequence<" || self~sequenceOf(self~sequenceText(node["type"], scope, thisObject))~toString("L", ",") || ">", 0)
      if self~classes~hasIndex(made) then if self~classes[made]["packed"] \= "" & self~classes[made]["packed"] \= .nil then do
        held = .array~new; do one over aggValues; held~append(self~place(one, "auto")); end
        return .CppValue~new("overloads", held)
      end
      if self~hasConstructor(made) then return self~fresh(self~braced(made, aggValues))
      if self~classes~hasIndex(made) then return self~fresh(self~aggregateOf(made, aggValues))
      if made = "string" then return self~stringOf(aggValues)
      head = left(made, pos("<", made"<") - 1)
      if self~classes~hasIndex(head) | wordpos(head, "vector deque list array pair map unordered_map set unordered_set") > 0 then ,
        return self~fresh(self~elementFrom(.CppValue~new("initlist", aggValues), made))
      if aggValues~items = 0 then return self~defaultValue(made)
      if aggValues~items = 1, self~isPlainType(made) | self~isBox(made) then return self~fresh(self~convert(aggValues[1], made))
      return .CppValue~new(node["type"], aggValues)
    end
    when node["node"] = "initlist" then do
      if node["items"]~items > 0 then if node["items"][1]["node"] = "designated" then do                /* {.x = 1, .y = 2}: placed when its type is known */
        named = .array~new; do item over node["items"]; named~append(.CppDir~of("name", item["field"], "cell", self~evalArgs(.array~of(item["expr"]), scope, thisObject)[1])); end
        return .CppValue~new("designated", named)
      end
      initValues = self~evalArgs(node["items"], scope, thisObject)
      if initValues~items = 2 then do
        pairObject = .CppObject~new("pair")
        pairObject~fields["first"] = initValues[1]
        pairObject~fields["second"] = initValues[2]
        pairCell = .CppValue~new("pair", pairObject); pairCell~braced = 1
        return pairCell
      end
      return .CppValue~new("initlist", initValues)
    end
    when node["node"] = "typeidtype" then return .CppValue~new("type_info", node["type"])
    when node["node"] = "typeid" then do
      value = self~eval(node["operand"], scope, thisObject)
      if right(value~type, 1) = "*", value~value \= .nil then do
        target = value~value["holder"][value~value["key"]]
        if target~value~isA(.CppObject) then return .CppValue~new("type_info", target~value~className)
      end
      if value~value~isA(.CppObject) then return .CppValue~new("type_info", value~value~className)
      return .CppValue~new("type_info", value~type)
    end
    when node["node"] = "newarray" then do
      holder = .array~new; self~heapKind[holder] = "new[]"
      if node["args"]~items = 1, wordpos(node["type"], "char") > 0, node["args"][1]["node"] = "literal", node["args"][1]["type"] = "string", node["size"] \= .nil then do     /* new char[4]{"abc"} */
        text = node["args"][1]["value"] || "00"x; size = self~eval(node["size"], scope, thisObject)~value
        if length(text) > size then raise syntax 93.900 additional ("a text too long for new char["size"] - UB refused")
        do ci = 1 to size; cell = .CppValue~new("char", 0); if ci <= length(text) then cell~value = self~signedByte(substr(text, ci, 1)); holder~append(cell); end
        return .CppValue~new("char*", .CppDir~of("holder", holder, "key", 1))
      end
      do argNode over node["args"]
        holder~append(self~place(self~eval(argNode, scope, thisObject), node["type"]))
      end
      if node["size"] \= .nil then do
        size = self~eval(node["size"], scope, thisObject)~value
        do while holder~items < size
          if node~hasIndex("parens") then do; holder~append(self~valueInitAny(node["type"])); iterate; end
          fresh = self~defaultInit(node["type"])
          if node["args"]~items = 0, \fresh~value~isA(.CppObject), \fresh~value~isA(.Array), fresh~type \= "string" then fresh~initialized = 0
          holder~append(fresh)
        end
      end
      return .CppValue~new(node["type"] || "*", .CppDir~of("holder", holder, "key", 1))
    end
    when node["node"] = "new" & node~hasIndex("place") then do
      pointer = self~eval(node["place"], scope, thisObject); plain = .CppDir~of; do key over node; if key \= "place" then plain[key] = node[key]; end
      made = self~eval(plain, scope, thisObject); self~allocCount -= 1
      return self~placeNew(pointer, strip(self~boundType(node["type"])), made~value["holder"][1])
    end
    when node["node"] = "new" then do
      args = self~evalArgs(node["args"], scope, thisObject)
      self~allocCount += 1
      if self~failAllocAt = self~allocCount then do
        self~pendingThrow = .CppValue~new("string", "std::bad_alloc")
        raise syntax 93.900 additional ("CPP_THROW")
      end
      if self~classes~hasIndex(node["type"]) then do
        if node~hasIndex("braces"), \self~hasConstructor(node["type"]) then object = self~aggregateOf(node["type"], args)
        else if node~hasIndex("braces") then object = self~braced(node["type"], args)
        else if args~items = 0, node~hasIndex("parens") then object = self~valueInit(node["type"])
        else object = self~construct(node["type"], args)
        holder = .array~of(object); self~heapKind[holder] = "new"
        return .CppValue~new(node["type"] || "*", .CppDir~of("holder", holder, "key", 1))
      end
      cell = self~defaultValue(node["type"])
      if args~items > 1 | (args~items = 1 & pos("<", node["type"]) > 0 & \node~hasIndex("braces")) then cell = self~builtWith(node["type"], args)
      else if args~items > 0 then cell = self~store(args[1], node["type"])
      holder = .array~of(cell); self~heapKind[holder] = "new"
      return .CppValue~new(node["type"] || "*", .CppDir~of("holder", holder, "key", 1))
    end
    when node["node"] = "delete" then do
      pointer = self~eval(node["operand"], scope, thisObject)
      if pointer~value~isA(.Directory) then if pointer~value["holder"]~isA(.Array) then if self~rawOf[pointer~value["holder"]] \= .nil then raise syntax 93.900 additional ("delete of what is in raw memory - UB refused")
      if pointer~value~isA(.Directory) then do
        made = self~heapKind[pointer~value["holder"]]; asked = word("new new[]", 1 + node["whole"])
        if made = .nil, pointer~value~hasIndex("heapId") then made = "malloc"
        if made \= .nil, made \= asked then raise syntax 93.900 additional (word("delete delete[]", 1 + node["whole"]) "of what" made "made - UB refused")
      end
      if pointer~value \= .nil then do
        targetCell = pointer~value["holder"][pointer~value["key"]]
        if targetCell~expired then ,
          raise syntax 93.900 additional ("double delete - refused")
        if node["whole"], pointer~value["holder"]~isA(.Array) then do di = pointer~value["holder"]~items to 1 by -1
          item = pointer~value["holder"][di]
          if item~value~isA(.CppObject) then self~destroyObject(item~value)
          item~expired = 1
        end
        else if targetCell~value~isA(.CppObject) then self~destroyObject(targetCell~value)
        targetCell~expired = 1
      end
      return .CppValue~new("void", 0)
    end
    when node["node"] = "requires" then return .CppValue~new("bool", self~meets(node, scope))
    when node["node"] = "traitobject" then do                                 /* std::is_integral<T>{} */
      truth = self~truthOf(self~eval(node["of"], scope, thisObject)); return .CppValue~new(word("false_type true_type", 1 + truth), truth)
    end
    when node["node"] = "aggregate" & changestr("std::", node["type"], "") = "errc" then return .CppValue~new("errc", 0)
    when node["node"] = "aggregate" & left(node["type"], 9) = "duration<" then return self~toDuration(.CppValue~new("initlist", self~evalArgs(node["args"], scope, thisObject)), node["type"], 5)
    when node["node"] = "aggregate" & wordpos(changestr("std::", node["type"], ""), "true_type false_type") > 0 then return .CppValue~new(changestr("std::", node["type"], ""), changestr("std::", node["type"], "") = "true_type")
    when node["node"] = "this" then return .CppValue~new(thisObject~className || "*", .CppDir~of("holder", .CppDir~of("self", .CppValue~new(thisObject~className, thisObject)), "key", "self"))
    when node["node"] = "name" then do
      name = node["name"]
      if node~hasIndex("templateArgs"), pos("numeric_limits::", name) > 0 then return self~evalCall(.CppDir~of("node", "call", "callee", node, "args", .array~new), scope, thisObject)
      if \node~hasIndex("templateArgs") | pos("::", name) > 0 then do
        if node~hasIndex("templateArgs") then at = self~instancePlace(node, scope, thisObject); else at = self~placeOf(name, scope, thisObject)
        if at \= .nil then if at~hasIndex("union") then return self~eval(.CppDir~of("node", "member", "member", name, "object", .CppDir~of("node", "cell", "cell", .CppValue~new(at["union"]~className, at["union"]))), scope, thisObject)
        if at \= .nil then return self~readable(at["holder"][at["key"]], name, node, at~hasIndex("field"))
      end
      if left(changestr("std::", name, ""), 6) = "errc::" then do
        code = wordpos(substr(changestr("std::", name, ""), 7), "invalid_argument result_out_of_range value_too_large"); if code > 0 then return .CppValue~new("errc", word("22 34 75", code))
      end
      if wordpos(changestr("std::", name, ""), "true_type::value false_type::value") > 0 then return .CppValue~new("bool", pos("true", name) > 0)
      if left(name, 2) = "::" then do
        globalCell = self~globals~lookup(substr(name, 3))
        if globalCell \= .nil then return globalCell
      end
      if name = "cout" | name = "std::cout" then return .CppValue~new("ostream", "cout")
      if wordpos(name, "std::cerr std::clog cerr clog") > 0 then return .CppValue~new("ostream", "cerr")
      if name = "stderr" | name = "stdout" then return .CppValue~new("FILE*", word("cout cerr", 1 + (name = "stderr")))
      if name = "cin" | name = "std::cin" then do; cell = .CppValue~new("istream", "cin"); cell~failed = self~cinFailed; return cell; end
      bare = name; if left(bare, 5) = "std::" then bare = substr(bare, 6)
      if left(bare, 14) = "placeholders::" then bare = substr(bare, 15)
      if left(bare, 1) = "_", length(bare) < 3, datatype(substr(bare, 2), "W") then return .CppValue~new("placeholder", substr(bare, 2))
      if left(bare, 8) = "launch::" then return .CppValue~new("launch", 0)
      if left(bare, 5) = "ios::" | left(bare, 10) = "ios_base::" then do
        bare = substr(bare, lastpos(":", bare) + 1)
        if wordpos(bare, "failbit badbit eofbit goodbit") > 0 then return .CppValue~new("int", word("4 1 2 0", wordpos(bare, "failbit badbit eofbit goodbit"))); else if wordpos(bare, "floatfield basefield adjustfield") > 0 then return .CppValue~new("manipulator", bare)
      end
      if bare = "hexfloat" | bare = "showpoint" then raise syntax 93.900 additional (name "- not supported yet")
      if wordpos(bare, "endl ends flush ws skipws fixed scientific defaultfloat hex oct dec left right internal boolalpha noboolalpha uppercase nouppercase showpos noshowpos showbase noshowbase") > 0 then return .CppValue~new("manipulator", bare)
      if name = "nullopt" | name = "std::nullopt" then return .CppValue~new("optional<int>", .nil)
      limit = changestr("std::", name, ""); at = wordpos(limit, "INT8_MAX INT8_MIN UINT8_MAX INT16_MAX INT16_MIN UINT16_MAX INT32_MAX INT32_MIN UINT32_MAX INT64_MAX INT64_MIN UINT64_MAX SIZE_MAX SHRT_MAX SHRT_MIN USHRT_MAX SCHAR_MAX SCHAR_MIN UCHAR_MAX CHAR_MAX CHAR_MIN ULONG_MAX LLONG_MIN ULLONG_MAX PTRDIFF_MAX")
      if at > 0, scope~lookup(name) = .nil then return .CppValue~new(changestr("_", word("int int int int int int int int unsigned long long unsigned_long unsigned_long int int int int int int int int unsigned_long long unsigned_long long", at), " "), ,
        word("127 -128 255 32767 -32768 65535 2147483647 -2147483648 4294967295 9223372036854775807 -9223372036854775808 18446744073709551615 18446744073709551615 32767 -32768 65535 127 -128 255 127 -128 18446744073709551615 -9223372036854775808 18446744073709551615 9223372036854775807", at))
      if wordpos(name, "LDBL_MAX LDBL_MIN LDBL_EPSILON FLT_DIG DBL_DIG LDBL_DIG FLT_MANT_DIG DBL_MANT_DIG LDBL_MANT_DIG") > 0, scope~lookup(name) = .nil then select
        when name = "LDBL_MAX" then return .CppValue~new("float80", cppNearest((2 - 2 ** (-63)) * 2 ** 16383, 64))
        when name = "LDBL_MIN" then return .CppValue~new("float80", cppNearest(2 ** (-16382), 64))
        when name = "LDBL_EPSILON" then return .CppValue~new("float80", 2 ** (-63))
        otherwise return .CppValue~new("int", word("6 15 18 24 53 64", wordpos(name, "FLT_DIG DBL_DIG LDBL_DIG FLT_MANT_DIG DBL_MANT_DIG LDBL_MANT_DIG")))
      end
      if wordpos(name, "FLT_MAX FLT_MIN FLT_EPSILON DBL_MIN") > 0, scope~lookup(name) = .nil then do
        if name = "DBL_MIN" then return .CppValue~new("double", cppFromBits(2 ** 52, 8))
        return .CppValue~new("float", cppFromBits(word("2139095039 8388608 872415232", wordpos(name, "FLT_MAX FLT_MIN FLT_EPSILON")), 4))
      end
      if wordpos(name, "EOF INT_MAX INT_MIN UINT_MAX LONG_MAX LONG_MIN LLONG_MAX CHAR_BIT EXIT_SUCCESS EXIT_FAILURE M_PI M_E INFINITY HUGE_VAL NAN DBL_MAX DBL_EPSILON std::numbers::pi std::numbers::e") > 0, scope~lookup(name) = .nil then select
        when name = "M_E" | name = "std::numbers::e" then return .CppValue~new("double", cppNearest(cppExp(1)))
        when name = "std::numbers::pi" then return .CppValue~new("double", cppNearest(cppPi()))
        when name = "INFINITY" then return .CppValue~new("float", "inf")
        when name = "HUGE_VAL" then return .CppValue~new("double", "inf")
        when name = "NAN" then return .CppValue~new("float", "nan")
        when name = "DBL_EPSILON" then return .CppValue~new("double", 2 ** (-52))
        when name = "DBL_MAX" then return .CppValue~new("double", cppNearest((2 - 2 ** (-52)) * 2 ** 1023))
        when name = "EOF" then return .CppValue~new("int", -1)
        when name = "INT_MAX" then return .CppValue~new("int", 2147483647)
        when name = "INT_MIN" then return .CppValue~new("int", -2147483648)
        when name = "UINT_MAX" then return .CppValue~new("unsigned", 4294967295)
        when name = "LONG_MAX" | name = "LLONG_MAX" then return .CppValue~new("long", 9223372036854775807)
        when name = "LONG_MIN" then return .CppValue~new("long", -9223372036854775808)
        when name = "CHAR_BIT" then return .CppValue~new("int", 8)
        when name = "M_PI" then return .CppValue~new("double", self~roundBinary(3.14159265358979323846, 53))
        otherwise return .CppValue~new("int", name = "EXIT_FAILURE")
      end
      if pos("npos", name) > 0 then return .CppValue~new("size_t", 18446744073709551615)
      if node~hasIndex("templateArgs"), wordpos(changestr("std::", name, ""), "tuple_size_v tuple_size::value variant_size_v variant_size::value") > 0 then do
        whole = self~templateArgsOf(node["templateArgs"], scope, thisObject)[1]; if pos("_t<", whole) > 0 then whole = self~stripped(whole)
        whole = changestr("std::", whole, ""); if wordpos(left(whole, pos("<", whole"<") - 1), "array pair tuple variant") = 0 then raise syntax 93.900 additional (name "of" whole "- not supported yet")
        if left(whole, 6) = "array<" then return .CppValue~new("size_t", self~typeParts(whole)[2])
        return .CppValue~new("size_t", self~typeParts(whole)~items)
      end
      if node~hasIndex("templateArgs"), self~concepts~hasIndex(name) | self~isTrait(name) then do
        types = self~templateArgsOf(node["templateArgs"], scope, thisObject)
        if self~callDepth > 0 then do; own = self~bindingStack[self~callDepth]; if own \= .nil then do ti = 1 to types~items                     /* T of a T&& that was given something with a name is int& */
          text = node["templateArgs"][ti]; if own~hasIndex("rvalue" strip(text, "T", "&")), right(types[ti], 1) \= "&" then if own["rvalue" strip(text, "T", "&")] = 0 then types[ti] ||= "&"
        end; end
        return .CppValue~new("bool", self~holds(name, types))
      end
      if pos("::", name) > 0 then do
        inClass = self~classStatic(name, node, scope); if inClass \= .nil then return inClass
      end
      value = scope~lookup(name)
      if self~currentNamespace \= .nil, self~currentNamespace \= "", pos("::", name) = 0 then do
        localScope = scope
        isLocal = 0
        do while localScope \= .nil, localScope \= self~globals
          if localScope~vars~hasIndex(name) then isLocal = 1
          localScope = localScope~parent
        end
        if \isLocal then do
          inSpace = self~spaceName(name); if inSpace \= name then value = self~globals~vars[inSpace]
        end
      end
      if value \= .nil then do
        return self~readable(value, name, node)
      end
      if thisObject \= .nil, thisObject~fields~hasIndex(name) then return thisObject~fields[name]
      if thisObject \= .nil then do
        staticValue = self~globals~lookup(self~staticOwner(thisObject~className, name) || "::" || name)
        if staticValue \= .nil then return staticValue
      end
      do key over self~functions
        parse var key fnName "/" .
        if fnName = name then return .CppValue~new("functionptr", name)
      end
      raise syntax 93.900 additional ("undeclared identifier" name)
    end
    when node["node"] = "cell" then return node["cell"]
    when node["node"] = "varinstance" then return self~variableOf(node, scope, thisObject)
    when node["node"] = "deduced" then do
      items = self~evalArgs(node["args"], scope, thisObject); head = node["name"]
      if items~items = 0 then raise syntax 93.900 additional ("std::"head"{} - does not compile")
      select
        when wordpos(head, "pair tuple optional") > 0 then return self~callNamed("std::make_"head, items, thisObject)
        when items~items = 1 & head \= "array" & left(items[1]~type, length(head) + 1) = head"<" then return self~fresh(self~wholeCopy(items[1]))
        when items~items = 2 & items[1]~type = ".iterator" & head \= "array" then raise syntax 93.900 additional ("std::"head "of two iterators in braces - not supported yet")
        otherwise nop
      end
      part = self~packedType(items[1]); do one over items; if self~packedType(one) \== part then raise syntax 93.900 additional ("std::"head "of a" part "and a" self~packedType(one) "- does not compile"); end
      made = head"<"part">"; if head = "array" then made = head"<"part","items~items">"
      return self~fresh(self~elementFrom(.CppValue~new("initlist", items), made))
    end
    when node["node"] = "dtorcall" then do
      if node["arrow"] then do
        pointer = self~eval(node["object"], scope, thisObject); if pointer~value = .nil then raise syntax 93.900 additional ("a destructor through a null pointer - UB refused")
        if \pointer~value~isA(.Directory) then raise syntax 93.900 additional ("a destructor through a" pointer~type "- not supported yet")
        self~endPlace(pointer~value["holder"], pointer~value["key"])
      end
      else do; ref = self~lvalue(node["object"], scope, thisObject); self~endPlace(ref["holder"], ref["key"]); end
      return .CppValue~new("void", 0)
    end
    when node["node"] = "memptr" then return self~throughPointer(self~eval(node["pointer"], scope, thisObject), self~eval(node["object"], scope, thisObject))
    when node["node"] = "eachmember" then return self~eachMember(node["op"], thisObject, self~eval(node["with"], scope, thisObject))
    when node["node"] = "fold" then return self~evalFold(node, scope, thisObject)
    when node["node"] = "comma" then do
      self~eval(node["left"], scope, thisObject)
      self~modifiedNames = .directory~new
      return self~eval(node["right"], scope, thisObject)
    end
    when node["node"] = "binary" then return self~evalBinary(node, scope, thisObject)
    when node["node"] = "unary" then do
      op = node["op"]
      if op = "&" then do
        if node["operand"]["node"] = "name" then do
          do key over self~functions
            parse var key fnName "/" .
            if fnName = node["operand"]["name"] then return .CppValue~new("functionptr", fnName)
          end
        end
        if node["operand"]["node"] = "name", pos("::", node["operand"]["name"]) > 0 then do                 /* &C::f */
          name = node["operand"]["name"]; cut = lastpos("::", name); className = left(name, cut - 1); className = substr(className, lastpos(":", className) + 1); member = substr(name, cut + 2)
          if self~classes~hasIndex(className) then do
            found = 0; isStatic = 0
            do current over self~lineage(className)
              if self~classes~hasIndex(current) then do m over self~classes[current]["members"]; if m["name"] = member, wordpos(m["node"], "method field declared") > 0 then do; found = 1; if m["static"] = 1 then isStatic = 1; end; end
            end
            if found & \isStatic then return .CppValue~new("memberptr", .CppDir~of("class", className, "member", member))
            if found, self~staticPlace(className, .nil, member) = .nil then return .CppValue~new("functionptr", name)
          end
        end
        if node["operand"]["node"] = "index", self~isStill(node["operand"]) then do
          object = self~eval(node["operand"]["object"], scope, thisObject)
          indexValue = self~plainIndex(self~eval(node["operand"]["index"], scope, thisObject), object)
          if right(object~type, 2) = "[]" then do
            if indexValue~value < 0 | indexValue~value > object~value~items then ,
              raise syntax 93.900 additional ("address out of bounds - UB refused")
            return .CppValue~new(left(object~type, length(object~type) - 2) || "*", .CppDir~of("holder", object~value, "key", indexValue~value + 1))
          end
        end
        ref = self~lvalue(node["operand"], scope, thisObject)
        target = ref["holder"][ref["key"]]
        return .CppValue~new(target~type || "*", ref)
      end
      if op = "*" then do
        pointerValue = self~eval(node["operand"], scope, thisObject)
        if pointerValue~type = "functionptr" then return pointerValue
        if right(pointerValue~type, 2) = "[]" then pointerValue = self~decayed(pointerValue)
        if left(pointerValue~type, 9) = "optional<" then return self~unboxed(pointerValue)
        if pointerValue~value~isA(.CppObject) then do
          m = self~findMethod(pointerValue~value~className, "operator*", 0)
          if m = .nil then raise syntax 93.900 additional ("class" pointerValue~value~className "has no operator* - refused")
          return self~invoke(m, .array~new, pointerValue~value)
        end
        if pointerValue~value~isA(.Directory), pointerValue~value~hasIndex("effective") then do
          baseType = self~boundType(left(pointerValue~type, length(pointerValue~type) - 1))
          eff = pointerValue~value["effective"]
          if self~classes~hasIndex(eff), self~classes~hasIndex(baseType) then if self~classIsA(eff, baseType) | self~classIsA(baseType, eff) then eff = baseType
          if eff \= baseType, eff \= "void", \((eff = "int" & baseType = "unsigned") | (eff = "unsigned" & baseType = "int")) then ,
            raise syntax 93.900 additional ("effective type violation: allocation holds" eff "not" baseType "- UB refused")
        end
        if pointerValue~value~isA(.Directory), pointerValue~value~hasIndex("offset"), pointerValue~value["offset"] \= 0 then ,
          raise syntax 93.900 additional ("one-past-end dereference - UB refused")
        if pointerValue~value = .nil then raise syntax 93.900 additional ("null pointer dereference - UB refused")
        if pointerValue~value~isA(.Directory), pointerValue~value~hasIndex("expired"), pointerValue~value["expired"][1] then ,
          raise syntax 93.900 additional ("iterator invalidated by reallocation - UB refused")
        ref = pointerValue~value
        if ref["holder"]~isA(.Array), ref["key"] > ref["holder"]~items then ,
          raise syntax 93.900 additional ("one-past-end dereference - UB refused")
        target = ref["holder"][ref["key"]]
        if target~partial then raise syntax 93.900 additional ("partially initialized read - UB refused")
        if target~expired then raise syntax 93.900 additional ("dangling pointer dereference - UB refused")
        if \target~initialized then raise syntax 93.900 additional ("uninitialized read through pointer - UB refused")
        return target
      end
      if op = "++", node["operand"]["node"] = "name" then do
        cell = self~cellOf(node["operand"]["name"], scope, thisObject)
        if cell \= .nil then if wordpos(cell~type, "inserter outiter") > 0 then return cell
      end
      if op = "++" | op = "--" then do
        if node["operand"]["node"] = "name" then self~noteModification(node["operand"]["name"])
        savedModified = self~modifiedNames
        self~modifiedNames = .directory~new
        operandValue = self~eval(node["operand"], scope, thisObject)
        self~modifiedNames = savedModified
        if operandValue~value~isA(.CppObject) then do
          m = self~findMethod(operandValue~value~className, "operator" || op, 0)
          if m \= .nil then return self~invoke(m, .array~new, operandValue~value)
        end
        ref = self~lvalue(node["operand"], scope, thisObject)
        current = ref["holder"][ref["key"]]
        delta = 1
        if op = "--" then delta = -1
        if current~value~isA(.Directory), current~value~hasIndex("key") then do
          current~value = self~shifted(current~value, delta)
          return current
        end
        updated = self~convert(self~stepped(current, delta), current~type)
        current~value = updated~value
        updated = current
        ref["holder"][ref["key"]] = updated
        return updated
      end
      operand = self~eval(node["operand"], scope, thisObject)
      if op = "!", left(operand~type, 9) = "function<" then do; via = self~freeFunction("operator!", .array~of(operand)); if via \= "" then return self~callFunction(via, .array~of(operand), thisObject); end
      select
        when operand~value~isA(.CppObject), wordpos(op, "- + ! ~") > 0 then do
          m = self~findMethod(operand~value~className, "operator" || op, 0)
          via = ""; if m = .nil then via = self~freeFunction("operator" || op, .array~of(operand))
          if via \= "" then return self~callFunction(via, .array~of(operand), thisObject)
          if m = .nil then do
            plain = self~plainOf(operand, 0); if op = "!" then plain = self~convert(operand, "bool")
            if plain \= .nil then return self~eval(.CppDir~of("node", "unary", "op", op, "operand", .CppDir~of("node", "cell", "cell", plain)), scope, thisObject)
          end
          if m \= .nil then return self~invoke(m, .array~new, operand~value)
          if op = "!" then return .CppValue~new("bool", \self~truthOf(operand))
          raise syntax 93.900 additional ("no operator" op "in" operand~type)
        end
        when op = "-" & left(operand~type, 9) = "duration<" then return self~timeOp("*", operand, .CppValue~new("int", -1), scope, thisObject)
        when op = "+" & left(operand~type, 9) = "duration<" then return operand
        when op = "-" then do
          promoted = operand~type
          if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
          if promoted = "int", operand~value = -2147483648 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
          if cppWidth(promoted) > 0 then return .CppValue~new(promoted, cppNegate(operand~value))
          if (promoted = "long" | promoted = "long long"), operand~value = -9223372036854775808 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
          return self~convert(.CppValue~new("raw", -operand~value), promoted)
        end
        when op = "+" then do
          if pos("|" || operand~type || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then return .CppValue~new("int", operand~value)
          return operand
        end
        when op = "!" then return .CppValue~new("bool", \self~truthOf(operand))
        when op = "~" & left(operand~type, 7) = "bitset<" then do
          numeric digits 1300
          return .CppValue~new(operand~type, 2 ** self~typeParts(operand~type)[1] - 1 - operand~value)
        end
        when op = "~" then do
          promoted = operand~type
          if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
          return self~convert(.CppValue~new("raw", -operand~value - 1), promoted)
        end
        otherwise raise syntax 93.900 additional ("bad unary" op)
      end
    end
    when node["node"] = "postfix" then do
      if node["operand"]["node"] = "name" then do
        cell = self~cellOf(node["operand"]["name"], scope, thisObject)
        if cell \= .nil then if wordpos(cell~type, "inserter outiter") > 0 then return cell
      end
      if node["operand"]["node"] = "name" then self~noteModification(node["operand"]["name"])
      savedModified = self~modifiedNames
      self~modifiedNames = .directory~new
      operandValue = self~eval(node["operand"], scope, thisObject)
      self~modifiedNames = savedModified
      if operandValue~value~isA(.CppObject) then do
        m = self~findMethod(operandValue~value~className, "operator" || node["op"], 1)
        if m \= .nil then return self~invoke(m, .array~of(.CppValue~new("int", 0)), operandValue~value)
        m = self~findMethod(operandValue~value~className, "operator" || node["op"], 0)
        if m \= .nil then do
          oldObject = operandValue~copy
          self~invoke(m, .array~new, operandValue~value)
          return oldObject
        end
      end
      ref = self~lvalue(node["operand"], scope, thisObject)
      current = ref["holder"][ref["key"]]
      if current~isConst then raise syntax 93.900 additional ("increment of const - refused")
      delta = 1
      if node["op"] = "--" then delta = -1
      old = current~copy
      if right(current~type, 1) = "*", current~value~isA(.Directory) then do
        oldRef = .CppDir~of("holder", current~value["holder"], "key", current~value["key"])
        old = .CppValue~new(current~type, oldRef)
        current~value = .CppDir~of("holder", current~value["holder"], "key", current~value["key"] + delta)
        ref["holder"][ref["key"]] = current
        return old
      end
      if current~type = ".iterator" then do
        old = .CppValue~new(".iterator", self~shifted(current~value, 0)); current~value = self~shifted(current~value, delta)
        return old
      end
      converted = self~convert(self~stepped(current, delta), current~type)
      current~value = converted~value
      ref["holder"][ref["key"]] = current
      return old
    end
    when node["node"] = "assign" then do
      if node["left"]["node"] = "call", node["left"]["callee"]["node"] = "name", wordpos(node["left"]["callee"]["name"], "tie std::tie") > 0 then do
        given = self~eval(node["right"], scope, thisObject)
        parts = self~boundParts(given, node["left"]["args"]~items); held = .array~new
        do part over parts; held~append(self~place(self~named(part), "auto")); end              /* std::tie(a, b) = std::make_pair(b, a) */
        do pi = 1 to held~items
          target = node["left"]["args"][pi]
          if target["node"] = "name", wordpos(target["name"], "ignore std::ignore") > 0 then iterate
          at = self~lvalue(target, scope, thisObject); self~put(at["holder"][at["key"]], held[pi])
        end
        return given
      end
      if node["left"]["node"] = "index" then do
        object = self~eval(node["left"]["object"], scope, thisObject)
        if object~value~isA(.Directory), object~value~hasIndex("bytePointer") then do
          index = self~eval(node["left"]["index"], scope, thisObject)~value
          if object~value~hasIndex("allocBytes"), index >= object~value["allocBytes"] then ,
            raise syntax 93.900 additional ("byte index out of bounds - UB refused")
          right = self~eval(node["right"], scope, thisObject)
          cell = object~value["holder"][object~value["key"]]
          if cell~expired then raise syntax 93.900 additional ("use after free - UB refused")
          if cell~value~isA(.Directory) then do
            if index > 0, right~value \= 0 then ,
              raise syntax 93.900 additional ("pointer representation corruption - UB refused")
            return right
          end
          if cell~value~isA(.CppObject) then do
            fake = .CppDir~of("node", "sizeof", "type", cell~value~className)
            structSize = self~eval(fake, scope, thisObject)~value
            if index >= structSize then raise syntax 93.900 additional ("byte index out of bounds - UB refused")
            decl = self~classes[cell~value~className]
            offset = 0
            handled = 0
            do m over decl["members"]
              if m["node"] = "field" then do
                fieldSize = 8
                if m["type"] = "char" | m["type"] = "bool" then fieldSize = 1
                if m["type"] = "int" | m["type"] = "unsigned" | m["type"] = "float" then fieldSize = 4
                if m["type"] = "short" then fieldSize = 2
                alignment = fieldSize
                if alignment > 8 then alignment = 8
                if offset // alignment \= 0 then offset += alignment - (offset // alignment)
                if index >= offset, index < offset + fieldSize then do
                  fieldCell = cell~value~fields[m["name"]]
                  byteIndex = index - offset
                  oldByte = trunc(fieldCell~value / (256 ** byteIndex)) // 256
                  if oldByte < 0 then oldByte += 256
                  fieldCell~value = fieldCell~value - oldByte * (256 ** byteIndex) + (right~value // 256) * (256 ** byteIndex)
                  fieldCell~initialized = 1
                  handled = 1
                  leave
                end
                offset += fieldSize
              end
            end
            if \handled then cell~value~fields["__pad" || index] = .CppValue~new("unsigned char", right~value // 256)
            return right
          end
          if cell~type = "int" | cell~type = "unsigned" | cell~type = "float" then do
            if index >= 4 then raise syntax 93.900 additional ("byte index out of bounds - UB refused")
          end
          numeric digits 40
          oldByte = trunc(cell~value / (256 ** index)) // 256
          if oldByte < 0 then oldByte += 256
          cell~value = cell~value - oldByte * (256 ** index) + (right~value // 256) * (256 ** index)
          if \cell~initialized then cell~partial = 1
          cell~initialized = 1
          self~recordWrite("byte", "", cell)
          return right
        end
      end
      if node["left"]["node"] = "unary", node["left"]["op"] = "*" then do                 /* *out++ = x; with an inserter */
        inside = node["left"]["operand"]; if inside["node"] = "postfix" | (inside["node"] = "unary" & inside["op"] = "++") then inside = inside["operand"]
        if inside["node"] = "name" then do
          cell = self~cellOf(inside["name"], scope, thisObject)
          if cell \= .nil then if wordpos(cell~type, "inserter outiter") > 0 then do; right = self~eval(node["right"], scope, thisObject); self~emit(cell, right); return right; end
        end
      end
      right = self~eval(node["right"], scope, thisObject)                     /* C++17: the right side is done first */
      if right~category = 0, \right~value~isA(.CppObject), \right~value~isA(.Array), node["left"]["node"] \= "name" then if self~isNumber(right) | right(right~type, 1) = "*" then do; now = .CppValue~new(right~type, right~value); now~tainted = right~tainted; now~initialized = right~initialized; now~lastWriter = right~lastWriter; now~partial = right~partial; right = now; end
      self~modifiedNames = .directory~new
      ref = self~lvalue(node["left"], scope, thisObject)
      if node["op"] = "=" then if self~assignWhole(ref["holder"][ref["key"]], right) then do
        existing = ref["holder"][ref["key"]]
        if existing~isConst then raise syntax 93.900 additional ("assignment to const - refused")
        if node["left"]["node"] = "name" then if self~constOf(node["left"], scope, thisObject) = 1 then raise syntax 93.900 additional ("assignment through a const reference - does not compile")
        if node["left"]["node"] = "name" then self~noteModification(node["left"]["name"])
        self~recordWrite(ref["key"], "", existing)
        return existing
      end
      if node["op"] = "=", node["right"]["node"] = "initlist" then do
        into = ref["holder"][ref["key"]]; intoType = into~type
        if into~value~isA(.CppObject), into~type \= "pair" then intoType = into~value~className
        if intoType \= "pair" then right = self~elementFrom(right, intoType)
        else if right~value~isA(.CppObject) then nop
        else raise syntax 93.900 additional ("a pair from this list - not supported yet")
      end
      if node["left"]["node"] = "name" then do
        /* C++17: in every assignment the right side is done before the left */
        self~modifiedNames~remove(node["left"]["name"])
        self~noteModification(node["left"]["name"])
      end
      if node["op"] \= "=" then do
        current = ref["holder"][ref["key"]]
        if current~value~isA(.CppObject) then do
          compoundMethod = self~findMethod(current~value~className, "operator" || node["op"], 1)
          if compoundMethod \= .nil then do
            return self~invoke(compoundMethod, .array~of(right), current~value)
          end
        end
        binaryOp = left(node["op"], length(node["op"]) - 1)
        if current~type = "string", self~isNumber(right) then do
          if binaryOp \= "+" then raise syntax 93.900 additional (node["op"] "of a string and a number - does not compile")
          right = self~convert(right, "char")
        end
        fake = .CppDir~of("node", "binary", "op", binaryOp, -
          "left", .CppDir~of("node", "cell", "cell", .CppValue~new(current~type, current~value)), -
          "right", .CppDir~of("node", "cell", "cell", right))
        right = self~evalBinary(fake, scope, thisObject)
      end
      existing = ref["holder"][ref["key"]]
      if existing~isConst then raise syntax 93.900 additional ("assignment to const - refused")
      if node["left"]["node"] = "name" then if self~constOf(node["left"], scope, thisObject) = 1 then raise syntax 93.900 additional ("assignment through a const reference - does not compile")
      targetType = existing~type
      if node["left"]["node"] = "unary", self~isStill(node["left"]["operand"]) then do
        pointerValue = self~eval(node["left"]["operand"], scope, thisObject)
        if right(pointerValue~type, 1) = "*" then targetType = left(pointerValue~type, length(pointerValue~type) - 1)
      end
      if node["left"]["node"] = "index", self~isStill(node["left"]["object"]) then do
        objectValue = self~eval(node["left"]["object"], scope, thisObject)
        if right(objectValue~type, 1) = "*" then targetType = left(objectValue~type, length(objectValue~type) - 1)
      end
      if node["op"] = "=", existing~value~isA(.CppObject), right~value~isA(.CppObject) then if existing~value~className = "pair", right~value~className = "pair", \self~classes~hasIndex("pair") then do
        self~assignMembers("pair", right, existing~value, right~category > 0)
        return existing
      end
      if node["op"] = "=", existing~value~isA(.CppObject) then do
        assignMethod = self~findMethod(existing~value~className, "operator=", 1, .array~of(right))
        if assignMethod \= .nil then return self~invoke(assignMethod, .array~of(right), existing~value)
        if right~value~isA(.CppObject), self~classIsA(right~value~className, existing~value~className) then do
          self~assignMembers(existing~value~className, right, existing~value, right~category > 0 & self~movesByMember(existing~value~className))
          existing~initialized = 1
          self~recordWrite(ref["key"], "", existing)
          return existing
        end
      end
      if node["op"] = "=", (left(targetType, 11) = "shared_ptr<" | left(targetType, 11) = "unique_ptr<") then do
        if existing == right then return existing
        old = .CppValue~new(existing~type, existing~value)
        if self~isSmart(right~type) then existing~value = self~place(right, targetType)~value
        else if right~value~isA(.Directory) then existing~value = right~value; else existing~value = .nil
        existing~initialized = 1
        self~releaseSmart(old)
        self~recordWrite(ref["key"], "", existing)
        return existing
      end
      if node["op"] = "=", targetType = "string", self~isNumber(right) then right = self~convert(right, "char")
      if node["op"] = "=", (right~category = 2 & (existing~value~isA(.Array) | existing~type = "string")) | (self~isOrdered(existing) & self~isOrdered(right)) then converted = self~place(right, targetType)
      else converted = self~convert(right, targetType)
      if node["left"]["node"] = "member" then do                                /* a bit field keeps its bits */
        bits = self~bitsOf(node["left"], scope, thisObject)
        if bits > 0, datatype(converted~value, "W") then do
          kept = converted~value // 2 ** bits; if kept < 0 then kept += 2 ** bits
          if pos("unsigned", targetType) = 0, kept >= 2 ** (bits - 1) then kept -= 2 ** bits
          converted = .CppValue~new(targetType, kept)
        end
      end
      if node["left"]["node"] = "unary", self~isStill(node["left"]["operand"]) then do
        pointerValue = self~eval(node["left"]["operand"], scope, thisObject)
        if pointerValue~value~isA(.Directory), right(pointerValue~type, 1) = "*" then pointerValue~value["effective"] = targetType
      end
      /* mutate in place so references (shared CppValue) see the write */
      oldText = existing~toString
      existing~value = converted~value
      existing~type = converted~type; if self~isOrdered(existing) then do; existing~keyCells = converted~keyCells; existing~inOrder = .nil; end
      existing~tainted = converted~tainted
      existing~initialized = 1
      ref["holder"][ref["key"]] = existing
      if ref~hasIndex("stringCell") then self~writeBack(ref)
      self~recordWrite(ref["key"], oldText, existing)
      return existing
    end
    when node["node"] = "ternary" then do
      condValue = self~eval(node["cond"], scope, thisObject)
      self~modifiedNames = .directory~new
      if self~truthOf(condValue) then selected = self~eval(node["then"], scope, thisObject)
      else selected = self~eval(node["else"], scope, thisObject)
      thenType = self~inferType(node["then"], scope, thisObject)
      elseType = self~inferType(node["else"], scope, thisObject)
      common = self~commonType(thenType, elseType)
      if selected~value~isA(.CppObject) then return selected              /* an lvalue stays one */
      if common \= "", self~isPlainType(common), \(thenType = elseType & common = selected~type) then return self~convert(selected, common)
      return selected
    end
    when node["node"] = "cast" then do
      if right(node["type"], 1) = "*", node["operand"]["node"] = "unary", node["operand"]["op"] = "&", node["operand"]["operand"]["node"] = "name" then do
        constCell = scope~lookup(node["operand"]["operand"]["name"])
        if constCell \= .nil, constCell~isConst then raise syntax 93.900 additional ("cast away const - refused")
      end
      return self~convert(self~eval(node["operand"], scope, thisObject), node["type"])
    end
    when node["node"] = "sizeofpack" then do
      pack = scope~lookup(node["name"]); if pack \= .nil then return .CppValue~new("size_t", pack~value~items)
      own = .nil; if self~callDepth > 0 then own = self~bindingStack[self~callDepth]
      if own \= .nil then if own~hasIndex("sizeof..." || node["name"]) then return .CppValue~new("size_t", own["sizeof..." || node["name"]])
      raise syntax 93.900 additional ("sizeof...(" || node["name"] || ") here - not supported yet")
    end
    when node["node"] = "sizeof" then return .CppValue~new("size_t", word(self~sizeOf(node["type"]), 1 + node~hasIndex("aligned")))
    when node["node"] = "sizeofexpr" then do
      exprNode = node["expr"]
      if exprNode["node"] = "literal", exprNode["type"] = "string" then ,
        return .CppValue~new("size_t", length(exprNode["value"]) + 1)
      if exprNode["node"] = "assign" then do
        operandType = self~inferType(exprNode["left"], scope, thisObject)
        if operandType \= "" then do
          fake = .CppDir~of("node", "sizeof", "type", operandType)
          return self~eval(fake, scope, thisObject)
        end
      end
      if exprNode["node"] = "postfix" | exprNode["node"] = "unary" then do
        operandType = self~inferType(exprNode["operand"], scope, thisObject)
        if exprNode["node"] = "unary", wordpos(exprNode["op"], "+ - ~ !") > 0 then operandType = self~inferType(exprNode, scope, thisObject)
        if exprNode["node"] = "unary", exprNode["op"] = "*" then do
          if right(operandType, 1) = "*" then operandType = left(operandType, length(operandType) - 1)
          else if right(operandType, 2) = "[]" then operandType = left(operandType, length(operandType) - 2)
        end
        if operandType \= "" then do
          fake = .CppDir~of("node", "sizeof", "type", operandType)
          return self~eval(fake, scope, thisObject)
        end
      end
      if exprNode["node"] = "index" then do
        objectType = self~inferType(exprNode["object"], scope, thisObject)
        if right(objectType, 2) = "[]" then do
          rowCell = scope~lookup(exprNode["object"]["name"])
          if rowCell \= .nil, rowCell~value~isA(.Array), rowCell~value~items > 0 then do
            row = rowCell~value[1]
            if row~value~isA(.Array) then return .CppValue~new("size_t", word(self~sizeOf(left(objectType, pos("[", objectType) - 1)), 1) * row~value~items)
          end
        end
      end
      if node["expr"]["node"] = "name" then do
        found = self~cellOf(node["expr"]["name"], scope, thisObject)
        if found \= .nil then value = found
        else value = self~eval(node["expr"], scope, thisObject)
      end
      else value = self~eval(node["expr"], scope, thisObject)
      if right(value~type, 2) = "[]" then do
        elemType = left(value~type, length(value~type) - 2)
        if right(elemType, 2) = "[]", value~value~items > 0 then do
          row = value~value[1]
          fakeExpr = .CppDir~of("node", "sizeofexpr", "expr", .CppDir~of("node", "literal", "type", elemType, "value", row~value))
          return .CppValue~new("size_t", self~eval(fakeExpr, scope, thisObject)~value * value~value~items)
        end
        fake = .CppDir~of("node", "sizeof", "type", elemType)
        return .CppValue~new("size_t", self~eval(fake, scope, thisObject)~value * value~value~items)
      end
      fake = .CppDir~of("node", "sizeof", "type", value~type)
      return self~eval(fake, scope, thisObject)
    end
    when node["node"] = "index" then do
      object = self~eval(node["object"], scope, thisObject)
      if left(object~type, 7) = "bitset<" then do
        at = self~eval(node["index"], scope, thisObject)~value
        if at < 0 | at >= self~typeParts(object~type)[1] then raise syntax 93.900 additional ("index beyond a bitset - UB refused")
        return .CppValue~new("bool", (object~value % 2 ** at) // 2)
      end
      if \object~value~isA(.Array), left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<" | left(object~type, 9) = "weak_ptr<" then do
        ptrIndex = self~eval(node["index"], scope, thisObject)~value
        return object~value["holder"][object~value["key"] + ptrIndex]
      end
      if object~type = "string" | object~type = "string_view" then do
        strIndex = self~eval(node["index"], scope, thisObject)~value
        if strIndex < 0 | strIndex >= length(object~value) then ,
          raise syntax 93.900 additional ("string index out of bounds - UB refused")
        return self~charOf(object, strIndex + 1)
      end
      if left(object~type, 7) = "mdspan<" then do
        indexNode = node["index"]
        row = self~eval(indexNode["left"], scope, thisObject)~value
        col = self~eval(indexNode["right"], scope, thisObject)~value
        if row < 0 | row >= object~value["rows"] | col < 0 | col >= object~value["cols"] then ,
          raise syntax 93.900 additional ("mdspan index out of bounds - UB refused")
        return object~value["cells"][row * object~value["cols"] + col + 1]
      end
      if object~value~isA(.Directory), object~value~hasIndex("bytePointer") then do
        index = self~eval(node["index"], scope, thisObject)~value
        if object~value~hasIndex("allocBytes"), index >= object~value["allocBytes"] then ,
          raise syntax 93.900 additional ("byte index out of bounds - UB refused")
        cell = object~value["holder"][object~value["key"]]
        if cell~expired then raise syntax 93.900 additional ("use after free - UB refused")
        if cell~value~isA(.Directory) then return .CppValue~new("unsigned char", 0)
        if cell~value~isA(.CppObject) then do
          fake = .CppDir~of("node", "sizeof", "type", cell~value~className)
          structSize = self~eval(fake, scope, thisObject)~value
          if index >= structSize then raise syntax 93.900 additional ("byte index out of bounds - UB refused")
          if cell~value~fields~hasIndex("__pad" || index) then return cell~value~fields["__pad" || index]
          decl = self~classes[cell~value~className]
          offset = 0
          do m over decl["members"]
            if m["node"] = "field" then do
              fieldSize = 8
              if m["type"] = "char" | m["type"] = "bool" then fieldSize = 1
              if m["type"] = "int" | m["type"] = "unsigned" | m["type"] = "float" then fieldSize = 4
              if m["type"] = "short" then fieldSize = 2
              alignment = fieldSize
              if alignment > 8 then alignment = 8
              if offset // alignment \= 0 then offset += alignment - (offset // alignment)
              if index >= offset, index < offset + fieldSize then do
                fieldCell = cell~value~fields[m["name"]]
                byteIndex = index - offset
                byte = trunc(fieldCell~value / (256 ** byteIndex)) // 256
                if byte < 0 then byte += 256
                return .CppValue~new("unsigned char", byte)
              end
              offset += fieldSize
            end
          end
          raise syntax 93.900 additional ("indeterminate padding byte read - refused")
        end
        if cell~type = "int" | cell~type = "unsigned" | cell~type = "float" then do
          if index >= 4 then raise syntax 93.900 additional ("byte index out of bounds - UB refused")
        end
        if \cell~initialized then raise syntax 93.900 additional ("uninitialized byte read - UB refused")
        numeric digits 40
        byte = trunc(cell~value / (256 ** index)) // 256
        if byte < 0 then byte += 256
        return .CppValue~new("unsigned char", byte)
      end
      if object~value~isA(.CppObject) then do
        self~objectConst = self~constOf(node["object"], scope, thisObject)
        indexValue = self~eval(node["index"], scope, thisObject); m = self~findMethod(object~value~className, "operator[]", 1, .array~of(indexValue))
        if m \= .nil then return self~invoke(m, .array~of(indexValue), object~value)
        raise syntax 93.900 additional ("no operator[] in" object~type)
      end
      ref = self~lvalue(node, scope, thisObject)
      cell = ref["holder"][ref["key"]]
      if cell~expired then raise syntax 93.900 additional ("dangling array access - UB refused")
      if \cell~initialized then raise syntax 93.900 additional ("uninitialized array read - UB refused")
      return cell
    end
    when node["node"] = "member" then do
      object = self~arrowed(node, self~eval(node["object"], scope, thisObject))
      if object~type = "object" then object = .CppValue~new(object~value~className, object~value)
      if left(object~type, 9) = "optional<" then object = self~unboxed(object)
      if self~isSmart(object~type) then do
        if object~value = .nil then raise syntax 93.900 additional ("null pointer member - UB refused")
        object = object~value["holder"][object~value["key"]]
      end
      if right(object~type, 1) = "*" | left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<" | left(object~type, 9) = "weak_ptr<" then ,
        object = object~value["holder"][object~value["key"]]
      if object~type = ".iterator" then do
        self~settle(object~value); object = object~value["holder"][object~value["key"]]
        if object = .nil then raise syntax 93.900 additional ("end iterator dereference - UB refused")
      end
      if (left(object~type, 5) = "pair<" | left(object~type, 6) = "tuple<") & object~value~isA(.Array) then do
        if node["member"] = "first" then return object~value[1]
        if node["member"] = "second" then return object~value[2]
      end
      if object~value~isA(.CppObject) then do
        self~alive(object~value); object = self~unnamedOf(object, node["member"])
        if object~value~fields~hasIndex(node["member"]) then do
          cell = object~value~fields[node["member"]]
          decl0 = self~classes[object~value~className]
          if decl0 \= .nil, decl0["kind"] = "union" then do
            do m0 over decl0["members"]
              if m0["node"] = "field", m0["name"] = node["member"], right(m0["type"], 2) = "[]" then do
                byteCells = .array~new
                if cell~value~isA(.Array) | wordpos(left(m0["type"], length(m0["type"]) - 2), "unsigned_char char uint8_t std::uint8_t"~changestr("_", " ")) = 0 & left(m0["type"], length(m0["type"]) - 2) \= "unsigned char" then return cell
                parse value self~sizeOf(cell~type) with size .; bytesAre = left(m0["type"], length(m0["type"]) - 2)
                if \cell~initialized then do; if m0["arraySize"] = .nil | \cell~initialized then raise syntax 93.900 additional ("the bytes of a union before anything is written - not supported yet"); end
                do bi = 1 to size; byteCells~append(.CppByteCell~new(cell, bi, self, bytesAre)); end
                return .CppValue~new(m0["type"], byteCells)
              end
            end
          end
          if cell~expired then raise syntax 93.900 additional ("dangling struct member - UB refused")
          if \cell~initialized then raise syntax 93.900 additional ("uninitialized struct member read - UB refused")
          decl = self~classes[object~value~className]
          if decl \= .nil, decl["kind"] = "union" then do
            do m over decl["members"]
              if m["node"] = "field", m["name"] = node["member"], m["type"] \= cell~type then do
                if cell~value~isA(.CppObject) | cell~value~isA(.Array) | right(m["type"], 1) = "]" | self~sameNumber(m["type"], cell~type) then iterate
                parse value self~sizeOf(m["type"]) with size .
                return self~fromBytes(self~bytesOf(self~leavesAt(.CppDir~of("holder", .array~of(cell), "key", 1), size, "a union"), size), m["type"])
              end
            end
          end
          return cell
        end
        at = self~staticPlace(object~value~className, object~value~typeBindings, node["member"]); if at \= .nil then return at["holder"][at["key"]]
        raise syntax 93.900 additional ("no member" node["member"] "in" object~type)
      end
      if node["member"] = "npos", wordpos(object~type, "string string_view") > 0 then return .CppValue~new("size_t", 18446744073709551615)
      raise syntax 93.900 additional ("member access on non-object" object~type)
    end
    when node["node"] = "lambda" then do
      captures = .directory~new
      do cap over node["captures"]
        if cap~hasIndex("init") then do
          captures[cap["name"]] = self~place(self~eval(cap["init"], scope, thisObject), "auto")
          iterate
        end
        captured = scope~lookup(cap["name"])
        if cap["byRef"] then captures[cap["name"]] = captured
        else captures[cap["name"]] = self~place(captured, "auto")
      end
      if node["captureAll"] = "&" then do
        s2 = scope
        do while s2 \= .nil
          do varName over s2~vars
            if \captures~hasIndex(varName) then captures[varName] = s2~vars[varName]
          end
          s2 = s2~parent
        end
      end
      if node["captureAll"] = "=" then do
        s2 = scope
        do while s2 \= .nil
          do varName over s2~vars
            if \captures~hasIndex(varName) then captures[varName] = s2~vars[varName]~copy
          end
          s2 = s2~parent
        end
      end
      ownCaptures = .array~new
      do cap over node["captures"]; if \(cap~hasIndex("byRef") & cap["byRef"] = 1) then do; if captures[cap["name"]]~value~isA(.CppObject) | self~isSmart(captures[cap["name"]]~type) then ownCaptures~append(captures[cap["name"]]); end; end
      byValue = .array~new
      do cap over node["captures"]; if cap["byRef"] \= 1 then byValue~append(cap["name"]); end
      if node["captureAll"] = "=" then do capturedName over captures; if \byValue~hasItem(capturedName) then byValue~append(capturedName); end
      around = .nil; if self~callDepth > 0 then around = self~bindingStack[self~callDepth]
      lambda = .CppDir~of("returns", node["returns"], "thisObject", thisObject, "bindings", around, "byValue", byValue, "ownCaptures", ownCaptures, "params", node["params"], "body", node["body"], "captures", captures, "scopeVars", scope~vars, "type", "lambda")
      closure = .CppValue~new("lambda", lambda)
      closure~category = 1
      if ownCaptures~items > 0 then return self~fresh(closure)
      return closure
    end
    when node["node"] = "call" then return self~evalCall(node, scope, thisObject)
    otherwise raise syntax 93.900 additional ("cannot evaluate" node["node"])
  end
::method commonType
  numeric digits 40
  use strict arg a, b
  if a = "" | b = "" then return ""
  if a = b then return a
  if a = "float80" | b = "float80" then return "float80"
  if a = "double" | b = "double" then return "double"
  if a = "float" | b = "float" then return "float"
  ranks = .CppDir~of("bool", 1, "char", 2, "signed char", 2, "unsigned char", 2, "short", 3, "unsigned short", 3, "int", 4, "unsigned", 5, "long", 6, "unsigned long", 7, "long long", 6, "size_t", 7)
  if \ranks~hasIndex(a) | \ranks~hasIndex(b) then return ""
  if ranks[a] < 4, ranks[b] < 4 then return "int"
  if ranks[a] >= ranks[b] then return a
  return b
::method promotedType                      /* what arithmetic makes of a small type */
  numeric digits 40
  use strict arg type
  if pos("|" || type || "|", "|bool|char|signed char|unsigned char|short|unsigned short|") > 0 then return "int"
  return type
::method inferType
  numeric digits 40
  use strict arg node, scope, thisObject
  select
    when node["node"] = "literal" then do
      if node~hasIndex("litType") then return node["litType"]
      return node["type"]
    end
    when node["node"] = "name" then do
      cell = self~cellOf(node["name"], scope, thisObject)
      if cell \= .nil then return cell~type
      do key over self~functions
        parse var key fnName "/" .
        if fnName = node["name"] then return "functionptr"
      end
      return ""
    end
    when node["node"] = "unary" then do
      if node["op"] = "!" then return "bool"
      operandType = self~inferType(node["operand"], scope, thisObject)
      if wordpos(node["op"], "- + ~") > 0 then return self~promotedType(operandType)
      return operandType
    end
    when node["node"] = "ternary" then return self~commonType(self~inferType(node["then"], scope, thisObject), self~inferType(node["else"], scope, thisObject))
    when node["node"] = "cast" then return node["type"]
    when node["node"] = "call" then do
      if node["callee"]["node"] = "name" then do
        key = node["callee"]["name"] || "/" || node["args"]~items
        if self~functions~hasIndex(key) then return self~functions[key][1]["type"]
      end
      return ""
    end
    when node["node"] = "binary" then do
      if wordpos(node["op"], "== != < > <= >= && ||") > 0 then return "bool"
      leftType = self~promotedType(self~inferType(node["left"], scope, thisObject))
      if node["op"] = "<<" | node["op"] = ">>" then return leftType
      return self~commonType(leftType, self~promotedType(self~inferType(node["right"], scope, thisObject)))
    end
    otherwise return ""
  end
::method evalBinary
  expose output input inputPos
  numeric digits 40
  use strict arg node, scope, thisObject
  op = node["op"]
  if self~ownLogic, op = "&&" | op = "||" then do                              /* a && of the program's own takes both sides */
    left = self~eval(node["left"], scope, thisObject)
    if \self~isNumber(left) then do
      right = self~eval(node["right"], scope, thisObject)
      via = self~freeFunction("operator" || op, .array~of(left, right)); if via \= "" then return self~callFunction(via, .array~of(left, right), thisObject)
      return .CppValue~new("bool", self~evalBinary(.CppDir~of("node", "binary", "op", op, "left", .CppDir~of("node", "cell", "cell", self~convert(left, "bool")), "right", .CppDir~of("node", "cell", "cell", self~convert(right, "bool"))), scope, thisObject)~value)
    end
    node = .CppDir~of("node", "binary", "op", op, "left", .CppDir~of("node", "cell", "cell", left), "right", node["right"])
  end
  if op = "&&" then do
    left = self~eval(node["left"], scope, thisObject)
    if \self~truthOf(left) then return .CppValue~new("bool", 0)
    self~modifiedNames = .directory~new
    return .CppValue~new("bool", self~truthOf(self~eval(node["right"], scope, thisObject)))
  end
  if op = "||" then do
    left = self~eval(node["left"], scope, thisObject)
    if self~truthOf(left) then return .CppValue~new("bool", 1)
    self~modifiedNames = .directory~new
    return .CppValue~new("bool", self~truthOf(self~eval(node["right"], scope, thisObject)))
  end
  left = self~eval(node["left"], scope, thisObject)
  if self~timed then if pos("|", op) = 0, op \= ",", \(op = ">>" & wordpos(left~type, "istream stringstream ifstream") > 0) then do
    right = self~eval(node["right"], scope, thisObject)
    if self~isTime(left) | self~isTime(right) then return self~timeOp(op, left, right, scope, thisObject)
    node = .CppDir~of("node", "binary", "op", op, "left", .CppDir~of("node", "cell", "cell", left), "right", .CppDir~of("node", "cell", "cell", right))
  end
  if left(left~type, 9) = "optional<", wordpos(op, "== != < > <= >=") > 0 then return self~optionalOrder(op, left, self~eval(node["right"], scope, thisObject))
  if left(left~type, 7) = "atomic<" then left = .CppValue~new(self~elementType(left~type), left~value)
  if left~type = ".iterator" then do
    rightIter = self~asIterator(self~eval(node["right"], scope, thisObject))
    if left~value~isA(.Directory) then self~settle(left~value)
    if rightIter~type = ".iterator" then do
      if rightIter~value~isA(.Directory) then self~settle(rightIter~value)
      if op = "-", left~value~hasIndex("owner") then raise syntax 93.900 additional ("- of two iterators of a" left(left~value["owner"]~type, pos("<", left~value["owner"]~type) - 1) "- does not compile")
      if op = "-" then return .CppValue~new("long", left~value["key"] - rightIter~value["key"])
      if op = "==" then return .CppValue~new("bool", left~value["key"] = rightIter~value["key"])
      if op = "!=" then return .CppValue~new("bool", left~value["key"] \= rightIter~value["key"])
    end
    if op = "+" then return .CppValue~new(".iterator", self~shifted(left~value, rightIter~value))
    if op = "-" then return .CppValue~new(".iterator", self~shifted(left~value, -rightIter~value))
  end
  if op = "|" then do
    rightNode = node["right"]
    if rightNode["node"] = "name", pos("enumerate", rightNode["name"]) > 0 then do
      resultItems = .array~new
      itemIndex = 0
      do item over left~value
        pairObject = .CppObject~new("pair")
        pairObject~fields["first"] = .CppValue~new("int", itemIndex)
        pairObject~fields["second"] = item~copy
        resultItems~append(.CppValue~new("pair", pairObject))
        itemIndex += 1
      end
      return .CppValue~new("vector<pair>", resultItems)
    end
    if rightNode["node"] = "name", pos("reverse", rightNode["name"]) > 0 then do
      resultItems = .array~new
      do ri = left~value~items to 1 by -1
        resultItems~append(left~value[ri]~copy)
      end
      return .CppValue~new("vector<int>", resultItems)
    end
    if rightNode["node"] = "call" then do
      calleeName = ""
      if rightNode["callee"]["node"] = "name" then calleeName = rightNode["callee"]["name"]
      if pos("take", calleeName) > 0 | pos("drop", calleeName) > 0 then do
        countWanted = self~eval(rightNode["args"][1], scope, thisObject)~value
        resultItems = .array~new
        itemIndex = 0
        do item over left~value
          itemIndex += 1
          if pos("take", calleeName) > 0, itemIndex <= countWanted then resultItems~append(item~copy)
          if pos("drop", calleeName) > 0, itemIndex > countWanted then resultItems~append(item~copy)
        end
        return .CppValue~new("vector<int>", resultItems)
      end
      if pos("enumerate", calleeName) > 0 then do
        resultItems = .array~new
        itemIndex = 0
        do item over left~value
          pairObject = .CppObject~new("pair")
          pairObject~fields["first"] = .CppValue~new("int", itemIndex)
          pairObject~fields["second"] = item~copy
          resultItems~append(.CppValue~new("pair", pairObject))
          itemIndex += 1
        end
        return .CppValue~new("vector<pair>", resultItems)
      end
      if pos("filter", calleeName) > 0 | pos("transform", calleeName) > 0 then do
        lambdaValue = self~eval(rightNode["args"][1], scope, thisObject)
        resultItems = .array~new
        do item over left~value
          if pos("filter", calleeName) > 0 then do
            if self~callLambda(lambdaValue, .array~of(item), thisObject)~truthy then resultItems~append(item~copy)
          end
          else resultItems~append(self~callLambda(lambdaValue, .array~of(item), thisObject)~copy)
        end
        return .CppValue~new("vector<int>", resultItems)
      end
    end
  end
  if left(left~type, 5) = "simd<" then do
    right = self~eval(node["right"], scope, thisObject)
    simdItems = .array~new
    do si = 1 to left~value~items
      lv = left~value[si]~value
      rv = right~value[si]~value
      select
        when op = "+" then simdItems~append(.CppValue~new("int", lv + rv))
        when op = "-" then simdItems~append(.CppValue~new("int", lv - rv))
        when op = "*" then simdItems~append(.CppValue~new("int", lv * rv))
        otherwise simdItems~append(.CppValue~new("int", lv))
      end
    end
    return .CppValue~new(left~type, simdItems)
  end
  if op = "<=>" then do
    right = self~eval(node["right"], scope, thisObject)
    if left~value~isA(.CppObject) | right~value~isA(.CppObject) then do
      which = self~threeWay(left, right, thisObject)
      if which \= .nil then return .CppValue~new("ordering", which)
    end
    return .CppValue~new("ordering", self~order(left, right))
  end
  if op = ">>", wordpos(left~type, "istream stringstream ifstream") > 0 then return self~readInto(left, node["right"], scope, thisObject)
  else do
    if op = "<<" | op = ">>" then self~modifiedNames = .directory~new
    right = self~eval(node["right"], scope, thisObject)
    if left(right~type, 9) = "optional<", wordpos(op, "== != < > <= >=") > 0 then return self~optionalOrder(op, left, right)
    if left(right~type, 7) = "atomic<" then right = .CppValue~new(self~elementType(right~type), right~value)
  end
  if left(left~type, 7) = "bitset<" then return self~bitsetWork(op, left, right)
  if (op = "&" | op = "|" | op = "^") & datatype(left~value, "N") & datatype(right~value, "N") then do
    numeric digits 40
    lv = trunc(left~value); rv = trunc(right~value)
    if lv < 0 then lv += 18446744073709551616
    if rv < 0 then rv += 18446744073709551616
    result = 0; bit = 1
    do 64
      lb = lv // 2; rb = rv // 2
      select
        when op = "&" then outBit = lb & rb
        when op = "|" then outBit = lb | rb
        otherwise outBit = lb \= rb
      end
      if outBit then result += bit
      lv = trunc(lv / 2); rv = trunc(rv / 2); bit = bit * 2
    end
    common = self~commonType(left~type, right~type)
    if common = "" then common = "int"
    if pos("|" || common || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then common = "int"
    return self~convert(.CppValue~new("raw", result), common)
  end
  if (op = "<<" | op = ">>") & \left~value~isA(.CppObject) & \right~value~isA(.CppObject) & left~type \= "ostream" & left~type \= "stringstream" & left~type \= "istream" & left~type \= "ifstream" & left~type \= "ofstream" then do
    numeric digits 40
    width = 32; if left~type = "size_t" | pos("long", left~type) > 0 then width = 64
    if right~value < 0 | right~value >= width then raise syntax 93.900 additional ("shift out of range - UB refused")
    promoted = left~type
    if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
    if op = "<<" then do
      return self~convert(.CppValue~new("raw", trunc(left~value * (2 ** right~value))), promoted)
    end
    if left~value >= 0 then return self~convert(.CppValue~new("raw", trunc(left~value / (2 ** right~value))), promoted)
    return self~convert(.CppValue~new("raw", -trunc((-left~value + (2 ** right~value) - 1) / (2 ** right~value))), promoted)
  end
  if op = "<<", wordpos(left~type, "ostream stringstream ofstream") > 0 then do
    if self~enumTypes~hasIndex(right~type) then do; via = self~freeFunction("operator<<", .array~of(left, right)); if via \= "" then do; self~callFunction(via, .array~of(left, right), thisObject); return left; end; end
    if right~value~isA(.CppObject) then do
      via = self~freeFunction("operator<<", .array~of(left, right)); if via \= "" then do; self~callFunction(via, .array~of(left, right), thisObject); return left; end
      right = self~plainOf(right)
    end
    else if pos("<", right~type) > 0 then do
      via = self~freeFunction("operator<<", .array~of(left, right)); if via \= "" then do; self~callFunction(via, .array~of(left, right), thisObject); return left; end
    end
    self~writeTo(left, right)
    return left
  end
  if left~type = ".iterator", op = "+" | op = "-" then do
    delta = right~value
    if op = "-" then delta = -delta
    return .CppValue~new(".iterator", .CppDir~of("holder", left~value["holder"], "key", left~value["key"] + delta))
  end
  /* pointer arithmetic and equality */
  leftPtr = right(left~type, 1) = "*" | left(left~type, 11) = "unique_ptr<" | left(left~type, 11) = "shared_ptr<"
  rightPtr = right(right~type, 1) = "*" | left(right~type, 11) = "unique_ptr<" | left(right~type, 11) = "shared_ptr<"
  leftArray = right(left~type, 2) = "[]"
  rightArray = right(right~type, 2) = "[]"
  if (leftPtr | leftArray) & (op = "+" | op = "-") & datatype(right~value, "N") then do
    if leftArray then ref = .CppDir~of("holder", left~value, "key", 1)
    else ref = left~value
    if ref = .nil then raise syntax 93.900 additional ("null pointer arithmetic - UB refused")
    delta = right~value
    if op = "-" then delta = -delta
    if \datatype(ref["key"], "N") then do
      offset = 0
      if ref~hasIndex("offset") then offset = ref["offset"]
      newOffset = offset + delta
      if newOffset < 0 | newOffset > 1 then raise syntax 93.900 additional ("pointer out of bounds - UB refused")
      return .CppValue~new(left~type, .CppDir~of("holder", ref["holder"], "key", ref["key"], "offset", newOffset))
    end
    newKey = ref["key"] + delta
    holderSize = 0
    if ref["holder"]~isA(.Array) then holderSize = ref["holder"]~items
    if newKey < 1 | newKey > holderSize + 1 then raise syntax 93.900 additional ("pointer out of bounds - UB refused")
    newRef = .CppDir~of("holder", ref["holder"], "key", newKey)
    if ref~hasIndex("allocBytes") then newRef["allocBytes"] = ref["allocBytes"]
    if ref~hasIndex("effective") then newRef["effective"] = ref["effective"]
    if ref~hasIndex("heapId") then newRef["heapId"] = ref["heapId"]
    ptrType = left~type
    if leftArray then ptrType = left(left~type, length(left~type) - 2) || "*"
    return .CppValue~new(ptrType, newRef)
  end
  if (leftPtr | leftArray) & (rightPtr | rightArray) & op = "-" then do
    if leftArray then lref = .CppDir~of("holder", left~value, "key", 1)
    else lref = left~value
    if rightArray then rref = .CppDir~of("holder", right~value, "key", 1)
    else rref = right~value
    if \datatype(lref["key"], "N") then do
        if lref["key"] \= rref["key"] then ,
          raise syntax 93.900 additional ("pointer difference between unrelated objects - UB refused")
        lo = 0; ro = 0
        if lref~hasIndex("offset") then lo = lref["offset"]
        if rref~hasIndex("offset") then ro = rref["offset"]
        return .CppValue~new("long", lo - ro)
      end
      return .CppValue~new("long", lref["key"] - rref["key"])
  end
  if (leftPtr | leftArray) & (rightPtr | rightArray) & (op = "==" | op = "!=") then do
    if leftArray then lref2 = .CppDir~of("holder", left~value, "key", 1)
    else lref2 = left~value
    if rightArray then rref2 = .CppDir~of("holder", right~value, "key", 1)
    else rref2 = right~value
    equal = 0
    if lref2 = .nil & rref2 = .nil then equal = 1
    else if lref2 \= .nil & rref2 \= .nil then ,
      equal = self~samePlace(lref2, rref2)
    if op = "!=" then equal = \equal
    return .CppValue~new("bool", equal)
  end
  if (leftPtr | leftArray) & (rightPtr | rightArray) & wordpos(op, "< > <= >=") > 0 then do
    left = self~decayed(left); right = self~decayed(right)
    if left~value = .nil | right~value = .nil then return .CppValue~new("bool", 0)
    if left~value["holder"] \== right~value["holder"] then raise syntax 93.900 additional ("the order of pointers into different objects - refused")
    lk = left~value["key"]; rk = right~value["key"]
    select
      when op = "<" then return .CppValue~new("bool", lk < rk)
      when op = ">" then return .CppValue~new("bool", lk > rk)
      when op = "<=" then return .CppValue~new("bool", lk <= rk)
      otherwise return .CppValue~new("bool", lk >= rk)
    end
  end
  if (left~type = "exception_ptr" | right~type = "exception_ptr") & (op = "==" | op = "!=") then do
    a = left~value; b = right~value; if left~type = "nullptr" then a = .nil; if right~type = "nullptr" then b = .nil
    return .CppValue~new("bool", (a == b) = (op = "=="))
  end
  if (leftPtr | rightPtr) & (op = "==" | op = "!=") then do
    equal = 0
    if leftPtr & (right~type = "nullptr" | (datatype(right~value, "N") & right~value = 0)) then equal = left~value = .nil
    else if rightPtr & (left~type = "nullptr" | (datatype(left~value, "N") & left~value = 0)) then equal = right~value = .nil
    else if leftPtr & rightPtr then do
      if left~value = .nil & right~value = .nil then equal = 1
      else if left~value \= .nil & right~value \= .nil then ,
        equal = self~samePlace(left~value, right~value)
    end
    if op = "!=" then equal = \equal
    return .CppValue~new("bool", equal)
  end
  if left~type = "functionptr" | right~type = "functionptr" then do
    equal = left~value = right~value
    if op = "!=" then equal = \equal
    return .CppValue~new("bool", equal)
  end
  if wordpos(op, "< > <= >= == !=") > 0, (self~isOrdered(left) & self~isOrdered(right) | left~type = "string" | right~type = "string" | left(left~type, 4) = "pair" | (left~value~isA(.Array) & right~value~isA(.Array))) then do
    if op = "==" | op = "!=" then do
      alike = self~same(left, right)
      if op = "!=" then alike = \alike
      return .CppValue~new("bool", alike)
    end
    which = self~order(left, right)
    select
      when op = "<" then return .CppValue~new("bool", which < 0)
      when op = ">" then return .CppValue~new("bool", which > 0)
      when op = "<=" then return .CppValue~new("bool", which <= 0)
      otherwise return .CppValue~new("bool", which >= 0)
    end
  end
  if left~value~isA(.CppObject) then do
    m = self~findMethod(left~value~className, "operator" || op, 1, .array~of(right))
    if m \= .nil then return self~invoke(m, .array~of(right), left~value)
  end
  if left~value~isA(.CppObject) | right~value~isA(.CppObject) | self~enumTypes~hasIndex(left~type) | self~enumTypes~hasIndex(right~type) then do
    via = self~freeFunction("operator" || op, .array~of(left, right)); if via \= "" then return self~callFunction(via, .array~of(left, right), thisObject)
  end
  if left~value~isA(.CppObject) | right~value~isA(.CppObject) then do
    turned = self~madeUp(op, left, right, thisObject); if turned \= .nil then return turned
    if left~value~isA(.CppObject) then left = self~plainOf(left)
    if right~value~isA(.CppObject) then right = self~plainOf(right)
    return self~evalBinary(.CppDir~of("node", "binary", "op", op, "left", .CppDir~of("node", "cell", "cell", left), "right", .CppDir~of("node", "cell", "cell", right)), scope, thisObject)
  end
  if left~type = "string" | right~type = "string" then do
    select
      when op = "+" then do
        if left~type = "string", left~isLiteral = 1, self~isNumber(right) then return self~combine("+", self~convert(left, "char*"), right, scope, thisObject)      /* "abc" + 1 is a place in it */
        if right~type = "string", right~isLiteral = 1, self~isNumber(left) then return self~combine("+", self~convert(right, "char*"), left, scope, thisObject)
        if left~isLiteral = 1 & right~isLiteral = 1 then raise syntax 93.900 additional ("+ of two literals - does not compile")
        if (self~isNumber(left) & left~type \= "char") | (self~isNumber(right) & right~type \= "char") then raise syntax 93.900 additional ("+ of" left~type "and" right~type "- does not compile")
        joined = .CppValue~new("string", left~toString || right~toString)
        joined~tainted = left~tainted | right~tainted
        return joined
      end
      when op = "==" then return .CppValue~new("bool", left~toString = right~toString)
      when op = "!=" then return .CppValue~new("bool", left~toString \= right~toString)
      when op = "<" then return .CppValue~new("bool", left~toString < right~toString)
      when op = ">" then return .CppValue~new("bool", left~toString > right~toString)
      otherwise raise syntax 93.900 additional ("bad string op" op)
    end
  end
  lv = left~value
  rv = right~value
  if left~type = "char", \datatype(lv, "N") then lv = c2d(lv)
  if right~type = "char", \datatype(rv, "N") then rv = c2d(rv)
  isDouble = cppWidth(left~type) > 0 | cppWidth(right~type) > 0
  if isDouble, \left~value~isA(.Directory), \right~value~isA(.Directory) then do
    bits = 53; made = "double"
    bits = max(cppWidth(left~type), cppWidth(right~type)); made = word("float double float80", wordpos(bits, "24 53 64"))
    lv = cppNearest(lv, bits); rv = cppNearest(rv, bits)
    if pos(op, "+-*/") > 0 then return .CppValue~new(made, cppFloat(op, lv, rv, bits))
    which = cppCompare(lv, rv)
    select
      when op = "==" then return .CppValue~new("bool", which == 0)
      when op = "!=" then return .CppValue~new("bool", which \== 0)
      when op = "<" then return .CppValue~new("bool", which == -1)
      when op = ">" then return .CppValue~new("bool", which == 1)
      when op = "<=" then return .CppValue~new("bool", which == 0 | which == -1)
      when op = ">=" then return .CppValue~new("bool", which == 0 | which == 1)
      otherwise raise syntax 93.900 additional (op "of" left~type "and" right~type "- does not compile")
    end
  end
  resultType = "int"
  if isDouble then resultType = "double"
  if \isDouble then do
    numeric digits 40
    if left~type = "size_t" | right~type = "size_t" | (pos("unsigned", left~type) > 0 & pos("long", left~type) > 0) | ,
       (pos("unsigned", right~type) > 0 & pos("long", right~type) > 0) then do
      resultType = "unsigned long"
      lv = lv // 18446744073709551616
      if lv < 0 then lv += 18446744073709551616
      rv = rv // 18446744073709551616
      if rv < 0 then rv += 18446744073709551616
    end
    else if pos("long", left~type) > 0 | pos("long", right~type) > 0 then resultType = "long"
    else if (left~type = "unsigned" | right~type = "unsigned") then do
      resultType = "unsigned"
      lv = lv // 4294967296
      if lv < 0 then lv += 4294967296
      rv = rv // 4294967296
      if rv < 0 then rv += 4294967296
    end
    numeric digits 40
  end
  if \isDouble, wordpos(op, "+ - *") > 0 then do
    select
      when op = "+" then r = lv + rv
      when op = "-" then r = lv - rv
      otherwise r = lv * rv
    end
    if resultType = "int", r > 2147483647 | r < -2147483648 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
    if resultType = "long", r > 9223372036854775807 | r < -9223372036854775808 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
    if resultType = "unsigned" then return self~convert(.CppValue~new("raw", r), "unsigned")
    if resultType = "unsigned long" then return self~convert(.CppValue~new("raw", r), "unsigned long")
    return .CppValue~new(resultType, r)
  end
  select
    when op = "/" then do
      if rv = 0 then raise syntax 93.900 additional ("division by zero - UB refused")
      if resultType = "int" & lv = -2147483648 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      if lv = -9223372036854775808 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      return .CppValue~new(resultType, lv % rv)
    end
    when op = "%" then do
      if rv = 0 then raise syntax 93.900 additional ("modulo by zero - UB refused")
      if resultType = "int" & lv = -2147483648 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      return self~convert(.CppValue~new("raw", lv // rv), resultType)
    end
    when op = "==" then do
      return .CppValue~new("bool", lv = rv)
    end
    when op = "!=" then return .CppValue~new("bool", lv \= rv)
    when op = "<" then return .CppValue~new("bool", lv < rv)
    when op = ">" then return .CppValue~new("bool", lv > rv)
    when op = "<=" then return .CppValue~new("bool", lv <= rv)
    when op = ">=" then return .CppValue~new("bool", lv >= rv)
    when op = "<<" then do
      if lv < 0 then raise syntax 93.900 additional ("left shift of negative value - UB refused")
      if rv < 0 | rv >= 32 then raise syntax 93.900 additional ("shift out of range - UB refused")
      return .CppValue~new("int", lv * (2 ** rv))
    end
    when op = ">>" then do
      if rv < 0 | rv >= 32 then raise syntax 93.900 additional ("shift out of range - UB refused")
      if lv >= 0 then return .CppValue~new("int", trunc(lv / (2 ** rv)))
      return .CppValue~new("int", -trunc((-lv + (2 ** rv) - 1) / (2 ** rv)))
    end
    when op = "&" then return self~convert(.CppValue~new("long", self~bitwise(lv, rv, "and")), resultType)
    when op = "|" then return self~convert(.CppValue~new("long", self~bitwise(lv, rv, "or")), resultType)
    when op = "^" then return self~convert(.CppValue~new("long", self~bitwise(lv, rv, "xor")), resultType)
    otherwise raise syntax 93.900 additional ("bad binary op" op)
  end
::method bitwise
  use strict arg a, b, mode
  numeric digits 40
  if a < 0 then a += 18446744073709551616
  if b < 0 then b += 18446744073709551616
  result = 0
  bit = 1
  do 64
    abit = a // 2
    bbit = b // 2
    select
      when mode = "and" & abit = 1 & bbit = 1 then result += bit
      when mode = "or" & (abit = 1 | bbit = 1) then result += bit
      when mode = "xor" & abit \= bbit then result += bit
      otherwise nop
    end
    a = trunc(a / 2)
    b = trunc(b / 2)
    bit *= 2
  end
  return result
::method isVirtual                         /* here or in any class above */
  expose classes
  numeric digits 40
  use strict arg className, member
  do current over self~lineage(className)
    if \classes~hasIndex(current) then iterate
    do m over classes[current]["members"]
      if m["node"] = "method", m["name"] = member, m~hasIndex("virtual"), m["virtual"] then return 1
    end
  end
  return 0
::method findMethod
  expose classes
  numeric digits 40
  use strict arg className, member, arity, args = .nil
  if args \= .nil then return self~bestMethod(className, member, args)
  do current over self~lineage(className)
    decl = classes[current]
    if decl = .nil then iterate
    do m over decl["members"]
      if m["node"] = "method", m["name"] = member then do
        effectiveArity = m["params"]~items
        do p over m["params"]
          if p["type"] = "explicitthis" then effectiveArity -= 1
        end
        requiredArity = effectiveArity
        do p over m["params"]
          if p~hasIndex("default"), p["default"] \= .nil then requiredArity -= 1
        end
        if m["requires"]~isA(.Array) then if \self~constraintsHold(m, .array~new) then iterate
        if arity >= requiredArity, arity <= effectiveArity then return self~constTwin(decl, m)
      end
    end
  end
  return .nil
::method bitsetString
  numeric digits 40
  use strict arg object
  size = 8
  parse value object~type with "bitset<" size ">"
  out = ""
  n = object~value
  do i = 1 to size
    out = (n // 2) || out
    n = trunc(n / 2)
  end
  return out
::method callLambda
  numeric digits 40
  use strict arg lambdaValue, args, thisObject
  lambdaScope = .CppScope~new(self~globals)
  do capName over lambdaValue~value["captures"]
    lambdaScope~define(capName, lambdaValue~value["captures"][capName])
  end
  if lambdaValue~value~hasIndex("scopeVars") then do
    do varName over lambdaValue~value["scopeVars"]
      if \lambdaScope~vars~hasIndex(varName) then lambdaScope~define(varName, lambdaValue~value["scopeVars"][varName])
    end
  end
  returns = "auto"; if lambdaValue~value~hasIndex("returns") then returns = lambdaValue~value["returns"]
  own = thisObject; if lambdaValue~value~hasIndex("thisObject") then own = lambdaValue~value["thisObject"]
  decl = .CppDir~of("node", "function", "type", returns, "name", "lambda", "params", lambdaValue~value["params"], "body", lambdaValue~value["body"], "closure", lambdaScope)
  if lambdaValue~value~hasIndex("bindings"), lambdaValue~value["bindings"] \= .nil then self~pendingBindings = lambdaValue~value["bindings"]~copy
  lambdaResult = self~invoke(decl, args, own)
  return lambdaResult
::method formatPrintf
  numeric digits 40
  use strict arg format, args
  out = ""
  argIndex = 2
  i = 1
  do while i <= length(format)
    ch = substr(format, i, 1)
    if ch \= "%" then do
      out ||= ch
      i += 1
      iterate
    end
    if substr(format, i + 1, 1) = "%" then do
      out ||= "%"
      i += 2
      iterate
    end
    j = i + 1
    flags = ""
    do while pos(substr(format, j, 1), "-+ #0") > 0
      flags ||= substr(format, j, 1)
      j += 1
    end
    width = ""
    if substr(format, j, 1) = "*" then do
      if argIndex > args~items then raise syntax 93.900 additional ("printf with too few arguments - UB refused")
      width = args[argIndex]~value; argIndex += 1; j += 1
      if width < 0 then do; width = -width; flags ||= "-"; end
    end
    do while datatype(substr(format, j, 1), "W")
      width ||= substr(format, j, 1)
      j += 1
    end
    precision = ""
    dotted = 0
    if substr(format, j, 1) = "." then do
      j += 1; dotted = 1
      if substr(format, j, 1) = "*" then do; if argIndex > args~items then raise syntax 93.900 additional ("printf with too few arguments - UB refused"); precision = args[argIndex]~value; argIndex += 1; j += 1; end
      do while datatype(substr(format, j, 1), "W")
        precision ||= substr(format, j, 1)
        j += 1
      end
    end
    if dotted, precision = "" then precision = 0
    size = ""
    do while j <= length(format) & pos(substr(format, j, 1), "hlzjtL") > 0
      size ||= substr(format, j, 1); j += 1
    end
    spec = substr(format, j, 1)
    if argIndex > args~items then raise syntax 93.900 additional ("printf with too few arguments - UB refused")
    value = args[argIndex]; front = ""
    argIndex += 1
    select
      when pos(spec, "diuxXo") > 0 & spec \== "" then do
        if self~numberOf(value~type)~type = "void" & \self~enumTypes~hasIndex(value~type) | wordpos(value~type, "double float float80") > 0 then raise syntax 93.900 additional ("%" || spec "of a" value~type "- UB refused")
        number = value~value; bits = 32; if verify(size, "lzjt", "M") > 0 then bits = 64
        given = 32; if pos("long", value~type) > 0 | value~type = "size_t" then given = 64
        if given \= bits then raise syntax 93.900 additional ("%" || size || spec "of a" value~type "- UB refused")
        if size = "h" then bits = 16; if size = "hh" then bits = 8
        number = number // 2 ** bits; if number < 0 then number += 2 ** bits
        if pos(spec, "di") > 0, number >= 2 ** (bits - 1) then number -= 2 ** bits
        select
          when pos(spec, "xX") > 0 then do; text = strip(d2x(number), "L", "0"); if spec == "x" then text = lower(text); if pos("#", flags) > 0, number \= 0 then front = "0"spec; end
          when spec == "o" then do; text = ""; do while number > 0; text = (number // 8) || text; number = number % 8; end; if pos("#", flags) > 0 then text = "0"text; end
          otherwise do
            text = abs(number); if text = 0 then text = ""
            if number < 0 then front = "-"
            else if spec \== "u", pos("+", flags) > 0 then front = "+"
            else if spec \== "u", pos(" ", flags) > 0 then front = " "
          end
        end
        if text == "", \dotted | precision > 0 then text = "0"
        if dotted then do; if length(text) < precision then text = right(text, precision, "0"); flags = changestr("0", flags, ""); end
      end
      when spec = "c" then do
        if datatype(value~value, "N") then text = d2c(trunc(value~value))
        else text = left(value~toString, 1)
      end
      when spec = "s" then do
        if value~type = "string" & \value~isLiteral | \(self~isText(value) | value~type = "char[]") then raise syntax 93.900 additional ("%s of a" value~type "- UB refused")
        text = self~upToZero(value); if dotted then text = left(text, min(length(text), precision))
      end
      when pos(spec, "fFeEgGaA") > 0 then do
        if cppWidth(value~type) = 0 | (value~type = "float80") \= (pos("L", size) > 0) then raise syntax 93.900 additional ("%" || spec "of a" value~type "- UB refused")
        numericValue = value~value; wide = cppWidth(value~type)
        if precision = "" then precision = 6
        select
          when pos(spec, "fF") > 0 then text = cppFixed(numericValue, precision, wide)
          when pos(spec, "eE") > 0 then text = cppScientific(numericValue, precision, wide)
          when pos(spec, "gG") > 0 then text = cppGeneral(numericValue, precision, wide)
          otherwise raise syntax 93.900 additional ("%a - not supported yet")
        end
        if spec == "E" | spec == "G" | spec == "F" then text = translate(text)
        if left(text, 1) = "-" then do; front = "-"; text = substr(text, 2); end
        else if pos("+", flags) > 0 then front = "+"
        else if pos(" ", flags) > 0 then front = " "
      end
      otherwise raise syntax 93.900 additional ("%" || spec "- not supported yet")
    end
    if pos("0", flags) > 0, pos("-", flags) = 0, pos(spec, "diuxXofFgGeE") > 0, width \= "" then text = right(text, max(length(text), width - length(front)), "0")
    text = front || text
    if width \= "", length(text) < width then do
      if pos("-", flags) > 0 then text = left(text, width); else text = right(text, width)
    end
    out ||= text
    i = j + 1
  end
  return out
::method evalCall
  expose classes
  numeric digits 40
  use strict arg node, scope, thisObject
  callee = node["callee"]
  if self~wholeStd, callee["node"] = "name", callee~hasIndex("templateArgs") then if wordpos(callee["name"], "vector deque list set map unordered_map unordered_set multiset multimap pair tuple array optional variant function queue stack priority_queue") > 0 then ,
    if \classes~hasIndex(callee["name"]), \self~functions~hasIndex(callee["name"] || "/" || node["args"]~items) then callee["name"] = "std::"callee["name"]
  if callee["node"] = "name" then if callee["name"] = "noexcept", node["args"]~items = 1 then do
    answer = self~canThrow(node["args"][1], scope, thisObject); if answer = .nil then raise syntax 93.900 additional ("noexcept of this - not supported yet")
    return .CppValue~new("bool", \answer)
  end
  if callee["node"] = "name" then if pos("::", callee["name"]) > 0 then if pos("::", callee["name"], pos("::", callee["name"]) + 2) > 0 then callee["name"] = self~classPath(callee["name"])
  if callee~hasIndex("templateArgs"), callee["node"] = "name" then do            /* std::is_same_v<T, int>, get<I>, make_unique<T>: here and now */
    plain = callee; callee = .CppDir~of; do key over plain; callee[key] = plain[key]; end
    callee["templateArgs"] = self~templateArgsOf(plain["templateArgs"], scope, thisObject)
    if self~parser~specials~items > 0 then do                                 /* P<int*>(..) and P<int*>::f(..) */
      callee["name"] = self~realHead(callee["name"]); parse value callee["name"] with head "::" rest
      if self~isSpecial(head) then do
        text = head || "<" || callee["templateArgs"]~toString("L", ",") || ">"
        if pos("::", rest) > 0 then do; text = self~memberType(text"::"left(rest, lastpos("::", rest) - 1)); rest = substr(rest, lastpos("::", rest) + 2); end
        if \classes~hasIndex(text) then raise syntax 93.900 additional ("the class" text "- not supported yet")
        text = classes[text]["name"]
        if rest = "" then return self~fresh(self~construct(text, self~evalArgs(node["args"], scope, thisObject)))
        found = self~findMethod(text, rest, node["args"]~items); if found = .nil then raise syntax 93.900 additional ("no function" rest "in" text)
        args = self~evalArgs(node["args"], scope, thisObject); found = self~findMethod(text, rest, args~items); if found["static"] \= 1 then if thisObject \= .nil then return self~invoke(found, args, thisObject)
        return self~invoke(found, args, .CppObject~new(text))
      end
    end
  end
  if callee["node"] = "member", callee["member"] = "get", node["args"]~items = 1, node["args"][1]["node"] = "name" then do
    args = .array~new; cell = self~cellOf(node["args"][1]["name"], scope, thisObject); if cell = .nil then args = self~evalArgs(node["args"], scope, thisObject); else args~append(cell)
  end
  else do; self~callNode = node; args = self~evalArgs(node["args"], scope, thisObject); end
  if callee["node"] = "member", callee["member"] = "flip", callee["object"]["node"] = "index", node["args"]~items = 0 then do     /* b[2].flip() */
    ref = self~lvalue(callee["object"], scope, thisObject); cell = ref["holder"][ref["key"]]
    if cell~type = "bool" then do; cell~value = \cell~value; return cell; end
  end
  if callee["node"] = "member" then do
    object = self~arrowed(callee, self~eval(callee["object"], scope, thisObject))
    if callee~hasIndex("templateArgs") then self~pendingTemplateArgs = self~templateArgsOf(callee["templateArgs"], scope, thisObject); else self~pendingTemplateArgs = .nil
    self~pendingFor = callee["member"]
    staticClass = ""
    if right(object~type, 1) = "*" then do
      staticClass = left(object~type, length(object~type) - 1)
      object = object~value["holder"][object~value["key"]]
    end
    if staticClass = "", callee["object"]["node"] = "call" then if callee["object"]["callee"]~hasIndex("templateArgs") & callee["object"]["callee"]["name"] = "static_cast" then do
      castTo = self~boundType(callee["object"]["callee"]["templateArgs"][1]); if right(castTo, 1) = "&" then staticClass = strip(castTo, "T", "&")
    end
    if staticClass = "", callee["object"]["node"] = "cast", right(callee["object"]["type"], 1) = "&" then staticClass = strip(strip(self~boundType(callee["object"]["type"]), "T", "&"))
    if staticClass = "", callee["object"]["node"] = "name" then do
      s = scope
      do while s \= .nil
        if s~refs~hasIndex(callee["object"]["name"]) then do; staticClass = s~refs[callee["object"]["name"]]; leave; end
        if s~vars~hasIndex(callee["object"]["name"]) then leave
        s = s~parent
      end
    end
    member = callee["member"]
    if callee~hasIndex("arrow"), callee["arrow"], object~type = ".iterator", object~value~isA(.Directory) then do               /* it->lock() is (*it).lock() */
      self~settle(object~value); pointee = object~value["holder"][object~value["key"]]
      if pointee~isA(.CppValue) then if self~isSmart(pointee~type) | left(pointee~type, 9) = "optional<" | left(pointee~type, 9) = "weak_ptr<" then do
        object = pointee; plain = callee; callee = .CppDir~of; do key over plain; callee[key] = plain[key]; end; callee["arrow"] = 0
      end
    end
    if callee~hasIndex("arrow"), callee["arrow"], left(object~type, 9) = "optional<" then object = self~unboxed(object)
    if callee~hasIndex("arrow"), callee["arrow"], (left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<") then do
      if \object~value~isA(.Directory) then raise syntax 93.900 additional ("null smart pointer dereference - UB refused")
      staticClass = self~elementType(object~type)
      object = object~value["holder"][object~value["key"]]
    end
    if left(object~type, 8) = "variant<" then do
      if member = "index" then return .CppValue~new("size_t", self~heldBy(object) - 1)
      if member = "valueless_by_exception" then return .CppValue~new("bool", 0)
      if member = "emplace" then do
        at = self~alternative(object~type, self~pendingTemplateArgs[1]); self~pendingTemplateArgs = .nil; type = self~typeParts(object~type)[at]
        made = self~builtWith(type, args)
        self~endValue(object); object~value = made
        return made
      end
    end
    told = 0
    if member = "what", object~value~isA(.CppObject), object~value~fields~hasIndex("message") then do
      told = 1; from = object~value~className; if callee["within"] \= .nil then from = callee["within"]
      if self~classes~hasIndex(from) then if self~findMethod(from, "what", 0) \= .nil then told = 0                     /* its own what() */
    end
    if told then do
      message = object~value~fields["message"]; if pos("00"x, message~toString) = 0 then return message
      return .CppValue~new(message~type, left(message~toString, pos("00"x, message~toString) - 1))
    end
    if object~value~isA(.CppObject), object~value~fields~hasIndex(member) then do
      fieldValue = object~value~fields[member]
      if self~isCallable(fieldValue) then return self~callable(fieldValue, args, thisObject)
      if args~items = 0 then return fieldValue
    end
    if object~type = "any" then do
      if member = "has_value" then return .CppValue~new("bool", object~value \= .nil)
      if member = "reset" then do; if object~value \= .nil then self~endValue(object~value); object~value = .nil; return .CppValue~new("void", 0); end
      if member = "type" then do
        if object~value = .nil then return .CppValue~new("type_info", "void")
        if object~value~value~isA(.CppObject), object~value~type \= "pair" then return .CppValue~new("type_info", object~value~value~className)
        return .CppValue~new("type_info", object~value~type)
      end
      if member = "emplace", callee~hasIndex("templateArgs") then do
        if object~value \= .nil then self~endValue(object~value); object~value = .nil; wanted = self~boundType(callee["templateArgs"][1])
        if self~classes~hasIndex(wanted) then object~value = self~construct(wanted, args); else if args~items = 1, pos("<", wanted) = 0 then object~value = self~store(args[1], wanted); else object~value = self~builtWith(wanted, args)
        object~value~category = 0; object~value~temporary = 0; return object~value
      end
    end
    if left(object~type, 10) = "allocator<" then do
      type = self~elementType(object~type)
      if member = "allocate" then return self~rawCells(self~rawMemory(args[1]~value * word(self~sizeOf(type), 1)), type"*")
      if member = "deallocate" then return self~callNamed("operator_delete", args~section(1, 1), thisObject)
      raise syntax 93.900 additional ("std::allocator has no" member "- not supported yet")
    end
    if object~type = "string" | object~type = "string_view" then do
      if object~isA(.CppView), wordpos(member, "length size empty") > 0 then do; many = object~many; if member = "empty" then return .CppValue~new("bool", many = 0); return .CppValue~new("size_t", many); end
      select
        when member = "length" | member = "size" then return .CppValue~new("size_t", length(object~value))
        when member = "compare" then do
          mine = object~value; its = args[args~items]~toString
          if args~items = 4 then its = left(args[3]~toString, args[4]~value)
          if args~items = 5 then do; its = args[3]~toString; if args[4]~value > length(its) then self~throwStd("out_of_range"); its = substr(its, args[4]~value + 1, min(args[5]~value, length(its) - args[4]~value)); end
          if args~items > 1 then do; if args[1]~value > length(mine) then self~throwStd("out_of_range"); mine = substr(mine, args[1]~value + 1, min(args[2]~value, length(mine) - args[1]~value)); end
          which = self~order(.CppValue~new("string", mine), .CppValue~new("string", its)); short = min(length(mine), length(its))
          if left(mine, short) == left(its, short) then which = length(mine) - length(its)
          return .CppValue~new("int", which)
        end
        when member = "front" | member = "back" then do
          if object~value == "" then raise syntax 93.900 additional (member "of an empty string - UB refused")
          if member = "front" then return self~charOf(object, 1)
          return self~charOf(object, length(object~value))
        end
        when member = "at" then do
          if args[1]~value < 0 | args[1]~value >= length(object~value) then do
            self~pendingThrow = .CppValue~new("string", "std::out_of_range")
            raise syntax 93.900 additional ("CPP_THROW")
          end
          return self~charOf(object, args[1]~value + 1)
        end
        when member = "empty" then return .CppValue~new("bool", object~value == "")
        when member = "replace" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          if args[1]~type = ".iterator" | args~items \= 3 then raise syntax 93.900 additional ("this form of string replace - not supported yet")
          if args[1]~value > length(cell~value) then do; self~pendingThrow = .CppValue~new("string", "std::out_of_range"); raise syntax 93.900 additional ("CPP_THROW"); end
          cell~value = left(cell~value, args[1]~value) || args[3]~toString || substr(cell~value, args[1]~value + args[2]~value + 1)
          return cell
        end
        when member = "substr" then do
          start = args[1]~value + 1
          rest = length(object~value) - start + 1                    /* no blanks beyond the end, as Rexx would add */
          if start < 1 | rest < 0 then do
            self~pendingThrow = .CppValue~new("string", "std::out_of_range")
            raise syntax 93.900 additional ("CPP_THROW")
          end
          if args~items > 1, args[2]~value >= 0, args[2]~value < rest then rest = args[2]~value
          if object~type = "string_view" then do; if \object~isA(.CppView) then object = self~viewOf(object); return object~part(start - 1, rest); end
          return .CppValue~new("string", substr(object~value, start, rest))
        end
        when wordpos(member, "remove_prefix remove_suffix") > 0 & object~isA(.CppView) & args~items = 1 then do
          many = args[1]~value; have = length(object~value); if many > have then raise syntax 93.900 additional (member "of more than there is - UB refused")
          if member = "remove_prefix" then object~narrow(many, have - many); else object~narrow(0, have - many)
          return .CppValue~new("void", 0)
        end
        when member = "find" then do
          startAt = 1
          if args~items > 1 then startAt = args[2]~value + 1
          what = args[1]~toString
          if what == "" then do; if startAt - 1 > length(object~value) then return .CppValue~new("size_t", 18446744073709551615); return .CppValue~new("size_t", startAt - 1); end
          foundAt = pos(what, object~value, startAt)
          if foundAt = 0 then return .CppValue~new("size_t", 18446744073709551615)
          return .CppValue~new("size_t", foundAt - 1)
        end
        when wordpos(member, "find_first_of find_first_not_of find_last_of find_last_not_of") > 0 then do
          set = args[1]~toString; text = object~value; hit = 0; wanted = pos("_not_", member) = 0
          if pos("first", member) > 0 then do
            from = 1; if args~items > 1 then from = args[2]~value + 1
            do at = from to length(text) until hit > 0; if (pos(substr(text, at, 1), set) > 0) = wanted then hit = at; end
          end
          else do
            from = length(text); if args~items > 1 then from = min(from, args[2]~value + 1)
            do at = from to 1 by -1 until hit > 0; if (pos(substr(text, at, 1), set) > 0) = wanted then hit = at; end
          end
          if hit = 0 then return .CppValue~new("size_t", 18446744073709551615)
          return .CppValue~new("size_t", hit - 1)
        end
        when member = "rfind" then do
          what = args[1]~toString; from = length(object~value); if args~items > 1 then from = min(from, args[2]~value + length(what))
          if what == "" then raise syntax 93.900 additional ("rfind of nothing - not supported yet")
          foundAt = 0; if from > 0 then foundAt = lastpos(what, object~value, from)
          if foundAt = 0 then return .CppValue~new("size_t", 18446744073709551615)
          return .CppValue~new("size_t", foundAt - 1)
        end
        when member = "contains" then return .CppValue~new("bool", pos(args[1]~toString, object~value) > 0)
        when member = "starts_with" then return .CppValue~new("bool", left(object~value, length(args[1]~toString)) == args[1]~toString)
        when member = "ends_with" then return .CppValue~new("bool", right(object~value, length(args[1]~toString)) == args[1]~toString)
        when member = "append" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          select
            when args~items = 1 then ref["holder"][ref["key"]]~value ||= args[1]~toString
            when args[1]~type = ".iterator" then ref["holder"][ref["key"]]~value ||= self~textOf(args[1], args[2])~value
            otherwise ref["holder"][ref["key"]]~value ||= self~textFrom(args)~value
          end
          return ref["holder"][ref["key"]]
        end
        when member = "insert" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          from = args[1]~value; given = args[args~items]
          if args~items > 3 then raise syntax 93.900 additional ("insert of a part of a string - not supported yet")
          if args~items = 3, args[3]~type \= "char" then do; given = .CppValue~new("string", left(args[2]~toString, args[3]~value)); args = args~section(1, 1)~~append(given); end
          if args[1]~type = ".iterator" then do
            if args~items \= 2 then raise syntax 93.900 additional ("string insert of a range - not supported yet")
            from = args[1]~value["key"] - 1; given = self~convert(given, "char")
          end
          if from < 0 | from > length(cell~value) then do; self~pendingThrow = .CppValue~new("string", "std::out_of_range"); raise syntax 93.900 additional ("CPP_THROW"); end
          given = given~toString; if args~items = 3 then given = copies(given, args[2]~value)
          cell~value = left(cell~value, from) || given || substr(cell~value, from + 1)
          if args[1]~type = ".iterator" then return .CppValue~new(".iterator", .CppDir~of("holder", self~charsOf(cell), "key", from + 1, "stringRef", 1, "stringCell", cell))
          return cell
        end
        when member = "erase" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          eraseCount = length(cell~value)
          from = 0; byPlace = 0; if args~items > 0 then from = args[1]~value
          if args~items > 1 then eraseCount = args[2]~value
          if args~items > 0, args[1]~type = ".iterator" then do
            byPlace = 1; from = args[1]~value["key"] - 1; eraseCount = 1
            if args~items > 1 then eraseCount = args[2]~value["key"] - 1 - from
            if eraseCount < 0 | from + eraseCount > length(cell~value) then raise syntax 93.900 additional ("erase beyond the end - UB refused")
          end
          if from < 0 | from > length(cell~value) then do; self~pendingThrow = .CppValue~new("string", "std::out_of_range"); raise syntax 93.900 additional ("CPP_THROW"); end
          cell~value = left(cell~value, from) || substr(cell~value, from + min(eraseCount, length(cell~value)) + 1)
          if byPlace then return .CppValue~new(".iterator", .CppDir~of("holder", self~charsOf(cell), "key", from + 1, "stringRef", 1, "stringCell", cell))
          return cell
        end
        when member = "push_back" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          if datatype(args[1]~value, "N") then ref["holder"][ref["key"]]~value ||= d2c(args[1]~value)
          else ref["holder"][ref["key"]]~value ||= args[1]~toString
          return .CppValue~new("void", 0)
        end
        when member = "pop_back" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          cell~value = left(cell~value, length(cell~value) - 1)
          return .CppValue~new("void", 0)
        end
        when member = "data" & object~type = "string" & \object~isLiteral & object~category = 0 then do        /* what is written there is written into the string */
          if object~chars~isA(.Array) then if object~chars~items = length(object~value) + 1 then return .CppValue~new("char*", .CppDir~of("holder", object~chars, "key", 1))
          cells = self~charsOf(object); cells~append(.CppCharCell~new(object, length(object~value) + 1, 1)); object~chars = cells
          return .CppValue~new("char*", .CppDir~of("holder", cells, "key", 1))
        end
        when member = "data" & object~type = "string_view" then do
          if object~chars~isA(.Directory) then if object~chars["text"] == object~value then return .CppValue~new("char*", .CppDir~of("holder", object~chars["cells"], "key", 1))
          cells = self~charsOf(object); do cell over cells; cell~initialized = 1; end
          object~chars = .CppDir~of("text", object~value, "cells", cells); return .CppValue~new("char*", .CppDir~of("holder", cells, "key", 1))
        end
        when member = "c_str" | member = "data" then do
          if object~chars~isA(.Directory) then if object~chars["text"] == object~value then return .CppValue~new("char*", .CppDir~of("holder", object~chars["cells"], "key", 1))
          made = self~convert(object, "char*"); if made~value~isA(.Directory) then object~chars = .CppDir~of("text", object~value, "cells", made~value["holder"])
          return made
        end
        when member = "clear" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          ref["holder"][ref["key"]]~value = ""
          return .CppValue~new("void", 0)
        end
        when member = "begin" then do
          charItems = self~charsOf(object)
          return .CppValue~new(".iterator", .CppDir~of("holder", charItems, "key", 1, "stringRef", 1, "stringCell", object))
        end
        when member = "end" then do
          charItems = self~charsOf(object)
          return .CppValue~new(".iterator", .CppDir~of("holder", charItems, "key", charItems~items + 1, "stringRef", 1, "stringCell", object))
        end
        when member = "rbegin" | member = "rend" then do
          return self~mirror(self~charsOf(object), .nil, member)
        end
        otherwise return self~moreOfString(object, member, args)
      end
    end
    if left(object~type, 15) = "priority_queue<" then do
      select
        when member = "push" | member = "emplace" then do
          if member = "emplace", self~classes~hasIndex(self~keyTypeOf(object)) then object~value~append(self~construct(self~keyTypeOf(object), args))
          else if args~items = 1 then object~value~append(self~store(args[1], self~keyTypeOf(object)))
          else if args~items = 2 then do
            pairObject = .CppObject~new("pair"); pairObject~fields["first"] = self~place(args[1], "auto"); pairObject~fields["second"] = self~place(args[2], "auto")
            object~value~append(.CppValue~new("pair", pairObject))
          end
          return .CppValue~new("void", 0)
        end
        when member = "top" then do
          if object~value~items = 0 then raise syntax 93.900 additional ("top of an empty priority_queue - UB refused")
          return object~value[self~topOf(object)]
        end
        when member = "pop" then do
          if object~value~items = 0 then raise syntax 93.900 additional ("pop of an empty priority_queue - UB refused")
          bestIndex = self~topOf(object)
          self~endValue(object~value[bestIndex])
          object~value~delete(bestIndex)
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
        otherwise raise syntax 93.900 additional ("priority_queue has no method" member)
      end
    end
    if left(object~type, 6) = "stack<" | left(object~type, 6) = "queue<" then do
      select
        when member = "push" | member = "emplace" then do
          elemType = self~elementType(object~type)
          if member = "emplace" then made = self~builtWith(elemType, args)
          else made = self~store(args[1], elemType)
          object~value~append(made)
          if member = "emplace" then return made
          return .CppValue~new("void", 0)
        end
        when member = "swap" then do; other = self~bound(args[1]); hold = object~value; object~value = other~value; other~value = hold; return .CppValue~new("void", 0); end
        when wordpos(member, "top front back pop") > 0, object~value~items = 0 then raise syntax 93.900 additional (member "of an empty container - UB refused")
        when member = "back" then return object~value[object~value~items]
        when member = "top" | member = "front" then do
          if left(object~type, 6) = "stack<" then return object~value[object~value~items]
          return object~value[1]
        end
        when member = "pop" then do
          object~value = object~value~section(1); at = 1; if left(object~type, 6) = "stack<" then at = object~value~items
          gone = object~value[at]; self~endValue(gone); gone~expired = 1; object~value~delete(at)
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
        otherwise raise syntax 93.900 additional ("stack/queue has no method" member)
      end
    end
    if left(object~type, 7) = "bitset<" then do
      if member = "count" then do
        n = object~value; found = 0
        do while n > 0
          found += n // 2
          n = trunc(n / 2)
        end
        return .CppValue~new("size_t", found)
      end
      if member = "to_string" then return .CppValue~new("string", self~bitsetString(object))
      size = self~typeParts(object~type)[1]; all = 2 ** size - 1
      if member = "to_ulong" | member = "to_ullong" then return .CppValue~new("unsigned long", object~value)
      if member = "size" then return .CppValue~new("size_t", size)
      if wordpos(member, "any none all") > 0 then return .CppValue~new("bool", word((object~value \= 0) (object~value = 0) (object~value = all), wordpos(member, "any none all")))
      if args~items = 0, wordpos(member, "set reset flip") > 0 then do
        if member = "set" then object~value = all; if member = "reset" then object~value = 0; if member = "flip" then object~value = all - object~value
        return object
      end
      if args~items > 0, wordpos(member, "set reset flip test") > 0 then if args[1]~value < 0 | args[1]~value >= size then self~throwStd("out_of_range")
      if member = "set", args~items = 2 then if \self~truthOf(args[2]) then member = "reset"
      if member = "set" | member = "reset" | member = "flip" | member = "test" then do
        bitIndex = args[1]~value
        bitValue = trunc(object~value / (2 ** bitIndex)) // 2
        if member = "test" then return .CppValue~new("bool", bitValue)
        ref = .CppDir~of("holder", .array~of(object), "key", 1)
        cell = ref["holder"][ref["key"]]
        if member = "set", bitValue = 0 then cell~value += 2 ** bitIndex
        if member = "reset", bitValue = 1 then cell~value -= 2 ** bitIndex
        if member = "flip" then cell~value += (1 - 2 * bitValue) * (2 ** bitIndex)
        return cell
      end
      raise syntax 93.900 additional ("bitset has no method" member)
    end
    if left(object~type, 7) = "future<" then do
      if member = "get" then return object~value
      raise syntax 93.900 additional ("future has no method" member)
    end
    if left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<" | left(object~type, 9) = "weak_ptr<" then do
      select
        when member = "get" then return .CppValue~new(self~elementType(object~type) || "*", object~value)
        when member = "expired" then do
          if \object~value~isA(.Directory) then return .CppValue~new("bool", 1)
          return .CppValue~new("bool", object~value["refcount"][1] <= 0)
        end
        when member = "lock" then do
          kind = "shared_ptr<" || self~elementType(object~type) || ">"
          if \object~value~isA(.Directory) then return .CppValue~new(kind, .nil)
          if object~value["refcount"][1] <= 0 then return .CppValue~new(kind, .nil)
          object~value["refcount"][1] += 1
          return self~fresh(.CppValue~new(kind, object~value))
        end
        when member = "use_count" then do
          if object~value = .nil then return .CppValue~new("long", 0)
          if object~value~hasIndex("refcount") then return .CppValue~new("long", object~value["refcount"][1])
          return .CppValue~new("long", 1)
        end
        when member = "reset" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          if cell~value \= .nil, cell~value~isA(.Directory), cell~value~hasIndex("refcount") then do
            cell~value["refcount"][1] -= 1
            if cell~value["refcount"][1] = 0 then if \self~ownDeleter(cell) then do
              targetCell = .nil
          if datatype(cell~value["key"], "N"), cell~value["key"] >= 1, cell~value["key"] <= cell~value["holder"]~items then targetCell = cell~value["holder"][cell~value["key"]]
              if targetCell~value~isA(.CppObject) then do
                self~destroyObject(targetCell~value)
              end
            end
          end
          keeper = .nil; if left(cell~type, 11) = "unique_ptr<", cell~value~isA(.Directory) then if cell~value~hasIndex("refcount") then if cell~value["refcount"]~items > 1 then keeper = cell~value["refcount"][2]
          if args~items > 1 then cell~value = self~smartFrom(cell~type, args)~value
          else if args~items > 0 then do
            cell~value = self~place(args[1], cell~type)~value
            if keeper \= .nil, cell~value~isA(.Directory) then cell~value["refcount"]~append(keeper)
          end
          else cell~value = .nil
          return .CppValue~new("void", 0)
        end
        when member = "release" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          released = .CppValue~new(object~type, cell~value)
          cell~value = .nil
          return released
        end
        when member = "swap", args~items = 1, left(args[1]~type, pos("<", args[1]~type"<")) = left(object~type, pos("<", object~type"<")) then do
          kept = object~value; object~value = args[1]~value; args[1]~value = kept
          return .CppValue~new("void", 0)
        end
        otherwise raise syntax 93.900 additional ("smart pointer has no method" member)
      end
    end
    if left(object~type, 9) = "expected<" then do
      select
        when member = "has_value" then return .CppValue~new("bool", object~value \= .nil)
        when member = "value" then do
          if object~value = .nil then raise syntax 93.900 additional ("bad_expected_access - empty expected refused")
          return object~value
        end
        when member = "and_then" then do
          if object~value = .nil then return object
          return self~callLambda(args[1], .array~of(object~value), thisObject)
        end
        when member = "transform" then do
          if object~value = .nil then return object
          mapped = self~callLambda(args[1], .array~of(object~value), thisObject)
          return .CppValue~new(object~type, mapped)
        end
        otherwise raise syntax 93.900 additional ("expected has no method" member)
      end
    end
    if left(object~type, 9) = "optional<" then do
      select
        when member = "has_value" then return .CppValue~new("bool", object~value \= .nil)
        when member = "value" then do
          if object~value = .nil then self~throwStd("bad_optional_access")
          return object~value
        end
        when member = "value_or" then do
          if object~value = .nil then return self~store(args[1], self~elementType(object~type), 1)
          return self~store(self~named(object~value), self~elementType(object~type), 1)
        end
        when member = "reset" then do; if object~value \= .nil then self~endValue(object~value); object~value = .nil; return .CppValue~new("void", 0); end
        when member = "emplace" then do
          elemType = self~elementType(object~type); if object~value \= .nil then self~endValue(object~value)
          made = self~builtWith(elemType, args)
          object~value = made
          return made
        end
        when member = "transform" then do
          if object~value = .nil then return .CppValue~new(object~type, .nil)
          mapped = self~callLambda(args[1], .array~of(object~value), thisObject)
          kind = mapped~type; if mapped~value~isA(.CppObject), kind \= "pair" then kind = mapped~value~className
          return .CppValue~new("optional<" || kind || ">", mapped)
        end
        when member = "and_then" then do
          if object~value = .nil then return .CppValue~new(object~type, .nil)
          return self~callLambda(args[1], .array~of(object~value), thisObject)
        end
        when member = "or_else" then do
          if object~value \= .nil then return object
          return self~callLambda(args[1], .array~new, thisObject)
        end
        otherwise raise syntax 93.900 additional ("optional has no method" member)
      end
    end
    if object~type = "thread" then do
      if member = "join" then do
        callable = object~value["callable"]
        threadId = object~value["id"]
        if object~value["joined"] = 1 then raise syntax 93.900 additional ("join of a thread that is not joinable - refused")
        object~value["joined"] = 1
        if callable~type \= "lambda" then do; self~callable(callable, .array~new, .nil); return .CppValue~new("void", 0); end
        if callable~type = "lambda" then do
          lambdaScope = .CppScope~new(self~globals)
          do capName over callable~value["captures"]
            lambdaScope~define(capName, callable~value["captures"][capName])
          end
          decl = .CppDir~of("node", "function", "type", "void", "name", "thread:" || threadId, "params", callable~value["params"], "body", callable~value["body"])
          savedGlobals = self~globals
          self~globals = lambdaScope
          self~invoke(decl, args, thisObject)
          self~globals = savedGlobals
          self~writeLedger~append(.CppDir~of("id", 0, "step", self~steps, "writer", "main", "where", "thread:" || threadId, "old", "", "new", "", "tainted", 0, "previousWriter", "", "category", "JOIN", "line", self~currentLine))
        end
        return .CppValue~new("void", 0)
      end
      if member = "joinable" then return .CppValue~new("bool", object~value["joined"] \= 1)
      raise syntax 93.900 additional ("thread has no method" member)
    end
    if object~type = "lock" then do
      if member = "unlock" then do; do m over object~value["mutexes"]; m~value["locked"] = 0; end; object~value["was"] = object~value["mutexes"]; object~value["mutexes"] = .array~new; return .CppValue~new("void", 0); end
      if member = "lock", object~value["was"] \= .nil then do; again = self~lockOf(object~value["was"]); object~value["mutexes"] = again~value["mutexes"]; return .CppValue~new("void", 0); end
      if member = "owns_lock" then return .CppValue~new("bool", object~value["mutexes"]~items > 0)
      raise syntax 93.900 additional ("a lock has no method" member "here - not supported yet")
    end
    if object~type = "mutex" then do
      select
        when member = "lock" then do
          if object~value["locked"] then raise syntax 93.900 additional ("mutex already locked - deadlock refused, deterministically")
          object~value["locked"] = 1
          return .CppValue~new("void", 0)
        end
        when member = "unlock" then do
          object~value["locked"] = 0
          return .CppValue~new("void", 0)
        end
        when member = "try_lock" then do
          if object~value["locked"] then return .CppValue~new("bool", 0)
          object~value["locked"] = 1
          return .CppValue~new("bool", 1)
        end
        otherwise raise syntax 93.900 additional ("mutex has no method" member)
      end
    end
    if wordpos(object~type, "stringstream ostream istream ifstream ofstream") > 0 then return self~streamMethod(object, member, args)
    if left(object~type, 4) = "map<" | left(object~type, 14) = "unordered_map<" | left(object~type, 9) = "flat_map<" then do
      select
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when wordpos(member, "begin end cbegin cend") > 0 then do
          mapItems = self~mapPairs(object); at = 1; if right(member, 3) = "end" then at = mapItems~items + 1
          return self~anchored(object, mapItems, at)
        end
        when member = "count" then return .CppValue~new("size_t", object~value~hasIndex(self~mapKey(object, args[1])))
        when member = "contains" then return .CppValue~new("bool", object~value~hasIndex(self~mapKey(object, args[1])))
        when member = "find" then do
          mapItems = self~mapPairs(object); at = mapItems~items + 1
          if object~value~hasIndex(self~mapKey(object, args[1])) then do at = 1 to mapItems~items; if mapItems[at]~value~fields["second"] == object~value[self~mapKey(object, args[1])] then leave; end
          return self~anchored(object, mapItems, at)
        end
        when member = "at" then do
          if \object~value~hasIndex(self~mapKey(object, args[1])) then self~throwStd("out_of_range")
          return object~value[self~mapKey(object, args[1])]
        end
        when member = "try_emplace" & args~items \= 2 & args~items > 0 then do                        /* the value from none or many arguments */
          parts = self~typeParts(object~type); keyCell = self~elementFrom(args[1], parts[1]); newKey = self~mapKey(object, keyCell); inserted = \object~value~hasIndex(newKey)
          if inserted then do
            made = self~builtWith(parts[2], args~section(2))
            object~value[newKey] = made; self~noteKey(object, newKey, keyCell)
          end
          found = .CppObject~new("pair"); found~fields["first"] = self~anchoredAt(object, object~value[newKey]); found~fields["second"] = .CppValue~new("bool", inserted)
          return .CppValue~new("pair", found)
        end
        when (member = "emplace" | member = "try_emplace" | member = "insert_or_assign"), args~items = 2 then do
          parts = self~typeParts(object~type)
          keyCell = self~elementFrom(args[1], parts[1]); newKey = self~mapKey(object, keyCell); inserted = \object~value~hasIndex(newKey)
          if \inserted, member = "insert_or_assign", args[2]~type \= "initlist", args[2]~braced \= 1, \self~isNumber(args[2]) then self~put(object~value[newKey], args[2])
          else if inserted | member = "insert_or_assign" then do
            if self~classes~hasIndex(parts[2]), args[2]~value~isA(.CppObject) then made = self~construct(parts[2], .array~of(self~passed(args[2]))); else made = self~elementFrom(self~passed(args[2]), parts[2])
            if inserted then do; object~value[newKey] = made; self~noteKey(object, newKey, keyCell); end
            else do; self~put(object~value[newKey], made); if self~hasParts(made) then self~endValue(made); end
          end
          mapItems = self~mapPairs(object)
          do at = 1 to mapItems~items; if mapItems[at]~value~fields["second"] == object~value[newKey] then leave; end
          pairObject = .CppObject~new("pair")
          pairObject~fields["first"] = self~anchored(object, mapItems, at); pairObject~fields["second"] = .CppValue~new("bool", inserted)
          return .CppValue~new("pair", pairObject)
        end
        when member = "insert" then do                                       /* a key that is there keeps its value */
          if args~items = 2, args[1]~type = ".iterator", args[2]~type = ".iterator" then do
            do item over self~rangeItems(args[1], args[2]); self~mapInsert(object, self~named(item)); end
            return .CppValue~new("void", 0)
          end
          if args~items = 2, args[1]~type = ".iterator" then return self~mapInsert(object, args[2])~value~fields["first"]
          if args~items \= 1 then raise syntax 93.900 additional ("insert of" args~items "values into a map - does not compile")
          many = 0
          if args[1]~type = "initlist" then do; if args[1]~value~items \= 2 then many = 1; else many = wordpos(args[1]~value[1]~type, "pair initlist") > 0 & left(self~keyTypeOf(object), 5) \= "pair<"; end
          if args[1]~type = "pair", args[1]~category = 0, args[1]~value~isA(.CppObject) then if args[1]~value~fields["first"]~type = "pair" & left(self~keyTypeOf(object), 5) \= "pair<" then many = 1      /* {{1,2},{3,4}} */
          if many then do; do item over self~itemsOf(args[1]); self~mapInsert(object, item); end; return .CppValue~new("void", 0); end
          return self~mapInsert(object, args[1])
        end
        when member = "erase" then do
          if args[1]~type = ".iterator" then do
            if args~items > 1 then if args[1]~value["key"] = args[2]~value["key"] then return args[2]
            gone = args[1]~value["holder"][args[1]~value["key"]]; if gone = .nil then raise syntax 93.900 additional ("erase of end() - UB refused")
            if args~items > 1 then do
              lastAt = args[2]~value["key"]; goneAt = args[1]~value["key"]; items = args[1]~value["holder"]
              do ei = goneAt to lastAt - 1; gone = items[ei]~value~fields["second"]; self~endValue(gone); gone~expired = 1; object~value~remove(items[ei]~keyCells); end
              return self~anchored(object, self~mapPairs(object), goneAt)
            end
            goneAt = args[1]~value["key"]; self~endValue(gone~value~fields["second"]); gone~value~fields["second"]~expired = 1; object~value~remove(gone~keyCells)
            return self~anchored(object, self~mapPairs(object), goneAt)
          end
          had = object~value~hasIndex(self~mapKey(object, args[1])); if had then do; self~endValue(object~value[self~mapKey(object, args[1])]); object~value[self~mapKey(object, args[1])]~expired = 1; end
          object~value~remove(self~mapKey(object, args[1]))
          return .CppValue~new("size_t", had)
        end
        otherwise return self~moreOfMap(object, member, args)
      end
    end
    if left(object~type, 4) = "set<" | left(object~type, 14) = "unordered_set<" then do
      select
        when member = "insert" | member = "emplace" then do
          if args~items = 2, args[1]~type = ".iterator", args[2]~type = ".iterator" then do
            do item over self~rangeItems(args[1], args[2])
              item = self~elementFrom(self~named(item), self~keyTypeOf(object)); if \object~value~hasIndex(self~keyText(object, item)) then object~value[self~keyText(object, item)] = item
            end
            return .CppValue~new("void", 0)
          end
          if member = "emplace", args~items > 1 then args = .array~of(self~elementFrom(.CppValue~new("initlist", args), self~keyTypeOf(object)))
          if args~items \= 1 then raise syntax 93.900 additional ("set::" || member "of" args~items "values - not supported yet")
          self~setKeyAllowed(object)
          newKey = self~keyText(object, args[1])
          isNew = \object~value~hasIndex(newKey)
          if isNew then do
            if self~classes~hasIndex(self~keyTypeOf(object)), args[1]~type = "pair" | args[1]~type = "initlist" then object~value[newKey] = self~convert(args[1], self~keyTypeOf(object))
            else object~value[newKey] = self~store(args[1], self~keyTypeOf(object))
          end
          pairObject = .CppObject~new("pair")
          pairObject~fields["first"] = self~anchoredAt(object, object~value[newKey])
          pairObject~fields["second"] = .CppValue~new("bool", isNew)
          return .CppValue~new("pair", pairObject)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "begin" | member = "end" | member = "rbegin" | member = "rend" then do
          setItems = self~setInOrder(object)
          if member = "begin" then return self~anchored(object, setItems, 1)
          if member = "rbegin" | member = "rend" then return self~mirror(setItems, .nil, member)
          return self~anchored(object, setItems, setItems~items + 1)
        end
        when member = "count" then return .CppValue~new("size_t", object~value~hasIndex(self~keyText(object, args[1])))
        when member = "contains" then return .CppValue~new("bool", object~value~hasIndex(self~keyText(object, args[1])))
        when member = "find" then do
          setItems = self~setInOrder(object); at = setItems~items + 1
          if object~value~hasIndex(self~keyText(object, args[1])) then do
            wantedCell = object~value[self~keyText(object, args[1])]
            do at = 1 to setItems~items; if setItems[at] == wantedCell then leave; end
          end
          return self~anchored(object, setItems, at)
        end
        when member = "erase" then do
          if args[1]~type = ".iterator" then do
            if args~items > 1 then do
              goneAt = args[1]~value["key"]; items = args[1]~value["holder"]
              do ei = goneAt to args[2]~value["key"] - 1; goneKey = self~keyText(object, items[ei]); self~endValue(items[ei]); items[ei]~expired = 1; object~value~remove(goneKey); end
              return self~anchored(object, self~setInOrder(object), goneAt)
            end
            goneCell = args[1]~value["holder"][args[1]~value["key"]]; if goneCell = .nil then raise syntax 93.900 additional ("erase of end() - UB refused")
            goneKey = self~keyText(object, goneCell); self~endValue(object~value[goneKey]); object~value[goneKey]~expired = 1; object~value~remove(goneKey)
            return self~anchored(object, self~setInOrder(object), args[1]~value["key"])
          end
          if args[1]~type = ".iterator" then goneKey = self~keyText(object, args[1]~value["holder"][args[1]~value["key"]]); else goneKey = self~keyText(object, args[1])
          was = object~value~hasIndex(goneKey)
          if was then do; self~endValue(object~value[goneKey]); object~value[goneKey]~expired = 1; object~value~remove(goneKey); end
          return .CppValue~new("size_t", was)
        end
        when member = "clear" then do; if object~value~isA(.CppHashTable) then object~value~empty; else object~value = .directory~new; return .CppValue~new("void", 0); end
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
        otherwise return self~moreOfMap(object, member, args)
      end
    end
    if left(object~type, 7) = "vector<" | left(object~type, 5) = "list<" | left(object~type, 13) = "forward_list<" | left(object~type, 15) = "inplace_vector<" | left(object~type, 5) = "hive<" | left(object~type, 5) = "simd<" | left(object~type, 6) = "deque<" | left(object~type, 5) = "span<" | left(object~type, 6) = "array<" then do
      select
        when member = "reserve" then do; self~vectorRoom(object, args[1]~value, 1); return .CppValue~new("void", 0); end
        when member = "capacity" then return .CppValue~new("size_t", max(object~capacity, object~value~items))
        when member = "shrink_to_fit" then do
          if object~capacity > object~value~items then do; self~vectorMove(object); object~capacity = object~value~items; end
          return .CppValue~new("void", 0)
        end
        when member = "emplace_back" then do
          elemType = self~elementType(object~type)
          made = self~builtWith(elemType, args)
          self~vectorRoom(object, object~value~items + 1)
          object~value~append(made)
          return made
        end
        when member = "push_back" then do
          if left(object~type, 15) = "inplace_vector<" then do
            parse value object~type with "inplace_vector<" . "," capacityText ">"
            if object~value~items >= capacityText then ,
              raise syntax 93.900 additional ("inplace_vector capacity exceeded - refused")
          end
          elem = self~elementType(object~type); passing = .nil
          if left(elem, 5) = "pair<", args[1]~type = "initlist" | (args[1]~braced = 1) | (args[1]~type = "pair" & args[1]~category = 1) then do
            parts = self~typeParts(elem); if self~classes~hasIndex(parts[1]) | self~classes~hasIndex(parts[2]) | self~watched(elem) then do; passing = self~named(self~elementFrom(args[1], elem)); args = .array~of(self~movedView(passing)); end
          end
          made = self~store(args[1], elem)
          self~vectorRoom(object, object~value~items + 1)
          object~value~append(made)
          if passing \= .nil then if passing~temporary \= 1 then self~endPassing(passing)
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "insert" then do
          if args~items = 1 then do                                   /* a hive finds its own place */
            if left(object~type, 5) \= "hive<" then raise syntax 93.900 additional ("insert without a place - not supported")
            object~value~append(self~store(args[1], self~elementType(object~type)))
            return .CppValue~new("void", 0)
          end
          if args[1]~type \= ".iterator" then raise syntax 93.900 additional ("insert without a place - not supported")
          at = args[1]~value["key"]; new = .array~new; elemType = self~elementType(object~type)
          if at < 1 | at > object~value~items + 1 then raise syntax 93.900 additional ("insert outside the vector - UB refused")
          if args~items = 2, args[2]~type = "initlist" | args[2]~type = "pair" & left(elemType, 5) \= "pair<" then do item over self~itemsOf(args[2]); new~append(self~elementFrom(item, elemType)); end
          else if args~items = 2 then new~append(self~store(args[2], elemType))
          else if args[2]~type = ".iterator" then do k = args[2]~value["key"] to args[3]~value["key"] - 1; new~append(self~place(args[2]~value["holder"][k], elemType)); end
          else do args[2]~value; new~append(self~place(self~named(args[3]), elemType)); end
          if at <= object~value~items, left(object~type, 5) \= "list<", self~classes~hasIndex(elemType) then if self~ownCopying(elemType) then raise syntax 93.900 additional ("insert into the middle of a" object~type "whose elements copy or move in a way of their own - not supported yet")
          self~vectorRoom(object, object~value~items + new~items); self~loosen(object)
          do k = 1 to new~items; if at + k = 2 then object~value~insert(new[k], .nil); else object~value~insert(new[k], at + k - 2); end
          return self~anchored(object, object~value, at)
        end
        when member = "erase" then do
          if args[1]~type = ".iterator" then do
            eraseFrom = args[1]~value["key"]; eraseTo = eraseFrom
            if args~items > 1 then eraseTo = args[2]~value["key"] - 1
            if eraseFrom < 1 | eraseTo > object~value~items then raise syntax 93.900 additional ("erase outside the vector - UB refused")
            object~capacity = max(object~capacity, object~value~items)
            if left(object~type, 5) = "list<" then do
              self~loosen(object)
              do ei = eraseFrom to eraseTo; self~endValue(object~value[ei]); object~value[ei]~expired = 1; end
              do ei = eraseTo to eraseFrom by -1; object~value~delete(ei); end
              return self~anchored(object, object~value, eraseFrom)
            end
            count = eraseTo - eraseFrom + 1; items = object~value
            if count > 0, items~items > 0 then if items[1]~value~isA(.CppObject) then if self~classes~hasIndex(items[1]~value~className) then do
              do ei = eraseFrom to items~items - count; self~assignCell(items[ei], items[ei + count], items[ei]~type, 1); end
              do ei = items~items - count + 1 to items~items; self~endValue(items[ei]); items[ei]~expired = 1; end
              do count; items~delete(items~items); end
              return .CppValue~new(".iterator", .CppDir~of("holder", items, "key", eraseFrom))
            end
            do ei = object~value~items - (eraseTo - eraseFrom) to object~value~items; self~echoDestroy(object~value[ei]); end
            do ei = eraseTo to eraseFrom by -1; self~releaseSmart(object~value[ei]); object~value~delete(ei); end
            return self~anchored(object, object~value, eraseFrom)
          end
          return .CppValue~new("void", 0)
        end
        when member = "fill" then do
          do ii = 1 to object~value~items
            self~put(object~value[ii], self~named(args[1]))
          end
          return .CppValue~new("void", 0)
        end
        when member = "clear" then do
          object~capacity = max(object~capacity, object~value~items)
          do gone over object~value; self~endValue(gone); gone~expired = 1; end
          object~value = .array~new
          return .CppValue~new("void", 0)
        end
        when member = "resize" then do
          wanted = args[1]~value; elemType = self~elementType(object~type)
          object~capacity = max(object~capacity, object~value~items)
          if wanted > object~value~items then self~vectorRoom(object, wanted)
          do while object~value~items < wanted
            if args~items > 1 then object~value~append(self~convert(args[2], elemType)~copy)
            else object~value~append(self~defaultValue(elemType))
          end
          do gi = wanted + 1 to object~value~items; self~endValue(object~value[gi]); object~value[gi]~expired = 1; end
          do while object~value~items > wanted; object~value~delete(object~value~items); end
          return .CppValue~new("void", 0)
        end
        when member = "data" then do; elemType = self~elementType(object~type); return .CppValue~new(elemType || "*", .CppDir~of("holder", object~value, "key", 1, "baseType", elemType)); end
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
        when member = "at" then do
          index = args[1]~value
          if index < 0 | index >= object~value~items then do
            self~pendingThrow = .CppValue~new("string", "std::out_of_range")
            raise syntax 93.900 additional ("CPP_THROW")
          end
          return object~value[index + 1]
        end
        when member = "begin" | member = "cbegin" then return self~anchored(object, object~value, 1)
        when member = "end" | member = "cend" then return self~anchored(object, object~value, object~value~items + 1)
        when member = "rbegin" | member = "rend" | member = "crbegin" | member = "crend" then return self~mirror(object~value, object~value, member)
        when member = "push_front" then do
          newItems = .array~of(self~store(args[1], self~elementType(object~type)))
          do existingItem over object~value
            newItems~append(existingItem)
          end
          object~value = newItems
          return .CppValue~new("void", 0)
        end
        when member = "front" | member = "back" then do
          if object~value~items = 0 then raise syntax 93.900 additional (member "of an empty container - UB refused")
          if member = "front" then return object~value[1]
          return object~value[object~value~items]
        end
        when member = "pop_front" then do
          if object~value~items = 0 then raise syntax 93.900 additional ("pop_front of an empty container - UB refused")
          self~loosen(object); gone = object~value[1]; self~endValue(gone); gone~expired = 1
          object~value~delete(1)
          return .CppValue~new("void", 0)
        end
        when member = "pop_back" then do
          if object~value~items = 0 then raise syntax 93.900 additional ("pop_back of an empty vector - UB refused")
          object~capacity = max(object~capacity, object~value~items); self~loosen(object)
          gone = object~value[object~value~items]; self~endValue(gone); gone~expired = 1
          object~value~delete(object~value~items)
          return .CppValue~new("void", 0)
        end
        otherwise return self~moreOfVector(object, member, args, thisObject)
      end
    end
    if left(object~type, 9) = "expected<" then do
      if member = "value" then return object~value
      if member = "has_value" then return .CppValue~new("bool", 1)
    end
    if left(object~type, 9) = "multimap<" | left(object~type, 9) = "multiset<" then return self~multiMember(object, member, args)
    if self~timed then if self~isTime(object) then return self~timeMember(object, member, args)
    if left(object~type, 7) = "atomic<" then do
      inner = self~elementType(object~type); was = .CppValue~new(inner, object~value)
      select
        when member = "load" then return was
        when member = "store" then do; object~value = self~convert(args[1], object~type)~value; return .CppValue~new("void", 0); end
        when member = "exchange" then do; object~value = self~convert(args[1], object~type)~value; return was; end
        when wordpos(member, "fetch_add fetch_sub fetch_and fetch_or fetch_xor") > 0 then do
          op = word("+ - & | ^", wordpos(member, "fetch_add fetch_sub fetch_and fetch_or fetch_xor"))
          object~value = self~convert(self~combine(op, .CppValue~new(inner, object~value), args[1], self~globals, .nil), object~type)~value
          return was
        end
        when member = "compare_exchange_strong" | member = "compare_exchange_weak" then do
          if self~same(was, args[1]) then do; object~value = self~convert(args[2], object~type)~value; return .CppValue~new("bool", 1); end
          self~bound(args[1])~value = object~value
          return .CppValue~new("bool", 0)
        end
        when member = "is_lock_free" then return .CppValue~new("bool", 1)
        otherwise raise syntax 93.900 additional ("atomic has no method" member)
      end
    end
    if left(object~type, 8) = "complex<" then do
      if member = "real" then return object~value[1]
      if member = "imag" then return object~value[2]
      raise syntax 93.900 additional ("complex has no method" member)
    end
    if object~value~isA(.CppObject) then do
      self~alive(object~value)
      self~objectConst = self~constOf(callee, scope, thisObject)
      if callee["arrow"] \= 1 then self~objectConst = self~constOf(callee["object"], scope, thisObject)
      if staticClass \= "", staticClass \= object~value~className, self~classes~hasIndex(staticClass) then args = self~withDefaults(staticClass, member, args, scope)
      if callee["within"] \= .nil then do                                 /* p->A::f() is A's own, virtual or not */
        m = self~findMethod(callee["within"], member, args~items, args)
        if m = .nil then raise syntax 93.900 additional ("no method" member "in" callee["within"] "- does not compile")
        return self~invoke(m, args, object~value)
      end
      self~objectCategory = object~category
      m = self~findMethod(object~value~className, member, args~items, args)
      self~objectCategory = 0
      if staticClass \= "", staticClass \= object~value~className, self~classes~hasIndex(staticClass) then do
        staticMethod = self~findMethod(staticClass, member, args~items, args)
        if staticMethod \= .nil, \self~isVirtual(staticClass, member) then m = staticMethod
      end
      if m \= .nil then return self~invoke(m, args, object~value)
      if wordpos(member, "shared_from_this weak_from_this") > 0 then do; made = self~fromThis(object~value, member = "weak_from_this"); if made \= .nil then return made; end
      raise syntax 93.900 additional ("no method" member "in" object~type)
    end
  end
  if callee["node"] = "index" | callee["node"] = "call" | callee["node"] = "unary" | callee["node"] = "ternary" | callee["node"] = "member" | callee["node"] = "memptr" then do
    calleeValue = self~eval(callee, scope, thisObject)
    if self~isCallable(calleeValue) then return self~callable(calleeValue, args, thisObject)
    raise syntax 93.900 additional ("cannot call a" calleeValue~type "- does not compile")
  end
  if callee["node"] = "name" then do
    name = callee["name"]
    self~pendingTemplateArgs = .nil; self~pendingFor = substr(name, lastpos(":", name) + 1)
    if callee~hasIndex("templateArgs"), wordpos(substr(name, lastpos(":", name) + 1), "static_cast dynamic_cast const_cast reinterpret_cast make_unique make_shared get") = 0 then self~pendingTemplateArgs = self~templateArgsOf(callee["templateArgs"], scope, thisObject)
    if callee["node"] \= "name" then do
      calleeValue = self~eval(callee, scope, thisObject)
      if calleeValue~type = "functionptr" then return self~callFunction(calleeValue~value, args, thisObject)
      if calleeValue~type = "lambda" then return self~callLambda(calleeValue, args, thisObject)
      if calleeValue~value~isA(.CppObject) | left(calleeValue~type, 9) = "function<" then return self~callable(calleeValue, args, thisObject)
    end
    maybeLambda = scope~lookup(name)
    if thisObject~isA(.CppObject) then do                                       /* a member hides what the program has outside */
      at = self~placeOf(name, scope, thisObject)
      if at \= .nil then maybeLambda = at["holder"][at["key"]]
      if maybeLambda \= .nil, at \= .nil, at["holder"] == self~globals~vars, self~findMethod(thisObject~className, name, args~items) \= .nil then maybeLambda = .nil
    end
    if maybeLambda \= .nil, wordpos(maybeLambda~type, "stdhash comparator bound memberptr boundmember overloads") > 0 then return self~callable(maybeLambda, args, thisObject)
    if maybeLambda \= .nil, maybeLambda~type \= "functionptr", maybeLambda~type \= "lambda", \maybeLambda~value~isA(.CppObject), left(maybeLambda~type, 9) \= "function<" then ,
      raise syntax 93.900 additional ("calling non-function" name "of type" maybeLambda~type "- refused")
    if maybeLambda \= .nil, maybeLambda~type = "functionptr" then do
      if maybeLambda~value~isA(.Directory) then ,
        raise syntax 93.900 additional ("calling through mismatched function pointer signature - UB refused")
      return self~callFunction(maybeLambda~value, args, thisObject)
    end
    if maybeLambda = .nil, thisObject~isA(.CppObject), thisObject~fields~hasIndex(name) then maybeLambda = thisObject~fields[name]
    if maybeLambda \= .nil, maybeLambda~value~isA(.CppObject) then do
      self~objectConst = self~constOf(callee, scope, thisObject)
      m = self~findMethod(maybeLambda~value~className, "operator()", args~items, args)
      if m \= .nil then return self~invoke(m, args, maybeLambda~value)
    end
    if maybeLambda \= .nil, left(maybeLambda~type, 9) = "function<" then return self~callable(maybeLambda, args, thisObject)
    if maybeLambda \= .nil, maybeLambda~type = "lambda" then do
      return self~callLambda(maybeLambda, args, thisObject)
    end
    if 0 then do
      lambdaScope = .CppScope~new(self~globals)
      do capName over maybeLambda~value["captures"]
        lambdaScope~define(capName, maybeLambda~value["captures"][capName])
      end
      decl = .CppDir~of("node", "function", "type", "auto", "name", name, "params", maybeLambda~value["params"], "body", maybeLambda~value["body"])
      /* invoke with captures as parent scope via temporary globals swap */
      savedGlobals = self~globals
      self~globals = lambdaScope
      lambdaResult = self~invoke(decl, args, thisObject)
      self~globals = savedGlobals
      return lambdaResult
    end
    if callee~hasIndex("templateArgs"), wordpos(name, "std::variant std::optional variant optional std::bitset bitset") > 0, args~items < 2 then do
      made = strip(name~substr(name~lastPos(":") + 1)) || "<" || callee["templateArgs"]~toString("L", ",") || ">"
      if args~items = 0 then return self~defaultValue(made)
      if left(made, 7) = "bitset<" then return self~bitsetFrom(made, args[1])
      return self~convert(args[1], made)
    end
    if callee["node"] = "name", callee~hasIndex("templateArgs"), wordpos(changestr("std::", name, ""), "map unordered_map multimap set unordered_set multiset deque list queue stack priority_queue pair tuple array unique_ptr shared_ptr") > 0 then if \classes~hasIndex(name) then do
      made = changestr("std::", name, "") || "<" || callee["templateArgs"]~toString("L", ",") || ">"
      if args~items = 0 then return self~fresh(self~defaultValue(made))
      held = .array~new; do arg over args; held~append(.CppDir~of("node", "cell", "cell", arg)); end
      inner = .CppScope~new(scope)                                             /* as T x(a, b); makes it */
      self~execStatement(.CppDir~of("node", "decl", "type", made, "name", "made here", "init", .nil, "ctorArgs", held, "static", 0, "const", 0, "pointsConst", 0), inner, thisObject)
      return self~fresh(inner~vars["made here"])
    end
    if left(name, 7) = "vector<" | name = "std::vector" then do
      vecType = name
      if callee~hasIndex("templateArgs") then vecType = "vector<" || callee["templateArgs"][1] || ">"
      return self~fresh(self~buildVector(vecType, args))
    end
    if callee["node"] = "name", callee~hasIndex("templateArgs"), classes~hasIndex(name) then return self~fresh(self~construct(name || "<" || callee["templateArgs"]~toString("L", ",") || ">", args))
    known = self~boundType(name)
    if args~items = 1, callee["node"] = "name", self~enumTypes~hasIndex(known), self~isNumber(args[1]) | self~enumTypes~hasIndex(args[1]~type) then do      /* F(3) */
      under = self~enumTypes[known]; if under = "" then under = "int"
      made = self~convert(args[1], under); return .CppValue~new(known, made~value)
    end
    if known \== name, callee["node"] = "name", args~items = 0, wordpos(changestr("std::", left(known, pos("<", known"<") - 1), ""), self~FUNCTORS) > 0 then return self~defaultValue(known)
    if known \== name, callee["node"] = "name", self~isPlainType(known) then do
      if args~items = 0 then return self~defaultValue(known)
      if \classes~hasIndex(known) then return self~convert(args[1], known)
      name = known
    end
    if classes~hasIndex(name) then do
      if args~items = 1, args[1]~value~isA(.CppObject), self~classIsA(args[1]~value~className, name) then return self~fresh(self~place(args[1], name))
      if args~items = 0 then return self~fresh(self~valueInit(name))
      return self~fresh(self~construct(name, args))
    end
    if wordpos(name, "int double float float80 bool char string long std::string") > 0 then do
      if name = "std::string" then name = "string"
      if args~items = 0 then return self~defaultValue(name)
      if name = "string", args~items >= 2, args[1]~type = ".iterator" then return self~textOf(args[1], args[2])
      if name = "string", args~items >= 2 then return self~textFrom(args)
      return self~convert(args[1], name)
    end
    if left(name, 5) = "std::", wordpos(substr(name, 6), "printf sscanf sprintf snprintf fprintf puts putchar fputs fflush memset memcpy memmove memcmp malloc calloc realloc free") > 0 then name = substr(name, 6)
    if left(name, 13) = "std::ranges::" | left(name, 8) = "ranges::", args~items > 0 then do
      made = self~overRange(substr(name, lastpos(":", name) + 1), args, node["args"], thisObject); if made \= .nil then return made
    end
    if args~items >= 2, left(name, 5) = "std::" | wordpos(name, self~ALGORITHMS) > 0, wordpos(substr(name, lastpos(":", name) + 1), self~ALGORITHMS) > 0, \self~isUserFunction(name, args~items, thisObject) then do ai = 1 to args~items
      args[ai] = self~asIterator(args[ai])
    end
    if args~items >= 2, args[1]~value~isA(.CppObject), args[2]~value~isA(.CppObject), left(name, 5) = "std::" | self~wholeStd, wordpos(changestr("std::", name, ""), self~ALGORITHMS) > 0, \self~isUserFunction(name, args~items, thisObject) then do
      if args[1]~value~className = args[2]~value~className, self~findMethod(args[1]~value~className, "operator++", 0) \= .nil then do
        if wordpos(changestr("std::", name, ""), "count count_if accumulate any_of all_of none_of for_each fill copy transform copy_if generate replace replace_if inner_product partial_sum equal iota") = 0 then raise syntax 93.900 additional (name "over iterators of the program's own - not supported yet")
        cells = self~walked(args[1], args[2], scope, thisObject)
        args[1] = .CppValue~new(".iterator", .CppDir~of("holder", cells, "key", 1)); args[2] = .CppValue~new(".iterator", .CppDir~of("holder", cells, "key", cells~items + 1))
      end
    end
    select
      when self~isUserFunction(name, args~items, thisObject), \(name = "swap" & args~items = 2 & self~functions~hasIndex("swap/2")) | self~freeFunction(name, args) \== "" then nop      /* the program's own find is not std::find */
      when args~items > 0, self~reorders(name, args) then raise syntax 93.900 additional (name "by reverse iterators - not supported yet")
      when self~isAlgorithm(name, args) then return self~algorithm(name, args, node, scope, thisObject)
      when wordpos(changestr("std::", name, ""), "min max minmax") > 0, args~items > 0 then do
        bare = changestr("std::", name, ""); compare = .nil; given = args
        if args[1]~type = "initlist" | (args[1]~type = "pair" & (args~items = 1 | args[args~items]~type \= "pair") & self~rangeOfTwo(args[1])) then do; given = self~itemsOf(args[1]); if args~items > 1 then compare = args[2]; end
        else if args~items > 2 then do; given = args~section(1, 2); compare = args[3]; end
        else if args~items = 1, args[1]~value~isA(.Array) then given = args[1]~value
        if self~pendingTemplateArgs \= .nil, args[1]~type \= "initlist" then do
          want = self~pendingTemplateArgs[1]; self~pendingTemplateArgs = .nil; kept = .array~new
          do one over given; if one~type \= want, self~isNumber(one) then one = self~convert(one~copy, want); kept~append(one); end; given = kept
        end
        if given~items < 1 then raise syntax 93.900 additional ("std::" || bare "of nothing - does not compile")
        low = given[1]; high = given[1]
        do gi = 2 to given~items
          if self~before(given[gi], low, compare, thisObject) then low = given[gi]
          if bare = "minmax" then do; if \self~before(given[gi], high, compare, thisObject) then high = given[gi]; end
          else if self~before(high, given[gi], compare, thisObject) then high = given[gi]
        end
        if bare = "min" then return low
        if bare = "max" then return high
        if given == args | args~items = 3 then if args[1]~category = 1 | args[2]~category = 1 then raise syntax 93.900 additional ("std::minmax of values that are gone after the statement - not supported yet")
        both = .CppObject~new("pair"); both~fields["first"] = low; both~fields["second"] = high
        return .CppValue~new("pair", both)
      end
      when (name = "reduce" | name = "std::reduce") & args~items = 2 & \self~functions~hasIndex(name"/2") then do
        items = self~rangeItems(self~asIterator(args[1]), self~asIterator(args[2])); total = .nil
        do elem over items; if total = .nil then total = self~place(self~named(elem), "auto"); else total = self~combine("+", total, self~named(elem), scope, thisObject); end
        if total = .nil then do
          elem = self~typeOf(.CppDir~of("node", "unary", "op", "*", "operand", node["args"][1]), scope, thisObject); if elem = "" then raise syntax 93.900 additional ("std::reduce of nothing - not supported yet")
          total = self~valueInitAny(elem)
        end
        return total
      end
      when wordpos(name, "max_element std::max_element min_element std::min_element") > 0 then do
        holder = args[1]~value["holder"]; bestAt = args[1]~value["key"]; lastAt = args[2]~value["key"]
        compare = .nil; if args~items > 2 then compare = args[3]
        do ci = bestAt + 1 to lastAt - 1
          if pos("max", name) > 0 then better = self~before(holder[bestAt], holder[ci], compare, thisObject)
          else better = self~before(holder[ci], holder[bestAt], compare, thisObject)
          if better then bestAt = ci
        end
        return .CppValue~new(".iterator", self~shifted(args[1]~value, bestAt - args[1]~value["key"]))
      end
      when name = "partial_sort" | name = "std::partial_sort" then do
        holder = args[1]~value["holder"]
        lo = args[1]~value["key"]; mid = args[2]~value["key"]; hi = args[3]~value["key"] - 1
        compare = .nil; if args~items > 3 then compare = args[4]
        do pi = lo to hi
          do pj = pi + 1 to hi
            if self~before(holder[pj], holder[pi], compare, thisObject) then do
              tmpCell = holder[pi]; holder[pi] = holder[pj]; holder[pj] = tmpCell
            end
          end
        end
        return .CppValue~new("void", 0)
      end
      when name = "isalpha" | name = "std::isalpha" then return .CppValue~new("int", (args[1]~value >= 65 & args[1]~value <= 90) | (args[1]~value >= 97 & args[1]~value <= 122))
      when name = "isdigit" | name = "std::isdigit" then return .CppValue~new("int", args[1]~value >= 48 & args[1]~value <= 57)
      when name = "toupper" | name = "std::toupper" then return .CppValue~new("int", args[1]~value - 32 * (args[1]~value >= 97 & args[1]~value <= 122))
      when name = "tolower" | name = "std::tolower" then return .CppValue~new("int", args[1]~value + 32 * (args[1]~value >= 65 & args[1]~value <= 90))
      when name = "rotate" | name = "std::rotate" then do
        holder = args[1]~value["holder"]
        lo = args[1]~value["key"]; mid = args[2]~value["key"]; hi = args[3]~value["key"] - 1
        compare = .nil; if args~items > 3 then compare = args[4]
        segment = .array~new
        do ri = mid to hi
          segment~append(holder[ri])
        end
        do ri = lo to mid - 1
          segment~append(holder[ri])
        end
        do ri = lo to hi
          holder[ri] = segment[ri - lo + 1]
        end
        return .CppValue~new("void", 0)
      end
      when wordpos(name, "next_permutation prev_permutation std::next_permutation std::prev_permutation") > 0 then do
        holder = args[1]~value["holder"]; first = args[1]~value["key"]; last = args[2]~value["key"] - 1
        compare = .nil; if args~items > 2 then compare = args[3]
        back = pos("prev", name) > 0; found = 0
        do at = last - 1 to first by -1 while \found
          if back then found = self~before(holder[at + 1], holder[at], compare, thisObject); else found = self~before(holder[at], holder[at + 1], compare, thisObject)
          if found then leave
        end
        if found then do
          do with = last by -1
            if back then fits = self~before(holder[with], holder[at], compare, thisObject); else fits = self~before(holder[at], holder[with], compare, thisObject)
            if fits then leave
          end
          held = holder[at]; holder[at] = holder[with]; holder[with] = held
          self~turn(holder, at + 1, last)
        end
        else self~turn(holder, first, last)
        if args[1]~value~hasIndex("stringCell") then self~writeBack(args[1]~value)
        return .CppValue~new("bool", found)
      end
      when name = "reverse" | name = "std::reverse" then do
        holder = args[1]~value["holder"]
        lo = args[1]~value["key"]
        hi = args[2]~value["key"] - 1
        do while lo < hi
          tmpItem = holder[lo]; holder[lo] = holder[hi]; holder[hi] = tmpItem
          lo += 1; hi -= 1
        end
        if args[1]~value~hasIndex("stringRef") then do
          if args[1]~value~hasIndex("stringCell") then self~writeBack(args[1]~value)
        end
        return .CppValue~new("void", 0)
      end
      when wordpos(name, "any_of all_of none_of std::any_of std::all_of std::none_of") > 0 then do
        yes = 0; no = 0
        do elem over self~rangeItems(args[1], args[2])
          if self~truthOf(self~callable(args[3], .array~of(elem), thisObject)) then yes += 1; else no += 1
          if pos("all_of", name) > 0, no > 0 then leave
          if pos("all_of", name) = 0, yes > 0 then leave
        end
        if pos("any_of", name) > 0 then return .CppValue~new("bool", yes > 0)
        if pos("all_of", name) > 0 then return .CppValue~new("bool", no = 0)
        return .CppValue~new("bool", yes = 0)
      end
      when name = "count_if" | name = "std::count_if" then do
        found = 0
        do elem over self~rangeItems(args[1], args[2])
          if self~truthOf(self~callable(args[3], .array~of(self~named(elem)), thisObject)) then found += 1
        end
        return .CppValue~new("long", found)
      end
      when name = "snprintf" | name = "sprintf" then do
        at = 2; if name = "snprintf" then at = 3
        if args[at]~tainted then raise syntax 93.900 additional ("tainted format string - format-string attack refused")
        if pos("%n", args[at]~toString) > 0 then raise syntax 93.900 additional ("%n write primitive - format-string attack refused")
        formatted = self~formatPrintf(args[at]~toString, args~section(at)); whole = .CppValue~new("int", length(formatted))
        if name = "snprintf" then do; if args[2]~value = 0 then return whole; formatted = left(formatted, min(length(formatted), args[2]~value - 1)); end
        self~textInto(args[1], formatted || "00"x, name); return whole
      end
      when name = "uncaught_exceptions" | name = "std::uncaught_exceptions" then return .CppValue~new("int", self~unwinding = 1 | self~pendingThrow \= .nil)
      when wordpos(name, "puts putchar fputs fflush") > 0 then do
        toErrors = 0; if args~items > 0, args[args~items]~type = "FILE*" then toErrors = args[args~items]~value = "cerr"
        select
          when name = "fflush" then text = ""
          when name = "putchar" then text = d2c((args[1]~value // 256 + 256) // 256, 1)
          when name = "puts" then text = self~upToZero(args[1]) || "0a"x
          otherwise text = self~upToZero(args[1])
        end
        if toErrors then self~errorOutput ||= text; else self~output ||= text
        if name = "putchar" then return .CppValue~new("int", args[1]~value)
        return .CppValue~new("int", 0)
      end
      when name = "memcmp" then do
        many = args[3]~value; a = self~bytesOf(self~leavesAt(args[1], many, name), many); b = self~bytesOf(self~leavesAt(args[2], many, name), many)
        if a == b then return .CppValue~new("int", 0)
        if a << b then return .CppValue~new("int", -1)
        return .CppValue~new("int", 1)
      end
      when wordpos(name, "memset memcpy memmove") > 0, args~items = 3, \self~onRawHeap(args[1]), name = "memset" | \self~onRawHeap(args[2]) then return self~memoryWork(name, args)
      when 0 then do
        formatted = self~formatPrintf(args[3]~toString, args~section(3))
        bufferCell = scope~lookup(node["args"][1]["name"])
        if bufferCell \= .nil then do
          bufferCell~value = .array~new
          do ci = 1 to length(formatted)
            bufferCell~value~append(.CppValue~new("char", c2d(substr(formatted, ci, 1))))
          end
          bufferCell~type = "char[]"
          bufferCell~initialized = 1
        end
        return .CppValue~new("int", length(formatted))
      end
      when name = "gcd" | name = "std::gcd" | name = "lcm" | name = "std::lcm" then do
        ga = abs(args[1]~value); gb = abs(args[2]~value)
        do while gb \= 0
          gt = ga // gb; ga = gb; gb = gt
        end
        kind = self~commonType(args[1]~type, args[2]~type); if kind = "" then kind = "int"
        if ga = 0 then return .CppValue~new(kind, 0)
        if pos("lcm", name) = 0 then return .CppValue~new(kind, ga)
        ga = abs(args[1]~value * args[2]~value) % ga
        if kind = "int", ga > 2147483647 then raise syntax 93.900 additional ("lcm does not fit int - UB refused")
        return .CppValue~new(kind, ga)
      end
      when name = "clamp" | name = "std::clamp" then do
        if args[1]~value < args[2]~value then return args[2]
        if args[1]~value > args[3]~value then return args[3]
        return args[1]
      end
      when name = "std::lerp", args~items = 3 then do
        a = self~convert(args[1], "double"); b = self~convert(args[2], "double"); t = self~convert(args[3], "double")
        if a~value * b~value <= 0 then return self~combine("+", self~combine("*", t, b, scope, thisObject), self~combine("*", self~combine("-", .CppValue~new("double", 1), t, scope, thisObject), a, scope, thisObject), scope, thisObject)
        if t~value = 1 then return b
        x = self~combine("+", a, self~combine("*", t, self~combine("-", b, a, scope, thisObject), scope, thisObject), scope, thisObject)
        if (t~value > 1) = (b~value > a~value) then do; if b~value > x~value then return b; return x; end
        if b~value < x~value then return b
        return x
      end
      when (name = "midpoint" | name = "std::midpoint"), \self~isUserFunction(name, args~items, thisObject) then do
        a = args[1]; b = args[2]
        if right(a~type, 2) = "[]" then a = self~decayed(a)
        if right(a~type, 1) = "*" then do; steps = (b~value["key"] - a~value["key"]) / 2; return self~combine("+", a, .CppValue~new("long", trunc(steps)), self~globals, .nil); end
        if wordpos(a~type, "double float float80") > 0 then do
          bits = cppWidth(a~type)
          return .CppValue~new(a~type, cppFloat("/", cppFloat("+", a~value, b~value, bits), 2, bits))
        end
        return .CppValue~new(a~type, a~value + trunc((b~value - a~value) / 2))
      end
      when name = "unique" | name = "std::unique" then do
        items = args[1]~value["holder"]
        writePos = args[1]~value["key"]
        prevValue = .nil
        do ri = args[1]~value["key"] to args[2]~value["key"] - 1
          if prevValue == .nil then keep = 1
          else if args~items > 2 then keep = \self~truthOf(self~callable(args[3], .array~of(prevValue, items[ri]), thisObject))
          else keep = \self~same(items[ri], prevValue)
          if keep then do
            if writePos \= ri then self~assignCell(items[writePos], items[ri], items[ri]~type, 1)
            prevValue = items[writePos]
            writePos += 1
          end
        end
        return .CppValue~new(".iterator", self~shifted(args[1]~value, writePos - args[1]~value["key"]))
      end
      when name = "remove" | name = "std::remove" then do
        items = args[1]~value["holder"]
        writePos = args[1]~value["key"]
        do ri = args[1]~value["key"] to args[2]~value["key"] - 1
          if \self~same(items[ri], args[3]) then do
            if writePos \= ri then self~assignCell(items[writePos], items[ri], items[ri]~type, 1)
            writePos += 1
          end
        end
        return .CppValue~new(".iterator", self~shifted(args[1]~value, writePos - args[1]~value["key"]))
      end
      when name = "find" | name = "std::find" then do
        holder = args[1]~value["holder"]
        do fi = args[1]~value["key"] to args[2]~value["key"] - 1
          if self~same(holder[fi], args[3]) then ,
            return .CppValue~new(".iterator", self~shifted(args[1]~value, fi - args[1]~value["key"]))
        end
        return args[2]
      end
      when pos("holds_alternative", name) > 0 then do
        wanted = ""
        if self~pendingTemplateArgs \= .nil then wanted = self~pendingTemplateArgs[1]
        self~pendingTemplateArgs = .nil
        return .CppValue~new("bool", self~heldBy(args[1]) = self~alternative(args[1]~type, wanted))
      end
      when name = "get_if" | name = "std::get_if" then do
        cell = args[1]~value["holder"][args[1]~value["key"]]; at = self~alternative(cell~type, callee["templateArgs"][1]); type = self~typeParts(cell~type)[at] || "*"
        if self~heldBy(cell) \= at then return .CppValue~new(type, .nil)
        return .CppValue~new(type, .CppDir~of("holder", .array~of(cell~value), "key", 1))
      end
      when name = "visit" | name = "std::visit" then do
        inside = .array~new; do vi = 2 to args~items; if left(args[vi]~type, 8) \= "variant<" then raise syntax 93.900 additional ("visit of a" args[vi]~type "- does not compile"); inside~append(self~named(args[vi]~value)); end
        return self~callable(args[1], inside, thisObject)
      end
      when name = "to_string" | name = "std::to_string" then do
        if cppWidth(args[1]~type) > 0 then return .CppValue~new("string", cppFixed(args[1]~value, 6, cppWidth(args[1]~type)))
        if args[1]~value~isA(.CppObject) then args[1] = self~plainOf(args[1])
        if \self~isNumber(args[1]), \self~enumTypes~hasIndex(args[1]~type) then raise syntax 93.900 additional ("std::to_string of a" args[1]~type "- does not compile")
        number = args[1]~value; if \datatype(number, "N") then number = c2d(number)
        return .CppValue~new("string", format(number, , 0))
      end
      when name = "string_view" | name = "std::string_view" then do
        if args~items = 0 then return .CppView~new
        if args~items = 1 then return self~convert(args[1], "string_view")
        if args[2]~type = ".iterator" then raise syntax 93.900 additional ("a std::string_view of two iterators - not supported yet")
        if args[2]~type = "char*" then do
          text = self~pointerText(args[1], args[2]); from = self~decayed(args[1])
          if from~value = .nil then return .CppView~new
          return .CppView~new(from~value["holder"], from~value["key"] - 1, length(text))
        end
        many = args[2]~value
        if args[1]~type = "char[]" | args[1]~type = "char*" then do
          from = self~decayed(args[1]); if from~value = .nil then do; if many = 0 then return .CppView~new; raise syntax 93.900 additional ("a std::string_view of a null pointer - UB refused"); end
          if from~value~isA(.Directory) then do
            text = self~pointerText(from, .CppValue~new("char*", .CppDir~of("holder", from~value["holder"], "key", from~value["key"] + many)))
            return .CppView~new(from~value["holder"], from~value["key"] - 1, many)
          end
        end
        text = args[1]~toString; if many > length(text) then raise syntax 93.900 additional ("a std::string_view beyond the end of the text - not supported yet")
        return .CppView~new(.nil, 0, 0, left(text, many))
      end
      when name = "string" | name = "std::string" then do
        if args~items >= 2 then return self~textFrom(args)
        if args~items = 1 then return .CppValue~new("string", args[1]~toString)
        return .CppValue~new("string", "")
      end
      when name = "getline" | name = "std::getline" then do
        ref = self~lvalue(node["args"][2], scope, thisObject)
        cell = ref["holder"][ref["key"]]
        delim = "0a"x; if args~items >= 3 then delim = left(args[3]~toString, 1)
        if args[1]~type \= "string", args[1]~failed then return args[1]
        parse value self~sourceOf(args[1]) with .
        text = self~sourceOf(args[1]); st = self~streamOf(args[1])
        if st~ended then do; self~streamFails(args[1]); return args[1]; end
        cell~value = ""; cell~initialized = 1
        if st~readAt > length(text) then do; st~ended = 1; self~streamFails(args[1]); return args[1]; end
        stop = pos(delim, text, st~readAt); if stop = 0 then do; stop = length(text) + 1; st~ended = 1; end
        cell~value = substr(text, st~readAt, stop - st~readAt); st~readAt = stop + 1
        if args[1]~type = "istream" then do; cell~tainted = 1; self~recordWrite("getline", "", cell); end
        return args[1]
      end
      when pos("numeric_limits", name) > 0 then do
        limited = "int"
        if callee~hasIndex("templateArgs") then limited = self~boundType(callee["templateArgs"][1])
        what = substr(name, lastpos(":", name) + 1)
        if cppWidth(limited) > 0 then do
          bits = cppWidth(limited); top = 1024; if limited = "float" then top = 128; if limited = "float80" then top = 16384
          kinds = wordpos(limited, "float double float80")
          select
            when what = "digits" then return .CppValue~new("int", bits)
            when what = "digits10" then return .CppValue~new("int", word("6 15 18", kinds))
            when what = "max_digits10" then return .CppValue~new("int", word("9 17 21", kinds))
            when what = "max_exponent" then return .CppValue~new("int", top)
            when what = "min_exponent" then return .CppValue~new("int", 3 - top)
            when what = "max_exponent10" then return .CppValue~new("int", word("38 308 4932", kinds))
            when what = "min_exponent10" then return .CppValue~new("int", word("-37 -307 -4931", kinds))
            when what = "radix" then return .CppValue~new("int", 2)
            when wordpos(what, "is_signed is_specialized has_infinity has_quiet_NaN is_iec559 is_bounded") > 0 then return .CppValue~new("bool", 1)
            when wordpos(what, "is_integer is_exact is_modulo") > 0 then return .CppValue~new("bool", 0)
            when what = "denorm_min" then made = cppNearest(2 ** (3 - top - bits), bits)
            when what = "max" then made = cppNearest((2 - 2 ** (1 - bits)) * 2 ** (top - 1), bits)
            when what = "lowest" then made = -cppNearest((2 - 2 ** (1 - bits)) * 2 ** (top - 1), bits)
            when what = "min" then made = cppNearest(2 ** (2 - top), bits)
            when what = "epsilon" then made = 2 ** (1 - bits)
            when what = "infinity" then made = "inf"
            when what = "quiet_NaN" then made = "nan"
            otherwise raise syntax 93.900 additional ("numeric_limits<" || limited || ">::" || what "- not supported yet")
          end
          return .CppValue~new(limited, made)
        end
        limited = translate(limited, "_", " ")
        limits = "unsigned_char 0 255 signed_char -128 127 unsigned_short 0 65535 unsigned_long 0 18446744073709551615 long_long -9223372036854775808 9223372036854775807 unsigned_long_long 0 18446744073709551615 int -2147483648 2147483647 unsigned 0 4294967295 long -9223372036854775808 9223372036854775807 size_t 0 18446744073709551615 short -32768 32767 char -128 127 bool 0 1"
        at = wordpos(limited, limits)
        if at > 0, what = "digits" then do; top = word(limits, at + 2); n = 0; do while top > 0; n += 1; top = top % 2; end; return .CppValue~new("int", n); end
        if at > 0, what = "is_signed" then return .CppValue~new("bool", word(limits, at + 1) < 0)
        if at > 0, what = "digits10" then do; top = word(limits, at + 2); return .CppValue~new("int", length(top) - 1); end
        if at > 0, wordpos(what, "is_integer is_exact is_specialized is_bounded") > 0 then return .CppValue~new("bool", 1)
        if at > 0, wordpos(what, "is_iec559 has_infinity has_quiet_NaN") > 0 then return .CppValue~new("bool", 0)
        if at > 0, what = "radix" then return .CppValue~new("int", 2)
        if at = 0 | wordpos(what, "max min lowest") = 0 then raise syntax 93.900 additional ("numeric_limits<" || limited || ">::" || what "- not supported yet")
        limited = translate(limited, " ", "_"); if at \= 0 & word(limits, at) = "size_t" then limited = "size_t"
        if what = "max" then return .CppValue~new(limited, word(limits, at + 2))
        return .CppValue~new(limited, word(limits, at + 1))
      end
      when args~items = 0, wordpos(changestr("std::", left(name, pos("<", name"<") - 1), ""), self~FUNCTORS) > 0 then return .CppValue~new("comparator", changestr("std::", left(name, pos("<", name"<") - 1), ""))
      when name = "std::swap" | (name = "swap" & self~freeFunction("swap", args) == "") then do
        cellA = self~bound(args[1]); cellB = self~bound(args[2])
        if cellA~value~isA(.CppObject), cellB~value~isA(.CppObject), self~classes~hasIndex(cellA~value~className) then do
          held = self~place(self~movedView(cellA), "auto")                    /* as std::swap: one construction, two assignments */
          self~assignCell(cellA, cellB, cellA~type, 1)
          self~assignCell(cellB, held, cellB~type, 1)
          self~endValue(held)
          return .CppValue~new("void", 0)
        end
        tmpValue = cellA~value
        cellA~value = cellB~value
        cellB~value = tmpValue
        return .CppValue~new("void", 0)
      end
      when pos("::", name) > 0, self~classes~hasIndex(left(name, pos("::", name) - 1)) then do
        qualifiedClass = left(name, pos("::", name) - 1)
        qualifiedMethod = substr(name, pos("::", name) + 2)
        if callee~hasIndex("templateArgs") then do
          specClass = qualifiedClass || "<" || self~templateArgsOf(callee["templateArgs"], scope, thisObject)~toString("L", ",") || ">"
          if self~classes~hasIndex(specClass) then qualifiedClass = specClass
        end
        qm = self~findMethod(qualifiedClass, qualifiedMethod, args~items)
        if qm \= .nil then do
          if callee~hasIndex("templateArgs") then self~pendingBindings = self~classBindings(specClass)
          if thisObject = .nil then return self~invoke(qm, args, .CppObject~new(qualifiedClass))
          return self~invoke(qm, args, thisObject)
        end
        return self~callFunction(name, args, thisObject)
      end
      when wordpos(name, "__builtin_popcount __builtin_popcountll __builtin_popcountl std::popcount") > 0 then do
        bitsLeft = args[1]~value; if bitsLeft < 0 then bitsLeft += 18446744073709551616; ones = 0
        if args[1]~value < 0, args[1]~type = "int" then bitsLeft = args[1]~value + 4294967296
        do while bitsLeft > 0; ones += bitsLeft // 2; bitsLeft = bitsLeft % 2; end
        return .CppValue~new("int", ones)
      end
      when wordpos(changestr("std::", name, ""), "countr_zero countl_zero countr_one countl_one has_single_bit bit_ceil bit_floor bit_width rotl rotr __builtin_ctz __builtin_clz __builtin_ctzll __builtin_clzll __builtin_ctzl __builtin_clzl") > 0, \self~functions~hasIndex(name || "/" || args~items) then return self~bitWork(changestr("std::", name, ""), args)
      when self~isMaths(name, args) then return self~maths(name, args)
      when wordpos(changestr("std::", name, ""), "stoi stol stoll stoul stoull") > 0 then return self~wholeNumber(name, args)
      when wordpos(changestr("std::", name, ""), "stod stof stold") > 0 then return self~realNumber(name, args)
      when wordpos(name, "std::ios::sync_with_stdio std::ios_base::sync_with_stdio ios::sync_with_stdio ios_base::sync_with_stdio") > 0 then return .CppValue~new("bool", 1)
      when wordpos(substr(name, lastpos(":", name) + 1), "runtime_error logic_error out_of_range invalid_argument bad_alloc length_error domain_error range_error overflow_error underflow_error exception bad_cast") > 0 then do
        excObject = .CppObject~new("exception")
        if args~items = 0 then excObject~fields["message"] = .CppValue~new("string", name)
        else excObject~fields["message"] = .CppValue~new("string", args[1]~toString)
        excType = name
        if pos("::", excType) > 0 then excType = substr(excType, pos("::", excType) + 2)
        return .CppValue~new(excType, excObject)
      end
      when name = "printf" | name = "fprintf" then do
        toErrors = 0
        if name = "fprintf" then do; if args[1]~type \= "FILE*" then raise syntax 93.900 additional ("fprintf to a file - not supported yet"); toErrors = args[1]~value = "cerr"; args = args~section(2); end
        format = args[1]
        if format~tainted then raise syntax 93.900 additional ("tainted format string - format-string attack refused")
        if pos("%n", format~toString) > 0 then raise syntax 93.900 additional ("%n write primitive - format-string attack refused")
        formatted = self~formatPrintf(format~toString, args)
        if toErrors then self~errorOutput ||= formatted; else self~output ||= formatted
        return .CppValue~new("int", length(formatted))
      end
      when name = "strcat" then do
        dest = args[1]
        srcText = args[2]~toString
        if right(dest~type, 2) = "[]", dest~value~isA(.Array) then do
          capacity = dest~value~items
          current = ""
          do cell over dest~value
            if cell~value = 0 then leave
            if datatype(cell~value, "N") then current ||= d2c(cell~value)
            else current ||= cell~value
          end
          resultText = srcText
          if name = "strcat" then resultText = current || srcText
          if length(resultText) + 1 > capacity then ,
            raise syntax 93.900 additional (name "would overflow destination buffer - refused")
          do i = 1 to length(resultText)
            dest~value[i]~value = c2d(substr(resultText, i, 1))
            dest~value[i]~initialized = 1
          end
          dest~value[length(resultText) + 1]~value = 0
          dest~value[length(resultText) + 1]~initialized = 1
          self~recordWrite(name, "", dest)
          return dest
        end
        raise syntax 93.900 additional ("unbounded" name "- buffer overflow primitive refused, use bounded form")
      end
      when name = "strcpy" | name = "gets" | name = "scanf" then ,
        raise syntax 93.900 additional ("unbounded" name "- buffer overflow primitive refused, use bounded form")
      when name = "system" | name = "popen" then do
        if args[1]~tainted then raise syntax 93.900 additional ("tainted input reached command sink" name "- command injection refused")
        raise syntax 93.900 additional ("command execution" name "requires dummy API registration")
      end
      when name = "std::addressof", args~items = 1 then do
        if args[1]~type = ".iterator" then raise syntax 93.900 additional ("std::addressof of an iterator - not supported yet")
        return self~eval(.CppDir~of("node", "unary", "op", "&", "operand", node["args"][1]), scope, thisObject)
      end
      when name = "std::throw_with_nested", args~items = 1 then do
        thrown = self~place(args[1], "auto"); thrown~isLiteral = args[1]~isLiteral; thrown~category = 0; thrown~temporary = 0
        inner = self~currentException; if inner = .nil then raise syntax 93.900 additional ("std::throw_with_nested without an exception - not supported yet")
        kept = self~place(self~named(inner), "auto"); kept~isLiteral = inner~isLiteral
        do key over .array~of(inner, inner~value); if self~nestedIn~hasIndex(key) then do; self~nestedIn[kept] = self~nestedIn[key]; if kept~value~isA(.CppObject) then self~nestedIn[kept~value] = self~nestedIn[key]; leave; end; end
        self~nestedIn[thrown] = kept; if thrown~value~isA(.CppObject) then self~nestedIn[thrown~value] = kept
        self~pendingThrow = thrown; raise syntax 93.900 additional ("CPP_THROW")
      end
      when name = "std::rethrow_if_nested", args~items = 1 then do
        inner = self~nestedIn[args[1]]; if inner = .nil, args[1]~value~isA(.CppObject) then inner = self~nestedIn[args[1]~value]
        if inner = .nil then return .CppValue~new("void", 0)
        self~pendingThrow = inner; raise syntax 93.900 additional ("CPP_THROW")
      end
      when name = "std::tuple_cat", args~items > 0 then do
        items = .array~new
        do one over args
          if one~type = "pair" then do; items~append(one~value~fields["first"]); items~append(one~value~fields["second"]); end
          else if left(one~type, 6) = "tuple<", one~value~isA(.Array) then items~appendAll(one~value)
          else raise syntax 93.900 additional ("std::tuple_cat of a" one~type "- not supported yet")
        end
        return self~callNamed("std::make_tuple", items, thisObject)
      end
      when name = "sscanf", args~items > 1 then return self~scanText(args[1]~toString, args[2]~toString, args~section(3))
      when name = "operator_new" then return self~rawMemory(args[1]~value)
      when name = "operator_delete" then do
        ref = args[1]~value; if ref = .nil then return .CppValue~new("void", 0)
        raw = .nil; if ref~isA(.Directory) then if ref["holder"]~isA(.Array) then raw = self~rawOf[ref["holder"]]
        if raw = .nil then raise syntax 93.900 additional ("operator delete of memory that is not from operator new - UB refused")
        if ref["key"] \= 1 | \raw["own"] then raise syntax 93.900 additional ("operator delete of memory that is not from operator new - UB refused")
        if raw["gone"] then raise syntax 93.900 additional ("double free - refused")
        raw["gone"] = 1; do cell over ref["holder"]; cell~expired = 1; end; if raw["slots"] \= .nil then do cell over raw["slots"]; cell~expired = 1; end
        return .CppValue~new("void", 0)
      end
      when wordpos(name, "std::construct_at construct_at") > 0, args~items > 0 then do
        type = self~boundType(left(args[1]~type, length(args[1]~type) - 1)); if right(args[1]~type, 1) \= "*" then raise syntax 93.900 additional ("std::construct_at of a" args[1]~type "- does not compile")
        rest = args~section(2)
        if self~classes~hasIndex(type) then do; if self~hasConstructor(type) then made = self~construct(type, rest); else made = self~aggregateOf(type, rest); end
        else if rest~items = 0 then do; made = self~defaultValue(type); self~zeroed(made); end
        else if rest~items = 1, pos("<", type) = 0 then made = self~store(rest[1], type)
        else made = self~builtWith(type, rest)
        return self~placeNew(args[1], type, made)
      end
      when wordpos(name, "std::destroy_at destroy_at") > 0, args~items = 1 then do
        if \args[1]~value~isA(.Directory) then raise syntax 93.900 additional ("std::destroy_at of a null pointer - UB refused")
        self~endPlace(args[1]~value["holder"], args[1]~value["key"]); return .CppValue~new("void", 0)
      end
      when name = "malloc" then do
        self~allocCount += 1
        if self~failAllocAt = self~allocCount then return .CppValue~new("void*", .nil)
        size = args[1]~value
        if size < 0 then raise syntax 93.900 additional ("negative allocation size - refused")
        cells = .array~new
        do i = 1 to max(1, size)
          cell = .CppValue~new("int", 0)
          cell~initialized = 0
          cells~append(cell)
        end
        id = self~heap~items + 1
        self~heap[id] = cells
        return .CppValue~new("void*", .CppDir~of("holder", cells, "key", 1, "heapId", id, "allocBytes", size))
      end
      when name = "calloc" then do
        size = args[1]~value * args[2]~value
        cells = .array~new
        do i = 1 to max(1, size)
          cells~append(.CppValue~new("int", 0))
        end
        id = self~heap~items + 1
        self~heap[id] = cells
        return .CppValue~new("void*", .CppDir~of("holder", cells, "key", 1, "heapId", id))
      end
      when name = "realloc" then do
        oldRef = args[1]~value
        size = args[2]~value
        cells = .array~new
        do i = 1 to max(1, size)
          if oldRef \= .nil, i <= oldRef["holder"]~items then cells~append(oldRef["holder"][i]~copy)
          else do
            cell = .CppValue~new("int", 0)
            cell~initialized = 0
            cells~append(cell)
          end
        end
        if oldRef \= .nil then do
          do cell over oldRef["holder"]
            cell~expired = 1
          end
        end
        id = self~heap~items + 1
        self~heap[id] = cells
        return .CppValue~new("void*", .CppDir~of("holder", cells, "key", 1, "heapId", id))
      end
      when name = "memset" | name = "memcpy" | name = "memmove" then do
        dest = args[1]
        if right(dest~type, 2) = "[]", dest~value~isA(.Array) then destRef = .CppDir~of("holder", dest~value, "key", 1)
        else destRef = dest~value
        count = args[3]~value
        if destRef["holder"]~isA(.Array), (count > destRef["holder"]~items | right(dest~type, 1) = "*") then do
          elemType = left(dest~type, length(dest~type) - 2)
          if right(dest~type, 1) = "*" then elemType = left(dest~type, length(dest~type) - 1)
          fake = .CppDir~of("node", "sizeof", "type", elemType)
          elemSize = self~eval(fake, scope, thisObject)~value
          if elemSize > 1 then count = trunc(count / elemSize)
        end
        if destRef~hasIndex("holder"), \destRef["holder"]~isA(.Array) then do
          cell = destRef["holder"][destRef["key"]]
          if name = "memcpy", cell~value~isA(.CppObject) then do
            srcCheck = args[2]~value
            if srcCheck~isA(.Directory), srcCheck["holder"] == cell~value~fields then ,
              raise syntax 93.900 additional ("memcpy overlapping ranges - UB refused, use memmove")
          end
          if name = "memset" then do
            byte = args[2]~value // 256
            if cell~value~isA(.CppObject) then do
              do fieldName over cell~value~fields
                fieldCell = cell~value~fields[fieldName]
                if fieldCell~value~isA(.Array) then do
                  do elem over fieldCell~value
                    if elem~value~isA(.Array) then do
                      do subElem over elem~value
                        subElem~value = byte
                        subElem~initialized = 1
                      end
                    end
                    else do
                      elem~value = byte
                      elem~initialized = 1
                    end
                  end
                end
                else do
                  fieldCell~value = byte
                  fieldCell~initialized = 1
                end
              end
            end
            else do
              cell~value = byte * 16843009
              if count < 4 then cell~value = byte * ((256 ** count) - 1) / 255
            end
          end
          else do
            src = args[2]
            srcRef = src~value
            if right(src~type, 2) = "[]", src~value~isA(.Array) then srcRef = .CppDir~of("holder", src~value, "key", 1)
            srcCell = srcRef["holder"][srcRef["key"]]
            if srcCell~value~isA(.CppObject), cell~value~isA(.CppObject) then do
              copiedObject = .CppObject~new(srcCell~value~className)
              do fieldName over srcCell~value~fields
                copiedObject~fields[fieldName] = srcCell~value~fields[fieldName]~copy
              end
              cell~value = copiedObject
              cell~type = srcCell~type
            end
            else if srcCell~value~isA(.CppObject) then do
              do fieldName over srcCell~value~fields
                cell~value = srcCell~value~fields[fieldName]~value
                leave
              end
            end
            else do
              cell~value = srcCell~value
              cell~type = srcCell~type
            end
          end
          if name = "memset" then cell~initialized = 1
          else cell~initialized = srcCell~initialized
          self~recordWrite(name, "", cell)
          return dest
        end
        if name = "memset" then do
          do i = 0 to count - 1
            cell = destRef["holder"][destRef["key"] + i]
            cell~value = args[2]~value
            cell~initialized = 1
            self~recordWrite("memset", "", cell)
          end
        end
        else do
          src = args[2]
          if right(src~type, 2) = "[]", src~value~isA(.Array) then srcRef = .CppDir~of("holder", src~value, "key", 1)
          else srcRef = src~value
          if name = "memcpy", destRef["holder"] == srcRef["holder"] then do
            if destRef["key"] < srcRef["key"] + count & srcRef["key"] < destRef["key"] + count then ,
              raise syntax 93.900 additional ("memcpy overlapping ranges - UB refused, use memmove")
          end
          copied = .array~new
          if \srcRef["holder"]~isA(.Array) then copied~append(srcRef["holder"][srcRef["key"]]~copy)
          else do i = 0 to count - 1
            copied~append(srcRef["holder"][srcRef["key"] + i]~copy)
          end
          do i = 0 to count - 1
            cell = destRef["holder"][destRef["key"] + i]
            cell~value = copied[i + 1]~value
            cell~type = copied[i + 1]~type
            cell~initialized = 1
            self~recordWrite(name, "", cell)
          end
        end
        return dest
      end
      when name = "free" then do
        ref = args[1]~value
        if ref = .nil then return .CppValue~new("void", 0)
        if ref~isA(.Directory) then if self~heapKind[ref["holder"]] \= .nil then raise syntax 93.900 additional ("free of what" self~heapKind[ref["holder"]] "made - UB refused")
        if ref["key"] \= 1 then raise syntax 93.900 additional ("free of interior pointer - UB refused")
        if ref["holder"][1]~expired then raise syntax 93.900 additional ("double free - refused")
        do cell over ref["holder"]
          cell~expired = 1
          if cell~value~isA(.CppObject) then do
            do fieldName over cell~value~fields
              fieldCell = cell~value~fields[fieldName]
              fieldCell~expired = 1
              if fieldCell~value~isA(.Array) then do
                do elem over fieldCell~value
                  elem~expired = 1
                end
              end
            end
          end
        end
        return .CppValue~new("void", 0)
      end
      when name = "expected" | name = "std::expected" | name = "optional" | name = "std::optional" then do
        return .CppValue~new(name || "<int>", args[1])
      end
      when name = "source_location::current" | name = "std::source_location::current" then do
        locObject = .CppObject~new("source_location")
        locLine = 1
        if node["callee"]~hasIndex("line") then locLine = node["callee"]["line"]
        locObject~fields["line"] = .CppValue~new("int", locLine)
        fnName = "main"
        if self~methodStack~items > 0 then fnName = self~methodStack[self~methodStack~items]
        locObject~fields["function_name"] = .CppValue~new("string", fnName)
        locObject~fields["file_name"] = .CppValue~new("string", "main.cpp")
        return .CppValue~new("source_location", locObject)
      end
      when name = "stacktrace::current" | name = "std::stacktrace::current" then do
        frames = ""
        do frameName over self~methodStack
          frames ||= frameName || ";"
        end
        return .CppValue~new("string", frames)
      end
      when name = "ranges::sort" | name = "std::ranges::sort" then do
        items = args[1]~value
        compare = .nil; if args~items > 1 then compare = args[2]
        self~sortCells(items, 1, items~items, compare, thisObject)
        return .CppValue~new("void", 0)
      end
      when name = "print" | name = "std::print" | name = "println" | name = "std::println" then do
        text = args[1]~toString
        do ai = 2 to args~items
          parse var text before "{}" after
          text = before || args[ai]~toString || after
        end
        self~output = self~output || text
        if pos("println", name) > 0 then self~output = self~output || "0a"x
        return .CppValue~new("void", 0)
      end
      when name = "format" | name = "std::format" then do
        text = args[1]~toString
        do ai = 2 to args~items
          bracePos = pos("{", text)
          if bracePos = 0 then leave
          closePos = pos("}", text, bracePos)
          spec = substr(text, bracePos + 1, closePos - bracePos - 1)
          piece = args[ai]~toString
          if left(spec, 2) = ":>" then piece = right(piece, substr(spec, 3))
          else if left(spec, 2) = ":<" then piece = left(piece, substr(spec, 3))
          else if left(spec, 3) = ":0" then piece = right(piece, substr(spec, 3), "0")
          else if left(spec, 2) = ":." then piece = format(args[ai]~value, , substr(spec, 3, length(spec) - 3))
          text = left(text, bracePos - 1) || piece || substr(text, closePos + 1)
        end
        return .CppValue~new("string", text)
      end
      when name = "setfill" | name = "std::setfill" then do
        return .CppValue~new("manipulator", "setfill" c2d(left(args[1]~toString, 1)))
      end
      when pos("span", name) > 0 then do
        spanItems = .array~new
        if args~items >= 2, args[1]~value~isA(.Array) then do
          do si = 1 to args[2]~value
            spanItems~append(args[1]~value[si])
          end
        end
        return .CppValue~new("span<int>", spanItems)
      end
      when name = "move" | name = "std::move" then do
        if args~items \= 1 then raise syntax 93.900 additional ("std::move of a range - not supported")
        return self~movedView(args[1])
      end
      when name = "forward" | name = "std::forward" then do
        bindings = .nil
        if self~callDepth > 0 then bindings = self~bindingStack[self~callDepth]
        if bindings \= .nil, callee~hasIndex("templateArgs"), bindings["rvalue" node["callee"]["templateArgs"][1]] = 1 then return self~movedView(args[1])
        return args[1]
      end
      when name = "make_pair" | name = "std::make_pair" then do
        if args~items \= 2 then raise syntax 93.900 additional ("make_pair of" args~items "values - does not compile")
        both = .CppObject~new("pair"); both~fields["first"] = self~place(self~passed(args[1]), "auto"); both~fields["second"] = self~place(self~passed(args[2]), "auto")
        do half over .array~of("first", "second"); if both~fields[half]~isLiteral then both~fields[half] = self~convert(both~fields[half], "string"); end
        both = .CppValue~new("pair", both); if both~value~fields["first"]~value~isA(.CppObject) | both~value~fields["second"]~value~isA(.CppObject) then both~category = 1
        return both
      end
      when name = "tie" | name = "std::tie" | name = "std::forward_as_tuple" then do
        held = .array~new; do arg over args; held~append(self~bound(arg)); end
        text = ""; do part over self~typeParts(self~tupleType(held)); text ||= "," || part"&"; end
        return .CppValue~new("tuple<"substr(text, 2)">", held)
      end
      when wordpos(changestr("std::", name, ""), "stringstream istringstream ostringstream") > 0, args~items < 2 then do
        text = ""; if args~items = 1 then text = args[1]~toString
        value = .CppValue~new("stringstream", text); self~streamOf(value)~begun = text \== ""
        return value
      end
      when name = "apply" | name = "std::apply" then do
        if args[2]~value~isA(.Array) then parts = args[2]~value; else parts = self~halves(args[2])
        given = .array~new; do part over parts; given~append(self~named(part)); end
        return self~callable(args[1], given, thisObject)
      end
      when name = "iter_swap" | name = "std::iter_swap" then do
        a = self~asIterator(args[1])~value; b = self~asIterator(args[2])~value
        if a["key"] > a["holder"]~items | b["key"] > b["holder"]~items then raise syntax 93.900 additional ("iter_swap at the end - UB refused")
        self~trade(a["holder"][a["key"]], b["holder"][b["key"]])
        return .CppValue~new("void", 0)
      end
      when wordpos(changestr("std::", name, ""), "strcpy strcat strncpy") > 0, \self~functions~hasIndex(name || "/" || args~items) then do
        bare = changestr("std::", name, ""); text = self~upToZero(args[2])
        if right(args[1]~type, 2) = "[]" then do; cells = args[1]~value; at = 1; end
        else do; if args[1]~value = .nil then raise syntax 93.900 additional (bare "to a null pointer - UB refused"); cells = args[1]~value["holder"]; at = args[1]~value["key"]; end
        if bare = "strcat" then at += length(self~upToZero(args[1]))
        text ||= "00"x; if bare = "strncpy" then text = left(text, args[3]~value, "00"x)
        if at + length(text) - 1 > cells~items then raise syntax 93.900 additional (bare "beyond the end of the array - UB refused")
        do ci = 1 to length(text); cell = cells[at + ci - 1]; cell~value = self~convert(.CppValue~new("char", c2d(substr(text, ci, 1))), "char")~value; cell~initialized = 1; end
        return args[1]
      end
      when name = "as_const" | name = "std::as_const" then return self~bound(args[1])
      when name = "current_exception" | name = "std::current_exception" then do
        if self~currentException = .nil then return .CppValue~new("exception_ptr", .nil)
        kept = self~place(self~named(self~currentException), "auto"); kept~isLiteral = self~currentException~isLiteral
        return .CppValue~new("exception_ptr", kept)
      end
      when name = "rethrow_exception" | name = "std::rethrow_exception" then do
        if args[1]~value = .nil then raise syntax 93.900 additional ("rethrow_exception of nothing - UB refused")
        self~pendingThrow = args[1]~value; raise syntax 93.900 additional ("CPP_THROW")
      end
      when name = "make_exception_ptr" | name = "std::make_exception_ptr" then return .CppValue~new("exception_ptr", self~place(args[1], "auto"))
      when name = "exchange" | name = "std::exchange" then do
        cell = self~bound(args[1]); was = self~place(self~movedView(cell), "auto"); was~category = 1
        given = args[2]; if given~type = "initlist" then given = self~elementFrom(given, cell~type)
        self~assignCell(cell, given, cell~type, args[2]~category > 0)
        return was
      end
      when name = "bind" | name = "std::bind" then do
        held = .array~new; do ai = 2 to args~items; if wordpos(args[ai]~type, "placeholder reference") > 0 then held~append(args[ai]); else held~append(self~place(args[ai], "auto")); end
        return .CppValue~new("bound", .CppDir~of("what", self~place(args[1], "auto"), "args", held))
      end
      when wordpos(name, "ref cref std::ref std::cref") > 0 then return .CppValue~new("reference", self~bound(args[1]))
      when name = "mem_fn" | name = "std::mem_fn" then return args[1]
      when name = "invoke" | name = "std::invoke" then return self~callable(args[1], args~section(2), thisObject)
      when wordpos(changestr("std::", name, ""), "begin end cbegin cend rbegin rend crbegin crend size empty data ssize") > 0, args~items = 1, \self~functions~hasIndex(name"/1") then do
        bare = changestr("std::", name, ""); cell = self~bound(args[1]); plain = right(cell~type, 2) = "[]" | cell~type = "initlist"
        if plain, wordpos(bare, "rbegin rend crbegin crend") > 0 then return self~mirror(cell~value, .nil, bare)
        if plain, bare = "size" | bare = "ssize" then return .CppValue~new(word("size_t long", 1 + (bare = "ssize")), cell~value~items)
        if plain, pos("begin", bare) > 0 then return .CppValue~new(".iterator", .CppDir~of("holder", cell~value, "key", 1))
        if plain, pos("end", bare) > 0 then return .CppValue~new(".iterator", .CppDir~of("holder", cell~value, "key", cell~value~items + 1))
        if plain, bare = "data" then return self~decayed(cell)
        if bare = "ssize" then return .CppValue~new("long", self~evalCall(.CppDir~of("node", "call", "args", .array~new, "callee", .CppDir~of("node", "member", "member", "size", "arrow", 0, "object", .CppDir~of("node", "cell", "cell", cell))), scope, thisObject)~value)
        return self~evalCall(.CppDir~of("node", "call", "args", .array~new, "callee", .CppDir~of("node", "member", "member", bare, "arrow", 0, "object", .CppDir~of("node", "cell", "cell", cell))), scope, thisObject)
      end
      when (name = "mismatch" | name = "std::mismatch") & args~items >= 3 then do
        a = self~asIterator(args[1]); last = self~asIterator(args[2])~value["key"]; b = self~asIterator(args[3]); stop = b~value["holder"]~items + 1; test = .nil
        if args~items > 3, args[4]~type = ".iterator" then do; stop = args[4]~value["key"]; if args~items > 4 then test = args[5]; end
        else if args~items > 3 then test = args[4]
        n = 0
        do while a~value["key"] + n < last & b~value["key"] + n < stop
          x = self~named(a~value["holder"][a~value["key"] + n]); y = self~named(b~value["holder"][b~value["key"] + n])
          if test = .nil then alike = self~same(x, y); else alike = self~truthOf(self~callable(test, .array~of(x, y), thisObject))
          if \alike then leave
          n += 1
        end
        both = .CppObject~new("pair"); both~fields["first"] = .CppValue~new(".iterator", self~shifted(a~value, n)); both~fields["second"] = .CppValue~new(".iterator", self~shifted(b~value, n))
        return .CppValue~new("pair", both)
      end
      when name = "lexicographical_compare" | name = "std::lexicographical_compare" then do
        a = self~rangeItems(self~asIterator(args[1]), self~asIterator(args[2])); b = self~rangeItems(self~asIterator(args[3]), self~asIterator(args[4])); compare = .nil; if args~items > 4 then compare = args[5]
        do ci = 1 to min(a~items, b~items)
          if self~before(a[ci], b[ci], compare, thisObject) then return .CppValue~new("bool", 1)
          if self~before(b[ci], a[ci], compare, thisObject) then return .CppValue~new("bool", 0)
        end
        return .CppValue~new("bool", a~items < b~items)
      end
      when wordpos(name, "ostream_iterator std::ostream_iterator") > 0 then do
        between = ""; if args~items > 1 then between = args[2]~toString
        return .CppValue~new("outiter", .CppDir~of("stream", self~bound(args[1]), "between", between))
      end
      when name = "make_tuple" | name = "std::make_tuple" then do
        held = .array~new; do arg over args; held~append(self~place(arg, "auto")); end
        return .CppValue~new(self~tupleType(held), held)
      end
      when name = "std::get" | (name = "get" & callee~hasIndex("templateArgs")) then do
        if callee~hasIndex("templateArgs") then do
          if left(args[1]~type, 8) = "variant<" then do
            if self~heldBy(args[1]) \= self~alternative(args[1]~type, callee["templateArgs"][1]) then self~throwStd("bad_variant_access")
            return args[1]~value
          end
          if args[1]~value~isA(.CppObject), args[1]~type = "pair" | left(args[1]~type, 5) = "pair<" then do
            which = callee["templateArgs"][1]
            if \datatype(which, "W") then raise syntax 93.900 additional ("get<" || which || "> of a pair - not supported yet")
            return args[1]~value~fields[word("first second", which + 1)]
          end
          if left(args[1]~type, 6) = "tuple<", \datatype(callee["templateArgs"][1], "W") then return args[1]~value[self~alternative(args[1]~type, callee["templateArgs"][1])]
          if datatype(callee["templateArgs"][1], "N") then do
            index = callee["templateArgs"][1] + 1
            return args[1]~value[index]
          end
          return args[1]~value
        end
        raise syntax 93.900 additional ("get needs template index")
      end
      when wordpos(name, "sort std::sort stable_sort std::stable_sort") > 0 then do
        sortOffset = 0
        if args[1]~type = ".iterator" then do
          items = args[1]~value["holder"]
          sortOffset = args[1]~value["key"] - 1
          sortCount = args[2]~value["key"] - args[1]~value["key"]
          if args[1]~value~hasIndex("mirrored"), \args[1]~value~hasIndex("mirrorOf") then raise syntax 93.900 additional (name "by reverse iterators of this container - not supported yet")
        end
        else do
          items = args[1]~value
          sortCount = items~items
        end
        compare = .nil; if args~items > 2 then compare = args[3]
        self~sortCells(items, 1 + sortOffset, sortCount + sortOffset, compare, thisObject, 0)
        if args[1]~type = ".iterator", args[1]~value~hasIndex("mirrorOf") then do                 /* the container itself, from its other end */
          whole = args[1]~value["mirrorOf"]
          do mi = 1 to items~items; whole[items~items - mi + 1] = items[mi]; end
        end
        if args[1]~type = ".iterator", args[1]~value~hasIndex("stringCell") then self~writeBack(args[1]~value)
        return .CppValue~new("void", 0)
      end
      when name = "std::quoted" | name = "quoted" then return self~quotedText(args)
      when name = "setw" | name = "std::setw" then do
        return .CppValue~new("manipulator", "setw" args[1]~value)
      end
      when name = "setprecision" | name = "std::setprecision" then do
        return .CppValue~new("manipulator", "setprecision" args[1]~value)
      end
      when name = "async" | name = "std::async" then do
        if args[1]~type = "launch" then args = args~section(2)
        given = .array~new; do ai = 2 to args~items; if args[ai]~type = "reference" then given~append(args[ai]~value); else given~append(self~named(args[ai])); end
        return .CppValue~new("future<int>", self~callable(args[1], given, thisObject))
      end
      when name = "regex_match" | name = "std::regex_match" then do
        text = args[1]~toString
        pattern = args[2]~value
        matched = 0
        if pattern = "[0-9]+" then matched = datatype(text, "W")
        else if pattern = "[a-z]+" then matched = verify(text, "abcdefghijklmnopqrstuvwxyz") = 0 & text \= ""
        else if pattern = ".*" then matched = 1
        else if verify(pattern, ".*+?[](){}|\^$", "M") > 0 then raise syntax 93.900 additional ("this regular expression - not supported yet")
        else matched = text = pattern
        return .CppValue~new("bool", matched)
      end
      when wordpos(changestr("std::", name, ""), "labs llabs") > 0, args~items = 1 then do
        n = self~convert(args[1], "long")~value; if n = -9223372036854775808 then raise syntax 93.900 additional (name "of the smallest long - UB refused")
        return .CppValue~new("long", abs(n))
      end
      when name = "abs" | name = "std::abs" then do
        if left(args[1]~type, 8) = "complex<" then do
          re = args[1]~value[1]~value; im = args[1]~value[2]~value
          return .CppValue~new("double", cppNearest(cppSqrt(re * re + im * im)))
        end
        kind = args[1]~type
        if cppWidth(kind) > 0 then do
          if left(args[1]~value, 1) == "-" then return .CppValue~new(kind, cppNegate(args[1]~value))
          return .CppValue~new(kind, args[1]~value)
        end
        if wordpos(kind, "char short bool") > 0 | kind = "signed char" | kind = "unsigned char" | kind = "unsigned short" then kind = "int"
        if (kind = "int" & args[1]~value = -2147483648) | args[1]~value = -9223372036854775808 then raise syntax 93.900 additional ("abs of the smallest" kind "- UB refused")
        return .CppValue~new(kind, abs(args[1]~value))
      end
      when name = "back_inserter" | name = "std::back_inserter" then return .CppValue~new("inserter", self~bound(args[1]))
      when name = "transform" | name = "std::transform" then do
        one = self~asIterator(args[1]); last = self~asIterator(args[2]); items = self~rangeItems(one, last)
        two = .nil; out = args[3]; what = args[args~items]
        if args~items = 5 then do; two = self~asIterator(args[3]); out = args[4]; end
        if out~type \= ".iterator" then out = self~asIterator(out)
        do ti = 1 to items~items
          given = .array~of(self~named(items[ti]))
          if two \= .nil then do
            at = two~value["key"] + ti - 1; if at > two~value["holder"]~items then raise syntax 93.900 additional ("transform reads beyond the end - UB refused")
            given~append(self~named(two~value["holder"][at]))
          end
          out = self~emit(out, self~callable(what, given, thisObject))
        end
        if out~type = ".iterator" then if out~value~hasIndex("stringCell") then self~writeBack(out~value)
        return out
      end
      when (name = "find_if" | name = "std::find_if"), args[1]~type = ".iterator" then do
        holder = args[1]~value["holder"]
        do fi = args[1]~value["key"] to args[2]~value["key"] - 1
          if self~truthOf(self~callable(args[3], .array~of(holder[fi]), thisObject)) then return .CppValue~new(".iterator", self~shifted(args[1]~value, fi - args[1]~value["key"]))
        end
        return args[2]
      end
      when name = "find_if" | name = "std::find_if" then do
        do elem over self~rangeItems(args[1], args[2])
          if self~truthOf(self~callable(args[3], .array~of(elem), thisObject)) then ,
            return .CppValue~new("int*", .CppDir~of("holder", .array~of(elem), "key", 1))
        end
        return .CppValue~new("int*", .nil)
      end
      when name = "std::filesystem::exists" | name = "filesystem::exists" then ,
        return .CppValue~new("bool", self~dummyFiles~hasIndex(args[1]~toString))
      when name = "steady_clock::now", self~timed then return .CppValue~new("time_point<steady>", self~steps * 100 + self~clock)      /* a step is 100 ns */
      when left(name, 9) = "duration<" | left(name, 11) = "time_point<" then do
        parse var name type ">" rest; type ||= ">"
        if left(rest, 2) = "::" then return self~timeStatic(type, substr(rest, 3))
        if left(name, 11) = "time_point<" then do; if args~items = 0 then return .CppValue~new(type, 0); return .CppValue~new(type, self~toDuration(args[1], "duration<long,1,1000000000>", 0)~value); end
        if args~items = 0 then return .CppValue~new(type, 0)
        return self~toDuration(args[1], type, 5)
      end
      when wordpos(name, "duration_cast duration_floor duration_ceil duration_round time_point_cast") > 0, self~timed then do
        type = self~boundType(callee["templateArgs"][1])
        if left(args[1]~type, 11) = "time_point<" then do; cut = self~toDuration(args[1], type, wordpos(name, "duration_cast duration_floor duration_ceil duration_round")); return .CppValue~new("time_point<steady>", self~toDuration(cut, "duration<long,1,1000000000>", 0)~value); end
        return self~toDuration(args[1], type, wordpos(name, "duration_cast duration_floor duration_ceil duration_round"))
      end
      when wordpos(name, "std::this_thread::sleep_for this_thread::sleep_for") > 0, self~isTime(args[1]) then do; self~clock += max(0, self~toDuration(args[1], "duration<long,1,1000000000>", 3)~value); return .CppValue~new("void", 0); end
      when wordpos(name, "std::from_chars from_chars") > 0, args~items >= 3 then return self~fromChars(args)
      when wordpos(name, "std::to_chars to_chars") > 0, args~items >= 3 then return self~toChars(args)
      when wordpos(name, "std::strtok strtok") > 0, args~items = 2 then return self~cutText(args)
      when wordpos(name, "std::errc errc") > 0 & args~items = 0 then return .CppValue~new("errc", 0)
      when name = "std::reduce" | name = "std::transform_reduce" then do
        items = self~rangeItems(self~asIterator(args[1]), self~asIterator(args[2])); rest = args~section(3); other = .nil
        if name = "std::reduce" then do
          if rest~items = 0, items~items = 0 then do
            elem = self~typeOf(.CppDir~of("node", "unary", "op", "*", "operand", node["args"][1]), scope, thisObject); if elem = "" then raise syntax 93.900 additional ("std::reduce of nothing - not supported yet")
            return self~valueInitAny(elem)
          end
          if rest~items = 0 then total = self~defaultValue(self~typeNameOf(items[1])); else total = self~place(self~named(rest[1]), "auto")
          join = .nil; if rest~items > 1 then join = rest[2]; unary = .nil; pair = .nil
        end
        else do
          join = .nil; unary = .nil; pair = .nil
          if self~asIterator(rest[1])~type = ".iterator", rest~items = 2 | rest~items = 4 then do
            from = self~asIterator(rest[1]); other = from~value; total = self~place(self~named(rest[2]), "auto"); if rest~items = 4 then do; join = rest[3]; pair = rest[4]; end
          end
          else do; total = self~place(self~named(rest[1]), "auto"); join = rest[2]; unary = rest[3]; end
        end
        do ii = 1 to items~items                                              /* any order may be taken; this one is */
          one = items[ii]
          if unary \= .nil then one = self~callable(unary, .array~of(one), thisObject)
          if other \= .nil then do
            second = other["holder"][other["key"] + ii - 1]
            if pair \= .nil then one = self~callable(pair, .array~of(one, second), thisObject); else one = self~combine("*", one, second, scope, thisObject)
          end
          if join \= .nil then total = self~convert(self~callable(join, .array~of(total, one), thisObject), self~typeNameOf(total)); else total = self~convert(self~combine("+", total, one, scope, thisObject), self~typeNameOf(total))
        end
        return total
      end
      when name = "accumulate" | name = "std::accumulate" then do
        total = self~place(args[3], "auto")                          /* the sum has the type of its start */
        do elem over self~rangeItems(args[1], args[2])
          if args~items > 3 then total = self~convert(self~callable(args[4], .array~of(total, elem), thisObject), args[3]~type)
          else total = self~convert(self~evalBinary(.CppDir~of("node", "binary", "op", "+", "left", self~asLiteral(total), "right", self~asLiteral(elem)), scope, thisObject), args[3]~type)
        end
        return total
      end
      when name = "count" | name = "std::count" then do
        found = 0
        do elem over self~rangeItems(args[1], args[2])
          if self~same(elem, args[3]) then found += 1
        end
        return .CppValue~new("long", found)
      end
      when name = "any_cast" | name = "std::any_cast" then do
        wanted = strip(self~boundType(callee["templateArgs"][1]), "T", "&"); cell = args[1]; pointed = right(cell~type, 1) = "*"
        if pointed then do; if cell~value = .nil then return .CppValue~new(wanted"*", .nil); cell = cell~value["holder"][cell~value["key"]]; end
        if cell~type \= "any" then raise syntax 93.900 additional ("std::any_cast of a" cell~type "- does not compile")
        inside = cell~value; fits = 0; if inside~isA(.CppValue) then fits = self~isOfType(inside, wanted)
        if pointed then do; if \fits then return .CppValue~new(wanted"*", .nil); return .CppValue~new(wanted"*", .CppDir~of("holder", .array~of(inside), "key", 1)); end
        if \fits then self~throwStd("bad_any_cast")
        return inside
      end
      when wordpos(substr(name, lastpos(":", name) + 1), "dynamic_pointer_cast static_pointer_cast") > 0 then do
        targetType = self~boundType(callee["templateArgs"][1]); given = args[1]
        if left(given~type, 11) \= "shared_ptr<" then raise syntax 93.900 additional (name "of a" given~type "- does not compile")
        if given~value = .nil then return .CppValue~new("shared_ptr<" || targetType || ">", .nil)
        target = given~value["holder"][given~value["key"]]
        if \self~classIsA(target~value~className, targetType) then do
          if pos("static", name) > 0 then raise syntax 93.900 additional ("cast of a" target~value~className "to" targetType || ", which it is not - UB refused")
          return .CppValue~new("shared_ptr<" || targetType || ">", .nil)
        end
        shared = self~place(self~named(given), given~type)
        shared~type = "shared_ptr<" || targetType || ">"
        return self~fresh(shared)
      end
      when name = "dynamic_cast" then do
        targetType = callee["templateArgs"][1]
        if right(targetType, 1) = "&" then do
          bare = self~boundType(strip(targetType, "T", "&"))
          if \args[1]~value~isA(.CppObject) then raise syntax 93.900 additional ("dynamic_cast of a" args[1]~type "to" bare || "& - does not compile")
          if \self~classIsA(args[1]~value~className, bare) then self~throwStd("bad_cast")
          return args[1]
        end
        if right(targetType, 1) = "*" then targetType = left(targetType, length(targetType) - 1)
        pointer = args[1]
        if pointer~value = .nil then return .CppValue~new(targetType || "*", .nil)
        target = pointer~value["holder"][pointer~value["key"]]
        targetType = self~boundType(targetType)
        do current over self~lineage(target~value~className)
          if current = targetType then return .CppValue~new(targetType || "*", pointer~value)
        end
        return .CppValue~new(targetType || "*", .nil)
      end
      when name = "static_cast" | name = "reinterpret_cast" | name = "const_cast" then do
        targetType = callee["templateArgs"][1]
        if right(targetType, 2) = "&&" then return self~movedView(args[1])
        if right(targetType, 1) = "&", args[1]~value~isA(.CppObject) then do
          bare = strip(targetType, "T", "&")
          if self~classes~hasIndex(self~boundType(bare)), \self~classIsA(args[1]~value~className, self~boundType(bare)) then ,
            raise syntax 93.900 additional ("cast of a" args[1]~value~className "to" bare || ", which it is not - UB refused")
          return args[1]
        end
        whole = self~boundType(targetType)
        if self~enumTypes~hasIndex(whole), self~isNumber(args[1]) then do      /* the enum is the type from here on */
          under = self~enumTypes[whole]; if under = "" then under = "int"
          made = self~convert(args[1], under); return .CppValue~new(whole, made~value)
        end
        return self~convert(args[1], targetType)
      end
      when name = "bit_cast" | name = "std::bit_cast" then do
        whole = self~boundType(callee["templateArgs"][1]); parse value self~sizeOf(whole) with size .
        bytes = self~bytesOf(self~leavesAt(.CppDir~of("holder", .array~of(args[1]), "key", 1), size, "bit_cast"), size)
        return self~fromBytes(bytes, whole)
      end
      when wordpos(changestr("std::", name, ""), "true_type false_type") > 0, args~items = 0 then return .CppValue~new(changestr("std::", name, ""), changestr("std::", name, "") = "true_type")
      when name = "std::hash" & args~items = 0 & callee~hasIndex("templateArgs") then return .CppValue~new("stdhash", callee["templateArgs"][1])
      when name = "__stdhash" then return .CppValue~new("size_t", self~hashOf(self~boundType(callee["templateArgs"][1]), args[1]))
      when name = "assert" then do
        if \args[1]~truthy then raise syntax 93.900 additional ("assertion failed")
        return .CppValue~new("void", 0)
      end
      when name = "make_unique" | name = "std::make_unique" | name = "make_shared" | name = "std::make_shared" then do
        if callee~hasIndex("templateArgs") then do
          targetType = callee["templateArgs"][1]
          ptrKind = "unique_ptr<"
          if pos("shared", name) > 0 then ptrKind = "shared_ptr<"
          if right(targetType, 2) = "[]" then do                                 /* n of them, each T() */
            elem = left(targetType, length(targetType) - 2); cells = .array~new
            do args[1]~value
              if self~classes~hasIndex(elem) then cells~append(self~valueInit(elem)); else do; cell = self~defaultValue(elem); cell~initialized = 1; cells~append(cell); end
            end
            return self~fresh(self~owned(.CppValue~new(ptrKind || targetType || ">", .CppDir~of("holder", cells, "key", 1, "refcount", .array~of(1)))))
          end
          if self~classes~hasIndex(targetType) then do
            if args~items = 0 then object = self~valueInit(targetType); else object = self~construct(targetType, args)
            return self~fresh(self~owned(.CppValue~new(ptrKind || targetType || ">", .CppDir~of("holder", .array~of(object), "key", 1, "refcount", .array~of(1)))))
          end
          if args~items > 1 then cell = self~builtWith(targetType, args); else cell = self~defaultValue(targetType)
          if args~items = 1 then if pos("<", targetType) > 0 then cell = self~builtWith(targetType, args); else cell = self~convert(args[1], targetType)
          return self~fresh(.CppValue~new(ptrKind || targetType || ">", .CppDir~of("holder", .array~of(cell), "key", 1, "refcount", .array~of(1))))
        end
        raise syntax 93.900 additional ("make_unique needs template argument")
      end
      otherwise nop
    end
    if thisObject \= .nil then do
      dispatchClass = thisObject~className
      if self~currentDtorClass \= .nil, self~classes~hasIndex(self~currentDtorClass) then dispatchClass = self~currentDtorClass
      self~objectConst = self~thisConst
      m = self~findMethod(dispatchClass, name, args~items, args)
      if m \= .nil then return self~invoke(m, args, thisObject)
      if self~outerOf~items > 0, pos("::", name) = 0 then do outer over self~aroundClass(dispatchClass)
        m = self~findMethod(outer, name, args~items, args); if m = .nil then iterate
        if m["static"] \= 1 then iterate
        holder = .CppObject~new(outer); holder~typeBindings = thisObject~typeBindings
        return self~invoke(m, args, holder)
      end
      if wordpos(name, "shared_from_this weak_from_this") > 0 then do; made = self~fromThis(thisObject, name = "weak_from_this"); if made \= .nil then return made; end
    end
    if thisObject = .nil, self~friendNow \= .nil then if self~classes~hasIndex(self~friendNow) then do     /* a friend written in its class sees the static members */
      m = self~findMethod(self~friendNow, name, args~items, args)
      if m \= .nil then if m["static"] = 1 then do
        holder = .CppObject~new(self~friendNow); if self~callDepth > 0 then holder~typeBindings = self~bindingStack[self~callDepth]
        return self~invoke(m, args, holder)
      end
    end
    return self~callFunction(name, args, thisObject)
  end
  called = self~eval(callee, scope, thisObject)                     /* (*self)(n), (p * q)(2), table[i](x) */
  if called~type = "stdhash" then return .CppValue~new("size_t", self~hashOf(called~value, args[1]))
  if self~isCallable(called) then return self~callable(called, args, thisObject)
  raise syntax 93.900 additional ("cannot call" callee["node"])

/* ---- v32.0, Claude (Fable 5.2) ---- */
/* inside a call of a function template, T is the type it was called with */
::method boundType                         /* the type as it is here; an iterator is .iterator, whatever it points to */
  numeric digits 40
  use strict arg type
  type = self~fullType(type)
  if left(type, 10) = ".iterator<" then return ".iterator" || copies("&", length(type) - length(strip(type, "T", "&")))
  return type
::method fullType                          /* and here .iterator<int> says what it points to */
  numeric digits 40
  use strict arg type
  depth = self~callDepth; bindings = .nil
  if depth > 0 then bindings = self~bindingStack[depth]
  if bindings = .nil then do
    if pos("<", type) = 0 & pos("::", type) = 0 & pos("decltype#", type) = 0 then return type
    return self~settled(type)
  end
  if bindings~hasIndex(type) then return bindings[type]
  if right(type, 1) = "&" then do
    bare = strip(type, "T", "&")
    if bindings~hasIndex(bare) then return bindings[bare] || "&"
  end
  if pos("<", type) = 0, right(type, 1) \= "*", right(type, 1) \= "]", pos("::", type) = 0, pos("decltype#", type) = 0 then return type
  return self~settled(self~substitute(type, bindings))
::method settled                           /* Q<1+2,N> is Q<3,4>; vector<int>::value_type is int */
  numeric digits 40
  use strict arg type
  if pos("decltype#", type) > 0 then do
    here = self~activeScopes; if here~items = 0 then raise syntax 93.900 additional ("decltype here - not supported yet")
    if here[here~items]["depth"] \= self~frameScopes~items then raise syntax 93.900 additional ("decltype here - not supported yet")
    type = self~withTypes(type, here[here~items]["scope"], .nil)
  end
  if pos("iter", type) > 0 then type = self~traitTypes(type)
  if pos("_t<", type) > 0 then type = self~stripped(type)
  if self~parser~memberTypes~items > 0, pos("::", type) > 0 then type = self~memberTypes(type)
  do member over .array~of("::value_type", "::key_type", "::mapped_type")
    do while pos(member, type) > 0
      at = pos(member, type); from = at - 1; depth = 0
      do from = at - 1 to 1 by -1
        ch = substr(type, from, 1)
        if ch = ">" then depth += 1
        if ch = "<" then do; if depth = 0 then leave; depth -= 1; end
        if ch = ",", depth = 0 then leave
      end
      holder = substr(type, from + 1, at - from - 1)
      if pos("<", holder) = 0, holder \= "string" then raise syntax 93.900 additional (holder || member "- not supported yet")
      if left(holder, 16) = "iterator_traits<" then raise syntax 93.900 additional (holder || member "is not known here - not supported yet")
      if holder = "string" then parts = .array~of("char", "char"); else parts = self~typeParts(holder)
      which = 1; if member = "::mapped_type" then which = 2
      if member = "::value_type", pos("map<", holder) > 0 then inside = "pair<" || parts[1] || "," || parts[2] || ">"; else inside = parts[which]
      type = left(type, from) || inside || substr(type, at + length(member))
    end
  end
  if pos("<", type) = 0 then return type
  type = self~withConstants(type, self~globals, .nil)
  if verify(type, "+-/%*", "M") = 0 then return self~wholeName(type)
  out = ""; piece = ""
  do ci = 1 to length(type)
    ch = substr(type, ci, 1)
    if pos(ch, "<,>") > 0 then do; out ||= self~worked(piece) || ch; piece = ""; end
    else piece ||= ch
  end
  return self~wholeName(out || piece)
::method worked                            /* a sum in a template argument */
  numeric digits 40
  use strict arg piece
  if pos("(", piece) > 0 then do; plain = piece; do while pos("*)", plain) + pos("**", plain) + pos("*&", plain) > 0; plain = changestr("*)", changestr("**", changestr("*&", plain, "&"), "*"), ")"); end; if verify(plain, "+-/%*", "M") = 0 then return piece; end                   /* int(N*) */
  if verify(strip(piece, "T", "*&"), "+-/%*", "M") < 2, \(left(piece, 1) = "-" & \datatype(piece, "W")) then return piece
  if datatype(piece, "W") then return piece
  if right(piece, 1) = "(" | left(piece, 1) = ")" then raise syntax 93.900 additional ("the template argument" piece "- not supported yet")
  return self~eval(.CppParser~new(.CppLexer~tokenize(piece || ";"))~parseExpression, self~globals, .nil)~value
::method substitute                        /* the parameters in a type, each by what it stands for */
  numeric digits 40
  use strict arg type, bindings
  bound = ""; at = 1
  do while at <= length(type)
    stop = verify(type, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789:", "N", at); if stop = 0 then stop = length(type) + 1
    if stop = at then do; bound ||= substr(type, at, 1); at += 1; iterate; end
    word = substr(type, at, stop - at)
    if substr(type, stop, 3) = "...", bindings~hasIndex("types" word) then do                                /* tuple<T...> */
      list = ""; do one over bindings["types" word]; list ||= "," || one~value; end; bound ||= substr(list, 2); at = stop + 3; iterate
    end
    if bindings~hasIndex(word), substr(type, stop, 1) \= "<" then word = bindings[word]
    else if bindings~hasIndex(word) then do; if self~isSpecial(bindings[word]) then word = bindings[word]; end              /* P<int> where P is a template */
    else if pos("::", word) > 1 then do; parse var word head "::" rest; if bindings~hasIndex(head) then word = bindings[head] || "::" || rest; end
    if datatype(word, "W") then if word < 0, bound \== "" then if pos(right(bound, 1), "+-/%*") > 0 then word = "("word")"                    /* 0-D with D = -1 */
    bound ||= word; at = stop
  end
  return bound
::method isPlainType
  numeric digits 40
  use strict arg type
  if self~classes~hasIndex(type) | self~classes~hasIndex(left(type, max(1, pos("<", type) - 1))) then return 1
  if left(type, 10) = ".iterator<" then return 1
  bare = strip(type, "T", "*")
  if pos("<", bare) > 0 then return wordpos(left(bare, pos("<", bare) - 1), "vector deque list array map set unordered_map unordered_set optional unique_ptr shared_ptr pair stack queue priority_queue tuple variant multimap multiset weak_ptr bitset") > 0
  return wordpos(bare, "bool char short int unsigned long size_t float double float80 string string_view") > 0 | self~classes~hasIndex(bare) | bare = "unsigned long" | bare = "long long" | bare = "unsigned char" | bare = "signed char" | bare = "unsigned short"
::method deduce                            /* vector<T> given vector<int>: T is int */
  numeric digits 40
  use strict arg pattern, given, params, bindings
  pattern = strip(strip(pattern, "T", "&"))~changeStr("std::", ""); given = strip(strip(given, "T", "&"))~changeStr("std::", "")
  if params~hasItem(pattern) then do
    if \bindings~hasIndex(pattern), datatype(given, "W") | self~isPlainType(given) then bindings[pattern] = given
    return
  end
  if right(pattern, 1) = "*", right(given, 1) = "*" then do; self~deduce(left(pattern, length(pattern) - 1), left(given, length(given) - 1), params, bindings); return; end
  if right(pattern, 1) = "*", right(given, 2) = "[]" then do; self~deduce(left(pattern, length(pattern) - 1), left(given, length(given) - 2), params, bindings); return; end
  if right(pattern, 1) = ")", right(given, 1) = ")" then do                      /* R(A,B) of a std::function */
    p = self~callParts(pattern); g = self~callParts(given); if p~items \= g~items then return
    do pi = 1 to p~items; self~deduce(p[pi], g[pi], params, bindings); end
    return
  end
  if pos("<", pattern) = 0 then return
  if pos("<", given) > 0 then if self~classes~hasIndex(given) then if left(self~classes[given]["name"], pos("<", given)) = left(given, pos("<", given)) then given = self~classes[given]["name"]     /* with its defaults */
  if left(pattern, pos("<", pattern)) \= left(given, pos("<", given"<")) then do                 /* a base of it: E for Expr<E> */
    given = self~baseLike(left(pattern, pos("<", pattern) - 1), given); if given = "" then return
  end
  wanted = self~typeParts(pattern); have = self~typeParts(given)
  do pi = 1 to min(wanted~items, have~items); self~deduce(wanted[pi], have[pi], params, bindings); end
::method templateArgsOf
  numeric digits 40
  use strict arg texts, scope, thisObject
  made = .array~new
  do text over texts
    if right(text, 3) \== "..." then do; made~append(self~templateArg(text, scope, thisObject)); iterate; end
    text = left(text, length(text) - 3); names = .directory~new; self~packWords(text, scope, names)                  /* T..., I... and Box<T>... */
    if names~items = 0 then raise syntax 93.900 additional (text"... without a pack here - not supported yet")
    do packName over names; count = names[packName]~value~items; end
    do pi = 1 to count
      inner = .CppScope~new(scope); own = .directory~new; if self~callDepth > 0 then do; was = self~bindingStack[self~callDepth]; if was \= .nil then do key over was; own[key] = was[key]; end; end
      do packName over names; cell = names[packName]~value[pi]; if cell~type = "typename" then own[packName] = cell~value; else do; inner~vars[packName] = cell; inner~refs[packName] = 1; end; end
      if self~callDepth = 0 then raise syntax 93.900 additional (text"... here - not supported yet")
      self~bindingStack[self~callDepth] = own; one = self~templateArg(text, inner, thisObject); self~bindingStack[self~callDepth] = was; made~append(one)
    end
  end
  return made
::method templateArg                       /* 3, N, N-1, T or vector<T>, as they are here */
  numeric digits 40
  use strict arg text, scope, thisObject
  if datatype(text, "N") then return text
  if text = "true" then return 1
  if text = "false" then return 0
  text = self~withTypes(text, scope, thisObject)
  bound = self~fullType(text); if bound \== text then return bound
  if self~classes~hasIndex(text) | pos("<", text) > 0 | pos("::", text) > 0 | right(text, 1) = "*" then return text
  if verify(text, "+-*/%(", "M") > 0 then do
    cell = self~eval(.CppParser~new(.CppLexer~tokenize(text || ";"))~parseExpression, scope, thisObject)
    return cell~value
  end
  cell = self~cellOf(text, scope, thisObject)
  if cell \= .nil, datatype(cell~value, "W") then return cell~value
  return text
/* Stack<int>: inside its member functions T is int */
::method classBindings
  expose classes
  numeric digits 40
  use strict arg typeText
  cut = pos("<", typeText)
  if cut < 2 then return .nil
  decl = classes[left(typeText, cut - 1)]
  if decl = .nil then return .nil
  if \decl~hasIndex("templateParams") then return .nil
  inner = substr(typeText, cut + 1, length(typeText) - cut - 1)
  bindings = .directory~new
  depth = 0
  piece = ""
  at = 1
  do ci = 1 to length(inner) + 1
    ch = substr(inner, ci, 1)
    if ch = "<" then depth += 1
    if ch = ">" then depth -= 1
    if ci > length(inner) | (ch = "," & depth = 0) then do
      piece = strip(piece)
      if at <= decl["templateParams"]~items, piece \= "" then bindings[decl["templateParams"][at]] = piece
      at += 1
      piece = ""
    end
    else piece ||= ch
  end
  if decl~hasIndex("templateDefaults") then do key over decl["templateDefaults"]; if \bindings~hasIndex(key) then bindings[key] = self~substitute(decl["templateDefaults"][key], bindings); end
  if bindings~items = 0 then return .nil
  if \bindings~hasIndex(left(typeText, cut - 1)) then bindings[left(typeText, cut - 1)] = typeText       /* Mat inside Mat<2,3> */
  return bindings
/* a member written with braces: P p{2,6}; int x{5}; int y{}; */
::method bracedMember
  expose classes
  numeric digits 40
  use strict arg m, scope, object
  values = .array~new
  do itemNode over m["init"]["items"]
    values~append(self~eval(itemNode, scope, object))
  end
  if classes~hasIndex(m["type"]) then do
    if self~hasConstructor(m["type"]) then return self~braced(m["type"], values)
    made = self~construct(m["type"], .array~new)
    at = 1
    do cm over classes[m["type"]]["members"]
      if cm["node"] \= "field" then iterate
      if cm["static"] = 1 then iterate
      if at <= values~items then made~value~fields[cm["name"]] = self~convert(values[at]~copy, cm["type"])
      made~value~fields[cm["name"]]~initialized = 1
      at += 1
    end
    return made
  end
  type = self~boundType(m["type"]); if left(type, 5) = "std::" then type = substr(type, 6)
  if left(type, 9) = "duration<" then return self~toDuration(.CppValue~new("initlist", values), type, 5)
  if values~items > 0, pos("<", type) > 0, wordpos(left(type, pos("<", type) - 1), "vector deque list array map unordered_map set unordered_set pair tuple") > 0 then made = self~elementFrom(.CppValue~new("initlist", values), type)
  else if values~items = 0 then made = self~defaultValue(m["type"])
  else if values~items = 1 then made = self~convert(values[1]~copy, m["type"])
  else made = self~convert(self~eval(m["init"], scope, object), m["type"])
  made~initialized = 1
  return made

/* ---- v33.0, Claude (Opus 5.6): one rule for how a value becomes an object ----
   A value has a category: 0 it has a name, 1 it is fresh, 2 std::move(x).
   place   an object of its own from a value: a fresh one is taken as it is
           (C++17 elision), a moved one is moved from, a named one is copied.
   store   the same through a reference parameter, as push_back does: a fresh
           object is moved from, and still ends with its full expression.
   fresh   puts an object on the list of temporaries.
   endTemporaries ends those that nobody took, the last one first.          */
::method isUserFunction                    /* a function or method of the program with this name, that takes so many arguments */
  numeric digits 40
  use strict arg name, count, thisObject
  if pos("::", name) > 0 then return 0
  if self~functions~hasIndex(name || "/" || count) then return 1
  if thisObject~isA(.CppObject) then do
    if self~findMethod(thisObject~className, name, count) \= .nil then return 1
  end
  do key over self~functions
    parse var key fnName "/" fnCount
    if fnName \= name then iterate
    if \datatype(fnCount, "W") then iterate
    if fnCount < count then iterate
    if self~functions[key][1]["params"][count + 1]["default"] \= .nil then return 1
  end
  return 0
::method isSmart
  numeric digits 40
  use strict arg type
  return (left(type, 11) = "shared_ptr<" | left(type, 11) = "unique_ptr<") & right(type, 1) = ">"
::method isBox                             /* holds one other value */
  numeric digits 40
  use strict arg type
  return (left(type, 9) = "optional<" | left(type, 9) = "expected<" | left(type, 8) = "variant<") & right(type, 1) = ">" | type = "any"
::method unboxed                           /* *o, for an optional */
  numeric digits 40
  use strict arg cell
  if cell~value = .nil then raise syntax 93.900 additional ("empty optional read with * or -> - UB refused")
  return cell~value
::method classIsA
  numeric digits 40
  use strict arg className, ancestor
  if className = ancestor then return 1
  do current over self~lineage(className)
    if current = ancestor then return 1
    if \self~classes~hasIndex(current) then if left(current, pos("<", current"<") - 1) = left(ancestor, pos("<", ancestor"<") - 1) then return 1
  end
  return 0
::method categoryOf
  numeric digits 40
  use strict arg args, at
  return args[at]~category
::method isRvalue                          /* a value without a name; objects say so themselves */
  numeric digits 40
  use strict arg node, value
  if value~value~isA(.CppObject) | self~isSmart(value~type) then return 0
  kind = node["node"]
  if kind = "literal" then return 1
  if kind = "unary" then return pos(node["op"], "-!~+") > 0
  if kind = "binary" then return wordpos(value~type, "int unsigned long short char bool float double float80 string size_t") > 0 & wordpos(node["op"], "<< >>") = 0
  if kind = "call", node["callee"]["node"] = "name" then do
    key = node["callee"]["name"] || "/" || node["args"]~items
    if self~functions~hasIndex(key) then return right(self~functions[key][1]["type"], 1) \= "&"
    return wordpos(node["callee"]["name"], "std::string string std::to_string to_string") > 0
  end
  return 0
::method named                             /* the same value, used more than once: never taken */
  numeric digits 40
  use strict arg value
  value~category = 0
  return value
::method bound                             /* what a reference is bound to */
  numeric digits 40
  use strict arg value
  if value~category = 2, value~source \= .nil then return value~source
  return value
::method movedView                         /* std::move(x): x, that may be moved from */
  numeric digits 40
  use strict arg cell
  if cell~category = 2 then return cell
  if cell~isConst = 1 then return cell
  view = .CppValue~new(cell~type, cell~value)
  view~initialized = cell~initialized
  view~tainted = cell~tainted
  view~capacity = cell~capacity
  view~keyCells = cell~keyCells; view~rule = cell~rule
  view~category = 2
  view~source = cell
  return view
::method fresh
  numeric digits 40
  use strict arg cell
  cell~category = 1
  if cell~temporary = 1 then return cell
  cell~temporary = 1
  self~temps~append(cell)
  return cell
::method endTemporaries
  numeric digits 40
  use strict arg mark
  temps = self~temps
  do while temps~items > mark
    cell = temps[temps~items]
    temps~delete(temps~items)
    if cell~temporary = 0 then iterate
    cell~temporary = 0
    self~endValue(cell)
    cell~expired = 1
    if cell~value~isA(.CppObject) then self~expireFields(cell~value)
  end
::method place
  expose classes
  numeric digits 40
  use strict arg value, type
  type = self~boundType(type); if left(type, 5) = "std::" then type = substr(type, 6)
  if value~type = "designated", type \= "auto" then return self~elementFrom(value, type)
  if type = "string", value~isLiteral = 1 then return .CppValue~new("string", value~value)
  if left(type, 6) = "tuple<", type \= value~type then return self~tupleFrom(value, type)
  if value~category \= 1, left(value~type, 5) = "pair<" | left(value~type, 6) = "tuple<", pos("&", value~type) > 0, type = "auto" | type = value~type then do         /* its references go on to the same things */
    parts = self~typeParts(value~type)
    if left(value~type, 5) = "pair<" then do
      made = .CppObject~new("pair"); made~fields["first"] = self~refPart(value~value~fields["first"], parts[1]); made~fields["second"] = self~refPart(value~value~fields["second"], parts[2])
    end
    else do; made = .array~new; do pi = 1 to parts~items; made~append(self~refPart(value~value[pi], parts[pi])); end; end
    return .CppValue~new(value~type, made)
  end
  if value~value~isA(.CppObject) then if pos("<", value~value~className) > 0 then if left(value~value~className, pos("<", value~value~className) - 1) = type then type = value~value~className
  given = value~type
  if value~value~isA(.CppObject), given \= "pair" | classes~hasIndex("pair") then do
    own = value~value~className
    self~alive(value~value)
    if type = "auto" then type = own
    if type \= own, pos("<", type) > 0, pos("<", own) = 0, value~value~typeBindings \= .nil then if left(type, pos("<", type) - 1) = own then type = own      /* List inside List<int> */
    if value~category = 1, own = type | value~type = type then do
      value~category = 0; value~temporary = 0
      return value
    end
    if classes~hasIndex(type) | classes~hasIndex(left(type, pos("<", type"<") - 1)) then do
      if self~classIsA(own, type) then do
        made = self~construct(own~word(1), .array~of(value))
        if own \= type, classes~hasIndex(type) then made = self~construct(type, .array~of(value))
        if made~value~typeBindings = .nil then made~value~typeBindings = value~value~typeBindings
        if pos("<", value~type) > 0 then made~type = value~type
        return made
      end
      made = self~convert(value, type); if made~category = 1 then do; made~category = 0; made~temporary = 0; end
      return made
    end
    if self~isBox(type) then return self~convert(value, type)
    return self~convert(value~copy, type)
  end
  if self~isBox(given), type = "auto" | self~isBox(type) then do
    if value~category = 1 then do; value~category = 0; value~temporary = 0; return value; end
    if type = "auto" then type = given
    if \value~value~isA(.CppValue) then return .CppValue~new(type, value~value)
    inner = value~value; if inner~category = 1 then inner~category = 0           /* it is held by the box: not to be taken */
    if value~category = 2 then inner = self~movedView(inner)
    return .CppValue~new(type, self~place(inner, "auto"))
  end
  if self~isBox(type), \self~isBox(given), value~value~isA(.Array) | value~value~isA(.Directory) then return self~convert(value, type)                    /* a vector into a variant or an optional */
  if value~category = 1, type = "auto" | type = given, value~value~isA(.Array) | value~value~isA(.Directory) | value~value~isA(.CppValue) then do
    value~category = 0; value~temporary = 0                    /* a fresh container or closure is taken as it is */
    return value
  end
  if left(given, 9) = "function<", type = "auto" | left(type, 9) = "function<" then do
    if type = "auto" then type = given
    if \value~value~isA(.CppValue) then return .CppValue~new(type, value~value)
    return .CppValue~new(type, self~place(value~value, "auto"))
  end
  if left(type, 9) = "function<", wordpos(given, "lambda functionptr bound memberptr comparator overloads") > 0 then return .CppValue~new(type, self~place(value, "auto"))
  if given = "lambda", type = "auto" then do                    /* a closure has its own copy of what it captured by value */
    if \value~value~hasIndex("byValue") then return value~copy
    copyOf = .CppDir~of
    do key over value~value; copyOf[key] = value~value[key]; end
    copyOf["captures"] = .directory~new; copyOf["ownCaptures"] = .array~new
    do capName over value~value["captures"]
      held = value~value["captures"][capName]
      if value~value["byValue"]~hasItem(capName), held~isA(.CppValue) then do
        if value~category = 2 then held = self~movedView(held)
        held = self~place(held, "auto")
        if self~owns(held) then copyOf["ownCaptures"]~append(held)
      end
      copyOf["captures"][capName] = held
    end
    return .CppValue~new("lambda", copyOf)
  end
  if self~isSmart(given), self~isSmart(type) | type = "auto" then do
    if type = "auto" then type = given
    made = .CppValue~new(type, value~value)
    select
      when value~category = 1 then do; value~temporary = 0; value~value = .nil; end
      when value~category = 2 then do; value~source~value = .nil; value~value = .nil; end
      when left(given, 11) = "unique_ptr<" then do
        if value~value \= .nil then raise syntax 93.900 additional ("copy of a unique_ptr - this does not compile, use std::move")
      end
      otherwise if made~value~isA(.Directory), made~value~hasIndex("refcount") then made~value["refcount"][1] += 1
    end
    return made
  end
  if value~category = 2, value~source \= .nil, self~isOrdered(value), type = "auto" | type = given then do                  /* a moved map or set leaves an empty one */
    made = .CppValue~new(given, value~value); made~keyCells = value~keyCells; made~inOrder = value~inOrder; made~rule = value~rule
    empty = self~defaultValue(given); value~source~value = empty~value; value~source~keyCells = .nil; value~source~inOrder = .nil
    return made
  end
  if value~category = 2, value~source \= .nil, value~value~isA(.Array) | given = "string" then do
    if value~value~isA(.Array), pos("[", given) = 0, left(given, 5) \= "pair<", left(given, 6) \= "tuple<", left(given, 6) \= "array<" then do
      made = .CppValue~new(given, value~value)
      made~capacity = value~capacity
      value~source~value = .array~new; value~source~capacity = 0
      if type \= "auto" then made~type = type
      return made
    end
    if given = "string", wordpos(type, "string auto") > 0 then do
      made = .CppValue~new("string", value~value)
      value~source~value = ""
      return made
    end
  end
  if value~value~isA(.Array), value~value~items > 0, pos("[", type) = 0, right(type, 1) \= "*", value~category \= 1 then do
    first = value~value[1]
    if first~isA(.CppValue), first~value~isA(.CppObject) | self~isSmart(first~type), first~type \= "pair" then do
      items = .array~new
      do item over value~value; items~append(self~place(item, "auto")); end
      if type = "auto" then type = given
      return .CppValue~new(type, items)
    end
  end
  if type = "auto" | type = given then return self~deepCopy(value)
  made = self~convert(value, type)                    /* a pointer points at the array itself, not at a copy of it */
  if made == value then return value~copy
  if made~value~isA(.Array), made~value == value~value, left(type, 5) \= "span<" then return made~copy
  return made
::method store
  numeric digits 40
  use strict arg value, type, whole = 0
  if value~category = 1, \whole then do
    if value~value~isA(.CppObject), value~type \= "pair" then do
      view = self~movedView(self~named(value))
      return self~place(view, type)
    end
  end
  if whole, value~value~isA(.CppObject), value~type \= "pair", value~category = 1 then do
    made = self~construct(value~value~className, .array~of(self~named(value)))   /* the list is const: its items are copied out */
    return made
  end
  return self~place(value, type)
::method returned                          /* what return gives: a local variable is built in place or moved */
  numeric digits 40
  use strict arg value, node, scope
  want = strip(strip(self~returnType, "T", "&"))
  if node["node"] = "initlist", wordpos(want, "auto void") = 0, want \= "", right(self~returnType, 1) \= "&" then do             /* return {o}; is made before o ends */
    made = self~elementFrom(value, want); made~category = 1; made~temporary = 0
    return made
  end
  if \(self~owns(value) | value~value~isA(.CppObject) | self~isBox(value~type) | self~isBox(want) | value~type = "lambda" | left(want, 9) = "function<") then do
    if value~category = 0, \value~value~isA(.Directory), \value~value~isA(.Array), value~value \= .nil then do
      taken = .CppValue~new(value~type, value~value); taken~tainted = value~tainted; taken~initialized = value~initialized
      return taken
    end
    return value
  end
  if value~type = "pair" | value~type = "initlist" then return value
  if self~isBox(want), \self~isBox(value~type) then do
    if value~category = 0, node["node"] = "name", self~isLocalName(node["name"], scope, value) then value = self~movedView(value)
    made = self~convert(value, want)
    made~category = 1
    return made
  end
  if value~category = 1 then do
    if value~value~isA(.CppObject), \self~sameWant(want, value) then return value
    value~temporary = 0
    return value
  end
  if value~category = 0, node["node"] = "name" then do
    if self~isLocalName(node["name"], scope, value) then do
      if node["name"] = self~returnName, self~sameWant(want, value) then do
        value~category = 1
        return value
      end
      value = self~movedView(value)
    end
  end
  if value~value~isA(.CppObject), want \= "auto", self~classes~hasIndex(want) = 0, pos("<", want) > 0 then return value
  made = self~place(value, want)
  made~category = 1
  return made
::method isLocalName
  numeric digits 40
  use strict arg name, scope, value
  s = scope
  do while s \= .nil, s \= self~globals
    if s~vars~hasIndex(name) then return \s~refs~hasIndex(name) & \value~isStatic
    s = s~parent
  end
  return 0
::method builtInPlace                      /* the variable that every return of this function names, or "" */
  numeric digits 40
  use strict arg decl
  if decl~hasIndex("returnsOnly") then return decl["returnsOnly"]
  names = .directory~new
  self~collectReturns(decl["body"], names)
  only = ""
  if names~items = 1 then do nameFound over names; only = nameFound; end
  do p over decl["params"]; if p["name"] = only then only = ""; end
  if only = " " then only = ""
  decl["returnsOnly"] = only
  return only
::method collectReturns private
  numeric digits 40
  use strict arg node, names
  if node~isA(.Array) then do; do item over node; self~collectReturns(item, names); end; return; end
  if \node~isA(.Directory) then return
  if node~hasIndex("node") then do
    if node["node"] = "lambda" | node["node"] = "class" then return
    if node["node"] = "return" then do
      found = " "
      if node["expr"] \= .nil, node["expr"]["node"] = "name" then found = node["expr"]["name"]
      names[found] = 1
      return
    end
  end
  do key over node
    if node[key]~isA(.Array) | node[key]~isA(.Directory) then self~collectReturns(node[key], names)
  end
::method copyConstructor                   /* the user's own copy or move constructor for a value of this category, or .nil */
  numeric digits 40
  use strict arg className, category
  plain = left(className, pos("<", className"<") - 1)
  copies = .nil; moves = .nil; deletedCopy = 0; deletedMove = 0
  do m over self~classes[className]["members"]
    if m["node"] \= "ctor", m["node"] \= "deletedctor" then iterate
    if m["params"]~items = 0 then iterate
    first = m["params"][1]["type"]
    if right(first, 1) \= "&" then iterate
    bare = strip(strip(first, "T", "&"))
    if left(bare, pos("<", bare"<") - 1) \= plain then iterate
    if m["params"]~items > 1, m["params"][2]["default"] = .nil then iterate
    if right(first, 2) = "&&" then do; moves = m; deletedMove = (m["node"] = "deletedctor"); end
    else do; copies = m; deletedCopy = (m["node"] = "deletedctor"); end
  end
  if category > 0, moves \= .nil then do
    if deletedMove then raise syntax 93.900 additional ("move of" className "is deleted - this does not compile")
    if moves["defaulted"] = 1 then return .nil
    return moves
  end
  if copies = .nil, moves \= .nil then raise syntax 93.900 additional ("copy of" className "is deleted: it has a move constructor - this does not compile")
  if copies = .nil then return .nil
  if deletedCopy then raise syntax 93.900 additional ("copy of" className "is deleted - this does not compile")
  if copies["defaulted"] = 1 then return .nil
  return copies
::method movesByMember                     /* has it a move constructor that moves each member? */
  numeric digits 40
  use strict arg className
  if \self~classes~hasIndex(className) then return 1
  plain = left(className, pos("<", className"<") - 1); own = 0
  do m over self~classes[className]["members"]
    if m["node"] = "ctor", m["params"]~items > 0 then do
      first = m["params"][1]["type"]; bare = strip(strip(first, "T", "&"))
      if right(first, 1) = "&", left(bare, pos("<", bare"<") - 1) = plain then do; own = 1; if right(first, 2) = "&&" then return m["defaulted"] = 1; end
    end
  end
  if own then return 0
  do m over self~classes[className]["members"]                 /* a destructor or an assignment of its own: no move is made up */
    if m["node"] = "dtor" then return 0
    if m["node"] = "method", m["name"] = "operator=" then return 0
  end
  return 1
::method memberwise                        /* the copy or move constructor that the compiler makes up */
  numeric digits 40
  use strict arg className, from, object, moving
  decl = self~classes[className]
  if self~virtualNames~hasIndex(" on") then if self~virtualBases(className)~items > 0 then raise syntax 93.900 additional ("a copy of" className || ", which has a virtual base - not supported yet")
  do base over decl["bases"]
    if self~classes~hasIndex(base) then do
      if moving then given = self~movedView(self~bound(from)); else given = self~plainView(from)
      self~initialise(base, .array~of(given), object)
    end
    else if from~value~fields~hasIndex("message") then object~fields["message"] = from~value~fields["message"]~copy
  end
  if decl["kind"] = "union" then do
    shared = .nil
    do name over from~value~fields
      if shared = .nil then shared = from~value~fields[name]~copy
      object~fields[name] = shared
    end
    return
  end
  do m over decl["members"]
    if m["node"] \= "field" then iterate
    if m~hasIndex("static"), m["static"] then iterate
    if from~value~fields~hasIndex(m["name"]) then object~fields[m["name"]] = self~memberCopy(from~value~fields[m["name"]], m["type"], moving)
  end
::method plainView                         /* the same object, as something that has a name */
  numeric digits 40
  use strict arg cell
  if cell~category = 0 then return cell
  view = .CppValue~new(cell~type, cell~value)
  view~initialized = cell~initialized
  return view
::method memberCopy
  numeric digits 40
  use strict arg cell, type, moving
  if right(type, 1) = "&" then return cell
  if right(type, 2) = "[]", cell~value~isA(.Array) then do
    items = .array~new
    elem = left(type, length(type) - 2)
    do item over cell~value; items~append(self~memberCopy(item, elem, moving)); end
    made = .CppValue~new(cell~type, items)
  end
  else if cell~value~isA(.CppObject) | cell~value~isA(.Array) | cell~value~isA(.CppValue) | self~isSmart(cell~type) | cell~type = "string" | self~isOrdered(cell) then do
    given = cell; if given~category = 1 then given~category = 0                 /* a member has a name */
    if moving then given = self~movedView(cell)
    made = self~place(given, "auto")
  end
  else made = cell~copy
  made~initialized = cell~initialized
  return made
::method assignMembers                     /* the assignment that the compiler makes up */
  numeric digits 40
  use strict arg className, from, object, moving
  if from~value == object then return
  decl = self~classes[className]
  if decl = .nil then do
    if className \= "pair" then raise syntax 93.900 additional ("assignment of a" className "- not supported yet")
    do half over .array~of("first", "second")
      given = from~value~fields[half]; if moving then given = self~movedView(given)
      self~put(object~fields[half], given)
    end
    return
  end
  if self~virtualNames~hasIndex(" on") then if self~virtualBases(className)~items > 0 then raise syntax 93.900 additional ("an assignment of" className || ", which has a virtual base - not supported yet")
  do oneBase over decl["bases"]
    if \self~classes~hasIndex(oneBase) then iterate
    baseAssign = self~findMethod(oneBase, "operator=", 1, .array~of(from))
    if baseAssign \= .nil then self~invoke(baseAssign, .array~of(from), object)
    else self~assignMembers(oneBase, from, object, moving & self~movesByMember(oneBase))
  end
  if from~value~fields~hasIndex("message") then object~fields["message"] = from~value~fields["message"]~copy
  if decl["kind"] = "union" then do
    do name over from~value~fields; object~fields[name]~value = from~value~fields[name]~value; object~fields[name]~type = from~value~fields[name]~type; object~fields[name]~initialized = from~value~fields[name]~initialized; end
    return
  end
  do m over decl["members"]
    if m["node"] \= "field" then iterate
    if m~hasIndex("static"), m["static"] then iterate
    if \from~value~fields~hasIndex(m["name"]) then iterate
    self~assignCell(object~fields[m["name"]], from~value~fields[m["name"]], m["type"], moving)
  end
::method assignCell                        /* existing = given, for a member or an element */
  numeric digits 40
  use strict arg existing, given, type, moving
  if existing~value~isA(.CppObject), given~value~isA(.CppObject), self~classes~hasIndex(existing~value~className) then do
    view = given
    if moving then view = self~movedView(given)
    m = self~findMethod(existing~value~className, "operator=", 1, .array~of(view))
    if m \= .nil then self~invoke(m, .array~of(view), existing~value)
    else self~assignMembers(existing~value~className, view, existing~value, moving & self~movesByMember(existing~value~className))
    existing~initialized = 1
    return
  end
  if right(type, 2) = "[]", existing~value~isA(.Array) then do
    do i = 1 to min(existing~value~items, given~value~items); self~assignCell(existing~value[i], given~value[i], left(type, length(type) - 2), moving); end
    return
  end
  view = given; if moving then view = self~movedView(given)
  if self~assignWhole(existing, view) then return
  old = .CppValue~new(existing~type, existing~value)
  if given~type = "nullptr" | (self~isNumber(given) & self~isNumber(self~numberOf(type)) & given~type \= type) then given = self~convert(given, type)
  made = self~memberCopy(given, type, moving)
  existing~value = made~value; existing~initialized = given~initialized; existing~capacity = made~capacity; existing~keyCells = made~keyCells; existing~inOrder = .nil
  self~endValue(old)
::method movesSafely                       /* at growth: may an element be moved, and may it end at once? */
  numeric digits 40
  use strict arg className, asMove
  if \self~classes~hasIndex(className) then return 1
  plain = left(className, pos("<", className"<") - 1)
  copies = .nil; moves = .nil
  do m over self~classes[className]["members"]
    if m["node"] = "ctor", m["params"]~items = 1 then do
      first = m["params"][1]["type"]; bare = strip(strip(first, "T", "&"))
      if right(first, 1) = "&", left(bare, pos("<", bare"<") - 1) = plain then do
        if right(first, 2) = "&&" then moves = m; else copies = m
      end
    end
  end
  if moves \= .nil then do
    if moves["noexcept"] = 1 | moves["defaulted"] = 1 then return 1
    if copies = .nil then do; if asMove then return 1; return 0; end    /* only a move is there: used, but nothing ends early */
    return 0
  end
  if copies \= .nil then do
    if asMove then return 0
    return copies["noexcept"] = 1
  end
  byMember = self~movesByMember(className)
  if asMove, \byMember then return 0
  do m over self~classes[className]["members"]
    if m["node"] \= "field" then iterate
    if self~classes~hasIndex(m["type"]) then do
      if \self~movesSafely(m["type"], 0) then do; if asMove then iterate; return 0; end
    end
    else if \byMember, m["type"] = "string" | left(m["type"], 7) = "vector<" | left(m["type"], 4) = "map<" then return 0
  end
  if asMove then return self~movesSafely(className, 0)
  return 1
::method constTwin                         /* of f() and f() const, the one for this object */
  numeric digits 40
  use strict arg decl, m
  asked = self~objectConst; self~objectConst = 0
  taken = self~objectCategory; self~objectCategory = 0
  if m["ref"] \= .nil, m["ref"] \= "" then do                                /* f() && for a temporary, f() const & for the rest */
    fit = .nil
    do other over decl["members"]
      if other["node"] \= "method" | other["name"] \= m["name"] then iterate
      if other["params"]~items \= m["params"]~items then iterate
      if (other["ref"] = "&&") = (taken > 0) then do; if fit \= .nil then if (other["const"] = 1) = (asked = 1) then fit = other; else nop; else fit = other; end
    end
    if fit = .nil, taken > 0 | self~asking = 1 then return m
    if fit = .nil then raise syntax 93.900 additional (m["name"] "&& on an object that has a name - does not compile")
    return fit
  end
  do other over decl["members"]
    if other["node"] \= "method" then iterate
    if other == m | other["name"] \= m["name"] | other["params"]~items \= m["params"]~items then iterate
    if (other["const"] = 1) = (m["const"] = 1) then iterate
    alike = 1; do pi = 1 to m["params"]~items; if other["params"][pi]["type"] \= m["params"][pi]["type"] then alike = 0; end
    if \alike then iterate
    if asked = .nil then raise syntax 93.900 additional (m["name"] "or" m["name"] "const: whether this object is const is not known here - not supported yet")
    if (m["const"] = 1) = asked then return m
    return other
  end
  return m
::method constOf                           /* 1 where the expression names a const object, 0 where not, .nil where that is not known */
  numeric digits 40
  use strict arg node, scope, thisObject
  select
    when node["node"] = "name" then do
      s = scope
      do while s \= .nil
        if s~vars~hasIndex(node["name"]) then return s~consts~hasIndex(node["name"])
        if s~parent == self~globals | s == self~globals then leave
        s = s~parent
      end
      if thisObject~isA(.CppObject) then if thisObject~fields~hasIndex(node["name"]) then do; if self~isMutable(thisObject~className, node["name"]) then return 0; return self~thisConst; end
      return self~globals~consts~hasIndex(node["name"])
    end
    when node["node"] = "this" then return self~thisConst
    when node["node"] = "member" then do
      if self~parser~mutables~items > 0 then do; inner = strip(self~typeOf(node["object"], scope, thisObject), "T", "*"); if self~classes~hasIndex(inner) then if self~isMutable(inner, node["member"]) then return 0; end
      if node["arrow"] = 1 then return self~pointeeConst(node["object"], scope, thisObject)
      return self~constOf(node["object"], scope, thisObject)
    end
    when node["node"] = "index" then return self~constOf(node["object"], scope, thisObject)
    when node["node"] = "unary" then if node["op"] = "*" then return self~pointeeConst(node["operand"], scope, thisObject); else return 0
    when node["node"] = "call" then do
      callee = node["callee"]
      if callee["node"] = "name" then do
        name = changestr("std::", callee["name"], "")
        if name = "as_const" then return 1
        if wordpos(name, "static_cast const_cast") > 0, callee~hasIndex("templateArgs") then return right(callee["templateArgs"][1], 1) = "&" & callee["constArg"] = 1
        if self~classes~hasIndex(name) then return 0
        key = callee["name"] || "/" || node["args"]~items
        if self~functions~hasIndex(key) then do; decl = self~functions[key][1]; if right(decl["type"], 1) \= "&" then return 0; return decl["givesConst"] = 1; end
        return .nil
      end
      if callee["node"] = "member" then do
        inner = strip(self~typeOf(callee["object"], scope, thisObject), "T", "*"); if \self~classes~hasIndex(inner) then return .nil
        hold = self~objectConst; self~objectConst = 0; self~asking = 1; m = self~findMethod(inner, callee["member"], node["args"]~items); self~asking = 0; self~objectConst = hold
        if m = .nil then return .nil
        if right(m["type"], 1) \= "&" then return 0
        if m["givesConst"] = 1 then return 1
        if m["type"] = "auto&" | m["givesConst"] = .nil then return .nil
        return 0
      end
      return .nil
    end
    when node["node"] = "assign" then return 0
    otherwise return 0
  end
::method pointeeConst
  numeric digits 40
  use strict arg node, scope, thisObject
  if node["node"] = "this" then return self~thisConst
  if node["node"] \= "name" then return .nil
  s = scope
  do while s \= .nil
    if s~vars~hasIndex(node["name"]) then do
      if s~consts~hasIndex("*" || node["name"]) then return 1
      type = s~vars[node["name"]]~type
      if type = ".iterator" then return .nil
      return 0
    end
    s = s~parent
  end
  return .nil
::method bestMethod                        /* the overload that fits best, in the nearest class that has the name */
  expose classes
  numeric digits 40
  use strict arg className, member, args
  arity = args~items
  do current over self~lineage(className)
    decl = classes[current]
    if decl = .nil then iterate
    best = -100000; chosen = .nil
    do m over decl["members"]
      if m["node"] \= "method" then iterate
      if m["name"] \= member then iterate
      plainParams = .array~new; needed = 0
      do p over m["params"]
        if p["type"] = "explicitthis" then iterate
        plainParams~append(p)
        if \p~hasIndex("default") then needed += 1
        else if p["default"] = .nil then needed += 1
      end
      packed = 0; if plainParams~items > 0 then packed = plainParams[plainParams~items]["type"] = "pack"
      if arity < needed - packed | arity > plainParams~items & \packed then iterate
      if packed then score = self~fitOf(m, plainParams~section(1, plainParams~items - 1), args) - 1; else score = self~fitOf(m, plainParams, args)
      if m["requires"]~isA(.Array) then do; if score <= -100000 then iterate; if \m~hasIndex("templateParams") then if \self~constraintsHold(m, args) then iterate; score += 0.1 * m["requires"]~items; end
      if score > best then do; best = score; chosen = m; end
    end
    if chosen \= .nil then return self~constTwin(decl, chosen)
  end
  return .nil

::method alive
  numeric digits 40
  use strict arg object
  if object~ended then raise syntax 93.900 additional ("use of an object of" object~className "after its end (dangling, or use after free) - UB refused")
::method shifted                           /* the iterator, so many places on */
  numeric digits 40
  use strict arg place, count
  self~settle(place)
  moved = .CppDir~of
  do key over place; moved[key] = place[key]; end
  moved["key"] = place["key"] + count
  if moved~hasIndex("owner") then self~anchor(moved)
  return moved
::method anchored                          /* an iterator that stays with its element */
  numeric digits 40
  use strict arg object, holder, key
  place = .CppDir~of("holder", holder, "key", key)
  if wordpos(left(object~type, pos("<", object~type"<") - 1), "list map set unordered_map unordered_set multimap multiset") > 0 then do; place["owner"] = object; self~anchor(place); end
  return .CppValue~new(".iterator", place)
::method anchoredAt
  numeric digits 40
  use strict arg object, cell
  if left(object~type, 3) = "set" | left(object~type, 13) = "unordered_set" then items = self~setInOrder(object); else items = self~mapPairs(object)
  do at = 1 to items~items; if self~elementCell(items[at]) == cell then leave; end
  return self~anchored(object, items, at)
::method elementCell private              /* of a map the value, else the element itself */
  numeric digits 40
  use strict arg cell
  if cell~value~isA(.CppObject), cell~type = "pair", cell~value~fields~hasIndex("second"), cell~home = .nil then return cell~value~fields["second"]
  return cell
::method anchor
  numeric digits 40
  use strict arg place
  if place["key"] > place["holder"]~items then do; place["cell"] = .nil; place["atEnd"] = 1; return; end
  place["atEnd"] = 0
  if place["key"] < 1 then raise syntax 93.900 additional ("an iterator before the first element - UB refused")
  if pos("map<", place["owner"]~type) > 0 then place["cell"] = place["holder"][place["key"]]~value~fields["second"]
  else place["cell"] = place["holder"][place["key"]]
::method settle                            /* where the element of this iterator is now */
  numeric digits 40
  use strict arg place
  if \place~hasIndex("owner") then return place
  owner = place["owner"]; cell = place["cell"]; mapped = pos("map<", owner~type) > 0
  if cell \= .nil, cell~home \= .nil then do; owner = cell~home; place["owner"] = owner; end
  select
    when mapped then items = self~mapPairs(owner)
    when left(owner~type, 5) = "list<" then items = owner~value
    otherwise items = self~setInOrder(owner)
  end
  place["holder"] = items
  if place["atEnd"] then do; place["key"] = items~items + 1; return place; end
  key = place["key"]
  if key <= items~items then do; there = items[key]; if mapped then there = there~value~fields["second"]; if there == cell then return place; end
  do key = 1 to items~items
    there = items[key]; if mapped then there = there~value~fields["second"]
    if there == cell then do; place["key"] = key; return place; end
  end
  if cell~expired then raise syntax 93.900 additional ("an iterator whose element was erased - UB refused")
  raise syntax 93.900 additional ("an iterator into a container that was moved or swapped - not supported yet")
::method loosen                            /* a new array of the same cells: who points into the old one keeps his element */
  numeric digits 40
  use strict arg object
  if left(object~type, 5) = "list<" | left(object~type, 6) = "deque<" then object~value = object~value~section(1)
::method isStill                           /* may be evaluated again without a change */
  numeric digits 40
  use strict arg node
  select
    when wordpos(node["node"], "name literal this") > 0 then return 1
    when node["node"] = "member" then return self~isStill(node["object"])
    when node["node"] = "index" then return self~isStill(node["object"]) & self~isStill(node["index"])
    when node["node"] = "unary" then return wordpos(node["op"], "* & - +") > 0 & self~isStill(node["operand"])
    when node["node"] = "binary" then return self~isStill(node["left"]) & self~isStill(node["right"])
    otherwise return 0
  end
::method moreOfVector                      /* what vector, list and deque have besides */
  numeric digits 40
  use strict arg object, member, args, thisObject
  none = .CppValue~new("void", 0); elemType = self~elementType(object~type); kind = left(object~type, pos("<", object~type) - 1)
  if member = "assign" then do
    if args~items = 1 then self~refill(object, self~listCell(args[1], elemType)~value, elemType)
    else if args[1]~type = ".iterator" | right(args[1]~type, 1) = "*" then self~refill(object, self~rangeItems(self~asIterator(args[1]), self~asIterator(args[2]))~section(1), elemType)
    else do; same = .array~new; one = args[2]; if one~type \= elemType, \one~value~isA(.CppObject) then one = self~elementFrom(self~named(one), elemType); do args[1]~value; same~append(one); end; self~refill(object, same, elemType); end
    return none
  end
  if member = "swap" then do
    other = self~bound(args[1]); hold = object~value; object~value = other~value; other~value = hold
    hold = object~capacity; object~capacity = other~capacity; other~capacity = hold
    if kind = "list" then do; do cell over object~value; cell~home = object; end; do cell over other~value; cell~home = other; end; end
    return none
  end
  if member = "emplace" then do
    made = self~builtWith(elemType, args~section(2))
    at = args[1]~value["key"]
    self~vectorRoom(object, object~value~items + 1); self~loosen(object)
    if at = 1 then object~value~insert(made, .nil); else object~value~insert(made, at - 1)
    return self~anchored(object, object~value, at)
  end
  if member = "emplace_front", kind = "list" | kind = "deque" then do
    made = self~builtWith(elemType, args)
    self~loosen(object); object~value~insert(made, .nil)
    return made
  end
  if member = "max_size" then raise syntax 93.900 additional ("max_size - not supported yet")
  if kind \= "list" then raise syntax 93.900 additional (kind "has no method" member)
  select
    when member = "remove" | member = "remove_if" | member = "unique" then do
      kept = .array~new; gone = .array~new
      do cell over object~value
        select
          when member = "remove" then out = self~same(cell, args[1])
          when member = "remove_if" then out = self~truthOf(self~callable(args[1], .array~of(self~named(cell)), thisObject))
          when kept~items = 0 then out = 0
          when args~items > 0 then out = self~truthOf(self~callable(args[1], .array~of(kept[kept~items], cell), thisObject))
          otherwise out = self~same(kept[kept~items], cell)
        end
        if out then gone~append(cell); else kept~append(cell)
      end
      object~value = kept
      do cell over gone; self~endValue(cell); cell~expired = 1; end
      return .CppValue~new("size_t", gone~items)
    end
    when member = "reverse" then do
      turned = .array~new; do ci = object~value~items to 1 by -1; turned~append(object~value[ci]); end
      object~value = turned; return none
    end
    when member = "sort" | member = "merge" then do
      compare = .nil; if member = "sort" then given = 1; else given = 2
      if args~items >= given then compare = args[given]
      items = object~value~section(1)
      if member = "sort" then self~sortCells(items, 1, items~items, compare, thisObject)
      else do
        other = self~bound(args[1]); mine = items; its = other~value; items = .array~new; mi = 1; oi = 1
        do while mi <= mine~items | oi <= its~items
          takeOther = mi > mine~items
          if \takeOther, oi <= its~items then takeOther = self~before(its[oi], mine[mi], compare, thisObject)
          if takeOther then do; its[oi]~home = object; items~append(its[oi]); oi += 1; end
          else do; items~append(mine[mi]); mi += 1; end
        end
        other~value = .array~new
      end
      object~value = items; return none
    end
    when member = "splice" then do
      other = self~bound(args[2]); cell = args[1]~value["cell"]; from = 1; to = other~value~items
      if args~items >= 3 then do; from = args[3]~value["key"]; to = from; end
      if args~items = 4 then to = args[4]~value["key"] - 1
      moving = .array~new; left = .array~new
      do oi = 1 to other~value~items; if oi >= from & oi <= to then moving~append(other~value[oi]); else left~append(other~value[oi]); end
      if from > other~value~items & args~items = 3 then raise syntax 93.900 additional ("splice of end() - UB refused")
      if moving~hasItem(cell) then do; if args~items = 3 then return none; raise syntax 93.900 additional ("splice into the range itself - UB refused"); end
      other~value = left; at = object~value~items + 1; items = .array~new
      do item over object~value
        if item == cell then items~appendAll(moving)
        items~append(item)
      end
      if cell = .nil then items~appendAll(moving)
      do item over moving; item~home = object; end
      object~value = items
      return none
    end
    otherwise raise syntax 93.900 additional ("list has no method" member)
  end
::method writeBack
  numeric digits 40
  use strict arg place
  text = ""
  do charItem over place["holder"]; text ||= d2c((charItem~value // 256 + 256) // 256, 1); end
  place["stringCell"]~value = text
  fresh = self~charsOf(place["stringCell"])                       /* every cell looks at its own place again */
  do ci = 1 to fresh~items; place["holder"][ci] = fresh[ci]; end
::method charOf
  numeric digits 40
  use strict arg object, at
  if object~type \= "string" then return .CppValue~new("char", self~signedByte(substr(object~value, at, 1)))
  return .CppCharCell~new(object, at)
::method charsOf
  numeric digits 40
  use strict arg object
  chars = .array~new
  do ci = 1 to length(object~value); chars~append(self~charOf(object, ci)); end
  return chars
::method staticOwner                       /* the class, here or above, that has this static member */
  numeric digits 40
  use strict arg className, name
  do current over self~lineage(className)
    if self~globals~vars~hasIndex(current || "::" || name) then return current
  end
  return className
::method memberNames
  numeric digits 40
  use strict arg className
  names = .array~new
  decl = self~classes[className]
  do oneBase over decl["bases"]
    if self~classes~hasIndex(oneBase) then names~appendAll(self~memberNames(oneBase))
  end
  do m over decl["members"]; if m["node"] = "field", m["static"] \= 1 then names~append(m["name"]); end
  return names
::method rangeOver                         /* for (x : r) with r.begin(), !=, * and ++ of the program's own */
  numeric digits 40
  use strict arg stmt, range, scope, thisObject
  outer = .CppScope~new(scope)
  outer~vars["__range"] = range
  do which over .array~of("begin", "end")
    self~objectConst = 0; if stmt["range"]~isA(.Directory) then self~objectConst = self~constOf(stmt["range"], scope, thisObject)
    m = self~findMethod(range~value~className, which, 0)
    if m = .nil then raise syntax 93.900 additional ("range for over a" range~value~className || ", which has no" which || "() - does not compile")
    outer~define("__"which, self~place(self~invoke(m, .array~new, range~value), "auto"))
  end
  first = .CppDir~of("node", "name", "name", "__begin"); last = .CppDir~of("node", "name", "name", "__end")
  test = .CppDir~of("node", "binary", "op", "!=", "left", first, "right", last)
  item = .CppDir~of("node", "unary", "op", "*", "operand", first)
  onward = .CppDir~of("node", "unary", "op", "++", "operand", first)
  signal = .CppDir~of("kind", "normal")
  do while self~condition(test, outer, thisObject)
    mark = self~temps~items
    child = .CppScope~new(outer)
    value = self~eval(item, outer, thisObject)
    if stmt~hasIndex("bindNames") then do                                        /* for (auto [a, b] : r) */
      own = .nil; whole = self~bound(value)
      if right(stmt["type"], 1) \= "&" | value~category = 1 then do; whole = self~wholeCopy(value); own = whole; end
      parts = self~boundParts(whole, stmt["bindNames"]~items)
      do bi = 1 to parts~items; child~define(stmt["bindNames"][bi], parts[bi]); child~refs[stmt["bindNames"][bi]] = "auto"; end
    end
    else if right(stmt["type"], 1) = "&" then do; child~define(stmt["name"], self~bound(value)); child~refs[stmt["name"]] = "auto"; own = .nil; end
    else do; own = self~place(value, "auto"); child~define(stmt["name"], own); end
    signal = self~exec(stmt["body"], child, thisObject)
    if own \= .nil then self~endValue(own)
    self~endTemporaries(mark)
    if signal["kind"] = "break" then return .CppDir~of("kind", "normal")
    if signal["kind"] = "return" | signal["kind"] = "throw" | signal["kind"] = "goto" then return signal
    self~evalFresh(onward, outer, thisObject)
    self~endTemporaries(mark)
  end
  return .CppDir~of("kind", "normal")
::constant FUNCTORS "less greater less_equal greater_equal equal_to not_equal_to plus minus multiplies divides modulus logical_and logical_or"
::constant ALGORITHMS "sort stable_sort find find_if count count_if accumulate max_element min_element reverse any_of all_of none_of iota fill copy transform copy_if copy_n fill_n generate remove remove_if unique equal distance next prev advance partial_sum inner_product replace replace_if swap_ranges partition is_sorted minmax_element nth_element partial_sort adjacent_find find_if_not merge set_union set_intersection set_difference includes lexicographical_compare search for_each lower_bound upper_bound binary_search"
::method asIterator
  numeric digits 40
  use strict arg value
  if right(value~type, 2) = "[]", value~value~isA(.Array) then return .CppValue~new(".iterator", .CppDir~of("holder", value~value, "key", 1))
  if right(value~type, 1) = "*", value~value~isA(.Directory) then do
    if value~value["holder"]~isA(.Array), datatype(value~value["key"], "W") then return .CppValue~new(".iterator", .CppDir~of("holder", value~value["holder"], "key", value~value["key"]))
  end
  return value
::method aggregateOf
  numeric digits 40
  use strict arg type, values
  if values~items = 1, values~hasIndex(1) then if values[1]~value~isA(.CppObject), values[1]~type \= "pair" then if self~classIsA(values[1]~value~className, type) then return self~place(values[1], type)      /* V w{v} is a copy */
  if pos("<", type) = 0 then type = self~withDeduced(type, values)
  made = self~construct(type, .array~new, 1); object = made~value; decl = self~classes[type]; at = 1
  self~callDepth += 1; self~bindingStack[self~callDepth] = object~typeBindings
  do bi = 1 to decl["bases"]~items                                   /* the bases come first */
    oneBase = decl["bases"][bi]
    if \self~classes~hasIndex(oneBase) then iterate
    if values~hasIndex(at) then do
      part = values[at]; if self~isNumber(part) then raise syntax 93.900 additional ("an aggregate with a base, without its braces - not supported yet")
      part = self~elementFrom(part, self~boundType(decl["baseTypes"][bi]))
      do name over part~value~fields; object~fields[name] = part~value~fields[name]; end
    end
    else do
      self~initialise(oneBase, .array~new, object)
      if \self~ownDefault(oneBase) then do name over self~memberNames(oneBase); if object~fields~hasIndex(name) then self~zeroAll(object~fields[name]); end
    end
    at += 1
  end
  do m over decl["members"]
    if m["node"] \= "field" then iterate
    if m["static"] = 1 then iterate
    name = m["name"]; wanted = self~boundType(m["type"])
    select
      when values~hasIndex(at) then do
        part = values[at]
        if right(wanted, 2) = "[]" then self~arrayFrom(object~fields[name], part)
        else do
          if self~classes~hasIndex(wanted), self~isNumber(part), \self~hasConstructor(wanted) then raise syntax 93.900 additional ("an aggregate inside an aggregate, without its braces - not supported yet")
          object~fields[name] = self~memberValue(part, m["type"])
        end
      end
      when m["init"] \= .nil then self~memberInit(m, object)
      when self~classes~hasIndex(wanted) then if self~hasConstructor(wanted) then self~initialise(wanted, .array~new, object~fields[name]~value); else object~fields[name] = self~aggregateOf(wanted, .array~new)
      otherwise self~zeroed(object~fields[name])
    end
    object~fields[name]~initialized = 1
    at += 1
  end
  self~callDepth -= 1
  if values~items > 0 then if values~last >= at then raise syntax 93.900 additional ("too many values for" type "- does not compile")
  return made
::method arrayFrom                         /* the cells of int a[3] from {1, 2} or from "ab" */
  numeric digits 40
  use strict arg cell, given
  cells = cell~value; elem = left(cell~type, length(cell~type) - 2)
  if self~isText(given), wordpos(elem, "char") > 0 then do
    items = .array~new; text = given~toString || "00"x; do ci = 1 to length(text); items~append(.CppValue~new("char", c2d(substr(text, ci, 1)))); end
  end
  else if self~isNumber(given) then raise syntax 93.900 additional ("an array inside an aggregate, without its braces - not supported yet")
  else items = self~itemsOf(given)
  if items~items > cells~items then raise syntax 93.900 additional ("too many values for an array - does not compile")
  do ci = 1 to cells~items
    if ci > items~items then self~zeroed(cells[ci])
    else if right(elem, 2) = "[]" then self~arrayFrom(cells[ci], items[ci])
    else cells[ci] = self~elementFrom(items[ci], elem)
    cells[ci]~initialized = 1
  end
::method invokeConstructor                 /* when it throws, what is already built ends, the last first */
  numeric digits 40
  use strict arg chosen, args, object, className
  signal on syntax name constructorThrows
  self~invoke(chosen, args, object)
  object~built = .array~new
  return
  constructorThrows:
    if pos("CPP_THROW", condition("O")~message) = 0 then raise propagate
    thrown = self~pendingThrow
    ready = object~built
    object~built = .array~new
    do bi = ready~items to 1 by -1
      if ready[bi]~isA(.CppValue) then self~endValue(ready[bi])
      else if ready[bi] \= "", self~classes~hasIndex(ready[bi]) then self~destroyObject(object, ready[bi])
    end
    self~pendingThrow = thrown
    raise syntax 93.900 additional ("CPP_THROW")
::method packNames
  numeric digits 40
  use strict arg node, scope, names
  if node~isA(.Array) then do; do item over node; self~packNames(item, scope, names); end; return; end
  if \node~isA(.Directory) then return
  if node["node"] = "name" then do
    cell = scope~lookup(node["name"])
    if cell \= .nil, cell~type = "pack" then names[node["name"]] = cell
    if \node~hasIndex("templateArgs") then return
  end
  if node~hasIndex("templateArgs") then do text over node["templateArgs"]; if text~isA(.String) then self~packWords(text, scope, names); end                /* std::get<I>(t)... */
  if node~hasIndex("type"), node["node"] \= "literal" then if node["type"]~isA(.String) then self~packWords(node["type"], scope, names)
  if node["node"] = "name" then return
  do key over node; if node[key]~isA(.Array) | node[key]~isA(.Directory) then self~packNames(node[key], scope, names); end
::method truthOf
  numeric digits 40
  use strict arg value
  if value~value~isA(.CppObject) then return self~convert(value, "bool")~value
  return value~truthy
::method numberOf                          /* a zero of this type, if it is a type of numbers */
  numeric digits 40
  use strict arg type
  if wordpos(type, "bool char short int unsigned long size_t float double float80") > 0 | wordpos(word(type, 1), "signed unsigned long") > 0 then return .CppValue~new(type, 0)
  return .CppValue~new("void", "")
::method callable                          /* call a function, a lambda, a std::function or an object with () */
  numeric digits 40
  use strict arg what, args, thisObject
  if left(what~type, 9) = "function<" then do                                  /* double(int): takes an int, gives a double */
    if what~value = .nil then do
      self~pendingThrow = .CppValue~new("bad_function_call", .CppObject~new("exception"))
      self~pendingThrow~value~fields["message"] = .CppValue~new("string", "bad_function_call")
      raise syntax 93.900 additional ("CPP_THROW")
    end
    inner = self~elementType(what~type); cut = lastpos("(", inner); depth = 0
    do ci = 1 to length(inner); ch = substr(inner, ci, 1); if ch = "<" then depth += 1; if ch = ">" then depth -= 1; if ch = "(", depth = 0 then do; cut = ci; leave; end; end
    if cut = 0 then return self~callable(what~value, args, thisObject)
    gives = strip(left(inner, cut - 1)); takes = self~typeParts("f<" || substr(inner, cut + 1, length(inner) - cut - 1) || ">")
    given = .array~new
    do ai = 1 to args~items
      given~append(args[ai])
      if ai <= takes~items, self~isNumber(args[ai]) then do; want = self~boundType(strip(takes[ai])); if left(want, 6) = "const " then want = substr(want, 7); if right(want, 1) \= "&", want \= args[ai]~type, self~isNumber(self~numberOf(want)) then given[ai] = self~convert(args[ai], want); end
    end
    made = self~callable(what~value, given, thisObject)
    if gives = "void" then return .CppValue~new("void", 0)
    if self~isNumber(made), made~type \= gives, self~isNumber(self~numberOf(gives)) then return self~convert(made, gives)
    return made
  end
  if what~type = "stdhash" then return .CppValue~new("size_t", self~hashOf(what~value, args[1]))
  if what~type = "projected" then do                                         /* f(by(a), by(b)) */
    seen = .array~new; do arg over args; seen~append(self~callable(what~value["by"], .array~of(arg), thisObject)); end
    if what~value["equals"] \= .nil then return .CppValue~new("bool", self~same(seen[1], what~value["equals"]))
    if what~value["then"] = .nil then return .CppValue~new("bool", self~order(seen[1], seen[2]) < 0)
    return self~callable(what~value["then"], seen, thisObject)
  end
  if what~type = "comparator" then do
    if args~items \= 2 then raise syntax 93.900 additional ("std::" || what~value "with" args~items "values - does not compile")
    op = word("< > <= >= == != + - * / % && ||", wordpos(what~value, self~FUNCTORS))
    if op = "<" then return .CppValue~new("bool", self~order(args[1], args[2]) < 0)
    if op = ">" then return .CppValue~new("bool", self~order(args[1], args[2]) > 0)
    return self~combine(op, args[1], args[2], self~globals, .nil)
  end
  if what~type = "functionptr" then do
    name = what~value
    if name~isA(.String), wordpos(name, "toupper tolower isalpha isdigit isspace isupper islower isalnum ispunct") > 0, \self~functions~hasIndex(name"/1") then do
      given = .array~new; do arg over args; given~append(.CppDir~of("node", "cell", "cell", arg)); end
      return self~evalCall(.CppDir~of("node", "call", "args", given, "callee", .CppDir~of("node", "name", "name", name)), self~globals, .nil)
    end
    return self~callFunction(name, args, thisObject)
  end
  if what~type = "memberptr" then do                                         /* its first argument is the object */
    if args~items = 0 then raise syntax 93.900 additional ("a member pointer called without an object - does not compile")
    target = self~throughPointer(what, args[1]); if target~type \= "boundmember" then return target
    return self~callable(target, args~section(2), thisObject)
  end
  if what~type = "boundmember" then do
    m = self~findMethod(what~value["object"]~className, what~value["member"], args~items, args)
    if m = .nil then raise syntax 93.900 additional ("no method" what~value["member"] "with" args~items "arguments - does not compile")
    return self~invoke(m, args, what~value["object"])
  end
  if what~type = "bound" then do                                             /* std::bind(f, _1, x) */
    given = .array~new
    do part over what~value["args"]
      select
        when part~type = "placeholder" then do
          if part~value > args~items then raise syntax 93.900 additional ("a call of std::bind with too few arguments - does not compile")
          given~append(args[part~value])
        end
        when part~type = "reference" then given~append(part~value)
        when part~type = "bound" then given~append(self~callable(part, args, thisObject))
        otherwise given~append(self~named(part))
      end
    end
    return self~callable(what~value["what"], given, thisObject)
  end
  if what~type = "overloads" then do                                         /* overloaded{ [](int){}, [](auto){} } */
    best = -99; chosen = .nil; alike = 0
    do one over what~value
      if one~type = "lambda" then do
        params = one~value["params"]; if params~items \= args~items then iterate
        score = self~fitness(params, args)
        do pi = 1 to params~items; if left(strip(params[pi]["type"], "T", "&"), 4) = "auto" then score -= 3; end
      end
      else if one~value~isA(.CppObject) then do; if self~findMethod(one~value~className, "operator()", args~items) = .nil then iterate; score = 0; end
      else iterate
      if score = best then alike = 1
      if score > best then do; best = score; chosen = one; alike = 0; end
    end
    if alike, best > -300 then raise syntax 93.900 additional ("two that fit the same in one set of overloads - not supported yet")
    if best < -300 then chosen = .nil
    if chosen = .nil then raise syntax 93.900 additional ("none of the overloads takes a" args[1]~type "- does not compile")
    return self~callable(chosen, args, thisObject)
  end
  if what~value~isA(.CppObject) then do
    m = self~findMethod(what~value~className, "operator()", args~items, args)
    if m \= .nil then return self~invoke(m, args, what~value)
  end
  return self~callLambda(what, args, thisObject)
::method textOf                            /* the string between two iterators */
  numeric digits 40
  use strict arg firstOne, lastOne
  text = ""
  do ti = firstOne~value["key"] to lastOne~value["key"] - 1; text ||= d2c(firstOne~value["holder"][ti]~value // 256, 1); end
  return .CppValue~new("string", text)
::method owns                              /* does something happen when this value ends? */
  numeric digits 40
  use strict arg cell
  if cell~isA(.CppView) then return 0
  if \cell~isA(.CppValue) then return 0
  value = cell~value
  if value~isA(.CppObject) then do
    if self~classes~hasIndex(value~className) then return 1
    do name over value~fields; if self~owns(value~fields[name]) then return 1; end
    return 0
  end
  if self~isSmart(cell~type) | cell~type = "lock" then return 1
  if value~isA(.CppValue) then return self~owns(value)
  if cell~type = "lambda" then do; if value~isA(.Directory), value~hasIndex("ownCaptures") then return value["ownCaptures"]~items > 0; return 0; end
  if value~isA(.Array), value~items > 0, left(cell~type, 5) \= "span<", cell~type \= "pack", cell~type \= "initlist" then return self~owns(value[1])
  if value~isA(.Directory), left(cell~type, 4) = "map<" then do key over value; return self~owns(value[key]); end
  return 0
::method boundAs                           /* const T& and T&& take a value that is not a T: a temporary T is made */
  numeric digits 40
  use strict arg value, type
  value = self~bound(value)
  if value~category = 1, value~temporary = 0, value~type = "string" | value~value~isA(.Array) then self~fresh(value)     /* ends with the full expression */
  want = strip(strip(self~boundType(type), "T", "&"))
  given = value~type
  if want = "string", value~isLiteral = 1 then return self~fresh(.CppValue~new("string", value~value))
  if want = given | want = "auto" then return value
  if given = "initlist" | (given = "pair" & left(want, 4) \= "pair") then do
    if left(want, 16) = "initializer_list" then return value
    if pos("<", want) > 0, \self~classes~hasIndex(left(want, pos("<", want) - 1)), given = "initlist" | (value~braced = 1) then return self~fresh(self~named(self~elementFrom(value, want)))
    if self~classes~hasIndex(want) | pos("<", want) > 0 then return self~fresh(self~named(self~place(value, want)))
    return value
  end
  if self~classes~hasIndex(want), \value~value~isA(.CppObject) then return self~fresh(self~place(value, want))
  if want = "string", given = "char*" | given = "char[]" then return self~fresh(self~convert(value, "string"))
  numbers = "bool char short int unsigned long size_t float double float80"
  if wordpos(want, numbers) > 0, wordpos(given, numbers) > 0 then return self~convert(value~copy, want)
  if left(want, 9) = "function<", left(given, 9) \= "function<" then do
    made = self~place(value, want)
    if self~owns(made) then return self~fresh(made)
    return made
  end
  if (left(want, 9) = "optional<" & left(given, 9) \= "optional<") | (left(want, 8) = "variant<" & left(given, 8) \= "variant<") then return self~fresh(self~named(self~elementFrom(self~named(value), want)))
  return value
::method bindTemplate                      /* T is the type of the call */
  numeric digits 40
  use strict arg decl, args
  if self~pendingTemplateArgs \= .nil, decl~hasIndex("name") then do
    own = decl["name"]; if substr(own, lastpos(":", own) + 1) \== self~pendingFor then self~pendingTemplateArgs = .nil
  end
  if decl~hasIndex("templateParams") then do
    bindings = .directory~new
    if decl["templatePack"] \= .nil then do                            /* how many there are, for sizeof...(T) */
      many = 0; at = decl["templateParams"]~index(decl["templatePack"])
      if decl["params"]~items > 0 then if decl["params"][decl["params"]~items]["type"] = "pack" then many = args~items - decl["params"]~items + 1
      if self~pendingTemplateArgs \= .nil then many = max(many, self~pendingTemplateArgs~items - at + 1)
      bindings["sizeof..." || decl["templatePack"]] = max(0, many)
      types = .array~new; pack = decl["templatePack"]                                /* and which types they are */
      if self~pendingTemplateArgs \= .nil then do ti = at to self~pendingTemplateArgs~items; types~append(.CppValue~new("typename", changestr("std::", self~pendingTemplateArgs[ti], ""))); end
      if decl["params"]~items > 0 then if decl["params"][decl["params"]~items]["type"] = "pack" then do ai = decl["params"]~items + types~items to args~items
        one = .CppValue~new("typename", self~packedType(args[ai])); types~append(one)
        if right(decl["params"][decl["params"]~items]["packOf"]~string, 2) = "&&" then do; one~rule = "&&"; one~category = self~hasNoName(args, ai); end
      end
      else if types~items = 0 then do ai = 1 to min(args~items, decl["params"]~items)                                                /* tuple<T...>, variant<T...> */
        type = changestr("std::", strip(decl["params"][ai]["type"], "T", "&"), ""); head = left(type, pos("<", type"<")); if right(type, length(pack) + 4) \== pack"...>" then iterate
        if left(args[ai]~type, length(head)) \= head then iterate
        parts = self~typeParts(args[ai]~type); do pi = self~typeParts(type)~items to parts~items; types~append(.CppValue~new("typename", parts[pi])); end
        bindings["sizeof..."pack] = types~items
      end
      bindings["types" pack] = types
    end
    if decl~hasIndex("valuePack") then do                                          /* size_t... I, given or found in an index_sequence<I...> */
      values = .array~new; pack = decl["valuePack"]; at = decl["templateParams"]~index(pack)
      if self~pendingTemplateArgs \= .nil then do ti = at to self~pendingTemplateArgs~items; values~append(self~pendingTemplateArgs[ti]); end
      do ai = 1 to min(args~items, decl["params"]~items)
        type = changestr("std::", strip(decl["params"][ai]["type"], "T", "&"), "")
        if right(type, length(pack) + 4) == pack"...>", pos("_sequence<", type) > 0, pos("_sequence<", args[ai]~type) > 0 then values = self~sequenceOf(args[ai]~type)
      end
      bindings["pack" pack] = values; bindings["sizeof..."pack] = values~items
    end
    if self~pendingTemplateArgs \= .nil then do ti = 1 to decl["templateParams"]~items
      if decl~hasIndex("valuePack") then if decl["templateParams"][ti] = decl["valuePack"] then leave
      if ti <= self~pendingTemplateArgs~items then do
        bindings[decl["templateParams"][ti]] = changestr("std::", self~pendingTemplateArgs[ti], "")
      end
    end
    self~pendingTemplateArgs = .nil
    do ai = 1 to min(args~items, decl["params"]~items)
      wantedName = strip(decl["params"][ai]["type"], "T", "&")
      if decl["params"][ai]~hasIndex("ofMember"), args[ai]~type = "memberptr" then do
        if decl["templateParams"]~hasItem(decl["params"][ai]["ofClass"]), \bindings~hasIndex(decl["params"][ai]["ofClass"]) then bindings[decl["params"][ai]["ofClass"]] = args[ai]~value["class"]
        ofMember = decl["params"][ai]["ofMember"]
        if ofMember \= "", decl["templateParams"]~hasItem(ofMember), \bindings~hasIndex(ofMember) then bindings[ofMember] = self~boundType(self~fieldType(args[ai]~value["class"], args[ai]~value["member"]))
        iterate
      end
      do templateName over decl["templateParams"]
        if templateName = wantedName, right(decl["params"][ai]["type"], 2) = "&&" then bindings["rvalue" templateName] = (self~categoryOf(args, ai) > 0)
        if templateName = wantedName, \bindings~hasIndex(templateName) then do
          deduced = args[ai]~type
          if args[ai]~value~isA(.CppObject) then deduced = args[ai]~value~className
          if deduced = "pair" | deduced = ".iterator", \self~classes~hasIndex("pair") then deduced = self~typeNameOf(args[ai])
          if args[ai]~isLiteral then deduced = "char*"
          if right(deduced, 2) = "[]", right(decl["params"][ai]["type"], 1) \= "&" then deduced = left(deduced, length(deduced) - 2) || "*"
          if self~isPlainType(deduced) then bindings[templateName] = deduced
        end
      end
      sizeName = decl["params"][ai]["sizeName"]
      if sizeName \= .nil, sizeName \= "" then do                             /* T (&a)[N] */
        if decl["templateParams"]~hasItem(sizeName), \bindings~hasIndex(sizeName) then do
          if args[ai]~value~isA(.Array) then bindings[sizeName] = args[ai]~value~items
          else if args[ai]~isLiteral then bindings[sizeName] = length(args[ai]~value) + 1
        end
        inner = strip(strip(decl["params"][ai]["type"], "T", "&"), "T", "]"); inner = strip(inner, "T", "[")
        if args[ai]~isLiteral, decl["templateParams"]~hasItem(inner), \bindings~hasIndex(inner) then bindings[inner] = "char"
      end
      if \bindings~hasIndex(wantedName) then self~deduce(wantedName, args[ai]~type, decl["templateParams"], bindings)
    end
    do templateName over decl["templateParams"]
      if bindings~hasIndex(templateName) then iterate
      if decl~hasIndex("valuePack") then if templateName = decl["valuePack"] then iterate
      if decl~hasIndex("templateDefaults"), decl["templateDefaults"]~hasIndex(templateName) then do; bindings[templateName] = self~substitute(decl["templateDefaults"][templateName], bindings); iterate; end
      seen = 0; do p over decl["params"]; if strip(p["type"], "T", "&") = templateName | p["type"] = "pack" then seen = 1; end
      if \seen then bindings[templateName] = "?" || templateName
    end
    if bindings~items > 0 then self~pendingBindings = bindings
  end

/* ---- v33.0: one rule for order and equality ---- */
::method asLiteral
  numeric digits 40
  use strict arg cell
  return .CppDir~of("node", "cell", "cell", cell)
::method isText
  numeric digits 40
  use strict arg cell
  return cell~type = "string" | cell~type = "string_view" | cell~type = "char*" | cell~type = "char[]"
::method halves
  numeric digits 40
  use strict arg cell
  if cell~value~isA(.Array) then return cell~value
  return .array~of(cell~value~fields["first"], cell~value~fields["second"])
::method itemsInOrder                      /* what a set or a map holds, in its order; .nil for anything else */
  numeric digits 40
  use strict arg object
  if \object~value~isA(.Directory) then return .nil
  if left(object~type, 4) = "set<" | left(object~type, 14) = "unordered_set<" then return self~setInOrder(object)
  if left(object~type, 4) = "map<" | left(object~type, 14) = "unordered_map<" then do; if object~value~items = 0 then return .array~new; return self~pairsInOrder(object); end
  return .nil
::method same
  numeric digits 40
  use strict arg a, b
  if a~value~isA(.Directory), b~value~isA(.Directory) then do
    x = self~itemsInOrder(a)
    if x \= .nil then do
      y = self~itemsInOrder(b); if y = .nil then raise syntax 93.900 additional ("== of" a~type "and" b~type "- does not compile")
      if x~items \= y~items then return 0
      if left(a~type, 10) = "unordered_" then do
        do one over x; found = 0; do other over y while \found; found = self~same(one, other); end; if \found then return 0; end
        return 1
      end
      do i = 1 to x~items; if \self~same(x[i], y[i]) then return 0; end
      return 1
    end
  end
  if self~isText(a) | self~isText(b) then return a~toString == b~toString
  if left(a~type, 4) = "pair", left(b~type, 4) = "pair" then do
    x = self~halves(a); y = self~halves(b)
    return self~same(x[1], y[1]) & self~same(x[2], y[2])
  end
  if a~value~isA(.Array), b~value~isA(.Array) then do
    if a~value~items \= b~value~items then return 0
    do i = 1 to a~value~items; if \self~same(a~value[i], b~value[i]) then return 0; end
    return 1
  end
  if a~value~isA(.CppObject) then do
    m = self~findMethod(a~value~className, "operator==", 1, .array~of(b))
    if m \= .nil then return self~truthOf(self~invoke(m, .array~of(b), a~value))
    via = self~freeFunction("operator==", .array~of(a, b)); if via \= "" then return self~truthOf(self~callFunction(via, .array~of(a, b), .nil))
    raise syntax 93.900 additional ("class" a~value~className "has no operator== - does not compile")
  end
  numeric digits 40
  if a~value~isA(.Directory) | b~value~isA(.Directory) then do
    if \(a~value~isA(.Directory) & b~value~isA(.Directory)) then return 0
    if \a~value~hasIndex("holder") | \b~value~hasIndex("holder") then raise syntax 93.900 additional ("== of two" a~type "- not supported yet")
    return self~samePlace(a~value, b~value)
  end
  if wordpos(a~type, "double float float80") > 0 | wordpos(b~type, "double float float80") > 0 then return cppCompare(a~value, b~value) == 0
  return a~value = b~value
::method order                             /* -1, 0 or 1 */
  numeric digits 40
  use strict arg a, b
  if a~value~isA(.Directory), b~value~isA(.Directory) then do
    x = self~itemsInOrder(a)
    if x \= .nil then do
      y = self~itemsInOrder(b)
      do i = 1 to min(x~items, y~items); which = self~order(x[i], y[i]); if which \= 0 then return which; end
      return sign(x~items - y~items)
    end
  end
  if self~isText(a) | self~isText(b) then do
    x = a~toString; y = b~toString
    if x == y then return 0
    if x << y then return -1
    return 1
  end
  if left(a~type, 4) = "pair", left(b~type, 4) = "pair" then do
    x = self~halves(a); y = self~halves(b)
    first = self~order(x[1], y[1])
    if first \= 0 then return first
    return self~order(x[2], y[2])
  end
  if a~value~isA(.Array), b~value~isA(.Array) then do
    do i = 1 to min(a~value~items, b~value~items)
      which = self~order(a~value[i], b~value[i])
      if which \= 0 then return which
    end
    return sign(a~value~items - b~value~items)
  end
  if a~value~isA(.CppObject) then do
    if self~lessObject(a, b) then return -1
    if self~lessObject(b, a) then return 1
    return 0
  end
  if a~value~isA(.Directory) | b~value~isA(.Directory) | a~value = .nil | b~value = .nil then raise syntax 93.900 additional ("order of" a~type "and" b~type "- not supported")
  if wordpos(a~type, "double float float80") > 0 | wordpos(b~type, "double float float80") > 0 then do
    which = cppCompare(a~value, b~value)
    if which == "" then raise syntax 93.900 additional ("the order of a NaN - refused")
    return which
  end
  numeric digits 40
  if a~value < b~value then return -1
  if a~value > b~value then return 1
  return 0
::method lessObject
  numeric digits 40
  use strict arg a, b
  m = self~findMethod(a~value~className, "operator<", 1, .array~of(b))
  if m \= .nil then return self~truthOf(self~invoke(m, .array~of(b), a~value))
  via = self~freeFunction("operator<", .array~of(a, b)); if via \= "" then return self~truthOf(self~callFunction(via, .array~of(a, b), .nil))
  which = self~threeWay(a, b, .nil); if which \= .nil then return which < 0
  raise syntax 93.900 additional ("class" a~value~className "has no operator< - does not compile")
::method before                            /* with the program's comparison, std::greater, or < */
  numeric digits 40
  use strict arg a, b, compare, thisObject
  if compare = .nil then return self~order(a, b) < 0
  if compare~type = "comparator" then do
    if compare~value = "greater" then do
      if a~value~isA(.CppObject), a~type \= "pair" then return self~truthOf(self~combine(">", a, b, self~globals, .nil))
      return self~order(a, b) > 0
    end
    return self~order(a, b) < 0
  end
  return self~truthOf(self~callable(compare, .array~of(a, b), thisObject))
::method turn
  numeric digits 40
  use strict arg items, low, high
  do while low < high
    held = items[low]; items[low] = items[high]; items[high] = held
    low += 1; high -= 1
  end
::method sortCells                         /* equal elements keep their order, as with g++ for a few elements */
  numeric digits 40
  use strict arg items, start, last, compare, thisObject, backwards = 0
  if backwards then self~turn(items, start, last)
  do si = start + 1 to last
    held = items[si]; at = si - 1
    do while at >= start
      if \self~before(held, items[at], compare, thisObject) then leave
      items[at + 1] = items[at]; at -= 1
    end
    items[at + 1] = held
  end
  if backwards then self~turn(items, start, last)
::method typeParts                         /* map<pair<int,char>,int> gives pair<int,char> and int */
  numeric digits 40
  use strict arg type
  parts = .array~new
  inner = self~elementType(type); depth = 0; piece = ""
  do ci = 1 to length(inner)
    ch = substr(inner, ci, 1)
    if ch = "<" then depth += 1
    if ch = ">" then depth -= 1
    if ch = ",", depth = 0 then do; parts~append(strip(piece)); piece = ""; end
    else piece ||= ch
  end
  if piece \= "" then parts~append(strip(piece))
  return parts
::method keyTypeOf
  numeric digits 40
  use strict arg object
  if pos("<", object~type) = 0 then return "int"
  parts = self~typeParts(object~type)
  if parts~items = 0 then return "int"
  return parts[1]
::method orderOf                           /* the comparison that a set, a map or a priority_queue names in its type */
  numeric digits 40
  use strict arg object, at
  if pos("<", object~type) = 0 then return .nil
  if object~rule \= .nil then return object~rule
  parts = self~typeParts(object~type)
  if parts~items < at then return .nil
  if left(parts[at], 7) = "lambda#" then return self~closures[substr(parts[at], 8)]
  if left(parts[at], 7) = "greater" then return .CppValue~new("comparator", "greater")
  if left(parts[at], 4) = "less" then return .nil
  if self~classes~hasIndex(parts[at]) then return self~construct(parts[at], .array~new)
  raise syntax 93.900 additional ("a" object~type "with that comparison - not supported yet")
::method setKeyAllowed
  numeric digits 40
  use strict arg object
  kind = self~keyTypeOf(object)
  if cppWidth(kind) > 0 then raise syntax 93.900 additional ("a set of" kind "- not supported yet")
::method keyText                           /* what makes a key one of a kind: for a class, its own < says so */
  numeric digits 40
  use strict arg object, cell
  kind = self~keyTypeOf(object)
  if left(object~type, 14) = "unordered_set<" then if self~hasherOf(object) \= "" then return self~hashedKey(object, cell)
  own = 0; if left(object~type, 4) = "set<" then own = self~customOrder(object)
  if own | self~classes~hasIndex(kind) then do
    given = cell
    if \self~classes~hasIndex(kind) then given = self~elementFrom(self~named(cell), kind)
    else if \given~value~isA(.CppObject) then given = self~place(cell, kind)
    else if \self~classIsA(given~value~className, kind) then given = self~convert(cell, kind)
    if left(object~type, 4) \= "set<" then return self~hashedKey(object, given)
    compare = self~orderOf(object, 2)
    do key over object~value
      if \self~before(object~value[key], given, compare, .nil), \self~before(given, object~value[key], compare, .nil) then return key
    end
    return "object" object~value~items + 1 self~steps
  end
  if cell~type = kind | cell~value~isA(.CppObject) | cell~value~isA(.Array) | wordpos(kind, "string string_view") > 0 then return cell~toString
  return self~convert(cell~copy, kind)~toString
::method setInOrder
  numeric digits 40
  use strict arg object
  if left(object~type, 9) = "multiset<" then return object~value
  items = .array~new
  if left(object~type, 14) = "unordered_set<" then do; do key over object~value~allIndexes; items~append(object~value[key]); end; return items; end
  do key over object~value; items~append(object~value[key]); end
  compare = .nil
  if left(object~type, 14) \= "unordered_set<" then compare = self~orderOf(object, 2)
  self~sortCells(items, 1, items~items, compare, .nil)
  return items
::method noteKey
  numeric digits 40
  use strict arg object, key, cell
  if pos("<", self~keyTypeOf(object)) = 0, \self~classes~hasIndex(self~keyTypeOf(object)) then if left(object~type, 4) \= "map<" then return; else if \self~customOrder(object) then return
  if \object~keyCells~isA(.Directory) then object~keyCells = .directory~new
  if self~classes~hasIndex(self~keyTypeOf(object)) then object~keyCells[key] = self~elementFrom(self~named(cell), self~keyTypeOf(object))
  else object~keyCells[key] = self~place(self~named(cell), "auto")
::method pairsByCell                       /* the pairs of a map whose keys are pairs, tuples or vectors */
  numeric digits 40
  use strict arg object
  keys = .array~new; known = object~keyCells; texts = .identityTable~new
  do key over object~value
    if \known~isA(.Directory) then raise syntax 93.900 additional ("the order of this" object~type "- not supported yet")
    if \known~hasIndex(key) then raise syntax 93.900 additional ("the order of this" object~type "- not supported yet")
    keys~append(known[key]); texts[known[key]] = key
  end
  if left(object~type, 4) = "map<" then do
    compare = self~orderOf(object, 3); self~sortCells(keys, 1, keys~items, compare, .nil)
  end
  pairs = .array~new
  do cell over keys
    p = .CppObject~new("pair"); p~fields["first"] = cell; p~fields["second"] = object~value[texts[cell]]
    made = .CppValue~new("pair", p); made~keyCells = texts[cell]; pairs~append(made)
  end
  return pairs
::method topOf                             /* the place of the greatest in a priority_queue */
  numeric digits 40
  use strict arg object
  compare = self~orderOf(object, 3); best = 1
  do i = 2 to object~value~items
    if self~before(object~value[best], object~value[i], compare, .nil) then best = i
  end
  return best

::method sha256Hex
  numeric digits 40
  use strict arg text
  if self~digester \= .nil then do
    if self~digester = "none" then return "none"
    digest = self~digester~hash(text)
  end
  else do
    self~ensureCryptoProvider
    digest = .SHA256~new(text)~digest
  end
  if digest~length \= 64 | digest~verify("0123456789abcdef") \= 0 then ,
    raise syntax 93.900 additional ("invalid SHA-256 digest from crypto class")
  return digest
::method digestProviderReport
  numeric digits 40
  report = .CppDir~of("engine", "oorexx_crypto_v0.8.7 SHA256", -
    "foreignRuntimeAccelerator", .CryptoLibraryBuild~referenceSwitch \= .nil)
  self~ensureCryptoProvider
  report["foreignRuntimeAccelerator"] = .CryptoLibraryBuild~referenceSwitch \= .nil
  probe = .SHA256~new("")
  report["streamProviderId"] = probe~streamProviderId
  report["falloverReason"] = self~cryptoFallover
  return report
/* v32: the estate rule is that crypto runs through the Foreign Runtime
   wherever crypto supports it; the pure ooRexx classes are the fallover.
   The provider is installed once per process, on the first digest. When
   it cannot be installed the reason is kept and the fallover is used. */
::method ensureCryptoProvider
  numeric digits 40
  if .CryptoLibraryBuild~referenceSwitch \== .nil then return
  if .local~hasEntry("REXXMAS.CPP.CRYPTO.FALLOVER") then return
  signal on syntax name providerFailed
  package = .context~package
  package~loadPackage("CryptoForeignRuntimeProvider.cls")
  installer = package~findClass("CryptoForeignRuntimeInstaller")
  if installer == .nil then do
    .local~setEntry("REXXMAS.CPP.CRYPTO.FALLOVER", "CryptoForeignRuntimeInstaller not found")
    return
  end
  installer~install
  return
  providerFailed:
  reason = condition("O")~message
  if \reason~isA(.String) then reason = condition("O")~errortext
  .local~setEntry("REXXMAS.CPP.CRYPTO.FALLOVER", reason)
  return
::method cryptoFallover
  numeric digits 40
  if .CryptoLibraryBuild~referenceSwitch \== .nil then return ""
  if .local~hasEntry("REXXMAS.CPP.CRYPTO.FALLOVER") then return .local~entry("REXXMAS.CPP.CRYPTO.FALLOVER")
  return "not tried yet"
::requires "crypto.cls"

::routine cppEscape                       /* the code of what follows a backslash, and where it ends */
  numeric digits 40
  use strict arg source, i
  esc = substr(source, i, 1)
  at = pos(esc, 'ntrabfv\"' || "'?")
  if at > 0 then return word("10 9 13 7 8 12 11 92 34 39 63", at) i
  if esc == "x" then do
    stop = verify(source, "0123456789abcdefABCDEF", "N", i + 1)
    code = x2d(substr(source, i + 1, stop - i - 1)); if stop = i + 1 | code > 255 then raise syntax 93.900 additional ("a bad \x - does not compile")
    return code (stop - 1)
  end
  if pos(esc, "01234567") = 0 then raise syntax 93.900 additional ("the escape \" || esc "- not supported yet")
  code = 0
  do n = 0 to 2 while pos(substr(source, i + n, 1), "01234567") > 0; code = code * 8 + substr(source, i + n, 1); end
  if code > 255 then raise syntax 93.900 additional ("a bad octal escape - does not compile")
  return code (i + n - 1)

/* ---- how C prints a double: the binary number, exactly, half to even ---- */
::routine cppWidth                        /* the bits of a floating type; 0 for all others */
  numeric digits 40
  use strict arg type
  if type == "double" then return 53
  if type == "float" then return 24
  if type == "float80" then return 64                                          /* long double, as x86 has it */
  return 0
::routine cppBinary                       /* the double (or long double) nearest to x, all its digits */
  use strict arg x, bits = 53
  numeric digits 80
  if x = 0 then return x
  sign = 1; if x < 0 then do; sign = -1; x = -x; end
  e = 0; do while x >= 2 ** (e + 64); e += 64; end; do while x < 2 ** (e - 64); e -= 64; end
  do while x >= 2 ** (e + 1); e += 1; end; do while x < 2 ** e; e -= 1; end
  if bits < 53 then bits = 53
  unit = 2 ** (e - bits + 1); n = x / unit; m = n % 1; rest = n - m
  if rest > 0.5 | (rest = 0.5 & m // 2 = 1) then m += 1
  if e < bits - 1 then return sign * m / 2 ** (bits - 1 - e)
  return sign * m * unit
::routine cppDecimals                     /* x with n places */
  use strict arg x, n
  numeric digits 400
  a = abs(x) * 10 ** n; w = a % 1; rest = a - w
  if rest > 0.5 | (rest = 0.5 & w // 2 = 1) then w += 1
  t = w; if n > 0 then do; t = right(w, max(n + 1, length(w)), "0"); t = left(t, length(t) - n) || "." || right(t, n); end
  if x < 0 | (x = 0 & left(x, 1) == "-") then t = "-" || t
  return t
::routine cppFixed
  use strict arg x, n, bits = 53
  if \datatype(x, "N") then return cppGeneral(x, 6)
  return cppDecimals(cppBinary(x, bits), n)
::routine cppPower                        /* the ten's power of x, after it is rounded to n places */
  use strict arg x, n
  numeric digits 80
  if x = 0 then return 0
  x = abs(x); e = 0; do while x >= 10; x = x / 10; e += 1; end; do while x < 1; x = x * 10; e -= 1; end
  if cppDecimals(x, n) >= 10 then e += 1
  return e
::routine cppScientific
  use strict arg x, n, bits = 53
  numeric digits 80
  x = cppBinary(x, bits); e = cppPower(x, n); sign = "+"; if e < 0 then sign = "-"
  if e < 0 then m = x * 10 ** (-e); else m = x / 10 ** e
  return cppDecimals(m, n) || "e" || sign || right(abs(e), max(2, length(abs(e))), "0")
::routine cppGeneral                      /* as %g does */
  numeric digits 40
  use strict arg x, precision, bits = 53
  if x == "nan" then raise syntax 93.900 additional ("the text of a NaN: its sign is not given by the standard - refused")
  if \datatype(x, "N") then return x
  if x = 0 then return left("-", left(x, 1) == "-") || "0"
  p = max(1, precision); b = cppBinary(x, bits); e = cppPower(b, p - 1)
  if e < -4 | e >= p then do
    parse value cppScientific(x, p - 1, bits) with m "e" tail
    if pos(".", m) > 0 then m = strip(strip(m, "T", "0"), "T", ".")
    return m || "e" || tail
  end
  t = cppDecimals(b, p - 1 - e)
  if pos(".", t) > 0 then t = strip(strip(t, "T", "0"), "T", ".")
  return t

/* ---- floating point: the nearest binary number, half to even ---- */
::routine cppNearest                      /* to 53 bits for a double, 24 for a float */
  use strict arg x, bits = 53
  if \datatype(x, "N") then return x
  numeric digits 120
  if x = 0 then do; if left(x, 1) == "-" then return "-0"; return 0; end
  sign = ""; if x < 0 then do; sign = "-"; x = -x; end
  if x < 2 ** bits, x = trunc(x) then return sign || trunc(x)
  low = -1022; high = 1023; if bits = 24 then do; low = -126; high = 127; end; if bits = 64 then do; low = -16382; high = 16383; end
  parse value format(x, 1, 6, 6, 0) with lead "E" ten; if ten = "" then ten = 0
  if ten > 400, ten > 4933 | bits < 64 then return sign || "inf"
  if ten < -400, ten < -4960 | bits < 64 then return left("-", length(sign)) || 0
  e = trunc(ten * 3.321928094887 + lead / 5)
  do while x >= 2 ** (e + 1); e += 1; end
  do while x < 2 ** e; e -= 1; end
  if e < low then e = low
  scale = e - bits + 1
  if scale < 0 then n = x * 2 ** (-scale); else n = x / 2 ** scale
  m = trunc(n); rest = n - m
  if rest > 0.5 | (rest = 0.5 & m // 2 = 1) then m += 1
  if scale < 0 then n = m / 2 ** (-scale); else n = m * 2 ** scale
  if n >= 2 ** (high + 1) then return sign || "inf"
  return sign || n
::routine cppBits                         /* the bits of a float or a double as a whole number */
  numeric digits 400
  use strict arg x, size
  bits = 52; bias = 1023; if size = 4 then do; bits = 23; bias = 127; end
  sign = 0; if left(x, 1) == "-" then do; sign = 2 ** (size * 8 - 1); x = substr(x, 2); end
  if x == "nan" then raise syntax 93.900 additional ("the bits of a NaN - its sign is not given, refused")
  if x == "inf" then return sign + (2 * bias + 1) * 2 ** bits
  if x = 0 then return sign
  e = trunc(bias * 2); low = 0; high = 2 * bias                                  /* the power of two at or below x */
  do while low < high
    middle = (low + high + 1) % 2
    if x >= 2 ** (middle - bias) then low = middle; else high = middle - 1
  end
  if low = 0 then return sign + format(x * 2 ** (bits + bias - 1), , 0)
  return sign + low * 2 ** bits + format((x / 2 ** (low - bias) - 1) * 2 ** bits, , 0)
::routine cppFromBits
  numeric digits 400
  use strict arg n, size
  bits = 52; bias = 1023; if size = 4 then do; bits = 23; bias = 127; end
  sign = ""; if n >= 2 ** (size * 8 - 1) then do; sign = "-"; n -= 2 ** (size * 8 - 1); end
  e = n % 2 ** bits; m = n // 2 ** bits
  if e = 2 * bias + 1 then do; if m \= 0 then raise syntax 93.900 additional ("a NaN made from bits - its text is not given, refused"); return sign || "inf"; end
  if e = 0 & m = 0 then return sign || 0
  if e = 0 then x = m * 2 ** (1 - bias - bits); else x = (1 + m / 2 ** bits) * 2 ** (e - bias)
  return sign || cppNearest(x, bits + 1)
::routine cppHashBytes                    /* _Hash_bytes of libstdc++ on a machine with 64 bits */
  numeric digits 40
  use strict arg text
  mul = 14313749767032793493; all = 18446744073709551616; high = 140737488355328
  hash = cppXor(3339675911, length(text) * mul // all); whole = length(text) % 8 * 8
  do at = 1 to whole by 8
    data = c2d(reverse(substr(text, at, 8))) * mul // all; data = cppXor(data, data % high) * mul // all
    hash = cppXor(hash, data) * mul // all
  end
  if length(text) > whole then hash = cppXor(hash, c2d(reverse(substr(text, whole + 1)))) * mul // all
  hash = cppXor(hash, hash % high) * mul // all
  return cppXor(hash, hash % high)
::routine cppXor
  numeric digits 40
  use strict arg a, b
  return c2d(bitxor(d2c(a, 8), d2c(b, 8)))
::routine cppNegate
  numeric digits 40
  use strict arg x
  if x == "nan" then return x
  if left(x, 1) == "-" then return substr(x, 2)
  return "-" || x
::routine cppCompare                      /* -1, 0, 1, or nothing where one is a NaN */
  use strict arg a, b
  if a == "nan" | b == "nan" then return ""
  if a == b then return 0
  if a == "inf" | b == "-inf" then return 1
  if a == "-inf" | b == "inf" then return -1
  numeric digits 120
  return sign(a - b)
::routine cppFloat                        /* a + b, a - b, a * b, a / b */
  use strict arg op, a, b, bits
  numeric digits 120
  if a == "nan" | b == "nan" then return "nan"
  if op = "-" then do; b = cppNegate(b); op = "+"; end
  minus = (left(a, 1) == "-") \= (left(b, 1) == "-"); sign = copies("-", minus)
  endless = \datatype(a, "N") | \datatype(b, "N")
  select
    when op = "+" then do
      if endless then do
        if \datatype(a, "N"), \datatype(b, "N"), a \== b then return "nan"
        if \datatype(a, "N") then return a
        return b
      end
      sum = a + b
      if sum = 0 then do; if left(a, 1) == "-", left(b, 1) == "-" then return "-0"; return 0; end
      return cppNearest(sum, bits)
    end
    when op = "*" then do
      if endless then do
        if datatype(a, "N"), a = 0 then return "nan"
        if datatype(b, "N"), b = 0 then return "nan"
        return sign || "inf"
      end
      if a = 0 | b = 0 then return sign || 0
      return cppNearest(a * b, bits)
    end
    otherwise
      if \datatype(b, "N") then do; if \datatype(a, "N") then return "nan"; return sign || 0; end
      if \datatype(a, "N") then return sign || "inf"
      if b = 0 then do; if a = 0 then return "nan"; return sign || "inf"; end
      if a = 0 then return sign || 0
      return cppNearest(a / b, bits)
  end
::routine cppPi
  numeric digits 40
  return 3.14159265358979323846264338327950288419716939937510582097494459230781640628620899
::routine cppLn2
  numeric digits 40
  return 0.693147180559945309417232121458176568075500134360255254120680009493393621969694715605863327
::routine cppSqrt
  use strict arg x
  if \datatype(x, "N") then do; if x == "inf" then return x; return "nan"; end
  if x = 0 then return x
  if x < 0 then return "nan"
  numeric digits 60
  parse value format(x, 1, 6, 6, 0) with lead "E" ten; if ten = "" then ten = 0
  guess = 10 ** (ten % 2)
  do 200
    next = (guess + x / guess) / 2
    if abs(next - guess) <= guess * 1E-50 then return next
    guess = next
  end
  return guess
::routine cppExp
  use strict arg x
  if x == "inf" | x == "nan" then return x
  if x == "-inf" then return 0
  if x > 11400 then return "inf"
  if x < -11500 then return 0
  numeric digits 70
  k = trunc(x / cppLn2() + sign(x) / 2); r = x - k * cppLn2()
  total = 1; term = 1
  do i = 1 to 60; term = term * r / i; total += term; if abs(term) < 1E-65 then leave; end
  return total * 2 ** k
::routine cppLog
  use strict arg x
  if x == "inf" | x == "nan" then return x
  if x == "-inf" then return "nan"
  if x = 0 then return "-inf"
  if x < 0 then return "nan"
  numeric digits 70
  parse value format(x, 1, 6, 6, 0) with lead "E" ten; if ten = "" then ten = 0
  k = trunc(ten * 3.3219); x = x / 2 ** k
  do while x > 1.5; x = x / 2; k += 1; end
  do while x < 0.75; x = x * 2; k -= 1; end
  y = (x - 1) / (x + 1); total = 0; term = y; square = y * y
  do i = 1 by 2 while abs(term) > 1E-65; total += term / i; term = term * square; end
  return 2 * total + k * cppLn2()
::routine cppSine                         /* of x, or of x and a quarter turn */
  use strict arg x, quarter
  if \datatype(x, "N") then return "nan"
  if abs(x) > 1E15 then raise syntax 93.900 additional ("sine of so large a number - not supported yet")
  numeric digits 75
  if abs(x) < 1E-25, \quarter then return x
  half = cppPi() / 2
  k = trunc(x / half + sign(x) / 2); r = x - k * half
  turn = ((k + quarter) // 4 + 4) // 4
  if turn // 2 = 0 then do; term = r; from = 1; end; else do; term = 1; from = 0; end
  total = term
  do i = from + 1 by 2 while abs(term) > 1E-65; term = -term * r * r / (i * (i + 1)); total += term; end
  if turn >= 2 then return -total
  return total
::routine cppArctan
  use strict arg x
  if x == "nan" then return x
  if x == "inf" then return cppPi() / 2
  numeric digits 70
  if x == "-inf" then return -cppPi() / 2
  if abs(x) < 1E-25 then return x
  if x < 0 then return -cppArctan(-x)
  if x > 1 then return cppPi() / 2 - cppArctan(1 / x)
  do 3; x = x / (1 + cppSqrt(1 + x * x)); end
  total = 0; term = x; square = x * x
  do i = 1 by 2 while abs(term) > 1E-65; total += term / i; term = -term * square; end
  return total * 8
::routine cppMaths
  use strict arg name, x, y
  numeric digits 70
  number = datatype(x, "N"); minus = left(x, 1) == "-"
  if wordpos(name, "ceil floor round trunc rint nearbyint") > 0 then do
    if \number then return x
    numeric digits 400
    w = trunc(x); rest = abs(x - w)
    select
      when name = "ceil" then if rest > 0, x > 0 then w += 1; else nop
      when name = "floor" then if rest > 0, x < 0 then w -= 1; else nop
      when name = "round" then if rest >= 0.5 then w += 1 - 2 * minus; else nop
      when name = "trunc" then nop
      otherwise if rest > 0.5 | (rest = 0.5 & w // 2 \= 0) then w += 1 - 2 * minus
    end
    if w = 0, minus then return "-0"
    return w
  end
  select
    when name = "sqrt" then return cppSqrt(x)
    when name = "fabs" then do; if minus then return cppNegate(x); return x; end
    when name = "exp" then return cppExp(x)
    when name = "log" then return cppLog(x)
    when name = "sin" then return cppSine(x, 0)
    when name = "cos" then return cppSine(x, 1)
    when name = "tan" then do; if \number then return "nan"; if abs(x) < 1E-25 then return x; return cppSine(x, 0) / cppSine(x, 1); end
    when name = "atan" then return cppArctan(x)
    when name = "atan2" then do                    /* x is the height, y the width */
      if \number | \datatype(y, "N") then raise syntax 93.900 additional ("atan2 of" x "and" y "- not supported yet")
      if x = 0 then do
        if left(y, 1) \== "-" then return x
        if minus then return -cppPi(); return cppPi()
      end
      if y = 0 then return (1 - 2 * minus) * cppPi() / 2
      angle = cppArctan(x / y)
      if y > 0 then return angle
      if minus then return angle - cppPi()
      return angle + cppPi()
    end
    when name = "pow" then return cppPow(x, y)
    when name = "fmax" | name = "fmin" then do
      if x == "nan" then return y; if y == "nan" then return x
      which = cppCompare(x, y); if name = "fmin" then which = -which
      if which >= 0 then return x
      return y
    end
    when name = "copysign" then do
      if y == "nan" | x == "nan" then raise syntax 93.900 additional ("the sign of a NaN is not given by the standard - refused")
      if minus = (left(y, 1) == "-") then return x
      return cppNegate(x)
    end
    when name = "log1p" then do; if \number then return x; if abs(x) < 1E-25 then return x; if x < -1 then return "nan"; numeric digits 120; return cppLog(1 + x); end
    when \number then do
      if x == "nan" then return x
      if name = "cbrt" | name = "sinh" then return x
      if name = "tanh" then return (1 - 2 * minus)
      if name = "cosh" | name = "hypot" then return "inf"
      if name = "log2" | name = "log10" then return cppLog(x)
      if name = "exp2" | name = "expm1" then do; if \minus then return "inf"; return -(name = "expm1"); end
      if name = "asin" | name = "acos" | name = "fmod" then return "nan"
      raise syntax 93.900 additional (name "of" x "- not supported yet")
    end
    when name = "log2" | name = "log10" then do
      if x <= 0 then return cppLog(x)
      if name = "log10" then do; if x = 10 ** format(cppLog(x) / cppLog(10), , 0) then return format(cppLog(x) / cppLog(10), , 0); return cppLog(x) / cppLog(10); end
      whole = format(cppLog(x) / cppLn2(), , 0); if abs(whole) < 200, x = 2 ** whole then return whole
      return cppLog(x) / cppLn2()
    end
    when wordpos(name, "expm1 sinh tanh asin") > 0 & abs(x) < 1E-25 then return x
    when name = "exp2" then return cppPow(2, x)
    when name = "expm1" then do; if x = 0 then return x; return cppExp(x) - 1; end
    when name = "asin" | name = "acos" then do
      if abs(x) > 1 then return "nan"
      if name = "asin", x = 0 then return x
      if abs(x) = 1 then angle = x * cppPi() / 2; else angle = cppArctan(x / cppSqrt(1 - x * x))
      if name = "acos" then return cppPi() / 2 - angle
      return angle
    end
    when name = "sinh" then do; if x = 0 then return x; if abs(x) > 700 then raise syntax 93.900 additional ("sinh of so large a number - not supported yet"); return (cppExp(x) - cppExp(-x)) / 2; end
    when name = "cosh" then do; if abs(x) > 700 then raise syntax 93.900 additional ("cosh of so large a number - not supported yet"); return (cppExp(x) + cppExp(-x)) / 2; end
    when name = "tanh" then do; if x = 0 then return x; if abs(x) > 50 then return 1 - 2 * minus; return (cppExp(x) - cppExp(-x)) / (cppExp(x) + cppExp(-x)); end
    when name = "cbrt" then do
      if x = 0 then return x
      root = cppExp(cppLog(abs(x)) / 3)
      near = format(root, , 0); if near ** 3 = abs(x) then root = near
      return root * (1 - 2 * minus)
    end
    when name = "hypot" then do; if \datatype(y, "N") then do; if y == "nan" then return y; return "inf"; end; return cppSqrt(x * x + y * y); end
    when name = "ldexp" then return x * 2 ** trunc(y)
    when name = "fdim" then do; if x > y then return x - y; return 0; end
    when name = "fmod" then do
      if y == "nan" then return y; if \datatype(y, "N") then return x; if y = 0 then return "nan"
      numeric digits 700
      left = x // y; if left = 0, minus then return "-0"
      return left
    end
    otherwise raise syntax 93.900 additional (name "- not supported yet")
  end
::routine cppPow
  use strict arg x, y
  if datatype(y, "N"), y = 0 then return 1
  if datatype(x, "N"), x = 1 then return 1
  if \datatype(x, "N") | \datatype(y, "N") then raise syntax 93.900 additional ("pow of" x "and" y "- not supported yet")
  numeric digits 120
  whole = y = trunc(y); odd = 0; if whole then odd = trunc(y) // 2 \= 0
  sign = copies("-", odd & left(x, 1) == "-")
  if x = 0 then do; if y < 0 then return sign || "inf"; return sign || 0; end
  if x < 0, \whole then return "nan"
  if whole, abs(y) <= 1100 then do
    if abs(cppLog(abs(x)) * y) > 750 then do; if (abs(x) > 1) = (y > 0) then return sign || "inf"; return sign || 0; end
    return x ** trunc(y)
  end
  if y = 0.5 then return cppSqrt(x)
  numeric digits 70
  size = cppExp(cppLog(abs(x)) * y); if size == "inf" then return sign || size
  return sign || size
